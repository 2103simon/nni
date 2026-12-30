// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { closeSync, constants, fstatSync, openSync, readSync } from 'node:fs';
import { TextDecoder } from 'node:util';
import { HttpBudgetError } from './httpOperationBudget';

// A Kubernetes Secret is limited to 1 MiB of decoded data. Read at most
// one additional byte, reject non-regular files, and never log the contents.
const limit = 1024 * 1024;
export function readKubernetesRegistryCredential(path: string): string {
    let fd: number | undefined;
    try {
        fd = openSync(path, constants.O_RDONLY | constants.O_NONBLOCK);
        const info = fstatSync(fd);
        if (!info.isFile() || info.size === 0 || info.size > limit) { throw new HttpBudgetError('invalid'); }
        const buffer = Buffer.alloc(limit + 1);
        let offset = 0;
        while (offset < buffer.length) {
            const count = readSync(fd, buffer, offset, buffer.length - offset, null);
            if (count === 0) { break; }
            offset += count;
        }
        if (offset === 0 || offset > limit) { throw new HttpBudgetError('invalid'); }
        const bytes = buffer.subarray(0, offset);
        const parsed: unknown = JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(bytes));
        if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) { throw new HttpBudgetError('invalid'); }
        return bytes.toString('base64');
    } catch { throw new HttpBudgetError('invalid'); }
    finally { if (fd !== undefined) { closeSync(fd); } }
}
