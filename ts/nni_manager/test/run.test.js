// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const test = require('node:test');
const { testEnvironment } = require('./run');

test('prefers the stable flag and preserves existing environment', () => {
    const env = { NODE_OPTIONS: '--trace-warnings', OTHER: 'value' };
    assert.deepEqual(testEnvironment(env, new Set(['--no-strip-types', '--no-experimental-strip-types'])), {
        NODE_OPTIONS: '--trace-warnings --no-strip-types', OTHER: 'value'
    });
    assert.equal(env.NODE_OPTIONS, '--trace-warnings');
});

test('uses the experimental flag on older native TypeScript runtimes', () => {
    assert.deepEqual(testEnvironment({}, new Set(['--no-experimental-strip-types'])), {
        NODE_OPTIONS: '--no-experimental-strip-types'
    });
});

test('does not add flags on runtimes without native type stripping', () => {
    assert.deepEqual(testEnvironment({ OTHER: 'value' }, new Set()), { OTHER: 'value' });
    assert.deepEqual(testEnvironment({ NODE_OPTIONS: '--trace-warnings' }, new Set()), {
        NODE_OPTIONS: '--trace-warnings'
    });
});

test('selected environment is accepted by the actual child Node process', () => {
    const result = spawnSync(process.execPath, ['-e', 'process.exit(7)'], {
        env: testEnvironment(process.env), encoding: 'utf8'
    });
    assert.ifError(result.error);
    assert.equal(result.status, 7, result.stderr);
});

test('invalid runner exits unsuccessfully', () => {
    const result = spawnSync(process.execPath, [require.resolve('./run'), 'unknown'], { encoding: 'utf8' });
    assert.ifError(result.error);
    assert.equal(result.status, 1);
    assert.match(result.stderr, /Expected mocha or nyc/);
});
