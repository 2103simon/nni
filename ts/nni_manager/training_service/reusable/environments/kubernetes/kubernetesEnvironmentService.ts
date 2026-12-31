// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { execCommand } from 'common/exec_command';
import { readKubernetesRegistryCredential } from 'common/httpKubernetesRegistryCredential';
import { readKubernetesEnvironmentStatus } from 'common/httpKubernetesEnvironmentStatus';
import path from 'path';
import type { KubernetesReusableBinding } from 'common/httpKubernetesReusableBindingCandidate';
import {Base64} from 'js-base64';
import {String} from 'typescript-string-operations';
import { ExperimentStartupInfo } from 'common/experimentStartupInfo';
import { getLogger, Logger } from 'common/log';
import { EnvironmentInformation, EnvironmentService } from 'training_service/reusable/environment';
import {GeneralK8sClient, KubernetesCRDClient} from 'training_service/kubernetes/kubernetesApiClient';
import {AzureStorageClientUtility, OwnedAzureFiles, readAzureStorageKey} from 'training_service/kubernetes/azureStorageClientUtils';
import {uniqueString} from 'common/utils';

export class KubernetesEnvironmentService extends EnvironmentService {
    protected azureStorageClient?: OwnedAzureFiles;
    protected azureStorageShare?: string;
    protected azureStorageSecretName?: string;
    protected azureStorageAccountName?: string;
    protected genericK8sClient: GeneralK8sClient;
    protected kubernetesCRDClient?: KubernetesCRDClient;
    protected experimentRootDir: string;
    protected experimentId: string;
    
    //  experiment root dir in NFS
    protected environmentLocalTempFolder: string;
    protected NNI_KUBERNETES_TRIAL_LABEL: string = 'nni-kubernetes-trial';
    protected CONTAINER_MOUNT_PATH: string;
    protected log: Logger = getLogger('KubernetesEnvironmentService');
    protected environmentWorkingFolder: string;
    protected nfsRootDir: string;

    constructor(_config: any, info: ExperimentStartupInfo, protected readonly deployment: KubernetesReusableBinding) {
        super();
        this.CONTAINER_MOUNT_PATH = '/tmp/mount';
        if (deployment.binding.app !== this.NNI_KUBERNETES_TRIAL_LABEL || deployment.binding.experiment !== info.experimentId || deployment.binding.selectorKind !== 'envId' || deployment.snapshot().closed) {
            throw new Error('Invalid Kubernetes environment binding');
        }
        this.genericK8sClient = new GeneralK8sClient(deployment.binding);
        this.genericK8sClient.setNamespace = _config.namespace ?? deployment.namespace;
        this.experimentRootDir = info.logDir;
        this.environmentLocalTempFolder = path.join(this.experimentRootDir, "environment-temp");
        this.nfsRootDir = path.join(this.experimentRootDir, "nfs-root");
        this.experimentId = info.experimentId;
        this.environmentWorkingFolder = path.join(this.CONTAINER_MOUNT_PATH, 'nni', this.experimentId);
    }

    public override closeTransport(): void { this.deployment.close(); }

    public get environmentMaintenceLoopInterval(): number {
        return 5000;
    }

    public get hasStorageService(): boolean {
        return false;
    }

    public get getName(): string {
        return 'kubernetes';
    }

    protected async createAzureStorage(vaultName: string, valutKeyName: string): Promise<void> {
        try {
            const storageAccountKey = await readAzureStorageKey(vaultName, valutKeyName);
            if (this.azureStorageAccountName === undefined) {
                throw new Error('azureStorageAccountName not initialized!');
            }
            //create storage client
            const storageClient = new OwnedAzureFiles(this.azureStorageAccountName, storageAccountKey);
            if (!await AzureStorageClientUtility.createShare(storageClient, this.azureStorageShare)) {
                throw new Error('Azure share creation failed');
            }
            //create sotrage secret
            const secretName = String.Format('nni-secret-{0}', uniqueString(8)
                .toLowerCase());
            if (this.genericK8sClient === undefined) {
                throw new Error("genericK8sClient undefined!");
            }
            const namespace = this.genericK8sClient.getNamespace ?? "default";
            const created = await this.genericK8sClient.createSecret(
                {
                    apiVersion: 'v1',
                    kind: 'Secret',
                    metadata: {
                        name: secretName,
                        namespace: namespace,
                        labels: {
                            app: this.NNI_KUBERNETES_TRIAL_LABEL,
                            expId: this.experimentId
                        }
                    },
                    type: 'Opaque',
                    data: {
                        azurestorageaccountname: Base64.encode(this.azureStorageAccountName),
                        azurestorageaccountkey: Base64.encode(storageAccountKey)
                    }
                }
            );
            if (!created) { throw new Error('Azure Secret creation failed'); }
            this.azureStorageClient = storageClient;
            this.azureStorageSecretName = secretName;
        } catch {
            throw new Error('Azure storage provisioning failed');
        }

        return Promise.resolve();
    }

    /**
     * upload local directory to azureStorage
     * @param srcDirectory the source directory of local folder
     * @param destDirectory the target directory in azure
     * @param uploadRetryCount the retry time when upload failed
     */
    protected async uploadFolderToAzureStorage(srcDirectory: string, destDirectory: string, uploadRetryCount: number | undefined): Promise<string> {
        if (this.azureStorageClient === undefined) {
            throw new Error('azureStorageClient is not initialized');
        }
        try {
            if (!await AzureStorageClientUtility.uploadDirectory(this.azureStorageClient, destDirectory,
                this.azureStorageShare, srcDirectory, uploadRetryCount ?? 2)) { return ''; }
            return `https://${this.azureStorageAccountName}.file.core.windows.net/${this.azureStorageShare}/${destDirectory}`;
        } catch {
            this.log.error('Azure directory upload failed');
            return '';
        }
    }

    protected async createNFSStorage(nfsServer: string, nfsPath: string): Promise<void> {
        await execCommand(`mkdir -p ${this.nfsRootDir}`);
        try {
            await execCommand(`sudo mount ${nfsServer}:${nfsPath} ${this.nfsRootDir}`);
        } catch (error) {
            const mountError: string = `Mount NFS ${nfsServer}:${nfsPath} to ${this.nfsRootDir} failed, error is ${error}`;
            this.log.error(mountError);

            return Promise.reject(mountError);
        }

        return Promise.resolve();
    }
    protected async createPVCStorage(pvcPath: string): Promise<void> {
        try {
            await execCommand(`mkdir -p ${pvcPath}`);
            await execCommand(`sudo ln -s ${pvcPath} ${this.environmentLocalTempFolder}`);
        } catch (error) {
            const linkError: string = `Linking ${pvcPath} to ${this.environmentLocalTempFolder} failed, error is ${error}`;
            this.log.error(linkError);

            return Promise.reject(linkError);
        }

        return Promise.resolve();
    }

    protected async createRegistrySecret(filePath: string | undefined): Promise<string | undefined> {
        if (filePath === undefined || filePath === '') {
            return undefined;
        }
        const body = readKubernetesRegistryCredential(filePath);
        const registrySecretName = String.Format('nni-secret-{0}', uniqueString(8)
            .toLowerCase());
        const namespace = this.genericK8sClient.getNamespace ?? "default";
        await this.genericK8sClient.createSecret(
            {
                apiVersion: 'v1',
                kind: 'Secret',
                metadata: {
                    name: registrySecretName,
                    namespace: namespace,
                    labels: {
                        app: this.NNI_KUBERNETES_TRIAL_LABEL,
                        expId: this.experimentId
                    }
                },
                type: 'kubernetes.io/dockerconfigjson',
                data: {
                    '.dockerconfigjson': body
                }
            }
        );
        return registrySecretName;
    }


    public async refreshEnvironmentsStatus(environments: EnvironmentInformation[]): Promise<void> {
        const client = this.kubernetesCRDClient;
        if (!client) { throw new Error('Kubernetes CRD client not initialized'); }
        const pending = environments.filter(environment => !['SUCCEEDED', 'FAILED', 'USER_CANCELED'].includes(environment.status));
        const outcomes = await Promise.allSettled(pending.map(async environment => {
            const name = ('nniexp' + this.experimentId + 'env' + environment.id).toLowerCase();
            const status = readKubernetesEnvironmentStatus(await client.getKubernetesJob(name), false);
            if (status !== undefined && !['SUCCEEDED', 'FAILED', 'USER_CANCELED'].includes(environment.status)) {
                environment.setStatus(status);
            }
        }));
        if (outcomes.some(outcome => outcome.status === 'rejected')) { throw new Error('Kubernetes environment status collection failed'); }
    }

    public async startEnvironment(_environment: EnvironmentInformation): Promise<void> {
        throw new Error("Not implemented");
    }

    public async stopEnvironment(environment: EnvironmentInformation): Promise<void> {
        if (this.kubernetesCRDClient === undefined) {
            throw new Error('kubernetesCRDClient not initialized!');
        }
        try {
            await this.kubernetesCRDClient.deleteKubernetesJob(new Map(
                [
                    ['app', this.NNI_KUBERNETES_TRIAL_LABEL],
                    ['expId', this.experimentId],
                    ['envId', environment.id]
                ]
            ));
        } catch (err) {
            const errorMessage: string = `Delete env ${environment.id} failed: ${err}`;
            this.log.error(errorMessage);

            return Promise.reject(errorMessage);
        }
    }

    public generatePodResource(memory: number, cpuNum: number, gpuNum: number): any {
        const resources: any = {
            memory: `${memory}Mi`,
            cpu: `${cpuNum}`
        };

        if (gpuNum !== 0) {
            resources['nvidia.com/gpu'] = `${gpuNum}`;
        }

        return resources;
    }
}
