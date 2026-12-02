# WP02 — Core experiment lifecycle

[Roadmap](../ROADMAP.md) · [Agent instructions](../AGENTS.md)

**Status:** OPEN | **Initialized:** 2026-12-02 | **Dependencies:** WP01; minimal WP04 manager build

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
| F02-07 | REPRODUCED | Critical import blocker: Python 3.14.4 with typeguard 4.1.2 fails in typeguard/_transformer.py importing ast.Str, via [internal.py:30](../nni/experiment/config/utils/internal.py#L30). Controlled upgrade to typeguard 4.6.0 restored source import; config regression tests pending. See [reproduction and dependency investigation](WP01-packaging.md#f02-07--typeguard-import-blocker). |

## Checklist

- [ ] WP02-01: Validate configuration and search-space behavior (nested types, invalid inputs, defaults, YAML/JSON); resolve typeguard and annotation compatibility with targeted tests.
- [ ] WP02-02: Verify serializer round trips for JSON, NumPy scalars/arrays, custom objects and traceable functions; document cross-Python pickle restrictions; never load untrusted data.
- [ ] WP02-03: Test dispatcher and trial channels, thread/event-loop lifecycle, disconnect/reconnect, error propagation and concurrent metrics.
- [ ] WP02-04: Add framework-free local CPU smoke test: optimize (x-3)^2+(y+2)^2 using Random then TPE; assert trial count, correct parameter/metric exchange, completion and stored results. Use the actual interpreter path, temp directory and free port.
- [ ] WP02-05: Test stop, resume/recovery, intermediate metrics, trial failures, cancellation and cleanup; assert no orphan processes or port leaks.
- [ ] WP02-06: Validate CLI and Python API equivalence for basic experiment lifecycle and config compatibility.

## Existing test entry points

`test/ut/experiment/test_config_base.py`, `test_exp_config.py`, `test_search_space.py`, `test_experiment.py`; `test/ut/sdk/test_serializer.py`, `test_ws_channel.py`, `test_msg_dispatcher.py`, `test_trial.py`, `test_trial_command_channel.py`.

## Exit criteria

Framework-independent end-to-end tests pass on agreed target versions with stored results, deterministic assertions (no stochastic optimum guarantee), bounded timeouts and cleanup. Record failure paths and UI/API checks with WP04.

## Evidence and decisions log

| Date | Task / finding | Environment, command, result, or decision | Reference |
| --- | --- | --- | --- |
| 2026-12-02 | Bootstrap | Static review only; no build or runtime tests performed | [Roadmap](../ROADMAP.md) |

Add dated entries with commit/PR, CI run, actual interpreter/platform/dependency versions, sanitized failure/output and unresolved risks. Update status and checklist only when acceptance criteria are met.

## Handoff

Next action: with successful F02-07 probe, run existing config tests (test_config_base.py, test_exp_config.py, test_search_space.py). Inspect test/pytest.ini: coverage options require pytest-cov; override addopts for focused diagnostic runs. test_builtin_tuners.py imports optional backends eagerly; defer that broad suite until dependencies are audited. Do not mark F02-07 resolved until regression evidence exists.
