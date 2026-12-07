// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { setTimeout as delay } from 'node:timers/promises';
import {
    RegistryLockBusyError, registryLockPath, tryWithRegistryLock, withRegistryLock, withRegistryLockNoWait
} from '../../extensions/experiments_manager/registryLock';

describe('experiment registry SQLite lock', () => {
    let root: string;
    let file: string;

    beforeEach(() => {
        root = fs.mkdtempSync(path.join(os.tmpdir(), 'nni-lock-[literal] {braces} '));
        file = path.join(root, '.experiment');
    });
    afterEach(() => { fs.rmSync(root, { recursive: true, force: true }); });

    it('preserves registry bytes and persistent sidecar identity', () => {
        fs.writeFileSync(file, '{"existing":{}}');
        assert.equal(withRegistryLockNoWait(file, () => 42), 42);
        const sidecar = registryLockPath(file);
        const before = fs.statSync(sidecar);
        assert.equal(withRegistryLockNoWait(file, () => undefined), undefined);
        const after = fs.statSync(sidecar);
        assert.equal(after.dev, before.dev);
        assert.equal(after.ino, before.ino);
        assert.equal(fs.readFileSync(file, 'utf8'), '{"existing":{}}');
        assert.deepEqual(fs.readdirSync(root).sort(), ['.experiment', '.experiment.sqlite-lock']);
    });

    it('locks a missing registry without creating it', () => {
        assert.deepEqual(tryWithRegistryLock(file, () => 'ok'), { acquired: true, value: 'ok' });
        assert.equal(fs.existsSync(file), false);
        assert.equal(fs.existsSync(registryLockPath(file)), true);
    });

    it('canonicalizes parent aliases before resolving dot-dot', () => {
        const real = path.join(root, 'real');
        fs.mkdirSync(path.join(real, 'child'), { recursive: true });
        fs.symlinkSync(path.join(real, 'child'), path.join(root, 'alias'), 'dir');
        const alias = root + '/alias/../.experiment';
        const canonical = path.join(real, '.experiment');
        assert.equal(registryLockPath(alias), registryLockPath(canonical));
        withRegistryLockNoWait(alias, () => {
            assert.throws(() => withRegistryLockNoWait(canonical, () => 1), /Recursive/);
        });
        assert.equal(withRegistryLockNoWait(canonical, () => 2), 2);
    });

    for (const kind of ['symlink', 'hardlink', 'directory'] as const) {
        for (const target of ['registry', 'sidecar'] as const) {
            it(`rejects ${kind} at the ${target} without calling the callback`, () => {
                const candidate = target === 'registry' ? file : file + '.sqlite-lock';
                const original = path.join(root, 'original');
                fs.writeFileSync(original, 'untouched');
                if (kind === 'symlink') {
                    fs.symlinkSync(original, candidate);
                } else if (kind === 'hardlink') {
                    fs.linkSync(original, candidate);
                } else {
                    fs.mkdirSync(candidate);
                }
                assert.throws(() => withRegistryLockNoWait(file, () => assert.fail('callback entered')), /Unsupported/);
                assert.equal(fs.readFileSync(original, 'utf8'), 'untouched');
            });
        }
    }

    it('rejects missing parents and invalid SQLite files without retrying', async () => {
        await assert.rejects(withRegistryLock(path.join(root, 'missing', '.experiment'),
            () => assert.fail('callback entered')), { code: 'ENOENT' });
        fs.writeFileSync(file + '.sqlite-lock', 'not a database');
        await assert.rejects(withRegistryLock(file, () => assert.fail('callback entered')), { errcode: 26 });
        assert.equal(fs.readFileSync(file + '.sqlite-lock', 'utf8'), 'not a database');
    });

    it('returns typed acquisition contention and never enters a blocked callback', () => {
        const holder = new DatabaseSync(registryLockPath(file));
        try {
            holder.exec('BEGIN IMMEDIATE');
            const attempt = tryWithRegistryLock(file, () => assert.fail('callback entered'));
            assert.equal(attempt.acquired, false);
            assert.throws(() => withRegistryLockNoWait(file, () => assert.fail('callback entered')), RegistryLockBusyError);
            if (!attempt.acquired) {
                assert.equal((attempt.error.cause as { errcode: number }).errcode, 5);
            }
        } finally {
            holder.close();
        }
        assert.equal(withRegistryLockNoWait(file, () => 1), 1);
    });

    it('retries acquisition asynchronously and executes the callback exactly once', async () => {
        const holder = new DatabaseSync(registryLockPath(file));
        holder.exec('BEGIN IMMEDIATE');
        let count = 0;
        let released = false;
        const pending = withRegistryLock(file, () => {
            assert.equal(released, true);
            return ++count;
        });
        try {
            await delay(120);
            assert.equal(count, 0);
        } finally {
            holder.close();
            released = true;
            await pending;
        }
        assert.equal(await pending, 1);
        assert.equal(count, 1);
    });

    it('exhausts contention without executing the callback or blocking timers', async () => {
        const holder = new DatabaseSync(registryLockPath(file));
        holder.exec('BEGIN IMMEDIATE');
        let ticks = 0;
        const timer = setInterval(() => { ticks++; }, 20);
        try {
            await assert.rejects(withRegistryLock(file, () => assert.fail('callback entered')), /out of retries/);
            assert.ok(ticks >= 10);
        } finally {
            clearInterval(timer);
            holder.close();
        }
        assert.equal(withRegistryLockNoWait(file, () => 1), 1);
    });

    for (const error of [Object.assign(new Error('exists'), { code: 'EEXIST' }),
        new Error('File has been locked.'), Object.assign(new Error('busy'), { code: 'ERR_SQLITE_ERROR', errcode: 5 }),
        new RegistryLockBusyError('other registry', new Error('busy')), undefined]) {
        it(`preserves callback failure without replay (${String(error)})`, async () => {
            let calls = 0;
            let caught = false;
            try {
                await withRegistryLock(file, () => { calls++; throw error; });
            } catch (actual) {
                caught = true;
                assert.equal(actual, error);
            }
            assert.equal(caught, true);
            assert.equal(calls, 1);
            assert.equal(withRegistryLockNoWait(file, () => 'released'), 'released');
        });
    }

    it('rejects a thenable result and releases the lock', () => {
        assert.throws(() => withRegistryLockNoWait<unknown>(file, () => Promise.resolve(1)), /must be synchronous/);
        assert.equal(withRegistryLockNoWait(file, () => 'released'), 'released');
    });

    it('retains the callback error when rollback fails and still closes the connection', () => {
        const original = DatabaseSync.prototype.exec;
        const primary = new Error('callback');
        const rollback = new Error('rollback');
        DatabaseSync.prototype.exec = function (sql: string): void {
            if (sql === 'ROLLBACK') { throw rollback; }
            original.call(this, sql);
        };
        try {
            assert.throws(() => withRegistryLockNoWait(file, () => { throw primary; }), (error: unknown) => {
                assert.ok(error instanceof AggregateError);
                assert.equal(error.cause, primary);
                assert.equal(error.errors[0], primary);
                assert.equal(error.errors[1].cause, rollback);
                return true;
            });
        } finally {
            DatabaseSync.prototype.exec = original;
        }
        assert.equal(withRegistryLockNoWait(file, () => 'released'), 'released');
    });
});
