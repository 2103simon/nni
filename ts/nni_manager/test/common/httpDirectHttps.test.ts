// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { strict as assert } from 'node:assert';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { createServer } from 'node:https';
import { AddressInfo } from 'node:net';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { describe, it } from 'mocha';
import { Client } from 'undici';

import { createDirectHttpsClient, DirectHttpsTrust } from '../../common/httpDirectHttps';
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
