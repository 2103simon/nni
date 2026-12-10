// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import childProcess from 'node:child_process';
import { DatabaseSync } from 'node:sqlite';
import { setTimeout as delay } from 'node:timers/promises';

import globals from '../../common/globals/unittest';
import { ShutdownManager } from '../../common/globals/shutdown';
import { ExperimentsManager } from '../../extensions/experiments_manager';
import { registryLockPath, RegistryLockBusyError, withRegistryLockNoWait } from '../../extensions/experiments_manager/registryLock';
import { publishRegistry, RegistryPublicationError } from '../../extensions/experiments_manager/registryPublication';

const utils = require('../../common/utils') as typeof import('../../common/utils');
const python = process.env['NNI_REGISTRY_TEST_PYTHON'] ?? childProcess.execFileSync(
    'python', ['-I', '-S', '-c', 'import sys; print(sys.executable)'], { encoding: 'utf8' }).trim();

// Only liveness and fault boundaries are instrumented. Actual registry reads,
// SQLite transactions, serialization and publication execute production code.
describe('Unit test for experiment manager', () => {
    let root: string;
    let file: string;
    let manager: ExperimentsManager;
    let probes: number[];
    let logs: string[];
    let restore: Array<() => void>;
    const base = { test: { id: 'test', port: 8080, status: 'INITIALIZED', pid: 123,
        unknown: { nested: ['\u00e9', null, true] } }, legacy: ['old', 1], nas: { port: 'N/A', pid: null } };
    function patch(object: any, key: string, value: any): void {
        const saved = object[key];
        restore.push(() => { object[key] = saved; });
        object[key] = value;
    }
    function data(): any { return JSON.parse(fs.readFileSync(file, 'utf8')); }
    function bytes(): Buffer { return fs.readFileSync(file); }
    function assertNoRetry(): void { assert.equal((manager as any).isUndone(), false); }
    function assertReleased(): void {
        const db = new DatabaseSync(registryLockPath(file));
        try { db.exec('PRAGMA busy_timeout=0; BEGIN IMMEDIATE; ROLLBACK'); } finally { db.close(); }
    }
    beforeEach(() => {
        globals.reset();
        assert(path.isAbsolute(python));
        root = fs.mkdtempSync(path.join(os.tmpdir(), 'nni-manager-[literal] '));
        file = path.join(root, '.experiment');
        globals.paths.experimentsList = file;
        globals.args.pythonInterpreter = python;
        fs.writeFileSync(file, JSON.stringify(base), { mode: 0o640 });
        fs.chmodSync(file, 0o640);
        restore = []; probes = []; logs = [];
        patch(utils, 'isAlive', async (pid: number) => { probes.push(pid); return true; });
        patch(globals.logStream, 'writeLine', (line: string) => { logs.push(line); });
        manager = new ExperimentsManager();
    });
    afterEach(() => {
        // Cancel only test-owned pending timers even if an assertion fails.
        for (const timer of ((manager as any).profileUpdateTimer as Map<string, NodeJS.Timeout>).values()) {
            clearTimeout(timer);
        }
        (manager as any).profileUpdateTimer.clear();
        for (const undo of restore.reverse()) { undo(); }
        fs.rmSync(root, { force: true, recursive: true });
        globals.reset();
    });
    it('test getExperimentsInfo', async () => {
        patch(utils, 'isAlive', async (pid: number) => { probes.push(pid); return false; });
        const result = await manager.getExperimentsInfo() as unknown as any[];
        assert.equal(result.length, 3);
        assert.deepEqual(result.find(record => record?.id === 'test'),
            { id: 'test', status: 'STOPPED', pid: 123, unknown: base.test.unknown });
        assert.deepEqual(data(), { ...base, test: result[0] });
        assert.deepEqual(probes, [123]);
        assertReleased();
    });
    it('live read leaves bytes and inode unchanged', async () => {
        const raw = bytes(); const ino = fs.statSync(file).ino;
        assert.deepEqual(await manager.getExperimentsInfo(), Object.values(base));
        assert.deepEqual(probes, [123]); assert.deepEqual(bytes(), raw);
        assert.equal(fs.statSync(file).ino, ino); assertReleased();
    });
    it('empty registry mapping returns an empty list', async () => {
        fs.writeFileSync(file, '{}'); assert.deepEqual(await manager.getExperimentsInfo(), []);
        assert.equal(probes.length, 0); assert.equal(bytes().toString(), '{}');
    });
    it('never probes unsupported or sentinel PIDs and records', async () => {
        const records = { a: null, b: 4, c: 'legacy', d: [], e: {}, f: { pid: '123' },
            g: { pid: -1 }, h: { pid: 0 }, i: { pid: 1.5 }, j: { pid: 2147483648 },
            k: { pid: 'N/A' }, l: { pid: 123, status: 'STOPPED' } };
        fs.writeFileSync(file, JSON.stringify(records));
        assert.deepEqual(await manager.getExperimentsInfo(), Object.values(records));
        assert.deepEqual(probes, []); assert.deepEqual(data(), records);
    });
    it('missing registry read rejects and does not create it', async () => {
        fs.unlinkSync(file); await assert.rejects(manager.getExperimentsInfo());
        assert(!fs.existsSync(file)); assert.deepEqual(probes, []); assertReleased();
    });
    for (const raw of ['', '{', '[]', '{"x":1,"x":2}', '{"x":{"__instance_type__":[]}}']) {
        it(`invalid registry rejected without rewriting ${JSON.stringify(raw)}`, async () => {
            fs.writeFileSync(file, raw); await assert.rejects(manager.getExperimentsInfo());
            manager.setExperimentInfo('test', 'status', 'RUNNING');
            assert.equal(bytes().toString(), raw); assert.equal(probes.length, 0);
            assert(logs.length > 0); assertNoRetry(); assertReleased();
        });
    }
    it('setter atomically updates only requested field and preserves metadata', () => {
        const before = fs.statSync(file); manager.setExperimentInfo('test', 'status', 'RUNNING');
        assert.deepEqual(data(), { ...base, test: { ...base.test, status: 'RUNNING' } });
        const after = fs.statSync(file); assert.notEqual(after.ino, before.ino);
        assert.equal(after.mode & 0o777, 0o640); assert.equal(after.uid, before.uid); assert.equal(after.gid, before.gid);
        assertNoRetry(); assertReleased();
    });
    it('undefined deletes a field and null remains a value', () => {
        manager.setExperimentInfo('test', 'port', undefined); manager.setExperimentInfo('test', 'endTime', null);
        assert(!Object.hasOwn(data().test, 'port')); assert.equal(data().test.endTime, null);
        assert.deepEqual(data().legacy, base.legacy); assertNoRetry(); assertReleased();
    });
    it('missing and inherited IDs do not create records', () => {
        const raw = bytes(); for (const id of ['absent', 'toString', 'constructor']) {
            manager.setExperimentInfo(id, 'status', 'RUNNING');
        }
        assert.deepEqual(bytes(), raw); assert.equal(logs.length, 3); assertNoRetry(); assertReleased();
    });
    it('missing registry setter does not create it', () => {
        fs.unlinkSync(file); manager.setExperimentInfo('test', 'status', 'RUNNING');
        assert(!fs.existsSync(file)); assert(logs.length > 0); assertNoRetry(); assertReleased();
    });
    it('targeted legacy list update is rejected', () => {
        const raw = bytes(); manager.setExperimentInfo('legacy', 'status', 'RUNNING');
        assert.deepEqual(bytes(), raw); assert(logs.length > 0); assertNoRetry(); assertReleased();
    });
    it('reserved property and unsupported value do not publish', () => {
        const raw = bytes(); manager.setExperimentInfo('test', '__proto__', 1);
        manager.setExperimentInfo('test', 'port', Infinity);
        assert.deepEqual(bytes(), raw); assert.equal(logs.length, 2); assertNoRetry(); assertReleased();
    });
    it('actual SQLite contention retries and publishes once after release', async () => {
        const db = new DatabaseSync(registryLockPath(file));
        db.exec('PRAGMA busy_timeout=0; BEGIN IMMEDIATE');
        const raw = bytes(); const ino = fs.statSync(file).ino;
        try {
            manager.setExperimentInfo('test', 'status', 'RUNNING');
            assert.deepEqual(bytes(), raw); assert.equal((manager as any).isUndone(), true);
        } finally { db.exec('ROLLBACK'); db.close(); }
        for (let i = 0; i < 30 && (manager as any).isUndone(); i++) { await delay(50); }
        assert.equal(data().test.status, 'RUNNING'); assert.notEqual(fs.statSync(file).ino, ino);
        const published = fs.statSync(file).ino; await delay(220);
        assert.equal(fs.statSync(file).ino, published); assertNoRetry(); assertReleased();
    });
    it('callback-thrown typed busy does not schedule retry', () => {
        const raw = bytes(); const original = fs.readFileSync;
        const error = new RegistryLockBusyError(file, new Error('injected'));
        patch(fs, 'readFileSync', (...args: any[]) => {
            if (typeof args[0] === 'number') { throw error; }
            return (original as any)(...args);
        });
        manager.setExperimentInfo('test', 'status', 'RUNNING');
        assert.deepEqual(bytes(), raw); assert(logs.some(line => line.includes('RegistryLockBusyError')));
        assertNoRetry(); assertReleased();
    });
    it('pre-replace publication error preserves bytes without replay', () => {
        const raw = bytes(); let attempts = 0;
        patch(fs, 'renameSync', () => { attempts++; throw new Error('injected rename'); });
        manager.setExperimentInfo('test', 'status', 'RUNNING');
        assert.equal(attempts, 1); assert.deepEqual(bytes(), raw);
        assert(logs.some(line => line.includes('published=false'))); assertNoRetry(); assertReleased();
    });
    it('post-replace publication error retains new bytes without replay', async () => {
        const original = fs.renameSync; let attempts = 0;
        patch(fs, 'renameSync', (from: fs.PathLike, to: fs.PathLike) => {
            attempts++; original(from, to); throw new Error('injected after rename');
        });
        manager.setExperimentInfo('test', 'status', 'RUNNING'); await delay(220);
        assert.equal(attempts, 1); assert.equal(data().test.status, 'RUNNING');
        assert(logs.some(line => line.includes('published=true'))); assertNoRetry(); assertReleased();
    });
    it('cleanup failure after publication retains committed bytes without replay', async () => {
        const original = DatabaseSync.prototype.exec; let rollbacks = 0;
        patch(DatabaseSync.prototype, 'exec', function(this: DatabaseSync, sql: string): void {
            original.call(this, sql);
            if (sql === 'ROLLBACK') { rollbacks++; throw new Error('injected release'); }
        });
        manager.setExperimentInfo('test', 'status', 'RUNNING'); await delay(220);
        assert.equal(rollbacks, 1); assert.equal(data().test.status, 'RUNNING');
        assert(logs.some(line => line.includes('cleanup failed'))); assertNoRetry();
        restore.pop()!(); assertReleased();
    });
    it('legacy-shaped callback error is terminal, not contention', () => {
        const raw = bytes(); const original = fs.readFileSync;
        patch(fs, 'readFileSync', (...args: any[]) => {
            if (typeof args[0] === 'number') { throw Object.assign(new Error('File has been locked.'), { code: 'EEXIST' }); }
            return (original as any)(...args);
        });
        manager.setExperimentInfo('test', 'status', 'RUNNING');
        assert.deepEqual(bytes(), raw); assert(logs.length > 0); assertNoRetry(); assertReleased();
    });
    it('status publication failure propagates to reader and preserves original', async () => {
        const raw = bytes(); patch(utils, 'isAlive', async () => false);
        patch(fs, 'renameSync', () => { throw new Error('injected rename'); });
        await assert.rejects(manager.getExperimentsInfo(), (error: unknown) =>
            error instanceof RegistryPublicationError && error.published === false);
        assert.deepEqual(bytes(), raw); assertNoRetry(); assertReleased();
    });
    it('same-mtime changed bytes force a fresh liveness observation', async () => {
        const when = new Date(1700000000000); fs.utimesSync(file, when, when);
        let count = 0;
        patch(utils, 'isAlive', async (pid: number) => {
            probes.push(pid); count++;
            if (count === 1) {
                const changed = { ...base, test: { ...base.test, pid: 456 } };
                withRegistryLockNoWait(file, () => {
                    publishRegistry(file, changed, python);
                    fs.utimesSync(file, when, when);
                });
                assert.equal(fs.statSync(file).mtimeMs, when.getTime());
                return false;
            }
            return true;
        });
        const result = await manager.getExperimentsInfo() as unknown as any[];
        assert.deepEqual(probes, [123, 456]); assert.equal(result[0].pid, 456);
        assert.equal(result[0].status, 'INITIALIZED'); assert.equal(data().test.port, 8080); assertReleased();
    });
    // Deterministic timer controls; real SQLite contention and publication remain in use.
    function manualTimers(): { callbacks: Array<() => void>; canceled: Set<number> } {
        const callbacks: Array<() => void> = [];
        const canceled = new Set<number>();
        patch(global, 'setTimeout', (callback: () => void, ms: number) => {
            assert.equal(ms, 100);
            callbacks.push(callback);
            return callbacks.length;
        });
        patch(global, 'clearTimeout', (handle: number) => { canceled.add(handle); });
        return {callbacks, canceled};
    }
    function busy(callback: () => void): void {
        const db = new DatabaseSync(registryLockPath(file));
        db.exec('PRAGMA busy_timeout=0; BEGIN IMMEDIATE');
        try { callback(); } finally { db.exec('ROLLBACK'); db.close(); }
    }
    function pending(): Map<string, NodeJS.Timeout> { return (manager as any).profileUpdateTimer; }
    function terminal(): Map<string, unknown> { return (manager as any).terminalUpdateErrors; }
    function pair(id: string, key: string): string { return JSON.stringify([id, key]); }

    it('independent experiments retain pending updates for the same property', () => {
        fs.writeFileSync(file, JSON.stringify({...base, second: {status: 'INITIALIZED'}}));
        const timers = manualTimers(); const raw = bytes();
        busy(() => {
            manager.setExperimentInfo('test', 'status', 'RUNNING');
            manager.setExperimentInfo('second', 'status', 'STOPPED');
            assert.equal(pending().size, 2); assert.equal(timers.canceled.size, 0);
            assert.deepEqual(bytes(), raw);
        });
        timers.callbacks[1](); assert.equal(pending().size, 1);
        timers.callbacks[0](); assertNoRetry();
        assert.equal(data().test.status, 'RUNNING'); assert.equal(data().second.status, 'STOPPED');
        assert.equal(terminal().size, 0); assertReleased();
    });
    it('same experiment different properties retain independent pending updates', () => {
        const timers = manualTimers();
        busy(() => {
            manager.setExperimentInfo('test', 'status', 'RUNNING');
            manager.setExperimentInfo('test', 'port', undefined);
            assert.equal(pending().size, 2);
        });
        timers.callbacks[0](); timers.callbacks[1]();
        assert.equal(data().test.status, 'RUNNING'); assert(!Object.hasOwn(data().test, 'port'));
        assertNoRetry(); assert.equal(terminal().size, 0); assertReleased();
    });
    it('same pair supersession invalidates even a delivered canceled callback', () => {
        const timers = manualTimers(); const raw = bytes();
        busy(() => {
            manager.setExperimentInfo('test', 'status', 'OLD');
            manager.setExperimentInfo('test', 'status', 'NEW');
            assert.equal(pending().size, 1); assert.deepEqual([...timers.canceled], [1]);
        });
        timers.callbacks[0](); assert.deepEqual(bytes(), raw); assert.equal(pending().size, 1);
        timers.callbacks[1](); assert.equal(data().test.status, 'NEW');
        const after = bytes(); const ino = fs.statSync(file).ino;
        timers.callbacks[0](); timers.callbacks[1]();
        assert.deepEqual(bytes(), after); assert.equal(fs.statSync(file).ino, ino);
        assertNoRetry(); assert.equal(terminal().size, 0); assertReleased();
    });
    it('immediate same pair success prevents older timer replay', () => {
        const timers = manualTimers();
        busy(() => manager.setExperimentInfo('test', 'status', 'OLD'));
        manager.setExperimentInfo('test', 'status', 'NEW');
        const raw = bytes(); const ino = fs.statSync(file).ino;
        timers.callbacks[0]();
        assert.equal(data().test.status, 'NEW'); assert.deepEqual(bytes(), raw);
        assert.equal(fs.statSync(file).ino, ino); assertNoRetry(); assertReleased();
    });
    it('pair encoding distinguishes delimiter and prototype-like field names', () => {
        fs.writeFileSync(file, JSON.stringify({'a:b': {}, a: {}, toString: {}}));
        const timers = manualTimers();
        busy(() => {
            manager.setExperimentInfo('a:b', 'c', 1);
            manager.setExperimentInfo('a', 'b:c', 2);
            manager.setExperimentInfo('toString', 'toString', 3);
            assert.equal(pending().size, 3);
        });
        for (const callback of timers.callbacks) { callback(); }
        assert.deepEqual(data(), {'a:b': {c: 1}, a: {'b:c': 2}, toString: {toString: 3}});
        assertNoRetry(); assert.equal(terminal().size, 0); assertReleased();
    });
    it('repeated contention replaces only its own retry token', () => {
        const timers = manualTimers(); const raw = bytes();
        busy(() => {
            manager.setExperimentInfo('test', 'status', 'RUNNING');
            timers.callbacks[0]();
            assert.equal(timers.callbacks.length, 2); assert.equal(pending().size, 1);
            timers.callbacks[0](); assert.equal(timers.callbacks.length, 2);
            assert.deepEqual(bytes(), raw); assert.equal(terminal().size, 0);
        });
        timers.callbacks[1](); assert.equal(data().test.status, 'RUNNING');
        assertNoRetry(); assertReleased();
    });
    it('terminal retry failure records original error and never reschedules', () => {
        const timers = manualTimers(); const raw = bytes();
        busy(() => manager.setExperimentInfo('test', 'status', 'RUNNING'));
        const error = new RegistryLockBusyError(file, new Error('injected callback'));
        const original = fs.readFileSync;
        patch(fs, 'readFileSync', (...args: any[]) => {
            if (typeof args[0] === 'number') { throw error; }
            return (original as any)(...args);
        });
        timers.callbacks[0]();
        assert.equal(terminal().get(pair('test', 'status')), error);
        assert.equal(timers.callbacks.length, 1); assertNoRetry(); assert.deepEqual(bytes(), raw);
        timers.callbacks[0](); assert.equal(terminal().size, 1); assertReleased();
    });
    it('terminal errors remain sticky across later successful updates', () => {
        const original = fs.readFileSync; const error = new Error('injected terminal');
        patch(fs, 'readFileSync', (...args: any[]) => {
            if (typeof args[0] === 'number') { throw error; }
            return (original as any)(...args);
        });
        manager.setExperimentInfo('test', 'status', 'OLD');
        assert.equal(terminal().get(pair('test', 'status')), error);
        restore.pop()!();
        manager.setExperimentInfo('test', 'port', 9090);
        manager.setExperimentInfo('test', 'status', 'NEW');
        assert.equal(data().test.status, 'NEW'); assert.equal(data().test.port, 9090);
        assert.equal(terminal().get(pair('test', 'status')), error);
        assert.equal(terminal().size, 1); assertNoRetry(); assertReleased();
    });
    it('terminal tracking distinguishes thrown undefined from absent error', () => {
        const original = fs.readFileSync; const raw = bytes();
        patch(fs, 'readFileSync', (...args: any[]) => {
            if (typeof args[0] === 'number') { throw undefined; }
            return (original as any)(...args);
        });
        manager.setExperimentInfo('test', 'status', 'RUNNING');
        assert(terminal().has(pair('test', 'status')));
        assert.equal(terminal().get(pair('test', 'status')), undefined);
        assert.deepEqual(bytes(), raw); assertNoRetry(); assertReleased();
    });
    it('terminal postpublication error records outcome without replay', () => {
        const original = fs.renameSync; let calls = 0;
        patch(fs, 'renameSync', (from: fs.PathLike, to: fs.PathLike) => {
            calls++; original(from, to); throw new Error('injected after rename');
        });
        manager.setExperimentInfo('test', 'status', 'RUNNING');
        const error = terminal().get(pair('test', 'status'));
        assert(error instanceof RegistryPublicationError); assert.equal(error.published, true);
        assert.equal(calls, 1); assert.equal(data().test.status, 'RUNNING'); assertNoRetry(); assertReleased();
    });
    it('terminal lock cleanup failure retains aggregate error without replay', () => {
        const original = DatabaseSync.prototype.exec; let calls = 0;
        patch(DatabaseSync.prototype, 'exec', function(this: DatabaseSync, sql: string): void {
            original.call(this, sql);
            if (sql === 'ROLLBACK') { calls++; throw new Error('injected rollback'); }
        });
        manager.setExperimentInfo('test', 'status', 'RUNNING');
        const error = terminal().get(pair('test', 'status'));
        assert(error instanceof AggregateError); assert.match(error.message, /cleanup failed/);
        assert.equal(calls, 1); assert.equal(data().test.status, 'RUNNING'); assertNoRetry();
        restore.pop()!(); assertReleased();
    });
    it('repeated stale snapshots refresh iteratively without recursive public entry', async () => {
        const timerPromises = require('timers/promises');
        let delays = 0; let entries = 0;
        patch(timerPromises, 'setTimeout', async (ms: number) => { assert.equal(ms, 500); delays++; });
        const original = manager.getExperimentsInfo.bind(manager);
        patch(manager, 'getExperimentsInfo', async () => { entries++; return original(); });
        const date = new Date(1700000000000); fs.utimesSync(file, date, date);
        patch(utils, 'isAlive', async (pid: number) => {
            probes.push(pid);
            if (probes.length <= 4) {
                withRegistryLockNoWait(file, () => {
                    publishRegistry(file, {...base, test: {...base.test, pid: pid + 1}}, python);
                    fs.utimesSync(file, date, date);
                });
            }
            return false;
        });
        const result = await manager.getExperimentsInfo();
        assert.deepEqual(probes, [123, 124, 125, 126, 127]);
        assert.equal(delays, 4); assert.equal(entries, 1);
        assert.deepEqual(data().test, {id: 'test', pid: 127, status: 'STOPPED', unknown: base.test.unknown});
        assert.deepEqual(result, Object.values(data())); assertReleased();
    });
    it('final registry drain is idempotent and does not mutate an idle registry', async () => {
        const raw = bytes();
        const first = (manager as any).cleanUp();
        assert.equal((manager as any).cleanUp(), first);
        await first;
        assert.deepEqual(bytes(), raw); assertNoRetry();
    });
    it('final registry drain waits for independent pending pairs to publish', async () => {
        const timers = manualTimers();
        busy(() => {
            manager.setExperimentInfo('test', 'status', 'STOPPED');
            manager.setExperimentInfo('test', 'port', undefined);
        });
        let completed = false;
        const drain = (manager as any).cleanUp().then(() => { completed = true; });
        await Promise.resolve(); assert.equal(completed, false);
        timers.callbacks[0](); assert.equal(pending().size, 1);
        timers.callbacks[1](); await drain;
        assert.equal(data().test.status, 'STOPPED'); assert(!Object.hasOwn(data().test, 'port'));
        assertNoRetry(); assertReleased();
    });
    it('final registry drain preserves sticky error identities including undefined', async () => {
        const error = new Error('injected terminal');
        terminal().set(pair('test', 'status'), error);
        terminal().set(pair('test', 'port'), undefined);
        await assert.rejects((manager as any).cleanUp(), (err: unknown) => {
            assert(err instanceof AggregateError);
            assert.equal(err.errors.length, 2);
            assert.equal(err.errors[0].cause, error);
            assert(Object.hasOwn(err.errors[1], 'cause'));
            assert.equal(err.errors[1].cause, undefined);
            return true;
        });
        assert.equal(terminal().size, 2); assertNoRetry();
    });
    it('final registry drain cancels pending tokens at its deadline without replay', async () => {
        const timers = manualTimers(); const raw = bytes();
        busy(() => manager.setExperimentInfo('test', 'status', 'STOPPED'));
        terminal().set(pair('test', 'port'), new Error('earlier terminal'));
        const started = performance.now();
        await assert.rejects((manager as any).cleanUp(), (err: unknown) => {
            assert(err instanceof AggregateError); assert.equal(err.errors.length, 2);
            assert.match(err.errors[0].message, /pending after 5s/);
            assert.match(err.errors[1].message, /Terminal experiment registry/);
            return true;
        });
        assert(performance.now() - started >= 4900);
        assert.deepEqual([...timers.canceled], [1]); assertNoRetry();
        timers.callbacks[0](); assert.equal(timers.callbacks.length, 1);
        assert.deepEqual(bytes(), raw); assertReleased();
    });
    it('shutdown runs registry drain once after concurrent ordinary callbacks even on failure', async () => {
        const shutdown = new ShutdownManager();
        patch(global.nni, 'shutdown', shutdown);
        const registry = new ExperimentsManager();
        const events: string[] = [];
        let release!: () => void;
        const gate = new Promise<void>(resolve => { release = resolve; });
        shutdown.register('first', async () => {
            events.push('first-start'); await gate;
            registry.setExperimentInfo('test', 'status', 'STOPPED');
            events.push('first-end'); throw new Error('primary cleanup error');
        });
        shutdown.register('second', async () => {
            events.push('second'); release();
        });
        const original = (registry as any).drainUpdates.bind(registry);
        patch(registry, 'drainUpdates', async () => {
            events.push('drain'); assert.equal(data().test.status, 'STOPPED');
            return original();
        });
        await (shutdown as any).runCallbacks();
        assert.deepEqual(events, ['first-start', 'second', 'first-end', 'drain']);
        assert.equal((shutdown as any).hasError, true);
        assert.equal((shutdown as any).modules.size, 0);
    });
    it('shutdown includes registry first registered during ordinary cleanup', async () => {
        const shutdown = new ShutdownManager();
        patch(global.nni, 'shutdown', shutdown);
        let registry!: ExperimentsManager;
        shutdown.register('producer', async () => {
            registry = new ExperimentsManager();
            registry.setExperimentInfo('missing', 'status', 'STOPPED');
        });
        await (shutdown as any).runCallbacks();
        assert.equal((shutdown as any).hasError, true);
        assert((registry as any).cleanupPromise instanceof Promise);
        assert.equal((shutdown as any).modules.size, 0);
    });
    it('shutdown reports a terminal registry failure even when ordinary cleanup also fails', async () => {
        const shutdown = new ShutdownManager();
        patch(global.nni, 'shutdown', shutdown);
        const registry = new ExperimentsManager();
        shutdown.register('ordinary', async () => {
            registry.setExperimentInfo('missing', 'status', 'STOPPED');
            throw new Error('primary cleanup error');
        });
        patch(globals.logStream, 'writeLineSync', (line: string) => { logs.push(line); });
        await (shutdown as any).runCallbacks();
        assert.equal((shutdown as any).hasError, true);
        assert(logs.some(line => line.includes('ordinary') && line.includes('primary cleanup error')));
        assert(logs.some(line => line.includes('experiments_manager') && line.includes('shutdown drain failed')));
        assert.equal((shutdown as any).modules.size, 0);
    });
});
