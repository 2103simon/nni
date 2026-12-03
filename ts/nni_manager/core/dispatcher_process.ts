// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { ChildProcess, spawn, StdioOptions } from 'node:child_process';
import { once } from 'node:events';

/**
 * Start the Python dispatcher directly. Its command is an executable and
 * argument vector, not a shell command. Keep the existing Windows detachment.
 */
export async function spawnDispatcher(
    command: string[], stdio: StdioOptions, cwd: string, env: NodeJS.ProcessEnv
): Promise<ChildProcess> {
    const child = spawn(command[0], command.slice(1), {
        stdio,
        cwd,
        env,
        shell: false,
        detached: process.platform === 'win32'
    });

    // A missing executable now emits an error directly instead of starting
    // a shell which fails later. Reject startup rather than crash the manager.
    await once(child, 'spawn');
    return child;
}
