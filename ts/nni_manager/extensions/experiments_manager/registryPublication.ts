// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import fs from 'node:fs';
import path from 'node:path';
import { randomBytes } from 'node:crypto';
import childProcess from 'node:child_process';
import { heldRegistryPath } from './registryLock';
import { parseRegistry, RegistryData, serializeRegistry } from './registryJson';

export class RegistryPublicationError extends Error {
    constructor(public readonly phase: string, public readonly published: boolean | null,
        public readonly durable: boolean, cause: unknown) {
        super(`Experiment registry publication failed: ${phase}; published=${published}; durable=${durable}`, { cause });
        this.name = 'RegistryPublicationError';
    }
}

type Info = fs.BigIntStats;
const flags = fs.constants;

function regular(info: Info): void {
    if (!info.isFile() || info.nlink !== 1n) {
        throw new Error('Unsupported experiment registry file identity');
    }
}

function identity(a: Info, b: Info): boolean {
    return a.dev === b.dev && a.ino === b.ino;
}

function entry(file: string): Info | undefined {
    return fs.lstatSync(file, { bigint: true, throwIfNoEntry: false });
}

function sameEntry(file: string, expected: Info | undefined): void {
    const current = entry(file);
    if (current === undefined && expected === undefined) { return; }
    if (current === undefined || expected === undefined || !identity(current, expected)) {
        throw new Error('Experiment registry identity changed');
    }
    regular(current);
}

// Linux descriptor-anchored paths, analogous to Python dir_fd operations.
// This assumes cooperating clients and stable parent identity, not hostile rename.
function openDirectory(file: string): { fd: number; target: string } {
    if (process.platform !== 'linux') {
        throw new Error('Experiment registry publication filesystem protocol not validated on this platform');
    }
    const fd = fs.openSync(path.dirname(file), flags.O_RDONLY | flags.O_DIRECTORY | flags.O_NOFOLLOW);
    return { fd, target: `/proc/self/fd/${fd}/${path.basename(file)}` };
}

// The only executable is the trusted configured manager Python interpreter.
// No package imports, shell, PATH lookup, registry pathname or variable code.
// Return a fixed proof of descriptor identity only when there are no xattrs.
const metadataCode = [
    'import os',
    's = os.fstat(3)',
    'if os.listxattr(3): raise SystemExit(2)',
    'print(str(s.st_dev) + ":" + str(s.st_ino))'
].join('\n');

function checkMetadata(fd: number, python: string): void {
    if (!path.isAbsolute(python)) {
        throw new Error('Experiment registry metadata check requires an absolute Python interpreter');
    }
    const info = fs.fstatSync(fd, { bigint: true });
    const result = childProcess.spawnSync(python, ['-I', '-S', '-c', metadataCode], {
        stdio: ['ignore', 'pipe', 'pipe', fd], env: { LANG: 'C.UTF-8' }, encoding: 'utf8',
        shell: false, timeout: 2000, killSignal: 'SIGKILL', maxBuffer: 65536
    });
    if (result.error || result.status !== 0 || result.signal !== null || result.stderr !== ''
        || result.stdout !== `${info.dev}:${info.ino}\n`) {
        throw new Error('Experiment registry metadata check failed or unsupported extended metadata', {
            cause: result.error ?? new Error(`Metadata helper status=${result.status}; signal=${result.signal}`)
        });
    }
}

function cleanupError(message: string, error: unknown): Error {
    return new Error(message, { cause: error });
}

function combined(primary: unknown, cleanup: Error[]): unknown {
    return cleanup.length === 0 ? primary : new AggregateError([primary, ...cleanup],
        'Experiment registry operation and cleanup failed', { cause: primary });
}

function read(target: string, python?: string): { raw: Buffer; info: Info } {
    // Unlike Python, absence is an error for Node readers and setters.
    const before = fs.lstatSync(target, { bigint: true });
    regular(before);
    const fd = fs.openSync(target, flags.O_RDONLY | flags.O_NOFOLLOW | flags.O_NONBLOCK);
    let result: { raw: Buffer; info: Info };
    try {
        const info = fs.fstatSync(fd, { bigint: true });
        regular(info);
        if (!identity(before, info)) { throw new Error('Experiment registry identity changed'); }
        if (python !== undefined) {
            if ((info.mode & 0o7000n) !== 0n) { throw new Error('Unsupported experiment registry metadata'); }
            checkMetadata(fd, python);
        }
        const raw = fs.readFileSync(fd);
        sameEntry(target, info);
        result = { raw, info };
    } catch (error) {
        try { fs.closeSync(fd); } catch (close) {
            throw combined(error, [cleanupError('Registry read close failed', close)]);
        }
        throw error;
    }
    fs.closeSync(fd);
    return result;
}

/** Exact bytes and validated mapping; only callable under a held lock. */
export function readRegistry(file: string): { raw: Buffer; value: RegistryData } {
    const directory = openDirectory(heldRegistryPath(file));
    let result: { raw: Buffer; value: RegistryData };
    try {
        const { raw } = read(directory.target);
        result = { raw, value: parseRegistry(raw) };
    } catch (error) {
        try { fs.closeSync(directory.fd); } catch (close) {
            throw combined(error, [cleanupError('Registry directory close failed', close)]);
        }
        throw error;
    }
    fs.closeSync(directory.fd);
    return result;
}

/** Publish synchronously under the caller's lock. Never retry after a mutation. */
export function publishRegistry(file: string, value: RegistryData, python: string): void {
    const canonical = heldRegistryPath(file);
    let directory: ReturnType<typeof openDirectory> | undefined;
    let fd: number | undefined;
    let temporary: string | undefined;
    let owned: Info | undefined;
    let existing: Info | undefined;
    let published: boolean | null = false;
    let durable = false;
    let attempted = false;
    let phase = 'serialize';
    let failure: { error: unknown } | undefined;
    const cleanup: Error[] = [];
    try {
        const raw = serializeRegistry(value);
        phase = 'read';
        directory = openDirectory(canonical);
        if (typeof python !== 'string' || !path.isAbsolute(python)) {
            throw new Error('Experiment registry metadata check requires an absolute Python interpreter');
        }
        const original = read(directory.target, python);
        existing = original.info;
        parseRegistry(original.raw);
        phase = 'create';
        const name = directory.target + '.tmp-' + randomBytes(16).toString('hex');
        fd = fs.openSync(name, flags.O_WRONLY | flags.O_CREAT | flags.O_EXCL | flags.O_NOFOLLOW, 0o600);
        temporary = name;
        owned = fs.fstatSync(fd, { bigint: true });
        phase = 'write';
        let offset = 0;
        while (offset < raw.length) {
            const count = fs.writeSync(fd, raw, offset, raw.length - offset);
            if (count <= 0 || count > raw.length - offset) { throw new Error('Incomplete experiment registry write'); }
            offset += count;
        }
        phase = 'metadata';
        const mode = existing.mode & 0o777n;
        if (owned.uid !== existing.uid || owned.gid !== existing.gid) {
            fs.fchownSync(fd, Number(existing.uid), Number(existing.gid));
        }
        fs.fchmodSync(fd, Number(mode));
        const current = fs.fstatSync(fd, { bigint: true });
        regular(current);
        if (!identity(current, owned) || (current.mode & 0o7777n) !== mode
            || current.uid !== existing.uid || current.gid !== existing.gid) {
            throw new Error('Cannot preserve experiment registry metadata');
        }
        checkMetadata(fd, python);
        phase = 'file-sync';
        fs.fsyncSync(fd);
        phase = 'file-close';
        const closing = fd;
        fd = undefined; // close failure must not trigger a second close
        fs.closeSync(closing);
        phase = 'replace';
        sameEntry(directory.target, existing);
        sameEntry(temporary, owned);
        attempted = true;
        fs.renameSync(temporary, directory.target);
        published = true;
        temporary = undefined;
        phase = 'directory-sync';
        fs.fsyncSync(directory.fd);
        durable = true;
    } catch (error) {
        failure = { error };
        if (attempted && !published) {
            try {
                const target = entry(directory!.target);
                if (target !== undefined && identity(target, owned!)) {
                    regular(target);
                    published = true;
                    temporary = undefined;
                } else {
                    sameEntry(directory!.target, existing);
                    sameEntry(temporary!, owned);
                }
            } catch (reconciliation) {
                published = null;
                cleanup.push(cleanupError('Experiment registry replacement outcome uncertain', reconciliation));
            }
        }
    } finally {
        if (fd !== undefined) {
            try { fs.closeSync(fd); } catch (error) {
                cleanup.push(cleanupError('Experiment registry temporary file close failed', error));
            }
        }
        if (temporary !== undefined && published === false) {
            if (owned === undefined) {
                cleanup.push(cleanupError('Experiment registry temporary file cleanup failed',
                    new Error('Cannot verify temporary registry identity')));
            } else {
                try {
                    sameEntry(temporary, owned);
                    fs.unlinkSync(temporary);
                } catch (error) {
                    cleanup.push(cleanupError('Experiment registry temporary file cleanup failed', error));
                }
            }
        }
        if (directory !== undefined) {
            try { fs.closeSync(directory.fd); } catch (error) {
                if (failure === undefined && cleanup.length === 0) { phase = 'directory-close'; }
                cleanup.push(cleanupError('Experiment registry directory close failed', error));
            }
        }
    }
    if (failure !== undefined || cleanup.length !== 0) {
        const cause = failure !== undefined ? combined(failure.error, cleanup)
            : cleanup.length === 1 ? cleanup[0] : new AggregateError(cleanup, 'Registry cleanup failed', { cause: cleanup[0] });
        throw new RegistryPublicationError(phase, published, durable, cause);
    }
}
