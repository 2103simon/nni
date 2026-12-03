// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

import { execMkdir, execNewFile, execRemove, execTail } from '../../training_service/common/util';

describe('training service command utilities', () => {
    it('creates, reads and removes files in a temporary directory', async () => {
        const root = fs.mkdtempSync(path.join(os.tmpdir(), 'nni-command-utils-'));
        try {
            const directory = path.join(root, 'nested with spaces');
            const filename = path.join(directory, 'metric.txt');
            await execMkdir(directory);
            await execNewFile(filename);
            assert.ok(fs.statSync(filename).isFile());
            fs.writeFileSync(filename, 'first\nlast\n');
            const result = await execTail(filename);
            assert.equal(result.stdout.trimEnd(), 'last');
            assert.equal(result.stderr, '');
            await execRemove(directory);
            assert.ok(!fs.existsSync(directory));
        } finally {
            fs.rmSync(root, { recursive: true, force: true });
        }
    });

    it('creates shared directories using the existing share mode', async () => {
        const root = fs.mkdtempSync(path.join(os.tmpdir(), 'nni-command-share-'));
        try {
            const directory = path.join(root, 'shared', 'nested');
            await execMkdir(directory, true);
            assert.ok(fs.statSync(directory).isDirectory());
            await execRemove(path.join(root, 'shared'));
            assert.ok(!fs.existsSync(directory));
        } finally {
            fs.rmSync(root, { recursive: true, force: true });
        }
    });
});
