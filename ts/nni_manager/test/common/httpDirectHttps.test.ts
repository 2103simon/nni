// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { strict as assert } from 'node:assert';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { createServer } from 'node:https';
import { AddressInfo } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { TLSSocket } from 'node:tls';
import { describe, it } from 'mocha';
import { Client } from 'undici';

import { createDirectHttpsClient, createKubernetesApiHttpsFactory, DirectHttpsTrust } from '../../common/httpDirectHttps';
import { HttpOperationBudget } from '../../common/httpOperationBudget';
import { ownedJsonGet } from '../../common/httpOwnedJsonGet';
import { TransportResourceGate } from '../../common/httpResourceGate';

interface Fixture {
    origin: string;
    ca: string;
    requests: () => number;
    names: () => string[];
}

async function fixture(san: string, test: (fixture: Fixture) => Promise<void>): Promise<void> {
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
        const server = createServer({ key: readFileSync(key), cert: ca }, (_req, res) => {
            requests++;
            res.end('{"ok":true}');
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
