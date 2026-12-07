// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import childProcess from 'node:child_process';
import crypto from 'node:crypto';
import { DatabaseSync } from 'node:sqlite';
import { heldRegistryPath, registryLockPath, withRegistryLockNoWait } from '../../extensions/experiments_manager/registryLock';
import { serializeRegistry } from '../../extensions/experiments_manager/registryJson';
import { publishRegistry, readRegistry, RegistryPublicationError } from '../../extensions/experiments_manager/registryPublication';

const original = Buffer.from('{"old":{"status":"RUNNING"},"legacy":["x",null]}\n');
const replacement = { old: { status: 'STOPPED' }, legacy: ['x', null], added: { port: 'N/A', name: 'caf\u00e9' } };
const next = serializeRegistry(replacement);
// The pinned driver always provides an absolute interpreter. Ordinary test
// runs may resolve the existing test convention 'python' to its absolute path.
const python = process.env['NNI_REGISTRY_TEST_PYTHON'] ?? childProcess.execFileSync(
    'python', ['-I', '-S', '-c', 'import sys; print(sys.executable)'], { encoding: 'utf8' }).trim();
const flags = fs.constants;

// Restore all fault injections before unwinding the actual SQLite callback.
function patch<T>(object: any, name: string, value: any, callback: () => T): T {
    const saved = object[name];
    object[name] = value;
    try { return callback(); } finally { object[name] = saved; }
}
function failPhase(callback: () => void, phase: string, published: boolean | null = false, durable = false): RegistryPublicationError {
    let caught: unknown;
    try { callback(); } catch (error) { caught = error; }
    assert(caught instanceof RegistryPublicationError, String(caught));
    assert.equal(caught.phase, phase);
    assert.equal(caught.published, published);
    assert.equal(caught.durable, durable);
    return caught;
}
function setMetadata(file: string, kind: string): void {
    const code = [
        'import os,struct,sys',
        'file,kind=sys.argv[1:]',
        'if kind == "xattr": os.setxattr(file,"user.nni-test",b"keep")',
        'else:',
        '    acl=struct.pack("<I",2)+b"".join(struct.pack("<HHI",*e) for e in [(1,6,0xffffffff),(2,4,os.getuid()),(4,4,0xffffffff),(16,4,0xffffffff),(32,0,0xffffffff)])',
        '    os.setxattr(file,"system.posix_acl_"+kind,acl)'
    ].join('\n');
    const result = childProcess.spawnSync(python, ['-I', '-S', '-c', code, file, kind], { encoding: 'utf8' });
    assert.equal(result.status, 0, String(result.error ?? result.stderr));
}
function attrs(file: string): string {
    const result = childProcess.spawnSync(python, ['-I', '-S', '-c',
        'import os,sys,json; print(json.dumps({k:os.getxattr(sys.argv[1],k).hex() for k in sorted(os.listxattr(sys.argv[1]))}))', file], { encoding: 'utf8' });
    assert.equal(result.status, 0, String(result.error ?? result.stderr));
    return result.stdout;
}

describe('experiment registry atomic publication', () => {
    let root: string;
    let file: string;
    beforeEach(() => {
        assert(path.isAbsolute(python), 'Set NNI_REGISTRY_TEST_PYTHON to the pinned absolute interpreter');
        root = fs.mkdtempSync(path.join(os.tmpdir(), 'nni-publish-[literal] {braces} '));
        file = path.join(root, '.experiment');
        fs.writeFileSync(file, original, { mode: 0o640 });
        fs.chmodSync(file, 0o640);
    });
    afterEach(() => { fs.rmSync(root, { recursive: true, force: true }); });
    const locked = <T>(callback: () => T & (T extends PromiseLike<unknown> ? never : unknown)): T => withRegistryLockNoWait(file, callback);
    function publish(): void { publishRegistry(file, replacement, python); }
    function unchanged(): void {
        assert.deepEqual(fs.readFileSync(file), original);
        assert.deepEqual(fs.readdirSync(root).sort(), ['.experiment', '.experiment.sqlite-lock']);
    }
    it('requires active lock and rejects another registry', () => {
        assert.throws(() => readRegistry(file), /not held/);
        assert.throws(() => publish(), /not held/);
        locked(() => {
            assert.equal(heldRegistryPath(file), file);
            assert.throws(() => readRegistry(file + '.other'), /not held/);
        });
        assert.throws(() => heldRegistryPath(file), /not held/);
        assert.deepEqual(fs.readFileSync(file), original);
    });
    it('does not expose held path during acquisition or after a thrown callback', () => {
        const sentinel = new Error('injected');
        const exec = DatabaseSync.prototype.exec;
        let acquisitions = 0;
        patch(DatabaseSync.prototype, 'exec', function(this: DatabaseSync, sql: string): void {
            if (sql === 'BEGIN IMMEDIATE') {
                acquisitions++; assert.throws(() => heldRegistryPath(file), /not held/);
            }
            exec.call(this, sql);
        }, () => assert.throws(() => locked(() => { throw sentinel; }), error => error === sentinel));
        assert.equal(acquisitions, 1);
        assert.throws(() => heldRegistryPath(file), /not held/);
        locked(() => assert.equal(heldRegistryPath(file), file));
    });
    it('returns exact snapshot and replaces with complete bytes under stable sidecar', () => {
        locked(() => {
            const old = fs.statSync(file, { bigint: true });
            const side = fs.statSync(registryLockPath(file), { bigint: true });
            const snapshot = readRegistry(file);
            assert.deepEqual(snapshot.raw, original);
            assert.deepEqual(snapshot.value, JSON.parse(original.toString()));
            publish();
            assert.deepEqual(snapshot.raw, original);
            assert.deepEqual(readRegistry(file), { raw: next, value: replacement });
            const now = fs.statSync(file, { bigint: true });
            assert.notEqual(now.ino, old.ino);
            assert.equal(now.uid, old.uid); assert.equal(now.gid, old.gid);
            assert.equal(now.mode & 0o777n, old.mode & 0o777n);
            const after = fs.statSync(registryLockPath(file), { bigint: true });
            assert.equal(after.ino, side.ino); assert.equal(after.dev, side.dev);
        });
        assert.deepEqual(fs.readdirSync(root).sort(), ['.experiment', '.experiment.sqlite-lock']);
    });
    it('preserves Node missing registry error without initialization', () => {
        fs.unlinkSync(file);
        locked(() => {
            assert.throws(() => readRegistry(file), /ENOENT/);
            failPhase(publish, 'read');
        });
        assert.deepEqual(fs.readdirSync(root), ['.experiment.sqlite-lock']);
    });
    it('accepts empty mapping and leaves abandoned temp untouched', () => {
        fs.writeFileSync(file, '{}');
        const orphan = file + '.tmp-orphan'; fs.writeFileSync(orphan, 'never promote');
        locked(() => {
            assert.deepEqual(readRegistry(file).value, {});
            publishRegistry(file, {}, python);
        });
        assert.equal(fs.readFileSync(file, 'utf8'), '{}');
        assert.equal(fs.readFileSync(orphan, 'utf8'), 'never promote');
    });
    for (const mode of [0o600, 0o640, 0o644, 0o660]) {
        it(`preserves ordinary mode ${mode.toString(8)}`, () => {
            fs.chmodSync(file, mode);
            locked(publish);
            assert.equal(fs.statSync(file).mode & 0o777, mode);
        });
    }
    for (const [label, raw] of [ ['empty', ''], ['nonobject', '[]'], ['malformed', '{'], ['duplicate', '{"a":1,"a":2}'],
        ['marker', '{"__nni_obj__":null}'], ['unsafe', '{"e":9007199254740993}'], ['negative_zero', '{"e":-0}'],
        ['invalid_utf8', Buffer.from([0xff])] ] as const) {
        it(`rejects invalid existing ${label}`, () => {
            fs.writeFileSync(file, raw);
            const before = fs.readFileSync(file);
            locked(() => { assert.throws(() => readRegistry(file)); failPhase(publish, 'read'); });
            assert.deepEqual(fs.readFileSync(file), before);
            assert.deepEqual(fs.readdirSync(root).sort(), ['.experiment', '.experiment.sqlite-lock']);
        });
    }
    it('rejects outgoing invalid data before metadata or temporary file operations', () => {
        locked(() => patch(childProcess, 'spawnSync', () => assert.fail('spawned'), () => {
            failPhase(() => publishRegistry(file, { e: NaN }, python), 'serialize');
        }));
        unchanged();
    });
    for (const kind of ['symlink', 'hardlink', 'directory', 'fifo']) {
        it(`rejects unsupported identity ${kind}`, () => {
            const other = path.join(root, 'other'); fs.renameSync(file, other);
            if (kind === 'symlink') { fs.symlinkSync(other, file); }
            else if (kind === 'hardlink') { fs.linkSync(other, file); }
            else if (kind === 'directory') { fs.mkdirSync(file); }
            else { assert.equal(childProcess.spawnSync(python, ['-I', '-S', '-c', 'import os,sys; os.mkfifo(sys.argv[1])', file]).status, 0); }
            assert.throws(() => locked(publish), /Unsupported/);
            assert.deepEqual(fs.readFileSync(other), original);
            assert(!fs.existsSync(file + '.sqlite-lock'));
        });
    }
    it('rejects special mode before replacement', () => {
        fs.chmodSync(file, 0o4640);
        locked(() => failPhase(publish, 'read'));
        unchanged(); assert.equal(fs.statSync(file).mode & 0o7777, 0o4640);
    });
    for (const kind of ['xattr', 'access', 'default']) {
        it(`refuses extended metadata ${kind}`, () => {
            const target = kind === 'default' ? root : file;
            setMetadata(target, kind);
            const before = attrs(target); assert.notEqual(before.trim(), '{}');
            locked(() => failPhase(publish, kind === 'default' ? 'metadata' : 'read'));
            unchanged(); assert.equal(attrs(target), before);
        });
    }
    for (const kind of ['relative', 'missing', 'nonzero', 'malformed', 'stderr', 'wrong_identity', 'timeout', 'oversized']) {
        it(`refuses metadata helper ${kind}`, () => {
            const real = childProcess.spawnSync;
            const code: Record<string, string> = { nonzero: 'raise SystemExit(7)', malformed: 'print("wrong")',
                stderr: 'import sys; print("bad",file=sys.stderr)', wrong_identity: 'print("0:0")', timeout: 'import time; time.sleep(10)',
                oversized: 'print("x"*100000)' };
            let observed: { status: number | null; signal: string | null; error?: NodeJS.ErrnoException } | undefined;
            locked(() => {
                if (kind === 'relative' || kind === 'missing') {
                    failPhase(() => publishRegistry(file, replacement, kind === 'relative' ? 'python' : path.join(root, 'absent')), 'read');
                } else {
                    patch(childProcess, 'spawnSync', (exe: string, args: string[], options: any) => {
                        assert.equal(exe, python); assert.deepEqual(args.slice(0, 3), ['-I','-S','-c']);
                        assert.equal(options.shell, false); assert.equal(options.timeout, 2000);
                        assert.equal(options.stdio.length, 4); assert.deepEqual(options.env, { LANG: 'C.UTF-8' });
                        const result = real(exe, [...args.slice(0, 3), code[kind]], { ...options, timeout: kind === 'timeout' ? 150 : 2000 });
                        observed = result; return result;
                    }, () => failPhase(publish, 'read'));
                }
            });
            if (kind !== 'relative' && kind !== 'missing') {
                assert(observed !== undefined);
                if (kind === 'timeout') { assert.equal(observed.error?.code, 'ETIMEDOUT'); assert.equal(observed.signal, 'SIGKILL'); }
                else if (kind === 'oversized') { assert.equal(observed.error?.code, 'ENOBUFS'); }
                else { assert.equal(observed.status, kind === 'nonzero' ? 7 : 0); }
            }
            unchanged();
        });
    }
    it('checks original and temp descriptors separately and never passes the registry pathname', () => {
        const real = childProcess.spawnSync;
        const identities: bigint[] = [];
        locked(() => patch(childProcess, 'spawnSync', (exe: string, args: string[], options: any) => {
            assert.equal(exe, python); assert.equal(args.length, 4); assert(!args.some(a => a.includes(file)));
            assert.equal(options.stdio.length, 4); identities.push(fs.fstatSync(options.stdio[3], { bigint: true }).ino);
            return real(exe, args, options);
        }, publish));
        assert.equal(identities.length, 2); assert.notEqual(identities[0], identities[1]);
        assert.equal(fs.statSync(file, { bigint: true }).ino, identities[1]);
    });
    it('refuses a second helper failure and cleans only its owned temporary', () => {
        const real = childProcess.spawnSync; let calls = 0;
        locked(() => patch(childProcess, 'spawnSync', (exe: string, args: string[], options: any) => {
            calls++;
            return real(exe, calls === 2 ? [...args.slice(0, 3), 'raise SystemExit(7)'] : args, options);
        }, () => failPhase(publish, 'metadata')));
        assert.equal(calls, 2); unchanged();
    });
    it('read snapshot does not run the metadata helper', () => {
        locked(() => patch(childProcess, 'spawnSync', () => assert.fail('spawned'), () => {
            assert.deepEqual(readRegistry(file).raw, original);
        }));
        unchanged();
    });
    it('does not overwrite or unlink an exclusive temporary collision', () => {
        const other = file + '.tmp-' + '00'.repeat(16); fs.symlinkSync(file, other);
        locked(() => patch(crypto, 'randomBytes', () => Buffer.alloc(16), () => failPhase(publish, 'create')));
        assert(fs.lstatSync(other).isSymbolicLink()); assert.deepEqual(fs.readFileSync(file), original);
    });
    it('handles short writes to completion', () => {
        const write = fs.writeSync;
        let count = 0;
        locked(() => patch(fs, 'writeSync', (fd: number, buf: Buffer, offset: number, length: number) => {
            count++; return write(fd, buf, offset, Math.min(7, length));
        }, publish));
        assert(count > 1); assert.deepEqual(fs.readFileSync(file), next);
    });
    it('refuses zero writes', () => {
        locked(() => patch(fs, 'writeSync', () => 0, () => failPhase(publish, 'write'))); unchanged();
    });
    it('retains primary partial-write error and removes owned temp', () => {
        const write = fs.writeSync; const error = new Error('injected write'); let calls = 0;
        locked(() => patch(fs, 'writeSync', (fd: number, buf: Buffer, offset: number) => {
            if (calls++ === 0) { return write(fd, buf, offset, 1); } throw error;
        }, () => assert.equal(failPhase(publish, 'write').cause, error))); unchanged();
    });
    it('preserves primary and secondary cleanup errors including undefined', () => {
        locked(() => patch(fs, 'writeSync', () => { throw undefined; }, () => patch(fs, 'unlinkSync', () => { throw new Error('unlink failure'); }, () => {
            const error = failPhase(publish, 'write'); assert(error.cause instanceof AggregateError);
            assert.equal(error.cause.errors[0], undefined); assert.match(String(error.cause.errors[1].cause), /unlink failure/);
        })));
        assert.deepEqual(fs.readFileSync(file), original); assert.equal(fs.readdirSync(root).filter(n => n.includes('.tmp-')).length, 1);
    });
    it('retains unverifiable temporary file and original identity error', () => {
        const open = fs.openSync; const stat = fs.fstatSync; const close = fs.closeSync;
        const primary = new Error('injected temporary identity failure');
        let tempFd: number | undefined;
        let closes = 0;
        locked(() => patch(fs, 'openSync', (name: string, mode: number, permissions?: number) => {
            const fd = open(name, mode, permissions);
            if ((mode & flags.O_EXCL) !== 0) { tempFd = fd; }
            return fd;
        }, () => patch(fs, 'fstatSync', (fd: number, options: any) => {
            if (fd === tempFd) { throw primary; }
            return stat(fd, options);
        }, () => patch(fs, 'closeSync', (fd: number) => {
            if (fd === tempFd) { closes++; }
            close(fd);
        }, () => {
            const error = failPhase(publish, 'create');
            assert(error.cause instanceof AggregateError);
            assert.equal(error.cause.errors.length, 2);
            assert.equal(error.cause.errors[0], primary);
            assert.match(String(error.cause.errors[1].cause), /Cannot verify temporary registry identity/);
        }))));
        assert.notEqual(tempFd, undefined);
        assert.equal(closes, 1);
        assert.deepEqual(fs.readFileSync(file), original);
        const names = fs.readdirSync(root).filter(name => name.includes('.tmp-'));
        assert.equal(names.length, 1);
        assert.equal(fs.statSync(path.join(root, names[0])).size, 0);
    });
    for (const failure of ['chown_error', 'ownership_mismatch']) {
        it(`refuses ${failure} before replacement`, () => {
            const stat = fs.fstatSync; const inode = fs.statSync(file, { bigint: true }).ino;
            let calls = 0;
            locked(() => patch(fs, 'fstatSync', (fd: number, options: any) => {
                const info = stat(fd, options);
                if (options?.bigint && BigInt(info.ino) === inode) {
                    Object.assign(info, { uid: BigInt(info.uid) + 1n });
                }
                return info;
            }, () => patch(fs, 'fchownSync', () => {
                calls++; if (failure === 'chown_error') { throw new Error('injected chown failure'); }
            }, () => failPhase(publish, 'metadata'))));
            assert.equal(calls, 1); unchanged();
        });
    }
    for (const [method, phase] of [['fchmodSync','metadata'], ['renameSync','replace']] as const) {
        it(`classifies ${method} failure before publication`, () => {
            const error = new Error(method);
            locked(() => patch(fs, method, () => { throw error; }, () => assert.equal(failPhase(publish, phase).cause, error)));
            unchanged();
        });
    }
    for (const dir of [false, true]) {
        it(`classifies ${dir ? 'directory' : 'file'} fsync failure`, () => {
            const sync = fs.fsyncSync; const error = new Error('sync failure');
            locked(() => patch(fs, 'fsyncSync', (fd: number) => {
                if (fs.fstatSync(fd).isDirectory() === dir) { throw error; } sync(fd);
            }, () => assert.equal(failPhase(publish, dir ? 'directory-sync' : 'file-sync', dir).cause, error)));
            if (dir) { assert.deepEqual(fs.readFileSync(file), next); } else { unchanged(); }
        });
    }
    for (const dir of [false, true]) {
        it(`classifies ${dir ? 'directory' : 'temporary'} close failure without retrying close`, () => {
            const close = fs.closeSync; const open = fs.openSync; let tempFd = -1; let failures = 0;
            locked(() => patch(fs, 'openSync', (name: string, options: number, mode?: number) => {
                const fd = open(name, options, mode); if ((options & flags.O_EXCL) !== 0) { tempFd = fd; } return fd;
            }, () => patch(fs, 'closeSync', (fd: number) => {
                const target = dir ? fs.fstatSync(fd).isDirectory() : fd === tempFd;
                close(fd); if (target) { failures++; throw new Error('close failure'); }
            }, () => failPhase(publish, dir ? 'directory-close' : 'file-close', dir, dir))));
            assert.equal(failures, 1);
            if (dir) { assert.deepEqual(fs.readFileSync(file), next); } else { unchanged(); }
        });
    }
    it('reconciles an error after actual replacement without replay', () => {
        const rename = fs.renameSync; let calls = 0; const error = new Error('after replace');
        locked(() => patch(fs, 'renameSync', (a: string,b: string) => { calls++; rename(a,b); throw error; }, () => {
            assert.equal(failPhase(publish, 'replace', true).cause, error);
        }));
        assert.equal(calls, 1); assert.deepEqual(fs.readFileSync(file), next);
    });
    it('reports unknown replacement outcome and leaves owned orphan if reconciliation fails', () => {
        const stat = fs.lstatSync; let attempted = false;
        locked(() => patch(fs, 'lstatSync', (name: string, options: any) => {
            if (attempted) { throw new Error('reconciliation unavailable'); } return stat(name, options);
        }, () => patch(fs, 'renameSync', () => { attempted = true; throw new Error('replace unavailable'); }, () => {
            assert(failPhase(publish, 'replace', null).cause instanceof AggregateError);
        })));
        assert.deepEqual(fs.readFileSync(file), original); assert.equal(fs.readdirSync(root).filter(n => n.includes('.tmp-')).length, 1);
    });
    it('synchronizes file before replace and directory after replace while lock is held', () => {
        const sync = fs.fsyncSync; const rename = fs.renameSync; const phases: string[] = [];
        locked(() => patch(fs, 'fsyncSync', (fd: number) => {
            assert.equal(heldRegistryPath(file), file); phases.push(fs.fstatSync(fd).isDirectory() ? 'directory' : 'file'); sync(fd);
        }, () => patch(fs, 'renameSync', (a: string,b: string) => {
            assert.equal(heldRegistryPath(file), file); phases.push('replace'); rename(a,b);
        }, publish)));
        assert.deepEqual(phases, ['file','replace','directory']);
    });
    it('uses the canonical existing parent for alias paths', () => {
        const dir = path.join(root, 'sub'); fs.mkdirSync(dir); const alias = path.join(root, 'alias'); fs.symlinkSync(dir, alias);
        const name = alias + '/../.experiment';
        withRegistryLockNoWait(name, () => { assert.equal(heldRegistryPath(name), file); publishRegistry(name, replacement, python); });
        assert.deepEqual(fs.readFileSync(file), next);
    });
});
