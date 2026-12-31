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

The [PR30 installed inventories](security/pr30-python-inventories.json) are
extracted from the exact five CI receipt records, not newly resolved package
lists or a hash lock. The new manager CI step checks these historical inventories
and its current installed wheel/test environment, isolated PEP 517 frontend
and locked-pipeline Python build environment using pip-audit 2.10.1 and the
PyPI advisory service. The auditor wheel SHA256 is checked against its PyPI
release receipt; its own dependencies are separately resolved, not hash-locked.
The local test-only nni==999.0.0 project is explicitly excluded from the
third-party advisory query; source review and application qualification remain
separate. No ignore flags or automatic fixes. Historical findings are reported
for triage; current findings, missing/skipped packages, audit failures or a
failed known-vulnerable positive control fail the new CI gate. No re-resolution
of audited identities. Reports are retained even on findings.


Audit the actual resolved package inventories, not only direct requirements.
Distinguish historical findings from current unresolved issues and retain
positive-control, audit coverage and result receipts. Do not ignore findings
or automatically upgrade dependencies. A clean advisory snapshot is not
proof of absence of vulnerabilities, malware, unsafe deserialization or
OS/native binary issues. Review actual release-resolved inputs again before
distribution. Optional environments remain unqualified.

No publication credentials, automated release or master merge is introduced.

## First advisory review and bounded remediation (2026-12-31)

[PR31 initial manager CI](https://github.com/2103simon/nni/actions/runs/52972686828): all five functional/installed lifecycle lanes passed; all five new audit gates correctly failed. Core and live API CI passed. Known-vulnerable control detected pip19.0; current findings were restricted to filelock3.11.0 (30 unique IDs per interpreter), pip24.0/25.0.1 (six unique IDs per affected environment, including all locked build venvs), setuptools79.0.1 (two unique IDs in 3.11 runtime). Duplicate advisory records retained in raw results, not counted as separate IDs here. Candidate repair replaces filelock cap with exact 4.3.0 and uses SHA256-verified pip26.2.2 before further CI/build installs; setuptools84.2.1 already approved for build and now explicitly used in runtime/test and auditor environments. Source policy hashes updated. No other runtime dependency changes; metadata checks require the exact single requirements delta. PyPI release wheel receipts: [filelock](https://pypi.org/project/filelock/4.3.0/) and [pip](https://pypi.org/project/pip/26.2.2/). Major filelock upgrade needs actual tests. Retain all audit gates and historical findings; fresh zero current findings and existing functional CI required. Seed pip is used only to fetch and install its verified replacement; this is not a fully hash-locked bootstrap. No waiver or release authorization.
