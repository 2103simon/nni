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

## F02-07 — Typeguard import blocker

**Status:** REPRODUCED — candidate fix passed source import | **Severity:** Critical on Python 3.14 with original requirement | **Tasks:** WP01-03, WP02-01

Maintainer reported on 2026-12-02: isolated CPython 3.14.4 / Linux x86_64 / pip 26.1.2; uploaded pip freeze lists all 33 core resolved packages including typeguard 4.1.2 (matches WP00 snapshot). Exact local HEAD, pip check output and exit codes not provided.

Reproduce from modernization/environment:

```bash
PYTHONPATH=../.. poetry run python -c "import nni; print(nni.__version__); print(nni.__file__)"
```

Observed (sanitized): nni/__init__.py -> experiment/config -> config/utils/internal.py:30 -> typeguard/__init__.py -> _decorators.py -> _transformer.py -> ImportError: cannot import name 'Str' from 'ast'.

Cause: [dependencies/required.txt:22](../dependencies/required.txt#L22) constrains typeguard >=3.0.0,<4.1.3. Typeguard 4.1.2 imports ast.Str; [Python 3.14 release notes](https://docs.python.org/3.14/whatsnew/3.14.html#ast) confirm its removal along with other legacy AST aliases. [Typeguard changelog](https://typeguard.readthedocs.io/en/stable/versionhistory.html) documents removal of Python 3.7 support in 4.1.3, Python 3.14 union/forward reference fixes in 4.4.3/4.5.0, and Python 3.15 compatibility fix in 4.6.0. Historical NNI Python 3.7 support is a plausible explanation for the original cap, not verified commit intent.

Proposed controlled diagnostic: preserve original freeze; install exactly typeguard==4.6.0 in the isolated 3.14 environment (one intentional change; not a repository dependency change), rerun source import and pip check, record new freeze. Verify no unrelated package changes. Candidate version selected for documented 3.15 compatibility; not a proven NNI fix. Do not patch ast or site-packages. Do not rerun original requirements install during this probe, as it would restore old typeguard. Since NNI is not installed as a distribution, pip check cannot detect the mismatch with its source requirements.

### Candidate probe result (2026-12-02)

Maintainer executed the exact typeguard==4.6.0 install in the same Poetry environment. Install succeeded, standalone typeguard import printed "Typeguard import OK", NNI source import printed 999.dev0 and the checkout's nni/__init__.py, and pip check printed "No broken requirements found". Before/after uploaded freeze snapshots show the same 33 packages, with only typeguard changed from 4.1.2 to 4.6.0. No repository implementation or requirement changes. This isolates the first import blocker; NNI distribution metadata was not installed, so pip check does not validate the original NNI upper bound. Exact local HEAD and numeric exit codes not reported.

Next: validate existing config tests before deciding permanent bounds. Do not mark resolved based on import alone.

Permanent fix: investigate original cap history and supported Python policy, then propose interpreter-appropriate typeguard bounds based on test evidence. Regression gate: clean install, import, existing config tests plus valid/invalid nested/union annotations across supported interpreters. No requirements changes or completion until reviewed and verified.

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
