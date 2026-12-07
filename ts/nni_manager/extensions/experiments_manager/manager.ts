// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'assert/strict';
import * as timersPromises from 'timers/promises';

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
    private profileUpdateTimer = new Map<string, NodeJS.Timeout>();
    // Sticky terminal failures, bounded to the latest error per experiment/property
    // pair. A subsequent success is not proof that an earlier failure was harmless.
    private terminalUpdateErrors = new Map<string, unknown>();

    private cleanupPromise?: Promise<void>;
    private drainDeadline?: number;

    constructor() {
        // Registry writes can be produced by other shutdown callbacks. Drain only
        // after those callbacks settle, including failures and standalone use.
        globals.shutdown.register('experiments_manager', this.cleanUp.bind(this), true);
    }

    public async getExperimentsInfo(): Promise<JSON> {
        const file = globals.paths.experimentsList;
        for (;;) {
            const snapshot = await withRegistryLock(file, () => readRegistry(file));
            const expIdList = Object.keys(snapshot.value);
            const updateList = (await Promise.all(expIdList.map(expId => this.checkCrashed(expId, snapshot.value[expId]))))
                .filter(info => info.isCrashed);
            if (updateList.length === 0) {
                return JSON.parse(JSON.stringify(Object.values(snapshot.value)));
            }
            const result = await withRegistryLock(file, () =>
                this.updateAllStatus(file, updateList.map(info => info.experimentId), snapshot.raw));
            if (result !== undefined) {
                return JSON.parse(JSON.stringify(Object.values(result)));
            }
            await timersPromises.setTimeout(500);
        }
    }

    public setExperimentInfo(experimentId: string, key: string, value: any): void {
        // JSON encoding of two strings is injective, including delimiter-like keys.
        const pair = JSON.stringify([experimentId, key]);
        const pending = this.profileUpdateTimer.get(pair);
        if (pending !== undefined) {
            clearTimeout(pending);
            this.profileUpdateTimer.delete(pair);
        }
        this.trySetExperimentInfo(pair, globals.paths.experimentsList, globals.args.pythonInterpreter,
            experimentId, key, value);
    }

    private trySetExperimentInfo(pair: string, file: string, python: string,
        experimentId: string, key: string, value: any): void {
        try {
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
                publishRegistry(file, experiments, python);
            });
            if (!attempt.acquired) {
                logger.debug(`Experiment Manager: Retry set key value: ${experimentId} {${key}}`);
                const timer = setTimeout(() => {
                    // A canceled or obsolete callback must never replay a superseded value.
                    if (this.profileUpdateTimer.get(pair) !== timer) { return; }
                    if (this.drainDeadline !== undefined && performance.now() >= this.drainDeadline) { return; }
                    this.profileUpdateTimer.delete(pair);
                    this.trySetExperimentInfo(pair, file, python, experimentId, key, value);
                }, 100);
                this.profileUpdateTimer.set(pair, timer);
            }
        } catch (err) {
            // Only a structured acquisition-busy outcome schedules a retry.
            // Callback, publication and release failures must never replay.
            this.terminalUpdateErrors.set(pair, err);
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

    private cleanUp(): Promise<void> {
        this.cleanupPromise ??= this.drainUpdates();
        return this.cleanupPromise;
    }

    private async drainUpdates(): Promise<void> {
        const deadline = performance.now() + 5000;
        this.drainDeadline = deadline;
        while (this.isUndone() && performance.now() < deadline) {
            await timersPromises.setTimeout(Math.min(50, Math.max(0, deadline - performance.now())));
        }
        const errors: Error[] = [];
        if (this.isUndone()) {
            const pending = Array.from(this.profileUpdateTimer.keys());
            // Invalidate tokens before cancellation so an already queued callback
            // cannot publish a value after the final drain has failed.
            const timers = Array.from(this.profileUpdateTimer.values());
            this.profileUpdateTimer.clear();
            for (const timer of timers) { clearTimeout(timer); }
            errors.push(new Error(`Experiment registry updates still pending after 5s: ${pending.join(', ')}`));
        }
        for (const [pair, error] of this.terminalUpdateErrors) {
            errors.push(new Error(`Terminal experiment registry update failure: ${pair}`, { cause: error }));
        }
        if (errors.length > 0) {
            throw new AggregateError(errors, 'Experiment registry shutdown drain failed');
        }
        logger.debug('Experiment manager: final drain complete');
    }

    private isUndone(): boolean {
        return this.profileUpdateTimer.size > 0;
    }
}
