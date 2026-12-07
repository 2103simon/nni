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
        for (const timer of Object.values((manager as any).profileUpdateTimer) as NodeJS.Timeout[]) {
            clearTimeout(timer);
        }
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
});
