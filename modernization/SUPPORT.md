# Modern NNI — support and release qualification

**Approved core support policy — 2026-12-31.** Core modernization is merged.
The approved scope applies to the [published NNI 4.0.0 fork release](https://github.com/2103simon/nni/releases/tag/v4.0.0).
Historical upstream documentation and packages do not establish support for this fork.

| Platform / interpreter | Actual tested version | Qualification |
| --- | --- | --- |
| Ubuntu 24.04 x86_64 / CPython 3.11 | 3.11.18 | PASS — source, wheel, installed local lifecycle |
| Ubuntu 24.04 x86_64 / CPython 3.12 | 3.12.16 | PASS — source, wheel, installed local lifecycle |
| Ubuntu 24.04 x86_64 / CPython 3.13 | 3.13.18 | PASS — source, wheel, installed local lifecycle |
| Ubuntu 24.04 x86_64 / CPython 3.14 | 3.14.10 | PASS — source, wheel, installed local lifecycle |
| Ubuntu 24.04 x86_64 / CPython 3.15 | 3.15.2 | PASS — source, wheel, installed local lifecycle |
| Python 3.10 and older, 3.16+, free-threaded or alternative implementations | Not qualified | Outside approved policy |
| macOS, native Windows, Linux arm64, older Linux distributions | Not qualified | No wheel support claim |
| WSL x86_64 | Historical accepted wheel/HPO and Windows-host browser smoke | No native Windows build claim |

The approved Requires-Python range is `>=3.11,<3.16`. Registry names and
optional requirements remain intact; unsupported optional features are not
removed. Tested hosted Linux glibc is 2.39; the Node binary minimum is not
a whole-wheel ABI guarantee.

PRs #26–#30 merged into modernization/python-compatibility; core closeout commit `35ff9f0b2c94458992df1f0979b4faee0c3554d6`. [PR #30](https://github.com/2103simon/nni/pull/30) records explicit support-policy approval and matching 22 changed-file blob identities. [Core CI](https://github.com/2103simon/nni/actions/runs/52968173786), [manager and wheel CI](https://github.com/2103simon/nni/actions/runs/52968173771), and [real API CI](https://github.com/2103simon/nni/actions/runs/52968173809): 11/11 jobs, 1,605 core test executions, 245 manager suite executions, 36 zero-finding JS audit scopes, five installed-wheel lifecycle results and 38 real Kubernetes API checks. These are historical receipts, not an unrestricted release or supply-chain clearance.

[PR #32](https://github.com/2103simon/nni/pull/32) qualified actual 4.0.0 release bytes on all five interpreter lanes. The subsequent anonymous public installation test passed on ordinary CPython 3.12.3, Ubuntu 24.04.4 LTS x86_64/glibc 2.39. See [public quickstart](QUICKSTART.md), [release readiness](RELEASE-READINESS.md) and [publication evidence](PUBLICATION-4.0.0.md).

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

Install the public release with the [quickstart](QUICKSTART.md); no build or GitHub login is needed. The following is the historical development qualification build, not the public installation procedure.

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

## Release gates for future releases

4.0.0 has passed the applicable local CPU gates and is published on GitHub Releases only. The following gates remain mandatory for future releases or scope changes.

1. Core support policy and qualification matrix approved and merged (PR #30).
   Review changed inputs and rerun affected gates for actual release bytes.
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
