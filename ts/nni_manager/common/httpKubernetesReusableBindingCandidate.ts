// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { AdditionalDispatchBudget, HttpBudgetError, HttpOperationBudget } from './httpOperationBudget';
import { createKubernetesDeploymentBinding } from './httpKubernetesDeploymentBindingCandidate';
import type { LoadedKubernetesConfig, KubernetesDeploymentScope, KubernetesDeploymentBinding } from './httpKubernetesDeploymentBindingCandidate';
import type { KubernetesRequestPlan, KubernetesOwnedRequest } from './httpKubernetesCallsiteCandidate';
import type { KubernetesClientBinding } from './httpKubernetesClientMigrationCandidate';

export interface KubernetesReusableScope extends Omit<KubernetesDeploymentScope, 'budget'> {
    readonly operationTimeoutMs: number;
    readonly additionalDispatches?: number;
}
export interface KubernetesReusableBinding extends KubernetesDeploymentBinding {
    close(): void;
    snapshot(): { active: number; closed: boolean };
}

/** Static selected configuration; independently owned dispatch budgets, shared resource gate.
 * Closing the binding aborts queued and active sends; only the transport can release its lease.
 * No retry or native SDK send. Budget begins at owned send, not at SDK request construction. */
export function createKubernetesReusableBinding(config: LoadedKubernetesConfig, scope: KubernetesReusableScope): KubernetesReusableBinding {
    const current = config.getCurrentContext();
    const contexts = config.getContexts().filter(c => c.name === current);
    const cluster = config.getCurrentCluster(), user = config.getCurrentUser();
    if (!cluster || !user || contexts.length !== 1) { throw new HttpBudgetError('invalid'); }
    const c = Object.freeze({ ...cluster }), u = Object.freeze({ ...user }), ctx = Object.freeze({ ...contexts[0] });
    const reader = config.readBearer, provider = config.credentialProvider, basic = config.basicAuthorization;
    if (provider !== undefined && (reader !== undefined || basic !== undefined || u.token != null || u.certData != null || u.keyData != null)) { throw new HttpBudgetError('invalid'); }
    if (reader !== undefined && typeof reader !== 'function') { throw new HttpBudgetError('invalid'); }
    const selected: LoadedKubernetesConfig = {
        getCurrentContext: () => current, getCurrentCluster: () => c, getCurrentUser: () => u, getContexts: () => [ctx], basicAuthorization: basic
    };
    const settings = Object.freeze({ ...scope, environment: Object.freeze({ ...scope.environment }), retry: scope.retry === undefined ? undefined : Object.freeze({ ...scope.retry, statuses: Object.freeze([...scope.retry.statuses]) }) });
    const controller = new AbortController();
    const newBudget = (): HttpOperationBudget => new HttpOperationBudget(settings.operationTimeoutMs, new AdditionalDispatchBudget(settings.additionalDispatches ?? 0), controller.signal);
    const preflight = newBudget();
    let validated: KubernetesDeploymentBinding;
    try {
        // Preflight constructs factories but never dispatches. Actual scoped sends retain their warning.
        validated = createKubernetesDeploymentBinding(provider === undefined ? selected : { ...selected,
            getCurrentUser: (): typeof u => Object.freeze({ ...u, token: 'nni-exec-preflight-only' }) }, { ...settings, budget: preflight, warn: () => undefined });
    } finally { preflight.close(); }
    let active = 0;
    const ensureOpen = (): void => { if (controller.signal.aborted) { throw new HttpBudgetError('closed'); } };
    const binding: KubernetesClientBinding = Object.freeze({
        origin: validated.binding.origin, app: validated.binding.app, experiment: validated.binding.experiment,
        build: async (plan: KubernetesRequestPlan) => { ensureOpen(); return validated.binding.build(plan); },
        send: async (request: KubernetesOwnedRequest) => {
            ensureOpen();
            const budget = newBudget();
            active++;
            try {
                // Resolve the selected credential before each independent send; never fall back to the initial snapshot.
                const readCurrent = (owner: HttpOperationBudget): string => {
                    owner.remainingMs();
                    if (reader === undefined) { throw new HttpBudgetError('invalid'); }
                    const value = reader();
                    owner.remainingMs();
                    return value;
                };
                const currentBearer = provider !== undefined ? await provider.read(budget, settings.gate) : reader === undefined ? undefined : readCurrent(budget);
                const operationConfig: LoadedKubernetesConfig = reader === undefined && provider === undefined ? selected : {
                    ...selected, getCurrentUser: () => Object.freeze({ ...u, token: currentBearer })
                };
                const operation = createKubernetesDeploymentBinding(operationConfig, { ...settings, budget,
                    refreshBearer: provider !== undefined ? async (owner): Promise<string> => provider.read(owner, settings.gate, currentBearer) :
                        reader === undefined ? undefined : async (owner): Promise<string> => readCurrent(owner) });
                return await operation.binding.send(request);
            } finally { budget.close(); active--; }
        }
    });
    return Object.freeze({ ...validated, binding, close: (): void => controller.abort(),
        snapshot: () => ({ active, closed: controller.signal.aborted }) });
}
