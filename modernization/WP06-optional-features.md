# WP06 — Optional integrations and deferred features

[Roadmap](../ROADMAP.md) · [Agent instructions](../AGENTS.md)

**Status:** DEFERRED | **Initialized:** 2026-12-02 | **Dependencies:** Core milestone; maintainer approval

## Objective and scope

Track features outside the first core HPO milestone without deleting them or implying they work. Revisit based on maintainer priority, dependencies and test evidence.

## Initial inventory

| Area | Potential concern | Status |
| --- | --- | --- |
| Legacy HPO extras | Hyperopt 0.1.2, ConfigSpaceNNI/smac4nni, gym, pybnn | DEFERRED |
| NAS | PyTorch internals, tracing, old framework pins | DEFERRED |
| Compression | Framework APIs, optional ONNX ecosystem | DEFERRED |
| Remote/distributed services | SSH, Kubernetes, cloud SDKs, storage, environment differences | DEFERRED |
| GPU | Driver/toolkit/framework and NVML availability | DEFERRED |
| Feature engineering | Legacy scientific and ML dependencies | DEFERRED |
| Jupyter/docs/examples | Old JupyterLab and example framework versions | DEFERRED |

These are investigation areas, not confirmed failures. Relevant starting paths: `nni/nas/`, `nni/compression/`, `nni/feature_engineering/`, `nni/experiment/config/training_services/`, `ts/nni_manager/`, `dependencies/recommended*.txt`, `examples/`.

## Deep audit additions

- STATIC F06-01: [concrete_tracer.py:21,207–233,906](../nni/common/concrete_trace_utils/concrete_tracer.py#L207-L233) directly depends on torch._C._VariableFunctions, _nn, _TensorBase and _FunctionBase; [graph_utils.py:64,92](../nni/common/graph_utils.py#L64-L92) uses torch._C._jit_pass_inline. These are framework-internal dependencies, not proven failures. Separate PyTorch compatibility matrix and tracing/graph semantic tests required.
- STATIC F06-02: [PPO policy.py:45–46](../nni/algorithms/hpo/ppo_tuner/policy.py#L45-L46) uses tf.layers.flatten via tensorflow.compat.v1; gym + legacy TensorFlow/Keras are separate compatibility risks. Audit framework requirements and test on supported combination before changing implementation. DNGO imports torch/pybnn; NetworkMorphism imports torch/keras; legacy SMAC depends on old facade modules. Do not install all extras merely to run core tests.
- Historical issue [#5501](https://github.com/microsoft/nni/issues/5501) reports installation problems for ConfigSpaceNNI/SMAC extra. Investigate actual modern wheel/source viability rather than assume this old report reproduces.

See [audit report](audit/2026-12-02-static-review.md). Deferred feature status unchanged.

- STATIC F06-03: local scan found examples/nas/legacy/textnas/retrain.py:15,36,196–221 importing distutils.util.strtobool and legacy TensorFlow tf.layers/tf.contrib in examples/trials/ga_squad, weight_sharing/ga_squad and mnist-nested-search-space. Preserve legacy examples; document supported versions or migrate independently. PPO util.py:102 also uses tf.layers.flatten. Additional private torch._C calls/annotations in NAS graph converter/op_def, compression and test paths extend F06-01; not all matches are runtime calls.

## Checklist

- [ ] WP06-01: Inventory optional dependencies, feature owners and tests; ensure optional imports do not prevent core HPO startup.
- [ ] WP06-02: Prioritize legacy tuners from WP03 with maintainer; evaluate compatible backends, migration paths and licenses before replacement.
- [ ] WP06-03: Validate modern ML-framework user trials and GPU scheduling separately; distinguish framework wheel availability from NNI compatibility.
- [ ] WP06-04: Audit NAS and compression separately; create dedicated work packages if approved.
- [ ] WP06-05: Validate remote/distributed services with appropriate controlled infrastructure and no production credentials.
- [ ] WP06-06: Update selected examples and docs; identify unsupported legacy examples transparently.

## Exit criteria

Each promoted feature has explicit scope, support matrix, reproducible tests and approval. Deferred features remain tracked; no blanket claim that all NNI features support the latest Python.

## Evidence and decisions log

| Date | Task / finding | Environment, command, result, or decision | Reference |
| --- | --- | --- | --- |
| 2026-12-02 | Bootstrap | Static review only; no build or runtime tests performed | [Roadmap](../ROADMAP.md) |

Add dated entries with commit/PR, CI run, actual interpreter/platform/dependency versions, sanitized failure/output and unresolved risks. Update status and checklist only when acceptance criteria are met.

## Handoff

Next action: revisit after core milestone or if an optional import blocks core.
