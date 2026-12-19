// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { ResourceLease } from './httpResourceGate';

export type ResponsePhase = 'created' | 'dispatched' | 'headers' | 'handed-off' |
    'disposing' | 'disposed' | 'cleanup-failed';
export type ResponseDisposition = 'complete' | 'abort';
export type ResponseTeardown = (disposition: ResponseDisposition) => Promise<void>;

type OwnerErrorCode = 'closed' | 'invalid-transition' | 'cleanup-failed';
const messages: Record<OwnerErrorCode, string> = {
    closed: 'HTTP response ownership registry is closed',
    'invalid-transition': 'Invalid HTTP response ownership transition',
    'cleanup-failed': 'HTTP response cleanup failed'
};

export class HttpOwnershipError extends Error {
    constructor(public readonly code: OwnerErrorCode, public readonly failedOwners = 0) {
        super(messages[code]);
        this.name = 'HttpOwnershipError';
    }
}

export interface ResponseOwner {
    phase(): ResponsePhase;
    dispatched(): void;
    headers(): void;
    handOff(): void;
    complete(): Promise<void>;
    abort(): Promise<void>;
}

/**
 * One logical operation's registry. Register before dispatch, including owners
 * that may never reach the SDK consumer. A successful registration transfers
 * the lease; if registration throws the caller still owns it.
 *
 * The adapter must supply teardown that settles only after its stream and
 * dispatcher are quiescent. Never release a lease merely on cancellation or
 * a rejected teardown: failed owners remain accounted for (fail closed).
 * Close stops new registrations and awaits all registered teardown promises.
 * A later integration gate must implement bounded actual transport teardown;
 * a pending teardown here is deliberately not treated as successful cleanup.
 */
export class ResponseOwnershipRegistry {
    private readonly owners = new Set<ResponseOwner>();
    private closed = false;
    private closing?: Promise<void>;

    public snapshot(): { closed: boolean; owned: number; failed: number } {
        return {
            closed: this.closed,
            owned: this.owners.size,
            failed: [...this.owners].filter(owner => owner.phase() === 'cleanup-failed').length
        };
    }

    public register(lease: ResourceLease, teardown: ResponseTeardown): ResponseOwner {
        if (this.closed) {
            throw new HttpOwnershipError('closed');
        }
        let phase: ResponsePhase = 'created';
        let disposal: Promise<void> | undefined;
        const transition = (from: ResponsePhase, to: ResponsePhase): void => {
            if (phase !== from) {
                throw new HttpOwnershipError('invalid-transition');
            }
            phase = to;
        };
        const dispose = (disposition: ResponseDisposition): Promise<void> => {
            if (disposal !== undefined) {
                return disposal;
            }
            if (disposition === 'complete' && phase !== 'headers' && phase !== 'handed-off') {
                return Promise.reject(new HttpOwnershipError('invalid-transition'));
            }
            phase = 'disposing';
            // Publish the promise before invoking teardown, even if it throws
            // synchronously. Competing terminal callers join the same cleanup.
            disposal = Promise.resolve().then(async (): Promise<void> => {
                try {
                    await teardown(disposition);
                    lease.release();
                    phase = 'disposed';
                    this.owners.delete(owner);
                } catch {
                    phase = 'cleanup-failed';
                    throw new HttpOwnershipError('cleanup-failed', 1);
                }
            });
            return disposal;
        };
        const owner: ResponseOwner = Object.freeze({
            phase: (): ResponsePhase => phase,
            dispatched: (): void => transition('created', 'dispatched'),
            headers: (): void => transition('dispatched', 'headers'),
            handOff: (): void => transition('headers', 'handed-off'),
            complete: (): Promise<void> => dispose('complete'),
            abort: (): Promise<void> => dispose('abort')
        });
        this.owners.add(owner);
        return owner;
    }

    public close(): Promise<void> {
        if (this.closing !== undefined) {
            return this.closing;
        }
        this.closed = true;
        const pending = [...this.owners].map(owner => owner.abort());
        this.closing = Promise.allSettled(pending).then((results): void => {
            const failed = results.filter(result => result.status === 'rejected').length;
            if (failed > 0) {
                throw new HttpOwnershipError('cleanup-failed', failed);
            }
        });
        return this.closing;
    }
}
