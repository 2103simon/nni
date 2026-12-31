# Locked Linux release packaging — approved core build

The previously validated independent installer, direct Arborist audit backend and
signature-qualified Node 24.24.0 are used for the default Linux x86_64 release
build. The core build policy is approved; this does not authorize distribution
of wheels. Execute qualification builds only in clean disposable checkouts.

Requirements: rootless Linux x86_64 with glibc >= 2.28, kernel >= 4.18, Python
3.11+, bubblewrap, GCC/G++, Python venv and access to the public npm registry,
nodejs.org and Python package index. The pinned Node archive is reacquired by
SHA-256 after prior signature qualification. Build Python dependencies are
version-pinned by the pipeline, not a fully hash-locked Python supply chain.

For a clean disposable Git checkout and a suitably prepared Python packaging
environment (setuptools/wheel/requests), the default release command is:

    NNI_RELEASE=999.0.1 NNI_LOCKED_OUTPUT=/absolute/fresh/output python setup.py build_ts
    NNI_RELEASE=999.0.1 python -m pip wheel --no-deps .

The first command launches the source-controlled pipeline and verifies the exact
audited application trees and native/WebUI build in a rootless network-isolated
sandbox. NNI_LOCKED_OUTPUT must be fresh and outside the checkout; keep its
evidence. The second requires a matching local staged-tree integrity receipt,
rejects skip-build and non-linux_x86_64 tags, and defaults to linux_x86_64
(not a manylinux compatibility claim). Stable numeric two-/three-component
release versions only; two-component versions are normalized for Node metadata.
This receipt detects accidental stale or altered staging, not malicious forgery
or a complete signed source/build attestation.

Automatic TypeScript development builds and unsupported-platform release builds
are intentionally rejected by the approved policy, including GLOBAL_TOOLCHAIN legacy
fallback. Python-only source use via PYTHONPATH is the documented alternative.
The legacy explicit develop --skip-ts command is retained, not newly qualified.
PEP 517 metadata is available without staging; an actual wheel still requires
the sealed stage. Source distributions and full editable installs are not
qualified by this change. Existing low-level legacy helpers remain in
source but are not reached by the supported build dispatch. Re-enable any
unsupported build route only after separate compatibility and security review.
Do not infer Windows/macOS/Linux arm64 or old glibc compatibility from this test.

Existing manager CI still uses --qualification and the test version 999.0.0.
The pipeline's application/cache/source pins remain exact. Use setup.py clean
to remove generated staging and the local receipt; the external evidence/output
directory is deliberately not deleted. No live Kubernetes/provider coverage,
release publication or security waiver is implied.

Python backend: root pyproject.toml declares the isolated setuptools backend
and exact build-tool versions. Fetch those build inputs before any offline
wheel build. Approved package metadata requires ordinary CPython 3.11 through
3.15; see ../SUPPORT.md for verified qualification and support boundaries.
Runtime requirements remain unchanged.
