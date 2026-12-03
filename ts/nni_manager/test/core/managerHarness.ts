// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import path from 'node:path';

export function managerTestPython(env: NodeJS.ProcessEnv, home: string): string {
    const expectedHome = env['NNI_TEST_HOME'];
    if (!expectedHome || !path.isAbsolute(expectedHome) || path.resolve(expectedHome) !== path.resolve(home)) {
        throw new Error('Set NNI_TEST_HOME to a fresh isolated HOME before running manager integration tests');
    }
    const python = env['NNI_TEST_PYTHON'];
    if (!python || !path.isAbsolute(python) || python.includes('\0')) {
        throw new Error('Set NNI_TEST_PYTHON to an absolute interpreter path');
    }
    return python;
}

export function terminateTestDispatcher(
    pid: unknown, kill: (pid: number, signal: NodeJS.Signals) => unknown = process.kill
): void {
    // Never signal PID 0, negative PIDs, PID 1, our own process, or invalid values.
    if (typeof pid !== 'number' || !Number.isSafeInteger(pid) || pid <= 1 || pid === process.pid) {
        return;
    }
    try {
        kill(pid, 'SIGTERM');
    } catch (error) {
        if ((error as NodeJS.ErrnoException).code !== 'ESRCH') {
            throw error;
        }
    }
}
