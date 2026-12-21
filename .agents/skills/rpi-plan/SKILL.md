---
name: "rpi-plan"
description: "Run the Plan phase of the RPI workflow: write or revise docs/tasks/<id>/plan.md with overlapping work, work items, and acceptance criteria, self-review it, publish it in a draft pull request, and wait for an approval that names the plan. Plan changes before and after approval follow REWORK.md."
---

# RPI Plan

## Entry

- `docs/tasks/<id>/task.yaml` and `research.md`, or research skipped as `.agents/rpi/PROFILES.md` allows.
- `.agents/rpi/WORKFLOW.md` and `AGENTS.md` are read.
- The repository, its base branch and its open pull requests are reachable.
- A plan that must change, before or after approval, follows "Plan route" in `.agents/rpi/REWORK.md`.

## Steps

1. Run the preflight in "Always" in `WORKFLOW.md`.
2. Run the sync check in "Always" in `WORKFLOW.md`.
3. Base the plan on `research.md`.
4. In `task.yaml`, set `phase: "plan"`, `status: "draft"`, and `plan_tool` / `plan_model`.
5. If the tool has a plan mode, save its output to `docs/tasks/<id>/plan.md`.
6. Write `plan.md` from the template:
   - `## Goal`: the outcome, the scope, and the delivery branch and pull request.
   - `## Overlapping work`: repeat the overlap check of Research for the paths the plan changes. List each overlap, or write `none`, or `unavailable` with the reason.
   - `## Work items`: in dependency order, each with its files and the AC IDs it satisfies.
   - `## Acceptance criteria`: one `- AC-N: <criterion>` line per objectively checkable criterion, stated as observable behaviour: what is done or run, and what is then seen. State file content only for a criterion about a file.
   - A criterion this environment cannot observe is written `- AC-N: Human check (<reason>): <behaviour>`, the reason saying why. Starting the app, running commands or scripts, or calling the code is always possible, so it is never a reason. Verify records such a criterion as `HUMAN`, for the person to perform before merging.
   - `## Risks and out of scope`.
7. If `type` is not `change`, add what `.agents/rpi/PROFILES.md` requires.
8. If a planned path is framework-owned outside a dedicated workflow task ("Always" in `WORKFLOW.md`), take it out and propose a separate task.
9. Self-review the plan with the checks below, and record the result under `## Self-review`.
10. If an independent plan review ran, record its revision and findings in `log.md` (`.agents/rpi/PROFILES.md`).
11. Close out as in "Closeout" in `WORKFLOW.md`, committing the task folder.
12. Open a draft pull request from the task branch to the base branch, or reuse the open one. Never open a second one.
13. If the host has no draft pull requests, mark the pull request not ready in its title.
14. Record its reference in `pull_request` and close out again.
15. Report the pull request and the self-review counts with the closeout report, then stop ("Who drives" in `WORKFLOW.md`). Publishing is not approval.

An independent review is optional: "Independent plan review" in `.agents/rpi/PROFILES.md`.

### Self-review checks

Run them before every publication:

- **Dependencies:** every work item comes after the work items it depends on.
- **Non-circular:** no criterion depends on its own verification, on Verify running, or on the pull request becoming ready.
- **Coverage:** every requirement a work item states (each behaviour, file change or rule) is covered by a criterion that work item names. Record the mapping per work item, for example `WI-1: new step -> AC-1`. Add a criterion or drop the requirement. Every criterion is covered by a work item.
- **Consistency:** compare every pair of criteria, and each criterion with the work items and the `## Goal` decisions. Record every conflict, or state that none was found with the number of criteria checked. A conflict fails the check until it is resolved.
- **Observable:** for each criterion, record how it will be observed (the command, action or file to review), or that it is a human check and why this environment cannot observe it.
- **Size:** write down the number of work items, distinct repository files and criteria. If that is too much for one session, mark the check failing and propose separate plans or one work item per session.
- **Amendment:** after approval, also run the checks in "Amending an approved plan" in `.agents/rpi/REWORK.md`.

## Exit

- `plan.md` is prose with `## Goal`, `## Overlapping work`, `## Work items`, `## Acceptance criteria`, `## Risks and out of scope`, `## Self-review`, and `## Amendments` (a delta, only after approval).
- Every criterion is objectively checkable and has a unique `AC-N` ID.
- `## Self-review` has the coverage mapping for every work item, the consistency result, the observable result, and the three size counts.
- `task.yaml` is at `plan` / `draft` with plan attribution and the draft pull request in `pull_request`.
- If an independent plan review ran, its revision and findings are in `log.md`.
- `sh scripts/check.sh` exits 0, and the commits are pushed.
