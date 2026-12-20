// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { isIP } from 'node:net';
import { checkServerIdentity, createSecureContext, PeerCertificate } from 'node:tls';
import { Client, buildConnector } from 'undici';

import { HttpBudgetError, HttpOperationBudget, operationTimeouts } from './httpOperationBudget';

export interface DirectHttpsTrust {
    readonly ca?: string;
    readonly serverName?: string;
    readonly clientCertificate?: string;
    readonly clientKey?: string;
}

function dnsName(value: string): boolean {
    return value.length <= 253 && isIP(value) === 0 &&
        value.split('.').every(label => /^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$/i.test(label));
}

/**
 * Dedicated direct verified HTTPS client. The caller must supply a reviewed
 * destination and trust configuration, acquire ownership before construction,
 * and never reuse it across logical operations. Optional paired client TLS
 * credentials belong only to this destination. No proxy selection,
 * insecure API exception, custom caller TLS callbacks or shared dispatcher.
 * Native finite parser/connect timers are a second bound, not a substitute for
 * the absolute operation deadline or explicit phase event integration.
 */
export function createDirectHttpsClient(
    origin: string,
    trust: DirectHttpsTrust,
    budget: HttpOperationBudget
): Client {
    return createHttpsClient(validatedOrigin(origin), trust, budget, true);
}

function validatedOrigin(origin: string): URL {
    let url: URL;
    try {
        url = new URL(origin);
    } catch {
        throw new HttpBudgetError('invalid');
    }
    if (url.protocol !== 'https:' || url.username || url.password ||
        url.pathname !== '/' || url.search || url.hash) {
        throw new HttpBudgetError('invalid');
    }
    return url;
}

/**
 * Explicit Kubernetes API compatibility exception, bound to one configured
 * HTTPS origin. Instantiate once per reviewed cluster configuration; the
 * adapter must use only for its API requests, never OIDC, Azure or proxy TLS.
 * No insecure fallback or mutable global option. The warning contains no
 * origin, credentials or other configuration values.
 */
export function createKubernetesApiHttpsFactory(
    origin: string,
    trust: DirectHttpsTrust,
    skipTLSVerify: boolean | undefined,
    warn: (message: string) => void
): (budget: HttpOperationBudget) => Client {
    const url = validatedOrigin(origin);
    if (skipTLSVerify !== undefined && typeof skipTLSVerify !== 'boolean') {
        throw new HttpBudgetError('invalid');
    }
    const snapshot = Object.freeze({ ...trust });
    const verify = skipTLSVerify !== true;
    if (!verify) {
        if (typeof warn !== 'function') {
            throw new HttpBudgetError('invalid');
        }
        warn('Kubernetes API TLS certificate verification explicitly disabled');
    }
    return (budget: HttpOperationBudget): Client => createHttpsClient(url, snapshot, budget, verify);
}

function createHttpsClient(url: URL, trust: DirectHttpsTrust, budget: HttpOperationBudget, verify: boolean): Client {
    if ((trust.ca !== undefined && (typeof trust.ca !== 'string' || !trust.ca.trim()))) {
        throw new HttpBudgetError('invalid');
    }
    const host = url.hostname.replace(/^\[(.+)\]$/, '$1');
    const expected = trust.serverName ?? host;
    if ((trust.serverName !== undefined && !dnsName(trust.serverName)) ||
        (isIP(expected) === 0 && !dnsName(expected))) {
        throw new HttpBudgetError('invalid');
    }
    const { clientCertificate, clientKey } = trust;
    if ((clientCertificate === undefined) !== (clientKey === undefined) ||
        (clientCertificate !== undefined && (typeof clientCertificate !== 'string' || !clientCertificate.trim())) ||
        (clientKey !== undefined && (typeof clientKey !== 'string' || !clientKey.trim()))) {
        throw new HttpBudgetError('invalid');
    }
    if (clientCertificate !== undefined && clientKey !== undefined) {
        try {
            // Validate the pair before constructing any dispatcher; never retain
            // native TLS parsing errors, which could contain credential details.
            createSecureContext({ cert: clientCertificate, key: clientKey });
        } catch {
            throw new HttpBudgetError('invalid');
        }
    }
    const servername = isIP(expected) === 0 ? expected : undefined;
    const connector = buildConnector({
        allowH2: false,
        maxCachedSessions: 0,
        timeout: budget.phaseTimeout(operationTimeouts.connect),
        rejectUnauthorized: verify,
        ca: trust.ca,
        cert: clientCertificate,
        key: clientKey,
        checkServerIdentity: (_hostname: string, certificate: PeerCertificate): Error | undefined =>
            checkServerIdentity(expected, certificate)
    });
    return new Client(url.origin, {
        allowH2: false,
        pipelining: 0,
        headersTimeout: budget.phaseTimeout(operationTimeouts.headers),
        bodyTimeout: budget.phaseTimeout(operationTimeouts.bodyIdle),
        connect: (options: buildConnector.Options, callback: buildConnector.Callback): void => {
            connector({ ...options, servername }, callback);
        }
    });
}
