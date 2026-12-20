# Plan: Automate immutable rpi-kit releases

## Goal

Make merging a valid version change the only human release decision: add a shared release/version guard to pull-request and push CI, then create an immutable GitHub tag and Release automatically after the merge passes every kit check.

Scope is limited to rpi-kit automation and documentation. Delivery is `task/20261220-release-automation` targeting `main`. This is a dedicated workflow task because it changes framework-owned automation and versioned release behavior.

## Overlapping work

none. No open pull request targets these files, and no existing task folder defines release automation.

## Work items

1. **Add a tested release guard.** Files: `scripts/release-check.sh`, `scripts/test-release-check.sh`, `scripts/check.sh`. Implement POSIX `sh` helper modes that validate `.agents/rpi/VERSION` as `MAJOR.MINOR.PATCH`, compare it with `skills/install-rpi-kit/SKILL.md` (`Pinned version:`), compare framework state against a merge base, detect a framework-owned change without a version change, and refuse existing or malformed tags. Add focused temporary-repository tests and run them from `scripts/check.sh`. **AC-1, AC-2, AC-3, AC-4.**
2. **Make pull-request and push CI enforce the guard.** Files: `.github/workflows/ci.yml`. Add a guard job to PR and push runs, before the existing checks, that supplies the merge base or parent commit and fails framework changes unless the version changes. Run the complete existing suite in both `sh` and `dash`. **AC-5, AC-6.**
3. **Add automatic immutable release publication.** Files: `.github/workflows/release.yml`. On pushes to the resolved default branch, run all checks and the release guard, require a version change, verify the tag and GitHub Release do not already exist, and create both through the GitHub API at the merge commit. Do not create, update, delete, or force-move tags outside that single publish step; never publish on a failed or same-version run. **AC-7, AC-8, AC-9.**
4. **Document the automated release contract.** Files: `docs/DEVELOPMENT.md`, `.agents/rpi/WORKFLOW.md`. Replace the human-tag workflow with merge-only release steps: bump `.agents/rpi/VERSION` and the skill pin, merge only after checks and guard pass, then the workflow tags `v<version>` and publishes the release. State that existing tags are immutable and that frameworks must bump the version when framework-owned files change. Keep `scripts/check.sh` project-facing but out of export scope. **AC-10, AC-11.**

## Acceptance criteria

- AC-1: `scripts/release-check.sh` is POSIX `sh`, uses exactly one `MAJOR.MINOR.PATCH` version source, and exits non-zero for malformed `VERSION`, a mismatched skill pin, or a missing `VERSION`.
- AC-2: The guard detects framework-owned changes in `.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, or `scripts/test-rpi-check.sh` and fails unless `.agents/rpi/VERSION` differs from the supplied base.
- AC-5: `.github/workflows/ci.yml` has PR and push triggers and runs the release guard before the complete test suite.
- AC-6: CI executes `sh scripts/check.sh`, `dash scripts/check.sh`, both shell variants of `scripts/test-rpi-check.sh`, `scripts/test-install.sh`, `scripts/test-upgrade.sh`, and `scripts/test-release-check.sh`.
- AC-7: `.github/workflows/release.yml` is triggered only by pushes to the repository default branch and runs checks plus the release guard before publication.
- AC-9: Every publication run requires checks and guard success, and there is no workflow_dispatch or human tag-push step that can publish an ordinary release.
- AC-10: `docs/DEVELOPMENT.md` states that merging the version change is the sole human release decision and that agents never create or move tags.
- AC-12: The final branch has no framework-owned diff against its base and no version bump for this task; kit publishing rules are documented in `docs/DEVELOPMENT.md`, not exported workflow files.
- AC-13: A default-branch push with an unchanged version succeeds without publication; a version-changing push publishes only after checks succeed. Rerunning the same candidate succeeds without moving its tag or duplicating its Release when the tag resolves to the candidate commit; a candidate tag resolving elsewhere fails without mutation. A missing Release for a matching tag can be created without moving the tag, and lookup or publication errors fail explicitly.
- AC-14: New release tags are annotated `v<version>` tags resolving to `GITHUB_SHA`; existing tags and Releases are never deleted or moved.
- AC-15: Under both `sh` and `dash`, focused tests cover version validation, framework changes with and without a bump, non-release pushes, new publication, matching and conflicting tags, already-published reruns, missing-Release recovery, and lookup/publication errors. Verification also runs the framework guard against this task branch and its actual base, observes checks on a real non-release task-branch push, and exercises the default-branch non-release publication path with a simulated push without publishing.
- AC-16: Kit development documentation describes the version-bump guard, successful non-release skips, annotated immutable tags, and matching-tag rerun behavior consistently with the implementation.

## Risks and out of scope

- GitHub API creation can still race concurrent pushes. The API precheck and the immutable create response provide the safe outcome: a pre-existing tag or release causes refusal, and a release API create that sees an existing tag must not move it.
- Branch protection and required CI remain host configuration, not assumed by repository workflows. The guard and required checks are the in-repository enforcement.
- Release asset design is out of scope: the tag and GitHub Release contain source archives generated by GitHub.
- Human-authored tag or Release maintenance is out of scope; only merge-result automation is allowed by this workflow.

## Self-review

- **Dependencies:** PASS. WI-1 establishes the guard, WI-2 wires PR/push enforcement, WI-3 wires publication after guard and checks, and WI-4 documents the contract. No work item depends on a later one.
- **Non-circular ACs:** PASS. AC-1 through AC-11 are file or behavior checks independent of Verify and PR readiness.
- **Coverage:** PASS.
  - WI-1: guard implementation and version validation -> AC-1; framework diff detection -> AC-2; tag/release refusal -> AC-3; test matrix -> AC-4.
  - WI-2: workflow triggers -> AC-5; complete CI suite -> AC-5, AC-6.
  - WI-3: default-branch trigger and gate -> AC-7, AC-9; immutable API publication -> AC-8, AC-9.
  - WI-4: release documentation -> AC-10; framework version rule -> AC-11.
  - Every AC is covered by at least one work item.
- **Consistency:** PASS. All 11 AC pairs were checked against each other and against the Goal; no conflicts were found.
- **Amendment:** Not applicable; the plan has not been approved.
- **Size:** 4 work items, 4 distinct repository/workflow file groups (`scripts/`, `.github/workflows/`, `docs/DEVELOPMENT.md`, `.agents/rpi/WORKFLOW.md`), 11 acceptance criteria. PASS: fits one implementation session.

## Amendments

### 2026-12-20: Correct kit ownership and release behavior

This amendment overrides the approved work items, risk text, and original self-review where they conflict with the changes below. The goal and remaining criteria continue to apply.

- **WI-1:** Keep the existing guard and its test integration, but replace unconditional same-version and tag refusal with the decision and error behavior in AC-13. Expand the shell test matrix and publication-path coverage for AC-15. Files: `scripts/release-check.sh`, `scripts/test-release-check.sh`, `scripts/check.sh`. **AC-1, AC-2, AC-13, AC-15.**
- **WI-2:** Preserve PR/push guard and complete CI checks; verify the guard on this branch against the actual base and observe the real task-branch push. File: `.github/workflows/ci.yml`. **AC-5, AC-6, AC-15.**
- **WI-3:** Replace the publication behavior with successful no-op handling for ordinary pushes and matching reruns, explicit failure for conflicting tags and API errors, safe recovery of a missing Release, and creation of annotated tags. Do not move or delete existing tags or Releases. Exercise the actual publication decision path using simulated default-branch push inputs and stubbed publication operations. Files: `.github/workflows/release.yml`, `scripts/release-check.sh`, `scripts/test-release-check.sh`. **AC-7, AC-9, AC-13, AC-14, AC-15.**
- **WI-4:** Remove this PR's release section from `.agents/rpi/WORKFLOW.md`, restoring that framework-owned file to its base content rather than bumping the version; place kit-specific release rules in `docs/DEVELOPMENT.md`. Files: `.agents/rpi/WORKFLOW.md`, `docs/DEVELOPMENT.md`. **AC-10, AC-12, AC-16.**
- **Retired AC-3:** It incorrectly treats ordinary pushes and matching-tag reruns as errors; replaced by AC-13.
- **Retired AC-4:** Its test matrix requires obsolete tag refusal and omits the publication paths; replaced by AC-15.
- **Retired AC-8:** It requires refusal of every existing tag or Release and does not require annotation; replaced by AC-13 and AC-14.
- **Retired AC-11:** Kit publishing rules must not be exported to installed projects; replaced by AC-12 and AC-16.
- **Overlap:** PR #20 plans edits to `docs/DEVELOPMENT.md`, the export manifest, and release version/pin; recheck and reconcile against its actual changes before implementation. This amendment introduces no new framework-owned path; restoring `WORKFLOW.md` removes the task's framework-owned diff.
- **Risk override:** A conflicting tag remains an error; an existing tag at the candidate commit is immutable but not an error. On creation races, re-read and validate the resulting tag and Release rather than force-updating either; do not treat API or network errors as absence.

#### Self-review

- **Dependencies:** PASS. WI-1 establishes decision logic and tests; WI-2 wires and checks the guard; WI-3 implements publication using the decisions; WI-4 documents the resulting behavior.
- **Non-circular ACs:** PASS. The 12 current criteria describe independently observable behavior or files, not a Verify verdict or PR readiness.
- **Coverage:** PASS. WI-1: version validation and framework guard -> AC-1, AC-2; release decisions -> AC-13; test coverage -> AC-15. WI-2: triggers and ordering -> AC-5; complete checks -> AC-6; actual branch/push evidence -> AC-15. WI-3: default-branch gating -> AC-7, AC-9; idempotency, conflicts, and errors -> AC-13; annotation and immutability -> AC-14; simulated publication path -> AC-15. WI-4: human release decision -> AC-10; no exported kit policy or framework diff -> AC-12; release documentation -> AC-16. Every current AC is mapped.
- **Consistency:** PASS. All pairs of the 12 current ACs were checked against each other, the amended work items, and the goal; no conflicts found.
- **Amendment:** PASS. `git diff 025c62939080c0d23c01fe8b47de54088d78c927 HEAD -- docs/tasks/20261220-release-automation/plan.md` showed no changes to the approved plan before this amendment. Only the acceptance list and amendments section change; AC-3, AC-4, AC-8, and AC-11 are retired, AC-12 through AC-16 are new, and no ID is reused. All four original work items are explicitly overridden above, so none retains a retired AC.
- **Size:** PASS. 4 amended work items, 7 distinct implementation files, 12 current ACs; suitable for one implementation session.
