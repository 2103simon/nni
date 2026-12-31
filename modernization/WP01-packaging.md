# WP01 — Packaging and dependencies

[Roadmap](../ROADMAP.md) · [Agent instructions](../AGENTS.md)

**Status:** VERIFIED — defined core scope; remaining obligations separately tracked | **Initialized:** 2026-12-02 | **Dependencies:** WP00; WP04 build

## Current scope disposition — 2026-12-31

Core packaging/PEP 517 and five-interpreter installed wheel scope verified. PRs #31–#32 completed the scoped Python advisory and actual release build gates. The published Python 3.12 wheel passed anonymous download, exact hash, fresh install and GridSearch lifecycle on CPython 3.12.3. See [publication evidence](PUBLICATION-4.0.0.md). Broader packaging obligations remain tracked.

PRs #26–#30 merged at core closeout `35ff9f0b2c94458992df1f0979b4faee0c3554d6`. See [approved support](SUPPORT.md), [PR #30 acceptance](https://github.com/2103simon/nni/pull/30) and [release readiness](RELEASE-READINESS.md). Historical task checklists remain evidence; unchecked broader items are not claimed complete.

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

**Status:** RESOLVED for tested source-level scope (PR #1 merged; wider interpreter and wheel gates open) | **Severity:** Critical on Python 3.14 with original requirement | **Tasks:** WP01-03, WP02-01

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

2026-12-02 follow-up: all five existing configuration/search-space tests passed on CPython 3.14.4 / Typeguard 4.6.0 / pytest 9.2.0 (0.74s, one helper-class collection warning). See WP00 configuration regression baseline. Candidate is ready for a narrow dependency-change PR proposal, preserving old interpreter constraints unless a support policy change is approved. Verify clean resolution and regression tests across supported interpreters before marking resolved.

Permanent fix: investigate original cap history and supported Python policy, then propose interpreter-appropriate typeguard bounds based on test evidence. Regression gate: clean install, import, existing config tests plus valid/invalid nested/union annotations across supported interpreters. No requirements changes or completion until reviewed and verified.

## Deep audit additions

| ID | State | Severity and evidence | Proposed change / verification |
| --- | --- | --- | --- |
| F01-07 | RESOLVED (tested source-level scope) | Critical: nnictl.py:7,195–196; trial_keeper.py:16,138–139; trial_runner.py:14,105–106 import/use pkg_resources, removed in setuptools 82.0.0. Not a declared core dependency. | importlib.metadata.version / PackageNotFoundError; preserve each original missing-distribution behavior. Test CLI help/version in clean installed wheel without setuptools runtime dependency, and trial version checks. |
| F01-08 | STATIC | High: setup.py:112–143,179–190,227–263 uses setup_requires, command hooks and legacy develop; release build refuses unset NNI_RELEASE and package-data discovery needs staged assets. | PEP 517 backend with explicit build dependencies and asset preparation before metadata/wheel discovery. Test sdist if supported, editable or documented alternative, wheel from clean tree and outside checkout. |
| F01-09 | STATIC | High: test/vso_tools/_common.py:8–21 hardcodes manylinux1_x86_64, macosx_10_9_x86_64, win_amd64 even though wheel contains Node and native modules; setup_ts.py picks Node using glibc >=2.28. | Derive actual platform/architecture/ABI tags, inspect ELF dependencies and auditwheel or equivalent; no unsupported compatibility tags. Retain py3-none only if Python ABI-independent artifacts are demonstrated. |

Typeguard history: upstream [0322e59](https://github.com/microsoft/nni/blob/0322e59ef537fd21f56f206249f3d656c48f0e00/dependencies/required.txt) had no upper bound; [767ed7f](https://github.com/microsoft/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/dependencies/required.txt) adds the cap. [Issue #5452](https://github.com/microsoft/nni/issues/5452) concerns NNI 2.10 and Typeguard 3, not proof of the cap's rationale in current NNI. [Filelock pin PR #5543](https://github.com/microsoft/nni/pull/5543) is a lead to review before changing the cap. No blanket upgrade or support floor change yet.

Reference: [Setuptools pkg_resources removal](https://setuptools.pypa.io/en/latest/deprecated/pkg_resources.html); [full static audit](audit/2026-12-02-static-review.md).

### F01-07 reproduced on target environment

2026-12-02, maintainer CPython 3.14.4: from modernization/environment, PYTHONPATH=../.. poetry run python -c "import nni.tools.nnictl.nnictl; print('CLI import OK')" failed at nnictl.py:7 with ModuleNotFoundError: No module named 'pkg_resources'. This confirms absence of the module, not an installed setuptools version. Source-only checkout and no NNI distribution metadata; do not install old setuptools as runtime workaround. Trial keeper/runner imports are statically confirmed in local full-tree scan, not executed. Separate PR: replace imports with importlib.metadata.version and PackageNotFoundError, preserving CLI error and trial exit behavior, evaluate Python 3.7 backport if retaining declared floor. Regression: import without setuptools, installed version lookup, missing distribution, CLI help and trial version checks.

### F02-07 proposed implementation (topic branch fix/typeguard-modern-python)

Preserve the historical requirement on Python <3.14. For Python >=3.14, temporarily pin exactly 4.6.0, the version verified in the maintainer's source environment. Typeguard 4.6.0 documents Python 3.15 compatibility, but NNI on 3.15 remains untested. 4.6.1 is available on PyPI and not yet tested; the exact pin is a deliberate provisional constraint, not a long-term dependency policy. Once CI tests a range, revisit the pin. This PR does not change python_requires or claim older versions work; 3.12/3.13 must still be audited.

Existing 13 tests passed before the patch with 4.6.0. On 2026-12-02, maintainer reported all 14 selected tests passing on the PR branch in the existing Poetry environment (Linux x86_64, CPython 3.14.4, Typeguard 4.6.0, pytest 9.2.0, pluggy 1.7.0; 1.06s). New direct adapter regression test for Optional, Union and nested List passed. Two previously observed warnings (TestConfig collection and F03-10 GridSearch) remain. Exact local HEAD and numeric exit code not supplied; new test name confirms patched test is present. Fresh marker resolution/install and pip check subsequently passed (see below); reference Python 3.11 selection and behavior subsequently passed (see below). Installed wheel and other matrix entries remain pending. No CLI/manager/other dependency changes in this PR. Keep F02-07 REPRODUCED until regression and dependency validation.

### Fresh Python 3.14 validation (2026-12-02)

Maintainer supplied full terminal output for PR #1 at verified local HEAD c271649a. Poetry 2.4.1 created an independent temporary virtualenv under a fresh POETRY_VIRTUALENVS_PATH; isolation and path assertions passed. The subshell ran with set -e. From modernization/environment, installed unchanged PR requirements via poetry run python -m pip install -r ../../dependencies/required.txt, followed by pytest==9.2.0. pip ignored the <3.14 marker, installed all 33 core packages including typeguard==4.6.0 automatically, and pip check reported no broken requirements. Core package versions matched the original WP00 snapshot except for Typeguard. No manual override. Python 3.14.4, pip 26.1.2, pytest 9.2.0, pluggy 1.7.0. All six selected test files (same command as previous tests) passed: 14 passed, 2 previously known warnings in 0.91s. This verifies clean requirements installation and source-level regression gate on Linux x86_64; numeric exit codes not printed, but set -e sequence completed. Not a built NNI distribution or end-to-end experiment. Reference 3.11 subsequently passed selected regressions; remaining interpreter matrix pending. No support claim or merge yet.

### Reference Python 3.11 validation (2026-12-02)

Maintainer created a separate Poetry-managed CPython 3.11.15 environment (pip 26.2.1) after pulling 7b56bd79. Initial missing-module errors were expected before requirements installation, not compatibility failures. After installing dependencies, importlib.metadata reported Typeguard 4.1.2, NNI source import printed 999.dev0, and all 14 selected tests passed (pytest 9.2.0, pluggy 1.7.0; 1.42s, two known warnings). Uploaded freeze lists 37 packages; compared to fresh 3.14 environment, only NumPy (2.4.6 vs 2.5.5), SciPy (1.17.1 vs 1.18.1) and Typeguard (4.1.2 vs 4.6.0) differ. Python 3.11 pip check output not supplied; exact HEAD at test invocation not separately printed (last observed pull 7b56bd79). Both interpreter branches of requirement selection and focused regression tests are now verified. Ready for maintainer review after 3.11 pip check; no merge without approval. Remaining interpreter matrix, full package build, installed-wheel and end-to-end testing remain separate gates. Exact pin is provisional.

### Integration (2026-12-02)

Maintainer reported final check done and accepted/merged [PR #1](https://github.com/2103simon/nni/pull/1). GitHub verified merge commit 37f01503e3303ec5ddc422c993ef81049f5f7012 on integration branch. Raw Python 3.11 pip check output not supplied; source import and 14 selected tests on both interpreters documented above. F02-07 resolved for tested source-level scope; provisional exact pin and remaining interpreter/wheel checks stay open under WP01-03. No broader support claim.

### F01-07 candidate implementation

Topic fix/distribution-metadata replaces the three known pkg_resources call sites with distribution metadata lookup via nni/tools/_distribution.py. Preserve installed-version semantics: no fallback to nni.__version__, no changes to CLI missing-distribution message, and preserve trial tools' log and exit behavior. Use stdlib importlib.metadata for Python >=3.8 and declare the importlib-metadata backport only for Python <3.8 to preserve the existing declared minimum. Legacy 3.7 is not certified; no new dependencies on tested interpreters. Upstream microsoft/nni CLI still uses pkg_resources at inspection; issue search yielded no relevant replacement, not exhaustive fork research.

New tests cover actual metadata discovery, missing metadata, CLI version output and help, and both trial version checks (skip and missing distribution; subprocesses isolate trial env, mock logging and os._exit). Run new tests and previous 14 on Python 3.14 and 3.11, with no setuptools runtime workaround. Real installed wheel, matching/mismatching remote manager integration and backport execution still pending. 2026-12-02: maintainer reported successful CLI source import and --help output on both existing Python 3.14 and 3.11 environments, and all requested focused tests passed on both. Expected suite: 20 tests (14 previous plus six new cases). Exact counts, warnings, timings, exit codes and tested HEAD were not supplied; do not infer them. No setuptools workaround reported. Candidate passes focused source-level validation; maintainer review/merge pending. Actual installed wheel, Python 3.7 backport and real remote handshake remain unverified.

### F01-07 integration (2026-12-02)

Maintainer merged [PR #2](https://github.com/2103simon/nni/pull/2); verified GitHub merge commit e6eec33297efd94c7e7096e73f5767b94070d47b. Source CLI import/help and focused regression tests passed on Python 3.11 and 3.14 as reported above. Installed-wheel version reporting, Python 3.7 backport and real legacy remote handshake remain open. No broader support claim.

## Phase 2 decomposition

[Build plan B00–B09](build/README.md) refines WP01 tasks. B00 inventory, B05 backend, B06 staging and B07 wheel/isolated install are direct packaging deliverables; B02–B04 supply verified JavaScript assets. Keep root Setuptools backend separate from Poetry harness. No old build pins installed, no wheel yet. Parent checklist remains open until actual acceptance criteria met.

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

Next action: [B00 baseline](build/B00.md), then B05 backend work independently of B02–B04; converge at B06/B07. PR #5 merged; 47-case source regression baseline retained.


2026-12-31: PEP 517, staging, wheel/installation and CLI accepted in tested 3.11/3.14 Linux scope. Proposed final B09 matrix and Python range in [SUPPORT.md](SUPPORT.md); minimum change requires explicit maintainer approval, no blanket support claim.
