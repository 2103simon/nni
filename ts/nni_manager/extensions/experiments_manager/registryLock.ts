// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { setTimeout as delay } from 'node:timers/promises';

const activeLocks = new Set<string>();
const callbackLocks = new Set<string>();
const retryCount = 100;
const retryInterval = 50;

type SyncCallback<T> = () => T & (T extends PromiseLike<unknown> ? never : unknown);

export class RegistryLockBusyError extends Error {
    constructor(file: string, cause: unknown) {
        super(`Experiment registry is locked: ${file}`, { cause });
        this.name = 'RegistryLockBusyError';
    }
}

export type RegistryLockAttempt<T> =
    | { acquired: true; value: T }
    | { acquired: false; error: RegistryLockBusyError };

function checkRegularFile(file: string): void {
    const stat = fs.lstatSync(file, { throwIfNoEntry: false });
    if (stat !== undefined && (!stat.isFile() || stat.nlink !== 1)) {
        throw new Error(`Unsupported experiment registry file identity: ${file}`);
    }
}

/** Resolve the existing parent before joining the literal basename. */
export function registryLockPath(file: string): string {
    const name = path.basename(file);
    if (!name || name === '.' || name === '..' || file.endsWith(path.sep)) {
        throw new Error(`Invalid experiment registry path: ${file}`);
    }
    const parent = fs.realpathSync.native(path.dirname(file));
    const registry = path.join(parent, name);
    const sidecar = registry + '.sqlite-lock';
    checkRegularFile(registry);
    checkRegularFile(sidecar);
    return sidecar;
}

/** Canonical path only inside a successfully acquired synchronous callback. */
export function heldRegistryPath(file: string): string {
    const sidecar = registryLockPath(file);
    if (!callbackLocks.has(sidecar)) {
        throw new Error('Experiment registry lock is not held by this callback');
    }
    return sidecar.slice(0, -'.sqlite-lock'.length);
}

function isSqliteBusy(error: unknown): boolean {
    const sqlite = error as { code?: string; errcode?: number } | null | undefined;
    return sqlite?.code === 'ERR_SQLITE_ERROR' && sqlite.errcode === 5;
}

function isThenable(value: unknown): boolean {
    return value !== null && (typeof value === 'object' || typeof value === 'function')
        && 'then' in value && typeof value.then === 'function';
}

/**
 * One immediate attempt. Only BEGIN IMMEDIATE contention is returned as busy.
 * The callback must be synchronous and must not recursively acquire this lock.
 * Do not unlink the sidecar (or its SQLite recovery files). This protocol assumes
 * cooperating clients and a stable local filesystem, not hostile path replacement.
 */
export function tryWithRegistryLock<T>(file: string, callback: SyncCallback<T>): RegistryLockAttempt<T> {
    const sidecar = registryLockPath(file);
    if (activeLocks.has(sidecar)) {
        throw new Error(`Recursive experiment registry lock: ${sidecar}`);
    }

    activeLocks.add(sidecar);
    let db: DatabaseSync | undefined;
    let transaction = false;
    let outcome: RegistryLockAttempt<T> | undefined;
    let failure: { error: unknown } | undefined;
    const cleanupErrors: Error[] = [];
    try {
        db = new DatabaseSync(sidecar, { timeout: 0 });
        try {
            db.exec('BEGIN IMMEDIATE');
            transaction = true;
        } catch (error) {
            if (!isSqliteBusy(error)) {
                throw error;
            }
            outcome = { acquired: false, error: new RegistryLockBusyError(file, error) };
        }
        if (transaction) {
            callbackLocks.add(sidecar);
            let value: T;
            try {
                value = callback();
            } finally {
                callbackLocks.delete(sidecar);
            }
            if (isThenable(value)) {
                throw new Error('Experiment registry lock callback must be synchronous');
            }
            outcome = { acquired: true, value };
        }
    } catch (error) {
        failure = { error };
    } finally {
        if (db !== undefined) {
            if (transaction) {
                try {
                    db.exec('ROLLBACK');
                } catch (error) {
                    cleanupErrors.push(new Error('Experiment registry lock rollback failed', { cause: error }));
                }
            }
            try {
                db.close();
            } catch (error) {
                cleanupErrors.push(new Error('Experiment registry lock close failed', { cause: error }));
            }
        }
        activeLocks.delete(sidecar);
    }

    if (cleanupErrors.length !== 0) {
        // A failed cleanup is never contention. Retain the original thrown value,
        // including undefined, and report every cleanup error without replaying work.
        const primary = failure ?? (outcome?.acquired === false ? { error: outcome.error } : undefined);
        throw new AggregateError(
            primary === undefined ? cleanupErrors : [primary.error, ...cleanupErrors],
            'Experiment registry lock cleanup failed',
            { cause: primary === undefined ? cleanupErrors[0] : primary.error }
        );
    }
    if (failure !== undefined) {
        throw failure.error;
    }
    assert(outcome !== undefined);
    return outcome;
}

export function withRegistryLockNoWait<T>(file: string, callback: SyncCallback<T>): T {
    const attempt = tryWithRegistryLock<T>(file, callback);
    if (!attempt.acquired) {
        throw attempt.error;
    }
    return attempt.value;
}

/** Retry acquisition only, yielding the event loop between attempts. */
export async function withRegistryLock<T>(file: string, callback: SyncCallback<T>): Promise<T> {
    for (let i = 0; i < retryCount; i++) {
        const attempt = tryWithRegistryLock<T>(file, callback);
        if (attempt.acquired) {
            return attempt.value;
        }
        await delay(retryInterval);
    }
    throw new Error('Lock file out of retries.');
}
