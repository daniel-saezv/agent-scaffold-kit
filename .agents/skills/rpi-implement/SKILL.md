---
name: "rpi-implement"
description: "Run the Implement phase of the RPI workflow from an explicitly approved docs/tasks/<id>/plan.md: record the approval, sync with the base branch, change only planned files, log each work item, and push to the existing draft pull request. Use only after a human approves the plan by name."
---

# RPI Implement

## Inputs

- `docs/tasks/<id>/task.yaml`, the approved `docs/tasks/<id>/plan.md`, and `docs/tasks/<id>/log.md`.
- `.agents/rpi/WORKFLOW.md` and `AGENTS.md`.
- The existing draft pull request recorded in `pull_request`.

## Steps

1. Run the preflight in the "Preflight and closeout" section of `.agents/rpi/WORKFLOW.md`, check out the task branch, and confirm it matches its remote.
2. Check the approval gate (the "Approval gate" section of the workflow):
   - If `task.yaml` is at `plan` / `draft` and the human approved `docs/tasks/<id>/plan.md` by name in this session, set `phase: "implement"`, `status: "approved"`, `approved_by`, and `approved_at`, and quote the approval message in `log.md`.
   - If `task.yaml` is already at `implement` / `approved`, confirm that `plan.md` has no content edits since the approval (check its git history while the task branch is open). An edit means returning to the plan through the scope-change procedure in `.agents/skills/rpi-plan/SKILL.md`.
   - Otherwise, stop without changing files.
3. Sync with the open task branch from the base branch: fetch `base_branch` from the remote. If it moved past the task branch, list the files it changed since the merge base. If any of them is planned in `plan.md`, stop and apply the scope-change procedure in `.agents/skills/rpi-plan/SKILL.md`. Otherwise, merge the base branch into the task branch (never rebase or force-push the open task branch) and run the check. This open-branch synchronization does not restrict the PR merge strategy used to merge the task branch into the base branch.
4. Check ownership: change only the files the plan names for the work items in scope, and framework-owned paths (the "Framework changes and ownership" section of the workflow) only when the plan is a dedicated workflow task. If an unplanned file must change, or the plan is wrong or incomplete, stop and apply the scope-change procedure.
5. Implement the work items in scope in dependency order. If the plan or the human limits the session (for example, one work item per session), implement only that.
6. Record `implement_tool` / `implement_model` for this session (`unknown` or `unspecified` when not available).
7. Add a `log.md` entry for each work item: the work item and its AC IDs, the tool and model, the preflight and sync results, the actions, every deviation with its reason, and the check results. If a defect is found in earlier work of this phase while the plan is still correct, fix it, and log it as a defect loop entry.
8. Close out as in the "Preflight and closeout" section of the workflow: run `sh scripts/check.sh`, commit only the changes owned by this work item, and push the task branch to the existing draft pull request. Do not open another pull request and do not mark it ready.
9. Report the commit hash and push outcome; commit hashes are informative references only. Stay at `implement` / `approved`. When every work item is done, report that the task is ready for Verify, preferably in another session.

## Output

- Code and documentation changes that match the approved plan.
- `docs/tasks/<id>/log.md` with the approval quote and one entry per work item.
- `docs/tasks/<id>/task.yaml` at `implement` / `approved` with approval and implement attribution.

## Exit criteria

- `sh scripts/check.sh` exits 0.
- Only planned files changed, and every deviation is logged with its reason.
- The commit is pushed to the task branch, and the pull request is still a draft.
