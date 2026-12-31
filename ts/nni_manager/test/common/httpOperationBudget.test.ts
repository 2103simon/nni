// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { strict as assert } from 'node:assert';
import { getEventListeners } from 'node:events';
import { describe, it } from 'mocha';

import { AdditionalDispatchBudget, HttpBudgetError, HttpOperationBudget,
    defaultAdditionalDispatches, operationTimeouts } from '../../common/httpOperationBudget';
import { TransportResourceGate } from '../../common/httpResourceGate';

describe('HTTP operation budget', () => {
    it('uses the approved provisional timeout and retry defaults', () => {
        assert.deepEqual(operationTimeouts, {
            connect: 10000, headers: 30000, bodyIdle: 30000,
            metadata: 120000, exec: 30000, oidcRefresh: 60000, file: 1800000
        });
        assert.equal(defaultAdditionalDispatches, 2);
        const retries = new AdditionalDispatchBudget();
        assert.equal(retries.remaining(), 2);
    });

    it('rejects invalid durations and retry limits', () => {
        for (const value of [-1, 0.5, NaN, Infinity, Number.MAX_SAFE_INTEGER + 1]) {
            assert.throws(() => new AdditionalDispatchBudget(value), { code: 'invalid' });
            assert.throws(() => new HttpOperationBudget(value), { code: 'invalid' });
        }
        assert.throws(() => new HttpOperationBudget(0), { code: 'invalid' });
        assert.throws(() => new HttpOperationBudget(2147483648), { code: 'invalid' });
    });

    it('counts only explicitly claimed additional dispatches', () => {
        const retries = new AdditionalDispatchBudget();
        const budget = new HttpOperationBudget(1000, retries);
        try {
            budget.remainingMs();
            budget.phaseTimeout(100);
            assert.equal(retries.remaining(), 2);
            budget.claimAdditionalDispatch();
            assert.equal(retries.remaining(), 1);
            budget.claimAdditionalDispatch();
            assert.equal(retries.remaining(), 0);
            assert.throws(() => budget.claimAdditionalDispatch(), { code: 'retry-exhausted' });
            assert.equal(retries.remaining(), 0);
        } finally {
            budget.close();
        }
    });

    it('shares one allowance across independent children and auth replay claims', () => {
        const retries = new AdditionalDispatchBudget();
        const parent = new HttpOperationBudget(1000, retries);
        const a = new HttpOperationBudget(1000, undefined, parent);
        const b = new HttpOperationBudget(1000, undefined, parent);
        try {
            a.claimAdditionalDispatch();
            b.claimAdditionalDispatch();
            assert.throws(() => parent.claimAdditionalDispatch(), { code: 'retry-exhausted' });
            assert.equal(retries.remaining(), 0);
        } finally {
            a.close();
            b.close();
            parent.close();
        }
    });

    it('honors a zero additional-dispatch allowance', () => {
        const retries = new AdditionalDispatchBudget(0);
        const budget = new HttpOperationBudget(1000, retries);
        try {
            assert.ok(budget.remainingMs() > 0);
            assert.throws(() => budget.claimAdditionalDispatch(), { code: 'retry-exhausted' });
        } finally {
            budget.close();
        }
    });

    it('caps each phase without extending the parent deadline', () => {
        const budget = new HttpOperationBudget(1000);
        try {
            const before = budget.remainingMs();
            assert.ok(before > 0 && before <= 1000);
            assert.equal(budget.phaseTimeout(1), 1);
            assert.ok(budget.phaseTimeout(30000) <= before);
            assert.throws(() => budget.phaseTimeout(0), { code: 'invalid' });
        } finally {
            budget.close();
        }
    });

    it('sanitizes an already-aborted parent and spends no allowance', () => {
        const parent = new AbortController();
        const retries = new AdditionalDispatchBudget();
        parent.abort(new Error('synthetic-secret'));
        const budget = new HttpOperationBudget(1000, retries, parent.signal);
        try {
            assert.ok(budget.signal.aborted);
            assert.ok(budget.signal.reason instanceof HttpBudgetError);
            assert.equal(budget.signal.reason.code, 'cancelled');
            assert.ok(!budget.signal.reason.message.includes('synthetic-secret'));
            assert.equal(budget.signal.reason.cause, undefined);
            assert.throws(() => budget.claimAdditionalDispatch(), { code: 'cancelled' });
            assert.equal(retries.remaining(), 2);
        } finally {
            budget.close();
        }
    });

    it('propagates parent cancellation despite stopped event propagation', () => {
        const parent = new AbortController();
        parent.signal.addEventListener('abort', event => event.stopImmediatePropagation());
        const baseline = getEventListeners(parent.signal, 'abort').length;
        const budget = new HttpOperationBudget(1000, undefined, parent.signal);
        try {
            assert.equal(getEventListeners(parent.signal, 'abort').length, baseline + 1);
            parent.abort('synthetic-secret');
            assert.ok(budget.signal.aborted);
            assert.throws(() => budget.remainingMs(), { code: 'cancelled' });
            assert.equal(getEventListeners(parent.signal, 'abort').length, baseline);
        } finally {
            budget.close();
        }
    });

    it('removes the parent listener on idempotent close', () => {
        const parent = new AbortController();
        const budget = new HttpOperationBudget(1000, undefined, parent.signal);
        assert.equal(getEventListeners(parent.signal, 'abort').length, 1);
        budget.close();
        budget.close();
        assert.equal(getEventListeners(parent.signal, 'abort').length, 0);
        assert.throws(() => budget.remainingMs(), { code: 'closed' });
        parent.abort();
        assert.equal(budget.signal.reason.code, 'closed');
    });

    it('aborts on elapsed deadline and preserves its first terminal reason', async () => {
        const retries = new AdditionalDispatchBudget();
        const budget = new HttpOperationBudget(20, retries);
        try {
            if (!budget.signal.aborted) {
                await new Promise<void>(resolve => budget.signal.addEventListener('abort', () => resolve(), { once: true }));
            }
            assert.equal(budget.signal.reason.code, 'deadline');
            assert.throws(() => budget.claimAdditionalDispatch(), { code: 'deadline' });
            assert.equal(retries.remaining(), 2);
        } finally {
            budget.close();
        }
        assert.equal(budget.signal.reason.code, 'deadline');
    });

    it('cancels a resource waiter on deadline without releasing another lease', async () => {
        const gate = new TransportResourceGate({
            exchanges: 1, azureBytes: 4, kubeRequestBytes: 4, kubeResponseBytes: 4
        });
        const hold = await gate.acquire({ exchanges: 1 });
        const budget = new HttpOperationBudget(20);
        try {
            await assert.rejects(gate.acquire({ exchanges: 1 }, budget.signal), { code: 'cancelled' });
            assert.equal(budget.signal.reason.code, 'deadline');
            assert.equal(gate.snapshot().waiting, 0);
            assert.equal(gate.snapshot().reserved.exchanges, 1);
        } finally {
            hold.release();
            budget.close();
        }
        assert.equal(gate.snapshot().reserved.exchanges, 0);
    });

    it('closes children without closing their parent or consuming retries', () => {
        const retries = new AdditionalDispatchBudget();
        const parent = new HttpOperationBudget(1000, retries);
        const child = new HttpOperationBudget(1000, undefined, parent);
        try {
            child.close();
            assert.equal(child.signal.reason.code, 'closed');
            assert.equal(parent.signal.aborted, false);
            assert.equal(retries.remaining(), 2);
            parent.claimAdditionalDispatch();
            assert.equal(retries.remaining(), 1);
        } finally {
            child.close();
            parent.close();
        }
    });

    it('inherits the parent absolute deadline and rejects independent retry allowances', () => {
        const retries = new AdditionalDispatchBudget();
        const parent = new HttpOperationBudget(100, retries);
        const child = new HttpOperationBudget(30000, undefined, parent);
        try {
            assert.ok(child.phaseTimeout(30000) <= parent.remainingMs() + 1);
            assert.throws(() => new HttpOperationBudget(30000, new AdditionalDispatchBudget(), parent), { code: 'invalid' });
            child.claimAdditionalDispatch();
            assert.equal(retries.remaining(), 1);
        } finally {
            child.close();
            parent.close();
        }
    });

    it('detects an expired deadline before delayed timer callbacks run', () => {
        const retries = new AdditionalDispatchBudget();
        const parent = new HttpOperationBudget(20, retries);
        const child = new HttpOperationBudget(30000, undefined, parent);
        try {
            const cell = new Int32Array(new SharedArrayBuffer(4));
            Atomics.wait(cell, 0, 0, 50);
            assert.throws(() => child.claimAdditionalDispatch(), { code: 'deadline' });
            assert.throws(() => parent.remainingMs(), { code: 'deadline' });
            assert.equal(retries.remaining(), 2);
        } finally {
            child.close();
            parent.close();
        }
    });
});
