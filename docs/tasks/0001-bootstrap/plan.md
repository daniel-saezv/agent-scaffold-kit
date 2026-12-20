---
status: approved
task: 0001-bootstrap
phase: plan
tool: copilot-cli
model: claude-sonnet-5.5
updated: 2026-12-20
---

# Plan: bootstrap rpi-kit

Goal: a minimal, vendor-neutral template for the RPI flow (Research → Plan → Implement). No tool-specific files or folders (no CLAUDE.md, .claude/, .codex/, .opencode/, .cursor/). Everything works by just reading files in the repo.

Current state: all files below exist as placeholders (`TODO`). Nothing is final until this plan is `status: approved`.

## Files

### AGENTS.md (≤ 80 lines)
Single source of rules. Sections:
1. Purpose: what the repo is and that RPI is the workflow.
2. Verification: `scripts/check.sh` is the definition of "done"; run it before finishing any phase.
3. Phases and artifacts: Research → `research.md`; Plan → `plan.md`; Implement → code + `log.md`.
4. State: lives in `docs/tasks/<NNNN-slug>/`, never in the tool's memory or task list.
5. Before each phase, read `.agents/skills/rpi-<phase>/SKILL.md`.
6. If the tool has a plan mode, its output is saved to `plan.md`.
7. Nothing is implemented unless `plan.md` has `status: approved`.
8. Non-interactive mode: write the plan and stop.
9. Artifact frontmatter spec (status draft|approved|done, task, phase, tool, model, updated) and how to start a new task (copy `_template`, next number).

### README.md
A few lines: (a) create a project via "Use this template" / clone and remove history; (b) start a task from any agent: copy `docs/tasks/_template` to `docs/tasks/NNNN-slug/` and prompt "Read AGENTS.md and run the research phase for task NNNN-slug"; (c) run `scripts/check.sh`.

### .agents/skills/rpi-research/SKILL.md
Agent Skills standard. Frontmatter: `name: rpi-research`, `description` (what + when to use). Body: Inputs (task goal, existing code/docs), Steps (explore read-only, record findings with file references, list open questions), Output (`research.md`, status draft→done), Exit criteria (findings cite files, open questions listed, no code changed).

### .agents/skills/rpi-plan/SKILL.md
Frontmatter `name: rpi-plan` + description. Inputs: `research.md`. Steps: define scope, file-by-file changes, verifiable acceptance criteria, risks; save to `plan.md` with `status: draft`; stop for human approval. Output: `plan.md`. Exit: criteria are objectively checkable, `check.sh` covers them where possible, status set to draft awaiting approval.

### .agents/skills/rpi-implement/SKILL.md
Frontmatter `name: rpi-implement` + description. Inputs: `plan.md` with `status: approved`. Steps: verify approval (otherwise stop), implement in small steps, append to `log.md`, run `scripts/check.sh`, mark `plan.md` done. Output: code + `log.md`. Exit: check.sh passes, all acceptance criteria met, deviations logged.

### docs/tasks/_template/{research,plan,log}.md
Each has the frontmatter skeleton (status: draft, task, phase, tool, model, updated) and the section headings for its phase (research: Question/Findings/Open questions; plan: Goal/Files/Acceptance criteria/Risks; log: dated entries of actions, deviations, check results).

### scripts/check.sh
POSIX `sh`, no dependencies, `set -eu`, exits non-zero on failure. Template version validates: required files exist; every artifact in `docs/tasks/**/` (and `_template`) has frontmatter with all six keys; `status` ∈ {draft, approved, done}; each SKILL.md has `name` and `description`, and `name` matches its directory. Prints each failure and a final OK/FAIL. Contains a marked section "Project checks" where tests and lint are added per project.

## Acceptance criteria
1. `sh scripts/check.sh` exits 0 on the finished repo.
2. Removing any required file, or setting `status: foo` in any artifact, makes it exit non-zero.
3. `dash scripts/check.sh` (strict POSIX shell) runs without bashisms.
4. `AGENTS.md` ≤ 80 lines and mentions all eight rules listed above.
5. `grep -rIil -E 'claude|codex|opencode|cursor' .` outside `docs/tasks/0001-bootstrap/` finds nothing, and no tool-specific dirs exist.
6. Each SKILL.md has `name`/`description` frontmatter and Inputs, Steps, Output, Exit criteria sections.
7. All files under `docs/tasks/` have the six frontmatter keys.
8. README.md is ≤ 25 lines and covers creating a project and starting a task.

## Out of scope
CI config, language-specific tooling, tool-specific integrations.
