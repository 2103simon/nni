// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'assert/strict';
import fs from 'fs/promises';
import os from 'os';
import path from 'path';

import { create, extract, list } from 'tar';

import globals from 'common/globals/unittest';
import { createTarball, getTarballPath } from 'common/tarball';
import { TrialKeeper } from 'common/trial_keeper/keeper';

describe('common/tarball and trial keeper extraction', () => {
    let root: string | undefined;
    let source: string;
    let originalPaths: typeof globals.paths;
    let originalArgs: typeof globals.args;

    beforeEach(async () => {
        originalPaths = globals.paths;
        originalArgs = globals.args;
        root = await fs.mkdtemp(path.join(os.tmpdir(), 'nni-tarball-'));
        source = path.join(root, 'source');
        await fs.mkdir(source);
        globals.paths = { ...originalPaths, experimentRoot: root };
        globals.args = { ...originalArgs, ...{ environmentId: 'archive-test' } };
    });

    afterEach(async () => {
        globals.paths = originalPaths;
        globals.args = originalArgs;
        if (root !== undefined) {
            await fs.rm(root, { recursive: true, force: true });
            root = undefined;
        }
    });

    it('archives file contents using the V3 root ignore rules', async () => {
        await fs.writeFile(path.join(source, '.nniignore'), 'ignored.txt\nexcluded/\n');
        await fs.writeFile(path.join(source, 'ignored.txt'), 'excluded');
        await fs.writeFile(path.join(source, 'included.txt'), 'included');
        await fs.writeFile(path.join(source, 'empty.txt'), '');
        await fs.mkdir(path.join(source, 'excluded'));
        await fs.writeFile(path.join(source, 'excluded', 'file.txt'), 'excluded');
        await fs.mkdir(path.join(source, 'nested'));
        await fs.writeFile(path.join(source, 'nested', '.nniignore'), 'kept.txt\n');
        // V3 intentionally reads only the root .nniignore, unlike the legacy walker.
        await fs.writeFile(path.join(source, 'nested', 'kept.txt'), 'nested');
        await fs.mkdir(path.join(source, 'empty-directory'));

        const archive = await createTarball('code', source);
        assert.equal(archive, getTarballPath('code'));
        const destination = path.join(root!, 'destination');
        await fs.mkdir(destination);
        await extract({ file: archive, cwd: destination, chmod: true });

        assert.deepEqual((await fs.readdir(destination)).sort(),
            ['.nniignore', 'empty.txt', 'included.txt', 'nested']);
        assert.equal(await fs.readFile(path.join(destination, 'included.txt'), 'utf8'), 'included');
        assert.equal((await fs.stat(path.join(destination, 'empty.txt'))).size, 0);
        assert.equal(await fs.readFile(path.join(destination, 'nested', 'kept.txt'), 'utf8'), 'nested');
        assert.equal(await fs.readFile(path.join(destination, 'nested', '.nniignore'), 'utf8'), 'kept.txt\n');
    });

    if (process.platform !== 'win32') {
        it('archives an internal symbolic link without dereferencing it', async () => {
            await fs.writeFile(path.join(source, 'target.txt'), 'target');
            await fs.symlink('target.txt', path.join(source, 'link.txt'));

            const archive = await createTarball('symlink', source);
            const destination = path.join(root!, 'destination');
            await fs.mkdir(destination);
            await extract({ file: archive, cwd: destination, chmod: true });

            assert.ok((await fs.lstat(path.join(destination, 'link.txt'))).isSymbolicLink());
            assert.equal(await fs.readlink(path.join(destination, 'link.txt')), 'target.txt');
            assert.equal(await fs.readFile(path.join(destination, 'link.txt'), 'utf8'), 'target');
        });
    }

    it('extracts trial code and registers its directory after extraction', async () => {
        const executable = path.join(source, 'run.sh');
        await fs.writeFile(executable, '#!/bin/sh\nexit 0\n');
        if (process.platform !== 'win32') {
            await fs.chmod(executable, 0o755);
        }

        const archive = await createTarball('trial-code', source);
        const keeper = new TrialKeeper('archive-test', 'local', false);
        const expected = path.join(root!, 'environments', 'archive-test', 'upload', 'code');
        const registrations: Array<[string, string]> = [];
        const register = keeper.registerDirectory.bind(keeper);
        keeper.registerDirectory = (name, directory) => {
            registrations.push([name, directory]);
            register(name, directory);
        };

        // No scheduler, command server or trial process is started in this test.
        await keeper.unpackDirectory('code', archive);
        assert.deepEqual(registrations, [['code', expected]]);
        assert.equal(await fs.readFile(path.join(expected, 'run.sh'), 'utf8'), '#!/bin/sh\nexit 0\n');
        if (process.platform !== 'win32') {
            assert.equal((await fs.stat(path.join(expected, 'run.sh'))).mode & 0o777, 0o755);
        }
    });

    it('does not register a directory when the archive cannot be opened', async () => {
        const keeper = new TrialKeeper('archive-test', 'local', false);
        let registrations = 0;
        keeper.registerDirectory = () => { registrations++; };

        await assert.rejects(keeper.unpackDirectory('missing', path.join(root!, 'missing.tgz')));
        assert.equal(registrations, 0);
    });

    it('extracts only within the destination for an ordinary parent-path entry', async () => {
        const archive = path.join(root!, 'parent-path.tgz');
        const outside = path.join(root!, 'outside.txt');
        await fs.writeFile(outside, 'archive payload');
        // Construct a small local fixture with a parent-path entry. The destination
        // and any potential escaped path remain within the owned temporary root.
        await create({ file: archive, cwd: source, preservePaths: true, gzip: true }, ['../outside.txt']);
        const entries: string[] = [];
        await list({ file: archive, onEntry: entry => { entries.push(entry.path); } });
        assert.deepEqual(entries, ['../outside.txt']);
        await fs.writeFile(outside, 'sentinel');
        const destination = path.join(root!, 'destination');
        await fs.mkdir(destination);
        try {
            await extract({ file: archive, cwd: destination, chmod: true });
        } catch {
            // Rejecting an unsafe entry is also acceptable.
        }
        assert.equal(await fs.readFile(outside, 'utf8'), 'sentinel');
        assert.deepEqual(await fs.readdir(destination), []);
    });
});
