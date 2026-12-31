// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { Client, Dispatcher, errors } from 'undici';

import { bearerAuthorizationHeaders, originAuthorizationHeaders, OriginCredential } from './httpBearerAuthorization';
import { BoundedJsonBody, decodedJsonLimits } from './httpBoundedJson';
import { appendDecodedJson } from './httpDecodedJson';
import { boundedResponseTeardown, finishOwnedOperation } from './httpBoundedTeardown';
import { createDirectHttpsClient, createKubernetesApiHttpsFactory, DirectHttpsTrust, finishDirectHttpsClient } from './httpDirectHttps';
import { JsonPostRequest, jsonPostHeaders, prepareJsonPost } from './httpJsonPost';
import { HttpBudgetError, HttpOperationBudget, operationTimeouts } from './httpOperationBudget';
import { HttpPhaseError, HttpPhaseTimer, PhaseLimits } from './httpPhaseTimer';
import { createKubernetesApiProxyHttpsFactory } from './httpProxyHttps';
import { ResponseOwnershipRegistry } from './httpResponseOwnership';
import { BackoffPolicy, planRetry, waitForRetry } from './httpRetryPolicy';
import { TransportResourceGate } from './httpResourceGate';

export interface OwnedJsonResponse {
    statusCode: number;
    value: unknown;
}

// Internal metadata for the exact completed response. Do not expose raw
// header text in response values, errors or logs. Multiple field values are
// ambiguous and prohibit replay rather than falling back to jitter.
const retryAfterHints = new WeakMap<OwnedJsonResponse, string | null>();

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
    limits: PhaseLimits = operationTimeouts,
    additionalDispatch = false,
    bearerToken?: OriginCredential, wireLimit?: number
): Promise<OwnedJsonResponse> {
    return runOwnedJsonExchangeGet(gate, budget, phase => {
        if (phase === undefined) {
            throw new HttpBudgetError('invalid');
        }
        const client = createDirectHttpsClient(origin, trust, budget, phase);
        return {
            get: (requestPath: string, token?: OriginCredential): Promise<Dispatcher.ResponseData> =>
                client.request({ path: requestPath, method: 'GET', idempotent: false, signal: phase.signal,
                    ...(token === undefined ? {} : { headers: originAuthorizationHeaders(token) }) }),
            close: (): Promise<void> => finishDirectHttpsClient(client, false),
            destroy: (): Promise<void> => finishDirectHttpsClient(client, true)
        };
    }, path, byteLimit, teardownMs, limits, additionalDispatch, bearerToken, undefined, wireLimit);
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
    limits: PhaseLimits = operationTimeouts,
    additionalDispatch = false,
    bearerToken?: OriginCredential, wireLimit?: number
): Promise<OwnedJsonResponse> {
    return runOwnedJsonExchangeGet(gate, budget, phase => {
        if (phase === undefined) {
            throw new HttpBudgetError('invalid');
        }
        const client = factory(budget, phase);
        return {
            get: (requestPath: string, token?: OriginCredential): Promise<Dispatcher.ResponseData> =>
                client.request({ path: requestPath, method: 'GET', idempotent: false, signal: phase.signal,
                    ...(token === undefined ? {} : { headers: originAuthorizationHeaders(token) }) }),
            close: (): Promise<void> => finishDirectHttpsClient(client, false),
            destroy: (): Promise<void> => finishDirectHttpsClient(client, true)
        };
    }, path, byteLimit, teardownMs, limits, additionalDispatch, bearerToken, undefined, wireLimit);
}

export interface OwnedJsonExchange {
    get(path: string, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData>;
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
    limits: PhaseLimits = operationTimeouts,
    additionalDispatch = false,
    bearerToken?: OriginCredential, wireLimit?: number
): Promise<OwnedJsonResponse> {
    return runOwnedJsonExchangeGet(gate, budget, phase => {
        if (phase === undefined) {
            throw new HttpBudgetError('invalid');
        }
        return factory(budget, phase);
    }, path, byteLimit, teardownMs, limits, additionalDispatch, bearerToken, undefined, wireLimit);
}

/** Use only the origin-bound Kubernetes API factory. The timer belongs to
 * the exchange, never to the configuration; proxy verification is mandatory.
 */
export async function ownedPhasedKubernetesApiProxyJsonGet(
    gate: TransportResourceGate,
    budget: HttpOperationBudget,
    factory: (parent: HttpOperationBudget, phase: HttpPhaseTimer) => OwnedJsonExchange,
    path: string,
    byteLimit: number,
    teardownMs: number,
    limits: PhaseLimits = operationTimeouts,
    additionalDispatch = false,
    bearerToken?: OriginCredential, wireLimit?: number
): Promise<OwnedJsonResponse> {
    return ownedPhasedProxyJsonGet(gate, budget, factory, path, byteLimit, teardownMs, limits, additionalDispatch, bearerToken, wireLimit);
}

/**
 * One explicitly classified additional dispatch (or initial exchange).
 * The caller owns retry planning and must await prior teardown before use.
 * The reviewed factory binds the supplied timer to its dedicated transport.
 */
export async function ownedPhasedJsonExchangeGet(
    gate: TransportResourceGate,
    budget: HttpOperationBudget,
    factory: (phase: HttpPhaseTimer) => OwnedJsonExchange,
    path: string,
    byteLimit: number,
    teardownMs: number,
    limits: PhaseLimits = operationTimeouts,
    additionalDispatch = false
): Promise<OwnedJsonResponse> {
    return runOwnedJsonExchangeGet(gate, budget, phase => {
        if (phase === undefined) {
            throw new HttpBudgetError('invalid');
        }
        return factory(phase);
    }, path, byteLimit, teardownMs, limits, additionalDispatch);
}

export interface OwnedJsonPostExchange {
    post(path: string, request: JsonPostRequest, bearerToken?: OriginCredential): Promise<Dispatcher.ResponseData>;
    close(): Promise<void>;
    destroy(): Promise<void>;
}

function directPostExchange(client: Client, phase: HttpPhaseTimer): OwnedJsonPostExchange {
    return {
        post: (path, request, token): Promise<Dispatcher.ResponseData> => client.request({ path, method: 'POST', idempotent: false,
            signal: phase.signal, body: request.body, headers: jsonPostHeaders(request, token) }),
        close: (): Promise<void> => finishDirectHttpsClient(client, false),
        destroy: (): Promise<void> => finishDirectHttpsClient(client, true)
    };
}

/** Single owned POST, never eligible for additional-dispatch or auth replay. */
export async function ownedPhasedDirectJsonPost(
    gate: TransportResourceGate, budget: HttpOperationBudget, origin: string, trust: DirectHttpsTrust,
    path: string, request: JsonPostRequest, byteLimit: number, teardownMs: number,
    limits: PhaseLimits = operationTimeouts, bearerToken?: OriginCredential, wireLimit?: number
): Promise<OwnedJsonResponse> {
    return runOwnedJsonExchangeGet(gate, budget, phase => {
        if (phase === undefined) {
            throw new HttpBudgetError('invalid');
        }
        return directPostExchange(createDirectHttpsClient(origin, trust, budget, phase), phase);
    }, path, byteLimit, teardownMs, limits, false, bearerToken, request, wireLimit);
}

/** The API-only compatibility exception must never be used for a form credential POST. */
export async function ownedPhasedKubernetesApiJsonPost(
    gate: TransportResourceGate, budget: HttpOperationBudget, factory: ReturnType<typeof createKubernetesApiHttpsFactory>,
    path: string, request: JsonPostRequest, byteLimit: number, teardownMs: number,
    limits: PhaseLimits = operationTimeouts, bearerToken?: OriginCredential, wireLimit?: number
): Promise<OwnedJsonResponse> {
    const prepared = prepareJsonPost(request, bearerToken);
    if (prepared.contentType !== 'application/json') {
        throw new HttpBudgetError('invalid');
    }
    return runOwnedJsonExchangeGet(gate, budget, phase => {
        if (phase === undefined) {
            throw new HttpBudgetError('invalid');
        }
        return directPostExchange(factory(budget, phase), phase);
    }, path, byteLimit, teardownMs, limits, false, bearerToken, prepared, wireLimit);
}

export async function ownedPhasedProxyJsonPost(
    gate: TransportResourceGate, budget: HttpOperationBudget,
    factory: (parent: HttpOperationBudget, phase: HttpPhaseTimer) => OwnedJsonPostExchange,
    path: string, request: JsonPostRequest, byteLimit: number, teardownMs: number,
    limits: PhaseLimits = operationTimeouts, bearerToken?: OriginCredential, wireLimit?: number
): Promise<OwnedJsonResponse> {
    return runOwnedJsonExchangeGet(gate, budget, phase => {
        if (phase === undefined) {
            throw new HttpBudgetError('invalid');
        }
        return factory(budget, phase);
    }, path, byteLimit, teardownMs, limits, false, bearerToken, request, wireLimit);
}

export async function ownedPhasedKubernetesApiProxyJsonPost(
    gate: TransportResourceGate, budget: HttpOperationBudget, factory: ReturnType<typeof createKubernetesApiProxyHttpsFactory>,
    path: string, request: JsonPostRequest, byteLimit: number, teardownMs: number,
    limits: PhaseLimits = operationTimeouts, bearerToken?: OriginCredential, wireLimit?: number
): Promise<OwnedJsonResponse> {
    const prepared = prepareJsonPost(request, bearerToken);
    if (prepared.contentType !== 'application/json') {
        throw new HttpBudgetError('invalid');
    }
    return ownedPhasedProxyJsonPost(gate, budget, factory, path, prepared, byteLimit, teardownMs, limits, bearerToken, wireLimit);
}

/** Bodyless DELETE is a mutation: no status retry, redirect or auth replay. */
function validateDeletePath(path: string): void {
    if (typeof path !== 'string' || !path.startsWith('/') || path.startsWith('//') ||
        /[\s\\#]/.test(path) || Array.from(path).some(character => character.charCodeAt(0) < 32 || character.charCodeAt(0) === 127)) {
        throw new HttpBudgetError('invalid');
    }
}

function directDeleteExchange(client: Client, phase: HttpPhaseTimer): OwnedJsonExchange {
    return {
        get: (path, token): Promise<Dispatcher.ResponseData> => client.request({
            path, method: 'DELETE', idempotent: false, signal: phase.signal,
            ...(token === undefined ? {} : { headers: originAuthorizationHeaders(token) })
        }),
        close: (): Promise<void> => finishDirectHttpsClient(client, false),
        destroy: (): Promise<void> => finishDirectHttpsClient(client, true)
    };
}

/** One bodyless, verified direct DELETE with the same response owner and phase budget. */
export async function ownedPhasedDirectJsonDelete(
    gate: TransportResourceGate, budget: HttpOperationBudget, origin: string, trust: DirectHttpsTrust,
    path: string, byteLimit: number, teardownMs: number,
    limits: PhaseLimits = operationTimeouts, bearerToken?: OriginCredential
): Promise<OwnedJsonResponse> {
    validateDeletePath(path);
    return runOwnedJsonExchangeGet(gate, budget, phase => {
        if (phase === undefined) {
            throw new HttpBudgetError('invalid');
        }
        return directDeleteExchange(createDirectHttpsClient(origin, trust, budget, phase), phase);
    }, path, byteLimit, teardownMs, limits, false, bearerToken);
}

/** Bodyless DELETE using the reviewed origin-bound Kubernetes API-only direct factory. */
export async function ownedPhasedKubernetesApiJsonDelete(
    gate: TransportResourceGate, budget: HttpOperationBudget, factory: ReturnType<typeof createKubernetesApiHttpsFactory>,
    path: string, byteLimit: number, teardownMs: number,
    limits: PhaseLimits = operationTimeouts, bearerToken?: OriginCredential
): Promise<OwnedJsonResponse> {
    validateDeletePath(path);
    return runOwnedJsonExchangeGet(gate, budget, phase => {
        if (phase === undefined) {
            throw new HttpBudgetError('invalid');
        }
        return directDeleteExchange(factory(budget, phase), phase);
    }, path, byteLimit, teardownMs, limits, false, bearerToken);
}

/** Bodyless DELETE over a reviewed verified or API-scoped CONNECT factory. */
export async function ownedPhasedProxyJsonDelete(
    gate: TransportResourceGate, budget: HttpOperationBudget, factory: ReturnType<typeof createKubernetesApiProxyHttpsFactory>,
    path: string, byteLimit: number, teardownMs: number,
    limits: PhaseLimits = operationTimeouts, bearerToken?: OriginCredential
): Promise<OwnedJsonResponse> {
    validateDeletePath(path);
    return runOwnedJsonExchangeGet(gate, budget, phase => {
        if (phase === undefined) {
            throw new HttpBudgetError('invalid');
        }
        const exchange = factory(budget, phase);
        return {
            get: (requestPath: string, token?: OriginCredential): Promise<Dispatcher.ResponseData> => exchange.delete(requestPath, token),
            close: (): Promise<void> => exchange.close(),
            destroy: (): Promise<void> => exchange.destroy()
        };
    }, path, byteLimit, teardownMs, limits, false, bearerToken);
}

async function runOwnedJsonExchangeGet(
    gate: TransportResourceGate,
    budget: HttpOperationBudget,
    createExchange: (phase?: HttpPhaseTimer) => OwnedJsonExchange | OwnedJsonPostExchange,
    path: string,
    byteLimit: number,
    teardownMs: number,
    limits?: PhaseLimits,
    additionalDispatch = false,
    bearerToken?: OriginCredential,
    post?: JsonPostRequest,
    wireLimit?: number
): Promise<OwnedJsonResponse> {
    if (!Number.isSafeInteger(byteLimit) || byteLimit <= 0 ||
        byteLimit > decodedJsonLimits.kubernetesResponse ||
        (wireLimit !== undefined && (!Number.isSafeInteger(wireLimit) || wireLimit <= 0 ||
            wireLimit > decodedJsonLimits.kubernetesResponse)) ||
        !Number.isSafeInteger(teardownMs) || teardownMs <= 0 || teardownMs > 2147483647 ||
        !path.startsWith('/') || path.startsWith('//') || /[\r\n]/.test(path)) {
        throw new HttpBudgetError('invalid');
    }
    if (bearerToken !== undefined) {
        originAuthorizationHeaders(bearerToken);
    }
    const prepared = post === undefined ? undefined : prepareJsonPost(post, bearerToken);
    if (prepared !== undefined && (additionalDispatch || /[\s\\]/.test(path) ||
        Array.from(path).some(character => character.charCodeAt(0) < 32 || character.charCodeAt(0) === 127) ||
        (prepared.contentType === 'application/x-www-form-urlencoded' && byteLimit > decodedJsonLimits.oidcResponse))) {
        throw new HttpBudgetError('invalid');
    }
    const registry = new ResponseOwnershipRegistry();
    let phase: HttpPhaseTimer | undefined;
    let phaseCompleted = false;
    const operation = finishOwnedOperation(registry, async (): Promise<OwnedJsonResponse> => {
        budget.remainingMs();
        const lease = await gate.acquire({ exchanges: 1, kubeResponseBytes: byteLimit,
            ...(prepared === undefined ? {} : { kubeRequestBytes: prepared.bytes }) }, budget.signal)
            .catch((error: unknown): never => {
                budget.remainingMs();
                throw error;
            });
        let exchange: OwnedJsonExchange | OwnedJsonPostExchange | undefined;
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
            if (additionalDispatch) {
                budget.claimAdditionalDispatch();
            }
            let response: Dispatcher.ResponseData;
            if (prepared === undefined && 'get' in exchange) {
                response = await (bearerToken === undefined ? exchange.get(path) : exchange.get(path, bearerToken));
            } else if (prepared !== undefined && 'post' in exchange) {
                response = await exchange.post(path, prepared, bearerToken);
            } else {
                throw new HttpBudgetError('invalid');
            }
            body = response.body;
            owner.headers();
            budget.remainingMs();
            phase?.headersReceived();
            const encoding = response.headers['content-encoding'];
            if (wireLimit === undefined && encoding !== undefined && encoding !== 'identity') {
                throw new HttpBudgetError('invalid');
            }
            owner.handOff();
            if (wireLimit === undefined) {
                for await (const chunk of body) {
                    budget.remainingMs();
                    const bytes = chunk as Uint8Array;
                    phase?.bodyProgress(bytes.byteLength);
                    accumulator.append(bytes);
                }
            } else {
                await appendDecodedJson(body, encoding, wireLimit, accumulator,
                    (): void => { budget.remainingMs(); phase?.check(); },
                    (bytes: number): void => { phase?.bodyProgress(bytes); }, phase?.signal ?? budget.signal);
            }
            budget.remainingMs();
            phase?.complete();
            phaseCompleted = true;
            const value = accumulator.finishJson();
            await owner.complete();
            budget.remainingMs();
            const result = { statusCode: response.statusCode, value };
            const hint = response.headers['retry-after'];
            if (hint !== undefined) {
                retryAfterHints.set(result, typeof hint === 'string' ? hint : null);
            }
            return result;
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

/**
 * Narrow read-only retry candidate. Each attempt must be a reviewed owned GET
 * entry point, using this same budget and the explicit additional-dispatch
 * flag. Only fully consumed, successfully torn-down 503 responses qualify.
 * Thrown failures (including cleanup failure) are terminal; 401, other status
 * codes remain adapter review obligations. Retry-After applies only to 503.
 * This is not a general production HTTP status classifier.
 */
export async function ownedReadOnlyJsonGetWithRetry(
    budget: HttpOperationBudget,
    attempt: (additionalDispatch: boolean) => Promise<OwnedJsonResponse>,
    policy: BackoffPolicy,
    random: () => number = Math.random
): Promise<OwnedJsonResponse> {
    // Validate the explicit policy before dispatch, without granting a retry.
    planRetry({ safety: 'read-only', reason: 'terminal', authReplayUsed: false,
        remainingDispatches: 0, retryOrdinal: 0, remainingMs: budget.remainingMs(),
        wallNowMs: Date.now(), random: 0 }, policy);
    let retryOrdinal = 0;
    let response = await attempt(false);
    while (response.statusCode === 503) {
        const retryAfter = retryAfterHints.get(response);
        if (retryAfter === null) {
            return response;
        }
        const delay = planRetry({ safety: 'read-only', reason: 'transient', authReplayUsed: false,
            remainingDispatches: budget.remainingAdditionalDispatches(), retryOrdinal,
            remainingMs: budget.remainingMs(), retryAfter, wallNowMs: Date.now(), random: random() }, policy);
        if (delay === undefined) {
            return response;
        }
        await waitForRetry(delay, budget);
        response = await attempt(true);
        retryOrdinal++;
    }
    return response;
}

/** Adapter-supplied policy; no deployment allowlist or credential refresher is selected here. */
export interface ReadOnlyRetryAuthorization {
    readonly transientStatuses: readonly number[];
    /** Must honor the same budget, await its own cleanup and return only the new bearer token. */
    readonly refreshBearer?: (budget: HttpOperationBudget) => Promise<string>;
}

/**
 * Read-only, origin-bound GETs only. The caller supplies an explicit status
 * authorization and, optionally, a reviewed owned credential refresh. This
 * helper never retries thrown failures or authorizes redirects/mutations.
 * Every additional GET must use a reviewed owned route entry with the same
 * budget and additional-dispatch flag; the refresh itself may spend shared
 * claims only through its own reviewed transport. No credentials in results.
 */
export async function ownedAuthorizedReadOnlyJsonGetWithRetry(
    budget: HttpOperationBudget,
    attempt: (additionalDispatch: boolean, bearerToken?: string) => Promise<OwnedJsonResponse>,
    policy: BackoffPolicy,
    authorization: ReadOnlyRetryAuthorization,
    initialBearer?: string,
    random: () => number = Math.random
): Promise<OwnedJsonResponse> {
    if (!authorization || !Array.isArray(authorization.transientStatuses) ||
        authorization.transientStatuses.some(status => ![408, 429, 500, 502, 503, 504].includes(status)) ||
        (authorization.refreshBearer !== undefined &&
            (typeof authorization.refreshBearer !== 'function' || initialBearer === undefined))) {
        throw new HttpBudgetError('invalid');
    }
    const transient = new Set(authorization.transientStatuses);
    if (transient.size !== authorization.transientStatuses.length) {
        throw new HttpBudgetError('invalid');
    }
    const refresh = authorization.refreshBearer;
    let bearer = initialBearer;
    if (bearer !== undefined) {
        bearerAuthorizationHeaders(bearer);
    }
    planRetry({ safety: 'read-only', reason: 'terminal', authReplayUsed: false,
        remainingDispatches: 0, retryOrdinal: 0, remainingMs: budget.remainingMs(),
        wallNowMs: Date.now(), random: 0 }, policy);
    let authReplayUsed = false;
    let retryOrdinal = 0;
    let response = await attempt(false, bearer);
    for (;;) {
        budget.remainingMs();
        const auth = response.statusCode === 401 && refresh !== undefined && !authReplayUsed;
        if ((!auth && !transient.has(response.statusCode)) || budget.remainingAdditionalDispatches() === 0) {
            return response;
        }
        const retryAfter = auth ? undefined : retryAfterHints.get(response);
        if (retryAfter === null) {
            return response;
        }
        const delay = planRetry({ safety: 'read-only', reason: auth ? 'auth-401' : 'transient', authReplayUsed,
            remainingDispatches: budget.remainingAdditionalDispatches(), retryOrdinal,
            remainingMs: budget.remainingMs(), retryAfter, wallNowMs: Date.now(), random: random() }, policy);
        if (delay === undefined) {
            return response;
        }
        await waitForRetry(delay, budget);
        if (budget.remainingAdditionalDispatches() === 0) {
            return response;
        }
        if (auth && refresh !== undefined) {
            authReplayUsed = true;
            try {
                const next = await refresh(budget);
                budget.remainingMs();
                bearerAuthorizationHeaders(next);
                bearer = next;
            } catch {
                // Do not surface credential-provider exceptions or raw tokens.
                budget.remainingMs();
                throw new HttpBudgetError('invalid');
            }
            if (budget.remainingAdditionalDispatches() === 0) {
                return response;
            }
        }
        response = await attempt(true, bearer);
        retryOrdinal++;
    }
}
