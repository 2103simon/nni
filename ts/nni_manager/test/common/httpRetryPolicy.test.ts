// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { strict as assert } from 'node:assert';
import { describe, it } from 'mocha';

import { AdditionalDispatchBudget, HttpOperationBudget } from '../../common/httpOperationBudget';
import { planRetry, RetryInput, waitForRetry } from '../../common/httpRetryPolicy';

const policy = { baseMs: 100, capMs: 400 };
const now = Date.UTC(2026, 0, 1);
function input(change: Partial<RetryInput> = {}): RetryInput {
    return {
        safety: 'read-only', reason: 'transient', authReplayUsed: false,
        remainingDispatches: 2, retryOrdinal: 0, remainingMs: 1000,
        wallNowMs: now, random: 0.5, ...change
    };
}

describe('HTTP retry policy', () => {
    it('uses capped exponential jitter for explicitly eligible operations', () => {
        assert.equal(planRetry(input(), policy), 50);
        assert.equal(planRetry(input({ retryOrdinal: 1 }), policy), 100);
        assert.equal(planRetry(input({ retryOrdinal: 2 }), policy), 200);
        assert.equal(planRetry(input({ retryOrdinal: Number.MAX_SAFE_INTEGER }), policy), 200);
        assert.equal(planRetry(input({ safety: 'verified-idempotent', random: 0 }), policy), 0);
    });

    it('refuses unsafe replay even when an allowance remains', () => {
        assert.equal(planRetry(input({ safety: 'unsafe' }), policy), undefined);
        assert.equal(planRetry(input({ safety: 'unsafe', reason: 'auth-401' }), policy), undefined);
    });

    it('treats changed identity and terminal failures as non-retryable', () => {
        for (const reason of ['etag-changed', 'terminal'] as const) {
            assert.equal(planRetry(input({ reason }), policy), undefined);
        }
    });

    it('allows at most one eligible authentication replay', () => {
        assert.equal(planRetry(input({ reason: 'auth-401' }), policy), 50);
        assert.equal(planRetry(input({ reason: 'auth-401', authReplayUsed: true }), policy), undefined);
    });

    it('does not plan a terminal wait when allowance or deadline is exhausted', () => {
        assert.equal(planRetry(input({ remainingDispatches: 0 }), policy), undefined);
        assert.equal(planRetry(input({ remainingMs: 0 }), policy), undefined);
        assert.equal(planRetry(input({ remainingMs: 50 }), policy), undefined);
    });

    it('honors valid delay-seconds and HTTP date without shortening them', () => {
        const long = { baseMs: 100, capMs: 4000 };
        assert.equal(planRetry(input({ retryAfter: '2', remainingMs: 3000 }), long), 2000);
        const date = new Date(now + 2000).toUTCString();
        assert.equal(planRetry(input({ retryAfter: date, remainingMs: 3000 }), long), 2000);
        assert.equal(planRetry(input({ retryAfter: '0' }), policy), 50);
        assert.equal(planRetry(input({ retryAfter: new Date(now - 1000).toUTCString() }), policy), 50);
    });

    it('refuses a valid Retry-After that cannot fit the cap or deadline', () => {
        assert.equal(planRetry(input({ retryAfter: '1' }), policy), undefined);
        assert.equal(planRetry(input({ retryAfter: '1' }), { baseMs: 100, capMs: 2000 }), undefined);
        assert.equal(planRetry(input({ retryAfter: '999999999999999999999999999' }), policy), undefined);
    });

    it('ignores malformed retry hints rather than accepting arbitrary date syntax', () => {
        for (const retryAfter of ['-1', '1.5', '2e3', '2026-01-01', 'synthetic-secret']) {
            assert.equal(planRetry(input({ retryAfter }), policy), 50);
        }
    });

    it('rejects invalid finite planning inputs', () => {
        assert.throws(() => planRetry(input(), { baseMs: 0, capMs: 400 }), { code: 'invalid' });
        assert.throws(() => planRetry(input(), { baseMs: 500, capMs: 400 }), { code: 'invalid' });
        for (const change of [{ random: 1 }, { random: NaN }, { retryOrdinal: -1 },
            { remainingDispatches: 0.5 }, { remainingMs: Infinity }, { wallNowMs: -1 }]) {
            assert.throws(() => planRetry(input(change), policy), { code: 'invalid' });
        }
    });

    it('waits without spending the allowance before actual dispatch', async () => {
        const allowance = new AdditionalDispatchBudget();
        const budget = new HttpOperationBudget(1000, allowance);
        try {
            await waitForRetry(1, budget);
            await waitForRetry(0, budget);
            assert.equal(allowance.remaining(), 2);
            budget.claimAdditionalDispatch();
            assert.equal(allowance.remaining(), 1);
        } finally {
            budget.close();
        }
    });

    it('rejects a wait that would consume the entire remaining deadline', async () => {
        const budget = new HttpOperationBudget(1000);
        try {
            await assert.rejects(waitForRetry(1000, budget), { code: 'deadline' });
            await assert.rejects(waitForRetry(-1, budget), { code: 'invalid' });
        } finally {
            budget.close();
        }
    });

    it('cancels a pending backoff without leaking raw reasons or spending allowance', async () => {
        const caller = new AbortController();
        const allowance = new AdditionalDispatchBudget();
        const budget = new HttpOperationBudget(1000, allowance, caller.signal);
        try {
            const waiting = assert.rejects(waitForRetry(500, budget), { code: 'cancelled' });
            caller.abort('synthetic-secret');
            await waiting;
            assert.equal(allowance.remaining(), 2);
        } finally {
            budget.close();
        }
    });
});
