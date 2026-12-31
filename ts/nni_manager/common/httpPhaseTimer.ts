// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { addAbortListener } from 'node:events';
import { performance } from 'node:perf_hooks';

import { HttpBudgetError, HttpOperationBudget, operationTimeouts } from './httpOperationBudget';

type ActivePhase = 'connect' | 'headers' | 'bodyIdle';
export type PhaseLimits = Readonly<Record<ActivePhase, number>>;
type PhaseCode = 'invalid' | 'invalid-transition' | 'closed' | 'cancelled' | 'deadline' |
    'connect-timeout' | 'headers-timeout' | 'body-idle-timeout';
const messages: Record<PhaseCode, string> = {
    invalid: 'Invalid HTTP phase limit or progress',
    'invalid-transition': 'Invalid HTTP phase transition',
    closed: 'HTTP phase timer closed',
    cancelled: 'HTTP phase cancelled',
    deadline: 'HTTP operation deadline exceeded',
    'connect-timeout': 'HTTP connection establishment timed out',
    'headers-timeout': 'HTTP response headers timed out',
    'body-idle-timeout': 'HTTP response body became idle'
};
const timeoutCodes: Record<ActivePhase, PhaseCode> = {
    connect: 'connect-timeout', headers: 'headers-timeout', bodyIdle: 'body-idle-timeout'
};

export class HttpPhaseError extends Error {
    constructor(public readonly code: PhaseCode) {
        super(messages[code]);
        this.name = 'HttpPhaseError';
    }
}

/**
 * Start after queue acquisition and before dispatch. The adapter must supply
 * actual connect (including TLS), headers and positive body progress events,
 * use signal to cancel the transport, and perform ownership cleanup separately.
 * All phases share the operation's absolute monotonic deadline. A progress
 * event received after expiry cannot revive the timer. Closing does not close
 * the parent budget or release any resource lease.
 */
export class HttpPhaseTimer {
    private readonly controller = new AbortController();
    private readonly limits: PhaseLimits;
    private phase: ActivePhase = 'connect';
    private deadline: number;
    private timer?: ReturnType<typeof setTimeout>;
    private subscription?: ReturnType<typeof addAbortListener>;
    private failure?: PhaseCode;
    private finished = false;

    constructor(private readonly budget: HttpOperationBudget, limits: PhaseLimits = operationTimeouts) {
        const { connect, headers, bodyIdle } = limits;
        if ([connect, headers, bodyIdle].some(ms => !Number.isSafeInteger(ms) || ms <= 0 || ms > 2_147_483_647)) {
            throw new HttpPhaseError('invalid');
        }
        this.limits = Object.freeze({ connect, headers, bodyIdle });
        this.deadline = performance.now() + connect;
        if (!this.checkParent()) {
            return;
        }
        this.subscription = addAbortListener(budget.signal, (): void => {
            this.checkParent();
        });
        this.arm();
    }

    public get signal(): AbortSignal {
        return this.controller.signal;
    }

    public check(): void {
        if (this.finished) {
            throw new HttpPhaseError('closed');
        }
        if (!this.failure && this.checkParent() && performance.now() >= this.deadline) {
            this.stop(timeoutCodes[this.phase]);
        }
        if (this.failure) {
            throw new HttpPhaseError(this.failure);
        }
    }

    public connected(): void {
        this.advance('connect', 'headers');
    }

    public headersReceived(): void {
        this.advance('headers', 'bodyIdle');
    }

    public bodyProgress(bytes: number): void {
        this.check();
        if (this.phase !== 'bodyIdle') {
            throw new HttpPhaseError('invalid-transition');
        }
        if (!Number.isSafeInteger(bytes) || bytes < 0) {
            throw new HttpPhaseError('invalid');
        }
        if (bytes > 0) {
            this.deadline = performance.now() + this.limits.bodyIdle;
            this.arm();
        }
    }

    public complete(): void {
        this.check();
        if (this.phase !== 'bodyIdle') {
            throw new HttpPhaseError('invalid-transition');
        }
        this.finished = true;
        this.clear();
    }

    public close(): void {
        if (!this.finished) {
            this.stop('closed');
        }
    }

    private advance(from: ActivePhase, to: ActivePhase): void {
        this.check();
        if (this.phase !== from) {
            throw new HttpPhaseError('invalid-transition');
        }
        this.phase = to;
        this.deadline = performance.now() + this.limits[to];
        this.arm();
    }

    private checkParent(): boolean {
        try {
            this.budget.remainingMs();
            return true;
        } catch (error) {
            const code = error instanceof HttpBudgetError && error.code === 'deadline' ? 'deadline' :
                error instanceof HttpBudgetError && error.code === 'closed' ? 'closed' : 'cancelled';
            this.stop(code);
            return false;
        }
    }

    private arm(): void {
        if (this.timer !== undefined) {
            clearTimeout(this.timer);
            this.timer = undefined;
        }
        if (this.failure || this.finished || !this.checkParent()) {
            return;
        }
        const remaining = this.deadline - performance.now();
        if (remaining <= 0) {
            this.stop(timeoutCodes[this.phase]);
            return;
        }
        this.timer = setTimeout((): void => this.arm(), Math.ceil(remaining));
    }

    private clear(): void {
        if (this.timer !== undefined) {
            clearTimeout(this.timer);
            this.timer = undefined;
        }
        this.subscription?.[Symbol.dispose]();
        this.subscription = undefined;
    }

    private stop(code: PhaseCode): void {
        if (this.failure || this.finished) {
            return;
        }
        this.failure = code;
        this.clear();
        this.controller.abort(new HttpPhaseError(code));
    }
}
