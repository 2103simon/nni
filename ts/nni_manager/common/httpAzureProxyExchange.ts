// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { isIP, Socket } from 'node:net';
import { checkServerIdentity, createSecureContext, PeerCertificate } from 'node:tls';
import { buildConnector, Client, Dispatcher, errors } from 'undici';

import { DirectHttpsSocketOwner } from './httpDirectHttps';
import { HttpBudgetError, HttpOperationBudget, operationTimeouts } from './httpOperationBudget';
import { HttpPhaseError, HttpPhaseTimer } from './httpPhaseTimer';
import { selectHttpsProxy } from './httpProxySelection';

export interface ProxyHttpsTrust {
    readonly targetCa?: string;
    readonly proxyCa?: string;
    readonly targetClientCertificate?: string;
    readonly targetClientKey?: string;
}

export interface AzureProxyExchange {
    send(path: string, method: 'GET' | 'HEAD' | 'PUT', headers: Record<string, string>, body?: Uint8Array): Promise<Dispatcher.ResponseData>;
    close(): Promise<void>;
    destroy(): Promise<void>;
}

function identity(url: URL): string {
    return url.hostname.replace(/^\[(.+)\]$/, '$1');
}

export function createAzureProxyExchange(
    origin: string,
    proxyUrl: string,
    trust: ProxyHttpsTrust,
    budget: HttpOperationBudget,
    phase?: HttpPhaseTimer
): AzureProxyExchange {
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
            rejectUnauthorized: true, ca: targetCa,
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

    async function send(path: string, method: 'GET' | 'HEAD' | 'PUT', headers: Record<string, string>,
                        body?: Uint8Array): Promise<Dispatcher.ResponseData> {
        const lower = Object.fromEntries(Object.entries(headers).map(([name, value]) => [name.toLowerCase(), value]));
        if (sealed || used || !['GET', 'HEAD', 'PUT'].includes(method) || !path.startsWith('/') || path.startsWith('//') || /[\s\\]/.test(path) ||
            Array.from(path).some(character => character.charCodeAt(0) < 32 || character.charCodeAt(0) === 127) ||
            !lower['authorization']?.startsWith('SharedKey ') || lower['proxy-authorization'] !== undefined || lower['cookie'] !== undefined ||
            (lower['host'] !== undefined && lower['host'] !== target.host) || (method !== 'PUT' && body !== undefined)) {
            throw new HttpBudgetError('invalid');
        }
        budget.remainingMs(); phase?.check(); used = true;
        negotiation = openTarget(); const client = await negotiation;
        budget.remainingMs(); phase?.check();
        if (sealed) { throw new HttpBudgetError('invalid'); }
        return client.request({ path, method, headers, body, idempotent: false, signal,
            headersTimeout, bodyTimeout });
    }
    return Object.freeze({ send, close: (): Promise<void> => finish(false), destroy: (): Promise<void> => finish(true) });
}
