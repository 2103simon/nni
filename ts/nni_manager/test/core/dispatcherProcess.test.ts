// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'node:assert/strict';
import { once } from 'node:events';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

import { spawnDispatcher } from '../../core/dispatcher_process';

describe('dispatcher process launch', () => {
    it('preserves executable path, literal arguments, environment, cwd and child PID', async () => {
        const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'nni dispatcher '));
        try {
            // A symlink avoids copying the Node binary. Windows symlink creation
            // may require privileges; use the actual executable there.
            let executable = process.execPath;
            if (process.platform !== 'win32') {
                executable = path.join(cwd, 'node with spaces');
                fs.symlinkSync(process.execPath, executable);
            }

            const args = ['two words', '', '"quoted"', '$HOME', 'literal;separator', 'line\nbreak'];
            const script = 'console.log(JSON.stringify({ args: process.argv.slice(1), cwd: process.cwd(), '
                + 'env: process.env.NNI_DISPATCHER_TEST, pid: process.pid }))';
            const child = await spawnDispatcher(
                [executable, '-e', script, '--', ...args],
                ['ignore', 'pipe', 'inherit'], cwd, { ...process.env, NNI_DISPATCHER_TEST: 'test value' }
            );

            let output = '';
            child.stdout!.setEncoding('utf8');
            child.stdout!.on('data', chunk => { output += chunk; });
            const [code, signal] = await once(child, 'close');
            assert.equal(code, 0);
            assert.equal(signal, null);
            const result = JSON.parse(output);
            assert.deepEqual(result.args, args);
            assert.equal(fs.realpathSync(result.cwd), fs.realpathSync(cwd));
            assert.equal(result.env, 'test value');
            assert.equal(result.pid, child.pid);
        } finally {
            fs.rmSync(cwd, { recursive: true, force: true });
        }
    });

    it('rejects startup when the executable does not exist', async () => {
        const cwd = fs.mkdtempSync(path.join(os.tmpdir(), 'nni missing dispatcher '));
        try {
            await assert.rejects(spawnDispatcher(
                [path.join(cwd, 'missing-executable')], 'ignore', cwd, process.env
            ), { code: 'ENOENT' });
        } finally {
            fs.rmSync(cwd, { recursive: true, force: true });
        }
    });

    it('preserves the exit code of a successfully spawned child that fails', async () => {
        const child = await spawnDispatcher(
            [process.execPath, '-e', 'process.exit(7)'], 'ignore', process.cwd(), process.env
        );
        const [code, signal] = await once(child, 'close');
        assert.equal(code, 7);
        assert.equal(signal, null);
    });
});
