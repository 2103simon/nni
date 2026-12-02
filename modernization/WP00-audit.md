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
| Poetry | 2.4.1; cached per-version virtualenv created and isolation assertion passed |
| pip | 26.1.2 inside Python 3.14.4 environment |
| Node / npm | Commands not found globally; bundled toolchain not yet built or inspected |
| Local HEAD, network and build tools | HEAD/build tools pending; package index metadata retrieval succeeded |

Use the [Poetry environment guide](environment/README.md). Python 3.14 is the first target probe, not the historical reference. Install an additional reference interpreter separately when needed; do not replace the OS Python. WP00-01 remains unchecked until environment verification and exact HEAD are recorded.

## Python 3.14.4 core dependency probe (maintainer-reported)

Command from modernization/environment:

```bash
poetry run python -m pip install --dry-run --ignore-installed \
    --report diagnostics/py314-required.json -r ../../dependencies/required.txt
```

Result: pip printed "Would install" without errors and selected wheel metadata for 33 packages. Exact exit code and local HEAD were not supplied. No packages were installed by this dry run. The report remains local; the following is the sanitized version snapshot from the supplied terminal output, not a supported lockfile:

```text
PyYAML==6.0.4
PythonWebHDFS==0.2.3
astor==0.8.1
certifi==2026.11.20
charset-normalizer==3.5.3
cloudpickle==3.1.3
colorama==0.4.6
filelock==3.11.0
idna==3.20
joblib==1.6.0
json-tricks==3.17.3
narwhals==2.30.0
numpy==2.5.5
nvidia-ml-py==13.615.71
packaging==26.4
pandas==3.1.2
prettytable==3.19.0
psutil==7.2.2
python-dateutil==4.0.0
requests==2.34.2
responses==0.26.3
schema==0.7.8
scikit-learn==1.9.1
scipy==1.18.1
simplejson==4.3.0
threadpoolctl==3.8.0
tqdm==4.70.1
typeguard==4.1.2
typing_extensions==4.16.0
tzdata==2026.6
urllib3==2.8.0
wcwidth==0.9.5
websockets==17.4
```

Interpretation: no core resolver blocker observed on this platform/interpreter. Subsequent maintainer-uploaded pip freeze confirms all 33 versions above are installed. pip check output, exact local HEAD, build, optional extras and reference interpreter remain unverified. Source import failed as described below. WP00-03 remains open. No dependency bounds changed.

## First reproduced runtime blocker

2026-12-02: source-only import on Python 3.14.4 failed with `ImportError: cannot import name 'Str' from 'ast'` in typeguard 4.1.2. See [F02-07](WP01-packaging.md#f02-07--typeguard-import-blocker) for exact reproduction, root cause, external references and proposed controlled probe. Original freeze is preserved in the version snapshot above. This establishes a target-version runtime failure without building the Node manager.

## Controlled dependency probe result

2026-12-02: typeguard 4.6.0 installed successfully; standalone import and NNI source import succeeded (999.dev0); pip check reported no broken requirements. The post-probe freeze differs from the original 33-package snapshot only in typeguard. See [F02-07](WP01-packaging.md#f02-07--typeguard-import-blocker). This is a diagnostic override of the original requirement, not a clean installed NNI distribution or a verified permanent fix. Preserve both freezes. Local HEAD, platform details and other interpreter baselines still pending.

## Deep static audit pass 1 (2026-12-02)

[Detailed file-level report and local scan recipe](audit/2026-12-02-static-review.md). Source SHA 767ed7f22e1e588ce76cbbecb6c6a4a76a309805; connector enumerated 2,597 tree entries, 897 Python files, with no tree truncation. Selected source/lockfile reads succeeded; a bulk fetch exceeded the connector's per-call limit, GitHub code search returned zero for even known distutils imports, and direct git ls-remote in agent execution container failed DNS. Therefore exhaustive content scanning is NOT verified. Do not treat zero search results as absence. The maintainer's full checkout can produce the remaining candidate inventory using the read-only git grep recipe. No additional interpreter required for that scan.

Official Python source releases listed 3.15.2 (2026-10-25) as latest stable at audit date; 3.14.10 was the latest 3.14 release listed. Keep 3.14.4 fixed for reproducing this baseline and later validate patched interpreter versions. Reference 3.11 and other interpreter/dependency combinations remain untested. See [Python source releases](https://www.python.org/downloads/source/) and [Python 3.15 changes](https://docs.python.org/3.15/whatsnew/3.15.html).

## Configuration regression baseline (2026-12-02)

Maintainer-reported Linux x86_64, CPython 3.14.4, Poetry environment, Typeguard 4.6.0, pytest 9.2.0, pluggy 1.7.0. From modernization/environment:

```bash
PYTHONPATH=../.. poetry run python -m pytest -o addopts="" -v \
    ../../test/ut/experiment/test_config_base.py \
    ../../test/ut/experiment/test_exp_config.py \
    ../../test/ut/experiment/test_search_space.py
```

5 passed, 1 warning in 0.74s: test_good, test_bad, test_diff, test_all, test_search_space. PytestCollectionWarning at test_config_base.py:40: helper TestConfig has constructor, so not collected as test class. No test failures. Exact numeric exit code and local HEAD not provided. Existing source tested with diagnostic dependency override; no package-build/manager test. See WP02-01 and F02-07.

## Finding record template

ID, status, severity, affected path and lines, source SHA, Python/platform, dependency version, reproduction command, expected vs actual, proposed fix, regression test, PR/CI evidence, remaining risks. Use one stable ID per issue; cross-link rather than duplicating records.

## Evidence and decisions log

| Date | Task / finding | Environment, command, result, or decision | Reference |
| --- | --- | --- | --- |
| 2026-12-02 | Bootstrap | Static review only; no build or runtime tests performed | [Roadmap](../ROADMAP.md) |

Add dated entries with commit/PR, CI run, actual interpreter/platform/dependency versions, sanitized failure/output and unresolved risks. Update status and checklist only when acceptance criteria are met.

## Handoff

Next action: finish WP00-04 via local full-tree candidate scan and classify results; collect local HEAD/platform details, focused HPO utility and CLI import probes. Config regression result recorded above. WP00-05 fork comparison and wheel matrix remain open. No WP00 acceptance gate checked yet.
