// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { SqliteWorker } from '../../core/sqliteWorker';

describe('core/sqliteWorker', () => {
    let dir: string;
    let file: string;
    const clients: SqliteWorker[] = [];

    function open(schema?: string): SqliteWorker {
        const client = new SqliteWorker(file, schema);
        clients.push(client);
        return client;
    }

    beforeEach(() => {
        dir = fs.mkdtempSync(path.join(os.tmpdir(), 'nni-sqlite-worker-'));
        file = path.join(dir, 'database # % with spaces.sqlite');
    });

    afterEach(async () => {
        try {
            for (const client of clients.splice(0)) {
                // Test cleanup also handles assertions that fail before normal close.
                if (client['worker'].threadId !== -1) {
                    await client['worker'].terminate();
                }
            }
        } finally {
            fs.rmSync(dir, { recursive: true, force: true });
        }
    });

    it('orders concurrent submissions and preserves NULL and request identity', async () => {
        const client = open('create table metrics (sequence integer, data text)');
        await client.ready;
        const first = client.run('insert into metrics values (?,?)', [0, undefined]);
        const read = client.all('select * from metrics order by sequence');
        const second = client.run('insert into metrics values (?,?)', [1, '"42.5"']);
        const last = client.all('select * from metrics order by sequence');
        const [, intermediate, , final] = await Promise.all([first, read, second, last]);
        assert.deepEqual(intermediate, [{ sequence: 0, data: null }]);
        assert.deepEqual(final, [{ sequence: 0, data: null }, { sequence: 1, data: '"42.5"' }]);
        await client.close();
    });

    it('preserves legacy int32, real, text and NULL binding semantics', async () => {
        const cases: [number | string | null | undefined, string, string | null][] = [
            [null, 'null', null],
            [undefined, 'null', null],
            [0, 'integer', '0'],
            [1, 'integer', '1'],
            [2, 'integer', '2'],
            [3, 'integer', '3'],
            [4, 'integer', '4'],
            [5, 'integer', '5'],
            [-1, 'integer', '-1'],
            [42, 'integer', '42'],
            [1.5, 'real', '1.5'],
            [2147483647, 'integer', '2147483647'],
            [2147483648, 'real', '2147483648.0'],
            [-2147483648, 'integer', '-2147483648'],
            [-2147483649, 'real', '-2147483649.0'],
            [Number.MAX_SAFE_INTEGER, 'real', '9007199254740991.0'],
            [Number.MIN_SAFE_INTEGER, 'real', '-9007199254740991.0'],
            ['0', 'text', '0'],
            ['0.0', 'text', '0.0'],
            ['1', 'text', '1'],
            ['001', 'text', '001'],
            ['1.5', 'text', '1.5'],
            ['custom-parameter', 'text', 'custom-parameter']
        ];
        const client = open('create table probe (value text)');
        await client.ready;
        for (const [input, bindingType] of cases) {
            assert.deepStrictEqual(await client.all('select typeof(?) as bindingType', [input]), [{ bindingType }]);
            await client.run('insert into probe values (?)', [input]);
        }
        const expected = cases.map(([, , value]) => ({ value }));
        assert.deepStrictEqual(await client.all('select value from probe order by rowid'), expected);
        await client.close();
        const resumed = open();
        await resumed.ready;
        assert.deepStrictEqual(await resumed.all('select value from probe order by rowid'), expected);
        await resumed.close();
    });

    it('rejects a SQL failure without losing subsequent requests', async () => {
        const client = open('create table metrics (sequence integer)');
        await client.ready;
        const failed = assert.rejects(client.all('select * from nonexistent_table'), { code: 'ERR_SQLITE_ERROR' });
        const good = client.run('insert into metrics values (?)', [1]);
        await Promise.all([failed, good]);
        assert.deepEqual(await client.all('select * from metrics'), [{ sequence: 1 }]);
        await client.close();
    });

    it('drains accepted requests, rejects new work and reopens existing data', async () => {
        const client = open('create table metrics (sequence integer)');
        await client.ready;
        const write = client.run('insert into metrics values (?)', [1]);
        const read = client.all('select * from metrics');
        const close = client.close();
        assert.equal(client.close(), close);
        await assert.rejects(client.all('select * from metrics'), /not open/);
        const [, rows] = await Promise.all([write, read, close]);
        assert.deepEqual(rows, [{ sequence: 1 }]);
        await assert.rejects(client.all('select * from metrics'), /not open/);
        const resumed = open();
        await resumed.ready;
        assert.deepEqual(await resumed.all('select * from metrics'), rows);
        assert.deepEqual(await resumed.all('PRAGMA integrity_check'), [{ integrity_check: 'ok' }]);
        await resumed.close();
    });

    it('rejects missing writable resume without creating a file', async () => {
        const client = open();
        await assert.rejects(client.ready, { code: 'ERR_SQLITE_ERROR' });
        await assert.rejects(client.close(), { code: 'ERR_SQLITE_ERROR' });
        assert.deepEqual(fs.readdirSync(dir), []);
    });

    it('propagates schema initialization failure', async () => {
        const client = open('create table invalid syntax');
        await assert.rejects(client.ready, { code: 'ERR_SQLITE_ERROR' });
        await assert.rejects(client.close(), { code: 'ERR_SQLITE_ERROR' });
    });

    it('rejects outstanding requests on unexpected worker exit and does not replay writes', async () => {
        const client = open('create table metrics (sequence integer)');
        await client.ready;
        await client.run('insert into metrics values (?)', [1]);
        // Simulate requests accepted by the client but lost before delivery.
        // This makes pending-request rejection deterministic, not a race with SQL execution.
        const worker = client['worker'];
        const postMessage = worker.postMessage;
        let dropped = 0;
        worker.postMessage = (): void => { dropped++; };
        const results = Promise.allSettled([
            client.all('select * from metrics'),
            client.run('insert into metrics values (?)', [2])
        ]);
        worker.postMessage = postMessage;
        assert.equal(dropped, 2);
        assert.equal(client['pending'].size, 2);
        await worker.terminate();
        for (const result of await results) {
            assert.equal(result.status, 'rejected');
        }
        await assert.rejects(client.all('select * from metrics'));
        await assert.rejects(client.close());
        const resumed = open();
        await resumed.ready;
        assert.deepEqual(await resumed.all('select * from metrics'), [{ sequence: 1 }]);
        await resumed.close();
    });

    it('can close while initialization is in progress', async () => {
        const client = open('create table metrics (sequence integer)');
        const close = client.close();
        await assert.rejects(client.all('select * from metrics'), /not open/);
        await Promise.all([client.ready, close]);
    });
});
