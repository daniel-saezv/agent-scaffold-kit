# WORKFLOW.md

Vendor-neutral workflow rules for **Research → Plan → Implement → Verify**. Everything works by reading and writing files in this repository; do not add tool-specific files, folders, or syntax.

## 1. Phases and artifacts

All task state lives under `docs/tasks/<id>/`. Never store task state in tool memory or internal task lists.

| Phase | Artifacts | Phase skill |
|---|---|---|
| Research | `docs/tasks/<id>/task.yaml`, `docs/tasks/<id>/research.md` | `.agents/skills/rpi-research/SKILL.md` |
| Plan | `docs/tasks/<id>/plan.md` | `.agents/skills/rpi-plan/SKILL.md` |
| Implement | code changes + `docs/tasks/<id>/log.md` | `.agents/skills/rpi-implement/SKILL.md` |
| Verify | `docs/tasks/<id>/verify.md` | `.agents/skills/rpi-verify/SKILL.md` |

For the full verification procedure, read `.agents/skills/rpi-verify/SKILL.md`.

## 2. Starting a new task and IDs

1. Resolve the remote base branch with `git ls-remote --symref origin HEAD`; do not assume `main`. A different target branch is allowed only if the human names it explicitly in chat and it is recorded in `plan.md`.
2. Copy `docs/tasks/_template/` to `docs/tasks/<YYYYMMDD-slug>/` using today's date and a lowercase alphanumeric slug separated by single hyphens.
3. On a collision, pick a new short random suffix. Never derive IDs sequentially from other tasks.
4. Create the task branch `task/<id>` from the up-to-date base branch at task start.
5. Record `base_branch` and `task_branch` in `task.yaml`. `task_branch` is not validated against `id`.

## 3. State file and Markdown format

`task.yaml` is the only structured task state. `research.md`, `plan.md`, `log.md`, and `verify.md` are prose-only Markdown with no YAML frontmatter.

### Flat subset syntax

- One top-level `key: "value"` per line, starting in column 1, with exactly one space after the colon.
- Keys start with a lowercase letter followed by lowercase letters, digits, or underscores.
- Values are double-quoted on one line with no backslashes, no control characters, nothing after the closing quote, and no inline comments. `""` is the empty value.
- Empty or space-only lines and comment lines starting with `#` in column 1 are allowed. A leading UTF-8 BOM and CRLF line endings are tolerated.
- Duplicate keys, indented lines, `---`/`...` document markers, anchors, aliases, block or flow lists, inline maps, block scalars, multiline values, and nested syntax are rejected.
- Skill frontmatter starts on line 1 with `---`, ends at the next `---`, and requires a nonblank `name` equal to the skill folder name and a nonblank `description`.

### Schema `"1"` keys

- Identity: `schema`, `id`, `type`, `status`, `phase`
- Attribution: `research_tool`, `research_model`, `plan_tool`, `plan_model`, `implement_tool`, `implement_model`, `verify_tool`, `verify_model`
- Skips: `research_skipped_reason`, `verify_skipped_reason`
- Approval: `approved_by`, `approved_at`
- Git and PR: `base_branch`, `task_branch`, `pull_request`
- Date: `updated`

For checker diagnostics or checker-rule changes, read `.agents/rpi/CHECKER.md`; do not keep the detailed rule registry routine.

Maintainer guidance: keep `WORKFLOW.md` at most 160 physical lines and each `.agents/skills/rpi-*/SKILL.md` at most 80 physical lines, counting frontmatter and blank lines. These budgets are guidance only; no checker rule enforces them.

## 4. Lifecycle

| `phase` / `status` | Entry and exit |
|---|---|
| `research` / `draft` | Explore, record findings and overlapping open tasks/PRs, commit, and push. |
| `plan` / `draft` | Write or revise the plan. Commit and push, open or reuse the draft PR, record it in a checked commit and push, report, then wait. |
| `implement` / `approved` | Record approval and quote it in `log.md`. Sync, implement and check, commit, and push to the same draft PR. |
| `verify` / `approved` | Sync again; independently produce and push verification evidence. A `FAIL` cannot make the PR ready. |
| `verify` / `verified` | All results are `PASS`, or the task has a valid `trivial` skip. Publish evidence and mark the PR ready after verification state is pushed. |

## 5. Plan mode

If your tool provides plan mode, save its output to `docs/tasks/<id>/plan.md`.

## 6. Approval gate

Nothing is implemented unless `docs/tasks/<id>/plan.md` is explicitly approved by a human naming it and `task.yaml` records `status: "approved"`, `approved_by`, and `approved_at`. Publishing a draft does not approve it. Editing an approved plan invalidates approval and requires a fresh named approval.

## 7. Backward transitions

Restore the PR to draft before a backward transition, invalidate verification attribution and skip reason, and preserve failing verification evidence before removing `verify.md`.

- **Code misses the plan:** Return to `implement` / `approved`, log the defect, keep approval, fix the code, and rerun Verify.
- **Plan is wrong or incomplete:** Return to `plan` / `draft`, clear approval and implement/verify attribution, amend `plan.md`, and wait for fresh named approval.

## 8. Preflight and closeout

Inspect staged, unstaged, and untracked changes before any phase or revision. If dirty, report paths and wait.

Run `sh scripts/check.sh` before finishing a phase or plan round. Commit only phase-owned changes on the task branch and push only the task branch. Report the commit and push outcome, then stop. On failure, retain the local commit and stop.

Enable the framework hook with `git config core.hooksPath .agents/rpi/hooks`.

## 9. Framework changes

Modify framework-owned files only in a dedicated workflow task. Framework-owned paths include `.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, and `scripts/test-rpi-check.sh`. Project-owned paths include `AGENTS.md`, `README.md`, `scripts/check.sh`, and real task folders.
