// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { Client, Dispatcher, errors } from 'undici';

import { BoundedJsonBody, decodedJsonLimits } from './httpBoundedJson';
import { boundedResponseTeardown, finishOwnedOperation } from './httpBoundedTeardown';
import { createDirectHttpsClient, createKubernetesApiHttpsFactory, DirectHttpsTrust, finishDirectHttpsClient } from './httpDirectHttps';
import { HttpBudgetError, HttpOperationBudget, operationTimeouts } from './httpOperationBudget';
import { HttpPhaseError, HttpPhaseTimer, PhaseLimits } from './httpPhaseTimer';
import { createKubernetesApiProxyHttpsFactory } from './httpProxyHttps';
import { ResponseOwnershipRegistry } from './httpResponseOwnership';
import { TransportResourceGate } from './httpResourceGate';

export interface OwnedJsonResponse {
    statusCode: number;
    value: unknown;
}

/**
 * One owned direct JSON GET, with a fresh dedicated Client supplied by the
 * reviewed transport factory. No redirects, retries, authentication, proxy
 * selection or decompression here. The factory must validate endpoint/trust
 * and use a non-pipelined client, not a shared or retrying dispatcher.
 * The caller owns the operation budget, including time spent in the queue.
 * Only collected decoded identity bytes are bounded, not parsed object RSS.
 */
export async function ownedJsonGet(
    gate: TransportResourceGate,
    budget: HttpOperationBudget,
    createClient: () => Client,
    path: string,
    byteLimit: number,
    teardownMs: number
): Promise<OwnedJsonResponse> {
    return ownedJsonExchangeGet(gate, budget, () => {
        const client = createClient();
        return {
            get: (requestPath: string): Promise<Dispatcher.ResponseData> =>
                client.request({ path: requestPath, method: 'GET', idempotent: false, signal: budget.signal }),
            close: (): Promise<void> => finishDirectHttpsClient(client, false),
            destroy: (): Promise<void> => finishDirectHttpsClient(client, true)
        };
    }, path, byteLimit, teardownMs);
}

/**
 * Verified direct HTTPS only. Start the phase timer after lease registration,
 * use the actual connector callback, response headers and consumed positive
 * body bytes, and keep the local socket-close ownership barrier. No retries,
 * proxy selection, insecure API exception or SDK adapter is authorized here.
 * Native finite parser/connect timers remain an independent upper bound.
 */
export async function ownedPhasedDirectJsonGet(
    gate: TransportResourceGate,
    budget: HttpOperationBudget,
    origin: string,
    trust: DirectHttpsTrust,
    path: string,
    byteLimit: number,
    teardownMs: number,
    limits: PhaseLimits = operationTimeouts
): Promise<OwnedJsonResponse> {
    return runOwnedJsonExchangeGet(gate, budget, phase => {
        if (phase === undefined) {
            throw new HttpBudgetError('invalid');
        }
        const client = createDirectHttpsClient(origin, trust, budget, phase);
        return {
            get: (requestPath: string): Promise<Dispatcher.ResponseData> =>
                client.request({ path: requestPath, method: 'GET', idempotent: false, signal: phase.signal }),
            close: (): Promise<void> => finishDirectHttpsClient(client, false),
            destroy: (): Promise<void> => finishDirectHttpsClient(client, true)
        };
    }, path, byteLimit, teardownMs, limits);
}

/**
 * Use only a reviewed, origin-bound Kubernetes API factory. The factory
 * owns the explicit compatibility exception and its once-per-factory warning.
 * The phase timer belongs to this exchange, never to the configuration.
 */
export async function ownedPhasedKubernetesApiJsonGet(
    gate: TransportResourceGate,
    budget: HttpOperationBudget,
    factory: ReturnType<typeof createKubernetesApiHttpsFactory>,
    path: string,
    byteLimit: number,
    teardownMs: number,
    limits: PhaseLimits = operationTimeouts
): Promise<OwnedJsonResponse> {
    return runOwnedJsonExchangeGet(gate, budget, phase => {
        if (phase === undefined) {
            throw new HttpBudgetError('invalid');
        }
        const client = factory(budget, phase);
        return {
            get: (requestPath: string): Promise<Dispatcher.ResponseData> =>
                client.request({ path: requestPath, method: 'GET', idempotent: false, signal: phase.signal }),
            close: (): Promise<void> => finishDirectHttpsClient(client, false),
            destroy: (): Promise<void> => finishDirectHttpsClient(client, true)
        };
    }, path, byteLimit, teardownMs, limits);
}

export interface OwnedJsonExchange {
    get(path: string): Promise<Dispatcher.ResponseData>;
    close(): Promise<void>;
    destroy(): Promise<void>;
}

/**
 * The factory creates a dedicated origin-bound exchange after reservation and
 * registration. It must bind the same operation budget and quiesce all work
 * when closed or destroyed. No transport retry, redirect or decompression
 * is authorized here. The caller must not share or reuse an exchange.
 */
export async function ownedJsonExchangeGet(
    gate: TransportResourceGate,
    budget: HttpOperationBudget,
    createExchange: () => OwnedJsonExchange,
    path: string,
    byteLimit: number,
    teardownMs: number
): Promise<OwnedJsonResponse> {
    return runOwnedJsonExchangeGet(gate, budget, createExchange, path, byteLimit, teardownMs);
}

/**
 * One reviewed, budget-bound proxy factory per exchange. The connection
 * phase spans proxy establishment, CONNECT and destination TLS. The factory
 * must bind the supplied timer to the actual connector and both requests.
 * Scoped verification exception integration is a separate review gate.
 */
export async function ownedPhasedProxyJsonGet(
    gate: TransportResourceGate,
    budget: HttpOperationBudget,
    factory: (parent: HttpOperationBudget, phase: HttpPhaseTimer) => OwnedJsonExchange,
    path: string,
    byteLimit: number,
    teardownMs: number,
    limits: PhaseLimits = operationTimeouts
): Promise<OwnedJsonResponse> {
    return runOwnedJsonExchangeGet(gate, budget, phase => {
        if (phase === undefined) {
            throw new HttpBudgetError('invalid');
        }
        return factory(budget, phase);
    }, path, byteLimit, teardownMs, limits);
}

/** Use only the origin-bound Kubernetes API factory. The timer belongs to
 * the exchange, never to the configuration; proxy verification is mandatory.
 */
export async function ownedPhasedKubernetesApiProxyJsonGet(
    gate: TransportResourceGate,
    budget: HttpOperationBudget,
    factory: ReturnType<typeof createKubernetesApiProxyHttpsFactory>,
    path: string,
    byteLimit: number,
    teardownMs: number,
    limits: PhaseLimits = operationTimeouts
): Promise<OwnedJsonResponse> {
    return ownedPhasedProxyJsonGet(gate, budget, factory, path, byteLimit, teardownMs, limits);
}

async function runOwnedJsonExchangeGet(
    gate: TransportResourceGate,
    budget: HttpOperationBudget,
    createExchange: (phase?: HttpPhaseTimer) => OwnedJsonExchange,
    path: string,
    byteLimit: number,
    teardownMs: number,
    limits?: PhaseLimits
): Promise<OwnedJsonResponse> {
    if (!Number.isSafeInteger(byteLimit) || byteLimit <= 0 ||
        byteLimit > decodedJsonLimits.kubernetesResponse ||
        !Number.isSafeInteger(teardownMs) || teardownMs <= 0 || teardownMs > 2147483647 ||
        !path.startsWith('/') || path.startsWith('//') || /[\r\n]/.test(path)) {
        throw new HttpBudgetError('invalid');
    }
    const registry = new ResponseOwnershipRegistry();
    let phase: HttpPhaseTimer | undefined;
    let phaseCompleted = false;
    const operation = finishOwnedOperation(registry, async (): Promise<OwnedJsonResponse> => {
        budget.remainingMs();
        const lease = await gate.acquire({ exchanges: 1, kubeResponseBytes: byteLimit }, budget.signal)
            .catch((error: unknown): never => {
                budget.remainingMs();
                throw error;
            });
        let exchange: OwnedJsonExchange | undefined;
        let body: Dispatcher.ResponseData['body'] | undefined;
        let accumulator: BoundedJsonBody | undefined;
        const owner = registry.register(lease, boundedResponseTeardown(
            (): Dispatcher.ResponseData['body'] | undefined => body,
            {
                close: async (): Promise<void> => { await exchange?.close(); },
                destroy: async (): Promise<void> => { await exchange?.destroy(); }
            }, teardownMs, true));
        try {
            budget.remainingMs();
            if (limits !== undefined) {
                phase = new HttpPhaseTimer(budget, limits);
                phase.check();
            }
            exchange = createExchange(phase);
            accumulator = new BoundedJsonBody(byteLimit);
            budget.remainingMs();
            phase?.check();
            owner.dispatched();
            const response = await exchange.get(path);
            body = response.body;
            owner.headers();
            budget.remainingMs();
            phase?.headersReceived();
            const encoding = response.headers['content-encoding'];
            if (encoding !== undefined && encoding !== 'identity') {
                throw new HttpBudgetError('invalid');
            }
            owner.handOff();
            for await (const chunk of body) {
                budget.remainingMs();
                const bytes = chunk as Uint8Array;
                phase?.bodyProgress(bytes.byteLength);
                accumulator.append(bytes);
            }
            budget.remainingMs();
            phase?.complete();
            phaseCompleted = true;
            const value = accumulator.finishJson();
            await owner.complete();
            budget.remainingMs();
            return { statusCode: response.statusCode, value };
        } catch (error) {
            // A transport error may arrive after the monotonic deadline but
            // before the parent's scheduled abort callback has executed.
            budget.remainingMs();
            if (phase !== undefined && !phaseCompleted) {
                phase.check();
                if (error instanceof errors.ConnectTimeoutError) {
                    throw new HttpPhaseError('connect-timeout');
                }
                if (error instanceof errors.HeadersTimeoutError) {
                    throw new HttpPhaseError('headers-timeout');
                }
                if (error instanceof errors.BodyTimeoutError) {
                    throw new HttpPhaseError('body-idle-timeout');
                }
            }
            throw error;
        } finally {
            accumulator?.dispose();
        }
    });
    try {
        return await operation;
    } finally {
        phase?.close();
    }
}
