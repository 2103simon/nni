# NNI 4.0.0 publication and public installation acceptance

**Status: ACCEPTED — 2026-12-31, local CPU HPO scope only.** Independent modernized fork; not an official Microsoft release.

- [Public release](https://github.com/2103simon/nni/releases/tag/v4.0.0) — stable, seven attached assets; GitHub Releases only, no PyPI publication.
- Release source/tag: `c528c550094bcb78e1d41918c386bf2cce53ae9b`; source tree `112fa53cd77a0ec155ccd2a6549ecbaa671ebb4a`. Master and tag were independently compared after publication: identical at that commit. Subsequent documentation commits must not move the tag.
- [PR #32](https://github.com/2103simon/nni/pull/32): actual 4.0.0 candidate qualification, 12/12 jobs, five installed wheels and independent downloaded-byte/RECORD verification, 15 clean current Python audit scopes, zero candidate JS audit findings.
- [Manager/artifact CI](https://github.com/2103simon/nni/actions/runs/52979324958), [core CI](https://github.com/2103simon/nni/actions/runs/52979324979), [real API CI](https://github.com/2103simon/nni/actions/runs/52979324957); CI checkout `6625186fd35c023926b14ccd12bfb4cfe5970e24`, identical tree.
- [Publication driver](https://github.com/2103simon/nni/blob/8a51d11adf896690e2fdafd50a788e8f89562fac/toolchain/modernization/diagnostics/pr26-validation-CYSstl/scripts/publish-modernized-nni-v4.0.0.py), Git blob `3c01e91702af54e6da3fd1ca3361b817481c8561`. Maintainer transcript: precheck and all five wheel hashes verified; master/tag, seven uploaded assets, draft asset verification and publication PASS; local publication receipt generated. Receipt file not separately reviewed.

## Exact wheel SHA256 identities

Each ZIP includes the same wheel filename, `nni-4.0.0-py3-none-linux_x86_64.whl`, but distinct wheel bytes. Choose the matching Python minor.

| CPython minor | SHA256 |
| --- | --- |
| 3.11 | `be6355f7207e470da101641b7636aa284fcadd930db4369b5a8fa3fc1c764253` |
| 3.12 | `ba8e0ab737b0cacae887a4b9baab0e88241e044de1c4c40549218c5da291514f` |
| 3.13 | `1fb44488b01b6bec0311333506c9cde9701e282622494dcdedf4cee38977e1a8` |
| 3.14 | `378b4935c59dcda491e82dd792d24b526c9ecb41442b6120481468366b845535` |
| 3.15 | `69707e96cdecef0558bbfb3c082f5d427453c3b91fe3b3811bfa4823d8784430` |

## WP05-06 / M5c — public installation evidence

Maintainer-run external-user smoke test: fresh directory, no source checkout, no authenticated GitHub CLI, public release HTTPS downloads using curl, isolated home/venv, fresh pip resolution from public PyPI, no dependency cache. Install the local release wheel (not the PyPI nni distribution). See [quickstart](QUICKSTART.md) for reproduction. The supplied terminal transcript (17119 bytes, SHA256 `61256a1a5ec342bad0c31b95316abf27a31e788dba5bfc88d530e4b8e25ffc77`) was reviewed; raw logs and machine-specific paths remain local, not committed. The install report, dependency freeze and experiment report were generated locally; only transcript and displayed experiment report were reviewed. This is an independent download/install path, not a third-party attestation.

| Gate | Observed |
| --- | --- |
| Environment | CPython 3.12.3, Ubuntu 24.04.4 LTS, Linux x86_64, glibc 2.39 |
| Public download | PASS — checksum file, 3.12 ZIP and verification summary |
| Integrity | PASS — outer ZIP and verification summary checksums, inner wheel checksum and independently pinned wheel hash |
| Installation | PASS — nni 4.0.0 from wheel; import path inside fresh venv; pip check no broken requirements; nnictl --help |
| Runtime | PASS — local manager startup, DONE, six SUCCEEDED GridSearch jobs |
| Objective | (x-2)^2, exact results (0,4), (1,1), (2,0), (3,1), (4,4), (5,9); best x=2, metric 0 |
| Cleanup | PASS — exp.stop and manager listening-port closure |
| Overall | INDEPENDENT PUBLIC INSTALLATION TEST PASS |

Selected resolved dependencies: filelock 4.3.0, numpy 2.6.0, scipy 1.18.1, pandas 3.1.2, scikit-learn 1.10.0, typeguard 4.1.2, requests 2.34.2 and websockets 17.4. The test did not explicitly pin or report the venv's pip/setuptools versions or repeat an advisory audit; do not equate this fresh resolution with the CI security inventory. This test covers one interpreter minor and one host; the separate five-lane CI qualification remains the basis for the wider approved matrix.

## Closeout and maintenance boundaries

M5b/M5c are complete for the approved local CPU release. GitHub Actions were disabled by the maintainer; do not re-enable or run legacy deployment/Crowdin workflows without explicit approval and safety review. No code, wheel, tag, release asset or setting change is required for this documentation closeout. No broader platform, GPU, NAS, remote, external provider or controller-managed training claim. [Residual live-service obligations](https://github.com/2103simon/nni/pull/26#issuecomment-8252792641) and deferred optional work remain open. No signed tag/attestation, fully hash-locked Python supply chain or blanket security clearance. Future dependency changes and releases require the applicable requalification gates in [support](SUPPORT.md) and [release readiness](RELEASE-READINESS.md).
