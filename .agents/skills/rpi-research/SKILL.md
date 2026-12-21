---
name: "rpi-research"
description: "Run the read-only Research phase of the RPI workflow: create or resume docs/tasks/<id>/, record findings and overlapping work in research.md, then commit and push the task branch. Use when starting a task or investigating code, docs, and open questions before planning."
---

# RPI Research

## Inputs

- The task goal or question from the human.
- `.agents/rpi/WORKFLOW.md` (rules for IDs, `task.yaml`, lifecycle, preflight, and closeout) and `AGENTS.md`.
- The repository, its base branch, and its open pull requests.

## Steps

1. Run the preflight in the "Preflight and closeout" section of `.agents/rpi/WORKFLOW.md`.
2. For a new task, follow the "Starting a new task and IDs" section of the workflow: resolve the base branch from the remote, copy `task.yaml`, `research.md`, `plan.md`, and `log.md` from `docs/tasks/_template/` to `docs/tasks/<id>/` (leaving `verify.md` out until Verify, when it is created from the template), create the task branch, and fill `task.yaml` with `phase: "research"`, `status: "draft"`, the base and task branches, and `research_tool` / `research_model`. For an existing task, check out its `task_branch` and run `sh scripts/rpi-sync-check.sh --base <base_branch> --task <task_branch>`; if `TASK_REMOTE` or `BASE_SYNC` is `indeterminate`, report the reason and never claim it is out of sync.
3. Check ownership: if the question touches framework-owned paths (the "Framework changes and ownership" section of the workflow), confirm this is a dedicated workflow task. If it is not, record the framework change as a separate task in `## Open questions` instead of planning it here.
4. Explore read-only. Write only inside `docs/tasks/<id>/`; do not edit source code, configuration, or framework files.
5. Answer the question in `## Findings`, citing file paths (and lines where useful) for every factual finding. For a `spike`, frame the question and disposable-prototype boundary (none vs. isolated under `docs/tasks/<id>/prototype/`). For an `epic`, identify decomposition boundaries and candidate non-epic child tasks.
6. Check overlapping work: list open pull requests, pushed `task/*` branches, and other open task folders (identified strictly from `task.yaml` with `status` not `"verified"`) that touch the paths this task is likely to change. Do not read `research.md`, `plan.md`, `log.md`, or `verify.md` of `verified` task folders unless the human explicitly references a finished task or an `epic` inspects its listed children. Under `## Overlapping work`, list each overlap with its paths, or write `none` when the check ran and found nothing, or `unavailable` with the reason when it could not run (for example, no access to pull requests). Never write `none` for a check that did not run.
7. List unknowns, assumptions, and decisions for the human under `## Open questions`.
8. Close out as in the "Preflight and closeout" section of the workflow: run `sh scripts/check.sh` (or `sh scripts/rpi-check.sh` for the adoption task only while project checks fail), commit only the task folder, push only the task branch, and report the commit hash as an informative reference only, the push outcome, and the overlap result.

## Output

- `docs/tasks/<id>/task.yaml` at `research` / `draft` with research attribution.
- `docs/tasks/<id>/research.md` (prose only) with `## Question`, `## Findings`, `## Overlapping work`, and `## Open questions`.

## Exit criteria

- Every factual finding cites file paths.
- `## Overlapping work` says `none`, `unavailable` with a reason, or lists each overlap.
- No files outside `docs/tasks/<id>/` changed.
- `sh scripts/check.sh` exits 0 (or `sh scripts/rpi-check.sh` for the adoption task only while project checks fail), and the commit is pushed to the task branch.
