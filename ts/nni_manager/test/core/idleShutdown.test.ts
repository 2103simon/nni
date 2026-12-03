// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'node:assert/strict';

import { DataStore } from 'common/datastore';
import globals from 'common/globals';
import { IocShim } from 'common/ioc_shim';
import { TensorboardManager } from 'common/tensorboardManager';
import { NNIManager } from 'core/nnimanager';

describe('core/nnimanager idle shutdown', () => {
    async function checkShutdown(tensorboardError?: Error): Promise<void> {
        const originalGet = IocShim.get;
        const originalRegister = globals.shutdown.register;
        const callbacks = new Map<string, () => Promise<void>>();
        const calls: string[] = [];

        try {
            IocShim.get = <T>(keyClass: { name: string }): T => {
                if (keyClass === DataStore) {
                    return {
                        close: async () => { calls.push('database'); }
                    } as unknown as T;
                }
                if (keyClass === TensorboardManager) {
                    return {
                        stop: async () => {
                            calls.push('tensorboard');
                            if (tensorboardError !== undefined) {
                                throw tensorboardError;
                            }
                        }
                    } as unknown as T;
                }
                throw new Error(`Unexpected dependency: ${keyClass.name}`);
            };
            globals.shutdown.register = (name, callback) => {
                callbacks.set(name, callback);
            };

            const manager = new NNIManager();
            assert.equal(manager.getStatus().status, 'INITIALIZED');

            const shutdown = callbacks.get('NniManager');
            assert.ok(shutdown);
            if (tensorboardError === undefined) {
                await shutdown();
                assert.equal(manager.getStatus().status, 'STOPPED');
            } else {
                await assert.rejects(shutdown, tensorboardError);
            }

            assert.deepEqual(calls, ['tensorboard', 'database']);
        } finally {
            IocShim.get = originalGet;
            globals.shutdown.register = originalRegister;
        }
    }

    it('closes initialized resources before any experiment is submitted', async () => {
        await checkShutdown();
    });

    it('closes the database and reports a TensorBoard shutdown failure', async () => {
        await checkShutdown(new Error('TensorBoard shutdown failed'));
    });
});
