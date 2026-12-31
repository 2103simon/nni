# WP03 — HPO algorithm compatibility

[Roadmap](../ROADMAP.md) · [Agent instructions](../AGENTS.md)

**Status:** VERIFIED — defined core scope; remaining obligations separately tracked | **Initialized:** 2026-12-02 | **Dependencies:** WP02

## Current scope disposition — 2026-12-31

Prioritized native algorithm behavioral/numerical tests verified across five interpreters; full optional-backend and convergence claims remain outside scope.

PRs #26–#30 merged at core closeout `35ff9f0b2c94458992df1f0979b4faee0c3554d6`. See [approved support](SUPPORT.md), [PR #30 acceptance](https://github.com/2103simon/nni/pull/30) and [release readiness](RELEASE-READINESS.md). Historical task checklists remain evidence; unchecked broader items are not claimed complete.

## Objective and scope

Preserve search-space semantics and tuner behavior; prioritize self-contained algorithms before optional legacy backends. Do not remove unsupported algorithms without review.

## Initial findings

- STATIC F03-01: [builtin_algorithms.yml](../nni/runtime/default_config/builtin_algorithms.yml) registers native TPE separately from TPE_legacy.
- STATIC F03-02: [tpe_tuner.py](../nni/algorithms/hpo/tpe_tuner.py) uses NumPy/SciPy directly rather than Hyperopt.
- STATIC F03-03: [required_extra.txt](../dependencies/required_extra.txt) lists old Hyperopt, ConfigSpaceNNI, smac4nni, gym and pybnn dependencies.
- HYPOTHESIS F03-04: numerical/scikit-learn API changes and optional backend installation failures may affect algorithms; no tuner has been runtime-certified.

## Deep audit additions

| ID | State | Evidence / mechanism | Proposed regression gate |
| --- | --- | --- | --- |
| F03-05 | STATIC (library-level repro) | [GP util.py:97–109](../nni/algorithms/hpo/gp_tuner/util.py#L97-L109) passes 2-D x0 to scipy.optimize.minimize and subsequently indexes scalar res.fun[0]. | x0 1-D, objective scalar, read res.fun as float; test post-warmup GP acquisition on continuous and discrete spaces, finite bounds and both metric modes. |
| F03-06 | STATIC (library-level repro) | [Metis lib_acquisition_function.py:32–33,102–103,161–162](../nni/algorithms/hpo/metis_tuner/lib_acquisition_function.py#L32-L33) sends 2-D initial guesses in three acquisition functions. | Flatten x0; keep predictor reshapes where needed. Test expected improvement, lowest confidence, lowest mean and constrained/discrete results. |
| F03-07 | STATIC | [BOHB bohb_advisor.py:608–633](../nni/algorithms/hpo/bohb_advisor/bohb_advisor.py#L608-L633) passes q to ConfigSpace hyperparameters, explicitly removed by ConfigSpace 1.x; config_generator.py:76–85,184–193,223–232 uses legacy accessors. | Optional integration; test quantized/log-normal/log-uniform semantics, endpoints, probabilities, PCS file loading. Do not simply remove q. |
| F03-08 | RESOLVED (tested categorical scope) | [TPE tpe_tuner.py:309–326,344–353](../nni/algorithms/hpo/tpe_tuner.py#L309-L326) np.bincount with arrays from np.asarray; empty history produces float dtype unless handled elsewhere. Maintainer reproduced TypeError at line 322 with n_startup_jobs=1, after one completed categorical trial. Sparse conditional categories need tests. | Test empty/sparse conditional histories, categorical values, startup to model transition; preserve numerical behavior. See diagnostic result below; fix not yet implemented. |
| F03-09 | STATIC | [test_builtin_tuners.py:14–26](../test/ut/sdk/test_builtin_tuners.py#L14-L26) eagerly imports DNGO, Hyperopt, NetworkMorphism, other optional tuners. Core-only test collection can fail even when core tuners work. | Dedicated dependency-light core tests; collect optional tests separately, with explicit support/skip status. |

Independent library probe in agent container (CPython 3.13.5, SciPy 1.17.0, NumPy 2.3.5): minimize with np.array([[1.,2.]]) raises ValueError "'x0' must only have one dimension."; a length-one ndarray-valued objective with 1-D x0 returns OptimizeResult.fun of type float. NNI paths and maintainer SciPy 1.18.1 were not run. See [audit report](audit/2026-12-02-static-review.md) for reproduction. [SciPy minimize contract](https://docs.scipy.org/doc/scipy/reference/generated/scipy.optimize.minimize.html); [ConfigSpace migration note](https://automl.github.io/ConfigSpace/latest/).

First-wave tests: Random, GridSearch, Batch, native TPE (seeded sampling + post-warmup), Evolution, RegularizedEvolution, Hyperband and Medianstop; GP/Metis next; optional dependency-backed tuners independently. No blanket support claim or removal.

## HPO utility regression baseline and F03-10

2026-12-02: maintainer CPython 3.14.4 / Typeguard 4.6.0 / NumPy 2.5.5 / SciPy 1.18.1 (previous freeze), pytest 9.2.0: 8 existing tests passed in 2.10s. See WP00 for exact command. One RuntimeWarning from gridsearch_tuner.py:267 during test_dedup_finite.

F03-10 — RESOLVED for tested scope (original reproduced warning, not proven incorrect trial result): test/ut/sdk/test_hpo_dedup.py finite_space includes normal [1,0]. GridSearch _init_grid tests CDF endpoints 0 and 1 via _less and _cdf_inverse. erfinv(+/-1) is infinite; zero sigma times infinity yields NaN. Candidate: in _cdf_inverse, return spec.mu immediately for normal_distributed with sigma == 0 (including log-transformed normal before deformatting). No source patch yet; test positive sigma endpoints, degenerate normal/lognormal and quantized cases, finite exhaustion and warnings-as-errors in targeted test. Also reproduced in reference Python 3.11.15 with NumPy 2.4.6 and SciPy 1.17.1 (PR #1 regression run, 14 passed with the same warning); not specific to Python 3.14. Preserve numerical semantics.

Local candidate scan found np.ptp in networkmorphism layer_transformer.py:214; public np.ptp is distinct from removed ndarray.ptp, no fix. Metis multiprocessing.dummy.Pool uses threads. No removed NumPy aliases returned by this regex; not exhaustive.

### F03-10 candidate fix — topic fix/gridsearch-zero-variance

Add a zero-sigma guard to gridsearch_tuner._cdf_inverse: for a normal-distributed formatted parameter with sigma == 0, return spec.mu before evaluating erfinv. Leave positive-sigma and uniform paths unchanged. Do not apply log/quantization inside the inverse CDF; existing deformatting handles those. Upstream microsoft/nni still has the unguarded function in the inspected source; no upstream patch reused.

New test/ut/sdk/test_gridsearch_tuner.py has nine cases: four degenerate normal/lognormal/quantized variants (endpoint and interior values, public tuner result and finite exhaustion), four positive-variance inverse-CDF variants (infinite endpoints and finite quartiles), and one mixed finite grid (six distinct combinations, constant dimensions, exhaustion). Numerical RuntimeWarnings are errors in the new test module. Existing test_dedup_finite must also pass with RuntimeWarnings treated as errors. No dependencies, public API, other tuners or warning filters in production changed.

Acceptance: new nine cases and previous 20 selected regression cases pass on existing Python 3.14.4 and 3.11.15 environments; run with -W error::RuntimeWarning so the reproduced warning cannot pass unnoticed. TestConfig collection warning is unrelated and may remain. 2026-12-02: maintainer reports 29 passed, 1 warning on both existing 3.11 and 3.14 environments, after being instructed to run the full eight-file suite with -W error::RuntimeWarning. Candidate regression gate passed as reported; actual command, warning text, timings, exit codes and local HEAD not repeated. The expected residual warning is TestConfig collection (not independently confirmed). No numerical warning failure reported. Retain F03-10 REPRODUCED with validated candidate until review/merge. Full native tuner suite and end-to-end trials remain separate.

### F03-10 integration (2026-12-02)

Maintainer merged [PR #3](https://github.com/2103simon/nni/pull/3); verified merge 74ec5a102ca68d39f3b4204c8e106e7bfc219809. The reported 29 passing tests on each interpreter cover zero-variance inverse CDF and finite grids; no wider tuner support claim. Full native tuner and end-to-end gates remain open.

### Native HPO regression suite — topic test/native-hpo-regressions

WP03-02/03, F03-09: add dependency-light test/ut/sdk/test_native_hpo_tuners.py with 12 cases: seeded Random and mixed domain/serialization checks; Random and GridSearch finite nested enumeration/exhaustion; continuous GridSearch subdivision; Batch enumeration and completed-trial import; native TPE minimization/maximization with real model functions wrapped to prove post-startup execution, fixed seed, scalar/dict feedback; conditional import and active-only history; best/worst/mean constant liar concurrent feedback and failed-trial cleanup. No optimizer convergence guarantee, production changes, dependencies, skips or suppression of RuntimeWarnings. Existing broad optional-backend test file retained unchanged. Batch dictionaries follow documented supported behavior; generic validation currently logs a false-positive error for non-nested dict choices (not a test failure or corrected in this PR).

Acceptance: 12 new tests plus prior 29 pass on 3.11.15 and 3.14.4 using -W error::RuntimeWarning. 2026-12-02: maintainer reports all 41 tests passed on both Python 3.11 and 3.14, one warning each, following requested warnings-as-errors command. Exact commands, warning text, timings, exit codes and local HEAD not repeated. Main suite passed as reported. Maintainer merged PR #4; GitHub confirms merge aea7d4ddd82eb4ca4b609ae465f33c42c9407d37 (2026-12-02). F03-09 resolved for the four tested native tuners; broader coverage remains open. Other native algorithms, statistical quality, process lifecycle and end-to-end trials remain separate. Upstream broad test_builtin_tuners.py already includes basic Random/Grid/TPE tests but eagerly imports optional backends; do not remove it.

F03-08 diagnostic follow-up: in agent CPython 3.13.5 / NumPy 2.3.5, np.bincount(np.asarray([]), np.ones(0), 3) reproduced TypeError: Cannot cast array data from dtype('float64') to dtype('int64') according to the rule 'safe'. NNI split_history returns np.asarray(above) without dtype; for n_startup_jobs=1, first completed categorical trial may leave above empty (n_below=1). Initial evidence was library-level only; the maintainer subsequently ran the following independent NNI diagnostic:

```bash
PYTHONPATH=../.. poetry run python - <<'PY'
from nni.algorithms.hpo.tpe_tuner import TpeTuner

tuner = TpeTuner(seed=123, tpe_args={'n_startup_jobs': 1, 'constant_liar_type': None})
tuner.update_search_space({'x': {'_type': 'choice', '_value': ['a', 'b', 'c']}})
params = tuner.generate_parameters(0)
tuner.receive_trial_result(0, params, 1.0)
tuner.trial_end(0, True)
print(tuner.generate_parameters(1))
PY
```

Maintainer result (2026-12-02): first parameters {'x': 'a'}; second generate_parameters call fails through suggest -> suggest_parameter -> suggest_categorical at tpe_tuner.py:322, counts = np.bincount(above, weights, size). TypeError: Cannot cast array data from dtype('float64') to dtype('int64') according to the rule 'safe'. Exact interpreter, NumPy version, HEAD and numeric exit code for this standalone invocation not supplied. F03-08 is now REPRODUCED in NNI; do not infer reproduction on both interpreters. This probe is separate from the 41 passing cases, not a skipped or xfailed regression.

Candidate separate fix: give categorical split_history arrays explicit np.intp dtype, leaving continuous history dtype/value behavior unchanged (e.g. optional dtype argument defaulting to None, passed by suggest_categorical only). Preserve prior smoothing, ordering, weights and deduplication. Regression: exact public one-record reproduction with choice and randint; valid parameter and distinct finite suggestions; cover empty good/bad partitions with positive prior weight and ensure fractional numerical history remains intact. Test both 3.11 and 3.14 with RuntimeWarnings as errors. No production patch in PR #4. Zero-sigma density and other advanced argument boundaries remain separate.

### F03-08 candidate fix — topic fix/tpe-categorical-history

Add optional dtype=None to split_history and pass np.intp only from suggest_categorical. Both categorical partitions now use platform-native integer indices even when empty. Continuous history keeps default dtype inference and fractional values. No changes to prior smoothing, ranking, weights, RNG, search-space formatting, deduplication, public tuner API or dependencies. Upstream microsoft/nni still uses untyped split_history in inspected code; no upstream patch reused.

Six new cases in test/ut/sdk/test_tpe_categorical_history.py: public one-record transition for choice and randint (all finite values once, then NoMoreTrialError); empty history, empty bad group and empty good group with positive prior weight (dtype, partition contents and real categorical sampling); unchanged continuous fractional history and loss ordering. RuntimeWarnings are errors. The public choice case includes the exact reported startup/seed/category scenario. Empty partitions at gamma=0 are an internal numerical boundary test, not a new documented public argument policy.

Acceptance: six new cases plus prior 41 pass on Python 3.11 and 3.14 with -W error::RuntimeWarning. Repeat the previously failing standalone diagnostic if useful; the new public choice case subsumes it. 2026-12-02: maintainer reports 47 passed, 1 warning on each of the existing Python 3.11 and 3.14 environments, following the requested regression run. All six new cases and previous 41 passed as reported. Exact command, warning text, timings, numeric exit codes and local HEAD not repeated. The expected residual warning is TestConfig collection (not independently confirmed). F03-08 candidate validated for tested scope; retain REPRODUCED until review and integration. Zero prior weight, zero-sigma TPE density and other advanced argument boundaries remain separate; no new support claim.

### F03-08 integration (2026-12-02)

Maintainer merged [PR #5](https://github.com/2103simon/nni/pull/5); verified merge c0bc7d95aa669b56c20faa9b81cac4c6134f7288. All 47 focused cases passed on each existing interpreter as reported. F03-08 resolved in tested scope; zero-prior/zero-sigma and other advanced numerical cases, GP/Metis, other tuners and end-to-end gates remain open.

## Checklist

- [ ] WP03-01: Audit `nni/common/hpo_utils/`, `nni/mutable/`, parameter expressions, deduplication and formatting for numeric/API changes. Acceptance: search-space validation, nested/conditional spaces, discrete and continuous distributions and metric modes tested.
- [ ] WP03-02: Verify Random, GridSearch and Batch (domain validity, coverage where finite, exhaustion and seeded behavior).
- [ ] WP03-03: Verify native TPE and Evolution/RegularizedEvolution (valid samples, warm-up, fixed-seed tests, numerical stability, maximize/minimize).
- [ ] WP03-04: Verify Hyperband and Medianstop; test budgets, intermediate metrics and early stopping.
- [ ] WP03-05: Investigate GP, Metis and PBT individually; record numerical dependencies and acceptance tests.
- [ ] WP03-06: Inventory BOHB, SMAC, Anneal/TPE_legacy, DNGO, PPO, Curvefitting and NetworkMorphism dependency/behavior limitations; transfer optional modernization to WP06 as appropriate.
- [ ] WP03-07: Document per-tuner support matrix, tests and unavailable dependencies. Preserve registry names and configuration behavior unless approved.

Existing tests: `test/ut/sdk/test_builtin_tuners.py`, `test_hpo_dedup.py`, `test_hpo_formatting.py`, `test_hpo_validation.py`, `test_evolution_tuner.py`, `test_hyperopt_tuner.py`, `test_assessor.py`.

## Exit criteria

Prioritized algorithms pass regression and end-to-end tests on target environments; results are valid and consistent with semantics, not just imports. Optional limitations are explicit.

## Evidence and decisions log

| Date | Task / finding | Environment, command, result, or decision | Reference |
| --- | --- | --- | --- |
| 2026-12-02 | Bootstrap | Static review only; no build or runtime tests performed | [Roadmap](../ROADMAP.md) |

Add dated entries with commit/PR, CI run, actual interpreter/platform/dependency versions, sanitized failure/output and unresolved risks. Update status and checklist only when acceptance criteria are met.

## Handoff

Next action: PR #5 merged. Primary focus shifts to [Phase 2 build plan](build/README.md); GP/Metis acquisition reproduction and wider tuner validation remain open. BOHB and optional extras remain separately tracked.

## 2026-12-31 — consolidated numerical compatibility candidate

PR #28 accepted local installed Random/TPE and lifecycle on both interpreters. Address known F03-05/F03-06 with SciPy 1-D initial points and scalar GP objective/result; preserve prediction matrix shape, acquisition functions and existing selection logic. GP randint sampling now scalar and exclusive upper bound enforced in acquisition. Add real post-warmup sklearn/SciPy GP tests (both modes, three utilities), six Metis acquisition/constraint controls, Evolution and NAS-specific RegularizedEvolution behavior, Medianstop and Hyperband bracket tests. No optional dependencies, no optimizer-convergence guarantee, no full Metis/PBT/NAS or Hyperband manager-level support claim. Retain all original native and installed tests. Remaining optional backend inventory/qualification stays separate. Exact-head CI required.


2026-12-31: PR #29 accepted exact head 5f4f69bb6a83e1cda4f4b512543540e06ac41f7c. [Core CI](https://github.com/2103simon/nni/actions/runs/52965752617) 321 passed each on 3.11/3.14, 20 new numerical cases each, RuntimeWarnings errors; [manager](https://github.com/2103simon/nni/actions/runs/52965752599) and [live API](https://github.com/2103simon/nni/actions/runs/52965752694) pass. GP post-warmup, Metis acquisition, Evolution, architecture-space RegularizedEvolution, Medianstop and Hyperband bracket behavior accepted in focused scope. No full optional algorithm or deployment claim. Merge pending.
