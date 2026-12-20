# Log

- 2026-12-20: Plan round
  - Changed: created the initial plan for automated, immutable rpi-kit releases.
  - Research impact: no impact; findings describe the current manual tag process and missing automation.
  - Self-review: 4 work items; 11 acceptance criteria; 4 file groups; dependencies PASS, non-circular ACs PASS, coverage PASS, consistency PASS, amendment PASS/N/A, size PASS.
  - Draft pull request: https://github.com/daniel-saezv/agent-scaffold-kit/pull/19
  - Approval: "Approve the plan (Recommended)" selected for `docs/tasks/20261220-release-automation/plan.md`.
  - 2026-12-20: Implementation start
  - Preflight and sync: clean worktree on task branch; origin/main is an ancestor of the task branch.
  - Work item 1: planned shared release/version guard and tests.
  - - Implemented by: copilot-cli / auto
  - Work item 1 actions: implemented POSIX `scripts/release-check.sh`, `scripts/test-release-check.sh`, and added both-shell tests to `scripts/check.sh`; no deviations.
  - Work item 1 check results: `sh scripts/check.sh` and `dash scripts/check.sh` pass; guard matrix passes under both shells.
  - - Implemented by: copilot-cli / auto
  - Work item 2 actions: updated `.github/workflows/ci.yml` with a release/framework guard job and made the complete test job depend on it.
  - Work item 2 check results: full repository checks pass under `sh` and `dash`; no deviations.
  - - Implemented by: copilot-cli / auto
  - Work item 3 actions: added `.github/workflows/release.yml` to gate on checks and version/tag/Release absence before creating an immutable tag and GitHub Release at `GITHUB_SHA`.
  - Work item 3 check results: full repository checks pass; no deviations. Publication behavior is covered by workflow configuration rather than a local GitHub API test.
  - - Implemented by: copilot-cli / auto
  - Work item 4 actions: replaced the manual-tag release steps in `docs/DEVELOPMENT.md` and added immutable release/version rules to `.agents/rpi/WORKFLOW.md`.
  - Work item 4 check results: full repository checks pass; no deviations.
  - - Implemented by: copilot-cli / auto

- 2026-12-20: Post-approval scope change; return from verified to plan / draft.
  - Trigger, quoted human request: "Review findings on PR #19. The approved plan is wrong on these points; apply the scope-change procedure after approval.

    1. This pull request changes a framework-owned file without a version bump, so it fails the guard it introduces. Rules about publishing rpi-kit itself are kit development rules and must not ship to installed projects.
    2. Normal merges to the default branch that do not change the version must not be reported as failed by the release workflow. Re-running for a version already published at the same commit must not fail; a tag that points elsewhere must still fail.
    3. Published tags must be annotated, consistent with v0.3.0 and v0.3.1.
    Verification must exercise the new guards on this task's own branch and on a push that is not a release."
  - Research impact: appended an addendum documenting the reproduced branch guard failure, unconditional rejection, lightweight tags, and PR #20 overlap.
  - Prior verification preserved before invalidation: verifier `copilot-cli / auto`, session shared with implementation, informative revision `e19784f`, overall verdict PASS. The review findings invalidate that result and route this task back to plan / draft.

    | AC ID | Prior method and evidence | Result |
    |---|---|---|
    | AC-1 | File review and shell matrix: version and matching pin validated; malformed and mismatched cases refused. | PASS |
    | AC-2 | Diff and shell matrix: framework path changes checked; bump and missing-bump fixture cases passed. | PASS |
    | AC-3 | Shell matrix: unchanged versions and local or remote tags refused; same-version and existing-local-tag cases passed. | PASS |
    | AC-4 | Both shell matrices passed valid, malformed, mismatched, missing, bumped, unchanged, and existing-tag cases. | PASS |
    | AC-5 | Workflow review: PR/push triggers, guard, and dependent check job. | PASS |
    | AC-6 | Workflow and command review: sh/dash check, RPI, install, upgrade, and release-check suites. | PASS |
    | AC-7 | Workflow review: default-branch push, checks, and eligibility gate. | PASS |
    | AC-8 | Workflow review: existing Release refusal and API tag/ref and Release creation at GITHUB_SHA. | PASS |
    | AC-9 | Workflow review: no workflow_dispatch; checks and eligibility required before creation. | PASS |
    | AC-10 | Documentation review: version-bump merge is the human release decision; agents never create or move tags. | PASS |
    | AC-11 | Documentation review: exported workflow required framework version bumps and immutable releases. | PASS |

  - Changed: retired AC-3, AC-4, AC-8, and AC-11; added AC-12 through AC-16 and amended all four work items. Cleared approval and implementation/verification attribution; removed the invalidated verification report. PR #19 was already draft.
  - Self-review: 4 work items, 7 implementation files, 12 current ACs; dependencies, non-circularity, coverage, consistency, amendment, and size PASS.

- 2026-12-20: Amended plan approved.
  - Approval: "i approve: docs/tasks/20261220-release-automation/plan.md"
  - Preflight and sync: clean worktree on the task branch at `9a822a7`, matching its remote; freshly fetched `origin/main` is an ancestor. PR #19 is draft.

- 2026-12-20: Amended work item 1 (AC-1, AC-2, AC-13, AC-15).
  - Implemented by: copilot-cli / auto
  - Replaced unconditional release refusal with no-op, idempotency, conflict, and explicit error handling; expanded the isolated shell/API fixture matrix.
  - Checks: `sh scripts/check.sh`, `dash scripts/check.sh`, and the release matrix under both shells passed. No deviation.
- 2026-12-20: Amended work item 2 (AC-5, AC-6, AC-15).
  - Implemented by: copilot-cli / auto
  - Kept PR and default-branch guards and made non-default pushes compare against the default-branch merge base, so removal of the earlier framework edit does not itself fail push CI.
  - Checks: both-shell check, RPI, install, upgrade, and release suites passed. Actual branch guard and pushed CI are checked after the implementation commit; independent verification remains required. No deviation.
- 2026-12-20: Amended work item 3 (AC-7, AC-9, AC-13, AC-14, AC-15).
  - Implemented by: copilot-cli / auto
  - Wired the workflow to the tested publication path, creating annotated tag objects and refs without moving existing refs. Matching tags and Releases are reused, missing Releases recovered, conflicts rejected, and creation races rechecked.
  - Checks: both-shell fixtures exercised new publication, unchanged-version workflow execution, matching reruns, conflicts, recovery, API failures, and creation races. No deviation.
- 2026-12-20: Amended work item 4 (AC-10, AC-12, AC-16).
  - Implemented by: copilot-cli / auto
  - Restored `.agents/rpi/WORKFLOW.md` exactly to the base version and documented the kit-only release contract in `docs/DEVELOPMENT.md`. PR #20 still contains task documents only.
  - Checks: `git diff origin/main -- .agents/rpi/WORKFLOW.md` was empty; both-shell repository checks passed. No deviation.

- 2026-12-20: Implementation push observation.
  - Pushed `0499c01` to PR #19. `sh scripts/release-check.sh framework origin/main` passed on that committed branch.
  - The actual non-release push created CI and release workflow runs, but GitHub reported both as `action_required` with no jobs. Their execution therefore remains unverified; Verify must resolve or record this blocker. The default-branch non-release publication step was exercised locally with simulated push inputs.

- 2026-12-20: Verification failed; return to `implement` / `approved`.
  - Verifier: copilot-cli / gpt-6.2-sol. Session: Same tool as implementation; the implementing model was recorded as `auto`, so model independence cannot be confirmed.
  - Synced revision: `619640cfa0a11018110c17c2e83b9e3bf9d08b9f` (informative reference only).
  - Implementation attribution: copilot-cli / auto
  - Overall verdict: FAIL
  - Route: the implementation misses the approved plan. Reject extra lines in `VERSION` and restrict release workflow triggering and publication to default-branch pushes (not tag pushes). Approval is unchanged and PR #19 remains draft.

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

- 2026-12-20: Defect-loop fix for amended work items 1 and 3 (AC-1, AC-7, AC-9, AC-15).
  - Implemented by: copilot-cli / gpt-6.2-sol
  - Preflight and sync: clean worktree on `task/20261220-release-automation` at `e522ce4`, matching its remote and containing the fetched `origin/main`. PR #19 is draft; the approved plan is unchanged.
  - Require exactly one valid line in `VERSION`. Regression fixtures reject a second version, a malformed second line, and a blank second line.
  - Filter release triggers to pushes to `main`, the resolved default branch, and require the event's full default-branch ref before running the publish job. This excludes task-branch pushes and tag pushes, including a tag named `main`. No deviations.
  - Checks: the new regression reproduced under both shells before the fix. All ten PR CI commands passed locally afterward; the parsed workflow trigger and full-ref guard matched the repository default branch.
