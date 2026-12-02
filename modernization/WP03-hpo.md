# WP03 — HPO algorithm compatibility

[Roadmap](../ROADMAP.md) · [Agent instructions](../AGENTS.md)

**Status:** OPEN | **Initialized:** 2026-12-02 | **Dependencies:** WP02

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
| F03-08 | HYPOTHESIS | [TPE tpe_tuner.py:309–326,344–353](../nni/algorithms/hpo/tpe_tuner.py#L309-L326) np.bincount with arrays from np.asarray; empty history produces float dtype unless handled elsewhere. Sparse conditional categories need tests. | Test empty/sparse conditional histories, categorical values, startup to model transition; preserve numerical behavior. No confirmed TPE failure. |
| F03-09 | STATIC | [test_builtin_tuners.py:14–26](../test/ut/sdk/test_builtin_tuners.py#L14-L26) eagerly imports DNGO, Hyperopt, NetworkMorphism, other optional tuners. Core-only test collection can fail even when core tuners work. | Dedicated dependency-light core tests; collect optional tests separately, with explicit support/skip status. |

Independent library probe in agent container (CPython 3.13.5, SciPy 1.17.0, NumPy 2.3.5): minimize with np.array([[1.,2.]]) raises ValueError "'x0' must only have one dimension."; a length-one ndarray-valued objective with 1-D x0 returns OptimizeResult.fun of type float. NNI paths and maintainer SciPy 1.18.1 were not run. See [audit report](audit/2026-12-02-static-review.md) for reproduction. [SciPy minimize contract](https://docs.scipy.org/doc/scipy/reference/generated/scipy.optimize.minimize.html); [ConfigSpace migration note](https://automl.github.io/ConfigSpace/latest/).

First-wave tests: Random, GridSearch, Batch, native TPE (seeded sampling + post-warmup), Evolution, RegularizedEvolution, Hyperband and Medianstop; GP/Metis next; optional dependency-backed tuners independently. No blanket support claim or removal.

## HPO utility regression baseline and F03-10

2026-12-02: maintainer CPython 3.14.4 / Typeguard 4.6.0 / NumPy 2.5.5 / SciPy 1.18.1 (previous freeze), pytest 9.2.0: 8 existing tests passed in 2.10s. See WP00 for exact command. One RuntimeWarning from gridsearch_tuner.py:267 during test_dedup_finite.

F03-10 — REPRODUCED warning, not proven incorrect trial result: test/ut/sdk/test_hpo_dedup.py finite_space includes normal [1,0]. GridSearch _init_grid tests CDF endpoints 0 and 1 via _less and _cdf_inverse. erfinv(+/-1) is infinite; zero sigma times infinity yields NaN. Candidate: in _cdf_inverse, return spec.mu immediately for normal_distributed with sigma == 0 (including log-transformed normal before deformatting). No source patch yet; test positive sigma endpoints, degenerate normal/lognormal and quantized cases, finite exhaustion and warnings-as-errors in targeted test. Also reproduced in reference Python 3.11.15 with NumPy 2.4.6 and SciPy 1.17.1 (PR #1 regression run, 14 passed with the same warning); not specific to Python 3.14. Preserve numerical semantics.

Local candidate scan found np.ptp in networkmorphism layer_transformer.py:214; public np.ptp is distinct from removed ndarray.ptp, no fix. Metis multiprocessing.dummy.Pool uses threads. No removed NumPy aliases returned by this regex; not exhaustive.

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

Next action: add direct core tuner tests (Random, GridSearch, Batch, native TPE past startup); separately fix F03-10 with targeted regression and reproduce GP/Metis acquisition with target SciPy. BOHB and optional extras remain separately tracked.
