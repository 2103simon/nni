// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { strict as assert } from 'node:assert';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { RequestListener } from 'node:http';
import { createServer } from 'node:https';
import { AddressInfo, createServer as createTcpServer, Socket } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { performance } from 'node:perf_hooks';
import { setTimeout as delay } from 'node:timers/promises';
import { TLSSocket } from 'node:tls';
import { describe, it } from 'mocha';
import { Client, errors } from 'undici';

import { createDirectHttpsClient, createKubernetesApiHttpsFactory, DirectHttpsSocketOwner, DirectHttpsTrust, pendingDirectHttpsSockets } from '../../common/httpDirectHttps';
import { HttpBudgetError, HttpOperationBudget } from '../../common/httpOperationBudget';
import { ownedJsonExchangeGet, ownedJsonGet, ownedPhasedDirectJsonGet, ownedPhasedKubernetesApiJsonGet } from '../../common/httpOwnedJsonGet';
import { PhaseLimits } from '../../common/httpPhaseTimer';
import { TransportResourceGate } from '../../common/httpResourceGate';

interface Fixture {
    origin: string;
    ca: string;
    requests: () => number;
    names: () => string[];
}

async function fixture(
    san: string, test: (fixture: Fixture) => Promise<void>, handler?: RequestListener
): Promise<void> {
    const dir = mkdtempSync(join(tmpdir(), 'nni-direct-tls-'));
    try {
        const key = join(dir, 'key.pem');
        const cert = join(dir, 'cert.pem');
        execFileSync('/usr/bin/openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes',
            '-days', '2', '-subj', '/CN=localhost', '-addext', 'subjectAltName=' + san,
            '-keyout', key, '-out', cert], { timeout: 10000, stdio: 'pipe' });
        const ca = readFileSync(cert, 'utf8');
        let requests = 0;
        const names: string[] = [];
        const server = createServer({ key: readFileSync(key), cert: ca }, (req, res) => {
            requests++;
            if (handler) {
                handler(req, res);
            } else {
                res.end('{"ok":true}');
            }
        });
        server.on('secureConnection', socket => names.push(socket.servername || ''));
        await new Promise<void>(resolve => server.listen(0, '127.0.0.1', resolve));
        const origin = 'https://127.0.0.1:' + (server.address() as AddressInfo).port;
        try {
            await test({ origin, ca, requests: () => requests, names: () => [...names] });
        } finally {
            server.closeAllConnections();
            await new Promise<void>((resolve, reject) => server.close(error => error ? reject(error) : resolve()));
        }
    } finally {
        rmSync(dir, { recursive: true, force: true });
    }
}

async function attempt(origin: string, trust: DirectHttpsTrust, success: boolean): Promise<void> {
    const gate = new TransportResourceGate({ exchanges: 1, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });
    const budget = new HttpOperationBudget(2000);
    let client: Client | undefined;
    try {
        const work = ownedJsonGet(gate, budget, () => {
            client = createDirectHttpsClient(origin, trust, budget);
            return client;
        }, '/', 32, 1000);
        if (success) {
            assert.deepEqual(await work, { statusCode: 200, value: { ok: true } });
        } else {
            await assert.rejects(work, { primary: 'operation-failed', failedOwners: 0 });
        }
        assert.equal(client?.destroyed, true);
        assert.equal(gate.snapshot().reserved.exchanges, 0);
        assert.equal(gate.snapshot().reserved.kubeResponseBytes, 0);
        assert.equal(gate.snapshot().waiting, 0);
    } finally {
        budget.close();
        await client?.destroy();
    }
}

describe('HTTP direct verified HTTPS', () => {
    it('accepts a trusted IP SAN without sending a DNS SNI name', async () => {
        await fixture('IP:127.0.0.1', async f => {
            await attempt(f.origin, { ca: f.ca }, true);
            assert.equal(f.requests(), 1);
            assert.deepEqual(f.names(), ['']);
        });
    });

    it('binds an explicit DNS identity and SNI when connecting to an IP', async () => {
        await fixture('DNS:localhost', async f => {
            await attempt(f.origin, { ca: f.ca, serverName: 'localhost' }, true);
            assert.equal(f.requests(), 1);
            assert.deepEqual(f.names(), ['localhost']);
        });
    });

    it('rejects a trusted certificate with the wrong IP identity before HTTP dispatch', async () => {
        await fixture('DNS:localhost', async f => {
            await attempt(f.origin, { ca: f.ca }, false);
            assert.equal(f.requests(), 0);
        });
    });

    it('rejects an incorrect explicit DNS identity before HTTP dispatch', async () => {
        await fixture('DNS:localhost', async f => {
            await attempt(f.origin, { ca: f.ca, serverName: 'wrong.invalid' }, false);
            assert.equal(f.requests(), 0);
        });
    });

    it('rejects an untrusted fixture certificate without weakening TLS verification', async () => {
        await fixture('IP:127.0.0.1', async f => {
            await attempt(f.origin, {}, false);
            assert.equal(f.requests(), 0);
        });
    });

    it('rejects non-HTTPS and credential-bearing or non-origin configuration', () => {
        const budget = new HttpOperationBudget(1000);
        try {
            for (const origin of ['http://127.0.0.1', 'https://user:secret@localhost',
                'https://localhost/resource', 'https://localhost/?secret=1', 'https://localhost/#fragment', 'not-a-url']) {
                assert.throws(() => createDirectHttpsClient(origin, {}, budget), { code: 'invalid' });
            }
            for (const serverName of ['*', '*.localhost', 'a/b', '127.0.0.1', 'bad..name', '']) {
                assert.throws(() => createDirectHttpsClient('https://localhost', { serverName }, budget), { code: 'invalid' });
            }
            assert.throws(() => createDirectHttpsClient('https://localhost', { ca: '' }, budget), { code: 'invalid' });
        } finally {
            budget.close();
        }
    });

    it('refuses creation after the parent operation has been cancelled', () => {
        const caller = new AbortController();
        const budget = new HttpOperationBudget(1000, undefined, caller.signal);
        try {
            caller.abort('synthetic-secret');
            assert.throws(() => createDirectHttpsClient('https://localhost', {}, budget), { code: 'cancelled' });
        } finally {
            budget.close();
        }
    });
});

interface MutualFixture {
    origin: string;
    ca: string;
    clientCertificate: string;
    clientKey: string;
    otherCertificate: string;
    otherKey: string;
    requests: () => number;
    identities: () => string[];
}

async function mutualFixture(test: (fixture: MutualFixture) => Promise<void>): Promise<void> {
    const dir = mkdtempSync(join(tmpdir(), 'nni-mutual-tls-'));
    try {
        const pair = (name: string, extensions: string[]): { cert: string; key: string } => {
            const key = join(dir, name + '.key.pem');
            const cert = join(dir, name + '.cert.pem');
            execFileSync('/usr/bin/openssl', ['req', '-x509', '-newkey', 'rsa:2048', '-nodes',
                '-days', '2', '-subj', '/CN=' + name, ...extensions, '-keyout', key, '-out', cert],
            { timeout: 10000, stdio: 'pipe' });
            return { cert: readFileSync(cert, 'utf8'), key: readFileSync(key, 'utf8') };
        };
        const serverPair = pair('localhost', ['-addext', 'subjectAltName=IP:127.0.0.1',
            '-addext', 'extendedKeyUsage=serverAuth']);
        const trusted = pair('fixture-client', ['-addext', 'extendedKeyUsage=clientAuth']);
        const other = pair('untrusted-client', ['-addext', 'extendedKeyUsage=clientAuth']);
        let requests = 0;
        const identities: string[] = [];
        const server = createServer({
            key: serverPair.key, cert: serverPair.cert, ca: trusted.cert,
            requestCert: true, rejectUnauthorized: true
        }, (req, res) => {
            const socket = req.socket as TLSSocket;
            assert.equal(socket.authorized, true);
            identities.push(String(socket.getPeerCertificate().subject.CN));
            requests++;
            res.end('{"ok":true}');
        });
        await new Promise<void>(resolve => server.listen(0, '127.0.0.1', resolve));
        try {
            await test({
                origin: 'https://127.0.0.1:' + (server.address() as AddressInfo).port,
                ca: serverPair.cert, clientCertificate: trusted.cert, clientKey: trusted.key,
                otherCertificate: other.cert, otherKey: other.key,
                requests: () => requests, identities: () => [...identities]
            });
        } finally {
            server.closeAllConnections();
            await new Promise<void>((resolve, reject) => server.close(error => error ? reject(error) : resolve()));
        }
    } finally {
        rmSync(dir, { recursive: true, force: true });
    }
}

describe('HTTP direct mutual TLS', () => {
    it('authenticates the exact trusted client certificate and verifies the server', async () => {
        await mutualFixture(async f => {
            await attempt(f.origin, {
                ca: f.ca, clientCertificate: f.clientCertificate, clientKey: f.clientKey
            }, true);
            assert.equal(f.requests(), 1);
            assert.deepEqual(f.identities(), ['fixture-client']);
        });
    });

    it('rejects a missing client certificate without HTTP dispatch', async () => {
        await mutualFixture(async f => {
            await attempt(f.origin, { ca: f.ca }, false);
            assert.equal(f.requests(), 0);
            assert.deepEqual(f.identities(), []);
        });
    });

    it('rejects an untrusted client certificate without HTTP dispatch', async () => {
        await mutualFixture(async f => {
            await attempt(f.origin, {
                ca: f.ca, clientCertificate: f.otherCertificate, clientKey: f.otherKey
            }, false);
            assert.equal(f.requests(), 0);
            assert.deepEqual(f.identities(), []);
        });
    });

    it('does not waive server trust when valid client credentials are supplied', async () => {
        await mutualFixture(async f => {
            await attempt(f.origin, { clientCertificate: f.clientCertificate, clientKey: f.clientKey }, false);
            assert.equal(f.requests(), 0);
        });
    });

    it('rejects mismatched certificate and private key before creating a dispatcher', async () => {
        await mutualFixture(async f => {
            const budget = new HttpOperationBudget(2000);
            try {
                assert.throws(() => createDirectHttpsClient(f.origin, {
                    ca: f.ca, clientCertificate: f.clientCertificate, clientKey: f.otherKey
                }, budget), { code: 'invalid' });
                assert.equal(f.requests(), 0);
            } finally {
                budget.close();
            }
        });
    });

    it('rejects incomplete empty and malformed client credential pairs without raw errors', () => {
        const budget = new HttpOperationBudget(1000);
        try {
            for (const trust of [
                { clientCertificate: 'synthetic-secret' },
                { clientKey: 'synthetic-secret' },
                { clientCertificate: '', clientKey: 'synthetic-secret' },
                { clientCertificate: 'synthetic-secret', clientKey: '' },
                { clientCertificate: 'synthetic-secret', clientKey: 'synthetic-secret' }
            ]) {
                assert.throws(() => createDirectHttpsClient('https://localhost', trust, budget),
                    (error: unknown) => error instanceof Error && (error as { code?: string }).code === 'invalid' &&
                        !error.message.includes('synthetic-secret') && error.cause === undefined);
            }
        } finally {
            budget.close();
        }
    });
});

async function apiAttempt(factory: (budget: HttpOperationBudget) => Client, success: boolean): Promise<void> {
    const gate = new TransportResourceGate({ exchanges: 1, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });
    const budget = new HttpOperationBudget(2000);
    let client: Client | undefined;
    try {
        const work = ownedJsonGet(gate, budget, () => {
            client = factory(budget);
            return client;
        }, '/', 32, 1000);
        if (success) {
            assert.deepEqual(await work, { statusCode: 200, value: { ok: true } });
        } else {
            await assert.rejects(work, { primary: 'operation-failed', failedOwners: 0 });
        }
        assert.equal(client?.destroyed, true);
        assert.equal(gate.snapshot().reserved.exchanges, 0);
        assert.equal(gate.snapshot().reserved.kubeResponseBytes, 0);
        assert.equal(gate.snapshot().waiting, 0);
    } finally {
        budget.close();
        await client?.destroy();
    }
}

describe('HTTP scoped Kubernetes API TLS', () => {
    it('uses verified TLS by default and with explicit false without warning', async () => {
        await fixture('IP:127.0.0.1', async f => {
            const warnings: string[] = [];
            for (const skip of [undefined, false]) {
                await apiAttempt(createKubernetesApiHttpsFactory(f.origin, {}, skip, msg => warnings.push(msg)), false);
                await apiAttempt(createKubernetesApiHttpsFactory(f.origin, { ca: f.ca }, skip, msg => warnings.push(msg)), true);
            }
            assert.equal(f.requests(), 2);
            assert.deepEqual(warnings, []);
        });
    });

    it('permits only explicit opt-in for the configured HTTPS API and warns once per factory', async () => {
        await fixture('DNS:localhost', async f => {
            const warnings: string[] = [];
            const factory = createKubernetesApiHttpsFactory(f.origin, { serverName: 'wrong.invalid' }, true,
                msg => warnings.push(msg));
            await apiAttempt(factory, true);
            await apiAttempt(factory, true);
            assert.equal(f.requests(), 2);
            assert.deepEqual(warnings, ['Kubernetes API TLS certificate verification explicitly disabled']);
        });
    });

    it('does not alter verification of the direct factory or another configured API', async () => {
        await fixture('IP:127.0.0.1', async f => {
            await apiAttempt(createKubernetesApiHttpsFactory(f.origin, {}, true, () => {}), true);
            await attempt(f.origin, {}, false);
            await fixture('IP:127.0.0.1', async other => {
                await apiAttempt(createKubernetesApiHttpsFactory(other.origin, {}, false, () => {}), false);
                assert.equal(other.requests(), 0);
            });
            assert.equal(f.requests(), 1);
        });
    });

    it('does not accept plaintext or invalid origins even with explicit opt-in', () => {
        const warnings: string[] = [];
        for (const origin of ['http://127.0.0.1', 'https://user:secret@localhost', 'https://localhost/resource',
            'https://localhost/?secret=1', 'https://localhost/#fragment', 'not-a-url']) {
            assert.throws(() => createKubernetesApiHttpsFactory(origin, {}, true, msg => warnings.push(msg)), { code: 'invalid' });
        }
        assert.throws(() => createKubernetesApiHttpsFactory('https://localhost', {},
            'true' as unknown as boolean, msg => warnings.push(msg)), { code: 'invalid' });
        assert.deepEqual(warnings, []);
    });

    it('preserves paired client authentication with the scoped exception', async () => {
        await mutualFixture(async f => {
            const warnings: string[] = [];
            await apiAttempt(createKubernetesApiHttpsFactory(f.origin, {
                clientCertificate: f.clientCertificate, clientKey: f.clientKey
            }, true, msg => warnings.push(msg)), true);
            assert.equal(f.requests(), 1);
            assert.deepEqual(f.identities(), ['fixture-client']);
            assert.equal(warnings.length, 1);
        });
    });
});

function observedGate(getClient: () => Client | undefined, counts: Array<number | undefined>): TransportResourceGate {
    const gate = new TransportResourceGate({ exchanges: 1, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });
    const acquire = gate.acquire.bind(gate);
    gate.acquire = async (request, signal) => {
        const lease = await acquire(request, signal);
        return {
            release: (): void => {
                const client = getClient();
                counts.push(client === undefined ? undefined : pendingDirectHttpsSockets(client));
                lease.release();
            }
        };
    };
    return gate;
}

async function ownedPendingTls(deadline: boolean): Promise<void> {
    const caller = new AbortController();
    const counts: Array<number | undefined> = [];
    let client: Client | undefined;
    const gate = observedGate(() => client, counts);
    const peers = new Set<Socket>();
    let peerCount = 0;
    let pendingAtHello: number | undefined;
    let hello = false;
    const server = createTcpServer(socket => {
        peerCount++;
        peers.add(socket);
        socket.on('error', () => {});
        socket.once('close', () => peers.delete(socket));
        socket.once('data', chunk => {
            hello = chunk.length > 0 && chunk[0] === 22;
            pendingAtHello = client === undefined ? undefined : pendingDirectHttpsSockets(client);
            if (!deadline) {
                caller.abort('synthetic-secret');
            }
        });
    });
    await new Promise<void>(resolve => server.listen(0, '127.0.0.1', resolve));
    const budget = new HttpOperationBudget(deadline ? 600 : 1600, undefined, caller.signal);
    try {
        const origin = 'https://127.0.0.1:' + (server.address() as AddressInfo).port;
        await assert.rejects(ownedJsonGet(gate, budget, () => {
            client = createDirectHttpsClient(origin, {}, budget);
            return client;
        }, '/resource', 32, 1000), { primary: deadline ? 'deadline' : 'cancelled', failedOwners: 0 });
        assert.equal(peerCount, 1);
        assert.equal(hello, true);
        assert.equal(pendingAtHello, 1);
        assert.ok(client);
        assert.equal(client.destroyed, true);
        assert.equal(pendingDirectHttpsSockets(client), 0);
        assert.deepEqual(counts, [0]);
        assert.equal(gate.snapshot().reserved.exchanges, 0);
        assert.equal(gate.snapshot().reserved.kubeResponseBytes, 0);
        for (let i = 0; i < 50 && peers.size !== 0; i++) {
            await delay(10);
        }
        assert.equal(peers.size, 0);
    } finally {
        budget.close();
        await client?.destroy();
        for (const socket of peers) {
            socket.destroy();
        }
        await new Promise<void>((resolve, reject) => server.close(error => error ? reject(error) : resolve()));
    }
}

/** Synthetic fault control; the Socket has no network handle. */
function heldSocket(): { socket: Socket; started: Promise<void> } {
    const socket = new Socket();
    let notify!: () => void;
    const started = new Promise<void>(resolve => { notify = resolve; });
    socket.destroy = (): Socket => { notify(); return socket; };
    return { socket, started };
}

async function controlledClose(timeout: boolean): Promise<void> {
    const { socket, started } = heldSocket();
    const owner = new DirectHttpsSocketOwner();
    assert.equal(owner.connect(() => socket), socket);
    const gate = new TransportResourceGate({ exchanges: 1, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });
    const budget = new HttpOperationBudget(1000);
    let completed = false;
    let emitted = false;
    const dispatcher = { close: async (): Promise<void> => {}, destroy: async (): Promise<void> => {} };
    try {
        const work = ownedJsonExchangeGet(gate, budget, () => ({
            get: async () => { throw new HttpBudgetError('cancelled'); },
            close: () => owner.finish(dispatcher, false),
            destroy: () => owner.finish(dispatcher, true)
        }), '/', 32, timeout ? 60 : 1000);
        const outcome = assert.rejects(work, { primary: 'cancelled', failedOwners: timeout ? 1 : 0 })
            .then(() => { completed = true; });
        await started;
        assert.equal(owner.pendingSockets, 1);
        assert.equal(gate.snapshot().reserved.exchanges, 1);
        assert.equal(completed, false);
        if (timeout) {
            await outcome;
            assert.equal(gate.snapshot().reserved.exchanges, 1);
        }
        socket.emit('close');
        emitted = true;
        await outcome;
        await delay(0);
        assert.equal(owner.pendingSockets, 0);
        assert.equal(gate.snapshot().reserved.exchanges, timeout ? 1 : 0);
        assert.equal(gate.snapshot().reserved.kubeResponseBytes, timeout ? 32 : 0);
    } finally {
        if (!emitted) {
            socket.emit('close');
        }
        budget.close();
    }
}

describe('HTTP direct TLS connector ownership remediation', () => {
    it('waits for actual local socket close before lease release on caller cancellation during TLS', async () => { await ownedPendingTls(false); });
    it('waits for actual local socket close before lease release on the operation deadline during TLS', async () => { await ownedPendingTls(true); });

    it('waits for actual local socket close before lease release on successful HTTPS', async () => {
        await fixture('IP:127.0.0.1', async f => {
            let client: Client | undefined;
            const counts: Array<number | undefined> = [];
            const gate = observedGate(() => client, counts);
            const budget = new HttpOperationBudget(2000);
            try {
                assert.deepEqual(await ownedJsonGet(gate, budget, () => {
                    client = createDirectHttpsClient(f.origin, { ca: f.ca }, budget);
                    return client;
                }, '/', 32, 1000), { statusCode: 200, value: { ok: true } });
                assert.deepEqual(counts, [0]);
                assert.equal(f.requests(), 1);
                assert.equal(gate.snapshot().reserved.exchanges, 0);
            } finally {
                budget.close();
                await client?.destroy();
            }
        });
    });

    it('holds a lease until a controlled delayed close event even when dispatcher destroy resolves', async () => { await controlledClose(false); });
    it('retains the failed lease when local close misses the teardown bound despite late close', async () => { await controlledClose(true); });

    it('fails closed if a connector does not return a socket', async () => {
        const owner = new DirectHttpsSocketOwner();
        const gate = new TransportResourceGate({ exchanges: 1, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });
        const budget = new HttpOperationBudget(1000);
        const dispatcher = { close: async (): Promise<void> => {}, destroy: async (): Promise<void> => {} };
        try {
            await assert.rejects(ownedJsonExchangeGet(gate, budget, () => ({
                get: async () => { owner.connect(() => undefined); throw new Error('unreachable'); },
                close: () => owner.finish(dispatcher, false),
                destroy: () => owner.finish(dispatcher, true)
            }), '/', 32, 1000), { primary: 'operation-failed', failedOwners: 1 });
            assert.equal(gate.snapshot().reserved.exchanges, 1);
            assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);
        } finally {
            budget.close();
        }
    });
});

function phaseGate(): TransportResourceGate {
    return new TransportResourceGate({ exchanges: 1, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });
}

function phaseEmpty(gate: TransportResourceGate): void {
    assert.equal(gate.snapshot().reserved.exchanges, 0);
    assert.equal(gate.snapshot().reserved.kubeResponseBytes, 0);
    assert.equal(gate.snapshot().waiting, 0);
}

const phaseLimits: PhaseLimits = { connect: 1000, headers: 1000, bodyIdle: 1000 };

async function phasedFailure(
    f: Fixture, primary: string, limits: PhaseLimits,
    duration = 2000, caller?: AbortSignal, trust: DirectHttpsTrust = { ca: f.ca }, byteLimit = 32
): Promise<void> {
    const gate = phaseGate();
    const budget = new HttpOperationBudget(duration, undefined, caller);
    try {
        await assert.rejects(ownedPhasedDirectJsonGet(gate, budget, f.origin, trust, '/', byteLimit, 1000, limits),
            (error: unknown) => error instanceof Error && !error.message.includes('synthetic-secret') &&
                error.cause === undefined && (error as { primary?: string }).primary === primary &&
                (error as { failedOwners?: number }).failedOwners === 0);
        phaseEmpty(gate);
    } finally {
        budget.close();
    }
}

describe('HTTP active verified direct phase integration', () => {
    it('classifies a stalled actual TLS handshake as connect timeout and quiesces the owner', async () => {
        const gate = phaseGate();
        const budget = new HttpOperationBudget(1500);
        const peers = new Set<Socket>();
        let connections = 0;
        let hello = false;
        const server = createTcpServer(socket => {
            connections++;
            peers.add(socket);
            socket.on('error', () => {});
            socket.once('close', () => peers.delete(socket));
            socket.once('data', chunk => { hello = chunk.length > 0 && chunk[0] === 22; });
        });
        await new Promise<void>(resolve => server.listen(0, '127.0.0.1', resolve));
        try {
            const origin = 'https://127.0.0.1:' + (server.address() as AddressInfo).port;
            await assert.rejects(ownedPhasedDirectJsonGet(gate, budget, origin, {}, '/', 32, 1000,
                { ...phaseLimits, connect: 150 }), { primary: 'connect-timeout', failedOwners: 0 });
            assert.equal(hello, true);
            assert.equal(connections, 1);
            phaseEmpty(gate);
            for (let i = 0; i < 50 && peers.size !== 0; i++) {
                await delay(10);
            }
            assert.equal(peers.size, 0);
        } finally {
            budget.close();
            for (const socket of peers) {
                socket.destroy();
            }
            await new Promise<void>((resolve, reject) => server.close(error => error ? reject(error) : resolve()));
        }
    });

    it('classifies a stalled actual response before headers as headers timeout', async () => {
        await fixture('IP:127.0.0.1', async f => {
            await phasedFailure(f, 'headers-timeout', { ...phaseLimits, headers: 150 });
            assert.equal(f.requests(), 1);
        }, () => {});
    });

    it('classifies a stalled actual response body as body idle timeout', async () => {
        await fixture('IP:127.0.0.1', async f => {
            await phasedFailure(f, 'body-idle-timeout', { ...phaseLimits, bodyIdle: 150 });
            assert.equal(f.requests(), 1);
        }, (_req, res) => { res.write('{"ok":'); });
    });

    it('resets body idle on positive actual body progress and completes the JSON', async () => {
        let chunks = 0;
        await fixture('IP:127.0.0.1', async f => {
            const gate = phaseGate();
            const budget = new HttpOperationBudget(2500);
            try {
                assert.deepEqual(await ownedPhasedDirectJsonGet(gate, budget, f.origin, { ca: f.ca },
                    '/', 32, 1000, { ...phaseLimits, bodyIdle: 250 }), { statusCode: 200, value: { ok: true } });
                assert.equal(chunks, 4);
                assert.equal(f.requests(), 1);
                phaseEmpty(gate);
            } finally {
                budget.close();
            }
        }, (_req, res) => {
            res.write('{"ok":');
            const timer = setInterval(() => {
                chunks++;
                if (chunks === 4) {
                    clearInterval(timer);
                    res.end('true}');
                } else {
                    res.write(' ');
                }
            }, 100);
            res.once('close', () => clearInterval(timer));
        });
    });

    it('preserves caller cancellation before headers without exposing the abort reason', async () => {
        const caller = new AbortController();
        await fixture('IP:127.0.0.1', async f => {
            await phasedFailure(f, 'cancelled', phaseLimits, 2000, caller.signal);
            assert.equal(f.requests(), 1);
        }, () => { caller.abort('synthetic-secret'); });
    });

    it('preserves the absolute operation deadline while the actual body is stalled', async () => {
        await fixture('IP:127.0.0.1', async f => {
            await phasedFailure(f, 'deadline', phaseLimits, 300);
            assert.equal(f.requests(), 1);
        }, (_req, res) => { res.write('{"ok":'); });
    });

    it('starts phase timing only after the queued exchange acquires its reservation', async () => {
        await fixture('IP:127.0.0.1', async f => {
            const gate = phaseGate();
            const hold = await gate.acquire({ exchanges: 1 });
            const budget = new HttpOperationBudget(2500);
            try {
                const work = ownedPhasedDirectJsonGet(gate, budget, f.origin, { ca: f.ca }, '/', 32, 1000,
                    { ...phaseLimits, connect: 200 });
                void work.catch(() => {});
                await delay(400);
                assert.equal(gate.snapshot().waiting, 1);
                assert.equal(f.requests(), 0);
                hold.release();
                assert.deepEqual(await work, { statusCode: 200, value: { ok: true } });
                assert.equal(f.requests(), 1);
                phaseEmpty(gate);
            } finally {
                hold.release();
                budget.close();
            }
        });
    });

    it('keeps TLS trust rejection terminal and does not dispatch HTTP', async () => {
        await fixture('IP:127.0.0.1', async f => {
            await phasedFailure(f, 'operation-failed', phaseLimits, 2000, undefined, {});
            assert.equal(f.requests(), 0);
        });
    });

    it('preserves decoded identity byte bounds and cleanup on the phased path', async () => {
        await fixture('IP:127.0.0.1', async f => {
            await phasedFailure(f, 'body-limit', phaseLimits, 2000, undefined, { ca: f.ca }, 4);
            assert.equal(f.requests(), 1);
        });
    });

    it('preserves invalid JSON classification after the body phase completes', async () => {
        await fixture('IP:127.0.0.1', async f => {
            await phasedFailure(f, 'invalid-json', phaseLimits);
            assert.equal(f.requests(), 1);
        }, (_req, res) => { res.end('synthetic-secret'); });
    });
});

describe('HTTP owned exchange deadline error precedence', () => {
    it('classifies a native transport error after monotonic expiry before the abort callback as deadline', async () => {
        const gate = phaseGate();
        const budget = new HttpOperationBudget(200);
        let delivered = false;
        try {
            await assert.rejects(ownedJsonExchangeGet(gate, budget, () => ({
                get: async () => {
                    const end = performance.now() + budget.remainingMs() + 5;
                    // Keep the timer callback pending until this rejection is observed.
                    while (performance.now() < end) { /* deliberate bounded fault control */ }
                    assert.equal(budget.signal.aborted, false);
                    delivered = true;
                    throw new errors.BodyTimeoutError();
                },
                close: async (): Promise<void> => {},
                destroy: async (): Promise<void> => {}
            }), '/', 32, 1000), { primary: 'deadline', failedOwners: 0 });
            assert.equal(delivered, true);
            phaseEmpty(gate);
        } finally {
            budget.close();
        }
    });

    it('does not reclassify a native transport error before monotonic expiry as deadline', async () => {
        const gate = phaseGate();
        const budget = new HttpOperationBudget(2000);
        let delivered = false;
        try {
            await assert.rejects(ownedJsonExchangeGet(gate, budget, () => ({
                get: async () => {
                    assert.ok(budget.remainingMs() > 0);
                    delivered = true;
                    throw new errors.BodyTimeoutError();
                },
                close: async (): Promise<void> => {},
                destroy: async (): Promise<void> => {}
            }), '/', 32, 1000), { primary: 'operation-failed', failedOwners: 0 });
            assert.equal(delivered, true);
            phaseEmpty(gate);
        } finally {
            budget.close();
        }
    });
});


describe('HTTP independent native timeout guards', () => {
    it('repeats short parent deadlines during pending direct TLS without native deadline caps', async () => {
        for (let i = 0; i < 3; i++) {
            await ownedPendingTls(true);
        }
    });
});


async function scopedPhaseAttempt(
    factory: ReturnType<typeof createKubernetesApiHttpsFactory>, primary?: string,
    limits: PhaseLimits = phaseLimits, duration = 2000, caller?: AbortSignal
): Promise<void> {
    const counts: Array<number | undefined> = [];
    let client: Client | undefined;
    const gate = observedGate(() => client, counts);
    const budget = new HttpOperationBudget(duration, undefined, caller);
    try {
        const operation = ownedPhasedKubernetesApiJsonGet(gate, budget, (parent, phase) => {
            client = factory(parent, phase);
            return client;
        }, '/', 32, 1000, limits);
        if (primary === undefined) {
            assert.deepEqual(await operation, { statusCode: 200, value: { ok: true } });
        } else {
            await assert.rejects(operation, (error: unknown) =>
                error instanceof Error && error.cause === undefined && !error.message.includes('synthetic-secret') &&
                (error as { primary?: string }).primary === primary &&
                (error as { failedOwners?: number }).failedOwners === 0);
        }
        assert.ok(client);
        assert.equal(pendingDirectHttpsSockets(client), 0);
        assert.deepEqual(counts, [0]);
        phaseEmpty(gate);
    } finally {
        budget.close();
        await client?.destroy();
    }
}

describe('HTTP active scoped Kubernetes API phase integration', () => {
    it('preserves verified default and explicit false on the phased API path', async () => {
        await fixture('IP:127.0.0.1', async f => {
            const warnings: string[] = [];
            for (const skip of [undefined, false]) {
                await scopedPhaseAttempt(createKubernetesApiHttpsFactory(f.origin, {}, skip,
                    msg => warnings.push(msg)), 'operation-failed');
                await scopedPhaseAttempt(createKubernetesApiHttpsFactory(f.origin, { ca: f.ca }, skip,
                    msg => warnings.push(msg)));
            }
            assert.equal(f.requests(), 2);
            assert.deepEqual(warnings, []);
        });
    });

    it('preserves one warning and immutable scoped exception without weakening the verified path', async () => {
        await fixture('DNS:localhost', async f => {
            const warnings: string[] = [];
            const trust = { serverName: 'wrong.invalid' };
            const factory = createKubernetesApiHttpsFactory(f.origin, trust, true, msg => warnings.push(msg));
            trust.serverName = 'changed.invalid';
            await scopedPhaseAttempt(factory);
            await scopedPhaseAttempt(factory);
            assert.deepEqual(f.names(), ['wrong.invalid', 'wrong.invalid']);
            await phasedFailure(f, 'operation-failed', phaseLimits, 2000, undefined, { ca: f.ca });
            assert.equal(f.requests(), 2);
            assert.deepEqual(warnings, ['Kubernetes API TLS certificate verification explicitly disabled']);
        });
    });

    it('preserves paired client authentication on the scoped phased path', async () => {
        await mutualFixture(async f => {
            const warnings: string[] = [];
            await scopedPhaseAttempt(createKubernetesApiHttpsFactory(f.origin, {
                clientCertificate: f.clientCertificate, clientKey: f.clientKey
            }, true, msg => warnings.push(msg)));
            assert.equal(f.requests(), 1);
            assert.deepEqual(f.identities(), ['fixture-client']);
            assert.equal(warnings.length, 1);
        });
    });

    it('classifies a silent TLS peer as connect timeout despite the scoped exception', async () => {
        const peers = new Set<Socket>();
        let hello = false;
        const server = createTcpServer(socket => {
            peers.add(socket);
            socket.on('error', () => {});
            socket.once('close', () => peers.delete(socket));
            socket.once('data', chunk => { hello = chunk.length > 0 && chunk[0] === 22; });
        });
        await new Promise<void>(resolve => server.listen(0, '127.0.0.1', resolve));
        try {
            const origin = 'https://127.0.0.1:' + (server.address() as AddressInfo).port;
            await scopedPhaseAttempt(createKubernetesApiHttpsFactory(origin, {}, true, () => {}),
                'connect-timeout', { ...phaseLimits, connect: 150 });
            assert.equal(hello, true);
            for (let i = 0; i < 50 && peers.size !== 0; i++) {
                await delay(10);
            }
            assert.equal(peers.size, 0);
        } finally {
            for (const socket of peers) {
                socket.destroy();
            }
            await new Promise<void>((resolve, reject) => server.close(error => error ? reject(error) : resolve()));
        }
    });

    it('classifies stalled headers on the scoped phased path', async () => {
        await fixture('IP:127.0.0.1', async f => {
            await scopedPhaseAttempt(createKubernetesApiHttpsFactory(f.origin, {}, true, () => {}),
                'headers-timeout', { ...phaseLimits, headers: 150 });
            assert.equal(f.requests(), 1);
        }, () => {});
    });

    it('classifies stalled body progress on the scoped phased path', async () => {
        await fixture('IP:127.0.0.1', async f => {
            await scopedPhaseAttempt(createKubernetesApiHttpsFactory(f.origin, {}, true, () => {}),
                'body-idle-timeout', { ...phaseLimits, bodyIdle: 150 });
            assert.equal(f.requests(), 1);
        }, (_req, res) => { res.write('{"ok":'); });
    });

    it('resets the scoped body idle timer on positive consumed bytes', async () => {
        let chunks = 0;
        await fixture('IP:127.0.0.1', async f => {
            await scopedPhaseAttempt(createKubernetesApiHttpsFactory(f.origin, {}, true, () => {}),
                undefined, { ...phaseLimits, bodyIdle: 250 }, 2500);
            assert.equal(chunks, 4);
        }, (_req, res) => {
            res.write('{"ok":');
            const timer = setInterval(() => {
                chunks++;
                if (chunks === 4) {
                    clearInterval(timer);
                    res.end('true}');
                } else {
                    res.write(' ');
                }
            }, 100);
            res.once('close', () => clearInterval(timer));
        });
    });

    it('preserves caller cancellation on the scoped phased path', async () => {
        const caller = new AbortController();
        await fixture('IP:127.0.0.1', async f => {
            await scopedPhaseAttempt(createKubernetesApiHttpsFactory(f.origin, {}, true, () => {}),
                'cancelled', phaseLimits, 2000, caller.signal);
            assert.equal(f.requests(), 1);
        }, () => { caller.abort('synthetic-secret'); });
    });

    it('preserves the parent deadline on the scoped phased path', async () => {
        await fixture('IP:127.0.0.1', async f => {
            await scopedPhaseAttempt(createKubernetesApiHttpsFactory(f.origin, {}, true, () => {}),
                'deadline', phaseLimits, 300);
            assert.equal(f.requests(), 1);
        }, (_req, res) => { res.write('{"ok":'); });
    });
});


async function sameOriginScopedIsolation(cancel: boolean): Promise<void> {
    const caller = new AbortController();
    const gate = new TransportResourceGate({ exchanges: 2, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });
    let requests = 0;
    let finishHealthy: (() => void) | undefined;
    let stalledArrived = false;
    await fixture('IP:127.0.0.1', async f => {
        const warnings: string[] = [];
        const factory = createKubernetesApiHttpsFactory(f.origin, {}, true, msg => warnings.push(msg));
        const firstBudget = new HttpOperationBudget(3500, undefined, caller.signal);
        const secondBudget = new HttpOperationBudget(3500);
        let firstClient: Client | undefined;
        let secondClient: Client | undefined;
        const first = ownedPhasedKubernetesApiJsonGet(gate, firstBudget, (parent, phase) => {
            firstClient = factory(parent, phase);
            return firstClient;
        }, '/stall', 32, 1000, { ...phaseLimits, headers: cancel ? 2500 : 500 });
        const second = ownedPhasedKubernetesApiJsonGet(gate, secondBudget, (parent, phase) => {
            secondClient = factory(parent, phase);
            return secondClient;
        }, '/healthy', 32, 1000, { ...phaseLimits, headers: 2500 });
        const failed = assert.rejects(first, { primary: cancel ? 'cancelled' : 'headers-timeout', failedOwners: 0 });
        void failed.catch(() => {});
        void second.catch(() => {});
        try {
            await failed;
            assert.equal(requests, 2);
            assert.equal(stalledArrived, true);
            assert.ok(firstClient && secondClient && finishHealthy);
            assert.notEqual(firstClient, secondClient);
            assert.equal(firstClient.destroyed, true);
            assert.equal(pendingDirectHttpsSockets(firstClient), 0);
            assert.equal(secondClient.destroyed, false);
            assert.equal(pendingDirectHttpsSockets(secondClient), 1);
            assert.equal(secondBudget.signal.aborted, false);
            assert.equal(gate.snapshot().reserved.exchanges, 1);
            assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);
            finishHealthy();
            assert.deepEqual(await second, { statusCode: 200, value: { ok: true } });
            assert.equal(pendingDirectHttpsSockets(secondClient), 0);
            assert.deepEqual(warnings, ['Kubernetes API TLS certificate verification explicitly disabled']);
            phaseEmpty(gate);
        } finally {
            firstBudget.close();
            secondBudget.close();
            await Promise.allSettled([first, second, failed]);
            await firstClient?.destroy();
            await secondClient?.destroy();
        }
    }, (req, res) => {
        requests++;
        if (req.url === '/stall') {
            stalledArrived = true;
        } else if (req.url === '/healthy') {
            finishHealthy = () => res.end('{"ok":true}');
        } else {
            res.writeHead(404).end();
        }
        if (cancel && stalledArrived && finishHealthy !== undefined) {
            caller.abort('synthetic-secret');
        }
    });
}

describe('HTTP concurrent same-origin scoped direct phase isolation', () => {
    it('isolates caller cancellation while another exchange on the same factory remains active', async () => {
        await sameOriginScopedIsolation(true);
    });

    it('isolates headers timeout while another exchange on the same factory remains active', async () => {
        await sameOriginScopedIsolation(false);
    });
});


async function mixedTrustIsolation(wrongIdentity: boolean): Promise<void> {
    const gate = new TransportResourceGate({ exchanges: 2, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });
    let notify!: () => void;
    const arrived = new Promise<void>(resolve => { notify = resolve; });
    let finishScoped: (() => void) | undefined;
    const paths: string[] = [];
    await fixture('IP:127.0.0.1', async f => {
        const warnings: string[] = [];
        const factory = createKubernetesApiHttpsFactory(f.origin, {}, true, msg => warnings.push(msg));
        const scopedBudget = new HttpOperationBudget(3500);
        const verifiedBudget = new HttpOperationBudget(2500);
        let scopedClient: Client | undefined;
        const scoped = ownedPhasedKubernetesApiJsonGet(gate, scopedBudget, (parent, phase) => {
            scopedClient = factory(parent, phase);
            return scopedClient;
        }, '/scoped', 32, 1000, { ...phaseLimits, headers: 2500 });
        void scoped.catch(() => {});
        try {
            await Promise.race([arrived, scoped.then(() => { throw new Error('unexpected early completion'); })]);
            assert.ok(scopedClient && finishScoped);
            const trust = wrongIdentity ? { ca: f.ca, serverName: 'wrong.invalid' } : {};
            await assert.rejects(ownedPhasedDirectJsonGet(gate, verifiedBudget, f.origin, trust,
                '/verified', 32, 1000), { primary: 'operation-failed', failedOwners: 0 });
            assert.deepEqual(paths, ['/scoped']);
            assert.equal(scopedClient.destroyed, false);
            assert.equal(pendingDirectHttpsSockets(scopedClient), 1);
            assert.equal(scopedBudget.signal.aborted, false);
            assert.equal(gate.snapshot().reserved.exchanges, 1);
            assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);
            finishScoped();
            assert.deepEqual(await scoped, { statusCode: 200, value: { ok: true } });
            assert.equal(pendingDirectHttpsSockets(scopedClient), 0);
            assert.deepEqual(warnings, ['Kubernetes API TLS certificate verification explicitly disabled']);
            phaseEmpty(gate);
        } finally {
            scopedBudget.close();
            verifiedBudget.close();
            await Promise.allSettled([scoped]);
            await scopedClient?.destroy();
        }
    }, (req, res) => {
        paths.push(req.url ?? '');
        if (req.url === '/scoped') {
            finishScoped = () => res.end('{"ok":true}');
            notify();
        } else {
            res.end('{"ok":true}');
        }
    });
}

describe('HTTP concurrent verified and scoped direct phase isolation', () => {
    it('rejects an untrusted verified peer while the scoped exception remains active', async () => {
        await mixedTrustIsolation(false);
    });

    it('rejects a wrong verified identity while the scoped exception remains active', async () => {
        await mixedTrustIsolation(true);
    });

    it('keeps a trusted verified exchange active after scoped caller cancellation', async () => {
        const gate = new TransportResourceGate({ exchanges: 2, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });
        const caller = new AbortController();
        let notify!: () => void;
        const arrived = new Promise<void>(resolve => { notify = resolve; });
        let finishVerified: (() => void) | undefined;
        const paths: string[] = [];
        await fixture('IP:127.0.0.1', async f => {
            const warnings: string[] = [];
            const factory = createKubernetesApiHttpsFactory(f.origin, {}, true, msg => warnings.push(msg));
            const verifiedBudget = new HttpOperationBudget(3500);
            const scopedBudget = new HttpOperationBudget(2500, undefined, caller.signal);
            let scopedClient: Client | undefined;
            const verified = ownedPhasedDirectJsonGet(gate, verifiedBudget, f.origin, { ca: f.ca },
                '/verified', 32, 1000, { ...phaseLimits, headers: 2500 });
            void verified.catch(() => {});
            try {
                await Promise.race([arrived, verified.then(() => { throw new Error('unexpected early completion'); })]);
                assert.ok(finishVerified);
                await assert.rejects(ownedPhasedKubernetesApiJsonGet(gate, scopedBudget, (parent, phase) => {
                    scopedClient = factory(parent, phase);
                    return scopedClient;
                }, '/scoped', 32, 1000), { primary: 'cancelled', failedOwners: 0 });
                assert.ok(scopedClient);
                assert.equal(scopedClient.destroyed, true);
                assert.equal(pendingDirectHttpsSockets(scopedClient), 0);
                assert.equal(verifiedBudget.signal.aborted, false);
                assert.deepEqual(paths, ['/verified', '/scoped']);
                assert.equal(gate.snapshot().reserved.exchanges, 1);
                assert.equal(gate.snapshot().reserved.kubeResponseBytes, 32);
                finishVerified();
                assert.deepEqual(await verified, { statusCode: 200, value: { ok: true } });
                assert.deepEqual(warnings, ['Kubernetes API TLS certificate verification explicitly disabled']);
                phaseEmpty(gate);
            } finally {
                verifiedBudget.close();
                scopedBudget.close();
                await Promise.allSettled([verified]);
                await scopedClient?.destroy();
            }
        }, (req, res) => {
            paths.push(req.url ?? '');
            if (req.url === '/verified') {
                finishVerified = () => res.end('{"ok":true}');
                notify();
            } else if (req.url === '/scoped') {
                caller.abort('synthetic-secret');
            } else {
                res.writeHead(404).end();
            }
        });
    });
});


async function queuedScopedBoundary(cancel: boolean): Promise<void> {
    await fixture('IP:127.0.0.1', async f => {
        const gate = phaseGate();
        const hold = await gate.acquire({ exchanges: 1 });
        const caller = new AbortController();
        const budget = new HttpOperationBudget(cancel ? 2000 : 300, undefined, caller.signal);
        const factory = createKubernetesApiHttpsFactory(f.origin, { ca: f.ca }, false, () => {
            assert.fail('unexpected warning');
        });
        let constructions = 0;
        const work = ownedPhasedKubernetesApiJsonGet(gate, budget, (parent, phase) => {
            constructions++;
            return factory(parent, phase);
        }, '/', 32, 1000, { ...phaseLimits, connect: 100 });
        void work.catch(() => {});
        try {
            assert.equal(gate.snapshot().waiting, 1);
            if (cancel) {
                caller.abort('synthetic-secret');
            }
            await assert.rejects(work, { primary: cancel ? 'cancelled' : 'deadline', failedOwners: 0 });
            assert.equal(constructions, 0);
            assert.equal(f.requests(), 0);
            assert.equal(gate.snapshot().waiting, 0);
            assert.equal(gate.snapshot().reserved.exchanges, 1);
            assert.equal(gate.snapshot().reserved.kubeResponseBytes, 0);
        } finally {
            hold.release();
            budget.close();
            await Promise.allSettled([work]);
        }
        phaseEmpty(gate);
    });
}

describe('HTTP actual direct phase boundaries', () => {
    it('does not construct a scoped client when the parent deadline expires in the queue', async () => {
        await queuedScopedBoundary(false);
    });

    it('does not construct a scoped client on caller cancellation in the queue', async () => {
        await queuedScopedBoundary(true);
    });

    it('does not treat informational response headers as final headers', async () => {
        await fixture('IP:127.0.0.1', async f => {
            await phasedFailure(f, 'headers-timeout', { ...phaseLimits, headers: 200, bodyIdle: 1000 });
            assert.equal(f.requests(), 1);
        }, (_req, res) => { res.writeProcessing(); });
    });

    it('accepts a final scoped JSON response after informational headers', async () => {
        await fixture('IP:127.0.0.1', async f => {
            await scopedPhaseAttempt(createKubernetesApiHttpsFactory(f.origin, { ca: f.ca }, false,
                () => { assert.fail('unexpected warning'); }));
            assert.equal(f.requests(), 1);
        }, (_req, res) => {
            res.writeProcessing();
            res.end('{"ok":true}');
        });
    });

    it('does not extend the parent deadline with recurring positive scoped body progress', async () => {
        let chunks = 0;
        await fixture('IP:127.0.0.1', async f => {
            await scopedPhaseAttempt(createKubernetesApiHttpsFactory(f.origin, { ca: f.ca }, false,
                () => { assert.fail('unexpected warning'); }), 'deadline',
                { ...phaseLimits, bodyIdle: 250 }, 650);
            assert.equal(f.requests(), 1);
            assert.ok(chunks >= 2);
        }, (_req, res) => {
            res.write('{"ok":');
            const timer = setInterval(() => {
                chunks++;
                res.write(' ');
            }, 70);
            res.once('close', () => clearInterval(timer));
        });
    });
});
