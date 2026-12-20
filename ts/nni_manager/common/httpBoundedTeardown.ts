// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { performance } from 'node:perf_hooks';
import { Readable } from 'node:stream';

import { HttpBudgetError } from './httpOperationBudget';
import { HttpBodyError } from './httpBoundedJson';
import { HttpPhaseError } from './httpPhaseTimer';
import { HttpOwnershipError, ResponseDisposition, ResponseOwnershipRegistry, ResponseTeardown } from './httpResponseOwnership';

export interface ResponseDispatcher {
    close(): Promise<void>;
    destroy(): Promise<void>;
}

type TeardownCode = 'invalid' | 'timeout' | 'failed';
const teardownMessages: Record<TeardownCode, string> = {
    invalid: 'Invalid HTTP teardown configuration',
    timeout: 'HTTP transport teardown deadline exceeded',
    failed: 'HTTP transport teardown failed'
};

export class HttpTeardownError extends Error {
    constructor(public readonly code: TeardownCode) {
        super(teardownMessages[code]);
        this.name = 'HttpTeardownError';
    }
}

/**
 * The owned stream must emit close when actually quiescent (emitClose: true).
 * A dispatcher is dedicated to this exchange, not shared with other owners.
 * All cleanup starts before waiting for either result. Timeout or failure
 * never proves quiescence: the ownership registry must retain the lease.
 * A late settlement is observed but cannot turn failure into success.
 * Opt in to a per-destruction error marker only for a transport known to
 * report deliberate abort through the stream error event. Suppress only the
 * exact marker object we passed to destroy, never another error or timeout.
 */
export function boundedResponseTeardown(
    body: () => Readable | undefined,
    dispatcher: ResponseDispatcher,
    timeoutMs: number,
    markIntentionalAbort = false
): ResponseTeardown {
    if (!Number.isSafeInteger(timeoutMs) || timeoutMs <= 0 || timeoutMs > 2_147_483_647) {
        throw new HttpTeardownError('invalid');
    }
    return async (mode: ResponseDisposition): Promise<void> => {
        const deadline = performance.now() + timeoutMs;
        let timer: ReturnType<typeof setTimeout> | undefined;
        const timeout = new Promise<never>((_resolve, reject) => {
            timer = setTimeout((): void => reject(new HttpTeardownError('timeout')), timeoutMs);
        });
        // Both tasks are observed even if either rejects or the timer wins.
        const stream = Promise.resolve().then(async (): Promise<void> => {
            const readable = body();
            if (readable === undefined) {
                return;
            }
            if (mode === 'complete' && !readable.readableEnded) {
                // Refuse to report success for a partially consumed response.
                await closeReadable(readable);
                throw new HttpTeardownError('failed');
            }
            await closeReadable(readable, mode === 'abort' && markIntentionalAbort);
        });
        const transport = Promise.resolve().then(async (): Promise<void> => {
            if (mode === 'abort') {
                await dispatcher.destroy();
            } else {
                await dispatcher.close();
            }
        });
        const all = Promise.allSettled([stream, transport]);
        try {
            const results = await Promise.race([all, timeout]);
            if (performance.now() >= deadline) {
                throw new HttpTeardownError('timeout');
            }
            if (results.some(result => result.status === 'rejected')) {
                throw new HttpTeardownError('failed');
            }
        } finally {
            if (timer !== undefined) {
                clearTimeout(timer);
            }
        }
    };
}

function closeReadable(readable: Readable, markIntentionalAbort = false): Promise<void> {
    if (readable.closed) {
        return Promise.resolve();
    }
    return new Promise<void>((resolve, reject) => {
        // Observe destroy errors through actual close. An error is not itself
        // proof that the underlying resource has stopped.
        let failed = false;
        const marker = markIntentionalAbort && !readable.destroyed ? new Error('HTTP response intentionally aborted') : undefined;
        const onError = (error: unknown): void => {
            if (marker === undefined || error !== marker) {
                failed = true;
            }
        };
        const onClose = (): void => {
            readable.removeListener('error', onError);
            if (failed) {
                reject(new HttpTeardownError('failed'));
            } else {
                resolve();
            }
        };
        readable.on('error', onError);
        readable.once('close', onClose);
        try {
            readable.destroy(marker);
        } catch {
            failed = true;
            // Keep observing until close; the outer deadline is still finite.
        }
    });
}

type PrimaryCode = 'cancelled' | 'deadline' | 'retry-exhausted' | 'body-limit' |
    'invalid-utf8' | 'invalid-json' | 'operation-failed' |
    'connect-timeout' | 'headers-timeout' | 'body-idle-timeout';

function primaryCode(error: unknown): PrimaryCode {
    if (error instanceof HttpBudgetError &&
        (error.code === 'cancelled' || error.code === 'deadline' || error.code === 'retry-exhausted')) {
        return error.code;
    }
    if (error instanceof HttpPhaseError &&
        (error.code === 'connect-timeout' || error.code === 'headers-timeout' || error.code === 'body-idle-timeout')) {
        return error.code;
    }
    if (error instanceof HttpBodyError &&
        (error.code === 'body-limit' || error.code === 'invalid-utf8' || error.code === 'invalid-json')) {
        return error.code;
    }
    return 'operation-failed';
}

export class HttpOperationFailure extends Error {
    constructor(public readonly primary: PrimaryCode | undefined, public readonly failedOwners: number) {
        super(primary !== undefined ? 'HTTP operation failed' : 'HTTP operation cleanup failed');
        this.name = 'HttpOperationFailure';
    }
}

/**
 * Preserve a safe primary failure classification when cleanup also fails.
 * Never retain raw thrown objects or their messages. The callback must await
 * all started work and transfer any returned body ownership before returning.
 * This wrapper is for operations that finish all owned responses in scope.
 */
export async function finishOwnedOperation<T>(
    registry: ResponseOwnershipRegistry,
    operation: () => Promise<T>
): Promise<T> {
    let result: T;
    let primary: PrimaryCode | undefined;
    try {
        result = await operation();
    } catch (error) {
        primary = primaryCode(error);
    }
    let failedOwners = 0;
    try {
        await registry.close();
    } catch (error) {
        failedOwners = error instanceof HttpOwnershipError && error.failedOwners > 0 ? error.failedOwners : 1;
    }
    if (primary !== undefined || failedOwners !== 0) {
        throw new HttpOperationFailure(primary, failedOwners);
    }
    return result!;
}
