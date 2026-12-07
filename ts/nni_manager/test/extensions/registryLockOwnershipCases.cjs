// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.
'use strict';
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const os = require('node:os');
const { DatabaseSync } = require('node:sqlite');
const { Worker, isMainThread, parentPort, workerData } = require('node:worker_threads');
const { setTimeout: delay } = require('node:timers/promises');
// Mocha registers the TypeScript loader on the main thread. Workers do not
// inherit that hook; transpile the already type-checked source in each worker.
// The repository launcher supplies Node's no-strip flag to every isolate.
if (!isMainThread) { require('ts-node/register/transpile-only'); }
const modulePath = require.resolve('../../extensions/experiments_manager/registryLock.ts');
const m = require(modulePath);

function waitFlag(flags, index, value) {
    const deadline = Date.now() + 5000;
    while (Atomics.load(flags, index) !== value) {
        const remaining = deadline - Date.now();
        assert.ok(remaining > 0, `worker flag ${index} timeout`);
        const observed = Atomics.load(flags, index);
        if (observed !== value) Atomics.wait(flags, index, observed, remaining);
    }
}
function setFlag(flags, index, value) {
    Atomics.store(flags, index, value);
    Atomics.notify(flags, index);
}
function busy(file) {
    const result = m.tryWithRegistryLock(file, () => assert.fail('blocked callback entered'));
    assert.equal(result.acquired, false);
    assert.ok(result.error instanceof m.RegistryLockBusyError);
    assert.equal(result.error.cause.errcode, 5);
}
function acquire(file) { return m.withRegistryLockNoWait(file, () => 'acquired'); }

if (!isMainThread) {
    const { file, mode, shared } = workerData;
    const flags = new Int32Array(shared);
    try {
        if (mode === 'contender') {
            waitFlag(flags, 0, 1);
            busy(file);
            setFlag(flags, 1, 1);
            waitFlag(flags, 2, 1);
            assert.equal(acquire(file), 'acquired');
        } else if (mode === 'holder') {
            m.withRegistryLockNoWait(file, () => {
                setFlag(flags, 0, 1);
                waitFlag(flags, 2, 1);
            });
        } else { assert.fail('unknown worker mode'); }
        parentPort.postMessage({ status: 'PASS' });
    } catch (error) {
        parentPort.postMessage({ status: 'FAIL', error: String(error), stack: error.stack });
        process.exitCode = 1;
    }
} else {
    module.exports = function registerOwnershipCases(describe, it) {
        const data = Buffer.from('{"existing":{"sentinel":true}}\n');
        const cases = [];
        function test(name, fn) { cases.push([name, fn]); }
        function startWorker(file, mode) {
            const shared = new SharedArrayBuffer(12);
            const flags = new Int32Array(shared);
            const worker = new Worker(__filename, { workerData: { file, mode, shared } });
            let message;
            let error;
            worker.on('message', value => { message = value; });
            worker.on('error', value => { error = value; });
            const exited = new Promise(resolve => worker.once('exit', resolve));
            return { flags, worker, async finish() {
                const code = await exited;
                assert.ifError(error);
                assert.equal(code, 0, JSON.stringify(message));
                assert.deepEqual(message, { status: 'PASS' });
            } };
        }
        test('same_isolate_recursion_and_independent_sidecars', file => {
            const other = path.join(path.dirname(file), '.other');
            fs.writeFileSync(other, data);
            m.withRegistryLockNoWait(file, () => {
                assert.throws(() => acquire(file), /Recursive/);
                assert.equal(acquire(other), 'acquired');
                assert.throws(() => acquire(file), /Recursive/);
                const independent = new DatabaseSync(m.registryLockPath(file), { timeout: 0 });
                try { assert.throws(() => independent.exec('BEGIN IMMEDIATE'), { errcode: 5 }); }
                finally { independent.close(); }
            });
            assert.deepEqual(fs.readFileSync(other), data);
            assert.equal(acquire(file), 'acquired');
        });
        test('main_holder_blocks_worker_then_releases', async file => {
            const w = startWorker(file, 'contender');
            try {
                m.withRegistryLockNoWait(file, () => {
                    setFlag(w.flags, 0, 1);
                    waitFlag(w.flags, 1, 1);
                });
                setFlag(w.flags, 2, 1);
                await w.finish();
            } finally { await w.worker.terminate(); }
            assert.equal(acquire(file), 'acquired');
        });
        test('worker_holder_blocks_main_and_async_retry_yields', async file => {
            const w = startWorker(file, 'holder');
            let calls = 0;
            let ticks = 0;
            let released = false;
            let pending;
            let timer;
            try {
                waitFlag(w.flags, 0, 1);
                busy(file);
                timer = setInterval(() => { ticks++; }, 10);
                pending = m.withRegistryLock(file, () => {
                    assert.equal(released, true);
                    return ++calls;
                });
                // Attach a handler immediately; a failure must not become an unhandled rejection.
                pending.catch(() => {});
                await delay(150);
                assert.equal(calls, 0);
                assert.ok(ticks >= 2);
                released = true;
                setFlag(w.flags, 2, 1);
                await w.finish();
                assert.equal(await pending, 1);
                assert.equal(calls, 1);
            } finally {
                clearInterval(timer);
                setFlag(w.flags, 2, 1);
                await w.worker.terminate();
                if (pending) await pending.catch(() => {});
            }
            assert.equal(acquire(file), 'acquired');
            return { calls, ticks };
        });
        test('exact_busy_retry_count_and_timer_responsiveness', async file => {
            const owner = new DatabaseSync(m.registryLockPath(file), { timeout: 0 });
            owner.exec('BEGIN IMMEDIATE');
            const exec = DatabaseSync.prototype.exec;
            let attempts = 0;
            let ticks = 0;
            const timer = setInterval(() => { ticks++; }, 20);
            DatabaseSync.prototype.exec = function (sql) {
                if (sql === 'BEGIN IMMEDIATE') attempts++;
                return exec.call(this, sql);
            };
            try {
                await assert.rejects(m.withRegistryLock(file, () => assert.fail('callback entered')), /out of retries/);
                assert.equal(attempts, 100);
                assert.ok(ticks >= 10);
            } finally {
                DatabaseSync.prototype.exec = exec;
                clearInterval(timer);
                owner.close();
            }
            assert.equal(acquire(file), 'acquired');
            return { attempts, ticks };
        });
        function faulted(faults, fn) {
            const exec = DatabaseSync.prototype.exec;
            const close = DatabaseSync.prototype.close;
            const events = [];
            const unclosed = new Set();
            DatabaseSync.prototype.exec = function (sql) {
                events.push(sql);
                if (Object.hasOwn(faults, sql)) throw faults[sql];
                return exec.call(this, sql);
            };
            DatabaseSync.prototype.close = function () {
                events.push('close');
                if (Object.hasOwn(faults, 'close')) {
                    unclosed.add(this);
                    throw faults.close;
                }
                return close.call(this);
            };
            function rawBegin(file, expectedBusy) {
                const db = new DatabaseSync(m.registryLockPath(file), { timeout: 0 });
                try {
                    if (expectedBusy) assert.throws(() => exec.call(db, 'BEGIN IMMEDIATE'), { errcode: 5 });
                    else { exec.call(db, 'BEGIN IMMEDIATE'); exec.call(db, 'ROLLBACK'); }
                } finally { close.call(db); }
            }
            return Promise.resolve().then(() => fn(events, rawBegin)).finally(() => {
                DatabaseSync.prototype.exec = exec;
                DatabaseSync.prototype.close = close;
                // Close diagnostic-owned connections only after recording the failure.
                for (const db of unclosed) close.call(db);
            });
        }
        function aggregate(expected, cause) {
            return actual => {
                assert.ok(actual instanceof AggregateError);
                assert.match(actual.message, /cleanup failed/);
                assert.equal(actual.cause, cause);
                assert.equal(actual.errors.length, expected.length);
                for (let i = 0; i < expected.length; i++) {
                    if (expected[i].phase) {
                        assert.match(actual.errors[i].message, new RegExp(expected[i].phase));
                        assert.equal(actual.errors[i].cause, expected[i].error);
                    } else { assert.equal(actual.errors[i], expected[i].value); }
                }
                return true;
            };
        }
        test('rollback_failure_preserves_callback_and_closes', async file => {
            const primary = new Error('callback');
            const rollback = new Error('rollback');
            let calls = 0;
            await faulted({ ROLLBACK: rollback }, async events => {
                await assert.rejects(m.withRegistryLock(file, () => { calls++; throw primary; }),
                    aggregate([{ value: primary }, { phase: 'rollback', error: rollback }], primary));
                assert.equal(calls, 1);
                assert.deepEqual(events, ['BEGIN IMMEDIATE', 'ROLLBACK', 'close']);
            });
            assert.equal(acquire(file), 'acquired');
        });
        test('both_cleanup_failures_preserve_undefined_primary_no_replay', async file => {
            const rollback = new Error('rollback');
            const close = new Error('close');
            let calls = 0;
            await faulted({ ROLLBACK: rollback, close }, async (events, rawBegin) => {
                await assert.rejects(m.withRegistryLock(file, () => { calls++; throw undefined; }),
                    aggregate([{ value: undefined }, { phase: 'rollback', error: rollback }, { phase: 'close', error: close }], undefined));
                // Native SQLite exclusion still holds with both cleanup actions injected to fail.
                rawBegin(file, true);
                assert.equal(calls, 1);
                assert.deepEqual(events, ['BEGIN IMMEDIATE', 'ROLLBACK', 'close']);
            });
            assert.equal(acquire(file), 'acquired');
        });
        test('successful_callback_close_failure_is_terminal', async file => {
            const close = new Error('close');
            let calls = 0;
            await faulted({ close }, async (events, rawBegin) => {
                await assert.rejects(m.withRegistryLock(file, () => ++calls), actual => {
                    assert.ok(actual instanceof AggregateError);
                    assert.equal(actual.errors.length, 1);
                    assert.match(actual.errors[0].message, /close/);
                    assert.equal(actual.errors[0].cause, close);
                    assert.equal(actual.cause, actual.errors[0]);
                    return true;
                });
                // Rollback released the transaction in this injected fault; the handle is still open.
                // This checks the observed distinction, not a guarantee about real close failures.
                rawBegin(file, false);
                assert.equal(calls, 1);
                assert.deepEqual(events, ['BEGIN IMMEDIATE', 'ROLLBACK', 'close']);
            });
            assert.equal(acquire(file), 'acquired');
        });
        test('busy_with_close_failure_is_not_retried', async file => {
            const owner = new DatabaseSync(m.registryLockPath(file), { timeout: 0 });
            owner.exec('BEGIN IMMEDIATE');
            const close = new Error('close');
            try {
                await faulted({ close }, async events => {
                    await assert.rejects(m.withRegistryLock(file, () => assert.fail('callback entered')), actual => {
                        assert.ok(actual instanceof AggregateError);
                        assert.equal(actual.errors.length, 2);
                        assert.ok(actual.errors[0] instanceof m.RegistryLockBusyError);
                        assert.equal(actual.errors[0].cause.errcode, 5);
                        assert.equal(actual.errors[1].cause, close);
                        assert.equal(actual.cause, actual.errors[0]);
                        return true;
                    });
                    assert.deepEqual(events, ['BEGIN IMMEDIATE', 'close']);
                });
            } finally { owner.close(); }
            assert.equal(acquire(file), 'acquired');
        });
        test('nonbusy_begin_failure_closes_once', async file => {
            const failure = Object.assign(new Error('permanent injected'), { code: 'ERR_SQLITE_ERROR', errcode: 10 });
            await faulted({ 'BEGIN IMMEDIATE': failure }, async events => {
                await assert.rejects(m.withRegistryLock(file, () => assert.fail('callback entered')), actual => actual === failure);
                assert.deepEqual(events, ['BEGIN IMMEDIATE', 'close']);
            });
            assert.equal(acquire(file), 'acquired');
        });
        test('then_getter_exception_preserved_no_replay', async file => {
            const primary = new Error('then getter');
            let calls = 0;
            await assert.rejects(m.withRegistryLock(file, () => {
                calls++;
                return { get then() { throw primary; } };
            }), actual => actual === primary);
            assert.equal(calls, 1);
            assert.equal(acquire(file), 'acquired');
        });
        describe('experiment registry lock ownership and cleanup', () => {
            for (const [name, fn] of cases) {
                it(name, async () => {
                    const fixture = fs.mkdtempSync(path.join(os.tmpdir(), 'nni-lock-ownership-'));
                    const file = path.join(fixture, '.experiment');
                    try {
                        fs.writeFileSync(file, data);
                        assert.equal(acquire(file), 'acquired');
                        const sidecar = m.registryLockPath(file);
                        const before = fs.statSync(sidecar);
                        await fn(file);
                        const after = fs.statSync(sidecar);
                        assert.equal(after.dev, before.dev);
                        assert.equal(after.ino, before.ino);
                        assert.deepEqual(fs.readFileSync(file), data);
                    } finally {
                        // Only this test's disposable fixture, after worker/handle cleanup.
                        fs.rmSync(fixture, { recursive: true, force: true });
                    }
                });
            }
        });
    };
}
