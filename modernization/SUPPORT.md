# Modern NNI — support and release qualification

**Candidate policy, awaiting maintainer approval and full matrix CI.** This is
the proposed first modern Linux local-CPU support boundary, not a released
distribution. Historical upstream documentation and packages do not establish
support for this fork.

| Platform / interpreter | Current evidence before this PR | This PR |
| --- | --- | --- |
| Ubuntu 24.04 x86_64 / CPython 3.11 | Full source and installed local lifecycle | Required full regression and wheel |
| Ubuntu 24.04 x86_64 / CPython 3.12 | Not qualified | Required full regression and wheel |
| Ubuntu 24.04 x86_64 / CPython 3.13 | Not qualified | Required full regression and wheel |
| Ubuntu 24.04 x86_64 / CPython 3.14 | Full source and installed local lifecycle | Required full regression and wheel |
| Ubuntu 24.04 x86_64 / CPython 3.15 | Not qualified; stable Python released 2026-10-09 | Required full regression and wheel |
| Python 3.10 and older, 3.16+, free-threaded or alternative implementations | Not qualified | Outside proposed policy |
| macOS, native Windows, Linux arm64, older Linux distributions | Not qualified | No wheel support claim |
| WSL x86_64 | Historical accepted wheel/HPO and Windows-host browser smoke | No native Windows build claim |

The proposed Requires-Python range is >=3.11,<3.16, replacing the upstream
>=3.7 declaration. This is a material compatibility restriction and requires
maintainer approval before integration. Registry names and optional requirements
remain intact; unsupported optional features are not removed.

## Qualified functionality and limits

- Local CPU GridSearch, Random and native TPE: full installed experiment lifecycle
  including parameter/metric exchange, stop, failure/cancellation, recovery/view.
- Batch: native behavior regression. GP: real post-warmup numerical regression.
  Metis: acquisition functions only. Evolution, RegularizedEvolution (NAS search
  space), Medianstop and Hyperband bracket promotion: focused behavior tests,
  not full manager-level lifecycle or convergence guarantees.
- Node 24.24.0 signature-qualified, npm-CLI-free locked Linux build, PEP 517
  staged wheel, manager and WebUI. Historical browser smoke only.
- Real Kubernetes API and local CONNECT with fixture CRDs: accepted; not
  actual training-controller lifecycle. The [live-service follow-up](https://github.com/2103simon/nni/pull/26#issuecomment-8252792641)
  remains open and blocks applicable deployment/release qualification.
- GPU/NAS/compression/optional tuners, external providers, sdist and full
  editable installations remain outside the initial support claim.

## Build and installation

Use a clean disposable Git checkout and the approved [locked toolchain](environment/LOCKED-TOOLCHAIN.md).
Prepare a Python virtual environment with dependencies/setup.txt, then use
NNI_RELEASE=999.0.1 and a fresh absolute NNI_LOCKED_OUTPUT outside the checkout
with python setup.py build_ts. Build via python -m pip wheel --no-deps . with
the same NNI_RELEASE. Install the resulting wheel in a separate environment,
run pip check, nnictl --help and an actual local CPU experiment. Version
999.0.1 is qualification only. No manylinux or cross-distribution ABI claim.

CI tests all five Python versions independently with fresh resolved runtime
dependencies, pinned build tools and exact locked Node/application inputs.
It retains each successful test wheel and a SHA256/identity/environment
receipt for 14 days. Actual runner Python versions and resolved distributions
are recorded, not a fully hash-locked Python supply chain or bitwise
reproducible wheel. Required tests cannot fail silently. CI logs remain
downloadable via Actions. Artifacts are test builds, not PyPI publications.

## Release gate (no release authorized)

1. Approve the exact support policy and accept all required source, manager,
   installed-wheel/lifecycle and live API CI jobs. Record exact head/tree and
   actual version/receipt identifiers; review warnings and any new findings.
2. Review dependencies and vulnerabilities (including Python dependencies);
   clean direct JS audit reports are not a full supply-chain clearance.
3. Review residual live-service/optional obligations for the intended release;
   unqualified applicable deployment/release gates remain blocked.
4. Choose version, distribution name and target registry explicitly. Build
   fresh release artifacts from reviewed source and verify wheel contents,
   metadata, installation and runtime again for those actual release bytes.
5. Approve release notes and artifact provenance, independent review and
   publication credentials. Never reuse upstream deployment secrets or run
   legacy publish pipelines by default. Separate explicit approval required
   for master merge, tagging, distribution or release.

For maintenance, keep exact CI action pins, review advisories and interpreter
changes before release, repeat the affected gates on dependency updates, and
expand the support matrix only with passing evidence. No arbitrary scope
expansion or automatic waiver.
