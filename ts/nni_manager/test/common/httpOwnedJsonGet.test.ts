// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { strict as assert } from 'node:assert';
import { createServer, RequestListener } from 'node:http';
import { AddressInfo } from 'node:net';
import { describe, it } from 'mocha';
import { Client } from 'undici';

import { HttpOperationBudget } from '../../common/httpOperationBudget';
import { TransportResourceGate } from '../../common/httpResourceGate';
import { ownedJsonGet } from '../../common/httpOwnedJsonGet';

function resources(): TransportResourceGate {
    return new TransportResourceGate({ exchanges: 1, azureBytes: 64, kubeRequestBytes: 64, kubeResponseBytes: 64 });
}

async function fixture(handler: RequestListener, test: (factory: () => Client) => Promise<void>): Promise<void> {
    const server = createServer(handler);
    await new Promise<void>(resolve => server.listen(0, '127.0.0.1', resolve));
    const origin = 'http://127.0.0.1:' + (server.address() as AddressInfo).port;
    try {
        await test(() => new Client(origin, { pipelining: 0, headersTimeout: 1000, bodyTimeout: 1000 }));
    } finally {
        server.closeAllConnections();
        await new Promise<void>((resolve, reject) => server.close(error => error ? reject(error) : resolve()));
    }
}

function empty(gate: TransportResourceGate): void {
    assert.equal(gate.snapshot().reserved.exchanges, 0);
    assert.equal(gate.snapshot().reserved.kubeResponseBytes, 0);
    assert.equal(gate.snapshot().waiting, 0);
}

describe('HTTP owned Undici JSON GET', () => {
    it('reads an exact-limit real response and closes the dedicated client', async () => {
        let requests = 0;
        await fixture((req, res) => {
            requests++;
            assert.equal(req.method, 'GET');
            assert.equal(req.url, '/resource');
            res.end('{"a":1}');
        }, async factory => {
            const gate = resources();
            const budget = new HttpOperationBudget(2000);
            let client: Client | undefined;
            try {
                const result = await ownedJsonGet(gate, budget, () => { client = factory(); return client; },
                    '/resource', 7, 1000);
                assert.deepEqual(result, { statusCode: 200, value: { a: 1 } });
                assert.equal(client?.closed, true);
                assert.equal(requests, 1);
                empty(gate);
            } finally {
                budget.close();
                await client?.destroy();
            }
        });
    });

    it('bounds and parses non-success response bodies by the same rules', async () => {
        await fixture((_req, res) => {
            res.statusCode = 403;
            res.end('{"denied":true}');
        }, async factory => {
            const gate = resources();
            const budget = new HttpOperationBudget(2000);
            try {
                assert.deepEqual(await ownedJsonGet(gate, budget, factory, '/', 32, 1000),
                    { statusCode: 403, value: { denied: true } });
                empty(gate);
            } finally {
                budget.close();
            }
        });
    });

    it('rejects oversized real response bytes and destroys the owner', async () => {
        await fixture((_req, res) => { res.end('{"a":1}'); }, async factory => {
            const gate = resources();
            const budget = new HttpOperationBudget(2000);
            let client: Client | undefined;
            try {
                await assert.rejects(ownedJsonGet(gate, budget, () => { client = factory(); return client; },
                    '/', 6, 1000), { primary: 'body-limit', failedOwners: 0 });
                assert.equal(client?.destroyed, true);
                empty(gate);
            } finally {
                budget.close();
                await client?.destroy();
            }
        });
    });

    it('rejects malformed JSON without retaining response content', async () => {
        await fixture((_req, res) => { res.end('synthetic-secret'); }, async factory => {
            const gate = resources();
            const budget = new HttpOperationBudget(2000);
            try {
                await assert.rejects(ownedJsonGet(gate, budget, factory, '/', 32, 1000),
                    (error: unknown) => error instanceof Error && !error.message.includes('synthetic-secret') &&
                        error.cause === undefined && (error as { primary?: string }).primary === 'invalid-json');
                empty(gate);
            } finally {
                budget.close();
            }
        });
    });

    it('rejects unsupported content encoding before handing off the response', async () => {
        await fixture((_req, res) => {
            res.setHeader('content-encoding', 'gzip');
            res.end('not-decoded');
        }, async factory => {
            const gate = resources();
            const budget = new HttpOperationBudget(2000);
            let client: Client | undefined;
            try {
                await assert.rejects(ownedJsonGet(gate, budget, () => { client = factory(); return client; },
                    '/', 32, 1000), { primary: 'operation-failed', failedOwners: 0 });
                assert.equal(client?.destroyed, true);
                empty(gate);
            } finally {
                budget.close();
                await client?.destroy();
            }
        });
    });

    it('does not follow a redirect or issue an additional request', async () => {
        let requests = 0;
        await fixture((_req, res) => {
            requests++;
            res.statusCode = 302;
            res.setHeader('location', '/other');
            res.end('null');
        }, async factory => {
            const gate = resources();
            const budget = new HttpOperationBudget(2000);
            try {
                assert.deepEqual(await ownedJsonGet(gate, budget, factory, '/', 16, 1000),
                    { statusCode: 302, value: null });
                assert.equal(requests, 1);
                empty(gate);
            } finally {
                budget.close();
            }
        });
    });

    it('cancels before response headers and quiesces the actual dispatcher', async () => {
        const caller = new AbortController();
        let requests = 0;
        await fixture(() => { requests++; caller.abort('synthetic-secret'); }, async factory => {
            const gate = resources();
            const budget = new HttpOperationBudget(2000, undefined, caller.signal);
            try {
                await assert.rejects(ownedJsonGet(gate, budget, factory, '/', 16, 1000),
                    { primary: 'cancelled', failedOwners: 0 });
                assert.equal(requests, 1);
                empty(gate);
            } finally {
                budget.close();
            }
        });
    });

    it('cancels a queued exchange before creating any dispatcher', async () => {
        const gate = resources();
        const hold = await gate.acquire({ exchanges: 1 });
        const caller = new AbortController();
        const budget = new HttpOperationBudget(2000, undefined, caller.signal);
        let created = 0;
        try {
            const waiting = assert.rejects(ownedJsonGet(gate, budget, () => {
                created++;
                throw new Error('unexpected factory');
            }, '/', 16, 1000), { primary: 'cancelled', failedOwners: 0 });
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

    it('releases the lease if the client factory fails before dispatch', async () => {
        const gate = resources();
        const budget = new HttpOperationBudget(2000);
        try {
            await assert.rejects(ownedJsonGet(gate, budget, () => { throw new Error('synthetic-secret'); },
                '/', 16, 1000), { primary: 'operation-failed', failedOwners: 0 });
            empty(gate);
        } finally {
            budget.close();
        }
    });

    it('does not dispatch if cancellation occurs during client creation', async () => {
        const caller = new AbortController();
        let requests = 0;
        await fixture((_req, res) => { requests++; res.end('null'); }, async factory => {
            const gate = resources();
            const budget = new HttpOperationBudget(2000, undefined, caller.signal);
            let client: Client | undefined;
            try {
                await assert.rejects(ownedJsonGet(gate, budget, () => {
                    client = factory();
                    caller.abort('synthetic-secret');
                    return client;
                }, '/', 16, 1000), { primary: 'cancelled', failedOwners: 0 });
                assert.equal(requests, 0);
                assert.equal(client?.destroyed, true);
                empty(gate);
            } finally {
                budget.close();
                await client?.destroy();
            }
        });
    });

    it('aborts an unfinished real body at the operation deadline', async () => {
        let requests = 0;
        await fixture((_req, res) => {
            requests++;
            res.write('{"a":');
        }, async factory => {
            const gate = resources();
            const budget = new HttpOperationBudget(500);
            try {
                await assert.rejects(ownedJsonGet(gate, budget, factory, '/', 16, 1000),
                    { primary: 'deadline', failedOwners: 0 });
                assert.equal(requests, 1);
                empty(gate);
            } finally {
                budget.close();
            }
        });
    });
});
