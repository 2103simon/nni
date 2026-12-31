// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { strict as assert } from 'node:assert';
import { describe, it } from 'mocha';

import { HttpOwnershipError, ResponseDisposition, ResponseOwnershipRegistry } from '../../common/httpResponseOwnership';
import { TransportResourceGate } from '../../common/httpResourceGate';

function gate(): TransportResourceGate {
    return new TransportResourceGate({ exchanges: 2, azureBytes: 4, kubeRequestBytes: 4, kubeResponseBytes: 4 });
}

function deferred(): { promise: Promise<void>; resolve: () => void } {
    let resolve!: () => void;
    const promise = new Promise<void>(done => { resolve = done; });
    return { promise, resolve };
}

describe('HTTP response ownership', () => {
    it('tracks the complete lifecycle and releases only after successful teardown', async () => {
        const resources = gate();
        const registry = new ResponseOwnershipRegistry();
        const done = deferred();
        const calls: ResponseDisposition[] = [];
        const owner = registry.register(await resources.acquire({ exchanges: 1, kubeResponseBytes: 4 }),
            async mode => { calls.push(mode); await done.promise; });
        assert.equal(owner.phase(), 'created');
        owner.dispatched();
        assert.equal(owner.phase(), 'dispatched');
        owner.headers();
        assert.equal(owner.phase(), 'headers');
        owner.handOff();
        assert.equal(owner.phase(), 'handed-off');
        const closing = owner.complete();
        assert.equal(owner.phase(), 'disposing');
        assert.equal(resources.snapshot().reserved.kubeResponseBytes, 4);
        await Promise.resolve();
        assert.deepEqual(calls, ['complete']);
        done.resolve();
        await closing;
        assert.equal(owner.phase(), 'disposed');
        assert.equal(resources.snapshot().reserved.exchanges, 0);
        assert.equal(resources.snapshot().reserved.kubeResponseBytes, 0);
        assert.deepEqual(registry.snapshot(), { closed: false, owned: 0, failed: 0 });
        await registry.close();
    });

    it('closes a response before handoff including the changed-identity path', async () => {
        const resources = gate();
        const registry = new ResponseOwnershipRegistry();
        const calls: ResponseDisposition[] = [];
        const owner = registry.register(await resources.acquire({ exchanges: 1 }),
            async mode => { calls.push(mode); });
        owner.dispatched();
        owner.headers();
        await registry.close();
        assert.deepEqual(calls, ['abort']);
        assert.equal(owner.phase(), 'disposed');
        assert.equal(resources.snapshot().reserved.exchanges, 0);
        assert.deepEqual(registry.snapshot(), { closed: true, owned: 0, failed: 0 });
    });

    it('cleans owners registered before dispatch and after dispatch without headers', async () => {
        const resources = gate();
        const registry = new ResponseOwnershipRegistry();
        const calls: string[] = [];
        const a = registry.register(await resources.acquire({ exchanges: 1 }), async mode => { calls.push('a:' + mode); });
        const b = registry.register(await resources.acquire({ exchanges: 1 }), async mode => { calls.push('b:' + mode); });
        b.dispatched();
        await registry.close();
        assert.deepEqual(calls.sort(), ['a:abort', 'b:abort']);
        assert.equal(a.phase(), 'disposed');
        assert.equal(b.phase(), 'disposed');
        assert.equal(resources.snapshot().reserved.exchanges, 0);
    });

    it('does not release resources on abort until teardown settles', async () => {
        const resources = gate();
        const registry = new ResponseOwnershipRegistry();
        const done = deferred();
        const owner = registry.register(await resources.acquire({ exchanges: 2 }), async () => { await done.promise; });
        const waiting = resources.acquire({ exchanges: 1 });
        const closing = owner.abort();
        assert.equal(resources.snapshot().waiting, 1);
        assert.equal(resources.snapshot().reserved.exchanges, 2);
        done.resolve();
        await closing;
        const next = await waiting;
        assert.equal(resources.snapshot().reserved.exchanges, 1);
        next.release();
        await registry.close();
    });

    it('joins concurrent completion abort and registry close without duplicate teardown', async () => {
        const resources = gate();
        const registry = new ResponseOwnershipRegistry();
        const done = deferred();
        let calls = 0;
        const owner = registry.register(await resources.acquire({ exchanges: 1 }),
            async () => { calls++; await done.promise; });
        owner.dispatched();
        owner.headers();
        const a = owner.complete();
        assert.equal(owner.abort(), a);
        const b = registry.close();
        assert.equal(registry.close(), b);
        await Promise.resolve();
        assert.equal(calls, 1);
        done.resolve();
        await Promise.all([a, b]);
        assert.equal(calls, 1);
        assert.equal(resources.snapshot().reserved.exchanges, 0);
    });

    it('rejects invalid transitions without losing ownership', async () => {
        const resources = gate();
        const registry = new ResponseOwnershipRegistry();
        const owner = registry.register(await resources.acquire({ exchanges: 1 }), async () => {});
        assert.throws(() => owner.headers(), { code: 'invalid-transition' });
        assert.throws(() => owner.handOff(), { code: 'invalid-transition' });
        await assert.rejects(owner.complete(), { code: 'invalid-transition' });
        owner.dispatched();
        assert.throws(() => owner.dispatched(), { code: 'invalid-transition' });
        owner.headers();
        await owner.complete();
        assert.throws(() => owner.handOff(), { code: 'invalid-transition' });
        assert.equal(resources.snapshot().reserved.exchanges, 0);
        await registry.close();
    });

    it('rejects late registrations without taking the caller lease', async () => {
        const resources = gate();
        const registry = new ResponseOwnershipRegistry();
        const lease = await resources.acquire({ exchanges: 1 });
        await registry.close();
        assert.throws(() => registry.register(lease, async () => {}), { code: 'closed' });
        assert.equal(resources.snapshot().reserved.exchanges, 1);
        lease.release();
        assert.equal(resources.snapshot().reserved.exchanges, 0);
    });

    it('sanitizes failed cleanup and retains the failed lease', async () => {
        const resources = gate();
        const registry = new ResponseOwnershipRegistry();
        let calls = 0;
        const owner = registry.register(await resources.acquire({ exchanges: 1 }),
            async () => { calls++; throw new Error('synthetic-secret'); });
        const a = owner.abort();
        await assert.rejects(a, (error: unknown) =>
            error instanceof HttpOwnershipError && error.code === 'cleanup-failed' &&
            !error.message.includes('synthetic-secret') && error.cause === undefined);
        assert.equal(owner.phase(), 'cleanup-failed');
        assert.equal(owner.abort(), a);
        await assert.rejects(registry.close(), { code: 'cleanup-failed', failedOwners: 1 });
        assert.equal(calls, 1);
        assert.equal(resources.snapshot().reserved.exchanges, 1);
        assert.deepEqual(registry.snapshot(), { closed: true, owned: 1, failed: 1 });
    });

    it('awaits all siblings even when one teardown fails', async () => {
        const resources = gate();
        const registry = new ResponseOwnershipRegistry();
        const done = deferred();
        registry.register(await resources.acquire({ exchanges: 1 }), async () => { throw new Error('synthetic-secret'); });
        const good = registry.register(await resources.acquire({ exchanges: 1 }), async () => { await done.promise; });
        let settled = false;
        const rejected = assert.rejects(registry.close(), { code: 'cleanup-failed', failedOwners: 1 })
            .then(() => { settled = true; });
        await Promise.resolve();
        await Promise.resolve();
        assert.equal(settled, false);
        assert.equal(good.phase(), 'disposing');
        done.resolve();
        await rejected;
        assert.equal(good.phase(), 'disposed');
        assert.equal(resources.snapshot().reserved.exchanges, 1);
    });

    it('reports the count of all failed owners without raw errors', async () => {
        const resources = gate();
        const registry = new ResponseOwnershipRegistry();
        registry.register(await resources.acquire({ exchanges: 1 }), async () => { throw new Error('secret-a'); });
        registry.register(await resources.acquire({ exchanges: 1 }), () => { throw new Error('secret-b'); });
        await assert.rejects(registry.close(), (error: unknown) =>
            error instanceof HttpOwnershipError && error.failedOwners === 2 &&
            error.code === 'cleanup-failed' && !error.message.includes('secret') && error.cause === undefined);
        assert.equal(resources.snapshot().reserved.exchanges, 2);
        assert.deepEqual(registry.snapshot(), { closed: true, owned: 2, failed: 2 });
    });

    it('isolates registries sharing the same manager resource gate', async () => {
        const resources = gate();
        const a = new ResponseOwnershipRegistry();
        const b = new ResponseOwnershipRegistry();
        a.register(await resources.acquire({ exchanges: 1 }), async () => {});
        const other = b.register(await resources.acquire({ exchanges: 1 }), async () => {});
        await a.close();
        assert.equal(other.phase(), 'created');
        assert.equal(resources.snapshot().reserved.exchanges, 1);
        assert.equal(b.snapshot().owned, 1);
        await b.close();
        assert.equal(resources.snapshot().reserved.exchanges, 0);
    });
});
