// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import { isDeepStrictEqual, types } from 'node:util';

// Keep in sync with Python registry_json.py and the reviewed decoder inventory.
const reservedKeys = new Set([
    '__pathlib__', '__pandas_dataframe__', '__pandas_series__', '__ndarray__',
    '__enum__', '__date__', '__time__', '__datetime__', '__timedelta__',
    '__complex__', '__set__', '__decimal__', '__fraction__', '__symbol__',
    '__instance_type__', '__nni_type__', '__nni_obj__', '__bytes_b64__',
    '__bytes_utf8__', '__slice__', '__proto__', 'constructor', 'prototype'
]);

export class RegistryDataError extends Error {
    constructor(message: string, cause?: unknown) {
        super(message, { cause });
        this.name = 'RegistryDataError';
    }
}

export type RegistryData = Record<string, unknown>;

function decimalToken(token: string): string {
    const match = /^(-?)([0-9]+)(?:\.([0-9]+))?(?:[eE]([+-]?[0-9]+))?$/.exec(token);
    if (match === null) {
        throw new RegistryDataError('Invalid registry number');
    }
    const [, sign, whole, fraction = '', exponent = '0'] = match;
    const digits = (whole + fraction).replace(/^0+/, '');
    if (!digits) {
        return '0';
    }
    const magnitude = exponent.replace(/^[+-]?0*/, '') || '0';
    if (magnitude.length > 10) {
        throw new RegistryDataError('Unsupported registry number exponent');
    }
    const power = Number(magnitude) * (exponent.startsWith('-') ? -1 : 1);
    const trimmed = digits.replace(/0+$/, '');
    return `${sign}${trimmed}e${power - fraction.length + digits.length - trimmed.length}`;
}

function checkNumber(value: number): void {
    if (!Number.isFinite(value) || Object.is(value, -0)) {
        throw new RegistryDataError('Nonfinite or negative-zero registry number');
    }
    if (Number.isInteger(value) && !Number.isSafeInteger(value)) {
        throw new RegistryDataError('Unsafe registry integer');
    }
}

function checkString(value: string): void {
    // In Unicode mode a valid surrogate pair is a single code point.
    if (/[\uD800-\uDFFF]/u.test(value)) {
        throw new RegistryDataError('Invalid registry Unicode string');
    }
}

function checkKey(key: string): void {
    checkString(key);
    if (reservedKeys.has(key)) {
        throw new RegistryDataError('Reserved registry key');
    }
}

/**
 * Native JSON.parse has already validated the grammar. Scan only strings,
 * object boundaries and numeric tokens to recover information discarded by
 * parsing (duplicate decoded keys and original decimal spelling). No second
 * grammar or object construction; quoted delimiters and escapes are opaque.
 */
function checkSource(text: string): void {
    const tokens = /"(?:[^"\\]|\\[\s\S])*"([ \t\r\n]*:)?|[{}]|-?(?:0|[1-9][0-9]*)(?:\.[0-9]+)?(?:[eE][+-]?[0-9]+)?/g;
    const scopes: Set<string>[] = [];
    for (const match of text.matchAll(tokens)) {
        const token = match[0];
        if (token === '{') {
            scopes.push(new Set());
        } else if (token === '}') {
            scopes.pop();
        } else if (token.startsWith('"')) {
            if (match[1] !== undefined) {
                const key: string = JSON.parse(token.slice(0, -match[1].length));
                checkKey(key);
                const keys = scopes[scopes.length - 1];
                if (keys.has(key)) {
                    throw new RegistryDataError('Duplicate registry key');
                }
                keys.add(key);
            }
        } else {
            const value = Number(token);
            checkNumber(value);
            if (decimalToken(token) !== decimalToken(value.toString())) {
                throw new RegistryDataError('Lossy registry number');
            }
        }
    }
}

// Reject recognizable built-ins even if a caller has reassigned their prototype.
// This is not a general detector of hidden state on arbitrary hostile objects.
function isNonPlainBuiltin(value: object): boolean {
    return types.isBoxedPrimitive(value) || types.isDate(value) || types.isRegExp(value)
        || types.isMap(value) || types.isSet(value) || types.isWeakMap(value) || types.isWeakSet(value)
        || types.isAnyArrayBuffer(value) || types.isArrayBufferView(value) || types.isPromise(value)
        || types.isNativeError(value) || types.isArgumentsObject(value) || types.isModuleNamespaceObject(value)
        || types.isGeneratorObject(value) || types.isMapIterator(value) || types.isSetIterator(value)
        || types.isExternal(value);
}

function checkPlain(value: unknown, ancestors: Set<object>): void {
    if (value === null || typeof value === 'boolean') {
        return;
    }
    if (typeof value === 'string') {
        checkString(value);
        return;
    }
    if (typeof value === 'number') {
        checkNumber(value);
        return;
    }
    if (typeof value !== 'object' || types.isProxy(value) || isNonPlainBuiltin(value)) {
        throw new RegistryDataError('Unsupported registry value type');
    }
    const array = Array.isArray(value);
    const prototype: unknown = Object.getPrototypeOf(value);
    if (array ? prototype !== Array.prototype : prototype !== Object.prototype && prototype !== null) {
        throw new RegistryDataError('Unsupported registry object prototype');
    }
    if (ancestors.has(value)) {
        throw new RegistryDataError('Cyclic registry value');
    }
    ancestors.add(value);
    try {
        const keys = Reflect.ownKeys(value);
        if (array && keys.length !== value.length + 1) {
            throw new RegistryDataError('Sparse or extended registry array');
        }
        for (const key of keys) {
            if (typeof key !== 'string') {
                throw new RegistryDataError('Registry keys must be strings');
            }
            if (array && key === 'length') {
                continue;
            }
            if (array && (!/^(0|[1-9][0-9]*)$/.test(key) || Number(key) >= value.length)) {
                throw new RegistryDataError('Extended registry array');
            }
            checkKey(key);
            const descriptor = Object.getOwnPropertyDescriptor(value, key)!;
            if (!descriptor.enumerable || !Object.hasOwn(descriptor, 'value')) {
                throw new RegistryDataError('Unsupported registry property descriptor');
            }
            checkPlain(descriptor.value, ancestors);
        }
    } finally {
        ancestors.delete(value);
    }
}

function validateMapping(value: unknown): asserts value is RegistryData {
    if (value === null || typeof value !== 'object' || types.isProxy(value) || Array.isArray(value)) {
        throw new RegistryDataError('Registry root must be an object');
    }
    checkPlain(value, new Set());
}

/** Decode without replacement characters or a silently stripped BOM. */
export function parseRegistry(raw: Buffer): RegistryData {
    try {
        const text = new TextDecoder('utf-8', { fatal: true, ignoreBOM: true }).decode(raw);
        const value: unknown = JSON.parse(text);
        checkSource(text);
        validateMapping(value);
        return value;
    } catch (error) {
        if (error instanceof RegistryDataError) {
            throw error;
        }
        throw new RegistryDataError('Invalid registry JSON', error);
    }
}

// Called only after descriptor/prototype validation. Normalize ordinary and
// null-prototype mappings for an independent semantic check of the output.
function plainProjection(value: unknown): unknown {
    if (value === null || typeof value !== 'object') {
        return value;
    }
    if (Array.isArray(value)) {
        return value.map(item => plainProjection(item));
    }
    return Object.fromEntries(Object.entries(value).map(([key, item]) => [key, plainProjection(item)]));
}

/** No getters, custom objects or silent JSON.stringify coercions. */
export function serializeRegistry(value: RegistryData): Buffer {
    validateMapping(value);
    // Do not invoke a hook inherited from a modified built-in prototype.
    if (Object.hasOwn(Object.prototype, 'toJSON') || Object.hasOwn(Array.prototype, 'toJSON')) {
        throw new RegistryDataError('Unexpected inherited registry serialization hook');
    }
    const expected = plainProjection(value);
    const raw = Buffer.from(JSON.stringify(value, null, 4), 'utf8');
    if (!isDeepStrictEqual(parseRegistry(raw), expected)) {
        throw new RegistryDataError('Registry encoder changed plain data');
    }
    return raw;
}
