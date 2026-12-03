# NNI modernization roadmap

Living project index · initialized 2026-12-02 · integration branch: `modernization/python-compatibility`.

Read [AGENTS.md](AGENTS.md) before contributing. Detailed findings and task evidence live in the linked work packages; this file is the high-level status and decision index. Update both when milestones or dependencies change.

## Mission and initial scope

Restore modern Python support for NNI HPO while preserving its experiment API, existing dashboard, search-space behavior and useful built-in tuners. Start with local CPU experiments and a framework-independent objective. Existing NAS, compression, distributed services and legacy tuners remain in the codebase; their modernization is deferred, not silently removed.

Provisional compatibility matrix: ordinary CPython 3.11 (reference), 3.12–3.15 (targets), Linux first; Windows and macOS next. Verify current release status and dependency availability during WP00; development versions/free-threaded CPython are exploratory. No target is certified yet.

## Status conventions

- **OPEN**: not started; **IN PROGRESS**: active investigation or implementation; **BLOCKED**: recorded dependency or failure; **VERIFIED**: acceptance criteria met with evidence; **DEFERRED**: intentionally outside the current milestone, with reason.
- Findings: **STATIC** (confirmed in source), **HYPOTHESIS** (requires investigation), **REPRODUCED** (runtime failure recorded), **RESOLVED** (fix and regression evidence). A static observation is not automatically a failure.
- Use stable IDs (e.g. WP01-01). A checked task means verified, not merely edited. Keep evidence in work-package files. Do not assign arbitrary completion percentages.

## Work packages

| ID | Work package | State | Depends on | Exit gate |
| --- | --- | --- | --- | --- |
| WP00 | [Deep audit and baseline](modernization/WP00-audit.md) | IN PROGRESS | — | Reproducible baseline and prioritized file-level findings |
| WP01 | [Packaging and dependencies](modernization/WP01-packaging.md) | IN PROGRESS | WP00 | Clean wheel/install/import on target environments |
| WP02 | [Core experiment lifecycle](modernization/WP02-core-runtime.md) | OPEN | WP01; manager build from WP04 | Local CPU experiments pass end to end |
| WP03 | [HPO algorithms](modernization/WP03-hpo.md) | IN PROGRESS | WP02 | Prioritized tuners verified with behavioral tests |
| WP04 | [Manager and WebUI](modernization/WP04-manager-webui.md) | IN PROGRESS | WP00; coordinate WP01/WP02 | Reproducible manager build and UI/API regression checks |
| WP05 | [CI, releases and maintenance](modernization/WP05-ci-maintenance.md) | OPEN | starts alongside WP00; release gate depends on WP01–04 | CI matrix and documented support/release process |
| WP06 | [Deferred and optional features](modernization/WP06-optional-features.md) | DEFERRED | Core milestone | Individually approved and tested optional integrations |

WP04's minimal manager build is required before WP02 end-to-end testing; full UI validation follows. WP05 starts early so failures and fixes are reproducible.

## Phase 2 build sub-packages

See [build infrastructure plan](modernization/build/README.md) for B00–B09, each with a separate living document, parent task links, dependency gates, scope, deliverables and acceptance criteria. B00 baseline first, B01 core CI, B02–B04 Node/manager/UI, B05 backend (can proceed independently), B06 asset staging, B07 wheel, B08 end-to-end HPO and B09 CI/matrix. These refine existing WPs; they do not replace them or imply certification.

## Milestones

- [x] M0: Create integration branch and seed agent/roadmap/work-package documents (documentation only).
- [ ] M1: Establish a reproducible baseline, current interpreter matrix and audit inventory.
- [ ] M2: Build and install NNI with packaged manager assets; import and CLI smoke tests.
- [ ] M3: Run Random and TPE local CPU experiments end to end, including metrics, stop and cleanup.
- [ ] M4: Validate core tuners and manager/WebUI behavior across target platforms/interpreters.
- [ ] M5: Publish a verified compatibility matrix, release procedure and migration notes; obtain maintainer approval before any release.

## Initial decisions and questions

| ID | Decision / question | Status |
| --- | --- | --- |
| D001 | Compatibility first; preserve architecture and UI; HPO first | Adopted initial scope |
| D002 | Separate modernization branch; no master changes without approval | Adopted |
| D003 | Linux CPU first, provisional Python 3.11–3.15 matrix | Proposed; verify feasibility |
| D004 | Minimum supported Python after modernization; legacy Python retention | Open; decide after baseline |
| D005 | Exact packaging backend, Node LTS, dependency bounds | Open; choose using evidence |
| D006 | Optional extras, release naming and distribution strategy | Open; maintainer approval required |
| D007 | Poetry-managed per-interpreter local environments; keep NNI packaging independent | Adopted for local audit; [environment guide](modernization/environment/README.md) |

## Handoff log

- 2026-12-02: Planning bootstrap from master commit `767ed7f22e1e588ce76cbbecb6c6a4a76a309805`. Initial source inspection identified legacy build tools, dependency bounds, annotation/typeguard handling, WebSocket runtime and Node native build risks. Direct clone previously reported unavailable; no actual build or runtime failure has been reproduced yet. No source changes planned in bootstrap.
- 2026-12-02: Maintainer reports local checkout on integration branch, Linux x86_64, Python 3.14.4 (/usr/bin/python3.14), Poetry 2.4.1, and no global node/npm commands. Start target-version diagnostics using the dedicated Poetry harness; reference interpreter and exact local HEAD still to be verified.
- 2026-12-02: Maintainer verified Poetry isolation with Python 3.14.4/pip 26.1.2; unchanged core requirements dry run selected 33 packages without resolver errors. See [WP00](modernization/WP00-audit.md) for version snapshot and limitations. No runtime tests yet.
- 2026-12-02: Maintainer freeze confirms all 33 core dependencies installed. First reproduced runtime failure: [F02-07](modernization/WP01-packaging.md#f02-07--typeguard-import-blocker), typeguard 4.1.2 imports ast.Str removed in Python 3.14. Candidate controlled upgrade documented; no requirements or source changes.
- 2026-12-02: Controlled typeguard 4.6.0 upgrade passed standalone import, NNI source import (999.dev0) and pip check. Freeze comparison confirms only typeguard changed. F02-07 candidate fix validated at import level; permanent bounds and config regression tests pending.
- 2026-12-02: Deep audit pass 1 enumerated the pinned tree (2,597 entries, 897 Python files) and inspected selected HPO, runtime, CLI, build, lockfile and test sources. Added [detailed audit report](modernization/audit/2026-12-02-static-review.md) and findings F01-07–09, F02-08–11, F03-05–09, F04-05–08, F05-04–05, F06-01–02. SciPy shape and scalar-result mismatch independently reproduced at library level. Full source scan remains pending; no source or requirements changed.
- 2026-12-02: Existing configuration regression suite passed 5/5 on maintainer CPython 3.14.4, Typeguard 4.6.0, pytest 9.2.0 (0.74s; one expected helper-class collection warning). F02-07 candidate now passes initial behavioral tests. Original requirements still unchanged; other interpreters and clean package build not verified.
- 2026-12-02: HPO utility suite passed 8/8 (2.10s), giving 13 passing existing tests in the Python 3.14.4 diagnostic environment. F03-10 records GridSearch zero-sigma inverse-CDF warning. CLI import failed with missing pkg_resources (F01-07 REPRODUCED for CLI). Full pinned-tree regex scan succeeded (163 matching lines, 53 files); classified results in WP00. Pattern coverage is not exhaustive semantic coverage.
- 2026-12-02: Draft [PR #1](https://github.com/2103simon/nni/pull/1) proposes interpreter-conditional Typeguard requirements. Maintainer ran all 14 selected tests (including new runtime type checks) on Python 3.14.4 / Typeguard 4.6.0; 14 passed, 2 known warnings in 1.06s. Existing diagnostic environment reused; clean requirements install and reference interpreter not verified.
- 2026-12-02: PR #1 fresh Poetry environment validation at c271649a: CPython 3.14.4, all 33 requirements installed automatically including Typeguard 4.6.0, pip check passed, 14 tests passed with 2 known warnings in 0.91s. No dependency override. See WP01. Not a built wheel.
- 2026-12-02: PR #1 reference CPython 3.11.15 selected Typeguard 4.1.2, source import passed, 14 tests passed with 2 known warnings in 1.42s. 37-package freeze compared to fresh 3.14; only Typeguard/NumPy/SciPy differ. Python 3.12.13 also available. F03-10 warning reproduced on both interpreters. 3.11 pip check output pending.
- 2026-12-02: Maintainer reported final check done and merged [PR #1](https://github.com/2103simon/nni/pull/1); GitHub confirms merge commit 37f01503e3303ec5ddc422c993ef81049f5f7012 on modernization/python-compatibility. F02-07 resolved for tested source-level 3.14.4/3.11.15 scope; 3.11 pip check raw output not supplied. No full support certification.
- 2026-12-02: Maintainer reported PR #2 CLI import and --help successful on Python 3.14 and 3.11, with all requested focused regression tests passing on both. Full pytest summaries and exact tested HEAD not supplied. F01-07 candidate verified at source-level; installed-wheel and remote service behavior remain open.
- 2026-12-02: Maintainer merged [PR #2](https://github.com/2103simon/nni/pull/2); GitHub confirms merge commit e6eec33297efd94c7e7096e73f5767b94070d47b. F01-07 resolved for tested source-level CLI and focused trial metadata tests; installed-wheel version reporting, legacy remote handshake and Python 3.7 backport remain unverified.
- 2026-12-02: Maintainer reported PR #3 focused suite passed on both Python 3.11 and 3.14: 29 passed, 1 warning each. This meets the requested warnings-as-errors regression gate for F03-10 (assuming the supplied command was used); exact warning text, timings, exit codes and local HEAD not provided. No dependencies changed.
- 2026-12-02: Maintainer merged [PR #3](https://github.com/2103simon/nni/pull/3); verified merge 74ec5a102ca68d39f3b4204c8e106e7bfc219809. F03-10 resolved for tested zero-variance GridSearch scope; 29 tests passed on each of 3.11 and 3.14 as reported.
- 2026-12-02: Maintainer reports PR #4 regression suite passes on both Python 3.11 and 3.14 (41 passed, 1 warning each). Separate one-record categorical TPE diagnostic reproduced F03-08: second generate_parameters call fails at tpe_tuner.py:322, np.bincount(above, weights, size), with TypeError for float64 to int64 safe casting. Interpreter for separate probe not explicitly identified. No production changes in PR #4.
- 2026-12-02: Maintainer merged [PR #4](https://github.com/2103simon/nni/pull/4); GitHub confirms merge aea7d4ddd82eb4ca4b609ae465f33c42c9407d37. Dependency-light suite (41 tests on each interpreter) integrated. F03-09 addressed for the four tested native tuners; broader optional/core coverage remains open.
- 2026-12-02: Maintainer reports PR #5 passed 47 tests, 1 warning on each of Python 3.11 and 3.14. Six F03-08 regression cases include the reported one-record categorical failure. Candidate validated for tested scope; exact warning text, timings, local HEAD and command not repeated.
- 2026-12-02: Maintainer merged [PR #5](https://github.com/2103simon/nni/pull/5); verified merge c0bc7d95aa669b56c20faa9b81cac4c6134f7288. F03-08 resolved for tested categorical history scope; 47 tests passed on each of Python 3.11 and 3.14 as reported.
- 2026-12-02: Maintainer agreed to split build infrastructure into smaller packages; added B00–B09 plan and individual working documents. Node 24 LTS candidate, setuptools backend retained, separate Poetry harness and explicit asset staging; no exact toolchain pin or production edits yet.
- 2026-12-02: B00 inventory verified at aa76c08b: clean Linux x86_64 Ubuntu 26.04, glibc 2.43, GCC/G++ 15.2.0, Make 4.4.1, curl 8.18.0, Poetry 2.4.1, 830 GB free; no Node/npm. Existing 3.11/3.14 envs retained. Chosen separate sibling worktree for future builds (not yet created). See [B00](modernization/build/B00.md).
- 2026-12-02: B01 verified; maintainer reported 47 passed, 1 warning locally on both interpreters. GitHub checks confirm both core jobs succeeded ([run 46891941204](https://github.com/2103simon/nni/actions/runs/46891941204)); PR #6 merged at 0c9f2273ca318427227a9984628f2257b02fdbb3. Exact CI package freezes and warning text not inspected.
- 2026-12-02: B02 PR #7 cold acquisition passed on maintainer Linux: pinned archive SHA-256 verified, Node v24.23.0/npm 11.21.3 execute from isolated sibling worktree; PATH resolves matching binaries, tracked status clean. Both CI checks succeeded at 076c6d0 ([run 46892962387](https://github.com/2103simon/nni/actions/runs/46892962387)); exact counts/logs not inspected.
- 2026-12-02: B02 warm-cache run verified matching archive SHA-256, Node v24.23.0/npm 11.21.3 and no download. Final CI jobs succeeded ([run 46893491924](https://github.com/2103simon/nni/actions/runs/46893491924)); PR #7 merged at 96232f10e24ddb42829dc4a9c20403ce64dadbda. B02 verified for isolated Linux x86_64 acquisition, not manager build or other platforms.
- 2026-12-02: B03.1 original manager npm ci --ignore-scripts failed (exit 1 EUSAGE, Missing: fsevents@2.3.3 from lock file). F04-09 REPRODUCED; no native compilation reached. Chokidar optional fsevents dependency is absent from lockfile. Maintainer generated minimal lockfile-only repair (22 insertions, no existing versions/artifacts changed; optional fsevents 2.3.3 in both format-2 sections). Script-free npm ci passed, 697 packages in 7s, exit 0. Native scripts not run. PR #8 merged fd247d8df77c46a5db16897ea47170b127ac914d, both CI checks passed ([run 46898278432](https://github.com/2103simon/nni/actions/runs/46898278432)); F04-09 resolved in tested scope.
- 2026-12-02: normal manager npm ci on Node 24.23.0/npm 11.21.3/Poetry Python 3.14.4 exited 0, 695 packages in 19s. SQLite v5.1.6 downloaded N-API v6 Linux prebuild; cpu-features and ssh2 optional native crypto failed with node-gyp 9.3.0 importing removed distutils. F04-05 REPRODUCED. B03.1 verified for install, B03.2 in progress; candidate node-gyp 12.4.0 matching bundled toolchain and scoped SQLite override. Native tests, audit and TypeScript open. See [B03](modernization/build/B03.md).

- 2026-12-03: B03.2 candidate sqlite3 6.0.1 / node-gyp 12.4.0 resolves invalid SQLite gyp dependency; v3 clean script-free install and npm ls passed. Normal lifecycle reached C++ on Python 3.14.4, no distutils failure, but NAN 2.17.0 V8 failures in optional CPU/SSH bindings (F04-10 REPRODUCED). SQLite 6.0.1 engine 3.52.0 basic SQL smoke passed. v4 targeted NAN 2.30.0 lockfile update reviewed and committed for draft PR; native rerun/forced SQLite source build/persistence/TS pending. Archived SQLite upstream and deprecated prebuild-install tracked. See [B03](modernization/build/B03.md).

- 2026-12-03: PR #9 v4 native lifecycle succeeded on Node 24.23.0/Python 3.14.4/gyp 12.4.0/NAN 2.30.0: 667 packages in 10s, exit 0; CPU and SSH native addons both linked successfully and binaries present. F04-05/F04-10 candidate compilation validated, not integrated. Both core CI checks passed at edf2f1a ([run 47058213499](https://github.com/2103simon/nni/actions/runs/47058213499)). Native loading, forced SQLite source build and persistence, TypeScript and maintainer review still pending.

- 2026-12-03: PR #9 CPU/SSH native loads, explicit SQLite source build with Python 3.14.4/gyp 12.4.0, SQLite 3.52.0 file persistence/close/reopen and manager npm run build (tsc) all passed locally. SQLite C compiler warnings recorded; no source changes needed for tsc. Both core CI jobs passed at 89bc586 ([run 47059513429](https://github.com/2103simon/nni/actions/runs/47059513429)). Exact local file identity, dist/config, manager-specific database tests and loopback pending. B03.2–B03.4 in progress; PR #9 not merged.

- 2026-12-03: PR #9 exact tested manifest/lockfile match remote (git diff exit 0), dist/main.js exists, both core CI jobs passed at 4a2d780 ([run 47060213962](https://github.com/2103simon/nni/actions/runs/47060213962)). Both focused database suites fail during Node 24 native TypeScript parsing of angle-bracket assertions before test execution (F04-11 REPRODUCED). Candidate rerun with --no-strip-types restores intended ts-node loader; unverified. No database regression demonstrated.

- 2026-12-03: focused SQL database (10 passing, 22ms) and NNI data store (3 passing, 16ms) suites each exited 0 with isolated HOME and Node --no-strip-types. F04-11 resolved in focused invocation scope; standard npm test loader modernization follow-up. Both core CI checks passed at b20e476 ([run 47060455299](https://github.com/2103simon/nni/actions/runs/47060455299)). PR #9 local gates passed, final documentation CI and maintainer merge pending. Config staging, broader manager tests, loopback and production install remain open.

- 2026-12-03: PR #9 merged at 55d4872d28b52c8518b4d785d50113d21abba0cd; final Python 3.11/3.14 jobs succeeded ([run 47060660931](https://github.com/2103simon/nni/actions/runs/47060660931)). B03.2 verified and F04-05/F04-10 resolved in tested Linux native scope. B03.5 startup review found REST listens without explicit bind host; isolated network namespace preferred for first probe, no public exposure. Config staging, focused loader follow-up, broader manager tests, loopback and production install remain open.

- 2026-12-03: maintainer synced clean detached build worktree at a5c1235, staged manager config (diff -qr empty) and confirmed dist/main.js. B03.3 verified locally. WSL2 unprivileged user/network namespace probe exit 0, only loopback IPv4/IPv6 addresses. B03.5a isolated idle-manager REST/startup/shutdown probe next, no actual startup yet.

- 2026-12-03: B03.5a isolated manager startup, SQLite init, status INITIALIZED, version and empty trial-jobs passed. REST DELETE accepted but manager exited 1: undefined experimentProfile.id in setStatus/stopExperimentTopHalf. F04-12 REPRODUCED; narrow idle-only shutdown candidate and regression tests on separate topic branch, validation pending. Existing active shutdown path unchanged.

- 2026-12-03: PR #10 idle shutdown candidate compiled, 15 focused tests passed twice, and unchanged isolated idle manager smoke passed (manager and smoke exit 0). F04-12 fix validated in idle scope; both Python core CI jobs passed at 0196fb8 ([run 47062169434](https://github.com/2103simon/nni/actions/runs/47062169434)). Final documentation CI and maintainer merge pending; WebSocket/active lifecycle and partial-init shutdown remain unverified.

- 2026-12-03: PR #10 merged at 6e345f0b00d175fe53914f4e78e697c6b91a5489, both final Python core CI jobs passed ([run 47062443100](https://github.com/2103simon/nni/actions/runs/47062443100)). F04-12 resolved in idle scope; B03.5a verified. B03.5b static protocol review complete, existing Node WebSocket tests and Python tuner command-channel exchange next; active and partial-init lifecycle remain open.

- 2026-12-03: at 3665c8d, isolated existing Node WebSocket regression suite passed all 7 tests in 235ms, exit 0 (message exchange, reconnect, error and shutdown included). B03.5b Node-side scope passed; Python TunerCommandChannel exchange and active experiment lifecycle remain pending.

- 2026-12-03: B03.5b cross-language compiled Node TunerServer/Python TunerCommandChannel passed IN/ID/GE/TR/TE, payload/version metadata, disconnect and exit 0 with Python 3.14.4/websockets 17.4. Verified scoped exchange; F02-09 cleanup/retry still open. B03.5c first actual local CPU GridSearch six-trial lifecycle via direct compiled manager + canonical REST config next; PID namespace preflight and all results pending.

- 2026-12-03: B03.5c first actual local GridSearch submitted, Python dispatcher initialized and sent two parameter combinations, but manager crashed with unhandled UDP ENETUNREACH 192.0.2.0:1 (F04-13 REPRODUCED). Root cause in getIPV4Address, optional debug metadata collector; focused async rejection/socket cleanup candidate on topic branch, tests pending. Node DEP0190 shell+args warning tracked separately as F04-14. No completed trials or metrics verified.

- 2026-12-03: PR #11 initial IPv4 error-handling candidate failed tsc (exit 2, TS7006/TS2345); @types/node 18.15.0 callback declaration incompatible with error parameter. Revised to connect/error events, retaining cleanup and rejection semantics without dependency changes. Build and runtime validation pending.

- 2026-12-03: PR #11 event-based revision 4fef59f6 compiled (exit 0), 3 IPv4 discovery regression tests passed (5ms, exit 0), both Python core CI jobs green ([run 47064778849](https://github.com/2103simon/nni/actions/runs/47064778849)). Real no-route probe, routed success and GridSearch lifecycle validation remain pending.

- 2026-12-03: revised PR #11 let real GridSearch reach DONE, six SUCCEEDED trials, six FINAL metrics, but exact-value check failed (four incorrect parameter/metric associations). F04-15 REPRODUCED: V3asV1 shared FIFO assigns parameters by request arrival order, not trial identity. Separate fix planned using existing explicit trial IDs; preserve concurrency and assertions. Smoke exit 1, SIGTERM cleanup logged complete; normal DELETE shutdown not reached. PR #11 targeted socket validation pending; B03.5c remains open.

- 2026-12-03: PR #11 compiled IPv4 diagnostic passed twice each in fresh isolated offline and controlled routed namespaces (asserted ENETUNREACH and 192.0.2.2 respectively, both exit 0). Both core Python CI jobs passed at bf0c93f ([run 47066150775](https://github.com/2103simon/nni/actions/runs/47066150775)). F04-13 local gates passed; final CI and merge pending. F04-15 remains a separate correctness blocker; B03.5c not verified.

- 2026-12-03: PR #11 merged d924fd5, both final Python core CI jobs passed ([run 47066510979](https://github.com/2103simon/nni/actions/runs/47066510979)). F04-13 resolved in tested scope. F04-15 candidate reserves trial identity before launch, removes shared parameter FIFO and tests reverse-order/early/resume/retry/unknown requests. Build and actual six-trial exact-metric lifecycle pending; remote early-delivery behavior unverified.

- 2026-12-03: PR #12 merged at e6f7bfb8eb20d7b30b19b1936db4d268e5fa7e4a; candidate Python CI succeeded ([run 47068178004](https://github.com/2103simon/nni/actions/runs/47068178004)). Maintainer reported manager build and all six focused adapter tests passed. Supplied isolated CPython 3.14.4 GridSearch transcript: local CPU, concurrency 2, fresh HOME, loopback-only network/PID namespace; DONE, six SUCCEEDED jobs, six unique correct losses (4,5,1,2,0,1), parameter and final metric IDs match, normal REST DELETE and manager/outer exit 0. Exact local HEAD, version recheck and raw focused test output not supplied. F04-15 RESOLVED in tested local single-parameter scope; B03.5c VERIFIED in that scope. No installed-wheel, normal launcher, remote early delivery, multi-phase, real resume or cancellation claim. Earlier validation documentation commits did not appear in the merged integration tree; restored evidence here.
- F04-11 follow-up (B03.4): upstream microsoft/nni master uses same three original npm test scripts; Node CLI docs distinguish --no-strip-types (stable spelling since 24.12) from --no-experimental-strip-types (older releases). Add test/run.js, detect either supported NODE_OPTIONS flag using process.allowedNodeEnvironmentFlags, leave options unchanged when neither exists, preserve environment and original Mocha/nyc arguments, avoid shell execution in launcher, propagate failure status. npm run mocha, npm test and npm run test_nnimanager now use launcher; npm run test:launcher runs five dependency-free node:test cases. No dependency or lockfile changes. Agent ran exact launcher/test blobs f9ca5958/386434fb under Node 22.16.0 in temporary directory: 5 passed, 0 failed, exit 0 (197.74ms). Actual Node 24, older no-flag runtime, Mocha/nyc integration and full manager suite not run by agent. Acceptance: maintainer runs launcher tests on pinned Node 24.23.0, reviewed SQL (10), datastore (3), idle shutdown (2), IPv4 (3), WebSocket (7), parameter identity (6) suites via npm run mocha with fresh HOME and isolation, focused nyc coverage smoke, nonzero failure propagation, build and Python core CI. Avoid broad npm test and test_nnimanager until their side effects are reviewed. B03.4 remains IN PROGRESS; no support claim.

## Release definition of done

Document exact supported interpreter/OS/architecture combinations from successful clean wheel installs, end-to-end HPO, regression tests, manager/UI checks and CI artifacts. Record unsupported optional features and migration limitations. Obtain maintainer approval before publishing or merging into master.
