// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { exec } from 'node:child_process';
import { promisify } from 'node:util';

export interface CommandResult {
    stdout: string;
    stderr: string;
}

// Compatibility helper for existing shell commands. This preserves shell
// interpretation; it does not make interpolated input safe. Prefer execFile
// or filesystem APIs for new code that does not require shell semantics.
export const execCommand: (command: string) => Promise<CommandResult> = promisify(exec);
