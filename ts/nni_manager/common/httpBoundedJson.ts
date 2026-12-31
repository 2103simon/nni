// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { Buffer } from 'node:buffer';
import { TextDecoder } from 'node:util';

const MiB = 1024 * 1024;
export const decodedJsonLimits = Object.freeze({
    kubernetesRequest: 8 * MiB,
    kubernetesResponse: 32 * MiB,
    oidcResponse: MiB
});

type BodyErrorCode = 'invalid' | 'body-limit' | 'invalid-utf8' | 'invalid-json' | 'closed';
const messages: Record<BodyErrorCode, string> = {
    invalid: 'Invalid bounded JSON body input',
    'body-limit': 'Decoded JSON body exceeds its byte limit',
    'invalid-utf8': 'Decoded JSON body is not valid UTF-8',
    'invalid-json': 'Decoded JSON body is not valid JSON',
    closed: 'Bounded JSON body is closed'
};

export class HttpBodyError extends Error {
    constructor(public readonly code: BodyErrorCode) {
        super(messages[code]);
        this.name = 'HttpBodyError';
    }
}

/**
 * Single-use accumulation of decoded JSON bytes (including error responses).
 * The caller must reserve the full backing-buffer allowance before creation,
 * keep it until disposal, enforce per-operation limits, and own the incoming
 * stream/dispatcher cleanup. This class neither pulls nor decompresses a
 * stream. It bounds accumulated payload, not upstream chunks, decoding or
 * parsing allocations, retained parsed objects, or process RSS.
 */
export class BoundedJsonBody {
    private storage: Buffer | undefined;
    private used = 0;

    constructor(limit: number) {
        if (!Number.isSafeInteger(limit) || limit <= 0 || limit > decodedJsonLimits.kubernetesResponse) {
            throw new HttpBodyError('invalid');
        }
        this.storage = Buffer.alloc(limit);
    }

    public append(chunk: Uint8Array): void {
        const storage = this.active();
        if (!(chunk instanceof Uint8Array)) {
            this.fail('invalid');
        }
        if (chunk.byteLength > storage.byteLength - this.used) {
            this.fail('body-limit');
        }
        storage.set(chunk, this.used);
        this.used += chunk.byteLength;
    }

    public finishJson(): unknown {
        const storage = this.active();
        try {
            let text: string;
            try {
                text = new TextDecoder('utf-8', { fatal: true }).decode(storage.subarray(0, this.used));
            } catch {
                throw new HttpBodyError('invalid-utf8');
            }
            try {
                return JSON.parse(text) as unknown;
            } catch {
                throw new HttpBodyError('invalid-json');
            }
        } finally {
            this.dispose();
        }
    }

    public dispose(): void {
        if (this.storage !== undefined) {
            this.storage.fill(0);
            this.storage = undefined;
            this.used = 0;
        }
    }

    private active(): Buffer {
        if (this.storage === undefined) {
            throw new HttpBodyError('closed');
        }
        return this.storage;
    }

    private fail(code: BodyErrorCode): never {
        this.dispose();
        throw new HttpBodyError(code);
    }
}
