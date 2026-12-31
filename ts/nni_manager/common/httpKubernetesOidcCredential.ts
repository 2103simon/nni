// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { createPublicKey } from 'node:crypto';
import { createSecureContext } from 'node:tls';
import { HttpBudgetError, HttpOperationBudget, operationTimeouts } from './httpOperationBudget';
import { decodedJsonLimits } from './httpBoundedJson';
import { ownedPhasedDirectJsonGet, ownedPhasedProxyJsonGet } from './httpOwnedJsonGet';
import { createProxyHttpsExchange } from './httpProxyHttps';
import { selectHttpsProxy, ProxyEnvironment } from './httpProxySelection';
import { ownedOidcRefresh, OidcRefreshInput, prepareOidcRefreshForm } from './httpOidcRefreshCandidate';
import { readOidcIdentity, verifyRefreshedOidcIdentity } from './httpOidcIdentityCandidate';
import type { KubernetesCredentialProvider } from './httpKubernetesExecCredential';
import type { TransportResourceGate } from './httpResourceGate';

type Row = Record<string, unknown>;
function invalid(): never { throw new HttpBudgetError('invalid'); }
function object(value: unknown): Row {
    if (value === null || typeof value !== 'object' || Array.isArray(value)) { return invalid(); }
    return value as Row;
}
function text(value: unknown): string {
    if (typeof value !== 'string' || value.length === 0 || value.length > 8192) { return invalid(); }
    return value;
}
function url(value: unknown): URL {
    try {
        const u = new URL(text(value));
        if (u.protocol !== 'https:' || u.username || u.password || u.hash) { return invalid(); }
        return u;
    } catch { return invalid(); }
}
function now(): number { return Math.floor(Date.now() / 1000); }
interface Flight { readonly controller: AbortController; readonly done: Promise<void>; waiters: number; }

/** Selected provider, distinct explicit trust origins, no SDK network or disk mutation.
 * Issuer traffic uses separately verified HTTPS transport; API TLS exceptions cannot propagate.
 * Shared refresh continues for other waiters but stops when its last consumer leaves. */
export function createOidcCredentialProvider(raw: unknown, ca?: string, environment: ProxyEnvironment = {}, proxyCa?: string): KubernetesCredentialProvider {
    const config = object(raw);
    const issuer = text(config['idp-issuer-url']), issuerUrl = url(issuer);
    if (issuerUrl.search || (issuerUrl.href !== issuer && issuerUrl.href !== issuer + '/')) { return invalid(); }
    const clientId = text(config['client-id']), initialToken = text(config['id-token']);
    const clientSecret = config['client-secret'] === undefined ? undefined : text(config['client-secret']);
    const method = config['nni-token-endpoint-auth-method'];
    if (method !== undefined && (clientSecret === undefined ? method !== 'none' : method !== 'client_secret_post' && method !== 'client_secret_basic')) { return invalid(); }
    let input: OidcRefreshInput = Object.freeze({ clientId, refreshToken: text(config['refresh-token']),
        authentication: clientSecret === undefined ? 'none' : method === 'client_secret_basic' ? method : 'client_secret_post', clientSecret });
    prepareOidcRefreshForm(input);
    const allowed = new Set([issuerUrl.origin]);
    const extra = config['nni-trusted-endpoint-origins'] ?? [];
    if (!Array.isArray(extra) || extra.length > 8) { return invalid(); }
    for (const value of extra) {
        const endpoint = url(value);
        if (endpoint.origin !== value || allowed.has(endpoint.origin)) { return invalid(); }
        allowed.add(endpoint.origin);
    }
    const trust = Object.freeze(ca === undefined ? {} : { ca });
    const configuredProxy = config['nni-idp-proxy-url'];
    if (configuredProxy !== undefined && configuredProxy !== null && typeof configuredProxy !== 'string') { return invalid(); }
    const explicit: string | null | undefined = configuredProxy;
    const env = Object.freeze({ ...environment });
    function proxyFor(target: URL): { readonly url: string; readonly ca?: string } | undefined {
        const route = selectHttpsProxy(target.origin, explicit, env);
        if (route.kind === 'direct') { return undefined; }
        return Object.freeze({ url: route.proxyUrl, ca: new URL(route.proxyUrl).protocol === 'https:' ? proxyCa : undefined });
    }
    try { createSecureContext(trust); if (proxyCa !== undefined) { createSecureContext({ ca: proxyCa }); } proxyFor(issuerUrl); } catch { return invalid(); }
    function endpoint(value: unknown): URL {
        const u = url(value);
        if (!allowed.has(u.origin)) { return invalid(); }
        return u;
    }
    let cached: { token: string; expiration: number; subject: string } | undefined;
    let poisoned = false, flight: Flight | undefined;
    async function acquire(budget: HttpOperationBudget, gate: TransportResourceGate, rejected?: string): Promise<void> {
        const get = async (target: URL): Promise<Row> => {
            const route = proxyFor(target);
            const response = route === undefined ? await ownedPhasedDirectJsonGet(gate, budget, target.origin, trust,
                target.pathname + target.search, decodedJsonLimits.oidcResponse, 10000) :
                await ownedPhasedProxyJsonGet(gate, budget, (parent, phase) => createProxyHttpsExchange(target.origin, route.url,
                    { targetCa: ca, proxyCa: route.ca }, parent, phase), target.pathname + target.search, decodedJsonLimits.oidcResponse, 10000);
            if (response.statusCode !== 200) { return invalid(); }
            return object(response.value);
        };
        const metadata = await get(endpoint(issuer.replace(/\/$/, '') + '/.well-known/openid-configuration'));
        if (metadata['issuer'] !== issuer) { return invalid(); }
        const jwks = endpoint(metadata['jwks_uri']), tokenEndpoint = endpoint(metadata['token_endpoint']);
        const methods = metadata['token_endpoint_auth_methods_supported'] ?? ['client_secret_basic'];
        if (!Array.isArray(methods) || !methods.every(value => typeof value === 'string')) { return invalid(); }
        const authentication = method === 'none' || method === 'client_secret_basic' || method === 'client_secret_post' ? method :
            clientSecret === undefined ? 'none' : methods.includes('client_secret_post') ? 'client_secret_post' : 'client_secret_basic';
        if (!methods.includes(authentication)) { return invalid(); }
        const selectedInput = Object.freeze({ ...input, authentication });
        prepareOidcRefreshForm(selectedInput);
        const verify = async (token: string, subject?: string, expired = false): Promise<{ token: string; expiration: number; subject: string }> => {
            const claims = readOidcIdentity(token);
            const keys = (await get(jwks))['keys'];
            if (!Array.isArray(keys) || keys.length === 0 || keys.length > 64) { return invalid(); }
            const matches = keys.map(object).filter(key => key['kid'] === claims.keyId);
            if (matches.length !== 1) { return invalid(); }
            const key = matches[0];
            if (key['kty'] !== 'RSA' || (key['alg'] !== undefined && key['alg'] !== 'RS256') ||
                (key['use'] !== undefined && key['use'] !== 'sig') ||
                (key['key_ops'] !== undefined && (!Array.isArray(key['key_ops']) || !key['key_ops'].includes('verify')))) { return invalid(); }
            const n = text(key['n']), e = text(key['e']);
            if (!/^[A-Za-z0-9_-]+$/.test(n) || !/^[A-Za-z0-9_-]+$/.test(e) || n.length > 684 || e.length > 8) { return invalid(); }
            const publicKey = createPublicKey({ format: 'jwk', key: { kty: 'RSA', n, e } });
            verifyRefreshedOidcIdentity(token, { issuer, clientId, subject: subject ?? claims.subject, keyId: claims.keyId, publicKey }, now(), expired);
            return { token, expiration: claims.expiration, subject: claims.subject };
        };
        if (cached === undefined) {
            // An expired but cryptographically valid configured token may establish identity, never an API bearer.
            cached = await verify(initialToken, undefined, true);
        }
        if (cached.expiration > now() && cached.token !== rejected) { return; }
        try {
            const result = await ownedOidcRefresh(gate, budget, tokenEndpoint.origin, trust,
                tokenEndpoint.pathname + tokenEndpoint.search, selectedInput, decodedJsonLimits.oidcResponse, 10000, proxyFor(tokenEndpoint));
            const next = await verify(result.idToken, cached.subject);
            const nextInput = Object.freeze({ ...selectedInput, refreshToken: result.refreshToken ?? input.refreshToken });
            prepareOidcRefreshForm(nextInput);
            // Commit only validated identity and refresh rotation together; never rewrite kubeconfig.
            input = nextInput;
            cached = next;
        } catch { poisoned = true; return invalid(); }
    }
    return Object.freeze({ async read(budget: HttpOperationBudget, gate: TransportResourceGate, rejected?: string): Promise<string> {
        for (;;) {
            budget.remainingMs();
            if (poisoned) { return invalid(); }
            if (cached && cached.expiration > now() && cached.token !== rejected && !flight) { return cached.token; }
            if (!flight) {
                const controller = new AbortController();
                const shared = new HttpOperationBudget(operationTimeouts.oidcRefresh, undefined, controller.signal);
                const done = acquire(shared, gate, rejected).catch(() => {
                    if (cached !== undefined) { poisoned = true; }
                    return invalid();
                }).finally(() => shared.close());
                const owner: Flight = { controller, done, waiters: 0 };
                flight = owner;
                // Observe both outcomes, so a detached last consumer cannot leave an unhandled rejection.
                void done.then(() => { if (flight === owner) { flight = undefined; } }, () => { if (flight === owner) { flight = undefined; } });
            }
            const owner = flight;
            owner.waiters++;
            let abort: (() => void) | undefined;
            try {
                await Promise.race([owner.done, new Promise<void>((_resolve, reject) => {
                    abort = (): void => reject(new HttpBudgetError('cancelled'));
                    budget.signal.addEventListener('abort', abort, { once: true });
                    if (budget.signal.aborted) { abort(); }
                })]);
                budget.remainingMs();
                if (!cached || cached.expiration <= now()) { return invalid(); }
                // Return the same validated generation even if the issuer deliberately reused the token;
                // the read-only operation itself allows at most one replay.
                return cached.token;
            } catch { budget.remainingMs(); return invalid(); }
            finally {
                if (abort) { budget.signal.removeEventListener('abort', abort); }
                owner.waiters--;
                if (owner.waiters === 0 && flight === owner) {
                    owner.controller.abort();
                    await owner.done.catch(() => undefined);
                }
            }
        }
    } });
}
