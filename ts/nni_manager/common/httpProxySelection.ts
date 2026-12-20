// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { isIP } from 'node:net';

import { HttpBudgetError } from './httpOperationBudget';

export interface ProxyEnvironment {
    readonly http_proxy?: string;
    readonly HTTP_PROXY?: string;
    readonly https_proxy?: string;
    readonly HTTPS_PROXY?: string;
    readonly no_proxy?: string;
    readonly NO_PROXY?: string;
}

export type ProxyRoute =
    { readonly kind: 'direct' } |
    { readonly kind: 'proxy'; readonly proxyUrl: string };

interface BypassEntry {
    host: string;
    port?: number;
    subdomainsOnly: boolean;
    ip: boolean;
}

function invalid(): never {
    throw new HttpBudgetError('invalid');
}

function parseOrigin(value: string, proxy: boolean): URL {
    if (typeof value !== 'string' || /[\s\\]/.test(value) ||
        Array.from(value).some(character => character.charCodeAt(0) < 32 || character.charCodeAt(0) === 127)) {
        return invalid();
    }
    let url: URL;
    try {
        url = new URL(value);
    } catch {
        return invalid();
    }
    if ((proxy ? url.protocol !== 'http:' && url.protocol !== 'https:' : url.protocol !== 'https:') ||
        (!proxy && (url.username || url.password)) ||
        url.pathname !== '/' || url.search || url.hash || url.port === '0') {
        return invalid();
    }
    return url;
}

function normalizedHost(raw: string): string {
    const host = raw.toLowerCase().replace(/^\[(.+)\]$/, '$1').replace(/\.$/, '');
    if (isIP(host) === 6) {
        return new URL('https://[' + host + ']').hostname.slice(1, -1);
    }
    if (isIP(host) === 4) {
        return host;
    }
    if (!host || host.length > 253 ||
        !host.split('.').every(label => /^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$/.test(label))) {
        return invalid();
    }
    return host;
}

function parseEntry(raw: string): BypassEntry {
    let host = raw;
    let portText: string | undefined;
    if (raw.startsWith('[')) {
        const match = /^\[([^\]]+)\](?::([0-9]+))?$/.exec(raw);
        if (!match || isIP(match[1]) !== 6) {
            return invalid();
        }
        host = match[1];
        portText = match[2];
    } else if (isIP(raw) !== 6 && raw.includes(':')) {
        const match = /^([^:]+):([0-9]+)$/.exec(raw);
        if (!match) {
            return invalid();
        }
        host = match[1];
        portText = match[2];
    }
    const port = portText === undefined ? undefined : Number(portText);
    if (port !== undefined && (!Number.isSafeInteger(port) || port < 1 || port > 65535)) {
        return invalid();
    }
    if (host === '*') {
        return { host, port, subdomainsOnly: false, ip: false };
    }
    const subdomainsOnly = host.startsWith('*.');
    const suffix = subdomainsOnly || host.startsWith('.');
    host = normalizedHost(host.replace(/^\*?\./, ''));
    const ip = isIP(host) !== 0;
    if (suffix && ip) {
        return invalid();
    }
    return { host, port, subdomainsOnly, ip };
}

function bypasses(origin: URL, value: string): boolean {
    const host = normalizedHost(origin.hostname);
    const port = Number(origin.port || 443);
    // Validate every entry before matching: invalid input must not silently
    // grant a bypass, even when another entry would match.
    const entries = value.split(/[,\s]+/).filter(Boolean).map(parseEntry);
    return entries.some(entry =>
        (entry.port === undefined || entry.port === port) &&
        (entry.host === '*' ||
            (!entry.subdomainsOnly && host === entry.host) ||
            (!entry.ip && isIP(host) === 0 && host.endsWith('.' + entry.host))));
}

/**
 * Pure route selection for reviewed HTTPS origins. The caller supplies an
 * explicit environment snapshot, never a live process.env lookup. An explicit
 * proxy or explicit direct choice wins over environment bypass and proxies.
 * Otherwise NO_PROXY is evaluated before HTTPS_PROXY with HTTP_PROXY fallback.
 * A selected proxy URL may contain credentials: never log or serialize it to
 * diagnostics. No network, fallback after failure, or dispatcher creation here.
 */
export function selectHttpsProxy(
    origin: string,
    explicitProxy: string | null | undefined,
    environment: ProxyEnvironment
): ProxyRoute {
    const url = parseOrigin(origin, false);
    if (explicitProxy === null) {
        return Object.freeze({ kind: 'direct' });
    }
    if (explicitProxy !== undefined) {
        return Object.freeze({ kind: 'proxy', proxyUrl: parseOrigin(explicitProxy, true).href });
    }
    const bypass = environment.no_proxy ?? environment.NO_PROXY ?? '';
    if (bypasses(url, bypass)) {
        return Object.freeze({ kind: 'direct' });
    }
    const https = environment.https_proxy ?? environment.HTTPS_PROXY;
    const http = environment.http_proxy ?? environment.HTTP_PROXY;
    const selected = https || http;
    return selected ? Object.freeze({ kind: 'proxy', proxyUrl: parseOrigin(selected, true).href }) :
        Object.freeze({ kind: 'direct' });
}
