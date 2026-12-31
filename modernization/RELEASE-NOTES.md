# NNI 4.0.0 — modernized fork

Published 2026-12-31 as an independent GitHub release, not an official Microsoft NNI release. [Authoritative public release notes and assets](https://github.com/2103simon/nni/releases/tag/v4.0.0). No PyPI publication.

## Highlights

- Modern CPython 3.11–3.15 on Ubuntu 24.04 x86_64, initially local CPU HPO. Installed GridSearch, Random and TPE lifecycle, trial cancellation/failure, checkpoint recovery and read-only experiment viewing qualified.
- Modernized manager and WebUI, signed-qualified Node 24.24.0, critical legacy HTTP dependency chain removed, locked npm-CLI-free release build and isolated PEP 517 wheel packaging.
- Modern numerical API compatibility for GP and Metis acquisition, focused Evolution, RegularizedEvolution, Medianstop and Hyperband controls. No blanket optional algorithm or deployment guarantee.
- Python dependency security repair (filelock4.3.0, pip26.2.2, setuptools84.2.1). PR #31 audit snapshot: 15 current scopes zero findings. PR #32 repeated the actual-candidate audit gates with clean current scopes.

## Migration and limits

The package declares Python >=3.11,<3.16. Older Python, native Windows/macOS, Linux arm64, free-threaded or alternative implementations are outside the qualified policy. Release wheel is Linux x86_64, not manylinux. Automatic TypeScript development and legacy npm fallback are not supported. Use a new virtual environment; keep old experiments backed up and treat serialized data as trusted input. No cross-version pickle migration guarantee. See [quickstart](QUICKSTART.md) and [support](SUPPORT.md).

Optional features remain present, but not newly qualified. Actual external controller training, Azure Files, real identity providers, provisioned storage/NFS, registry pull and external proxy remain [tracked](https://github.com/2103simon/nni/pull/26#issuecomment-8252792641). Do not advertise them as qualified for this release. See [release readiness](RELEASE-READINESS.md) for gates. The published release is limited to the approved local CPU scope. No security waiver.

## Verification and publication

[PR #32](https://github.com/2103simon/nni/pull/32) qualified the actual release bytes: 12/12 CI jobs, five installed wheels, independent downloaded-byte/RECORD verification and audit receipts. The maintainer-run publication driver verified all seven assets before publication. A subsequent anonymous public download and fresh Python 3.12.3 installation passed all six GridSearch trials, exact metrics and shutdown. See [publication evidence](PUBLICATION-4.0.0.md). Do not upload to upstream NNI's PyPI project or reuse its credentials.
