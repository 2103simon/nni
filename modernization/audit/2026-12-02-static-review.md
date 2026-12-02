# Static compatibility audit — pass 1 (2026-12-02)

[Roadmap](../../ROADMAP.md) · [WP00](../WP00-audit.md) · [AGENTS](../../AGENTS.md)

## Executive conclusion

Core HPO modernization is feasible. First target probe on maintainer Linux x86_64 / CPython 3.14.4 installed 33 core dependencies; changing only typeguard 4.1.2 to 4.6.0 made source import succeed. The largest remaining first-milestone risks are packaging, native Node assets, CLI metadata and runtime communication. The Bayesian GP/Metis algorithms have specific numerical API mismatches; optional BOHB/SMAC/PPO/NAS/compression need separate verification. No redesign or deletion recommended.

## Scope, method and limitations

- Pinned source: 767ed7f22e1e588ce76cbbecb6c6a4a76a309805; integration documentation changes only before this audit. Git tree enumeration complete (2,597 entries, 897 Python files); no tree truncation.
- Direct selected file inspection via GitHub connector, including core configuration, launchers, channels, CLI, HPO algorithms, tracing, setup, requirements, original test harness and both npm lockfiles; examined matching source lines and relevant surrounding functions. Checked official upstream API documentation and selected Microsoft issues/requirement history.
- Agent container cannot resolve github.com (git ls-remote failed DNS); bulk connector fetch hit call limits; code search returned zero even for known distutils imports. Thus this is a substantial targeted static pass, not an exhaustive 897-file content scan. Do not infer absence from connector search. Full local candidate scan and manual review below remain open.
- No NNI code, wheel, manager or UI run in agent container. One independent SciPy API probe was executed there (different environment). Maintainer config tests subsequently passed 5/5; see WP00 for evidence. Exact maintainer source HEAD and platform metadata remain pending.
- Status STATIC means direct source evidence (plus upstream removal/contract where cited); HYPOTHESIS means risk requiring runtime evidence; REPRODUCED reserved for actual NNI failure in recorded environment. Library-only reproductions are labeled separately. No WP task is checked merely for source inspection.

## 1. Prioritized register

| ID | Work package | State | Priority / summary |
| --- | --- | --- | --- |
| F02-07 | WP01/WP02 | REPRODUCED | P0 typeguard upper bound; import passes candidate override |
| F01-07 | WP01 | STATIC | P0 pkg_resources removal affects CLI and trial tools |
| F01-01/02/08 | WP01 | STATIC | P0 obsolete build tooling, distutils, setup command hooks |
| F04-05/07 | WP04 | STATIC | P0 native node-gyp incompatibility, asset build/staging |
| F01-09 | WP01 | STATIC | P0 release wheel platform tag correctness |
| F02-08 | WP02 | STATIC | P1 legacy websocket loop APIs, affects applicable training services |
| F02-01/09/11 | WP02 | HYPOTHESIS (F02-01 static source) | P1 config type checking, connection cleanup, optional version reporting |
| F03-05/06 | WP03 | STATIC + library probe | P1 GP/Metis minimizer shape and scalar |
| F03-08 | WP03 | HYPOTHESIS | P1 TPE sparse categorical history |
| F03-09/F05-04 | WP03/WP05 | STATIC | P1 test collection and test harness separation |
| F04-06/08 | WP04 | STATIC | P1 EOL native Sass and Node runtime |
| F03-07 | WP03/WP06 | STATIC | P2 ConfigSpace quantization removed |
| F02-10 | WP02 | STATIC | P2 process groups and threaded preexec_fn audit |
| F05-05 | WP05 | STATIC | P0 for release safety: legacy upstream publish jobs |
| F06-01/02 | WP06 | STATIC | P2 private framework APIs and legacy optional tuners |

P0 blocks the first supported distribution or safe release; P1 core behavior/test risk; P2 optional or later unless evidence changes priority. See linked work packages for action ownership.

## 2. Packaging and import chain

- [dependencies/setup.txt:1-3](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/dependencies/setup.txt#L1-L3): pip <23, setuptools <63, wheel <0.38. [setup.py:57-68](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/setup.py#L57-L68): imports distutils before setuptools and setup_ts. Python 3.12 removed stdlib distutils; setuptools vendors compatibility but old pin predates target interpreters. [setup.py:112-144](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/setup.py#L112-L144) declares python>=3.7, setup_requires=requests, entry point nnictl, dynamic package_data/custom commands. [setup.py:179-190](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/setup.py#L179-L190) discovers nni_node assets at setup evaluation. [setup.py:227-263](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/setup.py#L227-L263) requires NNI_RELEASE for Build and uses old Develop hooks.
- Candidate design: retain setuptools initially, introduce explicit PEP 517 build-system requirements and a deliberate Node asset staging phase; choose supported editable build or documented dev workflow. Metadata generation must not silently omit assets. Do not use Poetry as root build backend solely because local virtual environments use Poetry.
- [nni/tools/nnictl/nnictl.py:192-199](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/tools/nnictl/nnictl.py#L192-L199), [nni/tools/trial_tool/trial_keeper.py:136-142](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/tools/trial_tool/trial_keeper.py#L136-L142), [nni/tools/trial_tool/trial_runner.py:103-109](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/tools/trial_tool/trial_runner.py#L103-L109): pkg_resources direct imports at lines 7,16,14; use installed NNI distribution metadata. Setuptools 82 removed pkg_resources. Replace with importlib.metadata.version and PackageNotFoundError preserving CLI message and trial exit behavior (not a universal fallback to dev version).
- [test/vso_tools/_common.py:8-21](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/test/vso_tools/_common.py#L8-L21) hardcodes old platform tags even though binary Node/native addons are packaged. Linux manylinux1 implies a much older glibc baseline than official modern Node; assess actual binary requirements, auditwheel and tags. Separate Linux x86_64, ARM, macOS and Windows builds.
- [dependencies/required.txt:1-24](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/dependencies/required.txt#L1-L24): original requirements resolve on 3.14.4, but unbounded NumPy/SciPy/pandas/sklearn/websockets and old typeguard/filelock caps need behavioral tests. Do not mechanically cap NumPy <2 (modern CPython wheel availability may rule it out). Historical typeguard cap first seen in checked 767ed7f file after 0322e59 (no upper bound); no evidence proving why it was added. NNI v2.x Typeguard 3 issue #5452 is historical, not evidence that current version must keep cap. Filelock pin PR #5543 should be reviewed before relaxing.
- Regression: clean install of built wheel, inspect package data (nni_node binary, JS/static files, configs, entrypoint), pip check, import/CLI outside checkout, verify version metadata and supported platform tags.

References: [Python 3.12 changes](https://docs.python.org/3.12/whatsnew/3.12.html), [Setuptools pkg_resources](https://setuptools.pypa.io/en/latest/deprecated/pkg_resources.html), [Typeguard changelog](https://typeguard.readthedocs.io/en/stable/versionhistory.html).

## 3. Runtime, typing and communication

- [nni/experiment/config/utils/internal.py:82-105](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/experiment/config/utils/internal.py#L82-L105): fields() resolves type hints using get_type_hints; validate_type() instead uses raw dataclasses.fields. Python 3.14 deferred annotations and modern Typeguard make valid/invalid nested, Optional/Union and forward-reference tests essential. Existing tests test_config_base, test_exp_config and test_search_space are first gate. Preserve exact type validation semantics; typeguard check_type default collection behavior deserves explicit tests (not automatically change to all-items without discussing semantics).
- [nni/common/serializer.py:402-478](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/common/serializer.py#L402-L478): json_tricks encoders/hooks incl. NumPy/pandas, cloudpickle fallback; [nni/common/serializer.py:724-751](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/common/serializer.py#L724-L751) uses inspect.signature; need round-trips of scalars, arrays, nested config, traceable objects and custom functions. Do not promise cross-interpreter cloudpickle compatibility; never unpickle untrusted data.
- [nni/tools/trial_tool/web_channel.py:25-55](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/tools/trial_tool/web_channel.py#L25-L55): legacy connect() constructed before event loop, get_event_loop implicit, separate send loop, close not awaited. Python 3.14 raises without current loop; modern websockets construction may fail earlier. [nni/tools/trial_tool/base_channel.py:38-64](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/tools/trial_tool/base_channel.py#L38-L64) starts workers before open and doesn't join them at close. Use one owned loop or existing synchronous adapter after proving applicable service behavior. This is separate from main tuner channel.
- [nni/runtime/command_channel/websocket/connection.py:52-79](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/runtime/command_channel/websocket/connection.py#L52-L79), [nni/runtime/command_channel/websocket/connection.py:118-143](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/runtime/command_channel/websocket/connection.py#L118-L143): current tuner channel explicitly creates loop and uses run_coroutine_threadsafe, so no direct implicit-loop problem found here. Refcount increments before connection succeeds, loop stop without join/close; test failure, retry, repeated connect/disconnect and concurrent cleanup. Do not rewrite healthy code. Verify websockets new asyncio semantics and local proxy behavior.
- [nni/experiment/launcher.py:157-182](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/experiment/launcher.py#L157-L182) uses sys.executable in manager args and POSIX preexec_fn=os.setpgrp; [nni/tools/trial_tool/trial_keeper.py:93-99](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/tools/trial_tool/trial_keeper.py#L93-L99) uses preexec_fn=os.setsid. Consider process_group/start_new_session only with lifecycle tests. Python 3.14 changes default multiprocessing on POSIX to forkserver (macOS already spawn); test serialization and subprocess spawn explicitly, not globally force fork.
- [nni/common/version.py:24-64](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/common/version.py#L24-L64) imports optional frameworks for version reporting, called from [nni/runtime/tuner_command_channel/channel.py:129-130](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/runtime/tuner_command_channel/channel.py#L129-L130); test absent/broken optional frameworks, consider metadata-only lookup with exact handshake preserved. [nni/runtime/config.py:11-35](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/runtime/config.py#L11-L35) respects NNI_CONFIG_DIR; use temp config directories in tests to avoid altering real experiment config.

References: [Python 3.14 changes](https://docs.python.org/3.14/whatsnew/3.14.html), [websockets upgrade guide](https://websockets.readthedocs.io/en/latest/howto/upgrade.html), [Python subprocess documentation](https://docs.python.org/3/library/subprocess.html).

## 4. HPO numerical and optional algorithm analysis

| Algorithm | Source assessment | Required evidence |
| --- | --- | --- |
| Random / GridSearch / Batch | Native implementations; Random default_rng, GridSearch scipy.special.erfinv. No specific removed numerical aliases found in selected checks. | Domain/exhaustion/seed behavior, nested spaces, metrics |
| Native TPE | NumPy/SciPy erf, no Hyperopt dependency. tpe_tuner.py:309–353 splits history into arrays, bincount for categories. Empty history dtype risk, no demonstrated NNI failure. | Startup to model-based phase, conditional categories with sparse history, quantized/log distributions, min/max |
| Evolution / RegularizedEvolution | Selected source checks found no obvious removed APIs. | Reproduction, population mutation, finite space, seed/metric modes |
| Hyperband / Medianstop | Native schedule/assessor; no obvious removed API from selected checks. | Intermediate metrics, budget, cancellation |
| GP | util.py:97–109 2-D x0 and indexes scalar OptimizeResult.fun. | Direct acquisition test after warm-up |
| Metis | lib_acquisition_function.py:32–33,102–103,161–162 2-D x0 across 3 functions. | Expected improvement, lowest confidence/mean, discrete constraints |
| PBT | No obvious removed API in selected source; checkpoint/trial lifecycle risk. | Checkpoint restore and concurrent trials |
| BOHB | ConfigSpace q removed; legacy accessors. | Quantization semantics and modern backend |
| Anneal/TPE_legacy | Hyperopt 0.1.2 pin; hyperopt_tuner.py:426–429 uses legacy RNG. | Optional extra compatibility, no change to native TPE |
| SMAC | smac_tuner.py:14–18 imports old smac facade modules; separate ConfigSpaceNNI fork and smac4nni. | Verify backend installation; migration plan if needed |
| DNGO | dngo_tuner.py:8–10 imports torch and pybnn. | Optional backend and numerical tests |
| PPO | policy.py:45–46 tf.layers.flatten, tensorflow.compat.v1; gym. | Framework-specific matrix |
| NetworkMorphism | graph.py imports torch and keras; separate architecture mutation dependency. | Optional framework testing |
| Curvefitting | SciPy optimization; inspect numerical behavior and resource use. | Fit/assessor tests |

File evidence: [nni/algorithms/hpo/gp_tuner/util.py:95-109](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/algorithms/hpo/gp_tuner/util.py#L95-L109); [nni/algorithms/hpo/metis_tuner/lib_acquisition_function.py:31-49](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/algorithms/hpo/metis_tuner/lib_acquisition_function.py#L31-L49), [nni/algorithms/hpo/metis_tuner/lib_acquisition_function.py:101-119](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/algorithms/hpo/metis_tuner/lib_acquisition_function.py#L101-L119), [nni/algorithms/hpo/metis_tuner/lib_acquisition_function.py:160-175](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/algorithms/hpo/metis_tuner/lib_acquisition_function.py#L160-L175); [nni/algorithms/hpo/bohb_advisor/bohb_advisor.py:598-633](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/algorithms/hpo/bohb_advisor/bohb_advisor.py#L598-L633); [nni/algorithms/hpo/tpe_tuner.py:309-353](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/nni/algorithms/hpo/tpe_tuner.py#L309-L353).

Independent executed library probe (agent container: Python 3.13.5 / SciPy 1.17.0 / NumPy 2.3.5; NOT NNI or maintainer environment):

```python
import numpy as np
from scipy.optimize import minimize
try:
    minimize(lambda x: (x*x).sum(), np.array([[1., 2.]]))
except Exception as exc:
    print(type(exc).__name__, str(exc))
result = minimize(lambda x: np.array([(x*x).sum()]), np.array([1., 2.]))
print(type(result.fun).__name__, result.fun)
```

Actual output: ValueError 'x0' must only have one dimension. ; OptimizeResult.fun type float (value approximately 5.68e-16). Candidate: flatten only optimizer input, keep 2-D predictor input, return scalar objective and compare scalar result. Avoid indexing res.fun[0]. Reproduce using actual GP/Metis paths on target SciPy before changing code.

BOHB: ConfigSpace explicitly removed q. Do not drop quantization or simply round every value without proving distribution semantics, especially qloguniform and qnormal. Legacy normal parameter indexing also warrants a test against NNI search-space contract. Investigate supported ConfigSpace APIs (ordinal/discrete distribution where appropriate), statsmodels and PCS reading.

NumPy audit: reviewed selected HPO implementations, mutable, parameter expressions and search-space helpers; no confirmed removed NumPy alias in that subset. Full grep needed. Test NumPy scalar JSON conversion, dtype/promotion changes, integer bounds, NaNs, numerical stability and probability normalization. Private scipy.stats._distn_infrastructure imported under TYPE_CHECKING in mutable.py:26, not itself a runtime failure.

References: [SciPy minimize](https://docs.scipy.org/doc/scipy/reference/generated/scipy.optimize.minimize.html), [NumPy 2 migration guide](https://numpy.org/doc/2.0/numpy_2_0_migration_guide.html), [ConfigSpace migration](https://automl.github.io/ConfigSpace/latest/).

## 5. Manager and WebUI build

Both checked npm lockfiles lockfileVersion 2. Manager: sqlite3 5.1.6, node-gyp 9.3.0, npm nested node-gyp 9.3.1, sqlite3 nested optional node-gyp 8.4.1, TypeScript 4.8.4. UI: optional node-sass 8.0.0, nested node-gyp 8.4.1, sass-loader 13.2.0, webpack 5.76.1, TypeScript 4.9.5. Exact entries are in [ts/nni_manager/package-lock.json](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/ts/nni_manager/package-lock.json) and [ts/webui/package-lock.json](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/ts/webui/package-lock.json). The locked native build chain is incompatible with Python >=3.12 if source compilation needs those node-gyp versions; prebuilt artifacts may bypass compilation. No actual npm build attempted.

- [setup_ts.py:27-85](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/setup_ts.py#L27-L85): pinned Node 18.15.0, glibc detection via private pip internals, old fallback downloads; Node 18 EOL. Official release page lists 22,24,26 LTS at audit date. Evaluate supported Node 24 first (not a final decision), compare 26 and actual native dependency support.
- [setup_ts.py:90-108](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/setup_ts.py#L90-L108), [setup_ts.py:190-201](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/setup_ts.py#L190-L201), [setup_ts.py:300-310](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/setup_ts.py#L300-L310): GLOBAL_TOOLCHAIN uses global npm but always copies bundled Node, and can skip downloading it in dev. This can fail fresh checkout or mismatch npm/native ABI. Fix toolchain identity, explicit path and version checks.
- [setup_ts.py:153-168](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/setup_ts.py#L153-L168): requests download, tarball extraction, no explicit checksum check. Use official verified checksums, timeouts, safe extraction, platform mapping. Python 3.14 tarfile defaults to safer data filter; verify official Node archive extraction rather than disable it.
- [setup_ts.py:206-220](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/setup_ts.py#L206-L220), [setup_ts.py:254-291](https://github.com/2103simon/nni/blob/767ed7f22e1e588ce76cbbecb6c6a4a76a309805/setup_ts.py#L254-L291): npm install rather than locked npm ci; release staging copies package-lock.json as package-lock.lock then installs production deps. Use correct lockfile name and deterministic production asset staging; verify no lockfile churn in clean build. Ensure native addon loads using bundled runtime.
- UI uses React 17, Fluent UI 8, D3/ECharts. Keep UI framework versions and layout initially, change only dependencies required to build safely. Node Sass EOL; verify whether optional peer is used, choose Dart Sass if needed and check CSS/screenshots.

References: [Node releases](https://nodejs.org/en/about/previous-releases), [node-gyp Python requirements](https://github.com/nodejs/node-gyp#installation), [Node Sass EOL](https://sass-lang.com/blog/node-sass-is-end-of-life/).

## 6. Tests and CI

- Config tests selected after reading source: test/ut/experiment/test_config_base.py, test_exp_config.py, test_search_space.py. Existing pytest.ini adds coverage plugin flags; override addopts for focused diagnostic without coverage. Subsequent maintainer result: 5 passed, 1 helper-class collection warning in 0.74s; see WP00.
- Next dependency-light HPO tests: test/ut/sdk/test_hpo_formatting.py, test_hpo_dedup.py, test_hpo_validation.py. test_builtin_tuners.py imports optional DNGO/Hyperopt/NetworkMorphism etc. at collection, so do not equate missing extra with core HPO regression. Add small native tuner-only tests before broad suite.
- test_ws_channel.py launches Python helper; helper/websocket_server.py imports aioconsole and uses websockets.serve; blocking stdout/read and dependent test order risk. Use bounded timeouts, fixture ownership and no orphan processes; test failure paths. Serializer suite includes multiprocessing and optional framework cases, separate tests before installing large ML stack.
- Legacy Azure pipelines pin Python 3.7/3.9, Node 18, old build tools; GitHub workflow translation only. Propose staged GitHub Actions (not enabled yet): source tests and library matrix, manager artifact once per OS/arch, clean wheel installs + end-to-end Random/TPE, optional extras separate; Linux first, Windows/macOS next.
- Legacy release.yml deploys to upstream PyPI/TestPyPI/Docker. Do not execute publishing tasks, copy credentials, or publish under original name without explicit decision.

## 7. Upstream and dependency research

| Source | Relevance / limitation |
| --- | --- |
| [NNI #5452](https://github.com/microsoft/nni/issues/5452) | Typeguard 3 broke NNI 2.10/Python 3.7; maintainer said fixed in v3.0. Historical context only. |
| [NNI #5543](https://github.com/microsoft/nni/pull/5543) | Filelock pin provenance lead. Reason and modern test not yet verified. |
| [NNI #709](https://github.com/microsoft/nni/issues/709) | Old dev install cannot discover distribution version. Preserve distinction between source and installed package. |
| [NNI #5501](https://github.com/microsoft/nni/issues/5501) | Historical ConfigSpaceNNI/SMAC install failure. |
| [NNI #5747](https://github.com/microsoft/nni/issues/5747), [#5690](https://github.com/microsoft/nni/issues/5690) | Historical WebSocket retry/keepalive issues; not necessarily same cause. |
| [Python official source releases](https://www.python.org/downloads/source/) | 3.15.2 latest stable listed, 3.14.10 latest 3.14 at audit date; 3.14.4 baseline retained. |

Connector search found no relevant Python 3.13 issue or x0 dimension result; not evidence none exist. Fork-list endpoint rejected; maintained fork comparison not complete. WP00-05 remains open. Do not copy code before reviewing license and relevant patches. Actual wheel availability established only for maintainer's original 3.14.4 core snapshot, not extras or other interpreters.

## 8. Complete the full local candidate scan

The following read-only scan operates on the pinned tracked source, not local working changes. It does not import NNI, install anything or modify tracked files. From repository root (create ignored diagnostic directory first):

```bash
mkdir -p modernization/environment/diagnostics
git rev-parse HEAD
git grep -n -I -E 'distutils|pkg_resources|pkgutil\.(ImpImporter|ImpLoader)|(^|[[:space:]])(import|from)[[:space:]]+imp([[:space:].]|$)|inspect\.(getargspec|formatargspec|getcallargs)|ast\.(Str|Num|Bytes|NameConstant|Ellipsis)|visit_(Str|Num|Bytes|NameConstant|Ellipsis)|collections\.(Mapping|MutableMapping|Iterable|Sequence|Callable)|asyncio\.(get_event_loop|get_event_loop_policy|set_event_loop_policy|get_child_watcher|set_child_watcher)|multiprocessing|preexec_fn|__annotations__|get_type_hints|typing\._|np\.(float|int|bool|complex|object|str|float_|complex_|NaN|Inf|NINF|PINF|infty|mat|asscalar|find_common_type|cast|sctypes|string_|unicode_|product|cumproduct|round_|trapz|in1d|row_stack|asfarray|issctype|issubsctype|issubclass_|maximum_sctype)\b|numpy\.(float|int|bool|complex|object|str|float_|complex_|NaN|Inf|mat|asscalar|find_common_type|cast|sctypes|string_|unicode_|product|trapz|asfarray)\b|\.(ptp|newbyteorder|iteritems|as_matrix|isAlive|isSet|setDaemon|getName)\(|scipy\.misc|scipy\.stats\._|torch\._|tf\.(layers|contrib)|from (numpy|scipy|sklearn|collections|ast|inspect|pkgutil) import|yaml\.load|\.extractall\(|os\.path\.commonprefix|datetime\.(utcnow|utcfromtimestamp)|\bminimize\(' 767ed7f22e1e588ce76cbbecb6c6a4a76a309805 -- '*.py' '*.pyi' '*.sh' '*.yml' '*.yaml' 'Dockerfile' > modernization/environment/diagnostics/static-candidates.txt
wc -l modernization/environment/diagnostics/static-candidates.txt
```

git grep exit 0 means matches, 1 means no matches, >1 means error. This broad regex is a triage tool; includes benign matches, misses aliases/dynamic accesses and is not exhaustive proof. Follow with AST/import-aware scanning, manual review of all core runtime/algorithm paths and targeted runtime tests. Consider running Ruff PYI/UP/NPY rules as a separate read-only report (no auto-fix) after approval. Inspect/sanitize diagnostic file before sharing; do not commit raw logs. Record count, actual exit code and source SHA. Add finding IDs for actionable matches in owning WPs; close WP00-04 only after coverage review.

### Follow-up: local scan and runtime probes

2026-12-02: maintainer executed shorter pinned-tree regex scan successfully (exit 0; 163 matching lines, 53 paths). Classified inventory and limitations in [WP00](../WP00-audit.md#full-pinned-tree-candidate-scan-2026-12-02). HPO utility tests passed 8/8, with zero-sigma GridSearch warning F03-10. CLI import reproduced F01-07 missing pkg_resources. These are new runtime observations, not full support certification. Additional candidate findings F02-12/13, F05-06, F06-03 in owning WPs. No raw scan committed.

## 9. Proposed implementation sequence (review before patching)

1. Complete local scan and capture config results; establish reference interpreter and use existing 3.14 diagnostic environment. No extra interpreter installation required today.
2. First PR: narrowly fix Typeguard requirement (conditional support policy or tested range), pkg_resources use, targeted import/config/CLI regression tests. Keep dependency updates separate where practical.
3. Parallel build PR: evaluate PEP 517 packaging, asset staging, supported Node/npm, native SQLite and Sass chain. Build-only CI; wheel correctness.
4. Core runtime PR: verify manager startup, Random and TPE end-to-end mathematical objective, search-space/metrics/status/cleanup, recovery; fix channels only where evidence warrants.
5. HPO follow-ups: GP and Metis localized optimizer fixes; native tuners then optional backends. UI regression checks as part of end-to-end milestones; no visual redesign.
6. Extend verified matrix to 3.11–3.15 and platform coverage; document unsupported combinations, release notes and approval.

## Handoff

Maintainer configuration test results recorded in WP00 (5 passed); no changes to original code/requirements. Proposed sequence is not implementation authorization or support certification. Remaining blockers: alias-aware/manual audit beyond completed local regex scan, exact local HEAD/OS details, historical reference interpreter, dependency/fork matrix, actual manager build and end-to-end runtime tests.
