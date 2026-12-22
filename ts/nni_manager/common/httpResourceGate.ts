// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { addAbortListener } from 'node:events';

const dimensions = ['exchanges', 'azureBytes', 'kubeRequestBytes', 'kubeResponseBytes'] as const;
type Dimension = typeof dimensions[number];
export type ResourceVector = Record<Dimension, number>;
export type ResourceRequest = Partial<ResourceVector>;

const MiB = 1024 * 1024;
export const transportCapacity: Readonly<ResourceVector> = Object.freeze({
    exchanges: 8,
    azureBytes: 32 * MiB,
    kubeRequestBytes: 64 * MiB,
    kubeResponseBytes: 64 * MiB
});
export const transportQueueLimit = 64;

type ResourceErrorCode = 'invalid' | 'capacity' | 'queue-full' | 'cancelled';
const errorMessages: Record<ResourceErrorCode, string> = {
    invalid: 'Invalid transport resource request',
    capacity: 'Transport resource request exceeds capacity',
    'queue-full': 'Transport resource queue is full',
    cancelled: 'Transport resource acquisition cancelled'
};

export class TransportResourceError extends Error {
    constructor(public readonly code: ResourceErrorCode) {
        super(errorMessages[code]);
        this.name = 'TransportResourceError';
    }
}

export interface ResourceLease {
    release(): void;
}

interface Waiter {
    requested: Readonly<ResourceVector>;
    signal?: AbortSignal;
    unsubscribe?: () => void;
    resolve: (lease: ResourceLease) => void;
    reject: (error: TransportResourceError) => void;
}

function zero(): ResourceVector {
    return { exchanges: 0, azureBytes: 0, kubeRequestBytes: 0, kubeResponseBytes: 0 };
}

function checkedVector(input: ResourceRequest): ResourceVector {
    if (typeof input !== 'object' || input === null || Array.isArray(input) ||
        Reflect.ownKeys(input).some(key => !dimensions.some(dimension => dimension === key))) {
        throw new TransportResourceError('invalid');
    }
    const result = zero();
    for (const key of dimensions) {
        const value = Object.hasOwn(input, key) ? input[key] : 0;
        if (typeof value !== 'number' || !Number.isSafeInteger(value) || value < 0) {
            throw new TransportResourceError('invalid');
        }
        result[key] = value;
    }
    return result;
}

/**
 * Atomic, bounded FIFO reservation gate. The adapter integration must share
 * one gate per manager and reserve its complete required vector before use;
 * callers must not hold one lease while waiting for a dependent lease.
 * A granted lease belongs to the caller until actual cleanup completes.
 * Abort cancels a queued acquisition, not an already-owned resource.
 */
export class TransportResourceGate {
    private readonly capacity: Readonly<ResourceVector>;
    private readonly queueLimit: number;
    private readonly used = zero();
    private readonly pending: Waiter[] = [];

    constructor(capacity: Readonly<ResourceVector> = transportCapacity, queueLimit = transportQueueLimit) {
        const checked = checkedVector(capacity);
        if (dimensions.some(key => checked[key] === 0) ||
            !Number.isSafeInteger(queueLimit) || queueLimit < 0) {
            throw new TransportResourceError('invalid');
        }
        this.capacity = Object.freeze(checked);
        this.queueLimit = queueLimit;
    }

    public snapshot(): { reserved: ResourceVector; waiting: number } {
        return { reserved: { ...this.used }, waiting: this.pending.length };
    }

    public async acquire(request: ResourceRequest, signal?: AbortSignal): Promise<ResourceLease> {
        const requested = checkedVector(request);
        if (dimensions.every(key => requested[key] === 0)) {
            throw new TransportResourceError('invalid');
        }
        if (dimensions.some(key => requested[key] > this.capacity[key])) {
            throw new TransportResourceError('capacity');
        }
        if (signal?.aborted) {
            throw new TransportResourceError('cancelled');
        }
        if (this.pending.length === 0 && this.fits(requested)) {
            return this.grant(requested);
        }
        if (this.pending.length >= this.queueLimit) {
            throw new TransportResourceError('queue-full');
        }
        return new Promise<ResourceLease>((resolve, reject) => {
            const waiter: Waiter = { requested, signal, resolve, reject };
            this.pending.push(waiter);
            if (signal) {
                const subscription = addAbortListener(signal, () => this.cancel(waiter));
                waiter.unsubscribe = (): void => subscription[Symbol.dispose]();
                if (signal.aborted) {
                    this.cancel(waiter);
                }
            }
        });
    }

    private fits(requested: Readonly<ResourceVector>): boolean {
        return dimensions.every(key => requested[key] <= this.capacity[key] - this.used[key]);
    }

    private grant(requested: Readonly<ResourceVector>): ResourceLease {
        for (const key of dimensions) {
            this.used[key] += requested[key];
        }
        let released = false;
        return Object.freeze({
            release: (): void => {
                if (!released) {
                    released = true;
                    for (const key of dimensions) {
                        this.used[key] -= requested[key];
                    }
                    this.drain();
                }
            }
        });
    }

    private cancel(waiter: Waiter): void {
        const index = this.pending.indexOf(waiter);
        if (index >= 0) {
            this.pending.splice(index, 1);
            waiter.unsubscribe?.();
            waiter.reject(new TransportResourceError('cancelled'));
            this.drain();
        }
    }

    private drain(): void {
        while (this.pending.length > 0) {
            const waiter = this.pending[0];
            if (waiter.signal?.aborted) {
                this.pending.shift();
                waiter.unsubscribe?.();
                waiter.reject(new TransportResourceError('cancelled'));
            } else if (this.fits(waiter.requested)) {
                this.pending.shift();
                waiter.unsubscribe?.();
                waiter.resolve(this.grant(waiter.requested));
            } else {
                return;
            }
        }
    }
}
