# Verify: Automate immutable rpi-kit releases

Verifier: copilot-cli / gpt-6.2-sol. Session: Same tool as implementation; the implementing model was recorded as `auto`, so model independence cannot be confirmed.
Synced revision: `619640cfa0a11018110c17c2e83b9e3bf9d08b9f` (informative reference only).

Implemented by: copilot-cli / auto

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | Source review and isolated fixtures under `sh` and `dash` | `scripts/release-check.sh:15-30` validates only the first line. Both shells exited 0 with a matching pin and `VERSION` containing `0.3.1` followed by `9.9.9` or `not a version`. Both refused missing files and pin mismatches in the fixture suite. | FAIL |
| AC-2 | Source review and temporary Git repositories | `scripts/release-check.sh:33-57` checks all five path patterns. A change in each pattern failed without a bump and passed with one; the guard passed against `origin/main` on the actual task branch under both shells. | PASS |
| AC-5 | Workflow review and hosted push run | `.github/workflows/ci.yml:8-10,38-44` has both triggers and gates the suite on `release-guard`. The [hosted rerun](https://github.com/daniel-saezv/agent-scaffold-kit/actions/runs/50670110960/attempts/3) completed the guard before the suite. | PASS |
| AC-6 | Workflow review, local matrix, and hosted CI | `.github/workflows/ci.yml:48-59` runs all ten commands. Each passed locally, and the hosted `Run checks under sh and dash` step passed. | PASS |
| AC-7 | Workflow review and hosted push metadata | `.github/workflows/release.yml:3-12` subscribes to all pushes, with a condition on the job only. GitHub [created a release workflow run](https://github.com/daniel-saezv/agent-scaffold-kit/actions/runs/50670110975) for this non-default branch. Checks and the guard precede publication at `.github/workflows/release.yml:18-39` and `scripts/release-check.sh:118-129`. | FAIL |
| AC-9 | Workflow and publication gate review | `.github/workflows/release.yml:3-12,18-39` has no manual dispatch and runs checks before invoking the guarded publisher, but the job checks only the short ref name and does not exclude tag pushes. `github.ref_name` can be a tag name as well as a branch name. | FAIL |
| AC-10 | Documentation review | `docs/DEVELOPMENT.md:77-86` identifies the merge as the sole human release decision and prohibits agents from creating or moving tags. | PASS |
| AC-12 | Base comparison and export manifest review | The protected-path diff against `origin/main` was empty; both revisions have version `0.3.1`. `.agents/rpi/export-paths.txt:1-8` excludes the kit release tooling and `docs/DEVELOPMENT.md:75-86`. | PASS |
| AC-13 | Review and mock API runs under both shells | `.github/workflows/release.yml:18-39` runs checks first. `scripts/test-release-check.sh:146-222` passed non-release no-op, new publication, matching reruns, conflicts, missing-Release recovery, and explicit error/retry cases. | PASS |
| AC-14 | Publication source review and mock API assertions | `scripts/release-check.sh:125-155` only creates resources. `scripts/test-release-check.sh:168-201` checked that the annotated tag ref resolves to simulated `GITHUB_SHA` and that reruns and conflicts do not move it. | PASS |
| AC-15 | Both-shell fixtures, task-branch guard, and real push CI | `scripts/test-release-check.sh:26-229` passed under `sh` and `dash`, including the extracted default-branch publication step with no API calls for an unchanged version. The branch guard passed against `origin/main`, and both hosted jobs succeeded on [attempt 3 of the real task-branch push](https://github.com/daniel-saezv/agent-scaffold-kit/actions/runs/50670110960/attempts/3). | PASS |
| AC-16 | Documentation and behavior comparison | `docs/DEVELOPMENT.md:81-86` matches the bump guard, same-version skips, immutable annotated tags, matching-tag reruns, and missing-Release recovery. | PASS |

Overall verdict: FAIL
