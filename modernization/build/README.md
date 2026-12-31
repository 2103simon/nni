# Phase 2 — Build infrastructure modernization

[Roadmap](../../ROADMAP.md) · [Agent instructions](../../AGENTS.md) · [WP01](../WP01-packaging.md) · [WP04](../WP04-manager-webui.md) · [WP05](../WP05-ci-maintenance.md)

**Status:** IN PROGRESS (B09 final core candidate) | **Initialized:** 2026-12-02

Maintainer agreed to split build work into manageable sub-packages after merging PR #5. Existing 47-case suite passed on CPython 3.11 and 3.14 as reported. No manager, UI or wheel build has yet run. Stable B IDs refine, not replace, WP01/WP04/WP05/WP02 tasks. Each B package can require multiple narrow PRs; numbering is not a PR-number promise. Do not mark parent tasks done from partial evidence.

## Strategy

Retain Setuptools, Poetry environment harness, bundled Node architecture, original NNI API, CLI and frontend appearance. First Linux x86_64 and existing interpreters; select a supported Node 24 LTS patch as a candidate, not final pin. Node 18 EOL; Node 24/26 LTS per official release table checked 2026-12-02. Use official verified toolchain artifacts, deterministic locked dependency installs and explicit staging; avoid blanket upgrades. Actual version/lockfile changes depend on test evidence. B05 may proceed in parallel with B02–B04, but stage assets only after their gates. B01 automates the existing baseline before major build edits; B09 expands automation incrementally. No production code change in this planning commit.

## Sub-packages

| ID | Package | State | Depends on |
| --- | --- | --- | --- |
| B00 | [Build baseline and environment](B00.md) | VERIFIED | PR #5 merged |
| B01 | [Python regression CI](B01.md) | VERIFIED | B00 |
| B02 | [Verified Node.js toolchain](B02.md) | VERIFIED | B00 |
| B03 | [Experiment manager and native SQLite](B03.md) | VERIFIED in accepted Linux scope | B02 |
| B04 | [WebUI build](B04.md) | VERIFIED in accepted Linux/Windows-host browser scope | B02; B03 optional for standalone build, required for integrated UI |
| B05 | [Python build backend](B05.md) | VERIFIED in tested PEP 517 scope | B00; B01 recommended regression gate |
| B06 | [Deterministic asset staging](B06.md) | VERIFIED in locked Linux scope | B03, B04, B05 |
| B07 | [Wheel build and isolated installation](B07.md) | VERIFIED in tested Linux 3.11/3.14 wheel scope | B06 |
| B08 | [End-to-end local HPO and dashboard](B08.md) | VERIFIED in tested installed local lifecycle scope; broader UI interactions remain open | B07 |
| B09 | [Build CI and verified compatibility matrix](B09.md) | IN PROGRESS — all five target versions, artifact retention and support policy pending CI | B01, B07, B08 |

## Common acceptance rules

One focused change and reviewable diff; source regression suite remains green; document exact tested revision, environment, commands, actual results, warnings, blockers and next action. Use temporary isolated workspaces, least privilege and no secrets; review npm lifecycle scripts and dependency sources before installation. No unapproved global installs, feature removals, public release, master changes or merges. Security findings reviewed before release. Dependency failures are evidence, not permission to suppress errors. Test results are not support claims until installed wheel and end-to-end/CI gates pass.

## References

- [Official Node release status](https://nodejs.org/en/about/previous-releases)
- [node-gyp prerequisites](https://github.com/nodejs/node-gyp#installation) (Python >=3.12 requires >=10; verify chosen version with exact Python/Node)
- [Modernizing setuptools projects](https://packaging.python.org/en/latest/guides/modernize-setup-py-project/)
- [npm ci](https://docs.npmjs.com/cli/commands/npm-ci/)
- [Original static audit](../audit/2026-12-02-static-review.md)

Next: B00–B02 verified. B03.1 locked manager install diagnostic; then B03.2–B03.5, B04 and independent B05 backend work.

2026-12-31: PR #26 merged at ccb51d138c699171a7887c64bd2c340109b9b166. See its closeout and residual live-service [follow-up](https://github.com/2103simon/nni/pull/26#issuecomment-8252792641). Do not rerun accepted controls without changed inputs or demonstrated defects. B05 is next, then WP02/WP03 core HPO and B09 matrix.
