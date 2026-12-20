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
