// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { parseRegistry, RegistryData, RegistryDataError, serializeRegistry } from '../../extensions/experiments_manager/registryJson';

interface Case { id: string; text?: string; hex?: string }
const cases: { valid: Case[]; invalid: Case[] } = JSON.parse(fs.readFileSync(
    path.resolve(__dirname, '../../../../test/ut/tools/nnictl/registry_json_cases.json'), 'utf8'
));
function raw(test: Case): Buffer {
    return test.hex === undefined ? Buffer.from(test.text!, 'utf8') : Buffer.from(test.hex, 'hex');
}

describe('experiment registry strict JSON', () => {
    for (const test of cases.valid) {
        it(`valid ${test.id}`, () => {
            const expected = JSON.parse(raw(test).toString('utf8'));
            const result = parseRegistry(raw(test));
            assert.deepEqual(result, expected);
            const bytes = serializeRegistry(result);
            assert.equal(bytes.toString('utf8'), JSON.stringify(expected, null, 4));
            assert.deepEqual(parseRegistry(bytes), expected);
        });
    }
    for (const test of cases.invalid) {
        it(`invalid ${test.id}`, () => {
            assert.throws(() => parseRegistry(raw(test)), RegistryDataError);
        });
    }

    const invalidMemory: [string, unknown][] = [
        ['root_array', []], ['root_null', null], ['nan', { e: NaN }], ['infinity', { e: Infinity }],
        ['negative_zero', { e: -0 }], ['unsafe_integer', { e: Number.MAX_SAFE_INTEGER + 1 }],
        ['undefined', { e: undefined }], ['bigint', { e: 1n }], ['symbol', { e: Symbol() }],
        ['function', { e: (): number => 1 }], ['date', { e: new Date(0) }],
        ['surrogate', { e: '\ud800' }], ['marker', { e: { __symbol__: null } }],
        ['sparse_array', { e: Array(2) }], ['extended_array', { e: Object.assign([1], { extra: 2 }) }],
        ['symbol_key', { [Symbol()]: 1 }], ['hidden_property', Object.defineProperty({}, 'x', { value: 1 })],
        ['boxed_number', { e: Object(1) }], ['custom_prototype', Object.create({ e: 1 })],
        ['disguised_boxed_number', { e: Object.setPrototypeOf(Object(1), Object.prototype) }],
        ['disguised_date', { e: Object.setPrototypeOf(new Date(0), Object.prototype) }],
        ['disguised_map', { e: Object.setPrototypeOf(new Map([[1, 2]]), Object.prototype) }],
        ['disguised_set', { e: Object.setPrototypeOf(new Set([1]), Object.prototype) }],
        ['revoked_proxy', (() => { const p = Proxy.revocable({}, {}); p.revoke(); return p.proxy; })()]
    ];
    for (const [name, value] of invalidMemory) {
        it(`invalid memory ${name}`, () => {
            assert.throws(() => serializeRegistry(value as RegistryData), RegistryDataError);
        });
    }
    it('never invokes getter, toJSON, or proxy traps', () => {
        let calls = 0;
        const bad = (): never => { calls++; throw new Error('must not execute'); };
        for (const value of [{ get x(): never { return bad(); } }, { toJSON: bad },
            new Proxy({}, { ownKeys: bad, get: bad, getPrototypeOf: bad })]) {
            assert.throws(() => serializeRegistry(value), RegistryDataError);
        }
        assert.equal(calls, 0);
    });
    it('rejects cycles and preserves shared plain values', () => {
        const shared: RegistryData = { data: [1, true] };
        assert.deepEqual(parseRegistry(serializeRegistry({ a: shared, b: shared })), { a: shared, b: shared });
        shared['cycle'] = shared;
        assert.throws(() => serializeRegistry(shared), /Cyclic/);
    });
    it('preserves ordinary null-prototype object data', () => {
        const value = Object.assign(Object.create(null), { e: { unknown: [1, null] } });
        assert.deepEqual(parseRegistry(serializeRegistry(value)), { e: { unknown: [1, null] } });
    });
    it('rechecks serialized plain data without type coercion', () => {
        const original = JSON.stringify;
        let caught: unknown;
        try {
            JSON.stringify = () => '{"e":true}';
            serializeRegistry({ e: 1 });
        } catch (error) {
            caught = error;
        } finally {
            JSON.stringify = original;
        }
        assert(caught instanceof RegistryDataError);
        assert.match(caught.message, /encoder changed/);
    });
    it('does not execute a modified built-in prototype serialization hook', () => {
        let calls = 0;
        Object.defineProperty(Object.prototype, 'toJSON', { configurable: true, value: () => { calls++; return {}; } });
        try {
            assert.throws(() => serializeRegistry({ e: 1 }), RegistryDataError);
        } finally {
            Reflect.deleteProperty(Object.prototype, 'toJSON');
        }
        assert.equal(calls, 0);
    });
});
