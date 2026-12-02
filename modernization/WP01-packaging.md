# WP01 — Packaging and dependencies

[Roadmap](../ROADMAP.md) · [Agent instructions](../AGENTS.md)

**Status:** OPEN | **Initialized:** 2026-12-02 | **Dependencies:** WP00; WP04 build

## Objective and scope

Install a reproducible, correctly packaged core NNI distribution without relying on unsupported build tools. Preserve the Python package and bundled manager/assets; coordinate native Node build with WP04.

## Initial findings

| Finding | Status | Evidence |
| --- | --- | --- |
| F01-01 | STATIC | [dependencies/setup.txt](../dependencies/setup.txt): pip <23, setuptools <63, wheel <0.38. |
| F01-02 | STATIC | [setup.py](../setup.py#L57-L59) imports distutils; custom build/develop commands and package-data discovery. |
| F01-03 | STATIC | [setup.py](../setup.py#L121) declares Python >=3.7; no pyproject.toml observed in root. |
| F01-04 | STATIC | [dependencies/required.txt](../dependencies/required.txt): filelock <3.12, typeguard >=3,<4.1.3, unbounded modern NumPy/SciPy/websockets. |
| F01-05 | STATIC | [dependencies/recommended.txt](../dependencies/recommended.txt): torch 2.0.0, torchvision 0.15.0; [dependencies/required_extra.txt](../dependencies/required_extra.txt) includes legacy optional dependencies. |
| F01-06 | HYPOTHESIS | Old build tooling and dependency wheels may fail on target interpreters; exact failure matrix pending. |

## Initial resolver evidence

2026-12-02: maintainer's Python 3.14.4/Linux x86_64/pip 26.1.2 dry run of the unchanged core requirements succeeded, selecting 33 wheel candidates. See [WP00 version snapshot](WP00-audit.md#python-3144-core-dependency-probe-maintainer-reported). This narrows F01-06: no core dependency resolution failure observed; installation, build, import and optional extras still need verification. WP01-01 stays open.

## Checklist

- [ ] WP01-01: Reproduce clean installation and dependency resolver failures; capture core vs extras separately.
- [ ] WP01-02: Evaluate PEP 517/518 build metadata and replace legacy develop/distutils dependencies with supported interfaces. Acceptance: clean build plus usable editable install or documented supported alternative.
- [ ] WP01-03: Audit required vs optional dependencies; derive evidence-based bounds and test constraints without breaking public functionality. Acceptance: resolver succeeds and pip check passes for verified environments.
- [ ] WP01-04: Coordinate manager asset staging, executable permissions, package discovery, wheel tags and platform/architecture correctness. Acceptance: wheel contains appropriate runtime, JS, static assets and configs.
- [ ] WP01-05: Test wheel install outside source checkout; import nni, inspect version, invoke nnictl help and launch smoke test with WP02. Record dependency versions and wheel hash.
- [ ] WP01-06: Document actual supported Python versions, install/build commands, optional extras and known restrictions; seek approval before changing minimum supported version.

## Exit criteria

Clean build, wheel inspection, isolated installation, pip check, import and CLI smoke tests for the agreed target matrix. A successful source import alone is insufficient.

## Evidence and decisions log

| Date | Task / finding | Environment, command, result, or decision | Reference |
| --- | --- | --- | --- |
| 2026-12-02 | Bootstrap | Static review only; no build or runtime tests performed | [Roadmap](../ROADMAP.md) |

Add dated entries with commit/PR, CI run, actual interpreter/platform/dependency versions, sanitized failure/output and unresolved risks. Update status and checklist only when acceptance criteria are met.

## Handoff

Next action: use WP00 baseline to reproduce packaging failure.
