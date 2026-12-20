// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { strict as assert } from 'node:assert';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { createServer as createHttpServer, IncomingMessage } from 'node:http';
import { createServer as createHttpsServer } from 'node:https';
import { AddressInfo, connect, Socket } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { Duplex } from 'node:stream';
import { describe, it } from 'mocha';

import { BoundedJsonBody } from '../../common/httpBoundedJson';
import { HttpOperationBudget } from '../../common/httpOperationBudget';
import { ownedJsonExchangeGet } from '../../common/httpOwnedJsonGet';
import { TransportResourceGate } from '../../common/httpResourceGate';
import { createProxyHttpsExchange, ProxyHttpsTrust } from '../../common/httpProxyHttps';

const authorization = 'Basic ' + Buffer.from('fixture:synthetic-secret').toString('base64');

interface Fixture {
    origin: string;
    proxy: string;
    targetCa: string;
    proxyCa: string;
    connectHeaders: () => (string | undefined)[];
    targets: () => (string | undefined)[];
}

async function fixture(
    secureProxy: boolean, rejectConnect: boolean, wrongTargetName: boolean,
    test: (fixture: Fixture) => Promise<void>,
    bodyMode: 'normal' | 'oversized' | 'stall' | 'encoding' = 'normal',
    onConnect?: () => void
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
        const targetHeaders: (string | undefined)[] = [];
        const proxyHeaders: (string | undefined)[] = [];
        const target = createHttpsServer(targetPair, (req, res) => {
            targetHeaders.push(req.headers['proxy-authorization']);
            assert.equal(req.method, 'GET');
            assert.equal(req.url, '/resource');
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
        const proxy = secureProxy ? createHttpsServer(proxyPair) : createHttpServer();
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
                downstream.write('HTTP/1.1 200 Connection Established\r\n\r\n');
                if (head.length) {
                    upstream.write(head);
                }
                downstream.pipe(upstream);
                upstream.pipe(downstream);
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
                connectHeaders: () => [...proxyHeaders], targets: () => [...targetHeaders]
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
