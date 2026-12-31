// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { closeSync, constants, fstatSync, openSync, readSync } from 'node:fs';
import { isIP } from 'node:net';
import { delimiter, dirname, resolve } from 'node:path';
import { TextDecoder } from 'node:util';
import { load } from 'js-yaml';
import { bearerAuthorizationHeaders, originAuthorizationHeaders, BasicAuthorization } from './httpBearerAuthorization';
import { createExecCredentialProvider, KubernetesCredentialProvider } from './httpKubernetesExecCredential';
import { createOidcCredentialProvider } from './httpKubernetesOidcCredential';
import { HttpBudgetError } from './httpOperationBudget';
import type { LoadedKubernetesConfig } from './httpKubernetesDeploymentBindingCandidate';

type Row = Record<string, unknown>;
type Named = { value: Row; directory: string };
const limit = 1024 * 1024;
function invalid(): never { throw new HttpBudgetError('invalid'); }
function object(value: unknown): Row {
    if (value === null || typeof value !== 'object' || Array.isArray(value)) { return invalid(); }
    return value as Row;
}
function text(value: unknown): string {
    if (typeof value !== 'string' || value.length === 0 || value.length > limit || value.includes('\0')) { return invalid(); }
    return value;
}
function optional(value: unknown): string | undefined { return value === undefined ? undefined : text(value); }
function file(path: string): Buffer {
    let fd: number | undefined;
    try {
        fd = openSync(path, constants.O_RDONLY | constants.O_NONBLOCK);
        const info = fstatSync(fd);
        if (!info.isFile() || info.size > limit) { return invalid(); }
        const buffer = Buffer.alloc(limit + 1);
        let offset = 0;
        while (offset < buffer.length) {
            const count = readSync(fd, buffer, offset, buffer.length - offset, null);
            if (count === 0) { break; }
            offset += count;
        }
        if (offset > limit || offset === 0) { return invalid(); }
        return buffer.subarray(0, offset);
    } catch { return invalid(); }
    finally { if (fd !== undefined) { closeSync(fd); } }
}
function utf8(bytes: Buffer): string {
    try { return new TextDecoder('utf-8', { fatal: true }).decode(bytes); } catch { return invalid(); }
}
function terminalNewline(value: string): string {
    return value.endsWith('\r\n') ? value.slice(0, -2) : value.endsWith('\n') ? value.slice(0, -1) : value;
}
function tokenFile(path: string): string {
    const value = terminalNewline(utf8(file(path)));
    bearerAuthorizationHeaders(value);
    return value;
}
function data(row: Named, inline: string, local: string): string | undefined {
    const a = optional(row.value[inline]), b = optional(row.value[local]);
    if (a !== undefined && b !== undefined) { return invalid(); }
    return b === undefined ? a : file(resolve(row.directory, b)).toString('base64');
}
function selected(cluster: NonNullable<ReturnType<LoadedKubernetesConfig['getCurrentCluster']>>,
    user: NonNullable<ReturnType<LoadedKubernetesConfig['getCurrentUser']>>,
    namespace: string | undefined, readBearer?: () => string, basicAuthorization?: BasicAuthorization,
    credentialProvider?: KubernetesCredentialProvider): LoadedKubernetesConfig {
    const c = Object.freeze(cluster), u = Object.freeze(user);
    const ctx = Object.freeze({ name: 'selected', cluster: c.name, user: u.name, namespace });
    return Object.freeze({ getCurrentCluster: () => c, getCurrentUser: () => u,
        getCurrentContext: () => ctx.name, getContexts: () => [ctx], readBearer, basicAuthorization, credentialProvider });
}
/** Raw selected configuration, never call SDK loading/authentication or read unselected credentials.
 * Explicit unsupported providers remain blocking until their owned integration is implemented. */
export function loadOwnedKubernetesConfig(environment: NodeJS.ProcessEnv, home: string): LoadedKubernetesConfig {
    if (environment['KUBERNETES_SERVICE_HOST'] !== undefined) {
        const host = text(environment['KUBERNETES_SERVICE_HOST']), port = text(environment['KUBERNETES_SERVICE_PORT']);
        if (!(isIP(host) || /^[A-Za-z0-9.-]+$/.test(host)) || !/^[0-9]+$/.test(port) || Number(port) < 1 || Number(port) > 65535) { return invalid(); }
        const root = resolve(environment['KUBERNETES_CLIENT_SERVICEACCOUNT_ROOT'] ?? '/var/run/secrets/kubernetes.io/serviceaccount');
        const readBearer = (): string => tokenFile(resolve(root, 'token'));
        return selected({ name: 'cluster', server: 'https://' + (isIP(host) === 6 ? '[' + host + ']' : host) + ':' + port,
            caData: file(resolve(root, 'ca.crt')).toString('base64') },
            { name: 'user', token: readBearer() }, terminalNewline(utf8(file(resolve(root, 'namespace')))), readBearer);
    }
    const explicit = environment['KUBECONFIG'];
    const paths = explicit === undefined || explicit === '' ? [resolve(home, '.kube/config')] : explicit.split(delimiter).filter(Boolean).map(p => resolve(p));
    if (paths.length === 0 || paths.length > 32) { return invalid(); }
    const maps = { clusters: new Map<string, Named>(), users: new Map<string, Named>(), contexts: new Map<string, Named>() };
    let current: string | undefined;
    for (const path of paths) {
        let raw: Row;
        try { raw = object(load(utf8(file(path)))); } catch { return invalid(); }
        if (raw['kind'] !== 'Config' || raw['apiVersion'] !== 'v1') { return invalid(); }
        const name = raw['current-context'];
        if (name !== undefined && name !== '' && current === undefined) { current = text(name); }
        for (const [group, field] of [['clusters', 'cluster'], ['users', 'user'], ['contexts', 'context']] as const) {
            const entries = raw[group] ?? [];
            if (!Array.isArray(entries) || entries.length > 1024) { return invalid(); }
            const seen = new Set<string>();
            for (const entry of entries) {
                const row = object(entry), key = text(row['name']);
                if (seen.has(key)) { return invalid(); }
                seen.add(key);
                const value = object(row[field]);
                if (!maps[group].has(key)) { maps[group].set(key, { value, directory: dirname(path) }); }
            }
        }
    }
    const ctx = current === undefined ? undefined : maps.contexts.get(current);
    if (!ctx) { return invalid(); }
    const cn = text(ctx.value['cluster']), un = text(ctx.value['user']);
    const cluster = maps.clusters.get(cn), user = maps.users.get(un);
    if (!cluster || !user) { return invalid(); }
    const u = user.value, c = cluster.value;
    // Reject before resolving any selected credential file. Do not invoke native SDK auth.
    if (['as', 'as-uid', 'as-groups', 'as-user-extra'].some(key => u[key] !== undefined) ||
        c['tls-server-name'] !== undefined || u['token-file'] !== undefined ||
        (u['token'] !== undefined && u['tokenFile'] !== undefined)) { return invalid(); }
    const skip = c['insecure-skip-tls-verify'];
    if (skip !== undefined && typeof skip !== 'boolean') { return invalid(); }
    const server = text(c['server']);
    let url: URL;
    try { url = new URL(server); } catch { return invalid(); }
    if (url.protocol !== 'https:' || url.username || url.password || url.pathname !== '/' || url.search || url.hash) { return invalid(); }
    const basicSelected = u['username'] !== undefined || u['password'] !== undefined;
    const execSelected = u['exec'] !== undefined;
    const oidcSelected = u['auth-provider'] !== undefined;
    if ((basicSelected || execSelected || oidcSelected) && (u['token'] !== undefined || u['tokenFile'] !== undefined ||
        ['client-certificate', 'client-certificate-data', 'client-key', 'client-key-data'].some(key => u[key] !== undefined) ||
        (Number(basicSelected) + Number(execSelected) + Number(oidcSelected) > 1))) { return invalid(); }
    let basic: BasicAuthorization | undefined;
    if (basicSelected) {
        if (typeof u['password'] !== 'string') { return invalid(); }
        basic = Object.freeze({ kind: 'basic', username: text(u['username']), password: u['password'] });
        originAuthorizationHeaders(basic);
    }
    const tokenPath = u['tokenFile'] === undefined ? undefined : resolve(user.directory, text(u['tokenFile']));
    const readBearer = tokenPath === undefined ? undefined : (): string => tokenFile(tokenPath);
    const token = readBearer === undefined ? optional(u['token']) : readBearer();
    if (token !== undefined) { bearerAuthorizationHeaders(token); }
    const chosenCluster = { name: cn, server, skipTLSVerify: skip, proxyUrl: optional(c['proxy-url']),
        caData: data(cluster, 'certificate-authority-data', 'certificate-authority') };
    let provider = execSelected ? createExecCredentialProvider(u['exec'], user.directory, environment, chosenCluster) : undefined;
    if (oidcSelected) {
        const auth = object(u['auth-provider']);
        if (auth['name'] !== 'oidc') { return invalid(); }
        const config = object(auth['config']);
        const encoded = data({ value: config, directory: user.directory }, 'idp-certificate-authority-data', 'idp-certificate-authority');
        let ca: string | undefined;
        if (encoded !== undefined) {
            const bytes = Buffer.from(encoded, 'base64');
            if (bytes.length === 0 || bytes.toString('base64') !== encoded) { return invalid(); }
            ca = utf8(bytes);
        }
        const proxyEncoded = data({ value: config, directory: user.directory }, 'nni-idp-proxy-ca-data', 'nni-idp-proxy-ca');
        let proxyCa: string | undefined;
        if (proxyEncoded !== undefined) {
            const bytes = Buffer.from(proxyEncoded, 'base64');
            if (bytes.length === 0 || bytes.toString('base64') !== proxyEncoded) { return invalid(); }
            proxyCa = utf8(bytes);
        }
        provider = createOidcCredentialProvider(config, ca, { http_proxy: environment['http_proxy'], HTTP_PROXY: environment['HTTP_PROXY'],
            https_proxy: environment['https_proxy'], HTTPS_PROXY: environment['HTTPS_PROXY'], no_proxy: environment['no_proxy'], NO_PROXY: environment['NO_PROXY'] }, proxyCa);
    }
    return selected(chosenCluster, { name: un, token, certData: data(user, 'client-certificate-data', 'client-certificate'),
        keyData: data(user, 'client-key-data', 'client-key') }, optional(ctx.value['namespace']), readBearer, basic, provider);
}
