// Copyright (c) Microsoft Corporation.
// Licensed under the MIT license.

// Keep the worker entry point in CommonJS so it can explicitly register the
// same TypeScript loader as Mocha in its own isolate.
const registerOwnershipCases = require('./registryLockOwnershipCases.cjs') as
    (describeFn: typeof describe, itFn: typeof it) => void;

registerOwnershipCases(describe, it);

export {};
