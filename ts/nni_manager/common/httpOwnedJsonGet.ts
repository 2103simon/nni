// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { Client, Dispatcher } from 'undici';

import { BoundedJsonBody, decodedJsonLimits } from './httpBoundedJson';
import { boundedResponseTeardown, finishOwnedOperation } from './httpBoundedTeardown';
import { finishDirectHttpsClient } from './httpDirectHttps';
import { HttpBudgetError, HttpOperationBudget } from './httpOperationBudget';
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
    if (!Number.isSafeInteger(byteLimit) || byteLimit <= 0 ||
        byteLimit > decodedJsonLimits.kubernetesResponse ||
        !Number.isSafeInteger(teardownMs) || teardownMs <= 0 || teardownMs > 2147483647 ||
        !path.startsWith('/') || path.startsWith('//') || /[\r\n]/.test(path)) {
        throw new HttpBudgetError('invalid');
    }
    const registry = new ResponseOwnershipRegistry();
    return finishOwnedOperation(registry, async (): Promise<OwnedJsonResponse> => {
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
            exchange = createExchange();
            accumulator = new BoundedJsonBody(byteLimit);
            budget.remainingMs();
            owner.dispatched();
            const response = await exchange.get(path);
            body = response.body;
            owner.headers();
            budget.remainingMs();
            const encoding = response.headers['content-encoding'];
            if (encoding !== undefined && encoding !== 'identity') {
                throw new HttpBudgetError('invalid');
            }
            owner.handOff();
            for await (const chunk of body) {
                budget.remainingMs();
                accumulator.append(chunk as Uint8Array);
            }
            budget.remainingMs();
            const value = accumulator.finishJson();
            await owner.complete();
            budget.remainingMs();
            return { statusCode: response.statusCode, value };
        } catch (error) {
            if (budget.signal.aborted) {
                budget.remainingMs();
            }
            throw error;
        } finally {
            accumulator?.dispose();
        }
    });
}
