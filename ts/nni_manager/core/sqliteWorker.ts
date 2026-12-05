// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'node:assert';
import { DatabaseSync, SQLInputValue, SQLOutputValue } from 'node:sqlite';
import { pathToFileURL } from 'node:url';
import { isMainThread, parentPort, Worker, workerData } from 'node:worker_threads';

type Row = Record<string, SQLOutputValue>;
type Binding = SQLInputValue | undefined;
type Operation = 'run' | 'all' | 'close';
type State = 'starting' | 'open' | 'closing' | 'closed' | 'failed';

interface Request {
    id: number;
    op: Operation;
    sql?: string;
    args?: Binding[];
}

interface WorkerError {
    message: string;
    name: string;
    code?: string;
    errcode?: number;
    errstr?: string;
}

type Response =
    | { id: number; ok: true; rows: Row[] }
    | { id: number; ok: false; error: WorkerError };

interface Pending {
    op?: Operation;
    resolve: (rows: Row[]) => void;
    reject: (error: Error) => void;
}

function serializeError(error: unknown): WorkerError {
    if (!(error instanceof Error)) {
        return { name: 'Error', message: String(error) };
    }
    const sqliteError = error as Error & { code?: string; errcode?: number; errstr?: string };
    return {
        name: error.name, message: error.message, code: sqliteError.code,
        errcode: sqliteError.errcode, errstr: sqliteError.errstr
    };
}

function deserializeError(error: WorkerError): Error {
    return Object.assign(new Error(error.message), error);
}

function normalizeBinding(value: Binding): SQLInputValue {
    if (value === undefined) {
        return null;
    }
    // node-sqlite3 binds signed int32 numbers as INTEGER, other numbers as REAL.
    // node:sqlite binds JS numbers as REAL; BigInt preserves INTEGER binding and
    // therefore the legacy TEXT-affinity representation (e.g. parameter ID "0").
    if (typeof value === 'number' && Number.isInteger(value) && value >= -2147483648 && value <= 2147483647) {
        return BigInt(value);
    }
    return value;
}

function serve(file: string, schema: string | undefined): void {
    const port = parentPort;
    assert(port);
    let db: DatabaseSync;

    try {
        // mode=rw is atomic with opening the file: resume must not create it.
        const filename = schema === undefined ? pathToFileURL(file).href + '?mode=rw' : file;
        // Match node-sqlite3 v6.0.1's default busy timeout. NNI uses no foreign keys.
        db = new DatabaseSync(filename, { timeout: 1000, enableForeignKeyConstraints: false });
        try {
            if (schema !== undefined) {
                db.exec(schema);
            }
        } catch (error) {
            db.close();
            throw error;
        }
    } catch (error) {
        port.postMessage({ id: 0, ok: false, error: serializeError(error) } satisfies Response);
        port.close();
        return;
    }

    port.postMessage({ id: 0, ok: true, rows: [] } satisfies Response);
    // MessagePort delivers requests in order; no async work inside this handler.
    port.on('message', (request: Request): void => {
        try {
            if (request.op === 'close') {
                db.close();
                port.postMessage({ id: request.id, ok: true, rows: [] } satisfies Response);
                port.close();
                return;
            }

            assert(request.sql !== undefined);
            const args = (request.args ?? []).map(normalizeBinding);
            const statement = db.prepare(request.sql);
            let rows: Row[] = [];
            if (request.op === 'run') {
                statement.run(...args);
            } else if (request.op === 'all') {
                rows = statement.all(...args).map(row => ({ ...row }));
            } else {
                throw new Error('Unknown SQLite operation');
            }
            port.postMessage({ id: request.id, ok: true, rows } satisfies Response);
        } catch (error) {
            port.postMessage({ id: request.id, ok: false, error: serializeError(error) } satisfies Response);
            if (request.op === 'close') {
                port.close();
            }
        }
    });
}

/** One SQLite connection, owned exclusively by a dedicated worker. */
export class SqliteWorker {
    public readonly ready: Promise<void>;
    private readonly worker: Worker;
    private readonly exited: Promise<number>;
    private readonly pending = new Map<number, Pending>();
    private state: State = 'starting';
    private nextId = 1;
    private failure?: Error;
    private closePromise?: Promise<void>;
    private closeAcknowledged = false;

    constructor(file: string, schema?: string) {
        // Source tests use ts-node; emitted manager JavaScript needs no loader.
        // Do not locate a worker through the current working directory or a stale dist tree.
        this.worker = new Worker(__filename, {
            workerData: { nniSqliteWorker: true, file, schema },
            ...(__filename.endsWith('.ts') ? { execArgv: ['--require', require.resolve('ts-node/register')] } : {})
        });
        this.ready = new Promise<Row[]>((resolve, reject): void => {
            this.pending.set(0, { resolve, reject });
        }).then((): void => { /* initialization acknowledgement */ });

        this.worker.on('message', (response: Response): void => {
            const pending = this.pending.get(response.id);
            if (pending === undefined) {
                this.fail(new Error('Unexpected SQLite worker response: ' + response.id));
                void this.worker.terminate();
                return;
            }
            this.pending.delete(response.id);

            if (!response.ok) {
                const error = deserializeError(response.error);
                pending.reject(error);
                if (response.id === 0) {
                    this.fail(error);
                }
                return;
            }

            if (response.id === 0 && this.state === 'starting') {
                this.state = 'open';
            }
            if (pending.op === 'close') {
                this.closeAcknowledged = true;
            }
            pending.resolve(response.rows);
        });
        this.worker.on('error', (error: Error): void => { this.fail(error); });
        this.worker.on('messageerror', (error: Error): void => {
            this.fail(error);
            void this.worker.terminate();
        });
        this.exited = new Promise<number>(resolve => {
            this.worker.once('exit', (code: number): void => {
                if (this.state === 'closing' && this.closeAcknowledged && code === 0 && this.pending.size === 0) {
                    this.state = 'closed';
                } else if (this.state !== 'failed') {
                    this.fail(new Error('Unexpected SQLite worker exit: ' + code));
                }
                resolve(code);
            });
        });
    }

    public async run(sql: string, args: Binding[]): Promise<void> {
        await this.request('run', sql, args);
    }

    public all(sql: string, args: Binding[] = []): Promise<Row[]> {
        return this.request('all', sql, args);
    }

    public close(): Promise<void> {
        if (this.closePromise !== undefined) {
            return this.closePromise;
        }
        if (this.state === 'failed') {
            return this.exited.then((): never => { throw this.failure; });
        }
        if (this.state !== 'open' && this.state !== 'starting') {
            return Promise.reject(new Error('SQLite worker cannot close: ' + this.state));
        }
        this.state = 'closing';
        this.closePromise = this.drainAndClose();
        return this.closePromise;
    }

    private async drainAndClose(): Promise<void> {
        try {
            await this.ready;
            if (this.failure !== undefined) {
                throw this.failure;
            }
            await this.send('close');
        } catch (error) {
            this.fail(error instanceof Error ? error : new Error(String(error)));
            // A failed send/close must not leave a live connection or pending callers.
            await this.worker.terminate();
            throw error;
        } finally {
            await this.exited;
        }
        if (this.failure !== undefined) {
            throw this.failure;
        }
        assert(this.state === 'closed');
    }

    private request(op: 'run' | 'all', sql: string, args: Binding[]): Promise<Row[]> {
        if (this.state !== 'open') {
            return Promise.reject(this.failure ?? new Error('SQLite worker is not open: ' + this.state));
        }
        return this.send(op, sql, args);
    }

    private send(op: Operation, sql?: string, args?: Binding[]): Promise<Row[]> {
        const id = this.nextId++;
        return new Promise<Row[]>((resolve, reject): void => {
            this.pending.set(id, { op, resolve, reject });
            try {
                this.worker.postMessage({ id, op, sql, args } satisfies Request);
            } catch (error) {
                this.pending.delete(id);
                reject(error);
            }
        });
    }

    private fail(error: Error): void {
        if (this.state === 'failed') {
            return;
        }
        this.failure = error;
        this.state = 'failed';
        // Never replay writes: a failed worker may have committed before losing its reply.
        for (const pending of this.pending.values()) {
            pending.reject(error);
        }
        this.pending.clear();
    }
}

if (!isMainThread && workerData?.nniSqliteWorker === true) {
    serve(workerData.file, workerData.schema);
}
