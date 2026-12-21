# Plan: Reduce the task log to the minimum

## Goal

Reduce `docs/tasks/<id>/log.md` to the minimum required by issue #49 (`[P9] Reduce the task log to the minimum`): keep only what would be lost if it were not written there (quoted human approval, quoted scope-change requests with what changed, deviations from the approved plan with reasons, `- Implemented by: <tool> / <model>` lines, `Automatic repair cycle: N of 2` markers, and independent plan review findings when used), and stop writing redundant information (preflight, sync results including `indeterminate`, actions taken, check results, plan-round narratives, measurements, epic child-task lists already in `plan.md`, and copies of failed verification reports already committed in repository history).

Scope: dedicated workflow task on branch `task/20261221-reduce-task-log`, targeting base branch `main` via a draft pull request.

This task keeps `schema: "2"` and `scripts/rpi-check.sh` unchanged so existing task folders, logs of existing tasks, and open tasks that span an upgrade continue to pass checks with no migration. Because framework-owned files change, `.agents/rpi/VERSION` and its matching pins are bumped from `0.5.0` to `0.5.1`.

## Overlapping work

- Open pull requests (`gh pr list --state open`): none (`[]`).
- Pushed `task/*` branches (`git branch -a`): none (only `main` and `remotes/origin/main`).
- Open task folders (`docs/tasks/*/task.yaml` with `status` other than `verified`): none (all 26 existing task folders have `status: "verified"`).

## Work items

1. **WI-1: Minimize the `log.md` template.** Replace `docs/tasks/_template/log.md` with a minimal template that drops the `Preflight:`, `Actions:`, and `Check results:` prompts and briefly names only the items kept by issue #49, keeping total size under the baseline `29` words. Files: `docs/tasks/_template/log.md`. **AC-1, AC-11.**
2. **WI-2: Tighten workflow rules and skills for the minimal log.** Update `.agents/rpi/WORKFLOW.md` (line `40`), `.agents/skills/rpi-implement/SKILL.md` (lines `20`, `30-36`, `44`), `.agents/skills/rpi-plan/SKILL.md` (lines `31`, `57`), `.agents/rpi/REWORK.md` (lines `11`, `44`), and `.agents/rpi/PROFILES.md` (line `34`) so only the required items are written to `log.md`, while preserving the approval gate, the `Automatic repair cycle: N of 2` repair limit, complete `- Implemented by:` attribution, independent plan review logging (`PROFILES.md:44,46`), `Verify` ignoring `log.md` as evidence (`WORKFLOW.md:28`, `rpi-verify/SKILL.md:15,35`), and committing/pushing failing `verify.md` before removal (`REWORK.md:64`). Leave `scripts/rpi-check.sh`, `docs/tasks/_template/task.yaml`, `.agents/rpi/task-schemas.txt`, and existing `docs/tasks/20*/` folders untouched. Files: `.agents/rpi/WORKFLOW.md`, `.agents/rpi/REWORK.md`, `.agents/rpi/PROFILES.md`, `.agents/skills/rpi-plan/SKILL.md`, `.agents/skills/rpi-implement/SKILL.md`. **AC-2, AC-3, AC-4, AC-5, AC-6, AC-7.**
3. **WI-3: Update README overview and bump kit version.** Update `README.md` (lines `33`, `43`) to reflect the minimal log role. Bump `.agents/rpi/VERSION` from `0.5.0` to `0.5.1` and update the matching pins in `skills/install-rpi-kit/SKILL.md` (line `8`) and `README.md` (lines `54`, `77`, `78`). Verify all framework and kit test suites pass. Files: `README.md`, `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`. **AC-8, AC-9, AC-10.**

## Acceptance criteria

- AC-1: `docs/tasks/_template/log.md` contains no `Preflight:`, `Actions:`, or `Check results:` prompts and lists only the items kept by issue #49 (quoted approval, quoted scope requests, deviations with reasons, `Implemented by:` lines, `Automatic repair cycle:` markers, and independent plan review findings).
- AC-2: `.agents/rpi/WORKFLOW.md` and `.agents/skills/rpi-implement/SKILL.md` keep requiring the quoted `Approval:` entry, deviations from the approved plan with reasons, and `- Implemented by: <tool> / <model>` lines for each distinct tool/model pair that changed files.
- AC-3: `.agents/rpi/WORKFLOW.md` (lifecycle exit) and `.agents/skills/rpi-implement/SKILL.md` no longer require logging preflight results, sync results (including `indeterminate`), actions taken, check results, or one entry per work item.
- AC-4: `.agents/skills/rpi-plan/SKILL.md` no longer requires logging plan-round narratives or self-review counts, `.agents/rpi/PROFILES.md` (Epic) no longer requires duplicating child tasks in `log.md`, and `.agents/rpi/PROFILES.md` (Independent plan review) still requires recording the reviewed revision and findings (or no-findings result) in `log.md`.
- AC-5: `WORKFLOW.md` (Independent Verify and Approval gate), `REWORK.md` (Code route repair limit of 2 counting `Automatic repair cycle:` markers after the latest `Approval:` entry), and `rpi-verify/SKILL.md` (reading `log.md` only for `- Implemented by:` and repair markers, never as evidence, with fallback for older entries) remain intact in the branch diff.
- AC-6: `.agents/rpi/REWORK.md` "Going back" step 3 no longer instructs copying the failing report's verifier, session, informative revision, evidence table, and overall verdict into `log.md`, and instead records the failing report's commit hash (informative reference) and the route with its reason; "Verify FAIL" step 1 still commits and pushes the failing `verify.md` before removal; "Plan route" step 6 logs only the quoted scope-change request and what changed.
- AC-7: `git diff origin/main...HEAD` leaves `scripts/rpi-check.sh`, `docs/tasks/_template/task.yaml`, `.agents/rpi/task-schemas.txt`, and all pre-existing `docs/tasks/20*/` folders unchanged (no schema migration, no content validation of `log.md`, no edits to existing logs).
- AC-8: `README.md` lines describing `Implement` and `log.md` no longer say the agent "logs each work item" or that `log.md` holds "what was done"; they describe the minimal log (approval, scope changes, deviations, and implementation attribution).
- AC-9: `.agents/rpi/VERSION` is `0.5.1`, `skills/install-rpi-kit/SKILL.md` has `Pinned version: 0.5.1`, and `README.md` uses `v0.5.1` and `0.5.1` in its clone and upgrade examples.
- AC-10: `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, `sh scripts/test-upgrade.sh`, and `sh scripts/release-check.sh framework` (with `origin/main` or base ref) all exit `0`.
- AC-11: `docs/tasks/_template/log.md` has fewer than `29` words (the `main` baseline measured with `wc -w`), and the baseline stats for the 26 existing verified task logs (`min 224`, `median 492.0`, `mean 1,063.5`, `max 6,738`, total `27,651` words) are recorded alongside the post-change measurement.

## Risks and out of scope

- **Squash-merged PRs and failed `verify.md` history:** Dropping copied failing verification reports from `log.md` relies on `REWORK.md:64` committing and pushing the failing `verify.md` before removal. On a merge-commit or rebase-merge PR, that commit remains in repository history; on a squash-merged PR, intermediate commits are kept on the PR page by the code host rather than on the base branch's linear history. Flagged for the approver to confirm.
- **Out of scope:** Moving any data from `log.md` into `task.yaml`, changing `schema: "2"`, adding content validation for `log.md` in `scripts/rpi-check.sh`, or rewriting existing task logs under `docs/tasks/20*/`.
- **Open tasks spanning upgrade:** Because `RPI-DOC-LOG` and `rpi-verify/SKILL.md` remain backward-compatible and `log.md` remains free text, an open task that started before upgrading can finish under the rules it started with without failing checks.

## Self-review

- **Dependencies:** WI-1 (template) -> WI-2 (rules/skills) -> WI-3 (README, version bump, full suite check). Each item comes after the items it depends on.
- **Non-circular:** None of AC-1 through AC-11 depends on Verify running, on its own verification, or on the pull request becoming ready.
- **Coverage:**
  - WI-1: minimal template without redundant prompts -> AC-1; smaller template with before/after size comparison -> AC-11.
  - WI-2: keep approval, deviations, attribution -> AC-2; drop preflight, sync, actions, check results, per-work-item logging -> AC-3; drop plan-round narrative/counts and epic child duplication while keeping plan review findings -> AC-4; preserve safeguards (Verify non-evidence, approval gate, repair limit, fallback attribution) -> AC-5; replace copied failing report with commit hash + route/reason and tighten Plan route logging -> AC-6; leave checker, schema, and existing task folders untouched -> AC-7.
  - WI-3: update README overview -> AC-8; bump version and matching pins -> AC-9; pass all repository checks and test scripts -> AC-10.
  - All 11 criteria (`AC-1`..`AC-11`) are covered by a work item.
- **Consistency:** Checked all 11 criteria against each other, the 3 work items, and `## Goal`. No conflicts found (11 criteria checked).
- **Size:** 3 work items, 9 distinct repository files (`docs/tasks/_template/log.md`, `.agents/rpi/WORKFLOW.md`, `.agents/rpi/REWORK.md`, `.agents/rpi/PROFILES.md`, `.agents/skills/rpi-plan/SKILL.md`, `.agents/skills/rpi-implement/SKILL.md`, `README.md`, `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`), 11 acceptance criteria. Fits comfortably in one session.

## Amendments
