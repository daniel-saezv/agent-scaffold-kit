# Plan: Reliable sync check in limited environments (0.3.3)

## Goal

Deliver a dedicated workflow task released as `0.3.3` (issue #23) so that sync checks work reliably in cloud and limited environments without falsely reporting a task branch as out of sync or failing verification on a moved base:

1. Add a dependency-free POSIX `sh` helper (`scripts/rpi-sync-check.sh`, exported via `.agents/rpi/export-paths.txt`) that checks task-branch remote match and base-branch sync using `git ls-remote` and `git fetch --no-tags --quiet origin refs/heads/<base>` into `FETCH_HEAD`, cleanly distinguishing `in_sync`, `moved`, `ahead`, `behind`, `diverged`, `not_pushed`, and `indeterminate` (with reasons) without modifying git state or falsely blocking phases.
2. Add comprehensive isolated tests (`scripts/test-rpi-sync-check.sh`) executed under both `sh` and `dash` in `scripts/check.sh`.
3. Update `.agents/rpi/WORKFLOW.md` and the four RPI skills (`rpi-research`, `rpi-plan`, `rpi-implement`, `rpi-verify`) so that:
   - phases use `scripts/rpi-sync-check.sh` and report `indeterminate` states as indeterminate rather than out of sync;
   - a moved base branch only reopens the plan when the upstream diff actually affects the plan;
   - a moved base is never recorded as a failed verification (`FAIL`).
4. Bump the release version to `0.3.3` in `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, and `README.md`.

Delivery branch: `task/20261220-reliable-sync-check` targeting `main` via a draft pull request.

## Overlapping work

- Open pull requests checked via GitHub MCP (`list_pull_requests`, `state: open`): none.
- Remote branches checked via `git ls-remote --heads origin`: only `main`.
- Other open task folders on `main`: none.
- Open issues checked for awareness (no active PRs/branches): #24 (`0.4.0`), #25 (`0.4.1`), #26 (`0.4.2`), #27 (public product repo).

## Work items

1. **WI-1: Add POSIX sync-check helper and export it.** Create `scripts/rpi-sync-check.sh` and add `scripts/rpi-sync-check.sh` to `.agents/rpi/export-paths.txt`. The helper accepts `--base <branch>` and `--task <branch>` (defaulting to current branch for `--task` when not detached), never mutates tracked files or local branch refs, checks task remote state via `git ls-remote origin refs/heads/<task>`, fetches the base branch directly into `FETCH_HEAD` (avoiding reliance on `refs/remotes/origin/<base>`), detects shallow repositories (`git rev-parse --is-shallow-repository`), prints structured `KEY=value` lines (`SHALLOW`, `TASK_REMOTE`, `TASK_REMOTE_REASON`, `BASE_SYNC`, `BASE_SYNC_REASON`, `BASE_OID`, `MERGE_BASE`, `CHANGED_FILE`), exits `0` for `in_sync`/`moved`/`indeterminate` results, and exits non-zero only on invalid arguments or outside a git repo. Files: `scripts/rpi-sync-check.sh`, `.agents/rpi/export-paths.txt`. **AC-1, AC-2, AC-3, AC-4.**
2. **WI-2: Add sync-check tests and wire them into `scripts/check.sh`.** Create `scripts/test-rpi-sync-check.sh` exercising isolated temp git repos (normal `in_sync`, base `moved` with `MERGE_BASE` and `CHANGED_FILE`, single-branch fetchspec with missing/stale `refs/remotes/origin/<base>`, shallow clone missing merge base returning `indeterminate` with exit `0`, unreachable remote returning `indeterminate` with exit `0`, task branch `ahead`/`behind`/`diverged`/`not_pushed`, and invalid arguments exiting non-zero) and invoke it under both `sh` and `dash` in `scripts/check.sh`. Files: `scripts/test-rpi-sync-check.sh`, `scripts/check.sh`. **AC-5.**
3. **WI-3: Update workflow rules and RPI skills for reliable sync, plan-impact checks, and moved-base handling.** Update `.agents/rpi/WORKFLOW.md`, `.agents/skills/rpi-research/SKILL.md`, `.agents/skills/rpi-plan/SKILL.md`, `.agents/skills/rpi-implement/SKILL.md`, and `.agents/skills/rpi-verify/SKILL.md` so that:
   - all four skills direct agents to use `sh scripts/rpi-sync-check.sh` and report `indeterminate` states as indeterminate without falsely claiming out of sync;
   - `rpi-implement` and `rpi-verify` inspect the upstream diff and reopen the plan only when the upstream change actually affects the plan's work items or acceptance criteria;
   - `rpi-verify` explicitly states that a moved base is never a failed verification (`FAIL`) and does not record a failing `verify.md` for a moved base;
   - `WORKFLOW.md` lists `scripts/rpi-sync-check.sh` as framework-owned and stays at most 160 physical lines, and every `rpi-*/SKILL.md` stays at most 80 physical lines.
   Files: `.agents/rpi/WORKFLOW.md`, `.agents/skills/rpi-research/SKILL.md`, `.agents/skills/rpi-plan/SKILL.md`, `.agents/skills/rpi-implement/SKILL.md`, `.agents/skills/rpi-verify/SKILL.md`. **AC-6, AC-7, AC-8.**
4. **WI-4: Bump release version to `0.3.3` and confirm kit checks.** Update `.agents/rpi/VERSION` to `0.3.3`, `skills/install-rpi-kit/SKILL.md` (`Pinned version: 0.3.3`), and `README.md` (`scripts/upgrade.sh` example `0.3.3`). Confirm `sh scripts/release-check.sh validate`, `sh scripts/release-check.sh framework origin/main`, `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` all exit `0`. Files: `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md`. **AC-9, AC-10.**

## Acceptance criteria

- AC-1: `scripts/rpi-sync-check.sh` exists, is executable, is listed in `.agents/rpi/export-paths.txt`, and passes POSIX syntax check (`sh -n scripts/rpi-sync-check.sh` and `dash -n scripts/rpi-sync-check.sh`).
- AC-2: When checking `--task <branch>`, `scripts/rpi-sync-check.sh` queries `origin` via `git ls-remote` and reports `TASK_REMOTE` as one of `in_sync`, `ahead`, `behind`, `diverged`, `not_pushed`, or `indeterminate` (with `TASK_REMOTE_REASON` when indeterminate), without modifying working tree files or local branch refs.
- AC-3: When checking `--base <branch>`, `scripts/rpi-sync-check.sh` fetches `refs/heads/<branch>` into `FETCH_HEAD` (without relying on `refs/remotes/origin/<branch>`), reports `SHALLOW=true|false`, reports `BASE_SYNC=in_sync` when the task branch contains `FETCH_HEAD`, reports `BASE_SYNC=moved` with `MERGE_BASE` and `CHANGED_FILE` lines when a merge base exists and base moved, and reports `BASE_SYNC=indeterminate` with `BASE_SYNC_REASON` when fetch fails or no merge base exists (such as in a shallow clone).
- AC-4: `scripts/rpi-sync-check.sh` exits `0` for `in_sync`, `moved`, and `indeterminate` results, and exits non-zero only on invalid CLI usage or when run outside a git repository.
- AC-5: `scripts/test-rpi-sync-check.sh` covers `in_sync`, `moved` (with `MERGE_BASE` and `CHANGED_FILE`), single-branch fetchspec with missing/stale `refs/remotes/origin/<base>`, shallow clone with missing merge base (`indeterminate`, exit `0`), unreachable remote (`indeterminate`, exit `0`), task branch `ahead`/`behind`/`diverged`/`not_pushed`, and invalid arguments (non-zero), and `scripts/check.sh` runs it under both `sh` and `dash`.
- AC-6: `.agents/rpi/WORKFLOW.md` lists `scripts/rpi-sync-check.sh` as framework-owned, distinguishes upstream changes that affect the plan from moved bases that do not, states that a moved base is not a failed verification and indeterminate sync state is reported as indeterminate, and all four `rpi-*/SKILL.md` files reference `scripts/rpi-sync-check.sh` with the same indeterminate/plan-impact rules.
- AC-7: `.agents/skills/rpi-verify/SKILL.md` explicitly states that a moved base is never a `FAIL` verification verdict: if the upstream change affects the plan it returns to `plan` / `draft` without writing a failing `verify.md`; if it does not affect the plan it stops without writing `verify.md` or invalidating approval and reports that Implement should merge the moved base.
- AC-8: Physical line counts remain within maintainer budgets: `.agents/rpi/WORKFLOW.md` <= 160 lines and each `.agents/skills/rpi-*/SKILL.md` <= 80 lines.
- AC-9: `.agents/rpi/VERSION` contains `0.3.3`, `skills/install-rpi-kit/SKILL.md` contains `Pinned version: 0.3.3`, and `README.md` shows `0.3.3` in its `scripts/upgrade.sh` example.
- AC-10: `sh scripts/release-check.sh validate`, `sh scripts/release-check.sh framework origin/main`, `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` all exit `0`.

## Risks and out of scope

- **Risk:** `scripts/rpi-sync-check.sh` is a new exported file, so `scripts/test-install.sh` and `scripts/test-upgrade.sh` must confirm clean install and upgrade without leaving stale files. Addressed by AC-10.
- **Risk:** Shallow clones that happen to contain the merge base will still accurately report `in_sync` or `moved`; only when the merge base is missing does it report `indeterminate`.
- **Out of scope:** Automatic merging/rebasing inside `scripts/rpi-sync-check.sh`, unshallowing clones automatically (may be expensive or disallowed in limited environments), and changes to `scripts/rpi-check.sh` rule IDs.

## Self-review

- **Dependencies:** WI-1 -> WI-2 (tests exercise `scripts/rpi-sync-check.sh`), WI-1 -> WI-3 (skills reference `scripts/rpi-sync-check.sh`), WI-1/WI-2/WI-3 -> WI-4 (version bump and full suite run after code/doc changes). No work item depends on a later one.
- **Non-circular ACs:** Every AC (AC-1 through AC-10) checks a concrete file, command output, exit code, or line count. None depends on Verify running or the PR becoming ready.
- **Coverage:**
  - WI-1: executable helper in `export-paths.txt` and POSIX syntax -> AC-1; `--task` remote check statuses and read-only behavior -> AC-2; `--base` `FETCH_HEAD` check, `SHALLOW`, `in_sync`/`moved`/`indeterminate` -> AC-3; exit codes -> AC-4.
  - WI-2: isolated fixture test suite and `sh`/`dash` execution in `scripts/check.sh` -> AC-5.
  - WI-3: `WORKFLOW.md` ownership/rules and four skills referencing helper -> AC-6; `rpi-verify` moved-base-not-`FAIL` rule -> AC-7; line budgets -> AC-8.
  - WI-4: `0.3.3` version bump in `VERSION`, install skill, and `README.md` -> AC-9; release/framework/check/test suite commands -> AC-10.
  - Every AC (AC-1 through AC-10) is covered by at least one work item.
- **Consistency:** All 45 pairs among the 10 ACs (AC-1 through AC-10) were checked against each other, the work items, and `## Goal`; no conflicts were found.
- **Size:** 4 work items, 12 distinct repository files, 10 acceptance criteria. Appropriately sized to implement and review in one session.

## Amendments
