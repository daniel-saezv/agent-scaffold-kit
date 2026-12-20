# Project

This repository uses the vendor-neutral **Research → Plan → Implement → Verify** (RPI) workflow. Read `AGENTS.md` and `.agents/rpi/WORKFLOW.md` before starting work.

## Workflow and phase delivery

All task state lives under `docs/tasks/<id>/`, with `task.yaml` as the only structured state file and prose-only Markdown (`research.md`, `plan.md`, `log.md`, `verify.md`) without frontmatter.

1. **Research (`research` / `draft`)** — Explore the codebase, record findings and overlapping open tasks or PRs, commit, and push.
2. **Plan (`plan` / `draft`)** — Write or revise `plan.md`, open or reuse a draft pull request, record its reference, push, report, and wait for explicit named human approval.
3. **Implement (`implement` / `approved`)** — Record the approval, sync with the base branch, implement only planned files, log each work item, check, commit, and push to the same draft pull request.
4. **Verify (`verify` / `approved` → `verify` / `verified`)** — Independently verify each acceptance criterion against the synced branch, record the evidence table and verdict in `verify.md`, and mark the pull request ready only after every criterion passes (or a valid `trivial` skip is recorded).

`verified` is the final task-branch status; merging to the base branch completes the task with no follow-up bookkeeping pull request.

The workflow supports merge commits, squash merges, and rebase merges. State and evidence needed after merge live in files under `docs/tasks/<id>/`, while commit hashes are informative references only.

## Task IDs

Start a task by copying `docs/tasks/_template/` to `docs/tasks/<YYYYMMDD-slug>/` using today's date and a lowercase alphanumeric slug separated by single hyphens. On a collision, pick a new short random suffix. Never derive IDs sequentially from other tasks; there is no task registry.

Version 0.2.0 upgrades schema-1 task states to schema 2 by adding blank `plan_review_tool` and `plan_review_model` fields while preserving prior task values. The upgrade stages migrations before writing, rejects symlinked task paths, supports retries over mixed schema states, and records the installed version after migrations complete.

## Ownership

Framework upgrades replace only framework-owned paths and never overwrite project files:

- **Framework-owned (replaced on upgrade):** `.agents/rpi/`, `.agents/skills/rpi-research/`, `.agents/skills/rpi-plan/`, `.agents/skills/rpi-implement/`, `.agents/skills/rpi-verify/`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, and `scripts/test-rpi-check.sh`.
- **Project-owned (never overwritten or removed on upgrade):** `AGENTS.md`, `scripts/check.sh`, and real `docs/tasks/<id>/` folders.
- **Exported seeds (not upgrade targets):** `AGENTS.md`, `README.md`, and `scripts/check.sh` are provided on fresh export only. `.agents/rpi/export-paths.txt` is an export allowlist, not permission to overwrite existing project files.

## Checks and git hooks

Run `sh scripts/check.sh` before finishing any phase or opening a pull request (only the first adoption task may close Research, Plan, or Implement while project checks fail, with `sh scripts/rpi-check.sh` always passing and Verify requiring every check; see `.agents/rpi/WORKFLOW.md`). `scripts/check.sh` runs the framework workflow check (`scripts/rpi-check.sh`) and then any project-specific checks added under its `Project checks` section. Add project-specific test, lint, typecheck, and build commands inside `scripts/check.sh`.

Enable the framework-owned `pre-push` hook locally so direct pushes (including deletions) to the resolved remote base branch are blocked and `scripts/rpi-check.sh` runs on other pushes:

```sh
git config core.hooksPath .agents/rpi/hooks
```

Host enforcement such as branch protection or required CI is optional and never assumed. If your host supports them, you may optionally run `sh scripts/check.sh` in CI on pull requests as an additional check.
