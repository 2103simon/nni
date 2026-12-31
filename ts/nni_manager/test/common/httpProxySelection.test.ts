// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { strict as assert } from 'node:assert';
import { describe, it } from 'mocha';

import { selectHttpsProxy } from '../../common/httpProxySelection';

const origin = 'https://api.example.test';
const proxy = 'http://proxy.example.test:8080/';
const other = 'https://other.example.test:8443/';
const env = { HTTPS_PROXY: proxy };
const direct = { kind: 'direct' };
const proxied = { kind: 'proxy', proxyUrl: proxy };

describe('HTTP HTTPS proxy selection', () => {
    it('prefers an explicit proxy over both bypass and environment proxy', () => {
        assert.deepEqual(selectHttpsProxy(origin, other, { ...env, NO_PROXY: '*' }),
            { kind: 'proxy', proxyUrl: other });
    });

    it('supports an explicit direct choice without reading environment rules', () => {
        assert.deepEqual(selectHttpsProxy(origin, null, { HTTPS_PROXY: 'bad', NO_PROXY: 'bad/' }), direct);
    });

    it('uses lowercase variables in preference to uppercase variables', () => {
        assert.deepEqual(selectHttpsProxy(origin, undefined, { ...env, https_proxy: other }),
            { kind: 'proxy', proxyUrl: other });
        assert.deepEqual(selectHttpsProxy(origin, undefined, { ...env, NO_PROXY: '*', no_proxy: '' }), proxied);
        assert.deepEqual(selectHttpsProxy(origin, undefined, { ...env, no_proxy: 'example.test' }), direct);
    });

    it('falls back to the HTTP proxy only when no HTTPS proxy is selected', () => {
        assert.deepEqual(selectHttpsProxy(origin, undefined, { HTTP_PROXY: proxy }), proxied);
        assert.deepEqual(selectHttpsProxy(origin, undefined, { ...env, https_proxy: '', HTTP_PROXY: other }),
            { kind: 'proxy', proxyUrl: other });
        assert.deepEqual(selectHttpsProxy(origin, undefined, { HTTP_PROXY: proxy, http_proxy: '' }), direct);
        assert.deepEqual(selectHttpsProxy(origin, undefined, {}), direct);
    });

    it('matches exact domain and label-boundary suffixes case insensitively', () => {
        for (const host of ['https://example.test', origin, 'https://API.EXAMPLE.TEST.']) {
            assert.deepEqual(selectHttpsProxy(host, undefined, { ...env, NO_PROXY: '.Example.Test.' }), direct);
        }
        assert.deepEqual(selectHttpsProxy('https://notexample.test', undefined,
            { ...env, NO_PROXY: 'example.test' }), proxied);
    });

    it('matches subdomain wildcards but not their apex', () => {
        assert.deepEqual(selectHttpsProxy(origin, undefined, { ...env, NO_PROXY: '*.example.test' }), direct);
        assert.deepEqual(selectHttpsProxy('https://example.test', undefined,
            { ...env, NO_PROXY: '*.example.test' }), proxied);
    });

    it('honors wildcard and port-specific bypass using effective HTTPS port', () => {
        assert.deepEqual(selectHttpsProxy(origin, undefined, { ...env, NO_PROXY: 'unrelated.test, *:443' }), direct);
        assert.deepEqual(selectHttpsProxy(origin, undefined, { ...env, NO_PROXY: 'api.example.test:443' }), direct);
        assert.deepEqual(selectHttpsProxy(origin + ':8443', undefined, { ...env, NO_PROXY: '*:443' }), proxied);
        assert.deepEqual(selectHttpsProxy(origin + ':8443', undefined, { ...env, NO_PROXY: '*:8443' }), direct);
    });

    it('matches IP literals exactly including normalized IPv6 and bracketed ports', () => {
        assert.deepEqual(selectHttpsProxy('https://127.0.0.1', undefined, { ...env, NO_PROXY: '127.0.0.1' }), direct);
        assert.deepEqual(selectHttpsProxy('https://127.0.0.2', undefined, { ...env, NO_PROXY: '127.0.0.1' }), proxied);
        assert.deepEqual(selectHttpsProxy('https://[::1]', undefined, { ...env, NO_PROXY: '[0:0:0:0:0:0:0:1]:443' }), direct);
        assert.deepEqual(selectHttpsProxy('https://[::1]:8443', undefined, { ...env, NO_PROXY: '::1' }), direct);
        assert.deepEqual(selectHttpsProxy('https://[::1]:8443', undefined, { ...env, NO_PROXY: '[::1]:443' }), proxied);
    });

    it('rejects malformed or unsupported bypass rules rather than broadening bypass', () => {
        for (const noProxy of ['127.0.0.0/8', 'bad*host', '*:0', 'host:65536', '[::1]:bad',
            '.127.0.0.1', '*,bad/host', 'https://api.example.test']) {
            assert.throws(() => selectHttpsProxy(origin, undefined, { ...env, NO_PROXY: noProxy }), { code: 'invalid' });
        }
    });

    it('rejects invalid selected proxy without falling back or exposing credentials', () => {
        for (const value of ['socks5://proxy.test', 'http://secret:secret@proxy.test/path',
            'http://proxy.test:0', 'not-a-url', '']) {
            assert.throws(() => selectHttpsProxy(origin, value, env),
                (error: unknown) => error instanceof Error && (error as { code?: string }).code === 'invalid' &&
                    !error.message.includes('secret') && error.cause === undefined);
        }
        assert.throws(() => selectHttpsProxy(origin, undefined,
            { HTTPS_PROXY: 'socks5://proxy.test', HTTP_PROXY: proxy }), { code: 'invalid' });
    });

    it('retains the selected proxy credential URL only for the transport consumer', () => {
        const value = 'http://fixture:synthetic-secret@proxy.example.test:8080/';
        const route = selectHttpsProxy(origin, value, {});
        assert.deepEqual(route, { kind: 'proxy', proxyUrl: value });
        assert.equal(Object.isFrozen(route), true);
    });


    it('rejects every ASCII control character and backslash before URL normalization', () => {
        for (const character of [...Array.from({ length: 32 }, (_, code) => String.fromCharCode(code)),
            String.fromCharCode(127), '\\', ' ', '\u00a0']) {
            const invalidOrigin = 'https://api.example.test/' + character;
            const invalidProxy = 'http://proxy.example.test/' + character;
            assert.throws(() => selectHttpsProxy(invalidOrigin, null, env), { code: 'invalid' });
            assert.throws(() => selectHttpsProxy(origin, invalidProxy, env), { code: 'invalid' });
            assert.throws(() => selectHttpsProxy(origin, undefined, { HTTPS_PROXY: invalidProxy, HTTP_PROXY: proxy }),
                { code: 'invalid' });
        }
    });

    it('rejects non-HTTPS and non-origin destinations before any route selection', () => {
        for (const value of ['http://api.example.test', 'https://user:secret@api.example.test',
            origin + '/path', origin + '?secret=1', origin + '#fragment']) {
            assert.throws(() => selectHttpsProxy(value, null, env), { code: 'invalid' });
        }
    });
});
