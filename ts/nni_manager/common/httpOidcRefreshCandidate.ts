// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { Buffer } from 'node:buffer';
import { bearerAuthorizationHeaders, originAuthorizationHeaders, BasicAuthorization } from './httpBearerAuthorization';
import { decodedJsonLimits } from './httpBoundedJson';
import { DirectHttpsTrust } from './httpDirectHttps';
import { JsonPostRequest } from './httpJsonPost';
import { HttpBudgetError, HttpOperationBudget } from './httpOperationBudget';
import { ownedPhasedDirectJsonPost, ownedPhasedProxyJsonPost } from './httpOwnedJsonGet';
import { createProxyHttpsExchange } from './httpProxyHttps';
import { TransportResourceGate } from './httpResourceGate';

export interface OidcRefreshInput {
    readonly clientId: string;
    readonly refreshToken: string;
    readonly authentication: 'none' | 'client_secret_post' | 'client_secret_basic';
    readonly clientSecret?: string;
}

export interface OidcRefreshResult {
    readonly idToken: string;
    readonly refreshToken?: string;
}

// Provisional protocol adapter bounds, not deployment defaults. Limit the
// fields before percent encoding. Inputs must be ordinary trusted config data.
const fieldLimit = 8192;
const formLimit = 32768;
function field(value: unknown): string {
    if (typeof value !== 'string' || value.length === 0 || value.length > fieldLimit ||
        /[^\x20-\x7e]/.test(value)) {
        throw new HttpBudgetError('invalid');
    }
    return value;
}

export function prepareOidcRefreshForm(input: OidcRefreshInput): JsonPostRequest {
    if (!input) {
        throw new HttpBudgetError('invalid');
    }
    const clientId = field(input.clientId);
    const refreshToken = field(input.refreshToken);
    const auth = input.authentication;
    if ((auth !== 'none' && auth !== 'client_secret_post' && auth !== 'client_secret_basic') ||
        (auth === 'none' && input.clientSecret !== undefined)) {
        throw new HttpBudgetError('invalid');
    }
    const secret = auth !== 'none' ? field(input.clientSecret) : undefined;
    const params = new URLSearchParams({ grant_type: 'refresh_token', refresh_token: refreshToken });
    let oidcClientBasic: BasicAuthorization | undefined;
    if (auth === 'client_secret_basic') {
        const encode = (value: string): string => new URLSearchParams({ v: value }).toString().slice(2);
        oidcClientBasic = Object.freeze({ kind: 'basic', username: encode(clientId), password: encode(field(secret)) });
        originAuthorizationHeaders(oidcClientBasic);
    } else {
        params.set('client_id', clientId);
        if (secret !== undefined) { params.set('client_secret', secret); }
    }
    const body = params.toString();
    if (Buffer.byteLength(body, 'utf8') > formLimit) {
        throw new HttpBudgetError('invalid');
    }
    return Object.freeze({ body, contentType: 'application/x-www-form-urlencoded', ...(oidcClientBasic === undefined ? {} : { oidcClientBasic }) });
}

/** Verified HTTPS refresh, once, within the caller's budget. No
 * automatic replay, redirect, credential logging, token persistence, JWT
 * verification or discovery. A higher-level adapter must validate token
 * identity and atomically own any credential rotation before replay. */
export async function ownedOidcRefresh(
    gate: TransportResourceGate, budget: HttpOperationBudget, origin: string, trust: DirectHttpsTrust,
    path: string, input: OidcRefreshInput, responseLimit: number, teardownMs: number,
    proxy?: { readonly url: string; readonly ca?: string }
): Promise<OidcRefreshResult> {
    budget.remainingMs();
    if (!Number.isSafeInteger(responseLimit) || responseLimit <= 0 || responseLimit > decodedJsonLimits.oidcResponse) {
        throw new HttpBudgetError('invalid');
    }
    const request = prepareOidcRefreshForm(input);
    const response = proxy === undefined ? await ownedPhasedDirectJsonPost(gate, budget, origin, trust, path, request, responseLimit, teardownMs) :
        await ownedPhasedProxyJsonPost(gate, budget, (parent, phase) => createProxyHttpsExchange(origin, proxy.url,
            { targetCa: trust.ca, proxyCa: proxy.ca }, parent, phase), path, request, responseLimit, teardownMs);
    budget.remainingMs();
    if (response.statusCode !== 200 || response.value === null || typeof response.value !== 'object' || Array.isArray(response.value)) {
        throw new HttpBudgetError('invalid');
    }
    const data = response.value as Record<string, unknown>;
    const id = data['id_token'];
    const access = data['access_token'];
    const type = data['token_type'];
    if (typeof id !== 'string' || typeof access !== 'string' || typeof type !== 'string' || type.toLowerCase() !== 'bearer') {
        throw new HttpBudgetError('invalid');
    }
    bearerAuthorizationHeaders(id);
    bearerAuthorizationHeaders(access);
    const rotated = data['refresh_token'];
    return Object.freeze(rotated === undefined ? { idToken: id } : { idToken: id, refreshToken: field(rotated) });
}
