// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'assert/strict';
import * as timersPromises from 'timers/promises';

import { Deferred } from 'ts-deferred';

import { getLogger, Logger } from 'common/log';
import globals from 'common/globals';
import { isAlive } from 'common/utils';
import { RegistryData, RegistryDataError } from './registryJson';
import { tryWithRegistryLock, withRegistryLock } from './registryLock';
import { publishRegistry, readRegistry } from './registryPublication';

const logger: Logger = getLogger('experiments_manager');

interface CrashedInfo {
    experimentId: string;
    isCrashed: boolean;
}

function isRecord(value: unknown): value is RegistryData {
    return value !== null && typeof value === 'object' && !Array.isArray(value);
}

export class ExperimentsManager {
    private profileUpdateTimer: Record<string, NodeJS.Timeout | undefined> = Object.create(null);

    constructor() {
        globals.shutdown.register('experiments_manager', this.cleanUp.bind(this));
    }

    public async getExperimentsInfo(): Promise<JSON> {
        const file = globals.paths.experimentsList;
        const snapshot = await withRegistryLock(file, () => readRegistry(file));
        const expIdList = Object.keys(snapshot.value);
        const updateList = (await Promise.all(expIdList.map(expId => this.checkCrashed(expId, snapshot.value[expId]))))
            .filter(info => info.isCrashed);
        if (updateList.length > 0) {
            const result = await withRegistryLock(file, () =>
                this.updateAllStatus(file, updateList.map(info => info.experimentId), snapshot.raw));
            if (result !== undefined) {
                return JSON.parse(JSON.stringify(Object.values(result)));
            } else {
                await timersPromises.setTimeout(500);
                return await this.getExperimentsInfo();
            }
        }
        return JSON.parse(JSON.stringify(Object.values(snapshot.value)));
    }

    public setExperimentInfo(experimentId: string, key: string, value: any): void {
        try {
            if (this.profileUpdateTimer[key] !== undefined) {
                // Preserve existing coalescing until the pair-keyed timer checkpoint.
                clearTimeout(this.profileUpdateTimer[key]!);
                this.profileUpdateTimer[key] = undefined;
            }
            const file = globals.paths.experimentsList;
            const attempt = tryWithRegistryLock(file, () => {
                const { value: experiments } = readRegistry(file);
                assert(Object.hasOwn(experiments, experimentId),
                    `Experiment Manager: Experiment Id ${experimentId} not found, this should not happen`);
                const record = experiments[experimentId];
                if (!isRecord(record)) {
                    throw new RegistryDataError('Cannot update unsupported experiment record');
                }
                if (value !== undefined) {
                    // Define an own data property; never invoke an inherited setter.
                    // The registry validator rejects reserved or unsupported values.
                    Object.defineProperty(record, key, { value, enumerable: true, writable: true, configurable: true });
                } else {
                    delete record[key];
                }
                publishRegistry(file, experiments, globals.args.pythonInterpreter);
            });
            if (!attempt.acquired) {
                logger.debug(`Experiment Manager: Retry set key value: ${experimentId} {${key}}`);
                this.profileUpdateTimer[key] = setTimeout(() => this.setExperimentInfo(experimentId, key, value), 100);
            }
        } catch (err) {
            // Only a structured acquisition-busy outcome schedules a retry.
            // Callback, publication and release failures must never replay.
            logger.error(err);
        }
    }

    private async checkCrashed(expId: string, record: unknown): Promise<CrashedInfo> {
        if (!isRecord(record) || record['status'] === 'STOPPED') {
            return {experimentId: expId, isCrashed: false};
        }
        const pid = record['pid'];
        // isAlive uses shell commands. Probe only positive integer PIDs in the
        // signed 32-bit process ID range, never sentinel or unsupported data.
        if (typeof pid !== 'number' || !Number.isInteger(pid) || pid <= 0 || pid > 0x7fffffff) {
            return {experimentId: expId, isCrashed: false};
        }
        const alive = await isAlive(pid);
        return {experimentId: expId, isCrashed: !alive};
    }

    private updateAllStatus(file: string, updateList: Array<string>, snapshot: Buffer): RegistryData | undefined {
        const { raw, value: experiments } = readRegistry(file);
        if (!raw.equals(snapshot)) {
            return undefined;
        }
        for (const expId of updateList) {
            const record = experiments[expId];
            assert(Object.hasOwn(experiments, expId) && isRecord(record), 'Registry status snapshot changed');
            record['status'] = 'STOPPED';
            delete record['port'];
        }
        publishRegistry(file, experiments, globals.args.pythonInterpreter);
        return experiments;
    }

    private async cleanUp(): Promise<void> {
        const deferred = new Deferred<void>();
        if (this.isUndone()) {
            logger.debug('Experiment manager: something undone');
            setTimeout(((deferred: Deferred<void>): void => {
                if (this.isUndone()) {
                    deferred.reject(new Error('Still has undone after 5s, forced stop.'));
                } else {
                    deferred.resolve();
                }
            }).bind(this), 5 * 1000, deferred);
        } else {
            logger.debug('Experiment manager: all clean up');
            deferred.resolve();
        }
        return deferred.promise;
    }

    private isUndone(): boolean {
        return Object.keys(this.profileUpdateTimer).filter((key: string) => {
            return this.profileUpdateTimer[key] !== undefined;
        }).length > 0;
    }
}
