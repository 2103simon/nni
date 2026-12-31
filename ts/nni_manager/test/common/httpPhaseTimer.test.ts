// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { strict as assert } from 'node:assert';
import { getEventListeners } from 'node:events';
import { describe, it } from 'mocha';

import { HttpOperationBudget } from '../../common/httpOperationBudget';
import { HttpPhaseTimer } from '../../common/httpPhaseTimer';

const generous = { connect: 1000, headers: 1000, bodyIdle: 1000 };

function blocked(ms: number): void {
    Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms);
}

async function aborted(signal: AbortSignal): Promise<void> {
    if (!signal.aborted) {
        await new Promise<void>(resolve => signal.addEventListener('abort', () => resolve(), { once: true }));
    }
}

describe('HTTP phase timer', () => {
    it('rejects invalid finite phase limits before installing listeners', () => {
        const budget = new HttpOperationBudget(1000);
        try {
            for (const value of [0, -1, 0.5, Infinity, NaN, 2147483648]) {
                assert.throws(() => new HttpPhaseTimer(budget, { ...generous, headers: value }), { code: 'invalid' });
            }
            assert.equal(getEventListeners(budget.signal, 'abort').length, 0);
        } finally {
            budget.close();
        }
    });

    it('advances phases in order and removes listeners on completion', () => {
        const budget = new HttpOperationBudget(1000);
        const phase = new HttpPhaseTimer(budget, generous);
        try {
            assert.equal(getEventListeners(budget.signal, 'abort').length, 1);
            phase.connected();
            phase.headersReceived();
            phase.bodyProgress(1);
            phase.complete();
            phase.close();
            assert.equal(phase.signal.aborted, false);
            assert.equal(budget.signal.aborted, false);
            assert.equal(getEventListeners(budget.signal, 'abort').length, 0);
            assert.throws(() => phase.check(), { code: 'closed' });
        } finally {
            phase.close();
            budget.close();
        }
    });

    it('rejects out-of-order transitions and invalid progress', () => {
        const budget = new HttpOperationBudget(1000);
        const phase = new HttpPhaseTimer(budget, generous);
        try {
            assert.throws(() => phase.headersReceived(), { code: 'invalid-transition' });
            assert.throws(() => phase.complete(), { code: 'invalid-transition' });
            phase.connected();
            assert.throws(() => phase.connected(), { code: 'invalid-transition' });
            assert.throws(() => phase.bodyProgress(1), { code: 'invalid-transition' });
            phase.headersReceived();
            for (const value of [-1, 0.5, NaN, Infinity]) {
                assert.throws(() => phase.bodyProgress(value), { code: 'invalid' });
            }
            phase.complete();
        } finally {
            phase.close();
            budget.close();
        }
    });

    it('aborts on connection timeout', async () => {
        const budget = new HttpOperationBudget(1000);
        const phase = new HttpPhaseTimer(budget, { ...generous, connect: 20 });
        try {
            await aborted(phase.signal);
            assert.equal(phase.signal.reason.code, 'connect-timeout');
            assert.throws(() => phase.connected(), { code: 'connect-timeout' });
        } finally {
            phase.close();
            budget.close();
        }
    });

    it('aborts on headers timeout', async () => {
        const budget = new HttpOperationBudget(1000);
        const phase = new HttpPhaseTimer(budget, { ...generous, headers: 20 });
        try {
            phase.connected();
            await aborted(phase.signal);
            assert.equal(phase.signal.reason.code, 'headers-timeout');
            assert.throws(() => phase.headersReceived(), { code: 'headers-timeout' });
        } finally {
            phase.close();
            budget.close();
        }
    });

    it('aborts an idle body even without a progress callback', async () => {
        const budget = new HttpOperationBudget(1000);
        const phase = new HttpPhaseTimer(budget, { ...generous, bodyIdle: 20 });
        try {
            phase.connected();
            phase.headersReceived();
            await aborted(phase.signal);
            assert.equal(phase.signal.reason.code, 'body-idle-timeout');
            assert.throws(() => phase.complete(), { code: 'body-idle-timeout' });
        } finally {
            phase.close();
            budget.close();
        }
    });

    it('resets body idle only on positive byte progress', () => {
        const budget = new HttpOperationBudget(5000);
        const phase = new HttpPhaseTimer(budget, { ...generous, bodyIdle: 200 });
        try {
            phase.connected();
            phase.headersReceived();
            blocked(120);
            phase.bodyProgress(1);
            blocked(120);
            phase.check();
            phase.bodyProgress(0);
            blocked(120);
            assert.throws(() => phase.check(), { code: 'body-idle-timeout' });
        } finally {
            phase.close();
            budget.close();
        }
    });

    it('does not allow a late progress event to revive an expired body', () => {
        const budget = new HttpOperationBudget(1000);
        const phase = new HttpPhaseTimer(budget, { ...generous, bodyIdle: 20 });
        try {
            phase.connected();
            phase.headersReceived();
            blocked(50);
            assert.throws(() => phase.bodyProgress(1), { code: 'body-idle-timeout' });
            assert.equal(phase.signal.reason.code, 'body-idle-timeout');
        } finally {
            phase.close();
            budget.close();
        }
    });

    it('detects a late connect event before a delayed timer callback', () => {
        const budget = new HttpOperationBudget(1000);
        const phase = new HttpPhaseTimer(budget, { ...generous, connect: 20 });
        try {
            blocked(50);
            assert.throws(() => phase.connected(), { code: 'connect-timeout' });
        } finally {
            phase.close();
            budget.close();
        }
    });

    it('cannot extend the absolute operation deadline by changing phases', async () => {
        const budget = new HttpOperationBudget(30);
        const phase = new HttpPhaseTimer(budget, generous);
        try {
            phase.connected();
            phase.headersReceived();
            phase.bodyProgress(1);
            await aborted(phase.signal);
            assert.equal(phase.signal.reason.code, 'deadline');
        } finally {
            phase.close();
            budget.close();
        }
    });

    it('sanitizes parent cancellation even when event propagation is stopped', () => {
        const caller = new AbortController();
        const budget = new HttpOperationBudget(1000, undefined, caller.signal);
        budget.signal.addEventListener('abort', event => event.stopImmediatePropagation());
        const baseline = getEventListeners(budget.signal, 'abort').length;
        const phase = new HttpPhaseTimer(budget, generous);
        try {
            caller.abort('synthetic-secret');
            assert.equal(phase.signal.reason.code, 'cancelled');
            assert.ok(!phase.signal.reason.message.includes('synthetic-secret'));
            assert.equal(phase.signal.reason.cause, undefined);
            assert.equal(getEventListeners(budget.signal, 'abort').length, baseline);
        } finally {
            phase.close();
            budget.close();
        }
    });

    it('handles an already cancelled budget and idempotent close', () => {
        const caller = new AbortController();
        caller.abort('synthetic-secret');
        const budget = new HttpOperationBudget(1000, undefined, caller.signal);
        const phase = new HttpPhaseTimer(budget, generous);
        try {
            assert.equal(phase.signal.reason.code, 'cancelled');
            phase.close();
            phase.close();
            assert.equal(phase.signal.reason.code, 'cancelled');
            assert.equal(getEventListeners(budget.signal, 'abort').length, 0);
        } finally {
            phase.close();
            budget.close();
        }
    });

    it('closes without cancelling the parent or leaving a listener', () => {
        const budget = new HttpOperationBudget(1000);
        const phase = new HttpPhaseTimer(budget, generous);
        try {
            phase.close();
            phase.close();
            assert.equal(phase.signal.reason.code, 'closed');
            assert.equal(budget.signal.aborted, false);
            assert.equal(getEventListeners(budget.signal, 'abort').length, 0);
        } finally {
            phase.close();
            budget.close();
        }
    });
});
