# WP00 — Deep audit and baseline

[Roadmap](../ROADMAP.md) · [Agent instructions](../AGENTS.md)

**Status:** IN PROGRESS | **Initialized:** 2026-12-02 | **Dependencies:** None

## Objective and scope

Establish reproducible reference behavior and a comprehensive inventory of compatibility risks before changing runtime code. Audit the pinned source commit; distinguish static observations from reproduced failures.

## Initial findings

| Finding | Status | Evidence / investigation |
| --- | --- | --- |
| F00-01 | STATIC | [setup.py:57–59](../setup.py#L57-L59) imports distutils; [dependencies/setup.txt](../dependencies/setup.txt) pins old build tools. |
| F00-02 | STATIC | [pipelines/templates/config-version.yml](../pipelines/templates/config-version.yml) targets Python 3.7/3.9. |
| F00-03 | STATIC | [nni/__init__.py](../nni/__init__.py) eagerly imports serializer, Experiment and mutable APIs. |
| F00-04 | HYPOTHESIS | Removed APIs, incompatible wheels and changed typing/numeric/concurrency behavior may affect multiple subsystems; not yet exhaustively scanned. |

## Checklist

- [ ] WP00-01: Obtain full checkout and record HEAD, OS/arch, Python and Node versions, build tools and network access. Acceptance: reproducible setup instructions and exact source SHA.
- [ ] WP00-02: Verify current official Python releases and third-party wheel support; select reference interpreter (3.11 if usable; older historical baseline if needed). Acceptance: documented actual availability, not assumed versions.
- [ ] WP00-03: Reproduce installation/import failures in fresh environments for reference and target interpreters. Acceptance: commands, exit codes, dependency resolution output and earliest blocking errors.
- [ ] WP00-04: Scan Python source, tests, examples and build scripts for removed APIs (distutils, pkg_resources, pkgutil.ImpImporter, inspect.getargspec, imp, collections aliases), annotation handling, asyncio, multiprocessing, private APIs and NumPy/SciPy removals. Acceptance: path/line/symbol inventory with status and task owner by work package; inspect actual matches and avoid false positives.
- [ ] WP00-05: Audit direct/transitive dependency metadata, extras, platform wheels, upstream fixes and active forks. Acceptance: compatibility table by Python/platform, source links and licensing notes.
- [ ] WP00-06: Inventory tests, legacy CI and manager build dependencies; identify test collection failures separately from runtime errors. Acceptance: baseline test report and prioritized test subsets.
- [ ] WP00-07: Consolidate findings in relevant work packages; identify dependency graph and sequence minimal fixes. Acceptance: roadmap reviewed and blocking items assigned.

## Local environment inventory (maintainer-reported, 2026-12-02)

| Item | Observed |
| --- | --- |
| Checkout | Cloned locally; branch modernization/python-compatibility |
| OS / architecture | Linux x86_64; distribution and glibc version pending |
| Python | 3.14.4 at /usr/bin/python3.14; other requested versions not reported |
| Poetry | 2.4.1 |
| Node / npm | Commands not found globally; bundled toolchain not yet built or inspected |
| Local HEAD, network and build tools | Pending |

Use the [Poetry environment guide](environment/README.md). Python 3.14 is the first target probe, not the historical reference. Install an additional reference interpreter separately when needed; do not replace the OS Python. WP00-01 remains unchecked until environment verification and exact HEAD are recorded.

## Finding record template

ID, status, severity, affected path and lines, source SHA, Python/platform, dependency version, reproduction command, expected vs actual, proposed fix, regression test, PR/CI evidence, remaining risks. Use one stable ID per issue; cross-link rather than duplicating records.

## Evidence and decisions log

| Date | Task / finding | Environment, command, result, or decision | Reference |
| --- | --- | --- | --- |
| 2026-12-02 | Bootstrap | Static review only; no build or runtime tests performed | [Roadmap](../ROADMAP.md) |

Add dated entries with commit/PR, CI run, actual interpreter/platform/dependency versions, sanitized failure/output and unresolved risks. Update status and checklist only when acceptance criteria are met.

## Handoff

Next action: create the Poetry environment using /usr/bin/python3.14, record HEAD and platform details, then run the dependency resolution probe per [environment guide](environment/README.md).
