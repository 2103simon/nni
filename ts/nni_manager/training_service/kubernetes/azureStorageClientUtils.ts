// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { ShareServiceClient, StorageSharedKeyCredential, newPipeline, ShareDirectoryClient, ShareFileClient } from '@azure/storage-file-share';
import { Dispatcher } from 'undici';
import { createDirectHttpsClient, finishDirectHttpsClient } from 'common/httpDirectHttps';
import { createAzureProxyExchange } from 'common/httpAzureProxyExchange';
import { spawn } from 'node:child_process';
import fs from 'node:fs';
import { promises as fsp } from 'node:fs';
import path from 'node:path';
import { Readable } from 'node:stream';
import { HttpOperationBudget, AdditionalDispatchBudget, operationTimeouts } from 'common/httpOperationBudget';
import { boundedResponseTeardown, ResponseDispatcher } from 'common/httpBoundedTeardown';
import { managerTransportGate } from 'common/httpKubernetesManagerBinding';
import { TransportResourceGate } from 'common/httpResourceGate';
import { ProxyEnvironment, selectHttpsProxy } from 'common/httpProxySelection';
import { planRetry, waitForRetry } from 'common/httpRetryPolicy';

const rangeBytes = 4 * 1024 * 1024;
const metadataBytes = 2 * 1024 * 1024;
const reserveBytes = 3 * rangeBytes + 2 * metadataBytes;
const maxDepth = 64;
const maxEntries = 100000;

// Only sanitized classifications cross the storage boundary.
class AzureTransferError extends Error {
    constructor(public readonly kind: 'invalid' | 'identity' | 'transient' | 'terminal' | 'cleanup',
        public readonly retryAfter?: string) {
        super('Azure Files operation failed: ' + kind);
        this.name = 'AzureTransferError';
    }
}
function invalid(): never { throw new AzureTransferError('invalid'); }
function identity(): never { throw new AzureTransferError('identity'); }
function entry(name: string): string {
    if (!name || name === '.' || name === '..' || /[\\/:*?"<>|]/.test(name) || /[. ]$/.test(name) ||
        Array.from(name).some(c => c.charCodeAt(0) < 32 || c.charCodeAt(0) === 127)) { return invalid(); }
    return name;
}
function segments(value: string): string[] {
    return value === '' ? [] : value.split('/').map(entry);
}
function status(error: unknown): { code?: string; statusCode?: number } {
    return error && typeof error === 'object' ? error as { code?: string; statusCode?: number } : {};
}
function transient(error: unknown): boolean {
    if (error instanceof AzureTransferError) { return error.kind === 'transient'; }
    const e = status(error);
    return [408, 429, 500, 502, 503, 504].includes(e.statusCode ?? 0) ||
        ['UND_ERR_SOCKET', 'UND_ERR_CONNECT_TIMEOUT', 'UND_ERR_HEADERS_TIMEOUT', 'UND_ERR_BODY_TIMEOUT',
            'ECONNRESET', 'ETIMEDOUT', 'ERR_STREAM_PREMATURE_CLOSE', 'UND_ERR_RES_CONTENT_LENGTH_MISMATCH'].includes(e.code ?? '');
}
function strongTag(value: string | undefined): string {
    if (typeof value !== 'string' || value.length < 3 || value.length > 1024 || !/^"[^"\r\n]+"$/.test(value)) { return identity(); }
    return value;
}
function size(value: number | undefined): number {
    if (typeof value !== 'number' || !Number.isSafeInteger(value) || value < 0) { return identity(); }
    return value;
}
function fileIdentity(value: fs.BigIntStats): string {
    return [value.dev, value.ino, value.size, value.mtimeNs, value.ctimeNs].join(':');
}

async function ensureLocalDirectory(folder: string): Promise<void> {
    const absolute = path.resolve(folder), root = path.parse(absolute).root;
    let current = root;
    for (const name of absolute.slice(root.length).split(path.sep).filter(Boolean)) {
        current = path.join(current, name);
        try { await fsp.mkdir(current); }
        catch (error) { if ((error as NodeJS.ErrnoException).code !== 'EEXIST') { throw error; } }
        if (!(await fsp.lstat(current)).isDirectory() || await fsp.realpath(current) !== current) { return invalid(); }
    }
}

export interface AzureOwnedOptions {
    endpoint?: string;
    environment?: ProxyEnvironment;
    proxy?: string | null;
    ca?: string;
    proxyCa?: string;
    gate?: TransportResourceGate;
    timeoutMs?: number;
}

/** Each generated SDK request has one resource lease, one dispatcher and an
 * operation-owned response, even if SDK validation throws before handoff. */
export class OwnedAzureFiles {
    private readonly account: string;
    private readonly origin: string;
    private readonly endpoint: string;
    private readonly credential: StorageSharedKeyCredential;
    private readonly gate: TransportResourceGate;
    private readonly route: ReturnType<typeof selectHttpsProxy>;
    private readonly timeout: number;
    private readonly ca?: string;
    private readonly proxyCa?: string;

    constructor(account: string, key: string, options: AzureOwnedOptions = {}) {
        if (!/^[a-z0-9]{3,24}$/.test(account) || !/^[A-Za-z0-9+/]+={0,2}$/.test(key) || key.length > 1024) { invalid(); }
        const endpoint = new URL(options.endpoint ?? `https://${account}.file.core.windows.net`);
        if (endpoint.protocol !== 'https:' || endpoint.username || endpoint.password || endpoint.search || endpoint.hash ||
            endpoint.port === '0' || (endpoint.pathname !== '/' && endpoint.pathname !== '/' + account)) { invalid(); }
        this.account = account;
        this.origin = endpoint.origin;
        this.endpoint = endpoint.href.replace(/\/$/, '');
        this.credential = new StorageSharedKeyCredential(account, key);
        this.gate = options.gate ?? managerTransportGate;
        this.route = selectHttpsProxy(this.origin, options.proxy, { ...(options.environment ?? process.env) });
        this.ca = options.ca;
        this.proxyCa = options.proxyCa;
        this.timeout = options.timeoutMs ?? operationTimeouts.file;
    }

    private async call<T>(budget: HttpOperationBudget, replay: boolean, stream: boolean,
        invoke: (client: ShareServiceClient) => Promise<T>): Promise<T> {
        const lease = await this.gate.acquire({ exchanges: 1, azureBytes: reserveBytes }, budget.signal);
        let dispatcher: ResponseDispatcher | undefined;
        let response: Readable | undefined;
        let used = false, succeeded = false;
        let primary: AzureTransferError['kind'] | undefined;
        let retryAfter: string | undefined;
        const execute = async (): Promise<T> => {
            try {
                budget.remainingMs();
                const httpClient: NonNullable<NonNullable<Parameters<typeof newPipeline>[1]>['httpClient']> = {
                    sendRequest: async req => {
                        const u = new URL(req.url);
                        if (used || u.origin !== this.origin || u.username || u.password || u.hash ||
                            !['GET', 'HEAD', 'PUT'].includes(req.method)) { return invalid(); }
                        used = true;
                        const headers = req.headers.toJson({ preserveCase: true });
                        const lower = Object.fromEntries(Object.entries(headers).map(([k, v]) => [k.toLowerCase(), v]));
                        if (lower['proxy-authorization'] !== undefined || lower['cookie'] !== undefined ||
                            !lower['authorization']?.startsWith('SharedKey ' + this.account + ':')) { return invalid(); }
                        const declared = Number(lower['content-length'] ?? 0);
                        if (!Number.isSafeInteger(declared) || declared < 0 || declared > rangeBytes) { return invalid(); }
                        const value: unknown = typeof req.body === 'function' ? req.body() : req.body;
                        const body = value == null ? undefined : typeof value === 'string' ? Buffer.from(value) :
                            value instanceof Uint8Array ? value : invalid();
                        if ((body?.byteLength ?? 0) !== declared || (req.method !== 'PUT' && declared !== 0)) { return invalid(); }
                        const method = req.method as 'GET' | 'HEAD' | 'PUT';
                        const requestBody = method === 'PUT' ? body : undefined;
                        if (req.abortSignal?.aborted || (lower['host'] !== undefined && lower['host'] !== u.host)) { return invalid(); }
                        const requestPath = u.pathname + u.search;
                        let dispatch: () => Promise<Dispatcher.ResponseData>;
                        if (this.route.kind === 'direct') {
                            const client = createDirectHttpsClient(this.origin, { ca: this.ca }, budget);
                            dispatcher = { close: (): Promise<void> => finishDirectHttpsClient(client, false), destroy: (): Promise<void> => finishDirectHttpsClient(client, true) };
                            dispatch = (): Promise<Dispatcher.ResponseData> => client.request({ path: requestPath, method, headers, body: requestBody,
                                idempotent: false, signal: budget.signal, headersTimeout: budget.phaseTimeout(operationTimeouts.headers),
                                bodyTimeout: budget.phaseTimeout(operationTimeouts.bodyIdle) });
                        } else {
                            const exchange = createAzureProxyExchange(this.origin, this.route.proxyUrl, { targetCa: this.ca, proxyCa: this.proxyCa }, budget);
                            dispatcher = exchange;
                            dispatch = (): Promise<Dispatcher.ResponseData> => exchange.send(requestPath, method, headers, requestBody);
                        }
                        budget.remainingMs();
                        if (replay) { budget.claimAdditionalDispatch(); }
                        const result = await dispatch();
                        response = result.body;
                        response.on('error', () => undefined);
                        // No configured retry or redirect, and no transparent decompression.
                        if (result.statusCode >= 300 && result.statusCode < 400) { return invalid(); }
                        const projected = req.headers.clone();
                        for (const name of projected.headerNames()) { projected.remove(name); }
                        for (const [name, raw] of Object.entries(result.headers)) {
                            if (Array.isArray(raw) && ['etag', 'content-length', 'content-range', 'content-encoding'].includes(name)) { return invalid(); }
                            if (raw !== undefined) { projected.set(name, Array.isArray(raw) ? raw.join(', ') : raw); }
                        }
                        const hint = result.headers['retry-after'];
                        if (Array.isArray(hint)) { return invalid(); }
                        retryAfter = hint;
                        const encoding = projected.get('content-encoding');
                        if (encoding != null && encoding.toLowerCase() !== 'identity') { return invalid(); }
                        if (stream && req.method === 'GET' && [200, 206].includes(result.statusCode)) {
                            return { request: req, status: result.statusCode, headers: projected, readableStreamBody: response };
                        }
                        const parts: Buffer[] = []; let length = 0;
                        for await (const chunk of response) {
                            const bytes = Buffer.from(chunk); length += bytes.length;
                            if (length > metadataBytes) { return invalid(); } parts.push(bytes);
                        }
                        return { request: req, status: result.statusCode, headers: projected, bodyAsText: Buffer.concat(parts, length).toString('utf8') };
                    }
                };
                const client = new ShareServiceClient(this.endpoint, newPipeline(this.credential, { retryOptions: { maxTries: 1 }, httpClient }));
                const result = await invoke(client);
                budget.remainingMs();
                if (!used || (response && !response.readableEnded)) { return invalid(); }
                succeeded = true;
                return result;
            } catch (error) {
                if (error instanceof AzureTransferError) { primary = error.kind; throw error; }
                const e = status(error);
                // Recognized idempotent create conflicts only. No raw SDK error or credentials escape.
                if (e.statusCode === 409 && ['ShareAlreadyExists', 'ResourceAlreadyExists', 'DirectoryAlreadyExists'].includes(e.code ?? '')) {
                    primary = 'terminal';
                    throw Object.assign(new AzureTransferError('terminal'), { existing: e.code });
                }
                primary = transient(error) ? 'transient' : 'terminal';
                throw new AzureTransferError(primary, retryAfter);
            }
        };
        let outcome: { ok: true; value: T } | { ok: false; error: unknown };
        try { outcome = { ok: true, value: await execute() }; }
        catch (error) { outcome = { ok: false, error }; }
        // Register before SDK handoff; reject/identity mismatch still destroys the raw body.
        // Failed teardown retains the complete reservation, and cannot authorize replay.
        if (dispatcher) {
            try { await boundedResponseTeardown(() => response, dispatcher, 10000, true)(succeeded ? 'complete' : 'abort'); }
            catch { throw Object.assign(new AzureTransferError('cleanup'), { primary }); }
        }
        lease.release();
        if (!outcome.ok) { throw outcome.error; }
        return outcome.value;
    }

    private async read<T>(budget: HttpOperationBudget, fn: (client: ShareServiceClient) => Promise<T>): Promise<T> {
        let ordinal = 0;
        for (;;) {
            try { return await this.call(budget, ordinal > 0, false, fn); }
            catch (error) {
                if (!transient(error)) { throw error; }
                const delay = planRetry({ safety: 'read-only', reason: 'transient', authReplayUsed: false,
                    remainingDispatches: budget.remainingAdditionalDispatches(), retryOrdinal: ordinal, remainingMs: budget.remainingMs(),
                    retryAfter: error instanceof AzureTransferError ? error.retryAfter : undefined, wallNowMs: Date.now(), random: Math.random() }, { baseMs: 250, capMs: 5000 });
                if (delay === undefined) { throw error; }
                await waitForRetry(delay, budget); ordinal++;
            }
        }
    }

    private async operation<T>(allowance: number, fn: (budget: HttpOperationBudget) => Promise<T>, signal?: AbortSignal): Promise<T> {
        const budget = new HttpOperationBudget(this.timeout, new AdditionalDispatchBudget(allowance), signal);
        try { return await fn(budget); } finally { budget.close(); }
    }
    private directory(client: ShareServiceClient, share: string, directory: string[]): ShareDirectoryClient {
        let result = client.getShareClient(entry(share)).rootDirectoryClient;
        for (const name of directory) { result = result.getDirectoryClient(name); }
        return result;
    }
    private file(client: ShareServiceClient, share: string, directory: string[], name: string): ShareFileClient {
        return this.directory(client, share, directory).getFileClient(entry(name));
    }
    private async create(budget: HttpOperationBudget, expected: string[], fn: (client: ShareServiceClient) => Promise<unknown>): Promise<void> {
        try { await this.call(budget, false, false, fn); }
        catch (error) {
            const existing = (error as { existing?: string }).existing;
            if (!existing || !expected.includes(existing)) { throw error; }
        }
    }
    public async createShare(share: string): Promise<void> {
        await this.operation(0, async budget => this.create(budget, ['ShareAlreadyExists'],
            client => client.getShareClient(entry(share)).create({ abortSignal: budget.signal })));
    }
    private async ensureDirectory(budget: HttpOperationBudget, share: string, parts: string[]): Promise<void> {
        for (let i = 1; i <= parts.length; i++) {
            await this.create(budget, ['ResourceAlreadyExists', 'DirectoryAlreadyExists'],
                client => this.directory(client, share, parts.slice(0, i)).create({ abortSignal: budget.signal }));
        }
    }
    public async createDirectory(share: string, directory: string, recursive: boolean): Promise<void> {
        const parts = segments(directory);
        await this.operation(0, async budget => {
            if (recursive) { await this.ensureDirectory(budget, share, parts); }
            else if (parts.length) { await this.create(budget, ['ResourceAlreadyExists', 'DirectoryAlreadyExists'],
                client => this.directory(client, share, parts).create({ abortSignal: budget.signal })); }
        });
    }
    private async uploadFile(budget: HttpOperationBudget, share: string, parts: string[], name: string, local: string): Promise<void> {
        const fd = await fsp.open(local, fs.constants.O_RDONLY | fs.constants.O_NOFOLLOW);
        try {
            const initial = await fd.stat({ bigint: true });
            const key = fileIdentity(initial), length = Number(initial.size);
            if (!initial.isFile() || !Number.isSafeInteger(length)) { return invalid(); }
            const verify = async (): Promise<void> => {
                if (fileIdentity(await fd.stat({ bigint: true })) !== key || fileIdentity(await fsp.lstat(local, { bigint: true })) !== key) { return identity(); }
            };
            await verify();
            await this.call(budget, false, false, client => this.file(client, share, parts, name).create(length, { abortSignal: budget.signal }));
            for (let offset = 0; offset < length; offset += rangeBytes) {
                const count = Math.min(rangeBytes, length - offset);
                await this.call(budget, false, false, async client => {
                    await verify(); const body = Buffer.alloc(count); let read = 0;
                    while (read < count) {
                        budget.remainingMs(); const result = await fd.read(body, read, count - read, offset + read);
                        if (result.bytesRead === 0) { return identity(); } read += result.bytesRead;
                    }
                    await verify();
                    return this.file(client, share, parts, name).uploadRange(body, offset, count, { abortSignal: budget.signal });
                });
            }
            await verify();
        } finally { await fd.close(); }
    }
    public async uploadDirectory(share: string, directory: string, local: string, allowance = 2, signal?: AbortSignal): Promise<void> {
        await this.operation(allowance, async budget => {
            let count = 0;
            const visit = async (parts: string[], folder: string, depth: number): Promise<void> => {
                if (depth > maxDepth || !(await fsp.lstat(folder)).isDirectory() || await fsp.realpath(folder) !== path.resolve(folder)) { return invalid(); }
                budget.remainingMs(); await this.ensureDirectory(budget, share, parts);
                // opendir keeps local directory enumeration bounded.
                const dir = await fsp.opendir(folder);
                for await (const item of dir) {
                    if (++count > maxEntries) { return invalid(); } budget.remainingMs();
                    const name = entry(item.name), target = path.join(folder, name);
                    if (item.isDirectory()) { await visit([...parts, name], target, depth + 1); }
                    else if (item.isFile()) { await this.uploadFile(budget, share, parts, name, target); }
                    else { return invalid(); }
                }
            };
            await visit(segments(directory), path.resolve(local), 0);
        }, signal);
    }
    private async properties(budget: HttpOperationBudget, share: string, parts: string[], name: string): Promise<{ tag: string; length: number }> {
        const p = await this.read(budget, client => this.file(client, share, parts, name).getProperties({ abortSignal: budget.signal }));
        return { tag: strongTag(p.etag), length: size(p.contentLength) };
    }
    private async downloadFile(budget: HttpOperationBudget, share: string, parts: string[], name: string, destination: string): Promise<void> {
        const expected = await this.properties(budget, share, parts, name);
        const temp = await fsp.mkdtemp(path.join(path.dirname(destination), '.nni-download-'));
        const target = path.join(temp, 'content');
        let ordinal = 0;
        try {
            for (;;) {
                const fd = await fsp.open(target, 'wx', 0o600);
                try {
                    if (expected.length !== 0) {
                        await this.call(budget, ordinal > 0, true, async client => {
                            const result = await this.file(client, share, parts, name).download(0, expected.length,
                                { abortSignal: budget.signal, maxRetryRequests: 0 });
                            if (strongTag(result.etag) !== expected.tag || size(result.contentLength) !== expected.length || result.contentRange !== `bytes 0-${expected.length - 1}/${expected.length}` || !result.readableStreamBody) { return identity(); }
                            let written = 0;
                            const iterator = (result.readableStreamBody as Readable)[Symbol.asyncIterator]();
                            for (;;) {
                                let item: IteratorResult<unknown>;
                                try { item = await iterator.next(); }
                                catch (error) {
                                    budget.remainingMs();
                                    // A read-only body failure after partial consumption may restart
                                    // only after owned cleanup and a fresh strong identity check.
                                    if (written > 0 && written < expected.length) { throw new AzureTransferError('transient'); }
                                    throw error;
                                }
                                if (item.done) { break; }
                                if (!(item.value instanceof Uint8Array)) { return invalid(); }
                                const data = Buffer.from(item.value); if (data.length + written > expected.length) { return identity(); }
                                let index = 0;
                                while (index < data.length) {
                                    budget.remainingMs(); const write = await fd.write(data, index, data.length - index, written);
                                    if (!write.bytesWritten) { return invalid(); } index += write.bytesWritten; written += write.bytesWritten;
                                }
                            }
                            if (written !== expected.length) { throw new AzureTransferError('transient'); }
                        });
                    }
                    await fd.sync();
                } catch (error) {
                    await fd.close(); await fsp.unlink(target);
                    if (!transient(error)) { throw error; }
                    const delay = planRetry({ safety: 'read-only', reason: 'transient', authReplayUsed: false,
                        remainingDispatches: budget.remainingAdditionalDispatches(), retryOrdinal: ordinal, remainingMs: budget.remainingMs(),
                        retryAfter: error instanceof AzureTransferError ? error.retryAfter : undefined, wallNowMs: Date.now(), random: Math.random() }, { baseMs: 250, capMs: 5000 });
                    if (delay === undefined) { throw error; }
                    await waitForRetry(delay, budget);
                    const current = await this.properties(budget, share, parts, name);
                    if (current.tag !== expected.tag || current.length !== expected.length) { return identity(); }
                    ordinal++; continue;
                }
                await fd.close();
                const current = await this.properties(budget, share, parts, name);
                if (current.tag !== expected.tag || current.length !== expected.length) { return identity(); }
                const existing = await fsp.lstat(destination).catch((error: NodeJS.ErrnoException) => {
                    if (error.code === 'ENOENT') { return undefined; } throw error;
                });
                if (existing && !existing.isFile()) { return invalid(); }
                budget.remainingMs(); await fsp.rename(target, destination); return;
            }
        } finally { await fsp.rm(temp, { recursive: true, force: true }); }
    }
    public async downloadDirectory(share: string, directory: string, local: string, allowance = 2, signal?: AbortSignal): Promise<void> {
        await this.operation(allowance, async budget => {
            let count = 0;
            const visit = async (parts: string[], folder: string, depth: number): Promise<void> => {
                if (depth > maxDepth) { return invalid(); }
                budget.remainingMs(); await ensureLocalDirectory(folder);
                let continuationToken: string | undefined;
                const tokens = new Set<string>(), names = new Set<string>();
                do {
                    const page = await this.read(budget, async client => {
                        const iterator = this.directory(client, share, parts).listFilesAndDirectories({ abortSignal: budget.signal }).byPage({ continuationToken, maxPageSize: 500 });
                        const result = await iterator.next(); if (result.done) { return invalid(); } return result.value;
                    });
                    for (const item of [...page.segment.fileItems.map(file => ({ name: file.name, dir: false })),
                        ...page.segment.directoryItems.map(dir => ({ name: dir.name, dir: true }))]) {
                        const name = entry(item.name); if (++count > maxEntries || names.has(name.toLowerCase())) { return invalid(); }
                        names.add(name.toLowerCase()); const target = path.join(folder, name);
                        if (item.dir) { await visit([...parts, name], target, depth + 1); }
                        else { await this.downloadFile(budget, share, parts, name, target); }
                    }
                    continuationToken = page.continuationToken;
                    if (continuationToken) { if (tokens.has(continuationToken) || tokens.size >= maxEntries) { return invalid(); } tokens.add(continuationToken); }
                } while (continuationToken);
            };
            await visit(segments(directory), path.resolve(local), 0);
        }, signal);
    }
}

/** POSIX, argument-only, bounded key lookup; no stdout/stderr/error in logs. */
export async function readAzureStorageKey(vault: string, secret: string): Promise<string> {
    if (!/^[A-Za-z0-9][A-Za-z0-9-]{0,126}$/.test(vault) || !/^[A-Za-z0-9][A-Za-z0-9-]{0,126}$/.test(secret) || process.platform === 'win32') { return invalid(); }
    const budget = new HttpOperationBudget(operationTimeouts.exec, new AdditionalDispatchBudget(0));
    let lease: Awaited<ReturnType<TransportResourceGate['acquire']>> | undefined;
    let quiescent = true;
    try {
        lease = await managerTransportGate.acquire({ exchanges: 1, azureBytes: 2 * 65536 }, budget.signal);
        budget.remainingMs();
        const result = await new Promise<string>((resolve, reject) => {
            const child = spawn('az', ['keyvault', 'secret', 'show', '--name', secret, '--vault-name', vault, '--query', 'value', '-o', 'tsv'],
                { shell: false, detached: true, stdio: ['ignore', 'pipe', 'pipe'] });
            quiescent = false;
            const chunks: Buffer[] = []; let length = 0, stderr = 0, failed = false, timedOut = false;
            let cleanupTimer: ReturnType<typeof setTimeout> | undefined;
            const stop = (): void => {
                failed = true;
                if (cleanupTimer === undefined) { cleanupTimer = setTimeout(() => { timedOut = true; reject(new AzureTransferError('cleanup')); }, 10000); }
                if (child.pid !== undefined) { try { process.kill(-child.pid, 'SIGKILL'); } catch { /* exited */ } }
            };
            child.stdout.on('data', (data: Buffer) => { length += data.length; if (length > 65536) { stop(); } else if (!failed) { chunks.push(data); } });
            child.stderr.on('data', (data: Buffer) => { stderr += data.length; if (stderr > 65536) { stop(); } });
            child.once('error', stop);
            child.once('close', (code, signal) => {
                budget.signal.removeEventListener('abort', stop);
                if (cleanupTimer !== undefined) { clearTimeout(cleanupTimer); }
                if (timedOut) { return; }
                quiescent = true;
                const value = Buffer.concat(chunks).toString('utf8').trim();
                if (failed || code !== 0 || signal !== null || !/^[A-Za-z0-9+/]+={0,2}$/.test(value) || value.length > 1024) { reject(new AzureTransferError('terminal')); }
                else { resolve(value); }
            });
            budget.signal.addEventListener('abort', stop, { once: true }); if (budget.signal.aborted) { stop(); }
        });
        budget.remainingMs(); return result;
    } finally { if (quiescent) { lease?.release(); } budget.close(); }
}

export namespace AzureStorageClientUtility {
    export async function createShare(client: OwnedAzureFiles, share: string | undefined): Promise<boolean> {
        if (!share) { return false; } try { await client.createShare(share); return true; } catch { return false; }
    }
    export async function createDirectory(client: OwnedAzureFiles, directory: string, share: string): Promise<boolean> {
        try { await client.createDirectory(share, directory, false); return true; } catch { return false; }
    }
    export async function createDirectoryRecursive(client: OwnedAzureFiles, directory: string, share: string): Promise<boolean> {
        try { await client.createDirectory(share, directory, true); return true; } catch { return false; }
    }
    export async function uploadDirectory(client: OwnedAzureFiles, directory: string, share: string | undefined, local: string, retries = 2): Promise<boolean> {
        if (!share) { return false; } try { await client.uploadDirectory(share, directory, local, retries); return true; } catch { return false; }
    }
    export async function downloadDirectory(client: OwnedAzureFiles, directory: string, share: string, local: string): Promise<void> {
        await client.downloadDirectory(share, directory, local);
    }
}
