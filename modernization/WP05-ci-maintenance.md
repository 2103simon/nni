# WP05 — CI, releases and sustainable maintenance

[Roadmap](../ROADMAP.md) · [Agent instructions](../AGENTS.md)

**Status:** OPEN | **Initialized:** 2026-12-02 | **Dependencies:** Starts alongside WP00; final gate WP01–04

## Objective and scope

Build a repeatable test and release pipeline that detects compatibility regressions early and provides honest support claims.

## Initial findings

- STATIC F05-01: [pipelines/templates/config-version.yml](../pipelines/templates/config-version.yml) targets Python 3.7/3.9 and Node 18.15.0 with old PyPA tools.
- STATIC F05-02: [.github/workflows/main.yml](../.github/workflows/main.yml) is primarily translation sync; Python/TypeScript tests are in legacy Azure pipelines.
- STATIC F05-03: [pipelines/fast-test.yml](../pipelines/fast-test.yml) identifies Python unit tests, TypeScript tests and integration tests worth reusing.

## Checklist

- [ ] WP05-01: Design minimal GitHub Actions workflow for baseline and target versions, with least-privilege permissions, no secrets for untrusted PRs and isolated builds; propose before enabling.
- [ ] WP05-02: Add Linux core CI (provisional CPython 3.11–3.15 after verification), report unavailable combinations as explicit tracked blockers. Keep optional heavy dependencies separate.
- [ ] WP05-03: Add wheel install, pip check, focused unit tests and end-to-end smoke tests; publish sanitized failure diagnostics and artifacts. Do not mask failures.
- [ ] WP05-04: Add manager build/test and UI checks; reuse existing tests; separate platform-specific jobs and cache with lockfile/interpreter keys.
- [ ] WP05-05: Expand Windows/macOS and architecture coverage based on feasibility; record unsupported combinations. Consider development interpreter/free-threaded exploratory jobs separately.
- [ ] WP05-06: Define release gates, versioning, package naming and distribution only with maintainer approval; prepare reproducible release notes and support matrix.
- [ ] WP05-07: Document contributor workflow, security/dependency review and compatibility maintenance cadence; track future Python release readiness and deprecations.

## Exit criteria

Required CI jobs actually pass on the documented support matrix; failures are actionable, test artifacts available, and release procedure reviewed. No release or merge to master without approval.

## Evidence and decisions log

| Date | Task / finding | Environment, command, result, or decision | Reference |
| --- | --- | --- | --- |
| 2026-12-02 | Bootstrap | Static review only; no build or runtime tests performed | [Roadmap](../ROADMAP.md) |

Add dated entries with commit/PR, CI run, actual interpreter/platform/dependency versions, sanitized failure/output and unresolved risks. Update status and checklist only when acceptance criteria are met.

## Handoff

Next action: design baseline CI in coordination with WP00.
