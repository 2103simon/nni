# Release readiness — separate from completed core modernization

Core integration is complete. Public release and production deployment are
not authorized. Do not reopen accepted core milestones without a changed
input or demonstrated defect.

| Gate | State / evidence required |
| --- | --- |
| Approved core scope | COMPLETE — PRs #26–#30, five interpreters, 11 final CI jobs |
| Python dependency advisory review | OPEN — exact PR30 inventories and current installed/runtime/build environments, no ignored advisories; review findings, remediate affected packages and rerun affected tests |
| Actual release artifacts | OPEN — choose release name/version/registry, fresh reviewed build, exact wheel SHA256/RECORD, provenance, install/HPO and applicable security checks |
| Residual live-service applicability | OPEN for affected deployments — controller-managed training, Azure Files, external OIDC/exec, NFS, registry pull, external proxy |
| Optional integrations | DEFERRED — no broader compatibility claim; not removed |
| Publication / master integration | NOT AUTHORIZED — separate maintainer decision after review |

The [tracked live-service follow-up](https://github.com/2103simon/nni/pull/26#issuecomment-8252792641)
remains open; no new local infrastructure is required for this documentation
and advisory review. Prior real Kubernetes API and local CONNECT acceptance
does not qualify actual controllers or external providers. A local-only
release scope decision must be explicit, not inferred as a waiver.

## Python advisory review

Audit the actual resolved package inventories, not only direct requirements.
Distinguish historical findings from current unresolved issues and retain
positive-control, audit coverage and result receipts. Do not ignore findings
or automatically upgrade dependencies. A clean advisory snapshot is not
proof of absence of vulnerabilities, malware, unsafe deserialization or
OS/native binary issues. Review actual release-resolved inputs again before
distribution. Optional environments remain unqualified.

No publication credentials, automated release or master merge is introduced.
