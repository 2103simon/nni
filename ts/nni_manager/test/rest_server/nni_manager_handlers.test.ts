// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

'use strict';

import { assert, expect } from 'chai';
import request from 'request';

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

    before(async () => {
        ExpsMgrHelpers.setExperimentsManager(new MockedExperimentManager());
        prepareUnitTest();
        IocShim.clear();
        IocShim.bind(Database, SqlDB);
        IocShim.bind(DataStore, MockedDataStore);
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
        restServer.shutdown();
        cleanupUnitTest();
    });

    it('Test GET check-status', (done: Mocha.Done) => {
        request.get(`${ROOT_URL}/check-status`, (err: Error, res: request.Response) => {
            if (err) {
                assert.fail(err.message);
            } else {
                expect(res.statusCode).to.equal(200);
            }
            done();
        });
    });

    it('Test GET trial-jobs/:id', (done: Mocha.Done) => {
        request.get(`${ROOT_URL}/trial-jobs/1234`, (err: Error, res: request.Response, body: any) => {
            if (err) {
                assert.fail(err.message);
            } else {
                expect(res.statusCode).to.equal(200);
                expect(JSON.parse(body).trialJobId).to.equal('1234');
            }
            done();
        });
    });

    it('Test GET experiment', (done: Mocha.Done) => {
        request.get(`${ROOT_URL}/experiment`, (err: Error, res: request.Response) => {
            if (err) {
                assert.fail(err.message);
            } else {
                expect(res.statusCode).to.equal(200);
            }
            done();
        });
    });

    it('Test GET trial-jobs', (done: Mocha.Done) => {
        request.get(`${ROOT_URL}/trial-jobs`, (err: Error, res: request.Response) => {
            expect(res.statusCode).to.equal(200);
            if (err) {
                assert.fail(err.message);
            }
            done();
        });
    });

    it('Test GET experiments-info', (done: Mocha.Done) => {
        request.get(`${ROOT_URL}/experiments-info`, (err: Error, res: request.Response) => {
            expect(res.statusCode).to.equal(200);
            if (err) {
                assert.fail(err.message);
            }
            done();
        });
    });

    it('Test change concurrent-trial-jobs', (done: Mocha.Done) => {
        request.get(`${ROOT_URL}/experiment`, (err: Error, res: request.Response, body: any) => {
            if (err) {
                assert.fail(err.message);
            } else {
                expect(res.statusCode).to.equal(200);
                const profile: ExperimentProfile = JSON.parse(body);
                if (profile.params && profile.params.trialConcurrency) {
                    profile.params.trialConcurrency = 10;
                }

                const req: request.Options = {
                    uri: `${ROOT_URL}/experiment?update_type=TRIAL_CONCURRENCY`,
                    method: 'PUT',
                    json: true,
                    body: profile
                };
                request(req, (error: Error, response: request.Response) => {
                    if (error) {
                        assert.fail(error.message);
                    } else {
                        expect(response.statusCode).to.equal(200);
                    }
                    done();
                });
            }
        });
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
