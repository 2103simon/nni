// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { strict as assert } from 'node:assert';
import { describe, it } from 'mocha';

import { ResourceVector, TransportResourceError, TransportResourceGate,
    transportCapacity, transportQueueLimit } from '../../common/httpResourceGate';

function small(exchanges = 2): ResourceVector {
    return { exchanges, azureBytes: 4, kubeRequestBytes: 4, kubeResponseBytes: 4 };
}

function empty(gate: TransportResourceGate): void {
    assert.deepEqual(gate.snapshot(), {
        reserved: { exchanges: 0, azureBytes: 0, kubeRequestBytes: 0, kubeResponseBytes: 0 },
        waiting: 0
    });
}

describe('HTTP transport resource gate', () => {
    it('uses the approved aggregate defaults', async () => {
        assert.deepEqual(transportCapacity, {
            exchanges: 8, azureBytes: 32 * 1024 * 1024,
            kubeRequestBytes: 64 * 1024 * 1024, kubeResponseBytes: 64 * 1024 * 1024
        });
        assert.equal(transportQueueLimit, 64);
        const gate = new TransportResourceGate();
        const lease = await gate.acquire(transportCapacity);
        assert.deepEqual(gate.snapshot().reserved, transportCapacity);
        lease.release();
        empty(gate);
    });

    it('reserves multiple dimensions atomically at the exact limit', async () => {
        const gate = new TransportResourceGate(small());
        const a = await gate.acquire({ exchanges: 1, azureBytes: 4 });
        const b = gate.acquire({ exchanges: 1, azureBytes: 1, kubeRequestBytes: 4, kubeResponseBytes: 4 });
        assert.deepEqual(gate.snapshot(), {
            reserved: { exchanges: 1, azureBytes: 4, kubeRequestBytes: 0, kubeResponseBytes: 0 }, waiting: 1
        });
        a.release();
        const lease = await b;
        assert.deepEqual(gate.snapshot().reserved, {
            exchanges: 1, azureBytes: 1, kubeRequestBytes: 4, kubeResponseBytes: 4
        });
        lease.release();
        empty(gate);
    });

    it('preserves FIFO and prevents smaller requests bypassing the head', async () => {
        const gate = new TransportResourceGate(small());
        const hold = await gate.acquire({ exchanges: 1 });
        const head = gate.acquire({ exchanges: 2 });
        const tail = gate.acquire({ exchanges: 1 });
        assert.equal(gate.snapshot().waiting, 2);
        hold.release();
        const first = await head;
        assert.equal(gate.snapshot().reserved.exchanges, 2);
        assert.equal(gate.snapshot().waiting, 1);
        first.release();
        (await tail).release();
        empty(gate);
    });

    it('rejects a full queue without changing reservations', async () => {
        const gate = new TransportResourceGate(small(1), 2);
        const hold = await gate.acquire({ exchanges: 1 });
        const first = gate.acquire({ exchanges: 1 });
        const second = gate.acquire({ exchanges: 1 });
        await assert.rejects(gate.acquire({ exchanges: 1 }), { code: 'queue-full' });
        assert.equal(gate.snapshot().waiting, 2);
        hold.release();
        (await first).release();
        (await second).release();
        empty(gate);
    });

    it('rejects already-aborted acquisition without exposing the reason', async () => {
        const gate = new TransportResourceGate(small());
        const abort = new AbortController();
        abort.abort('synthetic-secret');
        await assert.rejects(gate.acquire({ exchanges: 1 }, abort.signal), (error: unknown) =>
            error instanceof TransportResourceError && error.code === 'cancelled' &&
            !error.message.includes('synthetic-secret') && error.cause === undefined);
        empty(gate);
    });

    it('cancels a blocked head and immediately grants an eligible successor', async () => {
        const gate = new TransportResourceGate(small());
        const hold = await gate.acquire({ exchanges: 1 });
        const abort = new AbortController();
        const rejected = assert.rejects(gate.acquire({ exchanges: 2 }, abort.signal), { code: 'cancelled' });
        const next = gate.acquire({ exchanges: 1 });
        abort.abort();
        await rejected;
        const lease = await next;
        assert.equal(gate.snapshot().reserved.exchanges, 2);
        assert.equal(gate.snapshot().waiting, 0);
        hold.release();
        lease.release();
        empty(gate);
    });

    it('removes a cancelled middle waiter without reordering others', async () => {
        const gate = new TransportResourceGate(small(1));
        const hold = await gate.acquire({ exchanges: 1 });
        const first = gate.acquire({ exchanges: 1 });
        const abort = new AbortController();
        const middle = assert.rejects(gate.acquire({ exchanges: 1 }, abort.signal), { code: 'cancelled' });
        const last = gate.acquire({ exchanges: 1 });
        abort.abort();
        await middle;
        assert.equal(gate.snapshot().waiting, 2);
        hold.release();
        const lease = await first;
        assert.equal(gate.snapshot().waiting, 1);
        lease.release();
        (await last).release();
        empty(gate);
    });

    it('keeps granted ownership after abort until idempotent release', async () => {
        const gate = new TransportResourceGate(small(1));
        const abort = new AbortController();
        const lease = await gate.acquire({ exchanges: 1 }, abort.signal);
        const queued = gate.acquire({ exchanges: 1 });
        abort.abort();
        assert.equal(gate.snapshot().reserved.exchanges, 1);
        assert.equal(gate.snapshot().waiting, 1);
        lease.release();
        const next = await queued;
        lease.release();
        assert.equal(gate.snapshot().reserved.exchanges, 1);
        next.release();
        empty(gate);
    });

    it('rejects invalid and over-capacity inputs before allocation', async () => {
        const gate = new TransportResourceGate(small());
        for (const value of [-1, 0.5, NaN, Infinity, Number.MAX_SAFE_INTEGER + 1]) {
            await assert.rejects(gate.acquire({ exchanges: value }), { code: 'invalid' });
        }
        await assert.rejects(gate.acquire({}), { code: 'invalid' });
        await assert.rejects(gate.acquire({ exchanges: 3 }), { code: 'capacity' });
        await assert.rejects(gate.acquire({ azureBytes: 5 }), { code: 'capacity' });
        await assert.rejects(gate.acquire({ kubeRequestBytes: 5 }), { code: 'capacity' });
        await assert.rejects(gate.acquire({ kubeResponseBytes: 5 }), { code: 'capacity' });
        await assert.rejects(gate.acquire({ unknown: 1 } as unknown as ResourceVector), { code: 'invalid' });
        assert.throws(() => new TransportResourceGate(small(0)), { code: 'invalid' });
        assert.throws(() => new TransportResourceGate(small(), -1), { code: 'invalid' });
        empty(gate);
    });

    it('copies configuration requests and snapshots instead of aliasing them', async () => {
        const capacity = small(1);
        const gate = new TransportResourceGate(capacity);
        capacity.exchanges = 9;
        const hold = await gate.acquire({ exchanges: 1 });
        const request = { exchanges: 1 };
        const waiting = gate.acquire(request);
        request.exchanges = 9;
        gate.snapshot().reserved.exchanges = 0;
        assert.equal(gate.snapshot().reserved.exchanges, 1);
        assert.equal(gate.snapshot().waiting, 1);
        hold.release();
        const lease = await waiting;
        assert.equal(gate.snapshot().reserved.exchanges, 1);
        lease.release();
        empty(gate);
    });

    it('allows immediate acquisitions but no waiting with zero queue capacity', async () => {
        const gate = new TransportResourceGate(small(1), 0);
        const lease = await gate.acquire({ exchanges: 1 });
        await assert.rejects(gate.acquire({ exchanges: 1 }), { code: 'queue-full' });
        lease.release();
        empty(gate);
    });

    it('does not lose queued cancellation when an earlier listener stops propagation', async () => {
        const gate = new TransportResourceGate(small(1));
        const hold = await gate.acquire({ exchanges: 1 });
        const abort = new AbortController();
        abort.signal.addEventListener('abort', event => event.stopImmediatePropagation());
        const rejected = assert.rejects(gate.acquire({ exchanges: 1 }, abort.signal), { code: 'cancelled' });
        abort.abort();
        await rejected;
        assert.equal(gate.snapshot().waiting, 0);
        hold.release();
        empty(gate);
    });
});
