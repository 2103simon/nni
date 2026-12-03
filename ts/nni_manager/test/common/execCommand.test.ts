// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'node:assert/strict';

import { execCommand } from '../../common/exec_command';

const windows = process.platform === 'win32';

describe('native promise-based shell command execution', () => {
    it('returns stdout and empty stderr on success', async () => {
        const result = await execCommand(windows ? 'echo hello' : 'printf hello');
        assert.equal(result.stdout.trimEnd(), 'hello');
        assert.equal(result.stderr, '');
    });

    it('resolves successful commands that write to stderr', async () => {
        const result = await execCommand(windows ? 'echo warning 1>&2' : 'printf warning >&2');
        assert.equal(result.stdout, '');
        assert.equal(result.stderr.trimEnd(), 'warning');
    });

    it('preserves shell composition and separate output streams', async () => {
        const command = windows ? 'echo output&echo warning 1>&2' : 'printf output; printf warning >&2';
        const result = await execCommand(command);
        assert.equal(result.stdout.trimEnd(), 'output');
        assert.equal(result.stderr.trimEnd(), 'warning');
    });

    it('rejects nonzero exits with the exit code and both output streams', async () => {
        const command = windows ? 'echo output&echo error 1>&2&exit /b 7' : 'printf output; printf error >&2; exit 7';
        await assert.rejects(execCommand(command), (error: unknown) => {
            assert.ok(error instanceof Error);
            const failure = error as Error & { code: number; stdout: string; stderr: string };
            assert.equal(failure.code, 7);
            assert.equal(failure.stdout.trimEnd(), 'output');
            assert.equal(failure.stderr.trimEnd(), 'error');
            return true;
        });
    });
});
