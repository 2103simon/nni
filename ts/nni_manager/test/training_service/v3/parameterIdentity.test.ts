// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'node:assert/strict';

import { TrialJobApplicationForm } from 'common/trainingService';
import type { TrainingServiceV3, Parameter } from 'common/training_service_v3';
import { V3asV1 } from 'training_service/v3/compat';

// Use the real adapter with a controllable V3 backend, without starting processes.
const factory = require('training_service/v3/factory') as typeof import('training_service/v3/factory');

describe('training service V3 trial parameter identity', () => {
    let service: V3asV1;
    let running: Promise<void>;
    let request: Parameters<TrainingServiceV3['onRequestParameter']>[0];
    let ended: Parameters<TrainingServiceV3['onTrialEnd']>[0];
    let started: Parameters<TrainingServiceV3['onTrialStart']>[0];
    let create: TrainingServiceV3['createTrial'];
    let attempts: string[];
    let sent: Map<string, Parameter>;

    function form(sequenceId: number, id?: string): TrialJobApplicationForm {
        return {
            sequenceId,
            hyperParameters: {
                index: 0,
                value: JSON.stringify({ parameter_id: sequenceId, parameters: { x: sequenceId } })
            },
            ...(id === undefined ? {} : { id, envId: 'env' })
        };
    }

    beforeEach(() => {
        attempts = [];
        sent = new Map();
        create = async (_env, _command, _directory, _sequence, id) => {
            assert.ok(id);
            return id;
        };
        const backend: TrainingServiceV3 = {
            init: async () => {},
            start: async () => [{ id: 'env' }],
            stop: async () => {},
            uploadDirectory: async () => {},
            createTrial: async (env, command, directory, sequence, id) => {
                assert.ok(id, 'adapter must reserve ID before launching');
                attempts.push(id);
                return create(env, command, directory, sequence, id);
            },
            stopTrial: async () => {},
            sendParameter: async (id, parameter) => {
                assert.ok(!sent.has(id), 'duplicate parameter delivery');
                sent.set(id, parameter);
            },
            onRequestParameter: cb => { request = cb; },
            onTrialStart: cb => { started = cb; },
            onTrialEnd: cb => { ended = cb; },
            onMetric: () => {},
            onEnvironmentUpdate: () => {},
            downloadTrialDirectory: async () => ''
        };
        const originalFactory = factory.trainingServiceFactoryV3;
        try {
            factory.trainingServiceFactoryV3 = () => backend;
            service = new V3asV1({ platform: 'local', trialCommand: 'unused', trialCodeDirectory: '.' });
        } finally {
            factory.trainingServiceFactoryV3 = originalFactory;
        }
        running = service.run();
    });

    afterEach(async () => {
        await service.cleanUp();
        await running;
    });

    it('assigns parameters by ID when requests arrive in reverse order', async () => {
        const a = form(0);
        const b = form(1);
        const [first, second] = await Promise.all([service.submitTrialJob(a), service.submitTrialJob(b)]);
        assert.notEqual(first.id, second.id);
        await request(second.id);
        await request(first.id);
        assert.equal(sent.get(first.id), a.hyperParameters.value);
        assert.equal(sent.get(second.id), b.hyperParameters.value);
        assert.equal(first.form, a);
        assert.equal(second.form, b);
    });

    it('handles a parameter request before createTrial resolves', async () => {
        create = async (_env, _command, _directory, _sequence, id) => {
            await started(id!, Date.now());
            await request(id!);
            return id!;
        };
        const a = form(2);
        const trial = await service.submitTrialJob(a);
        assert.equal(sent.get(trial.id), a.hyperParameters.value);
        assert.equal(trial.status, 'RUNNING');
        assert.equal(trial.form, a);
    });

    it('reserves resumed trial parameters before createTrial resolves', async () => {
        create = async (_env, _command, _directory, _sequence, id) => {
            await request(id!);
            return id!;
        };
        const a = form(3, 'resume1');
        const trial = await service.submitTrialJob(a);
        assert.equal(trial.id, 'resume1');
        assert.equal(sent.get(trial.id), a.hyperParameters.value);
    });

    it('cleans failed resume and creation attempts before falling back', async () => {
        create = async (_env, _command, _directory, _sequence, id) => {
            if (attempts.length === 1) return null;
            if (attempts.length === 2) throw new Error('test creation failure');
            return id!;
        };
        const a = form(4, 'resume2');
        const trial = await service.submitTrialJob(a);
        assert.equal(attempts.length, 3);
        assert.equal(attempts[0], 'resume2');
        assert.notEqual(trial.id, 'resume2');
        assert.equal(trial.id, attempts[2]);
        await request(attempts[0]);
        await request(attempts[1]);
        assert.equal(sent.size, 0);
        await request(trial.id);
        assert.equal(sent.get(trial.id), a.hyperParameters.value);
    });

    it('does not send another trial parameters to unknown, finished or repeated requests', async () => {
        const a = await service.submitTrialJob(form(5));
        const b = await service.submitTrialJob(form(6));
        await request('unknown');
        assert.equal(sent.size, 0);
        await ended(a.id, Date.now(), 1);
        await request(a.id);
        assert.equal(sent.size, 0);
        await request(b.id);
        await request(b.id);
        assert.equal(sent.size, 1);
        assert.equal(sent.get(b.id), b.form.hyperParameters.value);
    });

    it('rejects a backend that returns a different trial ID', async () => {
        create = async () => 'different';
        await assert.rejects(service.submitTrialJob(form(7)), /instead of/);
        await request(attempts[0]);
        await request('different');
        assert.equal(sent.size, 0);
    });
});
