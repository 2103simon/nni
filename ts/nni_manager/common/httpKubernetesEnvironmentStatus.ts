// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

type JobStatus = 'WAITING' | 'RUNNING' | 'FAILED' | 'SUCCEEDED';
function record(value: unknown): Record<string, unknown> | undefined {
    return value !== null && typeof value === 'object' && !Array.isArray(value) ? value as Record<string, unknown> : undefined;
}
export function readKubernetesEnvironmentStatus(job: unknown, framework: boolean): JobStatus | undefined {
    const root = record(job);
    if (!root) { throw new Error('Invalid Kubernetes job response'); }
    if (root['status'] === undefined) { return undefined; }
    const status = record(root['status']);
    if (!status) { throw new Error('Invalid Kubernetes job status'); }
    if (framework) {
        switch (status['state']) {
            case 'AttemptCreationPending': case 'AttemptCreationRequested': case 'AttemptPreparing': return 'WAITING';
            case 'AttemptRunning': return 'RUNNING';
            case 'Completed': {
                const completion = record(record(record(status['attemptStatus'])?.['completionStatus'])?.['type']);
                if (completion?.['name'] === 'Succeeded') { return 'SUCCEEDED'; }
                if (completion?.['name'] === 'Failed') { return 'FAILED'; }
                throw new Error('Invalid FrameworkController completion status');
            }
            default: return undefined;
        }
    }
    if (status['conditions'] === undefined) { return undefined; }
    if (!Array.isArray(status['conditions'])) { throw new Error('Invalid Kubernetes job conditions'); }
    const conditions = status['conditions'] as unknown[];
    if (conditions.length === 0) { return undefined; }
    const latest = record(conditions[conditions.length - 1]);
    if (!latest || typeof latest['type'] !== 'string') { throw new Error('Invalid Kubernetes job condition'); }
    switch (latest['type']) {
        case 'Created': return 'WAITING';
        case 'Running': return 'RUNNING';
        case 'Failed': return 'FAILED';
        case 'Succeeded': return 'SUCCEEDED';
        default: return undefined;
    }
}
