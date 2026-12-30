// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { createRequire } from 'node:module';
import { createSecureContext } from 'node:tls';
import { bearerAuthorizationHeaders, originAuthorizationHeaders, BasicAuthorization, OriginCredential } from './httpBearerAuthorization';
import type { KubernetesCredentialProvider } from './httpKubernetesExecCredential';
import { createKubernetesApiHttpsFactory, pendingDirectHttpsSockets } from './httpDirectHttps';
import { createKubernetesApiProxyHttpsFactory, proxyHttpsSocketSnapshot } from './httpProxyHttps';
import { selectHttpsProxy, ProxyEnvironment } from './httpProxySelection';
import { HttpBudgetError, HttpOperationBudget } from './httpOperationBudget';
import { TransportResourceGate } from './httpResourceGate';
import { HttpPhaseTimer } from './httpPhaseTimer';
import { ownedPhasedKubernetesApiJsonGet, ownedPhasedKubernetesApiJsonPost, ownedPhasedKubernetesApiJsonDelete,
    ownedPhasedKubernetesApiProxyJsonGet, ownedPhasedKubernetesApiProxyJsonPost, ownedPhasedProxyJsonDelete } from './httpOwnedJsonGet';
import { ownedAuthorizedReadOnlyJsonGetWithRetry } from './httpOwnedJsonGet';
import type { OwnedJsonResponse } from './httpOwnedJsonGet';
import type { KubernetesOwnedRequest, KubernetesRequestBuilder, KubernetesRequestContext, KubernetesRequestPlan } from './httpKubernetesCallsiteCandidate';
import type { KubernetesClientBinding } from './httpKubernetesClientMigrationCandidate';

// Public generated API capture; no native SDK network or authentication dispatch.
type FactoryMethod = (fields: Readonly<Record<string, unknown>>) => Promise<unknown>;
type Factory = Record<string, FactoryMethod>;
type Constructor = new (configuration: unknown) => Factory;
const sdkRequire = createRequire(__filename);
function invalid(): never { throw new HttpBudgetError('invalid'); }
function createSdkBuilder(origin: string): KubernetesRequestBuilder {
    const pkg = sdkRequire('@kubernetes/client-node/package.json') as { version: string };
    if (pkg.version !== '2.0.2') { return invalid(); }
    const sdk = sdkRequire('@kubernetes/client-node') as {
        createConfiguration: (options: unknown) => unknown;
        ServerConfiguration: new (origin: string, variables: object) => unknown;
        AppsV1Api: Constructor; CoreV1Api: Constructor; StorageV1Api: Constructor; CustomObjectsApi: Constructor;
    };
    const families = { apps: sdk.AppsV1Api, core: sdk.CoreV1Api, storage: sdk.StorageV1Api, custom: sdk.CustomObjectsApi };
    const allowed = new Set(['storage/listStorageClass', 'apps/createNamespacedDeployment', 'apps/deleteNamespacedDeployment',
        'core/createNamespacedConfigMap', 'core/createNamespacedPersistentVolumeClaim', 'core/createNamespacedSecret',
        'custom/createNamespacedCustomObject', 'custom/getNamespacedCustomObject', 'custom/deleteCollectionNamespacedCustomObject']);
    return async (plan: KubernetesRequestPlan): Promise<KubernetesRequestContext> => {
        if (!allowed.has(plan.family + '/' + plan.operation)) { return invalid(); }
        const stop = new Error('NNI request projection');
        let captured: KubernetesRequestContext | undefined;
        let calls = 0;
        const configuration = sdk.createConfiguration({ baseServer: new sdk.ServerConfiguration(origin, {}), authMethods: {}, middleware: [],
            httpApi: { send(context: KubernetesRequestContext): never { calls++; captured = context; throw stop; } } });
        const factory = new families[plan.family](configuration);
        try { await factory[plan.operation](plan.fields); }
        catch (error) { if (error === stop && calls === 1 && captured !== undefined) { return captured; } throw error; }
        return invalid();
    };
}

// Only the selected, already-loaded KubeConfig projection is accepted here. No credential file read,
// discovery, refresh, exec, basic auth or implicit fallback. These require their own owner integration.
interface SelectedCluster {
    name: string; server: string; skipTLSVerify?: boolean; caData?: string | null; caFile?: string | null;
    tlsServerName?: string | null; proxyUrl?: string | null;
}
interface SelectedUser {
    name: string; token?: string | null; certData?: string | null; keyData?: string | null;
    certFile?: string | null; keyFile?: string | null; authProvider?: unknown; exec?: unknown;
    username?: string | null; password?: string | null; impersonateUser?: string | null;
}
interface SelectedContext { name: string; cluster: string; user: string; namespace?: string; }
export interface LoadedKubernetesConfig {
    getCurrentCluster(): SelectedCluster | null;
    getCurrentUser(): SelectedUser | null;
    getCurrentContext(): string;
    getContexts(): SelectedContext[];
    readonly readBearer?: () => string;
    readonly basicAuthorization?: BasicAuthorization;
    readonly credentialProvider?: KubernetesCredentialProvider;
}
interface OwnerSnapshot { pending: number | undefined; allClosed?: boolean; constructed?: number; distinct?: boolean; }
export interface KubernetesDeploymentScope {
    readonly gate: TransportResourceGate;
    readonly budget: HttpOperationBudget;
    readonly app: string;
    readonly experiment: string;
    readonly environment: ProxyEnvironment;
    readonly allowInsecureApi: boolean;
    readonly proxyCa?: string;
    readonly responseBytes: number;
    readonly teardownMs: number;
    readonly retry?: { readonly statuses: readonly number[]; readonly baseMs: number; readonly capMs: number };
    readonly refreshBearer?: (budget: HttpOperationBudget) => Promise<string>;
    readonly warn: (message: string) => void;
    readonly observeOwner?: (snapshot: () => OwnerSnapshot | undefined) => void;
}
export interface KubernetesDeploymentBinding {
    readonly binding: KubernetesClientBinding;
    readonly namespace: string;
    readonly route: 'direct' | 'http-connect' | 'https-connect';
    readonly scoped: boolean;
    readonly clientCertificate: boolean;
}
function pem(data: string | null | undefined): string | undefined {
    if (data === null || data === undefined) { return undefined; }
    if (typeof data !== 'string' || data.length === 0 || data.length > 1024 * 1024 || !/^[A-Za-z0-9+/]+={0,2}$/.test(data)) { return invalid(); }
    const raw = Buffer.from(data, 'base64');
    if (raw.toString('base64') !== data || raw.length === 0) { return invalid(); }
    const text = raw.toString('utf8');
    if (!Buffer.from(text, 'utf8').equals(raw) || !text.trim()) { return invalid(); }
    return text;
}
/** An explicitly owned, single-operation binding. The trusted caller owns budget closure and shared gate. */
export function createKubernetesDeploymentBinding(config: LoadedKubernetesConfig, scope: KubernetesDeploymentScope): KubernetesDeploymentBinding {
    const cluster = config.getCurrentCluster(), user = config.getCurrentUser();
    const contexts = config.getContexts().filter(c => c.name === config.getCurrentContext());
    const ctx = contexts[0];
    if (!cluster || !user || contexts.length !== 1 || ctx.cluster !== cluster.name || ctx.user !== user.name ||
        cluster.caFile != null || cluster.tlsServerName != null || user.certFile != null || user.keyFile != null ||
        user.exec != null || user.authProvider != null || user.username != null || user.password != null || user.impersonateUser != null ||
        (cluster.skipTLSVerify !== undefined && typeof cluster.skipTLSVerify !== 'boolean') ||
        typeof scope.allowInsecureApi !== 'boolean' || (cluster.skipTLSVerify === true && !scope.allowInsecureApi)) { return invalid(); }
    const namespace = ctx.namespace === undefined ? 'default' : ctx.namespace;
    if (typeof namespace !== 'string' || namespace.length > 63 || !/^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$/.test(namespace)) { return invalid(); }
    if (typeof cluster.server !== 'string' || /[\s\\]/.test(cluster.server) || Array.from(cluster.server).some(character => character.charCodeAt(0) < 32 || character.charCodeAt(0) === 127)) { return invalid(); }
    let url: URL;
    try { url = new URL(cluster.server); } catch { return invalid(); }
    if (url.protocol !== 'https:' || url.username || url.password || url.pathname !== '/' || url.search || url.hash) { return invalid(); }
    const origin = url.origin, scoped = cluster.skipTLSVerify === true;
    const ca = pem(cluster.caData), cert = pem(user.certData), key = pem(user.keyData);
    if ((cert === undefined) !== (key === undefined)) { return invalid(); }
    const token = user.token == null ? undefined : user.token;
    const basic = config.basicAuthorization;
    if (config.credentialProvider !== undefined || (basic !== undefined && (token !== undefined || cert !== undefined)) ||
        (token === undefined && cert === undefined && basic === undefined)) { return invalid(); }
    if (token !== undefined) { bearerAuthorizationHeaders(token); }
    if (basic !== undefined) { originAuthorizationHeaders(basic); }
    const credential: OriginCredential | undefined = basic ?? token;
    try { createSecureContext({ ca, cert, key }); } catch { return invalid(); }
    const proxy = selectHttpsProxy(origin, cluster.proxyUrl, scope.environment);
    const route = proxy.kind === 'direct' ? 'direct' : new URL(proxy.proxyUrl).protocol === 'https:' ? 'https-connect' : 'http-connect';
    const build = createSdkBuilder(origin);
    const { gate, budget, responseBytes, teardownMs, observeOwner, warn } = scope;
    const direct = proxy.kind === 'direct' ? createKubernetesApiHttpsFactory(origin, { ca, clientCertificate: cert, clientKey: key }, scoped, warn) : undefined;
    const proxied = proxy.kind === 'proxy' ? createKubernetesApiProxyHttpsFactory(origin, proxy.proxyUrl,
        { targetCa: ca, proxyCa: scope.proxyCa, targetClientCertificate: cert, targetClientKey: key }, scoped, warn) : undefined;
    const directFactory = (b: HttpOperationBudget, phase?: HttpPhaseTimer): ReturnType<NonNullable<typeof direct>> => {
        if (direct === undefined) { return invalid(); }
        const client = direct(b, phase);
        observeOwner?.(() => ({ pending: pendingDirectHttpsSockets(client) }));
        return client;
    };
    const proxyFactory = (b: HttpOperationBudget, phase?: HttpPhaseTimer): ReturnType<NonNullable<typeof proxied>> => {
        if (proxied === undefined) { return invalid(); }
        const exchange = proxied(b, phase);
        observeOwner?.(() => proxyHttpsSocketSnapshot(exchange));
        return exchange;
    };
    let used = false;
    const binding: KubernetesClientBinding = Object.freeze({ origin, build, app: scope.app, experiment: scope.experiment,
        send: async (request: KubernetesOwnedRequest): Promise<OwnedJsonResponse> => {
            if (used) { return invalid(); }
            used = true;
            if (request.method === 'POST') {
                const body = { body: request.body, contentType: 'application/json' as const };
                return direct !== undefined ? ownedPhasedKubernetesApiJsonPost(gate, budget, directFactory, request.path, body, responseBytes, teardownMs, undefined, credential) :
                    ownedPhasedKubernetesApiProxyJsonPost(gate, budget, proxyFactory, request.path, body, responseBytes, teardownMs, undefined, credential);
            }
            if (request.body !== '') { return invalid(); }
            if (request.method === 'DELETE') {
                return direct !== undefined ? ownedPhasedKubernetesApiJsonDelete(gate, budget, directFactory, request.path, responseBytes, teardownMs, undefined, credential) :
                    ownedPhasedProxyJsonDelete(gate, budget, proxyFactory, request.path, responseBytes, teardownMs, undefined, credential);
            }
            if (request.method !== 'GET') { return invalid(); }
            const attempt = (additional: boolean, bearer?: string): Promise<OwnedJsonResponse> =>
                direct !== undefined ? ownedPhasedKubernetesApiJsonGet(gate, budget, directFactory, request.path, responseBytes, teardownMs, undefined, additional, basic ?? bearer) :
                    ownedPhasedKubernetesApiProxyJsonGet(gate, budget, proxyFactory, request.path, responseBytes, teardownMs, undefined, additional, basic ?? bearer);
            if (scope.retry === undefined) { return attempt(false, token); }
            return ownedAuthorizedReadOnlyJsonGetWithRetry(budget, attempt, { baseMs: scope.retry.baseMs, capMs: scope.retry.capMs },
                { transientStatuses: scope.retry.statuses, refreshBearer: scope.refreshBearer }, token);
        } });
    return Object.freeze({ binding, namespace, route, scoped, clientCertificate: cert !== undefined });
}
