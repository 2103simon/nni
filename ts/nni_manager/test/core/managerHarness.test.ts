// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'node:assert/strict';
import path from 'node:path';
import { managerTestPython, terminateTestDispatcher } from './managerHarness';

describe('manager integration test harness', () => {
    const root = path.parse(process.cwd()).root;
    const home = path.join(root, 'nni-test-home');
    const python = path.join(root, 'nni-test-python');
    const env = { NNI_TEST_HOME: home, NNI_TEST_PYTHON: python };

    it('requires an explicitly matching absolute isolated home', () => {
        assert.throws(() => managerTestPython({}, home), /NNI_TEST_HOME/);
        assert.throws(() => managerTestPython({ ...env, NNI_TEST_HOME: 'relative' }, home), /NNI_TEST_HOME/);
        assert.throws(() => managerTestPython(env, path.resolve('other-home')), /NNI_TEST_HOME/);
    });

    it('requires an explicit absolute interpreter and preserves literal path characters', () => {
        assert.throws(() => managerTestPython({ NNI_TEST_HOME: home }, home), /NNI_TEST_PYTHON/);
        assert.throws(() => managerTestPython({ ...env, NNI_TEST_PYTHON: 'python' }, home), /NNI_TEST_PYTHON/);
        assert.throws(() => managerTestPython({ ...env, NNI_TEST_PYTHON: python + '\0' }, home), /NNI_TEST_PYTHON/);
        const literal = python + ' with spaces;literal';
        assert.equal(managerTestPython({ ...env, NNI_TEST_PYTHON: literal }, home), literal);
        assert.equal(managerTestPython(env, home), python);
    });

    it('never signals invalid, group, init or own process IDs', () => {
        for (const pid of [undefined, null, 0, -1, -42, 1, NaN, Infinity, 2.5, '42', process.pid]) {
            terminateTestDispatcher(pid, () => assert.fail('Unexpected signal'));
        }
    });

    it('signals only a positive individual PID, without a shell', () => {
        const pid = process.pid + 1;
        const calls: unknown[] = [];
        terminateTestDispatcher(pid, (target, signal) => calls.push([target, signal]));
        assert.deepEqual(calls, [[pid, 'SIGTERM']]);
    });

    it('ignores a vanished process but propagates other termination errors', () => {
        const pid = process.pid + 1;
        terminateTestDispatcher(pid, () => { throw Object.assign(new Error('gone'), { code: 'ESRCH' }); });
        assert.throws(() => terminateTestDispatcher(pid, () => {
            throw Object.assign(new Error('denied'), { code: 'EPERM' });
        }), /denied/);
    });
});
