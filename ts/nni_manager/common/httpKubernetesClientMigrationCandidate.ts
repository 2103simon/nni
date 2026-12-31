// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.
import { KubernetesOwnedCallsiteCandidate, KubernetesCrdRoute, KubernetesRequestBuilder, KubernetesOwnedSender } from './httpKubernetesCallsiteCandidate';

// Explicit dependency injection until deployment configuration and credential ownership are validated.
export interface KubernetesClientBinding {
    readonly origin: string;
    readonly build: KubernetesRequestBuilder;
    readonly send: KubernetesOwnedSender;
    readonly app: string;
    readonly experiment: string;
    readonly selectorKind?: 'trialId' | 'envId';
}
class BoundClient {
    private currentNamespace = 'default';
    private readonly binding: KubernetesClientBinding;
    private readonly route: KubernetesCrdRoute | undefined;
    constructor(binding: KubernetesClientBinding, route?: KubernetesCrdRoute, namespace = 'default') {
        this.binding = Object.freeze({ ...binding });
        this.route = route === undefined ? undefined : Object.freeze({ ...route });
        this.selectNamespace(namespace);
    }
    private make(namespace: string): KubernetesOwnedCallsiteCandidate {
        const b = this.binding;
        return new KubernetesOwnedCallsiteCandidate(b.origin, namespace, b.build, b.send, b.app, b.experiment, this.route, b.selectorKind);
    }
    protected selectNamespace(namespace: string): void {
        this.make(namespace);
        this.currentNamespace = namespace;
    }
    protected get selectedNamespace(): string { return this.currentNamespace; }
    protected owned(): KubernetesOwnedCallsiteCandidate { return this.make(this.currentNamespace); }
}
export class GeneralK8sClient extends BoundClient {
    constructor(binding: KubernetesClientBinding) { super(binding); }
    public set setNamespace(namespace: string) { this.selectNamespace(namespace); }
    public get getNamespace(): string { return this.selectedNamespace; }
    public async getStorageClass(): Promise<string> { return this.owned().getStorageClass(); }
    public async createDeployment(manifest: unknown): Promise<string> { return this.owned().createDeployment(manifest); }
    public async deleteDeployment(name: string): Promise<boolean> { return this.owned().deleteDeployment(name); }
    public async createConfigMap(manifest: unknown): Promise<boolean> { return this.owned().createConfigMap(manifest); }
    public async createPersistentVolumeClaim(manifest: unknown): Promise<boolean> { return this.owned().createPersistentVolumeClaim(manifest); }
    public async createSecret(manifest: unknown): Promise<boolean> { return this.owned().createSecret(manifest); }
}
export class KubernetesCRDClient extends BoundClient {
    constructor(binding: KubernetesClientBinding, route: KubernetesCrdRoute,
        private readonly kind: string, private readonly version: string, private readonly container: string,
        namespace = 'default') { super(binding, route, namespace); }
    public get namespace(): string { return this.selectedNamespace; }
    public set namespace(value: string) { this.selectNamespace(value); }
    public get containerName(): string { return this.container; }
    public get jobKind(): string { return this.kind; }
    public get apiVersion(): string { return this.version; }
    public async createKubernetesJob(manifest: unknown): Promise<boolean> { return this.owned().createKubernetesJob(manifest); }
    public async getKubernetesJob(name: string): Promise<unknown> { return this.owned().getKubernetesJob(name); }
    public async deleteKubernetesJob(labels: Map<string, string>): Promise<boolean> { return this.owned().deleteKubernetesJob(labels); }
}
export class KubeflowOperatorClientFactory {
    public static createClient(operator: string, version: string, binding: KubernetesClientBinding): KubernetesCRDClient {
        if (!['v1alpha2', 'v1beta1', 'v1beta2', 'v1'].includes(version)) { throw new Error('Unsupported Kubeflow API version'); }
        if (operator === 'tf-operator') {
            return new KubernetesCRDClient(binding, { group: 'kubeflow.org', version, plural: 'tfjobs' }, 'TFJob', version, 'tensorflow');
        }
        if (operator === 'pytorch-operator') {
            return new KubernetesCRDClient(binding, { group: 'kubeflow.org', version, plural: 'pytorchjobs' }, 'PyTorchJob', version, 'pytorch');
        }
        throw new Error('Unsupported Kubeflow operator');
    }
}
export class FrameworkControllerClientFactory {
    public static createClient(namespace: string | undefined, binding: KubernetesClientBinding): KubernetesCRDClient {
        return new KubernetesCRDClient(binding, { group: 'frameworkcontroller.microsoft.com', version: 'v1', plural: 'frameworks' },
            'Framework', 'v1', 'framework', namespace === undefined ? 'default' : namespace);
    }
}
