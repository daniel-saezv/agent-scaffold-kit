# Plan: Adoption without dead-ends (0.3.1)

## Goal

Update `rpi-kit` in this dedicated workflow task (released as `0.3.1`) so adopting it in an existing repository never dead-ends, and the cost of adoption is adapting the repository:

1. `rpi-check` validates only framework-owned content (`rpi-*` skills, the task template, task folders); project-owned skills keep any valid Agent Skills frontmatter.
2. The install skill and installer do not gate on project checks; only `rpi-check` must pass. Install is the first commit of an adoption task on the same branch and draft pull request, so the base branch only receives the framework once the repository is stable.
3. The adoption task (the first RPI task) reconciles existing agent instructions with the workflow and makes all checks pass. It is the only task that may close Research, Plan, or Implement while project checks fail; `rpi-check` must always pass, and its Verify requires every check in `scripts/check.sh` to pass. All later tasks follow the normal rules.
4. The pre-push hook runs only `rpi-check` and keeps blocking direct pushes to the base branch.

Delivery branch: `task/20261220-adoption-no-dead-end` targeting `main` via a draft pull request. No git tag is created by agents; tagging `v0.3.1` happens after merge per `docs/DEVELOPMENT.md`.

No new `task.yaml` schema version, key, `type` value, or checker rule ID is introduced.

## Overlapping work

none

Checked:
- `gh pr list --state open --json number,title,headRefName` returned `[]`.
- `git ls-remote --heads origin` returned only `refs/heads/main` (plus this task branch once pushed).
- All 15 existing task folders under `docs/tasks/2026*` have `status: "verified"`.

## Work items

1. **WI-1: Scope `rpi-check` skill validation to `rpi-*` skills.**
   Change the skill loop in `scripts/rpi-check.sh` from `"$ROOT"/.agents/skills/*` to `"$ROOT"/.agents/skills/rpi-*`. Update `.agents/rpi/CHECKER.md` so `RPI-SKILL-FRONTMATTER` scopes to `.agents/skills/rpi-*` and notes that project-owned skills are not checked (no rule IDs added, renamed, or retired). Update `scripts/test-rpi-check.sh` so a non-`rpi-*` skill with non-flat Agent Skills frontmatter passes (`0`) while extra `rpi-*` skills remain validated (both passing and failing cases).
   Files: `scripts/rpi-check.sh`, `.agents/rpi/CHECKER.md`, `scripts/test-rpi-check.sh`. **AC-1, AC-2, AC-4, AC-11.**

2. **WI-2: Switch `pre-push` hook to run only `scripts/rpi-check.sh`.**
   Update `.agents/rpi/hooks/pre-push` to check for and run `sh "$ROOT/scripts/rpi-check.sh" "$ROOT"` (updating its header comment), keeping base-branch push/deletion blocking and fail-closed base resolution unchanged. Update `scripts/test-rpi-check.sh` (`make_hook_repo` and hook cases) to stub `scripts/rpi-check.sh`, verify a failing `scripts/check.sh` does not block a task-branch push when `scripts/rpi-check.sh` passes, and verify a missing `scripts/rpi-check.sh` fails closed.
   Files: `.agents/rpi/hooks/pre-push`, `scripts/test-rpi-check.sh`. **AC-3, AC-4, AC-11.**

3. **WI-3: Document the adoption-task exception and updated rules in workflow, skills, and seeds.**
   Update `.agents/rpi/WORKFLOW.md` (keeping at most 160 physical lines) and `.agents/skills/rpi-research/SKILL.md`, `.agents/skills/rpi-plan/SKILL.md`, `.agents/skills/rpi-implement/SKILL.md`, and `.agents/skills/rpi-verify/SKILL.md` (each at most 80 physical lines) to state: `rpi-*` skills only use the flat frontmatter parser (project-owned skills keep any valid Agent Skills frontmatter); `pre-push` runs only `scripts/rpi-check.sh`; on adoption the install commit is the first commit of the adoption task on the same branch (`task_branch` is not validated against `id`) and draft pull request; the adoption task reconciles existing agent instructions and makes all checks pass, is the only task that may close Research, Plan, or Implement while project checks fail (`rpi-check.sh` must always pass), and its Verify requires every check in `scripts/check.sh` to pass; all later tasks follow normal rules. Update `.agents/rpi/seeds/AGENTS.md` and `.agents/rpi/seeds/README.md` to reflect `pre-push` running `scripts/rpi-check.sh` and the adoption-task exception.
   Files: `.agents/rpi/WORKFLOW.md`, `.agents/skills/rpi-research/SKILL.md`, `.agents/skills/rpi-plan/SKILL.md`, `.agents/skills/rpi-implement/SKILL.md`, `.agents/skills/rpi-verify/SKILL.md`, `.agents/rpi/seeds/AGENTS.md`, `.agents/rpi/seeds/README.md`. **AC-5, AC-6, AC-11.**

4. **WI-4: Update installer, install skill, and install tests for non-blocking adoption.**
   Update `scripts/install.sh` (which already does not run project checks) so its hook-chaining hint says `sh scripts/rpi-check.sh` and its reconcile recommendation (preserving the substring `reconcile these files`) directs making install the first commit of the adoption task on the same branch and draft pull request. Update `skills/install-rpi-kit/SKILL.md` so step 8 gates commit/push on `sh scripts/rpi-check.sh` only (never gating on project checks), step 9 commits install as the first commit of the adoption task, step 10 opens a draft pull request (not ready for merge), and step 11 starts the adoption task on the install branch reusing that draft pull request until Verify passes all checks. Update `scripts/test-install.sh` to assert the hook-chaining hint names `sh scripts/rpi-check.sh` (and not `sh scripts/check.sh`) and that `skills/install-rpi-kit/SKILL.md` checks `scripts/rpi-check.sh` and opens a draft PR rather than gating on `scripts/check.sh`.
   Files: `scripts/install.sh`, `skills/install-rpi-kit/SKILL.md`, `scripts/test-install.sh`. **AC-7, AC-8, AC-9, AC-11.**

5. **WI-5: Bump release version to `0.3.1` and update kit docs.**
   Set `.agents/rpi/VERSION` to `0.3.1`, `Pinned version:` in `skills/install-rpi-kit/SKILL.md` to `0.3.1`, and the `scripts/upgrade.sh` example in `README.md` to `0.3.1`. Update `README.md` and `docs/DEVELOPMENT.md` to match the `0.3.1` adoption flow (install as first commit on adoption branch and draft PR, only `rpi-check` gates install/pre-push, adoption-task exception until Verify) and `pre-push` running `scripts/rpi-check.sh`.
   Files: `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md`, `docs/DEVELOPMENT.md`. **AC-10, AC-11.**

## Acceptance criteria

- AC-1: `scripts/rpi-check.sh` loops only over `"$ROOT"/.agents/skills/rpi-*` (after checking the four required skills), exits `0` when a project-owned skill under `.agents/skills/` has non-flat Agent Skills frontmatter, and exits `1` when an extra `rpi-*` skill violates `RPI-FLAT-SYNTAX`, `RPI-SKILL-NAME`, or `RPI-SKILL-DESCRIPTION`.
- AC-2: `.agents/rpi/CHECKER.md` scopes `RPI-SKILL-FRONTMATTER` to `.agents/skills/rpi-*`, notes that project-owned skills are not checked, and adds, renames, or retires no rule IDs.
- AC-3: `.agents/rpi/hooks/pre-push` checks for and executes `sh "$ROOT/scripts/rpi-check.sh" "$ROOT"` (not `scripts/check.sh`), blocks direct pushes and deletions to the resolved remote base branch, fails closed when the remote base branch cannot be resolved or `scripts/rpi-check.sh` is missing, and exits `0` on a task-branch push when `scripts/rpi-check.sh` passes even if `scripts/check.sh` exits `1`.
- AC-4: `scripts/test-rpi-check.sh` includes passing and failing cases for project-owned skill exemption, extra `rpi-*` skill validation, task-branch pre-push with failing `scripts/check.sh` and passing `scripts/rpi-check.sh`, and fail-closed pre-push when `scripts/rpi-check.sh` is missing.
- AC-5: `.agents/rpi/WORKFLOW.md` (at most 160 physical lines) and `.agents/skills/rpi-research/SKILL.md`, `.agents/skills/rpi-plan/SKILL.md`, `.agents/skills/rpi-implement/SKILL.md`, and `.agents/skills/rpi-verify/SKILL.md` (each at most 80 physical lines) document `rpi-*`-only skill frontmatter validation, `pre-push` running only `scripts/rpi-check.sh`, install as the first commit of the adoption task on the same branch and draft PR, the adoption-task exception (only the first RPI task may close Research, Plan, or Implement while project checks fail; `rpi-check.sh` must always pass; its Verify requires all checks in `scripts/check.sh` to pass), and normal rules for all later tasks.
- AC-6: `.agents/rpi/seeds/AGENTS.md` and `.agents/rpi/seeds/README.md` reflect `pre-push` running `scripts/rpi-check.sh` and the adoption-task exception referencing `.agents/rpi/WORKFLOW.md`.
- AC-7: `scripts/install.sh` does not execute or gate on project checks, prints `sh scripts/rpi-check.sh` (not `sh scripts/check.sh`) in its hook-chaining advice, and keeps the substring `reconcile these files` in a recommendation to make install the first commit of the adoption task on the same branch and draft pull request.
- AC-8: `skills/install-rpi-kit/SKILL.md` gates commit and push on `sh scripts/rpi-check.sh` only (not `sh scripts/check.sh`), treats the install commit as the first commit of the adoption task on the install branch (`task_branch` reused), opens a draft pull request (not ready for merge), and instructs starting the adoption task on that branch and draft pull request until Verify passes every check in `scripts/check.sh`.
- AC-9: `scripts/test-install.sh` asserts the hook-chaining hint references `sh scripts/rpi-check.sh` (and not `sh scripts/check.sh`) and asserts `skills/install-rpi-kit/SKILL.md` checks `scripts/rpi-check.sh` and opens a draft PR rather than gating on `scripts/check.sh`.
- AC-10: `.agents/rpi/VERSION` equals `0.3.1`, `Pinned version:` in `skills/install-rpi-kit/SKILL.md` equals `0.3.1`, the `scripts/upgrade.sh` example in `README.md` uses `0.3.1`, and `README.md` and `docs/DEVELOPMENT.md` describe the updated adoption flow and `pre-push` running `scripts/rpi-check.sh`.
- AC-11: All eight verification commands in `docs/DEVELOPMENT.md` (`sh` and `dash` runs of `scripts/check.sh`, `scripts/test-rpi-check.sh`, `scripts/test-install.sh`, and `scripts/test-upgrade.sh`) exit `0`.

## Risks and out of scope

- **Line-count budgets:** `WORKFLOW.md` is currently 150 lines (limit 160) and `rpi-plan/SKILL.md` is 71 lines (limit 80). Wording must stay concise to avoid exceeding guidance budgets.
- **Pre-push behavior change for existing repos:** After upgrading to `0.3.1`, `pre-push` runs `scripts/rpi-check.sh` instead of `scripts/check.sh`. Project checks remain enforced by `sh scripts/check.sh` at phase closeout (for all non-adoption tasks), during Verify (for every task including adoption), and in optional CI.
- **Existing test assertion:** `scripts/test-install.sh:200` checks for the substring `reconcile these files` in `scripts/install.sh` output; WI-4 explicitly preserves it.
- **Out of scope:** Changing `task.yaml` schema or adding a new `type` value; modifying `scripts/upgrade.sh` (it already replaces framework paths and updates `VERSION` without changes); creating or pushing git tag `v0.3.1` (done by the human after merge).

## Self-review

- **Dependencies:** WI-1 and WI-2 have no prerequisites; WI-3 documents rules aligned with WI-1 and WI-2; WI-4 updates install tooling and tests aligned with WI-2 and WI-3; WI-5 bumps the version and updates kit docs after WI-4. No work item depends on a later work item.
- **Non-circular ACs:** Every AC checks a concrete file, script exit code, or test suite output directly. None depends on its own verification result, the Verify phase running, or the PR becoming ready.
- **Coverage:**
  - WI-1: `rpi-*`-only loop in `scripts/rpi-check.sh` -> AC-1; `CHECKER.md` rule scope with no rule ID changes -> AC-2; `test-rpi-check.sh` skill cases -> AC-4; full suite green -> AC-11.
  - WI-2: `pre-push` running `scripts/rpi-check.sh` while blocking base pushes/deletions and failing closed -> AC-3; `test-rpi-check.sh` hook cases -> AC-4; full suite green -> AC-11.
  - WI-3: `WORKFLOW.md` and four `rpi-*/SKILL.md` rules within line budgets -> AC-5; `seeds/AGENTS.md` and `seeds/README.md` updates -> AC-6; full suite green -> AC-11.
  - WI-4: `scripts/install.sh` chaining hint and adoption recommendation -> AC-7; `skills/install-rpi-kit/SKILL.md` gating/draft-PR/adoption flow -> AC-8; `scripts/test-install.sh` assertions -> AC-9; full suite green -> AC-11.
  - WI-5: `0.3.1` version bump and `README.md`/`docs/DEVELOPMENT.md` updates -> AC-10; full suite green -> AC-11.
  Every AC (AC-1 through AC-11) is covered by at least one work item.
- **Consistency:** All 55 pairs across the 11 ACs (`11 * 10 / 2`) were checked against one another, against WI-1 through WI-5, and against `## Goal`. Zero conflicts were found.
- **Size:** 5 work items, 17 distinct repository files, 11 ACs. Most edits are concise surgical changes; the plan fits comfortably in one implementation and review session.

## Amendments
