// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { checkServerIdentity, createSecureContext, PeerCertificate } from 'node:tls';
import { Client, Dispatcher, ProxyAgent } from 'undici';

import { HttpBudgetError, HttpOperationBudget, operationTimeouts } from './httpOperationBudget';
import { selectHttpsProxy } from './httpProxySelection';

export interface ProxyHttpsTrust {
    readonly targetCa?: string;
    readonly proxyCa?: string;
    readonly targetClientCertificate?: string;
    readonly targetClientKey?: string;
}

export interface ProxyHttpsExchange {
    get(path: string): Promise<Dispatcher.ResponseData>;
    close(): Promise<void>;
    destroy(): Promise<void>;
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
    budget: HttpOperationBudget
): ProxyHttpsExchange {
    return createExchange(origin, proxyUrl, trust, budget, true);
}

/** Explicit, configuration-bound Kubernetes API exception. Never use for OIDC, Azure or proxy TLS. */
export function createKubernetesApiProxyHttpsFactory(
    origin: string,
    proxyUrl: string,
    trust: ProxyHttpsTrust,
    skipTLSVerify: boolean | undefined,
    warn: (message: string) => void
): (budget: HttpOperationBudget) => ProxyHttpsExchange {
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
    return (budget: HttpOperationBudget): ProxyHttpsExchange =>
        createExchange(target, route.proxyUrl, snapshot, budget, verify);
}

function createExchange(
    origin: string,
    proxyUrl: string,
    trust: ProxyHttpsTrust,
    budget: HttpOperationBudget,
    verifyTarget: boolean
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
    const connectTimeout = budget.phaseTimeout(operationTimeouts.connect);
    const headersTimeout = budget.phaseTimeout(operationTimeouts.headers);
    const bodyTimeout = budget.phaseTimeout(operationTimeouts.bodyIdle);
    let agent: ProxyAgent;
    try {
        agent = new ProxyAgent({
            uri: route.proxyUrl,
            connections: 1,
            pipelining: 0,
            allowH2: false,
            proxyTunnel: true,
            connectTimeout,
            headersTimeout,
            bodyTimeout,
            clientFactory: (url: URL, options: object): Client =>
                new Client(url, { ...options, pipelining: 0, headersTimeout, bodyTimeout }),
            requestTls: {
                rejectUnauthorized: verifyTarget,
                allowH2: false,
                maxCachedSessions: 0,
                ca: targetCa,
                cert: targetClientCertificate,
                key: targetClientKey,
                checkServerIdentity: (_hostname: string, certificate: PeerCertificate): Error | undefined =>
                    checkServerIdentity(identity(target), certificate)
            },
            proxyTls: {
                rejectUnauthorized: true,
                allowH2: false,
                maxCachedSessions: 0,
                ca: proxyCa,
                checkServerIdentity: (_hostname: string, certificate: PeerCertificate): Error | undefined =>
                    checkServerIdentity(identity(proxy), certificate)
            }
        });
    } catch {
        throw new HttpBudgetError('invalid');
    }
    let used = false;
    return Object.freeze({
        get: async (path: string): Promise<Dispatcher.ResponseData> => {
            if (used || !path.startsWith('/') || path.startsWith('//') || /[\s\\]/.test(path) ||
                Array.from(path).some(character => character.charCodeAt(0) < 32 || character.charCodeAt(0) === 127)) {
                throw new HttpBudgetError('invalid');
            }
            budget.remainingMs();
            used = true;
            // Target parser guards are independent of the operation deadline. Keep
            // the existing capped CONNECT negotiation bounds until proxy ownership review.
            return agent.request({ origin: target.origin, path, method: 'GET', idempotent: false,
                signal: budget.signal, headersTimeout: operationTimeouts.headers, bodyTimeout: operationTimeouts.bodyIdle });
        },
        close: async (): Promise<void> => { await agent.close(); },
        destroy: async (): Promise<void> => { await agent.destroy(); }
    });
}
