// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { isIP, Socket } from 'node:net';
import { checkServerIdentity, createSecureContext, PeerCertificate } from 'node:tls';
import { buildConnector, Client, Dispatcher, errors } from 'undici';

import { originAuthorizationHeaders, OriginCredential } from './httpBearerAuthorization';
import { DirectHttpsSocketOwner } from './httpDirectHttps';
import { JsonPostRequest, jsonPostHeaders, prepareJsonPost } from './httpJsonPost';
import { HttpBudgetError, HttpOperationBudget, operationTimeouts } from './httpOperationBudget';
import { HttpPhaseError, HttpPhaseTimer } from './httpPhaseTimer';
import { selectHttpsProxy } from './httpProxySelection';

export interface ProxyHttpsTrust {
    readonly targetCa?: string;
    readonly proxyCa?: string;
    readonly targetClientCertificate?: string;
    readonly targetClientKey?: string;
}

export interface ProxyHttpsExchange {
    get(path: string, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData>;
    post(path: string, request: JsonPostRequest, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData>;
    delete(path: string, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData>;
    close(): Promise<void>;
    destroy(): Promise<void>;
}

interface ProxySocketSnapshot {
    readonly constructed: number;
    readonly pending: number;
    readonly allClosed: boolean;
    readonly distinct: boolean;
}

const socketSnapshots = new WeakMap<ProxyHttpsExchange, () => ProxySocketSnapshot>();

/** Read-only local ownership proof; never expose sockets, endpoints or credentials. */
export function proxyHttpsSocketSnapshot(exchange: ProxyHttpsExchange): ProxySocketSnapshot | undefined {
    return socketSnapshots.get(exchange)?.();
}

function identity(url: URL): string {
    return url.hostname.replace(/^\[(.+)\]$/, '$1');
}

/**
 * One dedicated, verified HTTPS CONNECT exchange. Bind the origin at creation
 * and expose neither arbitrary dispatch nor caller proxy headers. Proxy and
 * destination trust are independent. The consumer must own the dispatcher
 * before creation and await cleanup. Raw request errors must be classified
 * by the owned exchange consumer. Optional paired client credentials are
 * confined to destination TLS; never copied to proxy TLS or CONNECT headers.
 * The generic entry point always verifies TLS; no retry or direct fallback.
 */
export function createProxyHttpsExchange(
    origin: string,
    proxyUrl: string,
    trust: ProxyHttpsTrust,
    budget: HttpOperationBudget,
    phase?: HttpPhaseTimer
): ProxyHttpsExchange {
    return createExchange(origin, proxyUrl, trust, budget, true, phase);
}

/** Explicit, configuration-bound Kubernetes API exception. Never use for OIDC, Azure or proxy TLS. */
export function createKubernetesApiProxyHttpsFactory(
    origin: string,
    proxyUrl: string,
    trust: ProxyHttpsTrust,
    skipTLSVerify: boolean | undefined,
    warn: (message: string) => void
): (budget: HttpOperationBudget, phase?: HttpPhaseTimer) => ProxyHttpsExchange {
    const route = selectHttpsProxy(origin, proxyUrl, {});
    if (route.kind !== 'proxy' || (skipTLSVerify !== undefined && typeof skipTLSVerify !== 'boolean')) {
        throw new HttpBudgetError('invalid');
    }
    const target = new URL(origin).origin;
    const snapshot = Object.freeze({ ...trust });
    const verify = skipTLSVerify !== true;
    if (!verify) {
        if (typeof warn !== 'function') {
            throw new HttpBudgetError('invalid');
        }
        warn('Kubernetes API TLS certificate verification explicitly disabled');
    }
    return (budget: HttpOperationBudget, phase?: HttpPhaseTimer): ProxyHttpsExchange =>
        createExchange(target, route.proxyUrl, snapshot, budget, verify, phase);
}

function createExchange(
    origin: string,
    proxyUrl: string,
    trust: ProxyHttpsTrust,
    budget: HttpOperationBudget,
    verifyTarget: boolean,
    phase?: HttpPhaseTimer
): ProxyHttpsExchange {
    const route = selectHttpsProxy(origin, proxyUrl, {});
    if (route.kind !== 'proxy') {
        throw new HttpBudgetError('invalid');
    }
    const target = new URL(origin);
    const proxy = new URL(route.proxyUrl);
    const { targetCa, proxyCa } = trust;
    if ([targetCa, proxyCa].some(ca => ca !== undefined && (typeof ca !== 'string' || !ca.trim())) ||
        (proxy.protocol !== 'https:' && proxyCa !== undefined)) {
        throw new HttpBudgetError('invalid');
    }
    const { targetClientCertificate, targetClientKey } = trust;
    if ((targetClientCertificate === undefined) !== (targetClientKey === undefined) ||
        (targetClientCertificate !== undefined &&
            (typeof targetClientCertificate !== 'string' || !targetClientCertificate.trim())) ||
        (targetClientKey !== undefined && (typeof targetClientKey !== 'string' || !targetClientKey.trim()))) {
        throw new HttpBudgetError('invalid');
    }
    if (targetClientCertificate !== undefined && targetClientKey !== undefined) {
        try {
            createSecureContext({ cert: targetClientCertificate, key: targetClientKey });
        } catch {
            throw new HttpBudgetError('invalid');
        }
    }
    budget.remainingMs();
    // In a phased exchange the aggregate connect timer covers proxy TCP/TLS,
    // CONNECT negotiation and destination TLS. Native guards remain finite
    // and independent; preserve the existing caps for unphased callers.
    const connectTimeout = phase ? operationTimeouts.connect : budget.phaseTimeout(operationTimeouts.connect);
    const headersTimeout = phase ? operationTimeouts.headers : budget.phaseTimeout(operationTimeouts.headers);
    const bodyTimeout = phase ? operationTimeouts.bodyIdle : budget.phaseTimeout(operationTimeouts.bodyIdle);
    const signal = phase?.signal ?? budget.signal;
    const owner = new DirectHttpsSocketOwner();
    const seen: Socket[] = [];
    let proxySocket: Socket | undefined;
    let targetSocket: Socket | undefined;
    let targetClient: Client | undefined;
    let negotiation: Promise<Client> | undefined;
    let unexpectedHandoff = false;
    let used = false;
    let sealed = false;
    const servername = (url: URL): string | undefined =>
        isIP(identity(url)) === 0 ? identity(url) : undefined;
    let proxyClient: Client;
    let targetConnector: ReturnType<typeof buildConnector>;
    let proxyAuthorization: string | undefined;
    try {
        if (proxy.username) {
            proxyAuthorization = 'Basic ' + Buffer.from(
                decodeURIComponent(proxy.username) + ':' + decodeURIComponent(proxy.password)).toString('base64');
        }
        const proxyConnector = buildConnector({
            timeout: connectTimeout, allowH2: false, maxCachedSessions: 0,
            rejectUnauthorized: true, ca: proxyCa,
            checkServerIdentity: (_hostname: string, certificate: PeerCertificate): Error | undefined =>
                checkServerIdentity(identity(proxy), certificate)
        });
        targetConnector = buildConnector({
            timeout: connectTimeout, allowH2: false, maxCachedSessions: 0,
            rejectUnauthorized: verifyTarget, ca: targetCa,
            cert: targetClientCertificate, key: targetClientKey,
            checkServerIdentity: (_hostname: string, certificate: PeerCertificate): Error | undefined =>
                checkServerIdentity(identity(target), certificate)
        });
        proxyClient = new Client(proxy.origin, {
            allowH2: false, pipelining: 0, headersTimeout, bodyTimeout,
            connect: (options: buildConnector.Options, callback: buildConnector.Callback): Socket | void => {
                if (sealed || proxySocket !== undefined) {
                    callback(new HttpBudgetError('invalid'), null);
                    return;
                }
                proxySocket = owner.connect(() => proxyConnector({
                    ...options, host: proxy.host, servername: servername(proxy)
                }, callback));
                seen.push(proxySocket);
                return proxySocket;
            }
        });
    } catch {
        throw new HttpBudgetError('invalid');
    }

    async function openTarget(): Promise<Client> {
        const authority = target.port ? target.host : target.hostname + ':443';
        const headers: Record<string, string> = { host: target.host, 'proxy-connection': 'keep-alive' };
        if (proxyAuthorization !== undefined) {
            headers['proxy-authorization'] = proxyAuthorization;
        }
        phase?.check();
        const tunnel = await proxyClient.connect({ path: authority, headers, signal })
            .catch((error: unknown): never => {
                if (phase && (error instanceof errors.HeadersTimeoutError || error instanceof errors.BodyTimeoutError)) {
                    throw new HttpPhaseError('connect-timeout');
                }
                throw error;
            });
        if (tunnel.socket !== proxySocket || proxySocket === undefined) {
            // The pinned HTTP/1 CONNECT implementation hands off the original
            // socket. Fail closed if that contract changes, even if a foreign
            // socket is destroyed successfully.
            unexpectedHandoff = true;
            tunnel.socket.on('error', () => undefined);
            tunnel.socket.destroy();
            throw new HttpBudgetError('invalid');
        }
        if (sealed || tunnel.statusCode !== 200) {
            throw new HttpBudgetError('invalid');
        }
        budget.remainingMs();
        phase?.check();
        const raw = proxySocket;
        targetClient = new Client(target.origin, {
            allowH2: false, pipelining: 0,
            headersTimeout: operationTimeouts.headers, bodyTimeout: operationTimeouts.bodyIdle,
            connect: (options: buildConnector.Options, callback: buildConnector.Callback): Socket | void => {
                if (sealed || targetSocket !== undefined) {
                    callback(new HttpBudgetError('invalid'), null);
                    return;
                }
                const onConnect: buildConnector.Callback = (...args) => {
                    if (args[0] === null && phase !== undefined) {
                        try {
                            // Only the destination TLS callback completes connect.
                            phase.connected();
                        } catch (error) {
                            args[1].destroy();
                            callback(error instanceof HttpPhaseError ? error : new HttpBudgetError('invalid'), null);
                            return;
                        }
                    }
                    callback(...args);
                };
                targetSocket = owner.connect(() => targetConnector({
                    ...options, host: target.host, servername: servername(target), httpSocket: raw
                }, phase ? onConnect : callback));
                seen.push(targetSocket);
                return targetSocket;
            }
        });
        return targetClient;
    }

    async function finish(abort: boolean): Promise<void> {
        sealed = true;
        const dispatchers = async (destroy: boolean): Promise<void> => {
            const results = await Promise.allSettled([
                destroy ? proxyClient.destroy() : proxyClient.close(),
                destroy ? targetClient?.destroy() : targetClient?.close()
            ]);
            if (results.some(result => result.status === 'rejected')) {
                throw new HttpBudgetError('invalid');
            }
        };
        // Seal before starting cleanup. Wait for the CONNECT continuation as
        // well as both dispatchers and actual native close events. A late
        // handoff cannot create another dispatcher after sealing.
        const results = await Promise.allSettled([
            owner.finish({ close: () => dispatchers(false), destroy: () => dispatchers(true) }, abort),
            negotiation?.then(() => undefined, () => undefined)
        ]);
        if (unexpectedHandoff || results.some(result => result.status === 'rejected')) {
            throw new HttpBudgetError('invalid');
        }
    }

    async function request(path: string, bearerToken?: OriginCredential, post?: JsonPostRequest,
                           method: 'GET' | 'DELETE' = 'GET'): Promise<Dispatcher.ResponseData> {
        if (sealed || used || (method === 'DELETE' && post !== undefined) || !path.startsWith('/') || path.startsWith('//') || /[\s\\]/.test(path) ||
            Array.from(path).some(character => character.charCodeAt(0) < 32 || character.charCodeAt(0) === 127)) {
            throw new HttpBudgetError('invalid');
        }
        budget.remainingMs();
        phase?.check();
        const prepared = post === undefined ? undefined : prepareJsonPost(post, bearerToken);
        if (prepared?.contentType === 'application/x-www-form-urlencoded' && !verifyTarget) {
            throw new HttpBudgetError('invalid');
        }
        const headers = prepared === undefined ?
            (bearerToken === undefined ? undefined : originAuthorizationHeaders(bearerToken)) :
            jsonPostHeaders(prepared, bearerToken);
        used = true;
        negotiation = openTarget();
        const client = await negotiation;
        budget.remainingMs();
        phase?.check();
        if (sealed) {
            throw new HttpBudgetError('invalid');
        }
        // Native destination parser guards remain separate from the
        // absolute operation deadline and active phase timer.
        return client.request({ path, method: prepared === undefined ? method : 'POST', idempotent: false, signal,
            ...(prepared === undefined ? {} : { body: prepared.body }),
            ...(headers === undefined ? {} : { headers }),
            headersTimeout: operationTimeouts.headers, bodyTimeout: operationTimeouts.bodyIdle });
    }

    const exchange: ProxyHttpsExchange = Object.freeze({
        get: (path: string, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData> => request(path, bearerToken),
        post: (path: string, body: JsonPostRequest, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData> => request(path, bearerToken, body),
        delete: (path: string, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData> => request(path, bearerToken, undefined, 'DELETE'),
        close: (): Promise<void> => finish(false),
        destroy: (): Promise<void> => finish(true)
    });
    socketSnapshots.set(exchange, () => ({
        constructed: seen.length, pending: owner.pendingSockets,
        allClosed: seen.every(socket => socket.closed), distinct: new Set(seen).size === seen.length
    }));
    return exchange;
}
