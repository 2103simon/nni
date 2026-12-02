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

Next action: audit HPO utility and native TPE code against baseline.
