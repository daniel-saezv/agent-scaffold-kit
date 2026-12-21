# Plan: Finished-task context growth (0.4.1)

## Goal

Keep the agent context required to start new RPI work constant as completed tasks accumulate in `docs/tasks/`, without introducing archival migrations, deleting project-owned history, or weakening offline checker validation. This is a dedicated workflow task on `task/20261221-finished-task-context`, targeting `main` through one draft pull request, and releasing version `0.4.1` (issue #25).

Design decision: finished tasks (`status: "verified"`) stay in place under `docs/tasks/<id>/` so `RPI-EPIC-CHILD-VERIFIED` and audit history remain intact, while `.agents/rpi/WORKFLOW.md` and `.agents/skills/rpi-research/SKILL.md` explicitly forbid loading Markdown artifacts from `verified` tasks when starting work or checking overlap (except when the human names a task or an `epic` inspects its listed children). Overlap discovery checks open PRs, pushed `task/*` branches, and `task.yaml` `status` only.

## Overlapping work

None. `gh pr list --state open` returned `[]`, and `git ls-remote --heads origin 'task/*'` returned only `task/20261221-finished-task-context`. All pre-existing task folders on `main` are at `verify` / `verified` (`docs/tasks/*/task.yaml`).

## Work items

1. Add a concise rule to `.agents/rpi/WORKFLOW.md` stating that starting a new task or checking overlap does not load Markdown files from `verified` task folders (only `task.yaml` `status` is checked to identify open tasks, unless the human explicitly references a finished task or an `epic` inspects its listed children), keeping `WORKFLOW.md` within its 160-line budget. Files: `.agents/rpi/WORKFLOW.md`. **AC-1, AC-3.**
2. Update the overlap-check step in `.agents/skills/rpi-research/SKILL.md` to determine open task folders strictly from `task.yaml` (`status` not `"verified"`) and to avoid reading `research.md`, `plan.md`, `log.md`, or `verify.md` of `verified` task folders unless explicitly referenced by the human or an `epic` task, keeping the skill within its 80-line budget. Files: `.agents/skills/rpi-research/SKILL.md`. **AC-2, AC-3.**
3. Bump the kit version to `0.4.1` in `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, and `README.md`, and run the four verification suites (`sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, `sh scripts/test-upgrade.sh`). Files: `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md`. **AC-4, AC-5.**

## Acceptance criteria

- AC-1: `.agents/rpi/WORKFLOW.md` explicitly states that starting new work or checking overlap does not load Markdown files from `verified` task folders (except when explicitly referenced by the human or when an `epic` inspects its listed children), and remains within 160 physical lines.
- AC-2: `.agents/skills/rpi-research/SKILL.md` directs agents to identify open task folders from `task.yaml` (`status` not `"verified"`) and skip reading `research.md`, `plan.md`, `log.md`, and `verify.md` of `verified` tasks during overlap checks unless explicitly referenced by the human or an `epic`, and remains within 80 physical lines.
- AC-3: Existing task folders under `docs/tasks/` remain in place with no archive/deletion changes, and `scripts/rpi-check.sh` and `.agents/rpi/CHECKER.md` are unchanged.
- AC-4: `.agents/rpi/VERSION` contains `0.4.1`, `skills/install-rpi-kit/SKILL.md` has `Pinned version: 0.4.1`, and `README.md`'s `scripts/upgrade.sh` example uses `0.4.1`.
- AC-5: `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` all exit 0.

## Risks and out of scope

- Keeping finished tasks in place means `scripts/rpi-check.sh` still validates all retained `docs/tasks/*/` folders offline; bounding checker runtime or introducing a task archive/compaction layout is out of scope for `0.4.1` (can be pursued as a separate task if needed).
- Do not change task schema, checker rule IDs, or `CHECKER.md`.
- Do not modify `AGENTS.md` or `.agents/skills/rpi-plan/SKILL.md` (Plan already delegates overlap discovery to Research's procedure).

## Self-review

- **Dependencies:** WI-1 defines the workflow rule, WI-2 aligns the Research skill step with it, and WI-3 bumps the version and runs the full verification suites after the framework edits. No circular or backward dependencies.
- **Non-circular ACs:** All 5 ACs check concrete file contents, line budgets, unchanged files, version strings, or executable test commands; none depends on Verify running or PR readiness.
- **Coverage:**
  - WI-1: `WORKFLOW.md` rule against loading `verified` task Markdown (with human/epic exceptions) and 160-line budget -> AC-1; leaving task folders, checker, and `CHECKER.md` untouched -> AC-3.
  - WI-2: `rpi-research/SKILL.md` open-task discovery via `task.yaml` `status`, skipping `verified` task Markdown (with human/epic exceptions), and 80-line budget -> AC-2; leaving task folders, checker, and `CHECKER.md` untouched -> AC-3.
  - WI-3: `0.4.1` version bump in `VERSION`, `skills/install-rpi-kit/SKILL.md`, and `README.md` -> AC-4; running the four test suites -> AC-5.
  - Every AC (AC-1 through AC-5) is covered by at least one work item.
- **Consistency:** Checked all 10 pairs among AC-1..AC-5 against one another, the work items, and `## Goal`; no conflicts found.
- **Amendment:** Not applicable (pre-approval draft).
- **Size:** 3 work items, 5 distinct repository files, 5 ACs. Fits comfortably in one implementation and review session.

## Amendments
