// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { HttpBudgetError } from './httpOperationBudget';

/** Origin-only bearer credentials; never construct proxy or arbitrary headers. */
export function bearerAuthorizationHeaders(token: string): Record<string, string> {
    if (typeof token !== 'string' || token.length === 0 || token.length > 8192 ||
        /[^\x21-\x7e]/.test(token) || !/^[A-Za-z0-9._~+/-]+=*$/.test(token)) {
        throw new HttpBudgetError('invalid');
    }
    return { authorization: `Bearer ${token}` };
}

/** Explicit origin-only basic credentials; cannot express arbitrary headers. */
export interface BasicAuthorization {
    readonly kind: 'basic';
    readonly username: string;
    readonly password: string;
}
export type OriginCredential = string | BasicAuthorization;
function containsBasicControl(value: string): boolean {
    for (let i = 0; i < value.length; i++) {
        const code = value.charCodeAt(i);
        if (code < 32 || code === 127) { return true; }
    }
    return false;
}
export function originAuthorizationHeaders(value: OriginCredential): Record<string, string> {
    if (typeof value === 'string') { return bearerAuthorizationHeaders(value); }
    if (value === null || typeof value !== 'object' || value.kind !== 'basic' ||
        Object.keys(value).some(key => !['kind', 'username', 'password'].includes(key)) ||
        typeof value.username !== 'string' || value.username.length === 0 || value.username.includes(':') ||
        typeof value.password !== 'string' || containsBasicControl(value.username + value.password)) { throw new HttpBudgetError('invalid'); }
    const raw = value.username + ':' + value.password, bytes = Buffer.from(raw, 'utf8');
    if (bytes.length > 8192 || bytes.toString('utf8') !== raw) { throw new HttpBudgetError('invalid'); }
    return { authorization: 'Basic ' + bytes.toString('base64') };
}
