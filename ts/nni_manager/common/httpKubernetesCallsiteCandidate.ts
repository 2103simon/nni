// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { Buffer } from 'node:buffer';
import { isDeepStrictEqual, types } from 'node:util';
import { prepareBoundedMutationJson } from './httpBoundedMutationCandidate';
import { HttpBudgetError } from './httpOperationBudget';
import type { OwnedJsonResponse } from './httpOwnedJsonGet';

export interface KubernetesRequestPlan {
    readonly family: 'apps' | 'core' | 'storage' | 'custom';
    readonly operation: string;
    readonly fields: Readonly<Record<string, unknown>>;
}
export interface KubernetesRequestContext {
    getUrl(): string;
    getHttpMethod(): string;
    getHeaders(): Record<string, string>;
    getBody(): unknown;
}
export interface KubernetesOwnedRequest {
    readonly method: 'GET' | 'POST' | 'DELETE';
    readonly path: string;
    readonly body: string;
}
export type KubernetesRequestBuilder = (plan: KubernetesRequestPlan) => Promise<KubernetesRequestContext>;
export type KubernetesOwnedSender = (request: KubernetesOwnedRequest) => Promise<OwnedJsonResponse>;
export interface KubernetesCrdRoute { readonly group: string; readonly version: string; readonly plural: string; }

const limit = 8 * 1024 * 1024;
function invalid(): never { throw new HttpBudgetError('invalid'); }
function object(value: unknown): Record<string, unknown> {
    if (value === null || typeof value !== 'object' || Array.isArray(value)) { return invalid(); }
    return value as Record<string, unknown>;
}
function dnsLabel(value: string): boolean {
    return typeof value === 'string' && value.length <= 63 && /^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$/.test(value);
}
function resourceName(value: string): string {
    if (typeof value !== 'string' || value.length > 253 || !value.split('.').every(dnsLabel)) { return invalid(); }
    return value;
}
function selectorValue(value: string): boolean {
    return typeof value === 'string' && value.length > 0 && value.length <= 63 && /^[A-Za-z0-9](?:[A-Za-z0-9_.-]*[A-Za-z0-9])?$/.test(value);
}
function validCrd(route: KubernetesCrdRoute): boolean {
    return (route.group === 'kubeflow.org' && ['tfjobs', 'pytorchjobs'].includes(route.plural) &&
        ['v1alpha2', 'v1beta1', 'v1beta2', 'v1'].includes(route.version)) ||
        (route.group === 'frameworkcontroller.microsoft.com' && route.version === 'v1' && route.plural === 'frameworks');
}

/** Candidate for the legacy NNI wrapper methods. Configuration and budget/transport ownership
 * are supplied by a trusted caller; never forward SDK headers or invoke native SDK send. */
export class KubernetesOwnedCallsiteCandidate {
    private readonly origin: string;
    private readonly route: KubernetesCrdRoute | undefined;
    constructor(origin: string, private readonly namespace: string,
        private readonly build: KubernetesRequestBuilder, private readonly send: KubernetesOwnedSender,
        private readonly app: string, private readonly experiment: string, route?: KubernetesCrdRoute,
        private readonly selectorKind: 'trialId' | 'envId' = 'trialId') {
        const url = new URL(origin);
        if (url.protocol !== 'https:' || url.origin !== origin || !dnsLabel(namespace) ||
            !selectorValue(app) || !selectorValue(experiment) || (route !== undefined && !validCrd(route))) { invalid(); }
        this.origin = url.origin;
        this.route = route === undefined ? undefined : Object.freeze({ ...route });
    }

    private async execute(family: KubernetesRequestPlan['family'], operation: string,
        method: KubernetesOwnedRequest['method'], path: string, fields: Record<string, unknown>,
        query: Readonly<Record<string, string>> = {}, body?: unknown): Promise<unknown> {
        const prepared = method === 'POST' ? prepareBoundedMutationJson(body, limit) : undefined;
        const snapshot: unknown = prepared === undefined ? undefined : JSON.parse(prepared.body);
        const context = await this.build(Object.freeze({ family, operation,
            fields: Object.freeze({ ...fields, ...(prepared === undefined ? {} : { body: snapshot }) }) }));
        const rawUrl = context.getUrl();
        if (typeof rawUrl !== 'string' || rawUrl.length > 8192) { return invalid(); }
        const url = new URL(rawUrl);
        if (url.origin !== this.origin || url.username || url.password || url.hash || url.pathname !== path ||
            context.getHttpMethod() !== method || Array.from(url.searchParams).length !== Object.keys(query).length ||
            Object.entries(query).some(([key, value]) => url.searchParams.get(key) !== value)) { return invalid(); }
        const headers = context.getHeaders();
        const seen = new Set<string>();
        for (const [name, value] of Object.entries(headers)) {
            const key = name.toLowerCase();
            if (seen.has(key) || !['accept', 'content-type', 'user-agent'].includes(key) || typeof value !== 'string' ||
                /[\r\n]/.test(value)) { return invalid(); }
            seen.add(key);
            // SDK 2.0.2 emits JSON content-type even for an omitted DELETE body.
            // It is projection metadata only: the owned sender receives no SDK headers.
            if (key === 'content-type' && (method === 'DELETE' ? value !== 'application/json' :
                method !== 'POST' || !/^application\/json(?:;|$)/i.test(value))) { return invalid(); }
        }
        const generated = context.getBody();
        if (prepared === undefined) {
            if (generated !== undefined && generated !== null && generated !== '') { return invalid(); }
        } else {
            if (!seen.has('content-type') || typeof generated !== 'string' || generated.length > limit ||
                Buffer.byteLength(generated, 'utf8') > limit || !isDeepStrictEqual(JSON.parse(generated), JSON.parse(prepared.body))) { return invalid(); }
        }
        const response = await this.send(Object.freeze({ method, path: url.pathname + url.search,
            body: prepared === undefined ? '' : generated as string }));
        if (!Number.isInteger(response.statusCode) || response.statusCode < 200 || response.statusCode > 299) {
            throw new Error('Kubernetes operation failed (HTTP ' + String(response.statusCode) + ')');
        }
        return response.value;
    }

    public async getStorageClass(): Promise<string> {
        const value = object(await this.execute('storage', 'listStorageClass', 'GET', '/apis/storage.k8s.io/v1/storageclasses', {}));
        const items = value['items'];
        if (!Array.isArray(items)) { return invalid(); }
        for (const item of items) {
            const row = object(item);
            const p = row['provisioner'];
            if (typeof p === 'string' && [/microk8s\.io\/hostpath/, /.*cephfs\.csi\.ceph\.com/, /.*azure.*/, /\befs\b/].some(x => x.test(p))) {
                const name = object(row['metadata'])['name'];
                if (typeof name !== 'string' || !name) { return invalid(); }
                return name;
            }
        }
        throw new Error('No StorageClasses are supported');
    }
    public async createDeployment(manifest: unknown): Promise<string> {
        const value = object(await this.execute('apps', 'createNamespacedDeployment', 'POST',
            '/apis/apps/v1/namespaces/' + this.namespace + '/deployments', { namespace: this.namespace }, {}, manifest));
        const uid = object(value['metadata'])['uid'];
        if (typeof uid !== 'string' || !uid) { return invalid(); }
        return uid;
    }
    public async deleteDeployment(name: string): Promise<boolean> {
        await this.execute('apps', 'deleteNamespacedDeployment', 'DELETE',
            '/apis/apps/v1/namespaces/' + this.namespace + '/deployments/' + resourceName(name), { namespace: this.namespace, name });
        return true;
    }
    private async coreCreate(operation: string, resource: string, manifest: unknown): Promise<boolean> {
        await this.execute('core', operation, 'POST', '/api/v1/namespaces/' + this.namespace + '/' + resource,
            { namespace: this.namespace }, {}, manifest);
        return true;
    }
    public async createConfigMap(manifest: unknown): Promise<boolean> { return this.coreCreate('createNamespacedConfigMap', 'configmaps', manifest); }
    public async createPersistentVolumeClaim(manifest: unknown): Promise<boolean> { return this.coreCreate('createNamespacedPersistentVolumeClaim', 'persistentvolumeclaims', manifest); }
    public async createSecret(manifest: unknown): Promise<boolean> { return this.coreCreate('createNamespacedSecret', 'secrets', manifest); }
    private crd(): { path: string; fields: Record<string, unknown> } {
        if (this.route === undefined) { return invalid(); }
        const { group, version, plural } = this.route;
        return { path: '/apis/' + group + '/' + version + '/namespaces/' + this.namespace + '/' + plural,
            fields: { group, version, plural, namespace: this.namespace } };
    }
    public async createKubernetesJob(manifest: unknown): Promise<boolean> {
        const { path, fields } = this.crd();
        await this.execute('custom', 'createNamespacedCustomObject', 'POST', path, fields, {}, manifest);
        return true;
    }
    public async getKubernetesJob(name: string): Promise<unknown> {
        const { path, fields } = this.crd();
        return this.execute('custom', 'getNamespacedCustomObject', 'GET', path + '/' + resourceName(name), { ...fields, name });
    }
    public async deleteKubernetesJob(labels: Map<string, string>): Promise<boolean> {
        // Both existing NNI cleanup call sites supply app and expId, optionally trialId.
        // Reject broadened/injected selectors, including empty maps, before SDK construction.
        if (!types.isMap(labels) || Object.getPrototypeOf(labels) !== Map.prototype || Reflect.ownKeys(labels).length !== 0 || labels.size < 2 || labels.size > 3 || (this.selectorKind === 'envId' && labels.size !== 3) ||
            Map.prototype.get.call(labels, 'app') !== this.app || Map.prototype.get.call(labels, 'expId') !== this.experiment) { return invalid(); }
        const pairs: string[] = [];
        for (const [key, value] of Map.prototype.entries.call(labels) as Iterable<[string, string]>) {
            if (!['app', 'expId', this.selectorKind].includes(key) || !selectorValue(value)) { return invalid(); }
            pairs.push(key + '=' + value);
        }
        const labelSelector = pairs.join(',');
        const { path, fields } = this.crd();
        const query = { labelSelector, propagationPolicy: 'Background' };
        await this.execute('custom', 'deleteCollectionNamespacedCustomObject', 'DELETE', path, { ...fields, ...query }, query);
        return true;
    }
}
