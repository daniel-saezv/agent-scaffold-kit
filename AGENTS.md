# AGENTS.md

## 1. Purpose

`rpi-kit` is a minimal, vendor-neutral template for software tasks using the RPI workflow (**Research → Plan → Implement**). Everything works by reading and writing files in this repository; do not add tool-specific files, folders, or syntax.

## 2. Verification

`scripts/check.sh` is the definition of "done". Run `sh scripts/check.sh` before finishing any phase. If a check fails, fix the files rather than loosening the script.

## 3. Phases and artifacts

- **Research** → `docs/tasks/<NNNN-slug>/research.md`
- **Plan** → `docs/tasks/<NNNN-slug>/plan.md`
- **Implement** → code changes + `docs/tasks/<NNNN-slug>/log.md`

## 4. State

All task state lives in `docs/tasks/<NNNN-slug>/`. Never store task state in a tool's memory or internal task list.

## 5. Skills

Before starting each phase, read the corresponding skill file:

- `.agents/skills/rpi-research/SKILL.md`
- `.agents/skills/rpi-plan/SKILL.md`
- `.agents/skills/rpi-implement/SKILL.md`

## 6. Plan mode

If your tool provides a plan mode, save its output to `docs/tasks/<NNNN-slug>/plan.md`.

## 7. Approval gate

Nothing is implemented unless `docs/tasks/<NNNN-slug>/plan.md` has `status: approved`. If `plan.md` is missing or has any other status, stop and report it without modifying code.

## 8. Non-interactive mode

When running non-interactively without an approved plan, write `docs/tasks/<NNNN-slug>/plan.md` with `status: draft` and stop.

## 9. Artifacts and starting a new task

Every Markdown file under `docs/tasks/` must begin with YAML frontmatter containing these six keys:

```yaml
---
status: draft
task: NNNN-slug
phase: research
tool: <tool>
model: <model>
updated: YYYY-MM-DD
---
```

Allowed values:

- `status`: `draft` | `approved` | `done`
- `phase`: `research` | `plan` | `implement`
- `updated`: ISO date `YYYY-MM-DD`

To start a new task, copy `docs/tasks/_template/` to `docs/tasks/<NNNN-slug>/` using the next sequential 4-digit number, then run the research phase.
