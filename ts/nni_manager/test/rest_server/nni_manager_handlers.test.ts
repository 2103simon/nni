// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

'use strict';

import { expect } from 'chai';
import { mkdtempSync, rmSync, readFileSync, readdirSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';

import { IocShim } from 'common/ioc_shim';
import { Database, DataStore } from '../../common/datastore';
import { ExperimentProfile, Manager } from '../../common/manager';
import { TrainingService } from '../../common/trainingService';
import { cleanupUnitTest, prepareUnitTest } from '../../common/utils';
import { SqlDB } from '../../core/sqlDatabase';
import { MockedDataStore } from '../mock/datastore';
import { MockedTrainingService } from '../mock/trainingService';
import { RestServer, UnitTestHelpers } from 'rest_server';
import { MockedNNIManager } from '../mock/nniManager';
import { MockedExperimentManager } from '../mock/experimentManager';
import { TensorboardManager } from '../../common/tensorboardManager';
import { MockTensorboardManager } from '../mock/mockTensorboardManager';
import { UnitTestHelpers as ExpsMgrHelpers } from 'extensions/experiments_manager';
import globals from 'common/globals/unittest';
import { createRestHandler } from 'rest_server/restHandler';

let restServer: RestServer;

describe('Unit test for rest handler', () => {

    let ROOT_URL: string;
    let datastoreDirectory: string | undefined;

    before(async () => {
        ExpsMgrHelpers.setExperimentsManager(new MockedExperimentManager());
        prepareUnitTest();
        IocShim.clear();
        IocShim.bind(Database, SqlDB);
        datastoreDirectory = mkdtempSync(path.join(tmpdir(), 'nni-rest-datastore-'));
        IocShim.bindInstance(DataStore, new MockedDataStore(datastoreDirectory));
        IocShim.bind(TrainingService, MockedTrainingService);
        IocShim.bind(Manager, MockedNNIManager);
        IocShim.bind(TensorboardManager, MockTensorboardManager);
        restServer = new RestServer(0, '');
        await restServer.start();
        const port = UnitTestHelpers.getPort(restServer);
        ROOT_URL = `http://localhost:${port}/api/v1/nni`;
        globals.rest.registerExpressRouter('/api/v1/nni', createRestHandler());
    });

    after(() => {
        try {
            restServer.shutdown();
            cleanupUnitTest();
        } finally {
            if (datastoreDirectory !== undefined) { rmSync(datastoreDirectory, { recursive: true, force: true }); }
        }
    });

    it('Test GET check-status', async () => {
        const res = await fetch(`${ROOT_URL}/check-status`, { signal: AbortSignal.timeout(10000), redirect: 'error' });
        expect(res.status).to.equal(200);
        await res.text();
        expect(datastoreDirectory).to.be.a('string');
        expect(readdirSync(datastoreDirectory!).sort()).to.deep.equal(['metrics.json', 'trial_jobs.json']);
        const metrics = JSON.parse(readFileSync(path.join(datastoreDirectory!, 'metrics.json'), 'utf8'));
        const trials = JSON.parse(readFileSync(path.join(datastoreDirectory!, 'trial_jobs.json'), 'utf8'));
        expect(metrics.name).to.equal('metrics');
        expect(trials.name).to.equal('trial_jobs');
        expect(metrics.data).to.have.length(1);
        expect(trials.data).to.have.length(1);
    });

    it('Test GET trial-jobs/:id', async () => {
        const res = await fetch(`${ROOT_URL}/trial-jobs/1234`, { signal: AbortSignal.timeout(10000), redirect: 'error' });
        expect(res.status).to.equal(200);
        expect((await res.json() as { trialJobId: string }).trialJobId).to.equal('1234');
    });

    it('Test GET experiment', async () => {
        const res = await fetch(`${ROOT_URL}/experiment`, { signal: AbortSignal.timeout(10000), redirect: 'error' });
        expect(res.status).to.equal(200);
        await res.text();
    });

    it('Test GET trial-jobs', async () => {
        const res = await fetch(`${ROOT_URL}/trial-jobs`, { signal: AbortSignal.timeout(10000), redirect: 'error' });
        expect(res.status).to.equal(200);
        await res.text();
    });

    it('Test GET experiments-info', async () => {
        const res = await fetch(`${ROOT_URL}/experiments-info`, { signal: AbortSignal.timeout(10000), redirect: 'error' });
        expect(res.status).to.equal(200);
        await res.text();
    });

    it('Test change concurrent-trial-jobs', async () => {
        const res = await fetch(`${ROOT_URL}/experiment`, { signal: AbortSignal.timeout(10000), redirect: 'error' });
        expect(res.status).to.equal(200);
        const profile: ExperimentProfile = await res.json() as ExperimentProfile;
        if (profile.params && profile.params.trialConcurrency) {
            profile.params.trialConcurrency = 10;
        }
        const response = await fetch(`${ROOT_URL}/experiment?update_type=TRIAL_CONCURRENCY`, {
            method: 'PUT', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(profile),
            signal: AbortSignal.timeout(10000), redirect: 'error'
        });
        expect(response.status).to.equal(200);
        await response.text();
    });

    // Characterize the existing REST forwarding contract with a mocked manager.
    // These are not assertions that arbitrary input is valid for real training services.
    it('Forwards experiment creation body unchanged', async () => {
        const manager = IocShim.get<Manager>(Manager);
        const original = manager.startExperiment;
        let received: unknown;
        const body = { experimentName: 'validation-regression', trainingService: { platform: 'local' },
            trialConcurrency: 2, searchSpace: { x: { _type: 'choice', _value: [1, 2] } } };
        manager.startExperiment = async (config) => {
            received = config;
            return 'test-experiment';
        };
        try {
            const response = await fetch(ROOT_URL + '/experiment', {
                method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body)
            });
            expect(response.status).to.equal(200);
            expect(await response.json()).to.deep.equal({ experiment_id: 'test-experiment' });
            expect(received).to.deep.equal(body);
        } finally {
            manager.startExperiment = original;
        }
    });

    it('Forwards cluster metadata keys and JSON values unchanged', async () => {
        const manager = IocShim.get<Manager>(Manager);
        const original = manager.setClusterMetadata;
        const received: Array<[string, string]> = [];
        const body = { local_config: { reuse: false }, remote_config: { reuse: true } };
        manager.setClusterMetadata = async (key, value) => { received.push([key, value]); };
        try {
            const response = await fetch(ROOT_URL + '/experiment/cluster-metadata', {
                method: 'PUT', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(body)
            });
            expect(response.status).to.equal(200);
            await response.text();
            expect(received).to.deep.equal(Object.entries(body).map(([key, value]) => [key, JSON.stringify(value)]));
        } finally {
            manager.setClusterMetadata = original;
        }
    });

    it('Preserves experiment creation error response', async () => {
        const manager = IocShim.get<Manager>(Manager);
        const original = manager.startExperiment;
        manager.startExperiment = async () => { throw new Error('test manager rejection'); };
        try {
            const response = await fetch(ROOT_URL + '/experiment', {
                method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({})
            });
            expect(response.status).to.equal(500);
            expect(await response.json()).to.deep.equal({ error: 'test manager rejection' });
        } finally {
            manager.startExperiment = original;
        }
    });
});
