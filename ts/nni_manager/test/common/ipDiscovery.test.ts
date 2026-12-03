// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'node:assert/strict';
import dgram from 'node:dgram';
import { EventEmitter } from 'node:events';

import { getIPV4Address } from 'common/utils';

describe('common/utils IPv4 discovery', () => {
    async function checkFailure(kind: 'connect' | 'bind' | 'address'): Promise<void> {
        const originalCreateSocket = dgram.createSocket;
        const error = Object.assign(new Error('No route to network'), { code: 'ENETUNREACH' });
        let created = 0;
        let closed = 0;
        let addressCalls = 0;

        try {
            dgram.createSocket = (() => {
                created++;
                const socket = new EventEmitter();
                return Object.assign(socket, {
                    connect: (port: number, address: string, callback: (err?: Error) => void) => {
                        assert.equal(port, 1);
                        assert.equal(address, '192.0.2.0');
                        queueMicrotask(() => {
                            if (kind === 'bind') {
                                socket.emit('error', error);
                            } else if (kind === 'connect') {
                                callback(error);
                            } else {
                                callback();
                            }
                        });
                    },
                    address: () => {
                        addressCalls++;
                        throw error;
                    },
                    close: () => { closed++; }
                });
            }) as unknown as typeof dgram.createSocket;

            // Failures must not be cached; a later call must try again.
            for (let i = 0; i < 2; i++) {
                await assert.rejects(getIPV4Address(), err => err === error);
            }
            assert.equal(created, 2);
            assert.equal(closed, 2);
            assert.equal(addressCalls, kind === 'address' ? 2 : 0);
        } finally {
            dgram.createSocket = originalCreateSocket;
        }
    }

    it('rejects on asynchronous UDP connect failure and closes the socket', async () => {
        await checkFailure('connect');
    });

    it('rejects on an implicit bind error and closes the socket', async () => {
        await checkFailure('bind');
    });

    it('closes the socket when querying its address fails', async () => {
        await checkFailure('address');
    });
});
