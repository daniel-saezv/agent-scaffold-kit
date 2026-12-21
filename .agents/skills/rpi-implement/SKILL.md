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

1. Run the preflight in the "Preflight and closeout" section of `.agents/rpi/WORKFLOW.md`, check out the task branch, and run `sh scripts/rpi-sync-check.sh --base <base_branch> --task <task_branch>`. If `TASK_REMOTE` is `indeterminate`, report `TASK_REMOTE_REASON` instead of claiming it is out of sync or falsely blocking.
2. Check the approval gate (the "Approval gate" section of the workflow):
   - If `task.yaml` is at `plan` / `draft` and the human approved `docs/tasks/<id>/plan.md` by name in this session, set `phase: "implement"`, `status: "approved"`, `approved_by`, and `approved_at`, and quote the approval message in `log.md`.
   - If `task.yaml` is already at `implement` / `approved`, confirm that `plan.md` has no content edits since the approval (check its git history while the task branch is open). An edit means returning to the plan through the scope-change procedure in `.agents/skills/rpi-plan/SKILL.md`.
   - Otherwise, stop without changing files.
3. Sync the open task branch from `base_branch` using the `sh scripts/rpi-sync-check.sh --base <base_branch> --task <task_branch>` output:
   - If `BASE_SYNC=in_sync`: no merge needed.
   - If `BASE_SYNC=indeterminate`: report `BASE_SYNC_REASON` as indeterminate in `log.md`; never claim the branch is out of sync or falsely block implementation.
   - If `BASE_SYNC=moved`: inspect the upstream diff (`git diff "$MERGE_BASE..$BASE_OID" -- <planned-files>` when planned files appear in `CHANGED_FILE`). Reopen the plan via the scope-change procedure in `.agents/skills/rpi-plan/SKILL.md` only if the upstream change actually affects the plan's work items or acceptance criteria. Otherwise, merge `FETCH_HEAD` into the task branch (never rebase or force-push the open task branch) and run the check. This open-branch synchronization does not restrict the PR merge strategy used to merge the task branch into the base branch.
4. Check ownership: change only the files the plan names for the work items in scope, and framework-owned paths (the "Framework changes and ownership" section of the workflow) only when the plan is a dedicated workflow task. If an unplanned file must change, or the plan is wrong or incomplete, stop and apply the scope-change procedure.
5. Handle human requests received during Implement. A request is a defect fix only if the approved plan with its amendments applied already requires the requested behavior, so the code is what misses it. If the request contradicts the plan or any of its ACs, or adds behavior the plan does not describe, change no files. Tell the human which work item or AC IDs it conflicts with, and state that confirming returns the task to `plan` / `draft` and invalidates approval. If the human confirms, apply the scope-change procedure in `.agents/skills/rpi-plan/SKILL.md`, logging the quoted request as its trigger; the amended plan needs fresh approval naming `docs/tasks/<id>/plan.md`. If the human withdraws the request, the task stays at `implement` / `approved` unchanged. If you cannot tell whether the plan already requires the behavior, ask the human and change no files until answered.
6. Implement the work items in scope in dependency order. If the plan or the human limits the session (for example, one work item per session), implement only that. For a `spike`, write `docs/tasks/<id>/report.md` with no production edits outside `docs/tasks/<id>/` (keep any disposable prototype isolated under `docs/tasks/<id>/prototype/` or discard it outside the repo). For an `epic`, create/coordinate child tasks on their own branches and PRs and log them in the epic's `log.md` rather than implementing child changes on the epic branch. Each implementing session sets `implement_tool` / `implement_model` to its own values in `task.yaml`, overwriting earlier ones (`unknown` or `unspecified` when not available).
7. Add a `log.md` entry for each work item and each defect-loop entry: the work item and its AC IDs, the preflight and sync results, the actions, every deviation with its reason, and the check results. Each such entry has one `- Implemented by: <tool> / <model>` line per tool and model pair that changed files under it, including a delegated sub-agent or a second tool used to write code (each as its own pair); no other log entry type uses this marker. Defect-loop entries also record `Automatic repair cycle: N of 2` when automatic. A defect is behavior the approved plan with its amendments applied already requires but the code misses; if one is found in earlier work of this phase while the plan is still correct, fix it, and log it as a defect loop entry with its own `- Implemented by:` line. A human request is handled as a defect only under this test (step 5).
8. Close out as in the "Preflight and closeout" section of the workflow: run `sh scripts/check.sh` (or `sh scripts/rpi-check.sh` for the adoption task only while project checks fail), commit only the changes owned by this work item, and push the task branch to the existing draft pull request. Do not open another pull request or mark it ready.
9. After the final implementation push, follow the automatic Verify handoff below. Report the commit hash and push outcome; commit hashes are informative references only.

## Automatic Verify handoff

After all work items are pushed:

- If subagents are supported, immediately start `rpi-verify` in a fresh context and wait for its result. Provide the task ID, branch, and task/instruction file paths only; the verifier reads the branch itself. Do not pass implementation context, summaries, claims, or conclusions.
- Otherwise, stop and give the human this exact prompt to start in a new session: `On branch <task_branch>, perform RPI Verify for task <id>. Read AGENTS.md, .agents/rpi/WORKFLOW.md, .agents/skills/rpi-verify/SKILL.md, task.yaml, and the approved plan with amendments. Inspect the branch diff and files yourself; do not rely on implementation conversation, summaries, commit messages, or PR claims as evidence. Run the required checks and follow the Verify skill. Do not fix implementation code.`
- On `PASS`, stop; Verify alone publishes the evidence and marks the PR ready. On `FAIL`, follow the verifier's recorded route without editing or reinterpreting its report. Repair code only when the approved plan already requires the behavior.
- Record each automatic repair as `Automatic repair cycle: N of 2` in its defect-loop log entry. Count these markers since the latest `Approval:` entry. After each repair push, start a new fresh Verify. If two cycles are already used, the plan needs changes, or Verify is blocked, stop and ask the human what to do; do not start another repair or change phases without the required human decision. A new named approval starts a new count.

## Output

- Code and documentation changes that match the approved plan.
- `docs/tasks/<id>/log.md` with the approval quote and one entry per work item.
- `docs/tasks/<id>/task.yaml` at `implement` / `approved` with approval and implement attribution.

## Exit criteria

- `sh scripts/check.sh` exits 0 (or `sh scripts/rpi-check.sh` for the adoption task only while project checks fail).
- Only planned files changed, and every deviation is logged with its reason.
- No human request that contradicts or extends the plan was applied in this phase.
- The commit is pushed to the task branch, and the pull request is still a draft.
