// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { isIP, Socket } from 'node:net';
import { checkServerIdentity, createSecureContext, PeerCertificate } from 'node:tls';
import { Client, buildConnector } from 'undici';

import { HttpBudgetError, HttpOperationBudget, operationTimeouts } from './httpOperationBudget';
import { HttpPhaseError, HttpPhaseTimer } from './httpPhaseTimer';

export interface DirectHttpsTrust {
    readonly ca?: string;
    readonly serverName?: string;
    readonly clientCertificate?: string;
    readonly clientKey?: string;
}

interface DirectDispatcherCleanup {
    close(): Promise<void>;
    destroy(): Promise<void>;
}

/** Per-client native socket ownership. The pinned connector returns a Socket
 * at runtime despite its public void declaration. Only a local close event
 * (or an already closed socket) proves closure; destroyed is not enough.
 */
export class DirectHttpsSocketOwner {
    private readonly sockets = new Map<Socket, Promise<void>>();
    private sealed = false;
    private unproven = false;

    public get pendingSockets(): number {
        return this.sockets.size;
    }

    public connect(create: () => unknown): Socket {
        if (this.sealed) {
            throw new HttpBudgetError('invalid');
        }
        let result: unknown;
        try {
            result = create();
        } catch {
            this.unproven = true;
            throw new HttpBudgetError('invalid');
        }
        if (!(result instanceof Socket) || this.sockets.has(result)) {
            this.unproven = true;
            throw new HttpBudgetError('invalid');
        }
        const socket = result;
        if (!socket.closed) {
            const closed = new Promise<void>(resolve => {
                socket.once('close', () => {
                    this.sockets.delete(socket);
                    resolve();
                });
            });
            this.sockets.set(socket, closed);
        }
        return socket;
    }

    /** The caller supplies the existing bounded response teardown deadline. */
    public async finish(dispatcher: DirectDispatcherCleanup, abort: boolean): Promise<void> {
        this.sealed = true;
        const pending = [...this.sockets.entries()];
        const transport = Promise.resolve().then(async (): Promise<void> => {
            if (abort) {
                await dispatcher.destroy();
            } else {
                await dispatcher.close();
            }
        });
        const connections = Promise.resolve().then(async (): Promise<void> => {
            let failed = false;
            if (abort) {
                for (const [socket] of pending) {
                    if (!socket.destroyed) {
                        try {
                            socket.destroy(new HttpBudgetError('cancelled'));
                        } catch {
                            failed = true;
                        }
                    }
                }
            }
            await Promise.all(pending.map(([, closed]) => closed));
            if (failed) {
                throw new HttpBudgetError('invalid');
            }
        });
        const settled = await Promise.allSettled([transport, connections]);
        if (this.unproven || this.sockets.size !== 0 || settled.some(result => result.status === 'rejected')) {
            throw new HttpBudgetError('invalid');
        }
    }
}

const directSocketOwners = new WeakMap<Client, DirectHttpsSocketOwner>();

/** Read-only count, without socket, address, credential or error exposure. */
export function pendingDirectHttpsSockets(client: Client): number | undefined {
    return directSocketOwners.get(client)?.pendingSockets;
}

export async function finishDirectHttpsClient(client: Client, abort: boolean): Promise<void> {
    const owner = directSocketOwners.get(client);
    if (owner) {
        await owner.finish(client, abort);
    } else if (abort) {
        await client.destroy();
    } else {
        await client.close();
    }
}

function dnsName(value: string): boolean {
    return value.length <= 253 && isIP(value) === 0 &&
        value.split('.').every(label => /^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$/i.test(label));
}

/**
 * Dedicated direct verified HTTPS client. The caller must supply a reviewed
 * destination and trust configuration, acquire ownership before construction,
 * and never reuse it across logical operations. Optional paired client TLS
 * credentials belong only to this destination. No proxy selection,
 * insecure API exception, custom caller TLS callbacks or shared dispatcher.
 * Native finite parser/connect timers are a second bound, not a substitute for
 * the absolute operation deadline or explicit phase event integration.
 */
export function createDirectHttpsClient(
    origin: string,
    trust: DirectHttpsTrust,
    budget: HttpOperationBudget,
    phase?: HttpPhaseTimer
): Client {
    return createHttpsClient(validatedOrigin(origin), trust, budget, true, phase);
}

function validatedOrigin(origin: string): URL {
    let url: URL;
    try {
        url = new URL(origin);
    } catch {
        throw new HttpBudgetError('invalid');
    }
    if (url.protocol !== 'https:' || url.username || url.password ||
        url.pathname !== '/' || url.search || url.hash) {
        throw new HttpBudgetError('invalid');
    }
    return url;
}

/**
 * Explicit Kubernetes API compatibility exception, bound to one configured
 * HTTPS origin. Instantiate once per reviewed cluster configuration; the
 * adapter must use only for its API requests, never OIDC, Azure or proxy TLS.
 * No insecure fallback or mutable global option. The warning contains no
 * origin, credentials or other configuration values.
 */
export function createKubernetesApiHttpsFactory(
    origin: string,
    trust: DirectHttpsTrust,
    skipTLSVerify: boolean | undefined,
    warn: (message: string) => void
): (budget: HttpOperationBudget, phase?: HttpPhaseTimer) => Client {
    const url = validatedOrigin(origin);
    if (skipTLSVerify !== undefined && typeof skipTLSVerify !== 'boolean') {
        throw new HttpBudgetError('invalid');
    }
    const snapshot = Object.freeze({ ...trust });
    const verify = skipTLSVerify !== true;
    if (!verify) {
        if (typeof warn !== 'function') {
            throw new HttpBudgetError('invalid');
        }
        warn('Kubernetes API TLS certificate verification explicitly disabled');
    }
    return (budget: HttpOperationBudget, phase?: HttpPhaseTimer): Client =>
        createHttpsClient(url, snapshot, budget, verify, phase);
}

function createHttpsClient(
    url: URL, trust: DirectHttpsTrust, budget: HttpOperationBudget, verify: boolean, phase?: HttpPhaseTimer
): Client {
    if ((trust.ca !== undefined && (typeof trust.ca !== 'string' || !trust.ca.trim()))) {
        throw new HttpBudgetError('invalid');
    }
    const host = url.hostname.replace(/^\[(.+)\]$/, '$1');
    const expected = trust.serverName ?? host;
    if ((trust.serverName !== undefined && !dnsName(trust.serverName)) ||
        (isIP(expected) === 0 && !dnsName(expected))) {
        throw new HttpBudgetError('invalid');
    }
    const { clientCertificate, clientKey } = trust;
    if ((clientCertificate === undefined) !== (clientKey === undefined) ||
        (clientCertificate !== undefined && (typeof clientCertificate !== 'string' || !clientCertificate.trim())) ||
        (clientKey !== undefined && (typeof clientKey !== 'string' || !clientKey.trim()))) {
        throw new HttpBudgetError('invalid');
    }
    if (clientCertificate !== undefined && clientKey !== undefined) {
        try {
            // Validate the pair before constructing any dispatcher; never retain
            // native TLS parsing errors, which could contain credential details.
            createSecureContext({ cert: clientCertificate, key: clientKey });
        } catch {
            throw new HttpBudgetError('invalid');
        }
    }
    // The operation signal owns the absolute deadline; native timers are independent finite guards.
    budget.remainingMs();
    const servername = isIP(expected) === 0 ? expected : undefined;
    const connector = buildConnector({
        allowH2: false,
        maxCachedSessions: 0,
        timeout: operationTimeouts.connect,
        rejectUnauthorized: verify,
        ca: trust.ca,
        cert: clientCertificate,
        key: clientKey,
        checkServerIdentity: (_hostname: string, certificate: PeerCertificate): Error | undefined =>
            checkServerIdentity(expected, certificate)
    });
    const owner = new DirectHttpsSocketOwner();
    const client = new Client(url.origin, {
        allowH2: false,
        pipelining: 0,
        headersTimeout: operationTimeouts.headers,
        bodyTimeout: operationTimeouts.bodyIdle,
        connect: (options: buildConnector.Options, callback: buildConnector.Callback): Socket => {
            const onConnect: buildConnector.Callback = (...args) => {
                if (args[0] === null && phase !== undefined) {
                    try {
                        phase.connected();
                    } catch (error) {
                        args[1].destroy();
                        callback(error instanceof HttpPhaseError ? error : new HttpBudgetError('invalid'), null);
                        return;
                    }
                }
                callback(...args);
            };
            return owner.connect(() => connector({ ...options, servername }, phase ? onConnect : callback));
        }
    });
    directSocketOwners.set(client, owner);
    return client;
}
