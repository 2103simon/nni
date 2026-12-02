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

## HPO utility and CLI baseline (2026-12-02)

Maintainer CPython 3.14.4, Typeguard 4.6.0, pytest 9.2.0, pluggy 1.7.0. From modernization/environment:

```bash
PYTHONPATH=../.. poetry run python -m pytest -o addopts="" -v \
    ../../test/ut/sdk/test_hpo_formatting.py \
    ../../test/ut/sdk/test_hpo_dedup.py \
    ../../test/ut/sdk/test_hpo_validation.py
PYTHONPATH=../.. poetry run python -c "import nni.tools.nnictl.nnictl; print('CLI import OK')"
```

HPO: 8 passed, 1 warning in 2.10s (formatting, deformatting, resuming, activate, dedup_finite, dedup_infinite, dedup_nested, hpo_utils). F03-10: RuntimeWarning invalid value encountered in scalar multiply in gridsearch_tuner.py:267; test passes. CLI: ModuleNotFoundError: No module named 'pkg_resources' in nnictl.py:7 (F01-07). Numeric exit codes and exact local HEAD not provided. Total initial existing tests passed: 13 across two invocations; no end-to-end trials.

## Full pinned-tree candidate scan (2026-12-02)

Maintainer ran the shorter git grep command from the preceding chat against source SHA 767ed7f22e1e588ce76cbbecb6c6a4a76a309805, exit 0. Uploaded candidate inventory independently counted: 163 nonempty matching lines in 53 unique paths. Counts by area: nni/ 96, test/ 32, examples/ 31, setup.py 3, setup_ts.py 1. No personal paths or raw diagnostic file committed. Scan covers tracked Python, stub, shell and YAML files and Dockerfile for selected regex patterns. It is not a full AST/import-aware audit; the shorter regex differs from section 8 of the initial audit. Absence of a match does not establish compatibility.

| Candidate group | Classification / owner |
| --- | --- |
| pkg_resources in nnictl.py, trial_keeper.py, trial_runner.py | F01-07: CLI reproduced; trial paths static |
| setup.py:57–59 distutils | F01-02, WP01 |
| setup_ts.py:166 extractall | F04-07, WP04 |
| GP/Metis minimize calls | F03-05/06, WP03; comment matches not failures |
| Metis multiprocessing.dummy.Pool; PPO multiprocessing.cpu_count | Benign for process start-method change; threads/CPU count, not subprocess launch |
| networkmorphism layer_transformer.py:214 np.ptp | Public function, not removed ndarray.ptp method; no patch |
| config internal.py get_type_hints | F02-01; existing config tests passed |
| contrib/training_service/typehint.py:20 raw __annotations__ | F02-12, hypothesis for deferred annotations; inspect nested TypedDict validation |
| experiment/launcher.py:182, launch_trial_keeper.py:78, trial_keeper.py:98, test_kill_command.py:110 preexec_fn | F02-10; process groups, shutdown tests |
| trial.py:71 tar.extractall | F02-13, Python 3.14 extraction filter behavior; preserve security |
| web_channel.py:29 get_event_loop | F02-08, WP02 |
| torch._C/private APIs in common/NAS/compression and tests | F06-01, deferred; distinguish docstrings/version references from real calls |
| PPO tf.layers, legacy example tf.layers/tf.contrib and TextNAS distutils.util.strtobool | F06-02/03, optional integrations/examples |
| serializer and kill-command multiprocessing tests | F02-10, WP02; default start method and cleanup checks |
| test/vso_tools/interim_patch.py:1–12; pip_use_prefix.py:31; unpack_dependencies.py:39 | F05-06 legacy CI patch/helpers; inspect before reuse |

No removed NumPy aliases or additional core pkg_resources imports were returned by this particular scan. The regex also matches torch.__version__, docstrings, comments, and ordinary TensorFlow minimize calls; not all 163 matches are actionable. WP00-04 local candidate inventory substep verified; broader alias-aware scanning, manual source/TS review and runtime verification remain open. See owning WPs.

## Reference environment follow-up (2026-12-02)

Poetry-managed interpreters CPython 3.11.15 and 3.12.13 are available; separate 3.11 virtualenv created, original 3.14.4 retained. PR #1 reference environment: Python 3.11.15, pip 26.2.1, Typeguard 4.1.2, pytest 9.2.0, pluggy 1.7.0; source import 999.dev0 and 14 selected regressions passed in 1.42s. Uploaded freeze contains 37 packages (33 core and four testing packages). Only NumPy, SciPy and Typeguard versions differ from fresh 3.14 PR environment. See WP01. This is a modern-dependency comparison reference, not a reconstruction of NNI's historical 2023 environment. pip check output for 3.11 pending. Remaining 3.12/3.13/3.15 tests, platform inventory and full distribution build remain open.

## Finding record template

ID, status, severity, affected path and lines, source SHA, Python/platform, dependency version, reproduction command, expected vs actual, proposed fix, regression test, PR/CI evidence, remaining risks. Use one stable ID per issue; cross-link rather than duplicating records.

## Evidence and decisions log

| Date | Task / finding | Environment, command, result, or decision | Reference |
| --- | --- | --- | --- |
| 2026-12-02 | Bootstrap | Static review only; no build or runtime tests performed | [Roadmap](../ROADMAP.md) |

Add dated entries with commit/PR, CI run, actual interpreter/platform/dependency versions, sanitized failure/output and unresolved risks. Update status and checklist only when acceptance criteria are met.

## Handoff

Next action: initial five PRs merged; 47 focused cases passed on 3.11 and 3.14. Local platform and HEAD inventory recorded in [B00](build/B00.md). Full pinned-tree regex inventory classified; remaining alias-aware audit, broader interpreter/dependency/fork matrix and manager testing still open. B01 core regression CI next.
