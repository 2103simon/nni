// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { strict as assert } from 'node:assert';
import { Readable } from 'node:stream';
import { describe, it } from 'mocha';

import { HttpBodyError } from '../../common/httpBoundedJson';
import { HttpBudgetError } from '../../common/httpOperationBudget';
import { TransportResourceGate } from '../../common/httpResourceGate';
import { ResponseOwnershipRegistry } from '../../common/httpResponseOwnership';
import { boundedResponseTeardown, finishOwnedOperation, HttpOperationFailure } from '../../common/httpBoundedTeardown';

function deferred(): { promise: Promise<void>; resolve: () => void } {
    let resolve!: () => void;
    const promise = new Promise<void>(done => { resolve = done; });
    return { promise, resolve };
}

function dispatcher(calls: string[]): { close: () => Promise<void>; destroy: () => Promise<void> } {
    return {
        close: async () => { calls.push('close'); },
        destroy: async () => { calls.push('destroy'); }
    };
}

function gate(): TransportResourceGate {
    return new TransportResourceGate({ exchanges: 1, azureBytes: 4, kubeRequestBytes: 4, kubeResponseBytes: 4 });
}

describe('HTTP bounded teardown', () => {
    it('rejects invalid finite timeout values', () => {
        for (const ms of [0, -1, 0.5, NaN, Infinity, 2147483648]) {
            assert.throws(() => boundedResponseTeardown(() => undefined, dispatcher([]), ms), { code: 'invalid' });
        }
    });

    it('destroys a real unread stream and its dedicated dispatcher', async () => {
        const body = Readable.from([Buffer.from('abc')]);
        const calls: string[] = [];
        await boundedResponseTeardown(() => body, dispatcher(calls), 1000)('abort');
        assert.equal(body.closed, true);
        assert.deepEqual(calls, ['destroy']);
    });

    it('closes the dispatcher after a fully consumed stream', async () => {
        const body = Readable.from([Buffer.from('abc')]);
        for await (const chunk of body) {
            assert.equal(String(chunk), 'abc');
        }
        const calls: string[] = [];
        await boundedResponseTeardown(() => body, dispatcher(calls), 1000)('complete');
        assert.equal(body.closed, true);
        assert.deepEqual(calls, ['close']);
    });

    it('rejects completion of a partially consumed stream', async () => {
        const body = Readable.from([Buffer.from('abc')]);
        const calls: string[] = [];
        await assert.rejects(boundedResponseTeardown(() => body, dispatcher(calls), 1000)('complete'), { code: 'failed' });
        assert.equal(body.closed, true);
        assert.deepEqual(calls, ['close']);
    });

    it('destroys the dispatcher before a response body exists', async () => {
        const calls: string[] = [];
        await boundedResponseTeardown(() => undefined, dispatcher(calls), 1000)('abort');
        assert.deepEqual(calls, ['destroy']);
    });

    it('waits for actual stream close and dispatcher settlement before releasing the lease', async () => {
        const resources = gate();
        const registry = new ResponseOwnershipRegistry();
        const done = deferred();
        let finishDestroy!: () => void;
        const body = new Readable({
            read() {},
            destroy(_error, callback) { finishDestroy = () => callback(null); }
        });
        const owner = registry.register(await resources.acquire({ exchanges: 1 }),
            boundedResponseTeardown(() => body, { close: async () => {}, destroy: () => done.promise }, 1000));
        const closing = owner.abort();
        await Promise.resolve();
        await Promise.resolve();
        assert.equal(body.destroyed, true);
        assert.equal(body.closed, false);
        assert.equal(resources.snapshot().reserved.exchanges, 1);
        finishDestroy();
        await new Promise<void>(resolve => setImmediate(resolve));
        assert.equal(body.closed, true);
        assert.equal(resources.snapshot().reserved.exchanges, 1);
        done.resolve();
        await closing;
        assert.equal(resources.snapshot().reserved.exchanges, 0);
        await registry.close();
    });

    it('times out a dispatcher without releasing the failed lease even after late settlement', async () => {
        const resources = gate();
        const registry = new ResponseOwnershipRegistry();
        const done = deferred();
        const owner = registry.register(await resources.acquire({ exchanges: 1 }),
            boundedResponseTeardown(() => undefined, { close: async () => {}, destroy: () => done.promise }, 20));
        await assert.rejects(owner.abort(), { code: 'cleanup-failed' });
        assert.equal(owner.phase(), 'cleanup-failed');
        assert.equal(resources.snapshot().reserved.exchanges, 1);
        done.resolve();
        await new Promise<void>(resolve => setImmediate(resolve));
        assert.equal(resources.snapshot().reserved.exchanges, 1);
        await assert.rejects(registry.close(), { failedOwners: 1 });
    });

    it('times out a stream whose destroy callback has not completed', async () => {
        let finishDestroy!: () => void;
        const body = new Readable({
            read() {},
            destroy(_error, callback) { finishDestroy = () => callback(null); }
        });
        await assert.rejects(boundedResponseTeardown(() => body, dispatcher([]), 20)('abort'), { code: 'timeout' });
        assert.equal(body.closed, false);
        finishDestroy();
        await new Promise<void>(resolve => setImmediate(resolve));
        assert.equal(body.closed, true);
        assert.equal(body.listenerCount('error'), 0);
        assert.equal(body.listenerCount('close'), 0);
    });

    it('observes both cleanup paths when one rejects and sanitizes errors', async () => {
        const body = new Readable({
            read() {},
            destroy(_error, callback) { callback(new Error('synthetic-secret')); }
        });
        const calls: string[] = [];
        await assert.rejects(boundedResponseTeardown(() => body, dispatcher(calls), 1000)('abort'), { code: 'failed' });
        assert.equal(body.closed, true);
        assert.deepEqual(calls, ['destroy']);
        assert.equal(body.listenerCount('error'), 0);
    });

    it('returns a successful operation result only after cleanup', async () => {
        const registry = new ResponseOwnershipRegistry();
        const resources = gate();
        const calls: string[] = [];
        registry.register(await resources.acquire({ exchanges: 1 }),
            boundedResponseTeardown(() => undefined, dispatcher(calls), 1000));
        assert.equal(await finishOwnedOperation(registry, async () => 42), 42);
        assert.deepEqual(calls, ['destroy']);
        assert.equal(resources.snapshot().reserved.exchanges, 0);
    });

    it('preserves a classified primary failure when cleanup also fails', async () => {
        const registry = new ResponseOwnershipRegistry();
        const resources = gate();
        registry.register(await resources.acquire({ exchanges: 1 }), async () => { throw new Error('cleanup-secret'); });
        await assert.rejects(finishOwnedOperation(registry, async () => { throw new HttpBudgetError('deadline'); }),
            (error: unknown) => error instanceof HttpOperationFailure && error.primary === 'deadline' &&
                error.failedOwners === 1 && error.cause === undefined && !error.message.includes('secret'));
        assert.equal(resources.snapshot().reserved.exchanges, 1);
    });

    it('does not turn cleanup failure into successful operation completion', async () => {
        const registry = new ResponseOwnershipRegistry();
        const resources = gate();
        registry.register(await resources.acquire({ exchanges: 1 }), async () => { throw new Error('synthetic-secret'); });
        await assert.rejects(finishOwnedOperation(registry, async () => 42),
            { primary: undefined, failedOwners: 1 });
    });

    it('preserves body error classification and sanitizes unknown failures', async () => {
        await assert.rejects(finishOwnedOperation(new ResponseOwnershipRegistry(), async () => {
            throw new HttpBodyError('invalid-json');
        }), { primary: 'invalid-json', failedOwners: 0 });
        await assert.rejects(finishOwnedOperation(new ResponseOwnershipRegistry(), async () => {
            throw new Error('synthetic-secret');
        }), (error: unknown) => error instanceof HttpOperationFailure && error.primary === 'operation-failed' &&
            error.failedOwners === 0 && error.cause === undefined && !error.message.includes('synthetic-secret'));
    });

    it('accepts only the explicitly supplied abort marker after actual close and dispatcher settlement', async () => {
        const resources = gate();
        const registry = new ResponseOwnershipRegistry();
        const done = deferred();
        let marker: Error | null | undefined;
        let finishDestroy!: () => void;
        const body = new Readable({
            read() {},
            destroy(error, callback) {
                marker = error;
                finishDestroy = () => callback(error);
            }
        });
        const owner = registry.register(await resources.acquire({ exchanges: 1 }),
            boundedResponseTeardown(() => body, { close: async () => {}, destroy: () => done.promise }, 1000, true));
        const closing = owner.abort();
        await Promise.resolve();
        await Promise.resolve();
        assert.ok(marker instanceof Error);
        assert.equal(body.closed, false);
        assert.equal(resources.snapshot().reserved.exchanges, 1);
        finishDestroy();
        await new Promise<void>(resolve => setImmediate(resolve));
        assert.equal(body.closed, true);
        assert.equal(resources.snapshot().reserved.exchanges, 1);
        done.resolve();
        await closing;
        assert.equal(resources.snapshot().reserved.exchanges, 0);
        await registry.close();
    });

    it('rejects a different stream error even with the exact abort marker message', async () => {
        const resources = gate();
        const registry = new ResponseOwnershipRegistry();
        const body = new Readable({
            read() {},
            destroy(error, callback) { callback(new Error(error?.message)); }
        });
        const owner = registry.register(await resources.acquire({ exchanges: 1 }),
            boundedResponseTeardown(() => body, dispatcher([]), 1000, true));
        await assert.rejects(owner.abort(), { code: 'cleanup-failed', failedOwners: 1 });
        assert.equal(body.closed, true);
        assert.equal(resources.snapshot().reserved.exchanges, 1);
        await assert.rejects(registry.close(), { code: 'cleanup-failed', failedOwners: 1 });
    });

    it('retains the lease if dispatcher destruction fails despite the expected abort marker', async () => {
        const resources = gate();
        const registry = new ResponseOwnershipRegistry();
        const body = new Readable({ read() {} });
        const owner = registry.register(await resources.acquire({ exchanges: 1 }),
            boundedResponseTeardown(() => body, {
                close: async () => {},
                destroy: async () => { throw new Error('synthetic-secret'); }
            }, 1000, true));
        await assert.rejects(owner.abort(), { code: 'cleanup-failed', failedOwners: 1 });
        assert.equal(body.closed, true);
        assert.equal(resources.snapshot().reserved.exchanges, 1);
        await assert.rejects(registry.close(), { code: 'cleanup-failed', failedOwners: 1 });
    });
});
