# Locked Linux qualification toolchain

This candidate replaces npm CLI use in the modernization manager CI workflow only.
It uses exact source-controlled locks and adapter, cold SHA-verified public registry
acquisition, a minimal pinned Node binary/headers, isolated direct Arborist audits
and installations, the previously qualified locked build_ts helper and the existing
manager test matrix. The historical vulnerable baseline is a positive control.
The application graph and installed tree fingerprints are deliberately pinned;
dependency updates require review and regeneration of the policy.

Run only in a clean disposable Linux x86_64 checkout:

    /usr/bin/python3 -I -B modernization/environment/locked_pipeline.py --qualification --repo "$PWD" --output /absolute/fresh/output

The output path must be outside the checkout. Use --prepare-only to test acquisition
and audits without compiling. Requires Python 3.11+, bubblewrap, GCC/G++, local
Node headers (acquired by the runner), Python venv, and network access to the
public npm registry and nodejs.org. Build Python dependencies are separately
version-pinned, not a fully hash-locked Python supply chain.

This is NOT production release authorization. The current qualification binary is
Node 24.24.0, qualified against a signed release checksum using an explicitly trusted maintainer keyring. CI reacquires the exact archive SHA-256. The opt-in
build_ts helper accepts only the test release version 999.0.0. Legacy development
and other platform paths remain unchanged and are not security-cleared. Do not
publish wheels or enable the default production packaging path until the signed
Node upgrade, packaging/platform policy and all required validation gates pass.
The isolated registry relay is restricted to public advisory and metadata requests.
No full npm CLI is invoked by this candidate; PATH guards prevent accidental
fallback, not arbitrary absolute host executable access. Live provider and cluster
applicability remains open.
