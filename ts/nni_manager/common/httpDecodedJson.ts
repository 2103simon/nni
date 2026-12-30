// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { Readable, Transform, Writable } from 'node:stream';
import { pipeline } from 'node:stream/promises';
import { createBrotliDecompress, createGunzip, createInflate } from 'node:zlib';

import { BoundedJsonBody, HttpBodyError } from './httpBoundedJson';

const chunkSize = 16 * 1024;

/** Explicit opt-in; the caller owns the native response and keeps its lease
 * until this pipeline and the native transport teardown have settled.
 * Wire bytes and accumulated decoded bytes have separate limits. This is
 * not a process RSS bound; native input chunks and codec state also exist.
 * Only one exact supported content coding is permitted. No raw codec errors
 * are published by the enclosing owned operation.
 */
export async function appendDecodedJson(
    body: Readable, encoding: string | string[] | undefined, wireLimit: number,
    accumulator: BoundedJsonBody, check: () => void, progress: (bytes: number) => void, signal: AbortSignal
): Promise<void> {
    if (!Number.isSafeInteger(wireLimit) || wireLimit <= 0 || wireLimit > 32 * 1024 * 1024 ||
        (encoding !== undefined && encoding !== 'identity' && encoding !== 'gzip' && encoding !== 'deflate' && encoding !== 'br')) {
        throw new HttpBodyError('invalid');
    }
    let received = 0;
    const meter = new Transform({ highWaterMark: chunkSize, transform(chunk: Buffer, _encoding, callback): void {
        try {
            check();
            if (!(chunk instanceof Uint8Array) || chunk.byteLength > wireLimit - received) {
                throw new HttpBodyError('body-limit');
            }
            received += chunk.byteLength;
            progress(chunk.byteLength);
            callback(null, chunk);
        } catch (error) {
            callback(error instanceof Error ? error : new HttpBodyError('invalid'));
        }
    } });
    const sink = new Writable({ highWaterMark: chunkSize, write(chunk: Buffer, _encoding, callback): void {
        try {
            check();
            accumulator.append(chunk);
            callback();
        } catch (error) {
            callback(error instanceof Error ? error : new HttpBodyError('invalid'));
        }
    } });
    const options = { chunkSize, highWaterMark: chunkSize };
    const decoder = encoding === 'gzip' ? createGunzip(options) : encoding === 'deflate' ? createInflate(options) :
        encoding === 'br' ? createBrotliDecompress(options) : undefined;
    if (decoder === undefined) {
        await pipeline(body, meter, sink, { signal });
    } else {
        await pipeline(body, meter, decoder, sink, { signal });
    }
    check();
}
