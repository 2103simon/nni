// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

/**
 *  Shutdown manager.
 *
 *  Each standalone module should register its clean up method with:
 *
 *      globals.shutdown.register('MyModule', async () => { this.cleanUp(); });
 *
 *  If a module is a children of another module (for example NNIDataStore is a children of NNIManager),
 *  it should not register shutdown callback on its own,
 *  instead the parent module should take care of its destruction.
 *
 *  Upon shutdown, ordinary callbacks are invoked *concurrently*. No guarantee on order.
 *  A callback registered with afterOthers=true runs in a final phase after all
 *  ordinary callbacks settle, even if an ordinary callback fails.
 *
 *  A module can request for shutdown when unrecoverable error occurs:
 *
 *      try {
 *          this.doSomethingMustSuccess();
 *      } catch (error) {
 *          globals.shutdown.criticalError('MyModule', error);
 *      }
 *
 *  Note that when a module invokes `criticalError()`, its own registered callback will not get called.
 *
 *  When editting this module, keep robustness in mind.
 *  Bugs in this module can easily swallow logs and make it difficult to reproduce users' issue.
 **/

import { Logger, getRobustLogger } from 'common/log';

const logger: Logger = getRobustLogger('ShutdownManager');

export class ShutdownManager {
    private processStatus: 'initializing' | 'running' | 'stopping' = 'initializing';
    private modules: Map<string, () => Promise<void>> = new Map();
    private hasError: boolean = false;
    private finalizers = new Set<string>();

    public register(moduleName: string, shutdownCallback: () => Promise<void>, afterOthers = false): void {
        if (this.modules.has(moduleName)) {
            logger.error(`Module ${moduleName} has registered twice.`, new Error().stack);
        }
        this.modules.set(moduleName, shutdownCallback);
        if (afterOthers) {
            this.finalizers.add(moduleName);
        } else {
            this.finalizers.delete(moduleName);
        }
    }

    public initiate(reason: string): void {
        if (this.processStatus === 'stopping') {
            logger.warning('initiate() invoked but already stopping:', reason);
        } else {
            logger.info('Initiate shutdown:', reason);
            this.shutdown();
        }
    }

    public criticalError(moduleName: string, error: Error): void {
        logger.critical(`Critical error ocurred in module ${moduleName}:`, error);
        this.hasError = true;
        if (this.processStatus === 'initializing') {
            logger.error('Starting failed.');
            process.exit(1);
        } else if (this.processStatus !== 'stopping') {
            this.modules.delete(moduleName);
            this.finalizers.delete(moduleName);
            this.shutdown();
        }
    }

    public notifyInitializeComplete(): void {
        if (this.processStatus === 'initializing') {
            this.processStatus = 'running';
        } else {
            logger.error('notifyInitializeComplete() invoked in status', this.processStatus);
        }
    }

    private async runCallbacks(): Promise<void> {
        const entries = Array.from(this.modules);
        const ordinary = entries.filter(([name]) => !this.finalizers.has(name));
        const run = async ([moduleName, callback]: [string, () => Promise<void>]): Promise<void> => {
            try {
                await callback();
            } catch (error) {
                logger.error(`Error during shutting down ${moduleName}:`, error);
                this.hasError = true;
            }
            this.modules.delete(moduleName);
            this.finalizers.delete(moduleName);
        };
        await Promise.all(ordinary.map(run));
        // A producer can lazily instantiate the registry during ordinary cleanup.
        const final = Array.from(this.modules).filter(([name]) => this.finalizers.has(name));
        await Promise.all(final.map(run));
    }

    private shutdown(): void {
        this.processStatus = 'stopping';
        const callbacks = this.runCallbacks();

        const timeoutTimer = setTimeout(async () => {
            try {
                logger.error('Following modules failed to shut down in time:', Array.from(this.modules.keys()));
                await global.nni.logStream.close();
            } finally {
                process.exit(1);
            }
        }, shutdownTimeout);

        callbacks.then(async () => {
            try {
                clearTimeout(timeoutTimer);
                logger.info('Shutdown complete.');
                await global.nni.logStream.close();
            } finally {
                process.exit(this.hasError ? 1 : 0);
            }
        });
    }
}

let shutdownTimeout: number = 60_000;

export namespace UnitTestHelpers {
    export function setShutdownTimeout(ms: number): void {
        shutdownTimeout = ms;
    }
}
