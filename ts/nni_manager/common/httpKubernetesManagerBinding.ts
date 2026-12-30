// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { homedir } from 'node:os';
import { getLogger } from './log';
import { TransportResourceGate } from './httpResourceGate';
import { createKubernetesReusableBinding, KubernetesReusableBinding } from './httpKubernetesReusableBindingCandidate';
import { loadOwnedKubernetesConfig } from './httpKubernetesConfigCandidate';

export const managerTransportGate = new TransportResourceGate();

export function createManagerKubernetesBinding(experiment: string, selectorKind: 'trialId' | 'envId'): KubernetesReusableBinding {
    const config = loadOwnedKubernetesConfig(process.env, homedir());
    const logger = getLogger('KubernetesTransport');
    let warned = false;
    const deployment = createKubernetesReusableBinding(config, { gate: managerTransportGate, app: 'nni-kubernetes-trial', experiment,
        environment: { ...process.env }, allowInsecureApi: config.getCurrentCluster()?.skipTLSVerify === true, operationTimeoutMs: 120000,
        responseBytes: 32 * 1024 * 1024, teardownMs: 10000, additionalDispatches: 2,
        retry: { statuses: [408, 429, 500, 502, 503, 504], baseMs: 250, capMs: 5000 },
        warn: message => { if (!warned) { warned = true; logger.warning(message); } } });
    return Object.freeze({ ...deployment, binding: Object.freeze({ ...deployment.binding, selectorKind }) });
}
