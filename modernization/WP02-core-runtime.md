# WP02 — Core experiment lifecycle

[Roadmap](../ROADMAP.md) · [Agent instructions](../AGENTS.md)

**Status:** VERIFIED — defined core scope; remaining obligations separately tracked | **Initialized:** 2026-12-02 | **Dependencies:** WP01; minimal WP04 manager build

## Current scope disposition — 2026-12-31

Installed local CPU GridSearch/Random/TPE lifecycle, failure/cancellation, recovery/view and cleanup verified across five interpreters. Remote and other unqualified runtime scope remain separate.

PRs #26–#30 merged at core closeout `35ff9f0b2c94458992df1f0979b4faee0c3554d6`. See [approved support](SUPPORT.md), [PR #30 acceptance](https://github.com/2103simon/nni/pull/30) and [release readiness](RELEASE-READINESS.md). Historical task checklists remain evidence; unchecked broader items are not claimed complete.

## Objective and scope

Restore local CPU experiment configuration, scheduling, trial/dispatcher communication, serialization and shutdown, with minimal changes to public APIs.

## Initial findings

| Finding | Status | Evidence |
| --- | --- | --- |
| F02-01 | STATIC | [config/utils/internal.py](../nni/experiment/config/utils/internal.py#L82-L105) resolves type hints, mutates dataclass field types and calls typeguard.check_type. |
| F02-02 | STATIC | [config/base.py](../nni/experiment/config/base.py#L60-L61) documents annotation restrictions. |
| F02-03 | STATIC | [websocket/connection.py](../nni/runtime/command_channel/websocket/connection.py) owns threaded event loop and websockets.connect. |
| F02-04 | STATIC | [serializer.py](../nni/common/serializer.py) uses cloudpickle, json_tricks and introspection. |
| F02-05 | STATIC | [launcher.py](../nni/experiment/launcher.py) passes sys.executable and starts packaged manager. |
| F02-06 | HYPOTHESIS | Changes in annotation evaluation, WebSocket APIs, process lifecycle and serialization can cause runtime regressions. |
| F02-07 | RESOLVED (tested source-level scope) | Critical import blocker: Python 3.14.4 with typeguard 4.1.2 fails in typeguard/_transformer.py importing ast.Str, via [internal.py:30](../nni/experiment/config/utils/internal.py#L30). Controlled upgrade to typeguard 4.6.0 restored source import; all five existing configuration/search-space regression tests passed on 3.14.4. See [reproduction and dependency investigation](WP01-packaging.md#f02-07--typeguard-import-blocker). |

## Deep audit additions

| ID | State | Evidence | Candidate / test |
| --- | --- | --- | --- |
| F02-08 | STATIC | High: [legacy web_channel.py:25–55](../nni/tools/trial_tool/web_channel.py#L25-L55) creates connect outside a running loop, implicitly gets a loop, uses a new loop for sends and calls close without awaiting. Python 3.14 implicit loop removal; websockets 14+ defaults to new asyncio implementation. | One owned event loop; connect/send/receive/close on that loop; test actual remote/reuse channel later, do not claim local path affected. |
| F02-09 | HYPOTHESIS | [connection.py:52–79,118–143](../nni/runtime/command_channel/websocket/connection.py#L52-L79) increments shared loop refcount before successful connection, stops without close/join; [base_channel.py:38–64](../nni/tools/trial_tool/base_channel.py#L38-L64) starts worker threads before opening channel. | Failed connect, simultaneous close/send/receive, reconnect and resource cleanup tests; retain wire format, only fix reproduced problems. |
| F02-10 | STATIC | [launcher.py:182](../nni/experiment/launcher.py#L182) and [trial_keeper.py:98](../nni/tools/trial_tool/trial_keeper.py#L98) use POSIX preexec_fn for process groups/session. Threaded process launch can deadlock; Python 3.14 multiprocessing defaults changed. | Test process-tree cleanup; prefer Popen process_group=0 or start_new_session=True only after matching current semantics; verify Windows separately. |
| F02-11 | HYPOTHESIS | [common/version.py:24–43](../nni/common/version.py#L24-L43) imports optional torch/lightning/tensorflow just for version reporting, catches ImportError only; [tuner channel:129–130](../nni/runtime/tuner_command_channel/channel.py#L129-L130) imports version_dump in handshake. | Verify pure HPO without frameworks and with present but broken optional framework; consider metadata-only lookup without changing version handshake. |

Configuration risk F02-01 refined: internal.py:82–105 resolves hints in fields(), but validate_type iterates raw dataclasses.fields(). Use resolved hints consistently only if tests demonstrate mismatch; test actual Optional, Union, nested valid/invalid config and ensure validation is not weakened. Serializer tests must distinguish pure serialization from PyTorch/multiprocessing-dependent cases (test_serializer.py:270–271). See [full audit](audit/2026-12-02-static-review.md).

## Local scan follow-up

- F02-10 additional static sites: nni/tools/nni_manager_scripts/launch_trial_keeper.py:78 and test/ut/tools/nnictl/test_kill_command.py:110 use preexec_fn=os.setpgrp; test_kill_command.py:41,87 uses multiprocessing.Process. Include process-group and start-method tests; Metis multiprocessing.dummy is a thread pool, not affected by process start-method change.
- HYPOTHESIS F02-12: nni/contrib/training_service/typehint.py:20 iterates raw typ.__annotations__ for nested TypedDict validation. Test actual nested commands and Literal types under deferred annotations; only migrate to resolved hints if needed. Contrib service is not the first local HPO path.
- STATIC F02-13: nni/tools/trial_tool/trial.py:71 extracts trial code tar archive. Python 3.14 default extraction filter change warrants valid archive and rejected unsafe archive tests; do not disable safe filtering to preserve legacy behavior.

## Checklist

- [ ] WP02-01: Validate configuration and search-space behavior (nested types, invalid inputs, defaults, YAML/JSON); resolve typeguard and annotation compatibility with targeted tests.
- [ ] WP02-02: Verify serializer round trips for JSON, NumPy scalars/arrays, custom objects and traceable functions; document cross-Python pickle restrictions; never load untrusted data.
- [ ] WP02-03: Test dispatcher and trial channels, thread/event-loop lifecycle, disconnect/reconnect, error propagation and concurrent metrics.
- [ ] WP02-04: Add framework-free local CPU smoke test: optimize (x-3)^2+(y+2)^2 using Random then TPE; assert trial count, correct parameter/metric exchange, completion and stored results. Use the actual interpreter path, temp directory and free port.
- [ ] WP02-05: Test stop, resume/recovery, intermediate metrics, trial failures, cancellation and cleanup; assert no orphan processes or port leaks.
- [ ] WP02-06: Validate CLI and Python API equivalence for basic experiment lifecycle and config compatibility.

## Initial config regression result

2026-12-02: existing test_config_base.py, test_exp_config.py and test_search_space.py passed all 5 tests in 0.74s with Python 3.14.4, Typeguard 4.6.0, pytest 9.2.0. One PytestCollectionWarning for helper class TestConfig (constructor); no failed tests. Command and details in [WP00](WP00-audit.md#configuration-regression-baseline-2026-12-02). No source changes. WP02-01 stays open for broader type-validation coverage and clean installation across supported interpreters; do not weaken checks or suppress the warning merely for clean output.

F02-07 topic branch adds a direct is_instance adapter regression test for accepted/rejected Optional, Union and nested List types. Maintainer reported test_runtime_type_checks PASSED on 2026-12-02, alongside all 13 original selected config/HPO tests (14 passed, 2 previously known warnings, 1.06s). Existing Python 3.14.4 / Typeguard 4.6.0 diagnostic environment reused. No source validation behavior changed; fresh dependency installation subsequently passed on Python 3.14.4 at c271649a: 14 passed, 2 known warnings in 0.91s, no manual override. Reference Python 3.11.15 / Typeguard 4.1.2 subsequently passed the same 14 tests in 1.42s with the two known warnings. Other interpreter versions remain unverified. PR #1 merged by maintainer; see WP01 validation and integration.

F01-07 candidate migration uses stdlib distribution metadata (backport for Python 3.7) and preserves trial tools' missing-package exit behavior. New tests isolate trial env in subprocesses and mock log/exit; maintainer reported all requested tests and CLI import/help passing on Python 3.14 and 3.11 (2026-12-02). Exact test summaries not supplied. PR #2 merged by maintainer (e6eec33). Real remote version handshake remains untested. See WP01.

## Existing test entry points

`test/ut/experiment/test_config_base.py`, `test_exp_config.py`, `test_search_space.py`, `test_experiment.py`; `test/ut/sdk/test_serializer.py`, `test_ws_channel.py`, `test_msg_dispatcher.py`, `test_trial.py`, `test_trial_command_channel.py`.

## Phase 2 dependency

[B08 end-to-end HPO and dashboard](build/B08.md) refines WP02 lifecycle tasks, gated by [B07 installed wheel](build/B07.md). Source-only 47-case regression baseline is not an end-to-end result. Broader serialization and manager protocol checks remain open.

## Exit criteria

Framework-independent end-to-end tests pass on agreed target versions with stored results, deterministic assertions (no stochastic optimum guarantee), bounded timeouts and cleanup. Record failure paths and UI/API checks with WP04.

## Evidence and decisions log

| Date | Task / finding | Environment, command, result, or decision | Reference |
| --- | --- | --- | --- |
| 2026-12-02 | Bootstrap | Static review only; no build or runtime tests performed | [Roadmap](../ROADMAP.md) |

Add dated entries with commit/PR, CI run, actual interpreter/platform/dependency versions, sanitized failure/output and unresolved risks. Update status and checklist only when acceptance criteria are met.

## Handoff

Next action: PR #1 merged (37f0150); tested source-level import and regression scope resolved. PR #2 merged (e6eec33) after reported focused CLI and regression tests on both interpreters. Broader configuration, serialization, installed-wheel and manager testing remain pending.

## 2026-12-31 consolidated local lifecycle candidate

Build on accepted PR #27. One CI lane reuses the actual installed PEP 517 wheel on Python 3.11/3.14: Random and native TPE (past startup), exact parameter/metric exchange, actual trial failure/cancellation, stop/resume/view with persisted results, owned process/port closure. Dependency-light unit controls exercise trusted serialization and cleanup after failed startup/checkpoint; close experiment log handlers and register exit callback only after successful startup. Existing core/manager/live API tests unchanged. No optional framework, remote/provider or browser expansion; existing browser smoke retained as historical scope. New checks pending actual CI; no blanket WP02 closure before evidence.


2026-12-31: PR #28 accepted at e8f9bf60750829719bd6f2304c792d16711d7fa2. [Manager CI](https://github.com/2103simon/nni/actions/runs/52963164369) both Python 3.11/3.14: installed Random/TPE six trials each, exact intermediate/final values; actual FAILED/USER_CANCELED/SUCCEEDED, resume/view 1->8 persisted results, owned process/port checks passed. Core and live API workflows green. Trusted serializer and failed-start/checkpoint cleanup regression tests included. Broad remote/provider, additional browser interaction and cross-version pickle coverage not claimed; merge separate.
