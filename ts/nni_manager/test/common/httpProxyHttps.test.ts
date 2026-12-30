// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { strict as assert } from 'node:assert';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { createServer as createHttpServer, IncomingMessage, ServerResponse } from 'node:http';
import { createServer as createHttpsServer } from 'node:https';
import { AddressInfo, connect, createServer as createTcpServer, Socket } from 'node:net';
import { tmpdir } from 'node:os';
import { performance } from 'node:perf_hooks';
import { join } from 'node:path';
import { Duplex } from 'node:stream';
import { TLSSocket } from 'node:tls';
import { describe, it } from 'mocha';

import { BoundedJsonBody } from '../../common/httpBoundedJson';
import { HttpOperationBudget } from '../../common/httpOperationBudget';
import { ownedJsonExchangeGet, ownedPhasedKubernetesApiProxyJsonGet, ownedPhasedProxyJsonGet } from '../../common/httpOwnedJsonGet';
import { TransportResourceGate } from '../../common/httpResourceGate';
import { createKubernetesApiProxyHttpsFactory, createProxyHttpsExchange, proxyHttpsSocketSnapshot, ProxyHttpsTrust } from '../../common/httpProxyHttps';

const authorization = 'Basic ' + Buffer.from('fixture:synthetic-secret').toString('base64');

interface Fixture {
    origin: string;
    proxy: string;
    targetCa: string;
    proxyCa: string;
    connectHeaders: () => (string | undefined)[];
    targets: () => (string | undefined)[];
    clientCertificate?: string;
    clientKey?: string;
    otherCertificate?: string;
    otherKey?: string;
    targetIdentities: () => string[];
    proxyIdentities: () => string[];
}

async function fixture(
    secureProxy: boolean, rejectConnect: boolean, wrongTargetName: boolean,
    test: (fixture: Fixture) => Promise<void>,
    bodyMode: 'normal' | 'oversized' | 'stall' | 'encoding' | 'headers' = 'normal',
    onConnect?: () => void,
    mutual = false,
    onTarget?: (response: ServerResponse, count: number) => void,
    tunnelTiming?: { connectDelay: number; tlsDelay: number; sent: () => void; hello: () => void }
): Promise<void> {
    const dir = mkdtempSync(join(tmpdir(), 'nni-proxy-connect-'));
    const sockets = new Set<Duplex>();
    function track(socket: Duplex): void {
        sockets.add(socket);
        socket.on('error', () => {});
        socket.once('close', () => sockets.delete(socket));
    }
    try {
        function pair(name: string, san: string): { cert: string; key: string } {
            const key = join(dir, name + '.key.pem');
            const cert = join(dir, name + '.cert.pem');
            execFileSync('/usr/bin/openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes',
                '-days', '2', '-subj', '/CN=' + name, '-addext', 'subjectAltName=' + san,
                '-keyout', key, '-out', cert], { timeout: 10000, stdio: 'pipe' });
            return { cert: readFileSync(cert, 'utf8'), key: readFileSync(key, 'utf8') };
        }
        const targetPair = pair('target', wrongTargetName ? 'DNS:localhost' : 'IP:127.0.0.1');
        const proxyPair = pair('proxy', 'DNS:localhost');
        const clientPair = mutual ? pair('fixture-client', 'DNS:fixture-client') : undefined;
        const otherPair = mutual ? pair('other-client', 'DNS:other-client') : undefined;
        const targetIdentities: string[] = [];
        const proxyIdentities: string[] = [];
        const targetHeaders: (string | undefined)[] = [];
        const proxyHeaders: (string | undefined)[] = [];
        const target = createHttpsServer({
            ...targetPair, requestCert: mutual, rejectUnauthorized: true, ca: clientPair?.cert
        }, (req, res) => {
            if (mutual) {
                const socket = req.socket as TLSSocket;
                assert.equal(socket.authorized, true);
                targetIdentities.push(String(socket.getPeerCertificate().subject.CN));
            }
            targetHeaders.push(req.headers['proxy-authorization']);
            assert.equal(req.method, 'GET');
            assert.equal(req.url, '/resource');
            if (onTarget !== undefined) {
                onTarget(res, targetHeaders.length);
                return;
            }
            if (bodyMode === 'headers') {
                return; // Hold final destination headers until cancellation.
            }
            if (bodyMode === 'stall') {
                res.write('{"ok":');
            } else if (bodyMode === 'oversized') {
                res.end(JSON.stringify({ value: 'x'.repeat(64) }));
            } else if (bodyMode === 'encoding') {
                res.setHeader('content-encoding', 'gzip');
                res.end('not-decoded');
            } else {
                res.end('{"ok":true}');
            }
        });
        target.on('connection', (socket: Socket) => track(socket));
        await new Promise<void>(resolve => target.listen(0, '127.0.0.1', resolve));
        const port = (target.address() as AddressInfo).port;
        const proxy = secureProxy ? createHttpsServer({
            ...proxyPair, requestCert: mutual, rejectUnauthorized: false, ca: clientPair?.cert
        }) : createHttpServer();
        if (secureProxy && mutual) {
            proxy.on('secureConnection', (socket: TLSSocket) => {
                proxyIdentities.push(socket.getPeerCertificate().subject?.CN ?
                    String(socket.getPeerCertificate().subject.CN) : '');
            });
        }
        proxy.on('connection', (socket: Socket) => track(socket));
        proxy.on('connect', (req: IncomingMessage, downstream: Duplex, head: Buffer) => {
            track(downstream);
            proxyHeaders.push(req.headers['proxy-authorization']);
            if (onConnect !== undefined) {
                onConnect();
                return;
            }
            if (rejectConnect || req.url !== '127.0.0.1:' + port || req.headers['proxy-authorization'] !== authorization) {
                downstream.end('HTTP/1.1 407 Proxy Authentication Required\r\nContent-Length: 0\r\nConnection: close\r\n\r\n');
                return;
            }
            const upstream = connect(port, '127.0.0.1');
            track(upstream);
            upstream.once('connect', () => {
                const establish = (): void => {
                    if (downstream.destroyed || upstream.destroyed) {
                        return;
                    }
                    downstream.write('HTTP/1.1 200 Connection Established\r\n\r\n');
                    if (head.length) {
                        upstream.write(head);
                    }
                    if (tunnelTiming) {
                        tunnelTiming.sent();
                        downstream.once('data', chunk => {
                            assert.equal(chunk[0], 22);
                            tunnelTiming.hello();
                        });
                        const timer = setTimeout(() => {
                            if (!downstream.destroyed && !upstream.destroyed) {
                                upstream.pipe(downstream);
                            }
                        }, tunnelTiming.tlsDelay);
                        downstream.once('close', () => clearTimeout(timer));
                        upstream.once('close', () => clearTimeout(timer));
                    } else {
                        upstream.pipe(downstream);
                    }
                    downstream.pipe(upstream);
                };
                if (tunnelTiming) {
                    const timer = setTimeout(establish, tunnelTiming.connectDelay);
                    downstream.once('close', () => clearTimeout(timer));
                    upstream.once('close', () => clearTimeout(timer));
                } else {
                    establish();
                }
            });
            downstream.once('close', () => upstream.destroy());
            upstream.once('close', () => downstream.destroy());
        });
        try {
            await new Promise<void>(resolve => proxy.listen(0, '127.0.0.1', resolve));
            const proxyPort = (proxy.address() as AddressInfo).port;
            await test({
                origin: 'https://127.0.0.1:' + port,
                proxy: (secureProxy ? 'https://fixture:synthetic-secret@localhost:' :
                    'http://fixture:synthetic-secret@127.0.0.1:') + proxyPort,
                targetCa: targetPair.cert, proxyCa: proxyPair.cert,
                connectHeaders: () => [...proxyHeaders], targets: () => [...targetHeaders],
                clientCertificate: clientPair?.cert, clientKey: clientPair?.key,
                otherCertificate: otherPair?.cert, otherKey: otherPair?.key,
                targetIdentities: () => [...targetIdentities], proxyIdentities: () => [...proxyIdentities]
            });
        } finally {
            for (const socket of sockets) {
                socket.destroy();
            }
            await Promise.all([
                new Promise<void>(resolve => proxy.close(() => resolve())),
                new Promise<void>(resolve => target.close(() => resolve()))
            ]);
        }
    } finally {
        rmSync(dir, { recursive: true, force: true });
    }
}

async function attempt(f: Fixture, trust: ProxyHttpsTrust, success: boolean): Promise<void> {
    const budget = new HttpOperationBudget(2000);
    const exchange = createProxyHttpsExchange(f.origin, f.proxy, trust, budget);
    const body = new BoundedJsonBody(32);
    try {
        if (success) {
            const response = await exchange.get('/resource');
            assert.equal(response.statusCode, 200);
            for await (const chunk of response.body) {
                body.append(chunk as Uint8Array);
            }
            assert.deepEqual(body.finishJson(), { ok: true });
            await assert.rejects(exchange.get('/resource'), { code: 'invalid' });
            await exchange.close();
        } else {
            await assert.rejects(exchange.get('/resource'));
        }
    } finally {
        body.dispose();
        budget.close();
        await exchange.destroy();
    }
}

describe('HTTP verified proxy CONNECT', () => {
    it('tunnels through an HTTP proxy with credentials only on CONNECT', async () => {
        await fixture(false, false, false, async f => {
            await attempt(f, { targetCa: f.targetCa }, true);
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), [undefined]);
        });
    });

    it('verifies independent HTTPS proxy and target certificates', async () => {
        await fixture(true, false, false, async f => {
            await attempt(f, { targetCa: f.targetCa, proxyCa: f.proxyCa }, true);
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), [undefined]);
        });
    });

    it('rejects an untrusted HTTPS proxy before CONNECT or target dispatch', async () => {
        await fixture(true, false, false, async f => {
            await attempt(f, { targetCa: f.targetCa, proxyCa: f.targetCa }, false);
            assert.deepEqual(f.connectHeaders(), []);
            assert.deepEqual(f.targets(), []);
        });
    });

    it('rejects an untrusted target despite a verified HTTPS proxy', async () => {
        await fixture(true, false, false, async f => {
            await attempt(f, { targetCa: f.proxyCa, proxyCa: f.proxyCa }, false);
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), []);
        });
    });

    it('rejects a trusted target certificate with the wrong identity', async () => {
        await fixture(false, false, true, async f => {
            await attempt(f, { targetCa: f.targetCa }, false);
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), []);
        });
    });

    it('does not fall back to direct dispatch after a CONNECT rejection', async () => {
        await fixture(false, true, false, async f => {
            await attempt(f, { targetCa: f.targetCa }, false);
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), []);
        });
    });

    it('rejects invalid destination and proxy trust before construction', () => {
        const budget = new HttpOperationBudget(1000);
        try {
            assert.throws(() => createProxyHttpsExchange('http://localhost', 'http://localhost:8080', {}, budget),
                { code: 'invalid' });
            assert.throws(() => createProxyHttpsExchange('https://localhost', 'socks5://localhost:8080', {}, budget),
                { code: 'invalid' });
            assert.throws(() => createProxyHttpsExchange('https://localhost', 'http://localhost:8080',
                { proxyCa: 'synthetic-secret' }, budget), { code: 'invalid' });
            assert.throws(() => createProxyHttpsExchange('https://localhost', 'https://localhost:8080',
                { targetCa: '' }, budget), { code: 'invalid' });
        } finally {
            budget.close();
        }
    });
});

function resources(): TransportResourceGate {
    return new TransportResourceGate({ exchanges: 1, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });
}

function empty(gate: TransportResourceGate): void {
    assert.equal(gate.snapshot().reserved.exchanges, 0);
    assert.equal(gate.snapshot().reserved.kubeResponseBytes, 0);
    assert.equal(gate.snapshot().waiting, 0);
}

describe('HTTP owned proxy JSON GET', () => {
    it('holds the reservation through actual HTTPS proxy exchange cleanup', async () => {
        await fixture(true, false, false, async f => {
            const gate = resources();
            const budget = new HttpOperationBudget(2000);
            let closeCount = 0;
            try {
                const result = await ownedJsonExchangeGet(gate, budget, () => {
                    assert.equal(gate.snapshot().reserved.exchanges, 1);
                    assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);
                    const exchange = createProxyHttpsExchange(f.origin, f.proxy,
                        { targetCa: f.targetCa, proxyCa: f.proxyCa }, budget);
                    return {
                        get: exchange.get,
                        destroy: exchange.destroy,
                        close: async (): Promise<void> => {
                            assert.equal(gate.snapshot().reserved.exchanges, 1);
                            await exchange.close();
                            assert.equal(gate.snapshot().reserved.exchanges, 1);
                            closeCount++;
                        }
                    };
                }, '/resource', 32, 1000);
                assert.deepEqual(result, { statusCode: 200, value: { ok: true } });
                assert.equal(closeCount, 1);
                assert.deepEqual(f.connectHeaders(), [authorization]);
                assert.deepEqual(f.targets(), [undefined]);
                empty(gate);
            } finally {
                budget.close();
            }
        });
    });

    it('sanitizes CONNECT rejection and releases the reservation without fallback', async () => {
        await fixture(false, true, false, async f => {
            const gate = resources();
            const budget = new HttpOperationBudget(2000);
            try {
                await assert.rejects(ownedJsonExchangeGet(gate, budget,
                    () => createProxyHttpsExchange(f.origin, f.proxy, { targetCa: f.targetCa }, budget),
                    '/resource', 32, 1000), { primary: 'operation-failed', failedOwners: 0 });
                assert.deepEqual(f.connectHeaders(), [authorization]);
                assert.deepEqual(f.targets(), []);
                empty(gate);
            } finally {
                budget.close();
            }
        });
    });

    it('bounds actual tunneled response bytes and destroys the exchange', async () => {
        await fixture(false, false, false, async f => {
            const gate = resources();
            const budget = new HttpOperationBudget(2000);
            try {
                await assert.rejects(ownedJsonExchangeGet(gate, budget,
                    () => createProxyHttpsExchange(f.origin, f.proxy, { targetCa: f.targetCa }, budget),
                    '/resource', 32, 1000), { primary: 'body-limit', failedOwners: 0 });
                assert.deepEqual(f.targets(), [undefined]);
                empty(gate);
            } finally {
                budget.close();
            }
        }, 'oversized');
    });

    it('disposes an unsupported encoding before tunneled response handoff', async () => {
        await fixture(false, false, false, async f => {
            const gate = resources();
            const budget = new HttpOperationBudget(2000);
            try {
                await assert.rejects(ownedJsonExchangeGet(gate, budget,
                    () => createProxyHttpsExchange(f.origin, f.proxy, { targetCa: f.targetCa }, budget),
                    '/resource', 32, 1000), { primary: 'operation-failed', failedOwners: 0 });
                assert.deepEqual(f.targets(), [undefined]);
                empty(gate);
            } finally {
                budget.close();
            }
        }, 'encoding');
    });

    it('cancels while CONNECT is waiting for its response without leaking a permit', async () => {
        const caller = new AbortController();
        await fixture(false, false, false, async f => {
            const gate = resources();
            const budget = new HttpOperationBudget(2000, undefined, caller.signal);
            try {
                await assert.rejects(ownedJsonExchangeGet(gate, budget,
                    () => createProxyHttpsExchange(f.origin, f.proxy, { targetCa: f.targetCa }, budget),
                    '/resource', 32, 1000), { primary: 'cancelled', failedOwners: 0 });
                assert.deepEqual(f.connectHeaders(), [authorization]);
                assert.deepEqual(f.targets(), []);
                empty(gate);
            } finally {
                budget.close();
            }
        }, 'normal', () => caller.abort('synthetic-secret'));
    });

    it('aborts an unfinished tunneled body at the operation deadline', async () => {
        await fixture(false, false, false, async f => {
            const gate = resources();
            const budget = new HttpOperationBudget(750);
            try {
                await assert.rejects(ownedJsonExchangeGet(gate, budget,
                    () => createProxyHttpsExchange(f.origin, f.proxy, { targetCa: f.targetCa }, budget),
                    '/resource', 32, 1000), { primary: 'deadline', failedOwners: 0 });
                assert.deepEqual(f.targets(), [undefined]);
                empty(gate);
            } finally {
                budget.close();
            }
        }, 'stall');
    });

    it('cancels a queued proxy exchange before factory construction', async () => {
        const gate = resources();
        const hold = await gate.acquire({ exchanges: 1 });
        const caller = new AbortController();
        const budget = new HttpOperationBudget(2000, undefined, caller.signal);
        let created = 0;
        try {
            const waiting = assert.rejects(ownedJsonExchangeGet(gate, budget, () => {
                created++;
                throw new Error('unexpected factory');
            }, '/resource', 32, 1000), { primary: 'cancelled', failedOwners: 0 });
            assert.equal(gate.snapshot().waiting, 1);
            caller.abort();
            await waiting;
            assert.equal(created, 0);
            assert.equal(gate.snapshot().reserved.exchanges, 1);
        } finally {
            hold.release();
            budget.close();
        }
        empty(gate);
    });
});

async function mutualAttempt(f: Fixture, trust: ProxyHttpsTrust, success: boolean): Promise<void> {
    const gate = resources();
    const budget = new HttpOperationBudget(2000);
    try {
        const pending = ownedJsonExchangeGet(gate, budget,
            () => createProxyHttpsExchange(f.origin, f.proxy, trust, budget), '/resource', 32, 1000);
        if (success) {
            assert.deepEqual(await pending, { statusCode: 200, value: { ok: true } });
        } else {
            await assert.rejects(pending, { primary: 'operation-failed', failedOwners: 0 });
        }
        empty(gate);
    } finally {
        budget.close();
    }
}

describe('HTTP destination mutual TLS through CONNECT', () => {
    it('authenticates the destination through HTTP CONNECT with the paired client certificate', async () => {
        await fixture(false, false, false, async f => {
            await mutualAttempt(f, {
                targetCa: f.targetCa, targetClientCertificate: f.clientCertificate, targetClientKey: f.clientKey
            }, true);
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), [undefined]);
            assert.deepEqual(f.targetIdentities(), ['fixture-client']);
        }, 'normal', undefined, true);
    });

    it('confines the destination client certificate to destination TLS even if the HTTPS proxy requests one', async () => {
        await fixture(true, false, false, async f => {
            await mutualAttempt(f, {
                targetCa: f.targetCa, proxyCa: f.proxyCa,
                targetClientCertificate: f.clientCertificate, targetClientKey: f.clientKey
            }, true);
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), [undefined]);
            assert.deepEqual(f.targetIdentities(), ['fixture-client']);
            assert.deepEqual(f.proxyIdentities(), ['']);
        }, 'normal', undefined, true);
    });

    it('rejects a missing destination client certificate without HTTP dispatch', async () => {
        await fixture(false, false, false, async f => {
            await mutualAttempt(f, { targetCa: f.targetCa }, false);
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), []);
        }, 'normal', undefined, true);
    });

    it('rejects an untrusted destination client certificate without HTTP dispatch', async () => {
        await fixture(false, false, false, async f => {
            await mutualAttempt(f, {
                targetCa: f.targetCa, targetClientCertificate: f.otherCertificate, targetClientKey: f.otherKey
            }, false);
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), []);
        }, 'normal', undefined, true);
    });

    it('does not waive destination trust when valid client credentials are supplied', async () => {
        await fixture(true, false, false, async f => {
            await mutualAttempt(f, {
                targetCa: f.proxyCa, proxyCa: f.proxyCa,
                targetClientCertificate: f.clientCertificate, targetClientKey: f.clientKey
            }, false);
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), []);
            assert.deepEqual(f.proxyIdentities(), ['']);
        }, 'normal', undefined, true);
    });

    it('rejects mismatched and malformed client credential pairs before proxy construction', async () => {
        await fixture(false, false, false, async f => {
            const budget = new HttpOperationBudget(2000);
            try {
                for (const trust of [
                    { targetClientCertificate: f.clientCertificate, targetClientKey: f.otherKey },
                    { targetClientCertificate: 'synthetic-secret' },
                    { targetClientKey: 'synthetic-secret' },
                    { targetClientCertificate: 'synthetic-secret', targetClientKey: 'synthetic-secret' },
                    { targetClientCertificate: '', targetClientKey: '' }
                ]) {
                    assert.throws(() => createProxyHttpsExchange(f.origin, f.proxy, trust, budget),
                        (error: unknown) => error instanceof Error && (error as { code?: string }).code === 'invalid' &&
                            !error.message.includes('synthetic-secret') && error.cause === undefined);
                }
                assert.deepEqual(f.connectHeaders(), []);
                assert.deepEqual(f.targets(), []);
            } finally {
                budget.close();
            }
        }, 'normal', undefined, true);
    });
});

async function scopedAttempt(
    factory: ReturnType<typeof createKubernetesApiProxyHttpsFactory>, success: boolean
): Promise<void> {
    const gate = resources();
    const budget = new HttpOperationBudget(2000);
    try {
        const pending = ownedJsonExchangeGet(gate, budget, () => factory(budget), '/resource', 32, 1000);
        if (success) {
            assert.deepEqual(await pending, { statusCode: 200, value: { ok: true } });
        } else {
            await assert.rejects(pending, { primary: 'operation-failed', failedOwners: 0 });
        }
        empty(gate);
    } finally {
        budget.close();
    }
}

describe('HTTP scoped Kubernetes API TLS through CONNECT', () => {
    it('requires verified destination TLS by default', async () => {
        await fixture(true, false, false, async f => {
            const warnings: string[] = [];
            const trust = { targetCa: f.targetCa, proxyCa: f.proxyCa };
            const factory = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, trust, undefined, m => warnings.push(m));
            await scopedAttempt(factory, true);
            const rejected = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, { ...trust, targetCa: f.proxyCa }, false,
                m => warnings.push(m));
            await scopedAttempt(rejected, false);
            assert.deepEqual(warnings, []);
            assert.deepEqual(f.connectHeaders(), [authorization, authorization]);
            assert.deepEqual(f.targets(), [undefined]);
        });
    });

    it('allows an explicit wrong-identity target exception only for its bound factory', async () => {
        await fixture(true, false, true, async f => {
            const warnings: string[] = [];
            const trust = { targetCa: f.targetCa, proxyCa: f.proxyCa };
            const factory = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, trust, true, m => warnings.push(m));
            await scopedAttempt(factory, true);
            await scopedAttempt(factory, true);
            await mutualAttempt(f, trust, false);
            assert.deepEqual(warnings, ['Kubernetes API TLS certificate verification explicitly disabled']);
            assert.deepEqual(f.connectHeaders(), [authorization, authorization, authorization]);
            assert.deepEqual(f.targets(), [undefined, undefined]);
        });
    });

    it('does not waive HTTPS proxy trust or fall back to the destination', async () => {
        await fixture(true, false, false, async f => {
            const factory = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy,
                { targetCa: f.targetCa, proxyCa: f.targetCa }, true, () => {});
            await scopedAttempt(factory, false);
            assert.deepEqual(f.connectHeaders(), []);
            assert.deepEqual(f.targets(), []);
        });
    });

    it('preserves destination mutual TLS and withholds its credentials from the proxy', async () => {
        await fixture(true, false, false, async f => {
            const factory = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, {
                targetCa: f.proxyCa, proxyCa: f.proxyCa,
                targetClientCertificate: f.clientCertificate, targetClientKey: f.clientKey
            }, true, () => {});
            await scopedAttempt(factory, true);
            assert.deepEqual(f.targetIdentities(), ['fixture-client']);
            assert.deepEqual(f.proxyIdentities(), ['']);
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), [undefined]);
        }, 'normal', undefined, true);
    });

    it('snapshots trust and keeps independent verified factories isolated', async () => {
        await fixture(true, false, false, async f => {
            const trust = { targetCa: f.proxyCa, proxyCa: f.proxyCa };
            const exception = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, trust, true, () => {});
            const verified = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, trust, false, () => {});
            trust.proxyCa = f.targetCa;
            await scopedAttempt(exception, true);
            await scopedAttempt(verified, false);
            assert.deepEqual(f.connectHeaders(), [authorization, authorization]);
            assert.deepEqual(f.targets(), [undefined]);
        });
    });

    it('rejects nonboolean opt-in and invalid configuration before warning', async () => {
        await fixture(false, false, false, async f => {
            const warnings: string[] = [];
            for (const [origin, proxy, skip] of [
                [f.origin, f.proxy, 'true' as unknown as boolean],
                [f.origin + '/resource', f.proxy, true],
                [f.origin, 'ftp://localhost:21', true]
            ] as const) {
                assert.throws(() => createKubernetesApiProxyHttpsFactory(origin, proxy, {}, skip, m => warnings.push(m)),
                    { code: 'invalid' });
            }
            assert.deepEqual(warnings, []);
            assert.deepEqual(f.connectHeaders(), []);
            assert.deepEqual(f.targets(), []);
        });
    });

    it('cancels a waiting CONNECT and releases ownership without direct fallback', async () => {
        const caller = new AbortController();
        await fixture(false, false, false, async f => {
            const gate = resources();
            const budget = new HttpOperationBudget(2000, undefined, caller.signal);
            const factory = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, {}, true, () => {});
            try {
                await assert.rejects(ownedJsonExchangeGet(gate, budget, () => factory(budget), '/resource', 32, 1000),
                    { primary: 'cancelled', failedOwners: 0 });
                assert.deepEqual(f.connectHeaders(), [authorization]);
                assert.deepEqual(f.targets(), []);
                empty(gate);
            } finally {
                budget.close();
            }
        }, 'normal', () => caller.abort('synthetic-secret'));
    });
});

async function productionSuccess(secureProxy: boolean): Promise<void> {
    await fixture(secureProxy, false, false, async f => {
        const gate = resources();
        const budget = new HttpOperationBudget(3000);
        let exchange: ReturnType<typeof createProxyHttpsExchange> | undefined;
        try {
            const result = await ownedJsonExchangeGet(gate, budget, () => {
                exchange = createProxyHttpsExchange(f.origin, f.proxy,
                    { targetCa: f.targetCa, proxyCa: secureProxy ? f.proxyCa : undefined }, budget);
                return {
                    get: exchange.get, destroy: exchange.destroy,
                    close: async (): Promise<void> => {
                        await exchange!.close();
                        assert.equal(gate.snapshot().reserved.exchanges, 1);
                        assert.deepEqual(proxyHttpsSocketSnapshot(exchange!),
                            { constructed: 2, pending: 0, allClosed: true, distinct: true });
                    }
                };
            }, '/resource', 32, 1500);
            assert.deepEqual(result, { statusCode: 200, value: { ok: true } });
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), [undefined]);
            empty(gate);
        } finally {
            budget.close();
            await exchange?.destroy();
        }
    });
}

async function productionStall(stage: 'proxy-tls' | 'http-target' | 'https-target', deadline: boolean): Promise<void> {
    const dir = mkdtempSync(join(tmpdir(), 'nni-owned-connect-prototype-'));
    const sockets = new Set<Duplex>();
    const caller = new AbortController();
    const gate = resources();
    let hello = false;
    let connects = 0;
    let targetCount = 0;
    let proxyCount = 0;
    let proxy: ReturnType<typeof createTcpServer> | undefined;
    let budget: HttpOperationBudget | undefined;
    let exchange: ReturnType<typeof createProxyHttpsExchange> | undefined;
    const track = (socket: Duplex): void => {
        sockets.add(socket);
        socket.on('error', () => {});
        socket.once('close', () => sockets.delete(socket));
    };
    const stall = (socket: Socket): void => {
        socket.on('data', chunk => {
            if (!hello) {
                hello = chunk.length > 0 && chunk[0] === 22;
                assert.ok(hello);
                if (!deadline) {
                    caller.abort('synthetic-secret');
                }
            }
        });
    };
    const target = createTcpServer(socket => {
        targetCount++;
        track(socket);
        stall(socket);
    });
    try {
        await new Promise<void>(resolve => target.listen(0, '127.0.0.1', resolve));
        const port = (target.address() as AddressInfo).port;
        const origin = 'https://127.0.0.1:' + port;
        let proxyCa: string | undefined;
        if (stage === 'proxy-tls') {
            proxy = createTcpServer(stall);
        } else {
            let pair: { cert: string; key: string } | undefined;
            if (stage === 'https-target') {
                const key = join(dir, 'proxy.key.pem');
                const cert = join(dir, 'proxy.cert.pem');
                execFileSync('/usr/bin/openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes',
                    '-days', '2', '-subj', '/CN=proxy', '-addext', 'subjectAltName=IP:127.0.0.1',
                    '-keyout', key, '-out', cert], { timeout: 10000, stdio: 'pipe' });
                pair = { key: readFileSync(key, 'utf8'), cert: readFileSync(cert, 'utf8') };
                proxyCa = pair.cert;
            }
            const server = pair ? createHttpsServer(pair) : createHttpServer();
            server.on('connect', (req: IncomingMessage, downstream: Duplex, head: Buffer) => {
                connects++;
                assert.equal(req.url, new URL(origin).host);
                assert.equal(req.headers['proxy-authorization'], authorization);
                assert.equal(head.length, 0);
                track(downstream);
                const upstream = connect(port, '127.0.0.1');
                track(upstream);
                upstream.once('connect', () => {
                    downstream.write('HTTP/1.1 200 Connection Established\r\n\r\n');
                    downstream.pipe(upstream);
                    upstream.pipe(downstream);
                });
            });
            proxy = server;
        }
        proxy.on('connection', (socket: Socket) => { proxyCount++; track(socket); });
        await new Promise<void>(resolve => proxy!.listen(0, '127.0.0.1', resolve));
        const proxyUrl = (stage === 'http-target' ? 'http:' : 'https:') +
            '//fixture:synthetic-secret@127.0.0.1:' + (proxy.address() as AddressInfo).port;
        const parent = new HttpOperationBudget(deadline ? 1000 : 3000, undefined, caller.signal);
        budget = parent;
        await assert.rejects(ownedJsonExchangeGet(gate, parent, () => {
            exchange = createProxyHttpsExchange(origin, proxyUrl, { proxyCa }, parent);
            return {
                get: exchange.get, close: exchange.close,
                destroy: async (): Promise<void> => {
                    assert.equal(gate.snapshot().reserved.exchanges, 1);
                    await exchange!.destroy();
                    assert.equal(gate.snapshot().reserved.exchanges, 1);
                    assert.deepEqual(proxyHttpsSocketSnapshot(exchange!),
                        { constructed: stage === 'proxy-tls' ? 1 : 2, pending: 0, allClosed: true, distinct: true });
                }
            };
        }, '/resource', 32, 1500), { primary: deadline ? 'deadline' : 'cancelled', failedOwners: 0 });
        assert.ok(hello);
        assert.equal(proxyCount, 1);
        assert.equal(targetCount, stage === 'proxy-tls' ? 0 : 1);
        assert.equal(connects, stage === 'proxy-tls' ? 0 : 1);
        assert.deepEqual(proxyHttpsSocketSnapshot(exchange!),
            { constructed: stage === 'proxy-tls' ? 1 : 2, pending: 0, allClosed: true, distinct: true });
        empty(gate);
    } finally {
        budget?.close();
        await exchange?.destroy();
        for (const socket of sockets) {
            socket.destroy();
        }
        try {
            if (proxy?.listening) {
                await new Promise<void>(resolve => proxy!.close(() => resolve()));
            }
            if (target.listening) {
                await new Promise<void>(resolve => target.close(() => resolve()));
            }
        } finally {
            rmSync(dir, { recursive: true, force: true });
        }
    }
}

describe('HTTP production owned CONNECT', () => {
    it('closes both locally owned sockets on HTTP CONNECT success', async () => { await productionSuccess(false); });
    it('closes both locally owned sockets on verified HTTPS CONNECT success', async () => { await productionSuccess(true); });
    it('closes pending proxy TLS before cancellation releases the lease', async () => { await productionStall('proxy-tls', false); });
    it('closes pending proxy TLS before deadline releases the lease', async () => { await productionStall('proxy-tls', true); });
    it('closes both sockets before HTTP tunnel TLS cancellation releases the lease', async () => { await productionStall('http-target', false); });
    it('closes both sockets before HTTP tunnel TLS deadline releases the lease', async () => { await productionStall('http-target', true); });
    it('closes both sockets before HTTPS tunnel TLS cancellation releases the lease', async () => { await productionStall('https-target', false); });
    it('closes both sockets before HTTPS tunnel TLS deadline releases the lease', async () => { await productionStall('https-target', true); });
});


// Keep this prototype isolated from production until the remaining public
// CONNECT error boundaries have been validated with the actual socket owner.
async function productionConnectBoundary(
    secureProxy: boolean, mode: 'cancel' | 'deadline' | 'reject'
): Promise<void> {
    const gate = resources();
    const caller = new AbortController();
    let received = 0;
    const onConnect = mode === 'reject' ? undefined : (): void => {
        received++;
        if (mode === 'cancel') {
            caller.abort('synthetic-secret');
        }
    };
    await fixture(secureProxy, mode === 'reject', false, async f => {
        const budget = new HttpOperationBudget(mode === 'deadline' ? 1000 : 3000, undefined, caller.signal);
        let exchange: ReturnType<typeof createProxyHttpsExchange> | undefined;
        let destroys = 0;
        const closed = { constructed: 1, pending: 0, allClosed: true, distinct: true };
        try {
            await assert.rejects(ownedJsonExchangeGet(gate, budget, () => {
                exchange = createProxyHttpsExchange(f.origin, f.proxy, {
                    targetCa: f.targetCa, proxyCa: secureProxy ? f.proxyCa : undefined
                }, budget);
                return {
                    get: exchange.get,
                    close: async (): Promise<void> => { assert.fail('unexpected successful cleanup'); },
                    destroy: async (): Promise<void> => {
                        destroys++;
                        assert.equal(gate.snapshot().reserved.exchanges, 1);
                        assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);
                        await exchange!.destroy();
                        assert.deepEqual(proxyHttpsSocketSnapshot(exchange!), closed);
                        assert.equal(gate.snapshot().reserved.exchanges, 1);
                        assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);
                    }
                };
            }, '/resource', 32, 1500), (error: unknown) => {
                assert.ok(error instanceof Error);
                const classified = error as Error & { primary?: string; failedOwners?: number };
                assert.equal(classified.primary, mode === 'cancel' ? 'cancelled' :
                    mode === 'deadline' ? 'deadline' : 'operation-failed');
                assert.equal(classified.failedOwners, 0);
                assert.ok(!error.message.includes('synthetic-secret'));
                assert.equal(error.cause, undefined);
                return true;
            });
            assert.equal(destroys, 1);
            assert.deepEqual(proxyHttpsSocketSnapshot(exchange!), closed);
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), []);
            assert.equal(received, mode === 'reject' ? 0 : 1);
            empty(gate);
        } finally {
            budget.close();
            await exchange?.destroy();
        }
    }, 'normal', onConnect);
}

describe('HTTP production owned CONNECT response boundaries', () => {
    it('closes the HTTP proxy socket after incomplete CONNECT cancellation', async () => {
        await productionConnectBoundary(false, 'cancel');
    });
    it('closes the HTTP proxy socket after incomplete CONNECT deadline', async () => {
        await productionConnectBoundary(false, 'deadline');
    });
    it('closes the verified HTTPS proxy socket after incomplete CONNECT cancellation', async () => {
        await productionConnectBoundary(true, 'cancel');
    });
    it('closes the verified HTTPS proxy socket after incomplete CONNECT deadline', async () => {
        await productionConnectBoundary(true, 'deadline');
    });
    it('closes the HTTP proxy socket after CONNECT rejection without fallback', async () => {
        await productionConnectBoundary(false, 'reject');
    });
    it('closes the verified HTTPS proxy socket after CONNECT rejection without fallback', async () => {
        await productionConnectBoundary(true, 'reject');
    });
});


describe('HTTP production owned CONNECT authentication boundaries', () => {
    it('decodes percent-encoded credentials only for CONNECT', async () => {
        await fixture(false, false, false, async f => {
            const gate = resources();
            const budget = new HttpOperationBudget(3000);
            try {
                const proxy = f.proxy.replace('fixture:synthetic-secret', '%66ixture:synthetic%2Dsecret');
                assert.deepEqual(await ownedJsonExchangeGet(gate, budget, () =>
                    createProxyHttpsExchange(f.origin, proxy, { targetCa: f.targetCa }, budget),
                    '/resource', 32, 1500), { statusCode: 200, value: { ok: true } });
                assert.deepEqual(f.connectHeaders(), [authorization]);
                assert.deepEqual(f.targets(), [undefined]);
                empty(gate);
            } finally { budget.close(); }
        });
    });

    it('does not send proxy authorization when no username is configured', async () => {
        await fixture(false, false, false, async f => {
            const gate = resources();
            const budget = new HttpOperationBudget(3000);
            try {
                const proxy = new URL(f.proxy).origin;
                await assert.rejects(ownedJsonExchangeGet(gate, budget, () =>
                    createProxyHttpsExchange(f.origin, proxy, { targetCa: f.targetCa }, budget),
                    '/resource', 32, 1500), { primary: 'operation-failed', failedOwners: 0 });
                assert.deepEqual(f.connectHeaders(), [undefined]);
                assert.deepEqual(f.targets(), []);
                empty(gate);
            } finally { budget.close(); }
        });
    });

    it('rejects malformed encoded proxy credentials without dispatch or disclosure', async () => {
        await fixture(false, false, false, async f => {
            const gate = resources();
            const budget = new HttpOperationBudget(3000);
            try {
                const proxy = f.proxy.replace('fixture:', '%FF:');
                await assert.rejects(ownedJsonExchangeGet(gate, budget, () =>
                    createProxyHttpsExchange(f.origin, proxy, { targetCa: f.targetCa }, budget),
                    '/resource', 32, 1500), { primary: 'operation-failed', failedOwners: 0 });
                assert.deepEqual(f.connectHeaders(), []);
                assert.deepEqual(f.targets(), []);
                empty(gate);
            } finally { budget.close(); }
        });
    });
});

async function phasedProxyStall(stage: 'proxy-tls' | 'http-target' | 'https-target'): Promise<void> {
    const dir = mkdtempSync(join(tmpdir(), 'nni-owned-connect-prototype-'));
    const sockets = new Set<Duplex>();
    const gate = resources();
    let hello = false;
    let connects = 0;
    let targetCount = 0;
    let proxyCount = 0;
    let proxy: ReturnType<typeof createTcpServer> | undefined;
    let budget: HttpOperationBudget | undefined;
    let exchange: ReturnType<typeof createProxyHttpsExchange> | undefined;
    const track = (socket: Duplex): void => {
        sockets.add(socket);
        socket.on('error', () => {});
        socket.once('close', () => sockets.delete(socket));
    };
    const stall = (socket: Socket): void => {
        socket.on('data', chunk => {
            if (!hello) {
                hello = chunk.length > 0 && chunk[0] === 22;
                assert.ok(hello);
            }
        });
    };
    const target = createTcpServer(socket => {
        targetCount++;
        track(socket);
        stall(socket);
    });
    try {
        await new Promise<void>(resolve => target.listen(0, '127.0.0.1', resolve));
        const port = (target.address() as AddressInfo).port;
        const origin = 'https://127.0.0.1:' + port;
        let proxyCa: string | undefined;
        if (stage === 'proxy-tls') {
            proxy = createTcpServer(stall);
        } else {
            let pair: { cert: string; key: string } | undefined;
            if (stage === 'https-target') {
                const key = join(dir, 'proxy.key.pem');
                const cert = join(dir, 'proxy.cert.pem');
                execFileSync('/usr/bin/openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes',
                    '-days', '2', '-subj', '/CN=proxy', '-addext', 'subjectAltName=IP:127.0.0.1',
                    '-keyout', key, '-out', cert], { timeout: 10000, stdio: 'pipe' });
                pair = { key: readFileSync(key, 'utf8'), cert: readFileSync(cert, 'utf8') };
                proxyCa = pair.cert;
            }
            const server = pair ? createHttpsServer(pair) : createHttpServer();
            server.on('connect', (req: IncomingMessage, downstream: Duplex, head: Buffer) => {
                connects++;
                assert.equal(req.url, new URL(origin).host);
                assert.equal(req.headers['proxy-authorization'], authorization);
                assert.equal(head.length, 0);
                track(downstream);
                const upstream = connect(port, '127.0.0.1');
                track(upstream);
                upstream.once('connect', () => {
                    downstream.write('HTTP/1.1 200 Connection Established\r\n\r\n');
                    downstream.pipe(upstream);
                    upstream.pipe(downstream);
                });
            });
            proxy = server;
        }
        proxy.on('connection', (socket: Socket) => { proxyCount++; track(socket); });
        await new Promise<void>(resolve => proxy!.listen(0, '127.0.0.1', resolve));
        const proxyUrl = (stage === 'http-target' ? 'http:' : 'https:') +
            '//fixture:synthetic-secret@127.0.0.1:' + (proxy.address() as AddressInfo).port;
        const parent = new HttpOperationBudget(3000);
        budget = parent;
        await assert.rejects(ownedPhasedProxyJsonGet(gate, parent, (operation, phase) => {
            exchange = createProxyHttpsExchange(origin, proxyUrl, { proxyCa }, operation, phase);
            return {
                get: exchange.get, close: exchange.close,
                destroy: async (): Promise<void> => {
                    assert.equal(gate.snapshot().reserved.exchanges, 1);
                    await exchange!.destroy();
                    assert.equal(gate.snapshot().reserved.exchanges, 1);
                    assert.deepEqual(proxyHttpsSocketSnapshot(exchange!),
                        { constructed: stage === 'proxy-tls' ? 1 : 2, pending: 0, allClosed: true, distinct: true });
                }
            };
        }, '/resource', 32, 1500, { connect: 600, headers: 1200, bodyIdle: 1200 }),
        { primary: 'connect-timeout', failedOwners: 0 });
        assert.ok(hello);
        assert.equal(proxyCount, 1);
        assert.equal(targetCount, stage === 'proxy-tls' ? 0 : 1);
        assert.equal(connects, stage === 'proxy-tls' ? 0 : 1);
        assert.deepEqual(proxyHttpsSocketSnapshot(exchange!),
            { constructed: stage === 'proxy-tls' ? 1 : 2, pending: 0, allClosed: true, distinct: true });
        empty(gate);
    } finally {
        budget?.close();
        await exchange?.destroy();
        for (const socket of sockets) {
            socket.destroy();
        }
        try {
            if (proxy?.listening) {
                await new Promise<void>(resolve => proxy!.close(() => resolve()));
            }
            if (target.listening) {
                await new Promise<void>(resolve => target.close(() => resolve()));
            }
        } finally {
            rmSync(dir, { recursive: true, force: true });
        }
    }
}



async function phasedProxyFixture(
    secureProxy: boolean, mode: 'success' | 'connect' | 'headers' | 'body' | 'deadline' | 'cancel'
): Promise<void> {
    const caller = new AbortController();
    const gate = resources();
    const pending = mode === 'connect' || mode === 'deadline' || mode === 'cancel';
    let arrived = 0;
    await fixture(secureProxy, false, false, async f => {
        const budget = new HttpOperationBudget(mode === 'deadline' ? 500 : 3000, undefined, caller.signal);
        let exchange: ReturnType<typeof createProxyHttpsExchange> | undefined;
        const expected = { constructed: pending ? 1 : 2, pending: 0, allClosed: true, distinct: true };
        let finished = 0;
        try {
            const work = ownedPhasedProxyJsonGet(gate, budget, (parent, phase) => {
                assert.equal(gate.snapshot().reserved.exchanges, 1);
                exchange = createProxyHttpsExchange(f.origin, f.proxy, {
                    targetCa: f.targetCa, proxyCa: secureProxy ? f.proxyCa : undefined
                }, parent, phase);
                const finish = async (abort: boolean): Promise<void> => {
                    finished++;
                    assert.equal(gate.snapshot().reserved.exchanges, 1);
                    assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);
                    await (abort ? exchange!.destroy() : exchange!.close());
                    assert.deepEqual(proxyHttpsSocketSnapshot(exchange!), expected);
                    assert.equal(gate.snapshot().reserved.exchanges, 1);
                    assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);
                };
                return { get: exchange.get, close: () => finish(false), destroy: () => finish(true) };
            }, '/resource', 32, 1500, {
                connect: mode === 'connect' ? 600 : 2000,
                headers: mode === 'headers' ? 200 : 1000,
                bodyIdle: mode === 'body' ? 200 : 1000
            });
            if (mode === 'success') {
                assert.deepEqual(await work, { statusCode: 200, value: { ok: true } });
            } else {
                const primary = mode === 'connect' ? 'connect-timeout' : mode === 'headers' ? 'headers-timeout' :
                    mode === 'body' ? 'body-idle-timeout' : mode === 'cancel' ? 'cancelled' : 'deadline';
                await assert.rejects(work, { primary, failedOwners: 0 });
            }
            assert.equal(finished, 1);
            assert.deepEqual(proxyHttpsSocketSnapshot(exchange!), expected);
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), pending ? [] : [undefined]);
            assert.equal(arrived, pending ? 1 : 0);
            empty(gate);
        } finally {
            budget.close();
            await exchange?.destroy();
        }
    }, mode === 'headers' ? 'headers' : mode === 'body' ? 'stall' : 'normal', pending ? () => {
        arrived++;
        if (mode === 'cancel') {
            caller.abort('synthetic-secret');
        }
    } : undefined);
}

describe('HTTP verified proxy active phases', () => {
    it('completes HTTP CONNECT and destination response with active phases', async () => { await phasedProxyFixture(false, 'success'); });
    it('completes verified HTTPS CONNECT and destination response with active phases', async () => { await phasedProxyFixture(true, 'success'); });
    it('classifies incomplete HTTP CONNECT as connect timeout', async () => { await phasedProxyFixture(false, 'connect'); });
    it('classifies incomplete HTTPS CONNECT as connect timeout', async () => { await phasedProxyFixture(true, 'connect'); });
    it('classifies stalled HTTP tunneled final headers as headers timeout', async () => { await phasedProxyFixture(false, 'headers'); });
    it('classifies stalled HTTPS tunneled final headers as headers timeout', async () => { await phasedProxyFixture(true, 'headers'); });
    it('classifies stalled HTTP tunneled body as body idle timeout', async () => { await phasedProxyFixture(false, 'body'); });
    it('classifies stalled HTTPS tunneled body as body idle timeout', async () => { await phasedProxyFixture(true, 'body'); });
    it('preserves parent deadline during incomplete HTTPS CONNECT', async () => { await phasedProxyFixture(true, 'deadline'); });
    it('preserves caller cancellation during incomplete HTTPS CONNECT', async () => { await phasedProxyFixture(true, 'cancel'); });
    it('classifies pending proxy TLS as connect timeout', async () => { await phasedProxyStall('proxy-tls'); });
    it('classifies pending destination TLS through HTTP CONNECT as connect timeout', async () => { await phasedProxyStall('http-target'); });
    it('classifies pending destination TLS through HTTPS CONNECT as connect timeout', async () => { await phasedProxyStall('https-target'); });
});


type ScopedProxyPhaseMode = 'default' | 'exception' | 'target-reject' | 'proxy-reject' | 'mutual' |
    'connect' | 'headers' | 'body' | 'deadline' | 'cancel';

async function scopedProxyPhaseFixture(secureProxy: boolean, mode: ScopedProxyPhaseMode): Promise<void> {
    const caller = new AbortController();
    const gate = resources();
    const pending = mode === 'connect' || mode === 'deadline' || mode === 'cancel';
    const successful = mode === 'default' || mode === 'exception' || mode === 'mutual';
    const targetReached = successful || mode === 'headers' || mode === 'body';
    const wrongIdentity = mode !== 'default' && mode !== 'mutual' && mode !== 'proxy-reject';
    let arrived = 0;
    await fixture(secureProxy, false, wrongIdentity, async f => {
        const warnings: string[] = [];
        const optIn = mode !== 'default' && mode !== 'target-reject';
        const factory = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, {
            targetCa: mode === 'mutual' ? f.proxyCa : f.targetCa,
            proxyCa: secureProxy ? (mode === 'proxy-reject' ? f.targetCa : f.proxyCa) : undefined,
            targetClientCertificate: mode === 'mutual' ? f.clientCertificate : undefined,
            targetClientKey: mode === 'mutual' ? f.clientKey : undefined
        }, mode === 'default' ? undefined : optIn, message => warnings.push(message));
        const budget = new HttpOperationBudget(mode === 'deadline' ? 500 : 3000, undefined, caller.signal);
        let exchange: ReturnType<typeof createProxyHttpsExchange> | undefined;
        let finished = 0;
        const expected = {
            constructed: pending || mode === 'proxy-reject' ? 1 : 2,
            pending: 0, allClosed: true, distinct: true
        };
        try {
            const work = ownedPhasedKubernetesApiProxyJsonGet(gate, budget, (parent, phase) => {
                assert.equal(parent, budget);
                assert.ok(phase);
                assert.equal(gate.snapshot().reserved.exchanges, 1);
                exchange = factory(parent, phase);
                const finish = async (abort: boolean): Promise<void> => {
                    finished++;
                    assert.equal(gate.snapshot().reserved.exchanges, 1);
                    assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);
                    await (abort ? exchange!.destroy() : exchange!.close());
                    assert.deepEqual(proxyHttpsSocketSnapshot(exchange!), expected);
                    assert.equal(gate.snapshot().reserved.exchanges, 1);
                    assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);
                };
                return { get: exchange.get, close: () => finish(false), destroy: () => finish(true) };
            }, '/resource', 32, 1500, {
                connect: mode === 'connect' ? 600 : 2000,
                headers: mode === 'headers' ? 200 : 1000,
                bodyIdle: mode === 'body' ? 200 : 1000
            });
            if (successful) {
                assert.deepEqual(await work, { statusCode: 200, value: { ok: true } });
            } else {
                const primary = mode === 'connect' ? 'connect-timeout' : mode === 'headers' ? 'headers-timeout' :
                    mode === 'body' ? 'body-idle-timeout' : mode === 'cancel' ? 'cancelled' :
                        mode === 'deadline' ? 'deadline' : 'operation-failed';
                await assert.rejects(work, (error: unknown) => {
                    assert.ok(error instanceof Error);
                    const classified = error as Error & { primary?: string; failedOwners?: number };
                    assert.equal(classified.primary, primary);
                    assert.equal(classified.failedOwners, 0);
                    assert.equal(error.cause, undefined);
                    assert.ok(!error.message.includes('synthetic-secret'));
                    return true;
                });
            }
            assert.equal(finished, 1);
            assert.deepEqual(proxyHttpsSocketSnapshot(exchange!), expected);
            assert.deepEqual(f.connectHeaders(), mode === 'proxy-reject' ? [] : [authorization]);
            assert.deepEqual(f.targets(), targetReached ? [undefined] : []);
            assert.equal(arrived, pending ? 1 : 0);
            assert.deepEqual(warnings, optIn ? ['Kubernetes API TLS certificate verification explicitly disabled'] : []);
            if (mode === 'mutual') {
                assert.deepEqual(f.targetIdentities(), ['fixture-client']);
                assert.deepEqual(f.proxyIdentities(), ['']);
            }
            empty(gate);
        } finally {
            budget.close();
            await exchange?.destroy();
        }
    }, mode === 'headers' ? 'headers' : mode === 'body' ? 'stall' : 'normal', pending ? () => {
        arrived++;
        if (mode === 'cancel') {
            caller.abort('synthetic-secret');
        }
    } : undefined, mode === 'mutual');
}

describe('HTTP scoped Kubernetes API proxy active phases', () => {
    it('requires verified destination TLS by default with active phases', async () => { await scopedProxyPhaseFixture(true, 'default'); });
    it('allows a bound wrong-identity target exception with active phases', async () => { await scopedProxyPhaseFixture(true, 'exception'); });
    it('rejects wrong destination identity in the verified scoped factory', async () => { await scopedProxyPhaseFixture(false, 'target-reject'); });
    it('rejects untrusted HTTPS proxy despite explicit target exception', async () => { await scopedProxyPhaseFixture(true, 'proxy-reject'); });
    it('retains destination-only mutual TLS with active scoped phases', async () => { await scopedProxyPhaseFixture(true, 'mutual'); });
    it('classifies incomplete scoped HTTP CONNECT as connect timeout', async () => { await scopedProxyPhaseFixture(false, 'connect'); });
    it('classifies stalled scoped final headers as headers timeout', async () => { await scopedProxyPhaseFixture(true, 'headers'); });
    it('classifies stalled scoped response body as body idle timeout', async () => { await scopedProxyPhaseFixture(false, 'body'); });
    it('preserves parent deadline during incomplete scoped HTTPS CONNECT', async () => { await scopedProxyPhaseFixture(true, 'deadline'); });
    it('preserves caller cancellation during incomplete scoped HTTPS CONNECT', async () => { await scopedProxyPhaseFixture(true, 'cancel'); });
});


async function concurrentProxyPhaseIsolation(
    secureProxy: boolean, mode: 'cancel' | 'headers' | 'mixed'
): Promise<void> {
    const gate = new TransportResourceGate({
        exchanges: 2, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64
    });
    const caller = new AbortController();
    const warnings: string[] = [];
    let releaseFirst!: () => void;
    let releaseSecond!: () => void;
    const firstArrived = new Promise<void>(resolve => { releaseFirst = resolve; });
    const secondArrived = new Promise<void>(resolve => { releaseSecond = resolve; });
    let survivorResponse: ServerResponse | undefined;
    await fixture(secureProxy, false, true, async f => {
        const trust = { targetCa: f.targetCa, proxyCa: secureProxy ? f.proxyCa : undefined };
        const scoped = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy, trust, true,
            message => warnings.push(message));
        const firstBudget = new HttpOperationBudget(4200);
        const secondBudget = new HttpOperationBudget(3500, undefined, caller.signal);
        let survivor: ReturnType<typeof createProxyHttpsExchange> | undefined;
        let failing: ReturnType<typeof createProxyHttpsExchange> | undefined;
        let first: Promise<unknown> | undefined;
        let second: Promise<unknown> | undefined;
        let survivorFinished = 0;
        let failingFinished = 0;
        const closed = { constructed: 2, pending: 0, allClosed: true, distinct: true };
        const active = { constructed: 2, pending: 2, allClosed: false, distinct: true };
        const reserved = (n: number): void => {
            assert.equal(gate.snapshot().reserved.exchanges, n);
            assert.equal(gate.snapshot().reserved.kubeResponseBytes, n * 32);
            assert.equal(gate.snapshot().waiting, 0);
        };
        const wrap = (
            factory: ReturnType<typeof createKubernetesApiProxyHttpsFactory>, failingSide: boolean
        ): Parameters<typeof ownedPhasedKubernetesApiProxyJsonGet>[2] => (parent, phase) => {
            assert.ok(phase);
            assert.equal(parent, failingSide ? secondBudget : firstBudget);
            reserved(failingSide ? 2 : 1);
            if (failingSide) {
                assert.ok(survivor);
                assert.deepEqual(proxyHttpsSocketSnapshot(survivor), active);
            }
            const exchange = factory(parent, phase);
            if (failingSide) {
                failing = exchange;
                assert.notEqual(failing, survivor);
            } else {
                survivor = exchange;
            }
            const finish = async (abort: boolean): Promise<void> => {
                if (failingSide) {
                    failingFinished++;
                    assert.equal(abort, true);
                    reserved(2);
                    assert.deepEqual(proxyHttpsSocketSnapshot(survivor!), active);
                } else {
                    survivorFinished++;
                    assert.equal(abort, false);
                    reserved(1);
                }
                await (abort ? exchange.destroy() : exchange.close());
                assert.deepEqual(proxyHttpsSocketSnapshot(exchange), closed);
                reserved(failingSide ? 2 : 1);
                if (failingSide) {
                    assert.deepEqual(proxyHttpsSocketSnapshot(survivor!), active);
                }
            };
            return { get: exchange.get, close: () => finish(false), destroy: () => finish(true) };
        };
        try {
            first = ownedPhasedKubernetesApiProxyJsonGet(gate, firstBudget, wrap(scoped, false),
                '/resource', 32, 1500, { connect: 1500, headers: 3500, bodyIdle: 1000 });
            await Promise.race([firstArrived, first.then(() => {
                throw new Error('survivor settled before fixture release');
            })]);
            reserved(1);
            assert.deepEqual(proxyHttpsSocketSnapshot(survivor!), active);
            const factory: ReturnType<typeof createKubernetesApiProxyHttpsFactory> = mode === 'mixed' ?
                (parent, phase) => createProxyHttpsExchange(f.origin, f.proxy, trust, parent, phase) : scoped;
            const limits = { connect: 1500, headers: mode === 'headers' ? 1000 : 2000, bodyIdle: 1000 };
            second = mode === 'mixed' ?
                ownedPhasedProxyJsonGet(gate, secondBudget, wrap(factory, true), '/resource', 32, 1500, limits) :
                ownedPhasedKubernetesApiProxyJsonGet(gate, secondBudget, wrap(factory, true), '/resource', 32, 1500, limits);
            const rejected = assert.rejects(second, (error: unknown) => {
                assert.ok(error instanceof Error);
                const e = error as Error & { primary?: string; failedOwners?: number };
                assert.equal(e.primary, mode === 'cancel' ? 'cancelled' :
                    mode === 'headers' ? 'headers-timeout' : 'operation-failed');
                assert.equal(e.failedOwners, 0);
                assert.equal(error.cause, undefined);
                assert.ok(!error.message.includes('synthetic-secret'));
                return true;
            });
            void rejected.catch(() => undefined);
            if (mode !== 'mixed') {
                await Promise.race([secondArrived, second.then(() => {
                    throw new Error('second exchange settled before fixture arrival');
                })]);
                reserved(2);
                assert.deepEqual(proxyHttpsSocketSnapshot(failing!), active);
                if (mode === 'cancel') {
                    caller.abort('synthetic-secret');
                }
            }
            await rejected;
            reserved(1);
            assert.equal(failingFinished, 1);
            assert.equal(survivorFinished, 0);
            assert.deepEqual(proxyHttpsSocketSnapshot(failing!), closed);
            assert.deepEqual(proxyHttpsSocketSnapshot(survivor!), active);
            assert.ok(survivorResponse);
            survivorResponse.end('{"ok":true}');
            assert.deepEqual(await first, { statusCode: 200, value: { ok: true } });
            assert.equal(survivorFinished, 1);
            assert.deepEqual(proxyHttpsSocketSnapshot(survivor!), closed);
            assert.deepEqual(warnings, ['Kubernetes API TLS certificate verification explicitly disabled']);
            assert.deepEqual(f.connectHeaders(), [authorization, authorization]);
            assert.deepEqual(f.targets(), mode === 'mixed' ? [undefined] : [undefined, undefined]);
            empty(gate);
        } finally {
            firstBudget.close();
            secondBudget.close();
            await Promise.allSettled([first, second]);
            await Promise.allSettled([survivor?.destroy(), failing?.destroy()]);
        }
    }, 'normal', undefined, false, (response, count) => {
        if (count === 1) {
            survivorResponse = response;
            releaseFirst();
        } else if (count === 2) {
            releaseSecond();
        }
    });
}

describe('HTTP concurrent proxy phase isolation', () => {
    it('isolates caller cancellation in shared scoped HTTP proxy factory', async () => {
        await concurrentProxyPhaseIsolation(false, 'cancel');
    });
    it('isolates headers timeout in shared scoped HTTPS proxy factory', async () => {
        await concurrentProxyPhaseIsolation(true, 'headers');
    });
    it('isolates verified target rejection from scoped HTTP proxy success', async () => {
        await concurrentProxyPhaseIsolation(false, 'mixed');
    });
    it('isolates verified target rejection from scoped HTTPS proxy success', async () => {
        await concurrentProxyPhaseIsolation(true, 'mixed');
    });
});


async function queuedProxyBoundary(cancel: boolean): Promise<void> {
    await fixture(true, false, false, async f => {
        const gate = resources();
        const hold = await gate.acquire({ exchanges: 1 });
        const caller = new AbortController();
        const budget = new HttpOperationBudget(cancel ? 2000 : 300, undefined, caller.signal);
        const factory = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy,
            { targetCa: f.targetCa, proxyCa: f.proxyCa }, false, () => assert.fail('unexpected warning'));
        let constructions = 0;
        const work = ownedPhasedKubernetesApiProxyJsonGet(gate, budget, (parent, phase) => {
            constructions++;
            return factory(parent, phase);
        }, '/resource', 32, 1500, { connect: 100, headers: 1000, bodyIdle: 1000 });
        void work.catch(() => undefined);
        try {
            assert.equal(gate.snapshot().waiting, 1);
            if (cancel) {
                caller.abort('synthetic-secret');
            }
            await assert.rejects(work, { primary: cancel ? 'cancelled' : 'deadline', failedOwners: 0 });
            assert.equal(constructions, 0);
            assert.deepEqual(f.connectHeaders(), []);
            assert.deepEqual(f.targets(), []);
            assert.equal(gate.snapshot().waiting, 0);
            assert.equal(gate.snapshot().reserved.exchanges, 1);
            assert.equal(gate.snapshot().reserved.kubeResponseBytes, 0);
        } finally {
            hold.release();
            budget.close();
            await Promise.allSettled([work]);
        }
        empty(gate);
    });
}

async function aggregateProxyBoundary(secureProxy: boolean, timeout: boolean): Promise<void> {
    let tunnelSent = 0;
    let clientHello = 0;
    let sentAt = 0;
    let helloAt = 0;
    const delay = timeout ? 700 : 150;
    await fixture(secureProxy, false, false, async f => {
        const gate = resources();
        const budget = new HttpOperationBudget(3000);
        let exchange: ReturnType<typeof createProxyHttpsExchange> | undefined;
        let finished = 0;
        let start = 0;
        try {
            const work = ownedPhasedProxyJsonGet(gate, budget, (parent, phase) => {
                start = performance.now();
                exchange = createProxyHttpsExchange(f.origin, f.proxy,
                    { targetCa: f.targetCa, proxyCa: secureProxy ? f.proxyCa : undefined }, parent, phase);
                const finish = async (abort: boolean): Promise<void> => {
                    finished++;
                    assert.equal(abort, timeout);
                    assert.equal(gate.snapshot().reserved.exchanges, 1);
                    assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);
                    await (abort ? exchange!.destroy() : exchange!.close());
                    assert.deepEqual(proxyHttpsSocketSnapshot(exchange!),
                        { constructed: 2, pending: 0, allClosed: true, distinct: true });
                    assert.equal(gate.snapshot().reserved.exchanges, 1);
                    assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);
                };
                return { get: exchange.get, close: () => finish(false), destroy: () => finish(true) };
            }, '/resource', 32, 1500, { connect: 1200, headers: 1000, bodyIdle: 1000 });
            if (timeout) {
                await assert.rejects(work, { primary: 'connect-timeout', failedOwners: 0 });
            } else {
                assert.deepEqual(await work, { statusCode: 200, value: { ok: true } });
            }
            assert.equal(finished, 1);
            assert.equal(tunnelSent, 1);
            assert.equal(clientHello, 1);
            assert.ok(sentAt - start >= delay - 20);
            assert.ok(helloAt >= sentAt);
            assert.ok(helloAt - start < 1200);
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), timeout ? [] : [undefined]);
            empty(gate);
        } finally {
            budget.close();
            await exchange?.destroy();
        }
    }, 'normal', undefined, false, undefined, {
        connectDelay: delay, tlsDelay: delay,
        sent: () => { tunnelSent++; sentAt = performance.now(); },
        hello: () => { clientHello++; helloAt = performance.now(); }
    });
}

async function responseProxyBoundary(mode: 'informational-timeout' | 'informational-success' | 'progress'): Promise<void> {
    let chunks = 0;
    await fixture(true, false, false, async f => {
        const gate = resources();
        const budget = new HttpOperationBudget(mode === 'progress' ? 1000 : 3000);
        const factory = createKubernetesApiProxyHttpsFactory(f.origin, f.proxy,
            { targetCa: f.targetCa, proxyCa: f.proxyCa }, false, () => assert.fail('unexpected warning'));
        let exchange: ReturnType<typeof createProxyHttpsExchange> | undefined;
        let finished = 0;
        try {
            const work = ownedPhasedKubernetesApiProxyJsonGet(gate, budget, (parent, phase) => {
                exchange = factory(parent, phase);
                const finish = async (abort: boolean): Promise<void> => {
                    finished++;
                    assert.equal(abort, mode !== 'informational-success');
                    assert.equal(gate.snapshot().reserved.exchanges, 1);
                    assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);
                    await (abort ? exchange!.destroy() : exchange!.close());
                    assert.deepEqual(proxyHttpsSocketSnapshot(exchange!),
                        { constructed: 2, pending: 0, allClosed: true, distinct: true });
                    assert.equal(gate.snapshot().reserved.exchanges, 1);
                    assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);
                };
                return { get: exchange.get, close: () => finish(false), destroy: () => finish(true) };
            }, '/resource', 32, 1500, {
                connect: 2000, headers: mode === 'informational-timeout' ? 200 : 1000,
                bodyIdle: mode === 'progress' ? 250 : 1000
            });
            if (mode === 'informational-success') {
                assert.deepEqual(await work, { statusCode: 200, value: { ok: true } });
            } else {
                await assert.rejects(work, { primary: mode === 'progress' ? 'deadline' : 'headers-timeout', failedOwners: 0 });
            }
            assert.equal(finished, 1);
            assert.deepEqual(f.connectHeaders(), [authorization]);
            assert.deepEqual(f.targets(), [undefined]);
            if (mode === 'progress') {
                assert.ok(chunks >= 2 && chunks < 26);
            }
            empty(gate);
        } finally {
            budget.close();
            await exchange?.destroy();
        }
    }, 'normal', undefined, false, response => {
        if (mode === 'progress') {
            response.write('{"ok":');
            const timer = setInterval(() => {
                chunks++;
                response.write(' ');
            }, 70);
            response.once('close', () => clearInterval(timer));
        } else {
            response.writeProcessing();
            if (mode === 'informational-success') {
                response.end('{"ok":true}');
            }
        }
    });
}

describe('HTTP actual proxy phase boundaries', () => {
    it('does not construct a scoped proxy exchange when deadline expires in queue', async () => { await queuedProxyBoundary(false); });
    it('does not construct a scoped proxy exchange on queued cancellation', async () => { await queuedProxyBoundary(true); });
    it('uses one aggregate connection timer through HTTP CONNECT and destination TLS', async () => { await aggregateProxyBoundary(false, true); });
    it('uses one aggregate connection timer through HTTPS CONNECT and destination TLS', async () => { await aggregateProxyBoundary(true, true); });
    it('accepts combined HTTP CONNECT and TLS delays within aggregate limit', async () => { await aggregateProxyBoundary(false, false); });
    it('accepts combined HTTPS CONNECT and TLS delays within aggregate limit', async () => { await aggregateProxyBoundary(true, false); });
    it('does not treat tunneled informational headers as final headers', async () => { await responseProxyBoundary('informational-timeout'); });
    it('accepts final scoped tunneled JSON after informational headers', async () => { await responseProxyBoundary('informational-success'); });
    it('does not extend parent deadline with recurring tunneled body progress', async () => { await responseProxyBoundary('progress'); });
});
