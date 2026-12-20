- 2026-12-20 Plan round 1:
  - Changed: created the initial implementation plan for a 0.3.2 lighter runtime footprint, conservative hook preservation, a shortened install skill, and the release pin.
  - Research impact: no additional research impact; the plan applies the research findings without a scope change.
  - Self-review: 4 work items, 9 implementation files, 7 acceptance criteria; dependencies, coverage, consistency, amendment, and size checks recorded in `plan.md`.
- 2026-12-20 Approval:
  - Approval: the human replied "i approve the plan" in chat, approving `docs/tasks/20261220-release-032-light-installer/plan.md`. Recorded as `approved_by: "daniel-saezv (chat)"`, `approved_at: "2026-12-20"`.
  - Preflight: working tree clean; task branch `task/20261220-release-032-light-installer` matches `origin/task/20261220-release-032-light-installer`.
  - Sync: fetched `origin/main`; merge base is `b83d72b29812eaf59a7667f90823691d36a769c` and `main` has no commits ahead of the task branch, so no merge or scope change was needed.
- 2026-12-20 WI-1 implementation (AC-1, AC-2, AC-3):
  - Preflight and sync: approval and branch sync completed without upstream base changes.
  - Actions: replaced `.agents/rpi` and other broad exports with an explicit runtime allowlist, kept generic seeds project-owned and absent from the target runtime inventory, and added upgrade pruning for stale seeds and the old test harness.
  - Deviations: none.
  - Check results: `sh` and `dash` runs of `scripts/check.sh`, `scripts/test-rpi-check.sh`, `scripts/test-install.sh`, and `scripts/test-upgrade.sh` passed.
  - Implemented by: copilot / unspecified
- 2026-12-20 WI-2 implementation (AC-4):
  - Preflight and sync: the implementation followed the approved hook-preservation behavior.
  - Actions: extended active hook detection to executable or symlinked real hooks under the Git hooks directory, ignored `*.sample`, preserved custom/global `core.hooksPath` values, and retained exact rpi-check chaining guidance for existing managers.
  - Deviations: none.
  - Check results: installer test matrix passed under `sh` and `dash`, including custom and manager hook cases.
  - Implemented by: copilot / unspecified
- 2026-12-20 WI-3 implementation (AC-5, AC-6):
  - Preflight and sync: documentation and skill changes remained within the plan's listed files.
  - Actions: shortened the install skill to eight top-level steps with one explicit approval question, and updated README and development documentation for the runtime inventory, hook guarantees, and upgrade pruning.
  - Deviations: none.
  - Check results: `sh` and `dash` installer tests pass the skill shape, pin, and draft-PR expectations.
  - Implemented by: copilot / unspecified
- 2026-12-20 WI-4 implementation (AC-7):
  - Preflight and sync: version and release-facing files were updated after behavior and tests were implemented.
  - Actions: bumped `.agents/rpi/VERSION` and `skills/install-rpi-kit/SKILL.md` to `0.3.2`, updated the README upgrade example, and ran the complete POSIX test matrix.
  - Deviations: none.
  - Check results: `sh` and `dash` runs of `scripts/check.sh`, `scripts/test-rpi-check.sh`, `scripts/test-install.sh`, and `scripts/test-upgrade.sh` all exit zero.
  - Implemented by: copilot / unspecified
- 2026-12-20 Verify attempt 1 (FAIL — returned to Plan):
  - Verifier: copilot / gemini-helium
  - Session: separate session, but shares tool (`copilot`) with the implementer.
  - Informative revision: `5c9178a971864fa9e6ef7c15e1ea6f110e3a5ece` (failing report committed at `86ad41bcd5d657122d8286605ad268c694017a57`; base `main` moved ahead to `ccbf4f729404abc1e995547c0de9ff923a68c95e` after merge base `b83d72b29812eaf59a7667f90823691d36a769c`).
  - Implemented by: copilot / unspecified
  - Evidence table:
    | AC ID | Method | Evidence | Result |
    |---|---|---|---|
    | AC-1 | Read `.agents/rpi/export-paths.txt` | Lists 12 explicit runtime paths (`WORKFLOW.md`, `CHECKER.md`, `VERSION`, `task-schemas.txt`, `export-paths.txt`, `hooks/pre-push`, 4 `rpi-*` SKILL.md files, `docs/tasks/_template`, `scripts/rpi-check.sh`); omits `scripts/test-rpi-check.sh`, `.agents/rpi/seeds/`, `scripts/install.sh`, `scripts/upgrade.sh`, `docs/DEVELOPMENT.md`, and `skills/install-rpi-kit/`. | PASS |
    | AC-2 | Run `sh scripts/test-install.sh` and `dash scripts/test-install.sh` | Both exited 0: `test-install: OK (72 cases)`. | PASS |
    | AC-3 | Run `sh scripts/test-upgrade.sh` and `dash scripts/test-upgrade.sh` | Both exited 0: `test-upgrade: OK (22 cases)`. | PASS |
    | AC-4 | Run `sh scripts/test-install.sh` and `dash scripts/test-install.sh` | Both exited 0: `test-install: OK (72 cases)` (includes hook preservation and sample-hook cases). | PASS |
    | AC-5 | Read `skills/install-rpi-kit/SKILL.md` | 8 top-level numbered steps (`1.`–`8.`), one explicit approval question in step 5, no unapproved edits/installs, and no base-branch commit/push. | PASS |
    | AC-6 | Compare `main...task/20261220-release-032-light-installer` via GitHub API; read `docs/DEVELOPMENT.md` and `README.md` | Planned file `docs/DEVELOPMENT.md` changed upstream on `main` since merge base `b83d72b29812eaf59a7667f90823691d36a769c` (PR #19 merged at `ccbf4f7`; 7 additions / 7 deletions). Also `docs/DEVELOPMENT.md:69` still references "step 8" and "step 10" for the 8-step skill, and `docs/DEVELOPMENT.md:94` still says `VERSION` and `task-schemas.txt` are "exported with `.agents/rpi/`" without documenting upgrade pruning. | FAIL |
    | AC-7 | Read `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md:8`, `README.md:53`; run `sh`/`dash` check and test scripts | `VERSION` is `0.3.2`, `SKILL.md:8` is `Pinned version: 0.3.2`, `README.md:53` is `sh scripts/upgrade.sh /path/to/your-repo 0.3.2`. `sh` and `dash` runs of `scripts/check.sh`, `scripts/test-rpi-check.sh` (`242 cases passed under sh and dash (484 runs); 48 rules covered by failing and passing cases; 18 hook runs passed`), `scripts/test-install.sh` (`72 cases`), and `scripts/test-upgrade.sh` (`22 cases`) all exited 0. | PASS |
  - Overall verdict: FAIL
  - Route/reason: **Plan route** (`plan` / `draft`). Planned file `docs/DEVELOPMENT.md` changed upstream on `main` (PR #19 merged at `ccbf4f7`, 13 commits ahead of merge base `b83d72b29812eaf59a7667f90823691d36a769c`), so `rpi-verify` step 3 requires returning to `plan` / `draft`, clearing `approved_by`, `approved_at`, implement attribution, and verify attribution. In addition, `docs/DEVELOPMENT.md:69` and `docs/DEVELOPMENT.md:94` still contain stale references contradicting AC-6. Next Plan round should reconcile with `main`, record the amendment, and wait for fresh named approval.
- 2026-12-20 Plan round 2:
  - Trigger: Verify attempt 1 failed AC-6 after upstream `main` moved and PR #19 changed `docs/DEVELOPMENT.md`.
  - Research impact: no additional research impact; the amendment reconciles the approved plan with the merged base.
  - Preflight: working tree clean; task branch `task/20261220-release-032-light-installer` matches `origin/task/20261220-release-032-light-installer` before the sync.
  - Sync: merged `origin/main` into the task branch as merge commit `7a0586a`; the merge also brought PR #19 task/release files onto the task branch.
  - Changes: recorded Amendment 1 under `## Amendments`, overriding only WI-3 to reconcile `docs/DEVELOPMENT.md` with current `main` release-facing behavior. No AC was retired or added.
  - Self-review: dependencies remain ordered; AC-1 through AC-7 are non-circular and covered; no pairwise conflict found; amendment checks pass; 4 work items, 9 distinct implementation files, 7 acceptance criteria.
  - Plan tool/model: copilot / unspecified
- 2026-12-20 Approval (Amendment 1):
  - Approval: the human replied "I approve the plan" in chat, approving `docs/tasks/20261220-release-032-light-installer/plan.md` with Amendment 1 applied. Recorded as `approved_by: "daniel-saezv (chat)"`, `approved_at: "2026-12-20"`.
  - Preflight: working tree clean; task branch `task/20261220-release-032-light-installer` matches `origin/task/20261220-release-032-light-installer`.
  - Sync: fetched `origin/main`; `origin/main` is at `ccbf4f729404abc1e995547c0de9ff923a68c95e`, already merged into `HEAD` via merge commit `7a0586a`.
- 2026-12-20 WI-3 implementation (Amendment 1, AC-5, AC-6):
  - Preflight and sync: clean working tree; `origin/main` already merged at `7a0586a` with no new upstream commits.
  - Actions: updated `docs/DEVELOPMENT.md` to reflect the explicit runtime allowlist in `.agents/rpi/export-paths.txt`, the eight-step install skill (step 7 gates only on `sh scripts/rpi-check.sh`, step 8 opens a draft pull request), conservative hook preservation (ignoring `.sample` files), and upgrade pruning of stale `.agents/rpi/seeds/` and `scripts/test-rpi-check.sh` entries while preserving project-owned files, real task folders, git config, and marked blocks.
  - Deviations: none.
  - Check results: `sh` and `dash` runs of `scripts/check.sh`, `scripts/test-rpi-check.sh` (242 cases / 484 runs, 48 rules, 18 hook runs), `scripts/test-install.sh` (72 cases), and `scripts/test-upgrade.sh` (22 cases) all exited 0.
  - Implemented by: copilot / gemini-helium
