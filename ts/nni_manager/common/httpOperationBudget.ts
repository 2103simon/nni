// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { addAbortListener } from 'node:events';
import { performance } from 'node:perf_hooks';

export const operationTimeouts = Object.freeze({
    connect: 10_000,
    headers: 30_000,
    bodyIdle: 30_000,
    metadata: 120_000,
    exec: 30_000,
    oidcRefresh: 60_000,
    file: 30 * 60_000
});
export const defaultAdditionalDispatches = 2;

type BudgetErrorCode = 'invalid' | 'cancelled' | 'deadline' | 'closed' | 'retry-exhausted';
const messages: Record<BudgetErrorCode, string> = {
    invalid: 'Invalid HTTP operation budget',
    cancelled: 'HTTP operation cancelled',
    deadline: 'HTTP operation deadline exceeded',
    closed: 'HTTP operation closed',
    'retry-exhausted': 'HTTP additional dispatch allowance exhausted'
};

export class HttpBudgetError extends Error {
    constructor(public readonly code: BudgetErrorCode) {
        super(messages[code]);
        this.name = 'HttpBudgetError';
    }
}

function validateDuration(ms: number): void {
    // Node timers cannot safely represent a larger interval.
    if (!Number.isSafeInteger(ms) || ms <= 0 || ms > 2_147_483_647) {
        throw new HttpBudgetError('invalid');
    }
}

/**
 * Shared by all participants of one logical operation. Initial independent
 * requests do not consume it. A retry or auth replay consumes one claim before
 * dispatch; claims are never refunded. This does not decide replay safety.
 */
export class AdditionalDispatchBudget {
    private available: number;

    constructor(limit = defaultAdditionalDispatches) {
        if (!Number.isSafeInteger(limit) || limit < 0) {
            throw new HttpBudgetError('invalid');
        }
        this.available = limit;
    }

    public remaining(): number {
        return this.available;
    }

    public claim(): void {
        if (this.available === 0) {
            throw new HttpBudgetError('retry-exhausted');
        }
        this.available--;
    }
}

/**
 * An absolute monotonic operation deadline. Construct before queueing.
 * Pass the parent budget itself for nested operations: its absolute deadline
 * and additional-dispatch allowance are inherited. An external AbortSignal
 * supplies cancellation only;
 * caller-owned leases still require cleanup after abort. Close in finally
 * after all owned work has settled. No raw parent abort reason is propagated.
 */
export class HttpOperationBudget {
    private readonly controller = new AbortController();
    private readonly deadline: number;
    private readonly retries: AdditionalDispatchBudget;
    private timer?: ReturnType<typeof setTimeout>;
    private subscription?: ReturnType<typeof addAbortListener>;
    private failure?: BudgetErrorCode;

    constructor(
        durationMs: number,
        retries?: AdditionalDispatchBudget,
        parent?: AbortSignal | HttpOperationBudget
    ) {
        validateDuration(durationMs);
        const parentBudget = parent instanceof HttpOperationBudget ? parent : undefined;
        if (parentBudget && retries !== undefined && retries !== parentBudget.retries) {
            throw new HttpBudgetError('invalid');
        }
        this.retries = parentBudget?.retries ?? retries ?? new AdditionalDispatchBudget();
        this.deadline = Math.min(performance.now() + durationMs, parentBudget?.deadline ?? Infinity);
        const parentSignal = parent instanceof HttpOperationBudget ? parent.signal : parent;
        if (parentSignal?.aborted) {
            this.stop('cancelled');
        } else {
            if (parentSignal) {
                this.subscription = addAbortListener(parentSignal, (): void => this.stop('cancelled'));
                if (parentSignal.aborted) {
                    this.stop('cancelled');
                }
            }
            this.arm();
        }
    }

    public get signal(): AbortSignal {
        return this.controller.signal;
    }

    public remainingMs(): number {
        const remaining = this.deadline - performance.now();
        if (!this.failure && remaining <= 0) {
            this.stop('deadline');
        }
        if (this.failure) {
            throw new HttpBudgetError(this.failure);
        }
        return Math.ceil(remaining);
    }

    public phaseTimeout(maxMs: number): number {
        validateDuration(maxMs);
        return Math.min(maxMs, this.remainingMs());
    }

    public remainingAdditionalDispatches(): number {
        return this.retries.remaining();
    }

    public claimAdditionalDispatch(): void {
        this.remainingMs();
        this.retries.claim();
    }

    public close(): void {
        this.stop('closed');
    }

    private arm(): void {
        if (this.failure) {
            return;
        }
        const remaining = this.deadline - performance.now();
        if (remaining <= 0) {
            this.stop('deadline');
        } else {
            this.timer = setTimeout((): void => this.arm(), Math.ceil(remaining));
        }
    }

    private stop(code: BudgetErrorCode): void {
        if (this.failure) {
            return;
        }
        this.failure = code;
        if (this.timer !== undefined) {
            clearTimeout(this.timer);
            this.timer = undefined;
        }
        this.subscription?.[Symbol.dispose]();
        this.subscription = undefined;
        this.controller.abort(new HttpBudgetError(code));
    }
}
