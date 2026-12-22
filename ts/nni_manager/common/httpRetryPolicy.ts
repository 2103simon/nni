// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { setTimeout as sleep } from 'node:timers/promises';

import { HttpBudgetError, HttpOperationBudget } from './httpOperationBudget';

export type ReplaySafety = 'read-only' | 'verified-idempotent' | 'unsafe';
export type RetryReason = 'transient' | 'auth-401' | 'terminal' | 'etag-changed';

export interface RetryInput {
    safety: ReplaySafety;
    reason: RetryReason;
    authReplayUsed: boolean;
    remainingDispatches: number;
    retryOrdinal: number;
    remainingMs: number;
    retryAfter?: string;
    wallNowMs: number;
    random: number;
}

export interface BackoffPolicy {
    baseMs: number;
    capMs: number;
}

function integer(value: number, min: number, max = Number.MAX_SAFE_INTEGER): boolean {
    return Number.isSafeInteger(value) && value >= min && value <= max;
}

// Only accept delay-seconds or canonical IMF-fixdate. A malformed hint
// is ignored; a valid hint above the configured/deadline bound is terminal.
function retryAfterMs(value: string | undefined, now: number): number {
    if (value === undefined) {
        return 0;
    }
    const raw = value.trim();
    if (/^[0-9]+$/.test(raw)) {
        const seconds = Number(raw);
        return seconds <= Number.MAX_SAFE_INTEGER / 1000 ? seconds * 1000 : Infinity;
    }
    const date = Date.parse(raw);
    if (Number.isFinite(date) && new Date(date).toUTCString() === raw) {
        return Math.max(0, date - now);
    }
    return 0;
}

/**
 * Pure planning only: adapter must classify failure and prove replay safety,
 * finish all previous response cleanup, use current shared allowance and claim
 * exactly once before each additional dispatch. A plan is not authorization
 * to dispatch. No implicit retry, redirect, or mutation replay by method name.
 * Backoff parameters are explicitly supplied; no deployment default selected.
 */
export function planRetry(input: RetryInput, policy: BackoffPolicy): number | undefined {
    if (!integer(policy.baseMs, 1, 2147483647) || !integer(policy.capMs, policy.baseMs, 2147483647) ||
        !integer(input.remainingDispatches, 0) || !integer(input.retryOrdinal, 0) ||
        !integer(input.remainingMs, 0, 2147483647) || !integer(input.wallNowMs, 0) ||
        !Number.isFinite(input.random) || input.random < 0 || input.random >= 1 ||
        typeof input.authReplayUsed !== 'boolean' ||
        (input.retryAfter !== undefined && typeof input.retryAfter !== 'string')) {
        throw new HttpBudgetError('invalid');
    }
    if (input.safety !== 'read-only' && input.safety !== 'verified-idempotent') {
        return undefined;
    }
    if (input.remainingDispatches === 0 || input.remainingMs === 0 ||
        (input.reason !== 'transient' && input.reason !== 'auth-401') ||
        (input.reason === 'auth-401' && input.authReplayUsed)) {
        return undefined;
    }
    const ceiling = Math.min(policy.capMs, policy.baseMs * 2 ** Math.min(input.retryOrdinal, 31));
    const jittered = Math.floor(input.random * ceiling);
    const delay = Math.max(jittered, retryAfterMs(input.retryAfter, input.wallNowMs));
    return delay <= policy.capMs && delay < input.remainingMs ? delay : undefined;
}

/**
 * Wait only for an already eligible plan, outside transport leases.
 * Caller must recheck replay safety and claim the shared allowance after
 * waiting and immediately before dispatch. No claim is made by this helper.
 */
export async function waitForRetry(delay: number, budget: HttpOperationBudget): Promise<void> {
    if (!integer(delay, 0, 2147483647)) {
        throw new HttpBudgetError('invalid');
    }
    if (delay >= budget.remainingMs()) {
        throw new HttpBudgetError('deadline');
    }
    if (delay > 0) {
        try {
            await sleep(delay, undefined, { signal: budget.signal });
        } catch {
            // Recover only the parent's sanitized terminal classification.
            budget.remainingMs();
            throw new HttpBudgetError('cancelled');
        }
    }
    budget.remainingMs();
}
