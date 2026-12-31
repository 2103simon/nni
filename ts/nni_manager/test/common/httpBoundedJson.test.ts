// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { strict as assert } from 'node:assert';
import { Buffer } from 'node:buffer';
import { describe, it } from 'mocha';

import { BoundedJsonBody, HttpBodyError, decodedJsonLimits } from '../../common/httpBoundedJson';

describe('HTTP bounded JSON body', () => {
    it('records the approved provisional per-message decoded byte limits', () => {
        assert.deepEqual(decodedJsonLimits, {
            kubernetesRequest: 8 * 1024 * 1024,
            kubernetesResponse: 32 * 1024 * 1024,
            oidcResponse: 1024 * 1024
        });
        assert.ok(Object.isFrozen(decodedJsonLimits));
    });

    it('accepts a complete body at the exact byte limit', () => {
        const body = new BoundedJsonBody(7);
        body.append(Buffer.from('{"a":1}'));
        assert.deepEqual(body.finishJson(), { a: 1 });
        assert.throws(() => body.finishJson(), { code: 'closed' });
    });

    it('rejects a single over-limit chunk before accepting it', () => {
        const body = new BoundedJsonBody(6);
        assert.throws(() => body.append(Buffer.from('{"a":1}')), { code: 'body-limit' });
        assert.throws(() => body.finishJson(), { code: 'closed' });
    });

    it('enforces the aggregate limit across separate chunks', () => {
        const body = new BoundedJsonBody(7);
        body.append(Buffer.from('{"a":'));
        body.append(Buffer.from('1'));
        assert.throws(() => body.append(Buffer.from('} ')), { code: 'body-limit' });
        assert.throws(() => body.append(Buffer.from('}')), { code: 'closed' });
    });

    it('preserves multibyte UTF-8 characters across byte boundaries', () => {
        const bytes = Buffer.from('{"a":"\u20ac\ud83d\ude00"}');
        const body = new BoundedJsonBody(bytes.length);
        for (const byte of bytes) {
            body.append(Uint8Array.of(byte));
        }
        assert.deepEqual(body.finishJson(), { a: '\u20ac\ud83d\ude00' });
    });

    it('rejects invalid UTF-8 instead of silently substituting characters', () => {
        const body = new BoundedJsonBody(4);
        body.append(Uint8Array.of(0x22, 0xc3, 0x28, 0x22));
        assert.throws(() => body.finishJson(), { code: 'invalid-utf8' });
        assert.throws(() => body.finishJson(), { code: 'closed' });
    });

    it('rejects a truncated UTF-8 sequence at the end of the body', () => {
        const body = new BoundedJsonBody(3);
        body.append(Uint8Array.of(0x22, 0xf0, 0x9f));
        assert.throws(() => body.finishJson(), { code: 'invalid-utf8' });
    });

    it('rejects malformed JSON without retaining the raw body or parse error', () => {
        const body = new BoundedJsonBody(32);
        body.append(Buffer.from('synthetic-secret'));
        assert.throws(() => body.finishJson(), (error: unknown) =>
            error instanceof HttpBodyError && error.code === 'invalid-json' &&
            !error.message.includes('synthetic-secret') && error.cause === undefined);
        assert.throws(() => body.finishJson(), { code: 'closed' });
    });

    it('distinguishes empty invalid JSON from a valid JSON null', () => {
        const empty = new BoundedJsonBody(4);
        assert.throws(() => empty.finishJson(), { code: 'invalid-json' });
        const body = new BoundedJsonBody(4);
        body.append(Buffer.from('null'));
        assert.equal(body.finishJson(), null);
    });

    it('copies incoming bytes and ignores empty chunks', () => {
        const bytes = Buffer.from('[1]');
        const body = new BoundedJsonBody(3);
        body.append(bytes);
        body.append(new Uint8Array());
        bytes.fill(0);
        assert.deepEqual(body.finishJson(), [1]);
    });

    it('disposes idempotently without allowing subsequent use', () => {
        const body = new BoundedJsonBody(8);
        body.append(Buffer.from('1'));
        body.dispose();
        body.dispose();
        assert.throws(() => body.append(Buffer.from('2')), { code: 'closed' });
        assert.throws(() => body.finishJson(), { code: 'closed' });
    });

    it('rejects invalid limits and non-byte inputs', () => {
        for (const limit of [0, -1, 0.5, NaN, Infinity, decodedJsonLimits.kubernetesResponse + 1]) {
            assert.throws(() => new BoundedJsonBody(limit), { code: 'invalid' });
        }
        const body = new BoundedJsonBody(4);
        assert.throws(() => body.append('null' as unknown as Uint8Array), { code: 'invalid' });
        assert.throws(() => body.finishJson(), { code: 'closed' });
    });
});
