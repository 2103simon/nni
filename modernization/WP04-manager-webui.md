# WP04 — Experiment manager and WebUI

[Roadmap](../ROADMAP.md) · [Agent instructions](../AGENTS.md)

**Status:** IN PROGRESS | **Initialized:** 2026-12-02 | **Dependencies:** WP00; coordinate WP01/WP02

## Objective and scope

Preserve the existing dashboard and manager architecture. Rebuild and package assets with a supported Node toolchain, verify native modules and API/UI behavior.

## Initial findings

| Finding | Status | Evidence |
| --- | --- | --- |
| F04-01 | STATIC | [setup_ts.py](../setup_ts.py#L27) pins Node v18.15.0; custom download/extract and npm build/staging. |
| F04-02 | STATIC | [ts/nni_manager/package.json](../ts/nni_manager/package.json) uses sqlite3 ^5.1.6 and node-gyp >=9.3.0. Resolved lockfile versions now inspected below. |
| F04-03 | STATIC | [setup_ts.py](../setup_ts.py#L43-L57) uses a private pip glibc helper. |
| F04-04 | HYPOTHESIS | Native extensions or outdated toolchain may fail to build with modern Python or Node. Verify actual npm lockfile and platform availability. |

## Local environment note

2026-12-02: Maintainer reports no global node or npm on Linux x86_64. This is not yet a build blocker: setup_ts.py normally downloads and stages its own Node runtime under toolchain/node. Do not install system Node/npm solely for the initial Python audit. Review the legacy download and toolchain integrity before executing the manager build; do not treat Node 18 as a supported release target.

## Deep audit additions — exact lockfiles

Both lockfiles use lockfileVersion 2.

| Location | Locked version |
| --- | --- |
| Manager sqlite3 | 5.1.6 |
| Manager root node-gyp | 9.3.0 |
| Manager npm nested node-gyp | 9.3.1 |
| Manager sqlite3 nested node-gyp (optional) | 8.4.1 |
| Manager TypeScript | 4.8.4 |
| WebUI node-sass (optional peer) | 8.0.0 |
| WebUI node-sass nested node-gyp | 8.4.1 |
| WebUI sass-loader | 13.2.0 |
| WebUI webpack | 5.76.1 |
| WebUI TypeScript | 4.9.5 |

| ID | Status | Evidence / action |
| --- | --- | --- |
| F04-05 | STATIC | Native fallback conflict: [manager lockfile](../ts/nni_manager/package-lock.json) and [UI lockfile](../ts/webui/package-lock.json) contain node-gyp <10; [node-gyp](https://github.com/nodejs/node-gyp#installation) requires >=10 for Python >=3.12. Prebuilt SQLite may avoid compilation; reproduce native fallback separately and update actual dependency chain, not only top-level node-gyp. |
| F04-06 | STATIC | WebUI optional node-sass 8.0.0 is EOL; [Sass announcement](https://sass-lang.com/blog/node-sass-is-end-of-life/) recommends Dart Sass. Check actual Sass usage, migrate build dependency if needed; preserve generated CSS visually. |
| F04-07 | STATIC | setup_ts.py:100–102,194–201,305–310 GLOBAL_TOOLCHAIN skips bundled download in dev but prepare_nni_node still copies bundled binary; npm may use different runtime from packaged binary. 159–168 download has no explicit digest verification. 209–220,273,289 use npm install and copy lock as package-lock.lock before production install. Review checksum, extract safety, exact Node selection and deterministic npm ci/production staging. |
| F04-08 | STATIC | Node 18 is EOL (2025-03-27 per official release table); Node 22,24,26 LTS at audit date. Evaluate Node 24 as candidate with current security patch, and Node 26 if dependencies support it; do not pin until native/build tests pass. |

No system Node/npm installed on maintainer machine; native build and UI have not run. Preserve React 17 UI behavior initially; no React rewrite. Reference [Node releases](https://nodejs.org/en/about/previous-releases), [audit report](audit/2026-12-02-static-review.md).

## Phase 2 decomposition

[Build plan B00–B09](build/README.md) refines WP04: B02 isolated verified Node 24 LTS candidate, B03 manager/native SQLite, B04 WebUI, B06 staging, B07 installed wheel and B08 live dashboard checks. B00 inventories platform/compiler prerequisites first. B02 candidate pins Node v24.23.0/npm 11.21.3 using official published digest; standalone cold acquisition and PATH checks passed on maintainer Linux; both offline CI jobs succeeded. Actual warm-cache run passed, final CI jobs succeeded and PR #7 merged (96232f1); B02 verified for isolated Linux x86_64 toolchain. No npm build or install executed yet. Preserve UI and manager behavior.

### F04-09 — REPRODUCED manager lockfile failure

On 2026-12-02 npm 11.21.3 rejected original manager lockfile during npm ci --ignore-scripts (exit 1, EUSAGE, Missing: fsevents@2.3.3 from lock file). Chokidar 3.5.3 declares optional fsevents ~2.3.2; lockfile lacks entry. No native installation reached. See [B03.1](build/B03.md) for controlled lockfile-only reconciliation and review gates. Maintainer supplied npm-generated lockfile diff: only optional fsevents 2.3.3 added to both format-2 sections, 22 insertions; no existing dependency versions/artifacts changed. Script-free npm ci passed (697 packages, 7s, exit 0). F04-09 RESOLVED for tested lockfile scope; PR #8 merged fd247d8, both CI checks succeeded. Deprecation warnings tracked in B03; dedicated audit still required. Normal npm ci subsequently exited 0 (695 packages, 19s), but cpu-features and ssh2 optional crypto builds both failed on Python 3.14.4 at node-gyp 9.3.0 importing distutils. SQLite 5.1.6 prebuilt downloaded; subsequent in-memory smoke passed (SQLite engine 3.41.1, create/insert/read 42.5/close). Persistence and native fallback not verified. F04-05 REPRODUCED for these two optional paths. See B03.2; candidate node-gyp 12.4.0 aligned with selected Node's npm-bundled version and scoped sqlite3 override. Scoped SQLite override failed dependency validation; candidate exact SQLite 6.0.1 + node-gyp 12.4.0 removed invalid nested gyp. Python 3.14.4 gyp configuration passed for CPU/SSH; NAN 2.17.0 failed at C++/V8 APIs (F04-10 REPRODUCED). SQLite 6.0.1 (engine 3.52.0) basic SQL smoke passed. Reviewed exact v4 candidate with NAN 2.30.0, PR #9 draft: native lifecycle passed for CPU/SSH with gyp 12.4.0/NAN 2.30.0/Python 3.14.4; native binaries present. F04-05/F04-10 candidate CPU/SSH compilation and native module load passed; SQLite explicit source compilation and file persistence passed on Python 3.14.4/Node 24.23.0. Focused NNI SQL/database store tests now passed (10 + 3); PR #9 merged 55d4872d; F04-05/F04-10 resolved in tested Linux native scope; broader manager tests and production install remain pending. SQLite archived upstream, prebuild-install deprecated; separate maintenance/security investigation. Manager npm run build (tsc) passed, exit 0; dist/main.js verified present; config staging and manager runtime not yet verified. F04-11 REPRODUCED: Node 24 native TypeScript parsing blocks both focused database suites before assertions. Test-only --no-strip-types restored intended ts-node loader; 10 SqlDB and 3 NNIDataStore tests passed, both exit 0. F04-11 resolved for focused invocation; version-aware standard test entry point remains follow-up.

## Checklist

- [ ] WP04-01: Audit both package manifests/lockfiles, Node LTS compatibility, node-gyp Python requirements, SQLite ABI/prebuilds, architecture and asset build scripts. Record actual resolved versions and risks.
- [ ] WP04-02: Establish reproducible manager/WebUI build using reviewed dependencies and deterministic lockfile installs where feasible. Verify download integrity and supported platforms; avoid arbitrary network sources.
- [ ] WP04-03: Select supported Node version based on evidence, update only required build dependencies, test native module loading and SQLite read/write. Coordinate wheel staging with WP01.
- [ ] WP04-04: Run existing TypeScript tests and manager startup/REST/WebSocket integration checks; provide minimal working build for WP02.
- [ ] WP04-05: Verify dashboard loads, experiment list/details, search space, trial metrics, charts, logs, status and controls against real local smoke experiments. Record screenshots or manual/browser test evidence.
- [ ] WP04-06: Audit security-relevant dependencies and default exposure; prioritize verified issues and avoid blanket upgrades or UI redesign.
- [ ] WP04-07: Check packaging and asset paths on target platforms; document Node and browser requirements.

## Exit criteria

Manager starts from installed wheel, SQLite and API work, core TypeScript tests pass, dashboard functionality is validated; UI appearance and behavior preserved absent approved changes.

## Evidence and decisions log

| Date | Task / finding | Environment, command, result, or decision | Reference |
| --- | --- | --- | --- |
| 2026-12-02 | Bootstrap | Static review only; no build or runtime tests performed | [Roadmap](../ROADMAP.md) |

Add dated entries with commit/PR, CI run, actual interpreter/platform/dependency versions, sanitized failure/output and unresolved risks. Update status and checklist only when acceptance criteria are met.

2026-12-03: PR #12 merged at e6f7bfb8eb20d7b30b19b1936db4d268e5fa7e4a; candidate Python CI succeeded ([run 47068178004](https://github.com/2103simon/nni/actions/runs/47068178004)). Maintainer reported manager build and all six focused adapter tests passed. Supplied isolated CPython 3.14.4 GridSearch transcript: local CPU, concurrency 2, fresh HOME, loopback-only network/PID namespace; DONE, six SUCCEEDED jobs, six unique correct losses (4,5,1,2,0,1), parameter and final metric IDs match, normal REST DELETE and manager/outer exit 0. Exact local HEAD, version recheck and raw focused test output not supplied. F04-15 RESOLVED in tested local single-parameter scope; B03.5c VERIFIED in that scope. No installed-wheel, normal launcher, remote early delivery, multi-phase, real resume or cancellation claim. Earlier validation documentation commits did not appear in the merged integration tree; restored evidence here.

F04-11 follow-up (B03.4): upstream microsoft/nni master uses same three original npm test scripts; Node CLI docs distinguish --no-strip-types (stable spelling since 24.12) from --no-experimental-strip-types (older releases). Add test/run.js, detect either supported NODE_OPTIONS flag using process.allowedNodeEnvironmentFlags, leave options unchanged when neither exists, preserve environment and original Mocha/nyc arguments, avoid shell execution in launcher, propagate failure status. npm run mocha, npm test and npm run test_nnimanager now use launcher; npm run test:launcher runs five dependency-free node:test cases. No dependency or lockfile changes. Agent ran exact launcher/test blobs f9ca5958/386434fb under Node 22.16.0 in temporary directory: 5 passed, 0 failed, exit 0 (197.74ms). Actual Node 24, older no-flag runtime, Mocha/nyc integration and full manager suite not run by agent. Acceptance: maintainer runs launcher tests on pinned Node 24.23.0, reviewed SQL (10), datastore (3), idle shutdown (2), IPv4 (3), WebSocket (7), parameter identity (6) suites via npm run mocha with fresh HOME and isolation, focused nyc coverage smoke, nonzero failure propagation, build and Python core CI. Avoid broad npm test and test_nnimanager until their side effects are reviewed. B03.4 remains IN PROGRESS; no support claim.

### F04-11 local validation

2026-12-03: Maintainer local F04-11 validation on selected Node 24.23.0/npm 11.21.3 (initial npm debug log confirms versions): npm run test:launcher 5/5, 90.61ms, exit 0; npm run build exit 0; isolated fresh HOME/user-network-PID namespace, npm run mocha for SQL (10/18ms), datastore (3/15ms), idle shutdown (2/5ms), IPv4 (3/3ms), WebSocket (7/236ms), parameter identity (6/15ms), all exit 0, 31 total, overall exit 0. Focused nyc SQL 10/19ms exit 0; statements 270/559 (48.3%), branches 53/151 (35.09%), functions 39/130 (30%), lines 241/519 (46.43%); focused coverage only. Missing test returned expected exit 1; git status --short showed no entries. Candidate head fa5b60a, exact local HEAD not printed. Candidate [core Python CI](https://github.com/2103simon/nni/actions/runs/47069686437) succeeded. F04-11 durable entry point validated in tested scope; final documentation CI and merge pending. Full suite and actual older no-flag runtime not validated.

Separate legacy suite diagnostic: before candidate checkout, illustrative placeholder caused shell syntax error; old npm test reproduced native TypeScript parse failure and old test:launcher absent. Old test_nnimanager executed without isolation, emitted DEP0190, shell python not found, dispatcher timeout, failing before/after hooks, and was killed. Not a candidate regression. Reviewed common/globals/unittest.ts (hardcoded python, port 8080, HOME/nni-experiments) and test/core/nnimanager.test.ts (deletes unittest DB, writes registry, invokes killPid during teardown). killPid interpolates PID into shell kill -9; actual cause of killed process not established. Treat legacy manager suite preflight/cleanup as separate B03.4 follow-up; inspect interpreter selection and teardown before rerun, always fresh HOME/network/PID namespace. No host cleanup or global installs. B03.4 remains IN PROGRESS.

### PR #13 integration and F04-16 legacy fixture candidate

2026-12-03: PR #13 merged 2c559e9a563d6836e5d1046c93a6c3206b623a8a; final Python CI succeeded ([run 47070174135](https://github.com/2103simon/nni/actions/runs/47070174135)). F04-11 RESOLVED in tested launcher/Mocha/nyc scope. Maintainer read-only post-incident checks showed no listener on port 8080, no matching Mocha/dispatcher processes, and existing HOME/nni-experiments/unittest directory. No evidence of other data damage; directory left untouched, no cleanup performed.

F04-16 (B03.4 legacy integration harness): REPRODUCED missing python and dispatcher timeout in earlier non-isolated run; STATIC unsafe teardown: NNIManager initializes dispatcherPid=0; legacy test calls killPid unconditionally, which on POSIX may signal process group for PID 0. This plausibly contributed to earlier killed command, not proven. Upstream microsoft/nni master has the same unconditional kill and recursive test DB deletion (MIT). Candidate test-only changes: require explicit NNI_TEST_HOME matching HOME and absolute shell-safe NNI_TEST_PYTHON; require fresh registry/database instead of deleting existing data; reapply interpreter after globals.reset; track initialized resources, prefer existing normal TERMINATE shutdown, guard fallback individual PID termination with direct process.kill (no PID <=1, self, negative/noninteger; ESRCH ignored only), close partial DB/REST/channel and refuse resume if create setup/cleanup failed. Existing assertions and mocked training service preserved. Fixed port 8080 and shell-based production launcher unchanged; require externally isolated network and PID namespaces and bounded timeout; preflight variables alone do not prove isolation. F04-14 remains separate. Exact helper/test blobs d281cf5b/8ad73dc0 passed 5/5 on agent Node 22.16.0 via global ts-node transpile-only and node:test describe/it adapter (279.36ms, exit 0); no actual signal sent in unit tests. Not the pinned manager Mocha/ts-node environment, no actual integration run or production TypeScript compile by agent. Acceptance: pinned Node 24.23.0 build, five helper tests via standard Mocha, isolated negative dispatcher launch with /usr/bin/false (nonzero normal exit, not timeout/signal; no cleanup hook error or listener/orphan), actual CPython 3.14.4 source interpreter preflight and legacy create/resume test (22 existing assertions expected, normal exit and no leftover listeners/processes). Record failures without weakening assertions; Python core CI and maintainer review. No dependency or production changes. B03.4 still IN PROGRESS.

### F04-16 negative diagnostic and revised candidate

2026-12-03: F04-16 candidate 73a2550d1b3da68574214402f5717fd774030c64 tested on Linux WSL2, Node 24.23.0/npm 11.21.3/CPython 3.14.4. npm run build exit 0; npm run mocha -- test/core/managerHarness.test.ts 5/5 (3ms), exit 0. Isolated negative /usr/bin/false dispatcher test: 0 passing, 3 failing (15s), exit 3, not signal/timeout; expected dispatcher connection timeout and create/resume setup failures, but unexpected after-hook TypeError getBufferedAmount on undefined channel in TunerServer.sendCommand via stopExperimentTopHalf. No port 8080 listener; only namespace shell and ps remained. Outer diagnostic exit 0 only verified status range, not absence of hook errors. Negative gate FAILED; real Python suite not yet run. Static root cause: createDispatcherInterface returns allocated TunerServer before asynchronous run/init connects; existence of dispatcher is not evidence of connection. Revised candidate exposes actual channel initialization through test-only UnitTestHelpers.hasConnected and gates fixture protocol teardown on it; never-connected path closes profile/DB and performs existing guarded fallback channel/PID/REST cleanup. No production lifecycle behavior change. F04-16 remains open; separate production partial-init shutdown and disconnected-channel behavior unverified. Rerun build, five helper tests and isolated negative diagnostic; require exactly two expected before-hook failures (startup and resume refusal), exit 2, no after-hook failures, no listeners/orphans, then real create/resume suite. Revised candidate not executed by agent.

### F04-16 revised negative diagnostic passed

2026-12-03: revised candidate 4759c588cf431b7c1318817cf77cb3fc0218888c verified locally at exact HEAD. npm run build exit 0; five harness tests passed (4ms), exit 0. Strengthened isolated /usr/bin/false negative diagnostic: expected 10s dispatcher connection timeout, 0 passing / 2 failing (15s), both expected before-hooks (zero submitted trials and refused resume), Mocha exit 2, no after-hook error, no port 8080 listener; only namespace shell and ps remained. All diagnostic assertions passed, outer exit 0. F04-16 never-connected fixture cleanup gate VERIFIED in tested scope; real CPython 3.14.4 create/resume test and final CI/review pending. DEP0190 remains F04-14. No production lifecycle claim.

### F04-16 positive integration gate passed

2026-12-03: F04-16 positive integration gate passed on revised code 4759c588 (subsequent commits documentation-only). Isolated user/network/PID namespace, fresh HOME, explicit CPython 3.14.4 GCC 15.2.0, NNI imported from source checkout; npm run test_nnimanager -- --no-color: 14 create + 8 resume tests, 22 passing (29s), exit 0. Real manager and Python dispatcher, mocked training service: trial retrieval/cancellation, profile updates, metrics/statistics, resume trial accounting and customized trial acceptance/rejection all passed. No port 8080 listeners; only diagnostic shell and ps remained. All diagnostic assertions passed, outer exit 0. Prior negative diagnostic and five helper tests passed; candidate documentation-head Python CI succeeded ([run 47071777643](https://github.com/2103simon/nni/actions/runs/47071777643)). F04-16 local acceptance complete; final documentation CI and maintainer merge pending. No real trial-process resume/cancellation, installed-wheel or production partial-init shutdown claim. F04-14 DEP0190 remains separate. B03.4 reviewed manager suites now include 31 focused regressions, five launcher tests, five harness tests and 22 legacy integration tests; broad remaining suite side effects and production dependency/security review still require assessment before closing B03.

## Handoff

Next action: [B03.2](build/B03.md) exact local v4 manifest/lockfile and dist/main.js verified. B03.4 focused SQL/database store tests passed with --no-strip-types in isolated HOME. PR #9 merged, final Python CI passed. B03.3 local config staging verified, clean detached integration checkout. B03.5 network namespace preflight passed (only loopback); isolated idle-manager startup and read-only REST passed, shutdown exited 1 (F04-12: missing experiment profile). PR #10 idle-only shutdown fix compiled, 15 focused tests passed twice, isolated REST startup/shutdown smoke passed with exit 0. PR #10 merged 6e345f0, final CI green; F04-12 resolved in idle scope. B03.5b existing Node WebSocket regression passed 7 tests (235ms, exit 0) in isolated network namespace; cross-language Python 3.14.4/websockets 17.4 tuner exchange passed IN/ID/GE/TR/TE, disconnect, exit 0. B03.5b verified in scope. B03.5c real local GridSearch dispatcher initialized/generated parameters, manager crashed during first submission on unhandled UDP route discovery (F04-13). PR #11 initial socket error/cleanup candidate failed tsc due to locked @types/node 18.15.0 callback declaration; revised to typed connect/error events; build and 3 mocked regression tests passed, both core Python CI jobs green at 4fef59f6. GridSearch rerun passed original crash, reached DONE with six SUCCEEDED trials, but four metric associations incorrect (F04-15, V3asV1 shared parameter FIFO). PR #11 targeted socket probes passed (two offline rejections, two controlled routed address lookups, both exit 0); PR #11 merged d924fd5, final CI green, F04-13 resolved in tested scope. F04-15 resolved; B03.5c verified in tested scope after PR #12 merge. Remote early-delivery path unverified. F04-11 merged and resolved in tested scope; next F04-16 legacy fixture validation. B03.4 remains in progress. Node DEP0190 shell+args warning F04-14 tracked separately. Partial-init shutdown and packaging unverified. Production install pending.
