# Verify: Automate immutable rpi-kit releases

Verifier: copilot-cli / auto. Session: shared with the implementation session.
Synced revision: e19784f (informative reference only).

Implemented by: copilot-cli / auto

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | File review and shell matrix | `scripts/release-check.sh:21-31` validates a single semver `VERSION` and matching skill pin; `scripts/test-release-check.sh` refused malformed and mismatched cases under both shells. | PASS |
| AC-2 | Diff and shell matrix | `scripts/release-check.sh:37-56` checks framework-owned path changes and rejects unchanged base versions; the test matrix passed framework-bump and missing-bump cases under both shells. | PASS |
| AC-3 | Shell matrix | `scripts/release-check.sh:63-79` refuses unchanged versions and local or remote tags; tests passed for same-version and existing-local-tag refusal under both shells. | PASS |
| AC-4 | Executed test matrix | `sh scripts/test-release-check.sh sh` and `dash scripts/test-release-check.sh dash` both passed valid, malformed, mismatched, missing, bumped, unchanged, and existing-tag cases. | PASS |
| AC-5 | Workflow file review | `.github/workflows/ci.yml:9-10` has PR/push triggers; `:16-36` adds the guard and `:39` makes the suite depend on it. | PASS |
| AC-6 | Workflow and command review | `.github/workflows/ci.yml:40-54` runs `sh`/`dash` check, RPI, install, upgrade, and release-check suites. | PASS |
| AC-7 | Workflow file review | `.github/workflows/release.yml:3-5` triggers on push; `:7-8` limits execution to the default branch, and `:16-39` runs checks and eligibility before publication. | PASS |
| AC-8 | Workflow file review | `.github/workflows/release.yml:41-64` refuses an existing Release and creates the tag/ref and Release at `GITHUB_SHA`; it contains no delete or force-update operation. | PASS |
| AC-9 | Workflow file review | `.github/workflows/release.yml` has no `workflow_dispatch` and requires successful checks plus version/tag eligibility before its creation steps. | PASS |
| AC-10 | Documentation review | `docs/DEVELOPMENT.md:77-86` states merging the version bump is the sole human release decision and agents never create or move tags. | PASS |
| AC-11 | Documentation review | `.agents/rpi/WORKFLOW.md:155-158` requires framework version bumps and declares published tags and Releases immutable. | PASS |

Overall verdict: PASS
