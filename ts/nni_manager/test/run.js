// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

const { spawnSync } = require('node:child_process');

// Node renamed the flag when type stripping became stable. Older releases
// without native TypeScript must not receive an unsupported option.
function testEnvironment(env, flags = process.allowedNodeEnvironmentFlags) {
    const flag = ['--no-strip-types', '--no-experimental-strip-types'].find(option => flags.has(option));
    return {
        ...env,
        ...(flag ? { NODE_OPTIONS: [env.NODE_OPTIONS, flag].filter(Boolean).join(' ') } : {})
    };
}

function main([runner, ...args]) {
    const bins = { mocha: 'mocha/bin/mocha.js', nyc: 'nyc/bin/nyc.js' };
    if (!Object.hasOwn(bins, runner)) {
        console.error('Expected mocha or nyc as test runner');
        return 1;
    }

    // NODE_OPTIONS reaches Mocha's and nyc's child Node processes too.
    const result = spawnSync(process.execPath, [require.resolve(bins[runner]), ...args], {
        env: testEnvironment(process.env),
        stdio: 'inherit'
    });
    if (result.error) {
        console.error(result.error);
    }
    if (result.signal) {
        console.error('Test runner terminated by ' + result.signal);
    }
    return result.status ?? 1;
}

if (require.main === module) {
    process.exitCode = main(process.argv.slice(2));
}

module.exports = { testEnvironment };
