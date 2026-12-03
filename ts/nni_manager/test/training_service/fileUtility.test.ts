// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

'use strict';
import * as assert from 'assert';
import * as chai from 'chai';
import * as fs from 'fs';
import * as path from 'path';
import * as os from 'os';
import { extractSync, listSync } from 'tar';
import { execCopydir, tarAdd, validateCodeDir } from '../../training_service/common/util';

describe('fileUtility', () => {
    /*
    Test file utilities, includes:
    - Copy directory
    - Ignore with ignore file
    - Add to tar
    */

    let fixtureRoot: string | undefined;
    let sourceDir: string;
    let destDir: string;

    beforeEach(() => {
        fixtureRoot = fs.mkdtempSync(path.join(os.tmpdir(), 'nni-file-utility-'));
        sourceDir = path.join(fixtureRoot, 'source');
        destDir = path.join(fixtureRoot, 'dest');
        fs.mkdirSync(sourceDir);
        fs.writeFileSync(path.join(sourceDir, '.nniignore'), 'abc\nxyz');
        fs.writeFileSync(path.join(sourceDir, 'abc'), '123');
        fs.writeFileSync(path.join(sourceDir, 'abcd'), '1234');
        fs.mkdirSync(path.join(sourceDir, 'xyz'));
        fs.mkdirSync(path.join(sourceDir, 'xyy'));
        fs.mkdirSync(path.join(sourceDir, 'www'));
        fs.mkdirSync(path.join(sourceDir, 'xx'));  // empty dir
        fs.writeFileSync(path.join(sourceDir, 'xyy', '.nniignore'), 'qq');  // nested nniignore
        fs.writeFileSync(path.join(sourceDir, 'xyy', 'abc'), '123');
        fs.writeFileSync(path.join(sourceDir, 'xyy', 'qq'), '1234');
        fs.writeFileSync(path.join(sourceDir, 'xyy', 'pp'), '1234');
        fs.writeFileSync(path.join(sourceDir, 'www', '.nniignore'), 'pp');  // pop nniignore
        fs.writeFileSync(path.join(sourceDir, 'www', 'abc'), '123');
        fs.writeFileSync(path.join(sourceDir, 'www', 'qq'), '1234');
        fs.writeFileSync(path.join(sourceDir, 'www', 'pp'), '1234');
    });

    afterEach(() => {
        if (fixtureRoot !== undefined) {
            fs.rmSync(fixtureRoot, { recursive: true, force: true });
            fixtureRoot = undefined;
        }
    });

    it('Test file copy', async () => {
        await execCopydir(sourceDir, destDir);
        const existFiles = [
            'abcd',
            'xyy',
            'xx',
            path.join('xyy', '.nniignore'),
            path.join('xyy', 'pp'),
            path.join('www', '.nniignore'),
            path.join('www', 'qq'),
        ]
        const notExistFiles = [
            'abc',
            'xyz',
            path.join('xyy', 'abc'),
            path.join('xyy', 'qq'),
            path.join('www', 'pp'),
            path.join('www', 'abc'),
        ]
        existFiles.forEach(d => assert.ok(fs.existsSync(path.join(destDir, d))));
        notExistFiles.forEach(d => assert.ok(!fs.existsSync(path.join(destDir, d))));
    });

    it('Test file copy without ignore', async () => {
        fs.unlinkSync(path.join(sourceDir, '.nniignore'));
        await execCopydir(sourceDir, destDir);
        assert.ok(fs.existsSync(path.join(destDir, 'abcd')));
        assert.ok(fs.existsSync(path.join(destDir, 'abc')));
        assert.ok(fs.existsSync(path.join(destDir, 'xyz')));
        assert.ok(fs.existsSync(path.join(destDir, 'xyy')));
        assert.ok(fs.existsSync(path.join(destDir, 'xx')));
    });

    it('Test tar file', async () => {
        const tarPath = `${destDir}.tar`;
        fs.writeFileSync(path.join(sourceDir, 'empty.txt'), '');
        const executable = path.join(sourceDir, 'run.sh');
        fs.writeFileSync(executable, '#!/bin/sh\nexit 0\n', { mode: 0o755 });
        if (process.platform !== 'win32') {
            fs.chmodSync(executable, 0o755);
        }
        await tarAdd(tarPath, sourceDir);
        assert.ok(fs.existsSync(tarPath));
        fs.mkdirSync(destDir);
        extractSync({ file: tarPath, cwd: destDir, chmod: true });
        assert.strictEqual(fs.readFileSync(path.join(destDir, 'abcd'), 'utf8'), '1234');
        assert.ok(!fs.existsSync(path.join(destDir, 'abc')));
        assert.ok(!fs.existsSync(path.join(destDir, 'xyz')));
        assert.ok(fs.statSync(path.join(destDir, 'xx')).isDirectory());
        assert.strictEqual(fs.statSync(path.join(destDir, 'empty.txt')).size, 0);
        assert.strictEqual(fs.readFileSync(path.join(destDir, 'run.sh'), 'utf8'), '#!/bin/sh\nexit 0\n');
        if (process.platform !== 'win32') {
            assert.strictEqual(fs.statSync(path.join(destDir, 'run.sh')).mode & 0o777, 0o755);
        }
    });

    it('archives each permitted path once without reintroducing ignored descendants', async () => {
        const tarPath = `${destDir}.tar`;
        await tarAdd(tarPath, sourceDir);

        const entries: string[] = [];
        listSync({
            file: tarPath,
            onEntry: entry => { entries.push(entry.path.replace(/\/$/, '')); }
        });

        const expected = [
            '.nniignore', 'abcd', 'www', 'www/.nniignore', 'www/qq',
            'xx', 'xyy', 'xyy/.nniignore', 'xyy/pp'
        ];
        assert.deepStrictEqual(entries.sort(), expected.sort());

        fs.mkdirSync(destDir);
        extractSync({ file: tarPath, cwd: destDir, chmod: true });
        for (const name of ['abc', 'xyz', 'xyy/abc', 'xyy/qq', 'www/abc', 'www/pp']) {
            assert.ok(!fs.existsSync(path.join(destDir, name)), name);
        }
        assert.strictEqual(fs.readFileSync(path.join(destDir, 'xyy', 'pp'), 'utf8'), '1234');
        assert.strictEqual(fs.readFileSync(path.join(destDir, 'www', 'qq'), 'utf8'), '1234');
        assert.ok(fs.statSync(path.join(destDir, 'xx')).isDirectory());
    });

    it('Validate code ok', async () => {
        assert.ok(await validateCodeDir(sourceDir) > 0);
    });

    it('Validate code too many files', async () => {
        for (let i = 0; i < 2000; ++i)
            fs.writeFileSync(path.join(sourceDir, `${i}.txt`), 'a');
        try {
            await validateCodeDir(sourceDir);
        } catch (error) {
            chai.expect((error as any).message).to.contains('many files');
            return;
        }
        chai.expect.fail(null, null, 'Did not fail.');
    });

    it('Validate code too many files ok', async() => {
        for (let i = 0; i < 2000; ++i)
            fs.writeFileSync(path.join(sourceDir, `${i}.txt`), 'a');
        fs.writeFileSync(path.join(sourceDir, '.nniignore'), '*.txt');
        assert.ok(await validateCodeDir(sourceDir) > 0);
    });
});
