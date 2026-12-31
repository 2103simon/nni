# WP05 — CI, releases and sustainable maintenance

[Roadmap](../ROADMAP.md) · [Agent instructions](../AGENTS.md)

**Status:** VERIFIED — defined core scope; remaining obligations separately tracked | **Initialized:** 2026-12-02 | **Dependencies:** Starts alongside WP00; final gate WP01–04

## Current scope disposition — 2026-12-31

Core CI, installed wheel matrix, artifact retention and support policy verified. PRs #31–#32 completed the scoped advisory and actual release artifact gates; v4.0.0 published on GitHub Releases and anonymous public installation passed. See [publication evidence](PUBLICATION-4.0.0.md). Broader obligations and future maintenance remain tracked.

PRs #26–#30 merged at core closeout `35ff9f0b2c94458992df1f0979b4faee0c3554d6`. See [approved support](SUPPORT.md), [PR #30 acceptance](https://github.com/2103simon/nni/pull/30) and [release readiness](RELEASE-READINESS.md). Historical task checklists remain evidence; unchecked broader items are not claimed complete.

## Objective and scope

Build a repeatable test and release pipeline that detects compatibility regressions early and provides honest support claims.

## Initial findings

- STATIC F05-01: [pipelines/templates/config-version.yml](../pipelines/templates/config-version.yml) targets Python 3.7/3.9 and Node 18.15.0 with old PyPA tools.
- STATIC F05-02: [.github/workflows/main.yml](../.github/workflows/main.yml) is primarily translation sync; Python/TypeScript tests are in legacy Azure pipelines.
- STATIC F05-03: [pipelines/fast-test.yml](../pipelines/fast-test.yml) identifies Python unit tests, TypeScript tests and integration tests worth reusing.

## Deep audit additions

- STATIC F05-04: [test/pytest.ini](../test/pytest.ini) hardcodes coverage/junit options. [test/ut/sdk/test_builtin_tuners.py:14–26](../test/ut/sdk/test_builtin_tuners.py#L14-L26) imports optional backends eagerly. [test_ws_channel.py:68–79](../test/ut/sdk/test_ws_channel.py#L68-L79) launches helper and blocks on stdout; helper requires aioconsole. CI must separate collection failures from test failures, have explicit timeouts and use narrow core test groups.
- STATIC F05-05: [release.yml](../pipelines/release.yml#L55-L87) publishes to upstream PyPI/TestPyPI and Docker namespaces; [Dockerfile:32–54](../Dockerfile#L32-L54) pins ancient tools and a hard-coded manylinux1 wheel. Do not reuse deployment jobs or upstream secrets. Create build-only jobs first with read-only permissions. Review distribution and wheel tags with WP01.
- Proposed staged matrix: core source/import/config/HPO unit tests across 3.11–3.15, manager/UI build once per OS/arch, wheel install + local smoke against same artifact where ABI permits, optional framework/tuner jobs separately. Test actual support of interpreter versions, do not silently allow required jobs to fail.

See [audit report](audit/2026-12-02-static-review.md). No CI workflow added/enabled yet.

- STATIC F05-06: local scan identified test/vso_tools/interim_patch.py:1–12 rewriting installed torch distutils imports, pip_use_prefix.py:31 and unpack_dependencies.py:39 historical workarounds. Review applicability before reuse; do not patch installed third-party source or reproduce old CI hacks by default.

## Phase 2 decomposition

[B01](build/B01.md) automates existing 47-case source regression suite on Linux 3.11/3.14 before larger build changes; [B09](build/B09.md) incrementally automates validated build, installed-wheel and end-to-end gates and expands verified matrix. B01 topic introduces a dedicated source-only workflow, limited to modernization PRs and integration pushes; action SHAs, permissions and validation gates in B01. B01 verified and merged: both hosted checks succeeded, local 47-case suite passed on both interpreters as reported. See B01; broader matrix remains open. Keep CI build-only, least privilege and no release secrets.

## Checklist

- [x] WP05-01: Design minimal GitHub Actions workflow for baseline and target versions, with least-privilege permissions, no secrets for untrusted PRs and isolated builds; propose before enabling.
- [ ] WP05-02: Add Linux core CI (provisional CPython 3.11–3.15 after verification), report unavailable combinations as explicit tracked blockers. Keep optional heavy dependencies separate.
- [ ] WP05-03: Add wheel install, pip check, focused unit tests and end-to-end smoke tests; publish sanitized failure diagnostics and artifacts. Do not mask failures.
- [ ] WP05-04: Add manager build/test and UI checks; reuse existing tests; separate platform-specific jobs and cache with lockfile/interpreter keys.
- [ ] WP05-05: Expand Windows/macOS and architecture coverage based on feasibility; record unsupported combinations. Consider development interpreter/free-threaded exploratory jobs separately.
- [x] WP05-06: Define release gates, versioning, package naming and distribution only with maintainer approval; prepare reproducible release notes and support matrix.
- [ ] WP05-07: Document contributor workflow, security/dependency review and compatibility maintenance cadence; track future Python release readiness and deprecations.

## Exit criteria

Required CI jobs actually pass on the documented support matrix; failures are actionable, test artifacts available, and release procedure reviewed. No release or merge to master without approval.

## Evidence and decisions log

| Date | Task / finding | Environment, command, result, or decision | Reference |
| --- | --- | --- | --- |
| 2026-12-02 | Bootstrap | Static review only; no build or runtime tests performed | [Roadmap](../ROADMAP.md) |

Add dated entries with commit/PR, CI run, actual interpreter/platform/dependency versions, sanitized failure/output and unresolved risks. Update status and checklist only when acceptance criteria are met.

## Handoff

Current handoff: 4.0.0 publication and independent public installation accepted; see [publication evidence](PUBLICATION-4.0.0.md). Keep remaining maintenance and broader qualification tasks separate. Actions are disabled by the maintainer; review workflow safety and obtain approval before re-enabling.

## 2026-12-31 consolidated B09 candidate

PRs #26–#29 accepted in defined scopes (merge #29 pending). Expand core and manager/installed-wheel CI across 3.11–3.15 with all original gates, version receipts and test wheel artifacts. Proposed bounded support policy and release procedure in [SUPPORT.md](SUPPORT.md); no publish automation. Required CI cannot allow failure. Native Windows/macOS/arm64, optional framework and residual live qualification outside this core candidate, not waived. Acceptance pending exact-head CI and policy approval.
