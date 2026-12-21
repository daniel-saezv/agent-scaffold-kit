---
name: "rpi-research"
description: "Run the read-only Research phase of the RPI workflow: create or resume docs/tasks/<id>/, record findings and overlapping work in research.md, then commit and push the task branch. Use when starting a task or investigating code, docs, and open questions before planning."
---

# RPI Research

## Entry

- A task goal or question.
- `.agents/rpi/WORKFLOW.md` and `AGENTS.md` are read.
- The repository, its base branch and its open pull requests are reachable.

## Steps

1. Run the preflight in "Always" in `WORKFLOW.md`.
2. For a new task, follow "Starting a task" in `WORKFLOW.md`.
3. For an existing task, run the sync check in "Always" in `WORKFLOW.md`.
4. For a new task, set in `task.yaml`: `phase: "research"`, `status: "draft"`, the branches, and `research_tool` / `research_model`.
5. If the question touches framework-owned paths outside a dedicated workflow task ("Always" in `WORKFLOW.md`), record that change as a separate task under `## Open questions` instead.
6. Explore read-only. Write only inside `docs/tasks/<id>/`.
7. Answer the question under `## Findings`. Cite file paths, and lines where useful, for every factual finding.
8. Check overlapping work: open pull requests, pushed `task/*` branches, and other open task folders that touch the paths this task is likely to change.
9. Under `## Overlapping work`, list each overlap, or write `none` when the check found nothing, or `unavailable` with the reason when it could not run. Never write `none` for a check that did not run.
10. Under `## Open questions`, list unknowns, assumptions and decisions to make.
11. Close out as in "Closeout" in `WORKFLOW.md`, committing only the task folder.
12. Include the overlap result in the report.

## Exit

- `task.yaml` is at `research` / `draft` with research attribution.
- `research.md` has `## Question`, `## Findings`, `## Overlapping work` and `## Open questions`.
- Every factual finding cites file paths.
- No file outside `docs/tasks/<id>/` changed.
- `sh scripts/check.sh` exits 0, and the commit is pushed to the task branch.
