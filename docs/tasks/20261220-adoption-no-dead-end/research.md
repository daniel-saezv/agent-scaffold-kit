# Research: Adoption without dead-ends (0.3.1)

## Question

What needs to change in this dedicated workflow task (released as `0.3.1`) so adopting `rpi-kit` in an existing repository never dead-ends:

1. `rpi-check` validates only framework-owned content (`rpi-*` skills, the task template, task folders); project-owned skills keep any valid Agent Skills frontmatter.
2. The install skill and installer do not gate on project checks; only `rpi-check` must pass. Install is the first commit of an adoption task on the same branch and pull request, so the base branch only receives the framework once the repository is stable.
3. The adoption task (the first RPI task) reconciles existing agent instructions with the workflow and makes all checks pass. It is the only task that may close phases while project checks fail; `rpi-check` must always pass, and its Verify requires every check to pass. All later tasks follow the normal rules.
4. The pre-push hook runs only `rpi-check` and keeps blocking direct pushes to the base branch.

## Findings

### Ownership confirmation

This is explicitly requested as a dedicated workflow task released as `0.3.1`. Framework-owned paths (`.agents/rpi/`, `.agents/skills/rpi-*`, `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`) may be modified here per `.agents/rpi/WORKFLOW.md` section 10.

### 1. Skill validation scope in `rpi-check`

- `scripts/rpi-check.sh:767` currently loops over every directory matching `"$ROOT"/.agents/skills/*` and calls `check_skill`, which applies the flat subset parser (`parse_flat ... skill`, requiring double-quoted `key: "value"` lines) to project-owned skills as well as framework `rpi-*` skills.
- `.agents/rpi/CHECKER.md:18` states "`RPI-SKILL-FRONTMATTER` Every `SKILL.md` under `.agents/skills/` starts on line 1 with `---` (after an optional BOM) and has a closing `---` line."
- `.agents/rpi/WORKFLOW.md:36` describes skill frontmatter as `.agents/skills/<name>/SKILL.md` using the flat parser.
- `scripts/test-rpi-check.sh:976-984` tests an additional non-`rpi-*` skill `.agents/skills/example-skill/SKILL.md`: `additional-skill` expects exit 0 for flat syntax and `malformed-additional-skill` expects exit 1 for an unquoted `description`.
- Changing the glob in `scripts/rpi-check.sh:767` to `"$ROOT"/.agents/skills/rpi-*` keeps all four required framework skills (`scripts/rpi-check.sh:764-766`) and any extra `rpi-*` skills validated while ignoring project-owned skills. No rule ID is added, renamed, or retired; `scripts/test-rpi-check.sh` rule-coverage gating continues to pass with `RPI-SKILL-FRONTMATTER`, `RPI-SKILL-NAME`, and `RPI-SKILL-DESCRIPTION` covered on `rpi-*` skills.

### 2. Installer and install skill gating and adoption flow

- `scripts/install.sh` does not execute `scripts/check.sh` or `scripts/rpi-check.sh` during install (no project-check gate exists in `install.sh`).
- `scripts/install.sh:417` prints hook chaining advice ending with `At minimum, make your pre-push step run: sh scripts/check.sh`. This should point to `sh scripts/rpi-check.sh`.
- `scripts/install.sh:436` prints `Recommended first RPI task in this repository: reconcile these files with .agents/rpi/WORKFLOW.md (suggested task slug: reconcile-agent-instructions).` Existing test `scripts/test-install.sh:200` asserts the substring `reconcile these files`.
- `skills/install-rpi-kit/SKILL.md:39` (step 8) currently gates commit and push on `sh scripts/check.sh` instead of `sh scripts/rpi-check.sh`, and step 10 (`skills/install-rpi-kit/SKILL.md:41-47`) opens a normal (ready) pull request rather than a draft pull request reused by the adoption task.
- Because `task_branch` in `task.yaml` is not validated against `id` (`.agents/rpi/WORKFLOW.md:23`, `.agents/rpi/CHECKER.md:39`), the adoption task can run directly on the install branch created by `install-rpi-kit` (`rpi-kit/install-<version>`) and reuse its draft pull request, matching `rpi-plan` step 9.2 (`.agents/skills/rpi-plan/SKILL.md:31`).

### 3. Adoption task exception for failing project checks

- Current phase closeout rules require `sh scripts/check.sh` everywhere with no adoption-task exception:
  - `.agents/rpi/WORKFLOW.md:115`, `:131` (Verification and Closeout)
  - `.agents/skills/rpi-research/SKILL.md:23`, `:35`
  - `.agents/skills/rpi-plan/SKILL.md:30`, `:70`
  - `.agents/skills/rpi-implement/SKILL.md:26`, `:37`
  - `.agents/skills/rpi-verify/SKILL.md:29`, `:35`, `:60`
  - `.agents/rpi/seeds/AGENTS.md:11` and `.agents/rpi/seeds/README.md:34`
- Line-count guidance budgets (`.agents/rpi/WORKFLOW.md:54`): `WORKFLOW.md` is currently 150 lines (limit 160), `rpi-research/SKILL.md` 35, `rpi-plan/SKILL.md` 71, `rpi-implement/SKILL.md` 40, `rpi-verify/SKILL.md` 62 (limit 80 each).
- Because `scripts/rpi-check.sh` is offline and checks only structural framework rules, no new `task.yaml` key, schema version, `type` value, or checker rule ID is needed to express the adoption task. Existing `type: "change"` tasks and schema `"2"` continue to work unchanged.

### 4. Pre-push hook runs only `rpi-check`

- `.agents/rpi/hooks/pre-push:6` documents running `scripts/check.sh`, and lines `54-59` verify `$ROOT/scripts/check.sh` exists and execute `sh "$ROOT/scripts/check.sh"`.
- Replacing lines `54-59` with `$ROOT/scripts/rpi-check.sh` and `sh "$ROOT/scripts/rpi-check.sh" "$ROOT"` keeps base-branch push/deletion blocking (lines `40-48`) and fail-closed base resolution (lines `33-36`), while unblocking pushes on task branches during adoption when project checks fail.
- `scripts/test-rpi-check.sh:1054-1076` stubs `scripts/check.sh` in `make_hook_repo` for hook tests. It must stub `scripts/rpi-check.sh` instead and add coverage showing a failing `scripts/check.sh` does not block pushing a task branch when `scripts/rpi-check.sh` passes, plus a missing `scripts/rpi-check.sh` fails closed.
- Documentation mentioning that `pre-push` runs `scripts/check.sh` appears in `.agents/rpi/WORKFLOW.md:125`, `.agents/rpi/seeds/README.md:36`, `README.md:81`, and `docs/DEVELOPMENT.md:65`.

### 5. Release version `0.3.1`

- Per `docs/DEVELOPMENT.md` ("Releasing"), the three files carrying the current version `0.3.0` are:
  - `.agents/rpi/VERSION:1`
  - `skills/install-rpi-kit/SKILL.md:8` (`Pinned version: 0.3.0`)
  - `README.md:53` (`sh scripts/upgrade.sh /path/to/your-repo 0.3.0`)
- `scripts/test-install.sh:467-470` asserts `Pinned version:` matches `.agents/rpi/VERSION`.
- `scripts/upgrade.sh` needs no changes; it replaces framework-owned paths from `.agents/rpi/export-paths.txt` and updates `.agents/rpi/VERSION`.

## Overlapping work

none

Checked:
- `gh pr list --state open --json number,title,headRefName` returned `[]`.
- `git ls-remote --heads origin` returned only `refs/heads/main`.
- All 15 existing task folders under `docs/tasks/2026*` have `status: "verified"`.

## Open questions

- None blocking planning. Assumptions to document clearly in `plan.md`:
  - The install branch `rpi-kit/install-<version>` is kept and reused as the adoption task's `task_branch` (allowed because `task_branch` is not validated against `id`), and `install-rpi-kit` opens a draft PR that the adoption task reuses and marks ready only after Verify passes all checks in `scripts/check.sh`.
  - No new `task.yaml` schema field or `type` value is added; the adoption-task exception is a workflow/skill rule stating that only the first RPI adoption task may close Research, Plan, or Implement while project checks fail (with `rpi-check.sh` always passing and Verify requiring all checks in `scripts/check.sh` to pass).
  - Agents never create or push git tags (per `docs/DEVELOPMENT.md` "Releasing"); tagging `v0.3.1` happens after merge.

