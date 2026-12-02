# WP04 — Experiment manager and WebUI

[Roadmap](../ROADMAP.md) · [Agent instructions](../AGENTS.md)

**Status:** OPEN | **Initialized:** 2026-12-02 | **Dependencies:** WP00; coordinate WP01/WP02

## Objective and scope

Preserve the existing dashboard and manager architecture. Rebuild and package assets with a supported Node toolchain, verify native modules and API/UI behavior.

## Initial findings

| Finding | Status | Evidence |
| --- | --- | --- |
| F04-01 | STATIC | [setup_ts.py](../setup_ts.py#L27) pins Node v18.15.0; custom download/extract and npm build/staging. |
| F04-02 | STATIC | [ts/nni_manager/package.json](../ts/nni_manager/package.json) uses sqlite3 ^5.1.6 and node-gyp >=9.3.0. Resolved lockfile version not yet inspected. |
| F04-03 | STATIC | [setup_ts.py](../setup_ts.py#L43-L57) uses a private pip glibc helper. |
| F04-04 | HYPOTHESIS | Native extensions or outdated toolchain may fail to build with modern Python or Node. Verify actual npm lockfile and platform availability. |

## Local environment note

2026-12-02: Maintainer reports no global node or npm on Linux x86_64. This is not yet a build blocker: setup_ts.py normally downloads and stages its own Node runtime under toolchain/node. Do not install system Node/npm solely for the initial Python audit. Review the legacy download and toolchain integrity before executing the manager build; do not treat Node 18 as a supported release target.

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

## Handoff

Next action: inspect lockfiles and reproduce manager build with baseline.
