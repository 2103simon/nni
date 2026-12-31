// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { Buffer } from 'node:buffer';
import { types } from 'node:util';
import { decodedJsonLimits } from './httpBoundedJson';
import { JsonPostRequest } from './httpJsonPost';
import { HttpBudgetError } from './httpOperationBudget';

// Candidate contract for ordinary JSON data only. No user serialization hooks.
// Bounds encoded bytes, recursion and visited nodes, not input object storage,
// key enumeration, concurrent caller allocations, or total process RSS.
export function prepareBoundedMutationJson(input: unknown, limit: number): JsonPostRequest & { readonly bytes: number } {
    if (!Number.isSafeInteger(limit) || limit <= 0 || limit > decodedJsonLimits.kubernetesRequest) {
        throw new HttpBudgetError('invalid');
    }
    const fragments: string[] = [];
    const active = new WeakSet<object>();
    let bytes = 0;
    let nodes = 0;
    function invalid(): never {
        throw new HttpBudgetError('invalid');
    }
    function append(text: string, size: number): void {
        if (size > limit - bytes) {
            invalid();
        }
        bytes += size;
        fragments.push(text);
    }
    function quoted(value: string): void {
        // Preflight exact JSON UTF-8 length before allocating an escaped string.
        let size = 2;
        if (value.length > limit - bytes - size) {
            invalid();
        }
        for (let i = 0; i < value.length; i++) {
            const code = value.charCodeAt(i);
            if (code === 34 || code === 92 || code === 8 || code === 9 || code === 10 || code === 12 || code === 13) {
                size += 2;
            } else if (code < 32) {
                size += 6;
            } else if (code < 128) {
                size++;
            } else if (code < 2048) {
                size += 2;
            } else if (code >= 0xd800 && code <= 0xdbff) {
                const next = value.charCodeAt(i + 1);
                if (next >= 0xdc00 && next <= 0xdfff) {
                    size += 4;
                    i++;
                } else {
                    size += 6;
                }
            } else if (code >= 0xdc00 && code <= 0xdfff) {
                size += 6;
            } else {
                size += 3;
            }
            if (size > limit - bytes) {
                invalid();
            }
        }
        append(JSON.stringify(value), size);
    }
    function property(object: object, key: string): unknown {
        const descriptor = Object.getOwnPropertyDescriptor(object, key);
        if (!descriptor || !descriptor.enumerable || !Object.prototype.hasOwnProperty.call(descriptor, 'value')) {
            return invalid();
        }
        return descriptor.value as unknown;
    }
    function visit(value: unknown, depth: number): void {
        if (++nodes > 100000 || depth > 64) {
            invalid();
        }
        if (value === null || typeof value === 'boolean' || (typeof value === 'number' && Number.isFinite(value))) {
            const text = JSON.stringify(value);
            append(text, text.length);
        } else if (typeof value === 'string') {
            quoted(value);
        } else if (typeof value === 'object' && value !== null) {
            if (types.isProxy(value) || active.has(value)) {
                invalid();
            }
            const prototype: unknown = Object.getPrototypeOf(value);
            const array = Array.isArray(value);
            if (array ? prototype !== Array.prototype : prototype !== Object.prototype && prototype !== null) {
                invalid();
            }
            active.add(value);
            try {
                const keys = Reflect.ownKeys(value);
                if (keys.length > 100000) {
                    invalid();
                }
                if (array) {
                    const length = (value as unknown[]).length;
                    if (length > 100000 || keys.length !== length + 1) {
                        invalid();
                    }
                    append('[', 1);
                    for (let i = 0; i < length; i++) {
                        if (i !== 0) { append(',', 1); }
                        visit(property(value, String(i)), depth + 1);
                    }
                    append(']', 1);
                } else {
                    append('{', 1);
                    for (let i = 0; i < keys.length; i++) {
                        const key = keys[i];
                        if (typeof key !== 'string' || key === 'toJSON') {
                            invalid();
                        }
                        if (i !== 0) { append(',', 1); }
                        quoted(key as string);
                        append(':', 1);
                        visit(property(value, key as string), depth + 1);
                    }
                    append('}', 1);
                }
            } finally {
                active.delete(value);
            }
        } else {
            invalid();
        }
    }
    visit(input, 0);
    const body = fragments.join('');
    if (Buffer.byteLength(body, 'utf8') !== bytes) {
        invalid();
    }
    return Object.freeze({ body, contentType: 'application/json', bytes });
}
