// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { Client, Dispatcher } from 'undici';

import { BoundedJsonBody, decodedJsonLimits } from './httpBoundedJson';
import { boundedResponseTeardown, finishOwnedOperation } from './httpBoundedTeardown';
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
        let client: Client | undefined;
        let body: Dispatcher.ResponseData['body'] | undefined;
        let accumulator: BoundedJsonBody | undefined;
        const owner = registry.register(lease, boundedResponseTeardown(
            (): Dispatcher.ResponseData['body'] | undefined => body,
            {
                close: async (): Promise<void> => { await client?.close(); },
                destroy: async (): Promise<void> => { await client?.destroy(); }
            }, teardownMs, true));
        try {
            budget.remainingMs();
            client = createClient();
            accumulator = new BoundedJsonBody(byteLimit);
            budget.remainingMs();
            owner.dispatched();
            const response = await client.request({ path, method: 'GET', idempotent: false, signal: budget.signal });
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
