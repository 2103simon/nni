// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { spawn } from 'node:child_process';
import { resolve } from 'node:path';
import { TextDecoder } from 'node:util';
import { bearerAuthorizationHeaders } from './httpBearerAuthorization';
import { HttpBudgetError, HttpOperationBudget, operationTimeouts } from './httpOperationBudget';
import type { TransportResourceGate } from './httpResourceGate';

export interface KubernetesCredentialProvider {
    read(budget: HttpOperationBudget, gate: TransportResourceGate, rejected?: string): Promise<string>;
}
type Row = Record<string, unknown>;
const limit = 1024 * 1024;
function invalid(): never { throw new HttpBudgetError('invalid'); }
function object(value: unknown): Row {
    if (value === null || typeof value !== 'object' || Array.isArray(value)) { return invalid(); }
    return value as Row;
}
function text(value: unknown, empty = false): string {
    if (typeof value !== 'string' || (!empty && value.length === 0) || value.length > 8192 || value.includes('\0')) { return invalid(); }
    return value;
}
function parse(bytes: Buffer): Row {
    // Duplicate JSON member names, including escaped aliases, are ambiguous.
    const raw = new TextDecoder('utf-8', { fatal: true }).decode(bytes);
    const parsed: unknown = JSON.parse(raw);
    const stack: (Set<string> | null)[] = [];
    const tokens = /"(?:[^"\\]|\\.)*"|[{}[\]:,]/gs;
    let match: RegExpExecArray | null;
    while ((match = tokens.exec(raw)) !== null) {
        const token = match[0];
        if (token === '{') { stack.push(new Set()); }
        else if (token === '[') { stack.push(null); }
        else if (token === '}' || token === ']') { stack.pop(); }
        else if (token.startsWith('"') && /^\s*:/.test(raw.slice(tokens.lastIndex))) {
            const keys = stack[stack.length - 1], key: string = JSON.parse(token);
            if (!keys || keys.has(key)) { return invalid(); }
            keys.add(key);
        }
    }
    return object(parsed);
}
async function waitFor(pending: Promise<void>, budget: HttpOperationBudget): Promise<void> {
    budget.remainingMs();
    let abort: (() => void) | undefined;
    try {
        await Promise.race([pending, new Promise<void>((_resolve, reject) => {
            abort = (): void => reject(new HttpBudgetError('cancelled'));
            budget.signal.addEventListener('abort', abort, { once: true });
            if (budget.signal.aborted) { abort(); }
        })]);
    } catch { budget.remainingMs(); return invalid(); }
    finally { if (abort) { budget.signal.removeEventListener('abort', abort); } }
    budget.remainingMs();
}
/** Selected kubeconfig exec provider. No shell, no native SDK auth, no raw output.
 * POSIX child process group is killed on failure/cancellation, then reaped.
 * A failed owner does not poison an unrelated waiting operation. */
export function createExecCredentialProvider(raw: unknown, directory: string, environment: NodeJS.ProcessEnv,
    cluster: { server: string; caData?: string; skipTLSVerify?: boolean; proxyUrl?: string }): KubernetesCredentialProvider {
    const config = object(raw), version = text(config['apiVersion']);
    if (!['client.authentication.k8s.io/v1', 'client.authentication.k8s.io/v1beta1'].includes(version) ||
        (config['interactiveMode'] !== 'Never' && config['interactiveMode'] !== 'IfAvailable' &&
            !(version.endsWith('/v1beta1') && config['interactiveMode'] === undefined)) ||
        (config['provideClusterInfo'] !== undefined && typeof config['provideClusterInfo'] !== 'boolean') || process.platform === 'win32') { return invalid(); }
    const configured = text(config['command']);
    const command = configured.includes('/') ? resolve(directory, configured) : configured;
    const args = config['args'] ?? [];
    if (!Array.isArray(args) || args.length > 128) { return invalid(); }
    const argv = Object.freeze(args.map(a => text(a, true)));
    const env: NodeJS.ProcessEnv = { ...environment };
    const entries = config['env'] ?? [];
    if (!Array.isArray(entries) || entries.length > 128) { return invalid(); }
    const seen = new Set<string>();
    for (const item of entries) {
        const row = object(item), name = text(row['name']);
        if (!/^[A-Za-z_][A-Za-z0-9_]*$/.test(name) || seen.has(name) || name === 'KUBERNETES_EXEC_INFO') { return invalid(); }
        seen.add(name); env[name] = text(row['value'], true);
    }
    let proxyUrl: string | undefined;
    if (cluster.proxyUrl !== undefined) {
        try { const url = new URL(cluster.proxyUrl); url.username = ''; url.password = ''; proxyUrl = url.toString(); } catch { return invalid(); }
    }
    env['KUBERNETES_EXEC_INFO'] = JSON.stringify({ apiVersion: version, kind: 'ExecCredential', spec: { interactive: false,
        ...(config['provideClusterInfo'] === true ? { cluster: { server: cluster.server,
            'certificate-authority-data': cluster.caData, 'insecure-skip-tls-verify': cluster.skipTLSVerify,
            // Do not hand proxy userinfo to the helper.
            'proxy-url': proxyUrl } } : {}) } });
    if (Buffer.byteLength(env['KUBERNETES_EXEC_INFO'], 'utf8') > 65536) { return invalid(); }
    let cached: { token: string; expiration: number } | undefined;
    let pending: Promise<void> | undefined;
    async function execute(parent: HttpOperationBudget, gate: TransportResourceGate): Promise<void> {
        const budget = new HttpOperationBudget(operationTimeouts.exec, undefined, parent);
        let lease: Awaited<ReturnType<TransportResourceGate['acquire']>> | undefined;
        try {
            lease = await gate.acquire({ exchanges: 1, kubeResponseBytes: 2 * limit }, budget.signal);
            budget.remainingMs();
            const result = await new Promise<Buffer>((resolveResult, reject) => {
                const child = spawn(command, [...argv], { cwd: directory, env, shell: false, detached: true, stdio: ['ignore', 'pipe', 'pipe'] });
                let size = 0, errorSize = 0, failed = false;
                const chunks: Buffer[] = [];
                const stop = (): void => {
                    failed = true;
                    if (child.pid !== undefined) {
                        try { process.kill(-child.pid, 'SIGKILL'); } catch { /* child already exited */ }
                    }
                };
                child.stdout.on('data', (data: Buffer) => { size += data.length; if (size > limit) { stop(); } else if (!failed) { chunks.push(data); } });
                child.stderr.on('data', (data: Buffer) => { errorSize += data.length; if (errorSize > limit) { stop(); } });
                child.once('error', stop);
                child.once('close', (code, signal) => {
                    budget.signal.removeEventListener('abort', stop);
                    if (failed || code !== 0 || signal !== null) { reject(new HttpBudgetError('invalid')); }
                    else { resolveResult(Buffer.concat(chunks, size)); }
                });
                budget.signal.addEventListener('abort', stop, { once: true });
                if (budget.signal.aborted) { stop(); }
            });
            budget.remainingMs();
            const response = parse(result), status = object(response['status']);
            if (response['kind'] !== 'ExecCredential' || response['apiVersion'] !== version ||
                status['clientCertificateData'] !== undefined || status['clientKeyData'] !== undefined) { return invalid(); }
            const token = text(status['token']); bearerAuthorizationHeaders(token);
            const stamp = status['expirationTimestamp'] === undefined ? undefined : text(status['expirationTimestamp']);
            if (stamp !== undefined && !/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?Z$/.test(stamp)) { return invalid(); }
            const expiration = stamp === undefined ? Infinity : Date.parse(stamp);
            if (status['expirationTimestamp'] !== undefined && (!Number.isFinite(expiration) || expiration <= Date.now())) { return invalid(); }
            cached = { token, expiration };
        } catch { parent.remainingMs(); budget.remainingMs(); return invalid(); }
        finally { lease?.release(); budget.close(); }
    }
    return Object.freeze({ async read(budget: HttpOperationBudget, gate: TransportResourceGate, rejected?: string): Promise<string> {
        for (;;) {
            budget.remainingMs();
            if (cached && cached.expiration > Date.now() && cached.token !== rejected) { return cached.token; }
            if (pending) { await waitFor(pending, budget); continue; }
            cached = undefined;
            const owner = execute(budget, gate);
            // Waiting callers observe settlement without inheriting the owner's error/cancellation.
            const done = owner.then(() => undefined, () => undefined);
            pending = done;
            try { await owner; budget.remainingMs(); if (!cached) { return invalid(); } return (cached as { token: string }).token; }
            finally { if (pending === done) { pending = undefined; } }
        }
    } });
}
