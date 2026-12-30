# PR26 diagnostic storage policy (v1)

Applies to new F04-17f diagnostic drivers beginning with Milestone 8 R2.

## Evidence is permanent
Retain each run's driver, controller result, raw evidence, manifest, and verified archive until the maintainer explicitly authorizes archival/removal. Existing history gates must continue to verify the exact pinned manifests and every recorded artifact. Large reusable binary inputs are stored separately and verified against evidence receipts; do not put them in the upload ZIP.

## Reference artifacts
For now preserve the existing Milestone 7 R2 and R3 scratch directories in full. They contain the verified npm cache, R3 wheel, Python wheelhouse, Node archive, and release bytes referenced by accepted validation. Do not remove or relocate these directories until a dedicated migration verifies the new locations and all dependent drivers have been updated.

Reuse the exact R3 wheel and wheelhouse after checking their identities and membership; install into a fresh environment. Do not copy old installed environments or node_modules as a substitute for a clean install. Reuse verified npm content bytes, not untrusted cache indexes. Consolidation of older caches is a separate verified migration, not performed by this driver.

Retain newly verified compressed Node/npm candidate archives in retained-artifacts/sha256/<sha256>/<filename>, with trust scope, size and digest recorded in evidence. A valid checksum is not a security or runtime acceptance decision. Existing identical destination bytes are reused, never overwritten.

## Disposable storage
New scratch directories belong to a single run. Keep temporary installations, extracted toolchains, compilation output, browser profiles, and transient runtime data only while needed. Copy relevant diagnostic outputs to evidence. Verify historical and repository preservation, reference input digests, retained archive digests, the complete raw evidence manifest, and the ZIP before automatic cleanup. Delete only the current run's scratch directory. Do not remove older records or global caches. If preservation or archive verification fails, retain scratch. An interrupted or disk-full run may need manual cleanup. NNI_KEEP_SCRATCH=1 explicitly disables automatic cleanup for debugging.

Report the cleanup plan in sealed evidence/storage-retention.json. Report actual cleanup and free-space change separately in storage-cleanup.json after finalization. A cleanup receipt is operational metadata, not part of the already sealed validation archive. No gate may be waived because of storage pressure.

Milestone 8 R2 checks for at least 2 GiB free before creating the temporary Python environment and 1 GiB before old Node extraction. These are conservative minimum checks, not a guarantee of peak storage requirements. Future build drivers should size their own preflight budgets.

No automatic topic publication, merge, release or security waiver.
