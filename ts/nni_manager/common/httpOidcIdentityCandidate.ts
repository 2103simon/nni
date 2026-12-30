// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { Buffer } from 'node:buffer';
import { KeyObject, verify } from 'node:crypto';
import { TextDecoder } from 'node:util';
import { bearerAuthorizationHeaders } from './httpBearerAuthorization';
import { HttpBudgetError, HttpOperationBudget } from './httpOperationBudget';
import { OidcRefreshInput, OidcRefreshResult, prepareOidcRefreshForm } from './httpOidcRefreshCandidate';

export interface OidcIdentityPolicy {
    readonly issuer: string;
    readonly subject: string;
    readonly clientId: string;
    readonly keyId: string;
    readonly publicKey: KeyObject;
}

function invalid(): never {
    throw new HttpBudgetError('invalid');
}

function segment(value: string): Buffer {
    if (!/^[A-Za-z0-9_-]+$/.test(value)) { return invalid(); }
    const bytes = Buffer.from(value, 'base64url');
    if (bytes.toString('base64url') !== value) { return invalid(); }
    return bytes;
}

function object(bytes: Buffer): Record<string, unknown> {
    try {
        const text = new TextDecoder('utf-8', { fatal: true }).decode(bytes);
        const parsed: unknown = JSON.parse(text);
        if (parsed === null || typeof parsed !== 'object' || Array.isArray(parsed)) { return invalid(); }
        // JSON.parse alone accepts duplicate members. Reject them, including escaped aliases.
        const stack: (Set<string> | null)[] = [];
        const tokens = /"(?:[^"\\]|\\.)*"|[{}[\]:,]/gs;
        let match: RegExpExecArray | null;
        while ((match = tokens.exec(text)) !== null) {
            const token = match[0];
            if (token === '{') { stack.push(new Set()); }
            else if (token === '[') { stack.push(null); }
            else if (token === '}' || token === ']') { stack.pop(); }
            else if (token.startsWith('"') && /^\s*:/.test(text.slice(tokens.lastIndex))) {
                const keys = stack[stack.length - 1];
                const key: string = JSON.parse(token);
                if (!keys || keys.has(key)) { return invalid(); }
                keys.add(key);
            }
        }
        return parsed as Record<string, unknown>;
    } catch { return invalid(); }
}

/** Parse only key selection/identity hints. These are untrusted until signature verification. */
export function readOidcIdentity(token: string): { keyId: string; subject: string; expiration: number } {
    if (typeof token !== 'string' || token.length > 8192) { return invalid(); }
    bearerAuthorizationHeaders(token);
    const parts = token.split('.');
    if (parts.length !== 3) { return invalid(); }
    const header = object(segment(parts[0])), claims = object(segment(parts[1]));
    const keyId = header['kid'], subject = claims['sub'], expiration = claims['exp'];
    if (header['alg'] !== 'RS256' || typeof keyId !== 'string' || !keyId || typeof subject !== 'string' || !subject ||
        typeof expiration !== 'number' || !Number.isSafeInteger(expiration)) { return invalid(); }
    return { keyId, subject, expiration };
}

/** Deliberately narrow candidate: trusted issuer/subject/client and pinned RSA key.
 * No discovery, remote key selection, clock skew, nonce or general JOSE support. */
export function verifyRefreshedOidcIdentity(token: string, policy: OidcIdentityPolicy, nowSeconds: number, allowExpired = false): void {
    if (typeof token !== 'string' || token.length > 8192 || !Number.isSafeInteger(nowSeconds) || nowSeconds < 0 ||
        !policy.issuer || !policy.subject || !policy.clientId || !policy.keyId || policy.publicKey.type !== 'public' ||
        policy.publicKey.asymmetricKeyType !== 'rsa' || (policy.publicKey.asymmetricKeyDetails?.modulusLength ?? 0) < 2048) {
        return invalid();
    }
    bearerAuthorizationHeaders(token);
    const parts = token.split('.');
    if (parts.length !== 3) { return invalid(); }
    const header = object(segment(parts[0]));
    if (header['alg'] !== 'RS256' || header['kid'] !== policy.keyId ||
        Object.keys(header).some(k => !['alg', 'kid', 'typ'].includes(k)) ||
        (header['typ'] !== undefined && header['typ'] !== 'JWT')) { return invalid(); }
    if (!verify('RSA-SHA256', Buffer.from(parts[0] + '.' + parts[1], 'ascii'), policy.publicKey, segment(parts[2]))) {
        return invalid();
    }
    const claims = object(segment(parts[1]));
    const aud = typeof claims['aud'] === 'string' ? [claims['aud']] : claims['aud'];
    if (claims['iss'] !== policy.issuer || claims['sub'] !== policy.subject || !Array.isArray(aud) ||
        aud.length !== 1 || aud[0] !== policy.clientId ||
        (claims['azp'] !== undefined && claims['azp'] !== policy.clientId)) { return invalid(); }
    const exp = claims['exp'], iat = claims['iat'], nbf = claims['nbf'];
    if (typeof exp !== 'number' || typeof iat !== 'number' || !Number.isSafeInteger(exp) || !Number.isSafeInteger(iat) ||
        (!allowExpired && exp <= nowSeconds) || iat < 0 || iat > nowSeconds || exp <= iat ||
        (nbf !== undefined && (typeof nbf !== 'number' || !Number.isSafeInteger(nbf) || nbf < 0 || nbf > nowSeconds))) { return invalid(); }
}

/** In-memory owner. A concurrent caller cannot send a second refresh. Once an
 * attempt begins, an uncertain/invalid response poisons this owner rather than
 * reusing a potentially rotated token. Persistence is a separate obligation. */
export class OidcRotationOwner {
    private state: 'ready' | 'refreshing' | 'unusable' = 'ready';
    private generation = 0;
    private input: OidcRefreshInput;
    private readonly policy: OidcIdentityPolicy;

    public constructor(input: OidcRefreshInput, policy: OidcIdentityPolicy) {
        if (input.clientId !== policy.clientId) { invalid(); }
        prepareOidcRefreshForm(input);
        this.input = Object.freeze({ ...input });
        this.policy = Object.freeze({ ...policy });
    }

    public snapshot(): { state: string; generation: number } {
        return { state: this.state, generation: this.generation };
    }

    public async refresh(budget: HttpOperationBudget,
        send: (input: OidcRefreshInput) => Promise<OidcRefreshResult>, now: () => number): Promise<string> {
        budget.remainingMs();
        if (this.state !== 'ready') { return invalid(); }
        this.state = 'refreshing';
        let result: OidcRefreshResult;
        try {
            result = await send(this.input);
            verifyRefreshedOidcIdentity(result.idToken, this.policy, now());
            // Commit a valid rotation before checking cancellation, so it is never lost.
            const next = Object.freeze({ ...this.input, refreshToken: result.refreshToken ?? this.input.refreshToken });
            prepareOidcRefreshForm(next);
            this.input = next;
            this.generation++;
            this.state = 'ready';
        } catch (error) {
            this.state = 'unusable';
            throw error;
        }
        budget.remainingMs();
        return result.idToken;
    }
}
