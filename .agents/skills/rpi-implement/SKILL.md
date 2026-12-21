---
name: "rpi-implement"
description: "Run the Implement phase of the RPI workflow from an approved docs/tasks/<id>/plan.md: record the approval, sync with the base branch, change only planned files, log each work item, and push to the existing draft pull request. Use only after the plan is approved by name."
---

# RPI Implement

## Entry

- `docs/tasks/<id>/task.yaml`, `plan.md` read with its amendments applied, and `log.md`.
- `.agents/rpi/WORKFLOW.md` and `AGENTS.md` are read.
- The draft pull request recorded in `pull_request` exists.
- One of these holds, otherwise stop without changing files:
  - `task.yaml` is at `plan` / `draft`, and the plan was approved as "Who drives" in `WORKFLOW.md` says.
  - `task.yaml` is at `implement` / `approved`, and the git history of `plan.md` shows no content edit since the approval. An edit takes "Plan route" in `.agents/rpi/REWORK.md`.

## Steps

1. Run the preflight in "Always" in `WORKFLOW.md`.
2. Run the sync check in "Always" in `WORKFLOW.md`.
3. On a new approval, set `phase: "implement"`, `status: "approved"`, `approved_by` and `approved_at`.
4. On a new approval, add an `Approval:` entry to `log.md` that quotes it.
5. Set `implement_tool` / `implement_model` to this session's values, overwriting earlier ones (`unknown` or `unspecified` when not available).
6. Change only the files the plan names for the work items in scope.
7. Change framework-owned paths only in a dedicated workflow task ("Always" in `WORKFLOW.md`).
8. If an unplanned file must change, or the plan is wrong or incomplete, stop and take "Plan route" in `REWORK.md`.
9. Handle a request received during this phase as "Requests during Implement" in `REWORK.md` says.
10. Implement the work items in scope in dependency order. If the plan or the session limits the scope, for example to one work item, implement only that.
11. If `type` is not `change`, also follow `.agents/rpi/PROFILES.md`.
12. Record in `log.md`:
   - every deviation from the approved plan with its reason;
   - one `- Implemented by: <tool> / <model>` line per distinct tool and model pair that changed files, a delegated agent or second tool included. No other kind of entry uses this line.
13. Close out each work item as in "Closeout" in `WORKFLOW.md`, pushing to the existing draft pull request. Open no other pull request and do not mark it ready.
14. After the final push, start Verify with the fixed instruction in "Who drives" in `WORKFLOW.md`, adding nothing.
15. A Verify `FAIL` is handled by "Verify FAIL" and "Code route" in `REWORK.md`.

## Exit

- Only planned files changed, and every deviation is logged with its reason.
- `log.md` has the approval quote, any deviations with reasons, and `- Implemented by:` lines for each tool and model pair that changed files.
- `task.yaml` is at `implement` / `approved` with approval and implement attribution.
- No request that contradicts or extends the plan was applied.
- `sh scripts/check.sh` exits 0, the commits are pushed, and the pull request is still a draft.
