---
name: "rpi-verify"
description: "Run the Verify phase of the RPI workflow: independently check each acceptance criterion of an approved docs/tasks/<id>/plan.md against the synced branch, record the evidence table and verdict in verify.md, and alone mark the pull request ready after every criterion passes. Never fixes code. Use after Implement hands off."
---

# RPI Verify

## Inputs

- `docs/tasks/<id>/task.yaml` and the approved `docs/tasks/<id>/plan.md`, read with its amendments applied: where `## Amendments` changes any part of the approved body, the amendment takes precedence. `## Acceptance criteria` holds the current set.
- The task branch diff against the base branch (`git diff origin/<base_branch>...HEAD`).
- `.agents/rpi/WORKFLOW.md`.
- Not evidence: claims in `log.md`, in commit messages, or in the pull request. Read `log.md` only to collect implementation attribution and `Automatic repair cycle: N of 2` markers since the latest `Approval:` entry; neither is evidence.

## Independence

- Automatic Verify runs in a fresh subagent context. Read the task state, approved plan, workflow, Verify skill, and current branch yourself; do not use implementation conversation, summaries, claims, commit messages, or PR claims as evidence. A separate tool or model provider is preferred when available.
- Record `verify_tool` / `verify_model` in `task.yaml` (`unknown` or `unspecified` when not available).
- Compare this verifier with every collected implementing pair. If this session also implemented the task, or shares a session, tool, or model with any of them, say so on the `Session:` line of `verify.md`.

## Steps

1. Run the preflight in the "Preflight and closeout" section of `.agents/rpi/WORKFLOW.md`, check out the task branch, and run `sh scripts/rpi-sync-check.sh --base <base_branch> --task <task_branch>`. If `TASK_REMOTE` is `indeterminate`, report `TASK_REMOTE_REASON` under `## Blocked` rather than claiming it is out of sync or `FAIL`.
2. Check the entry state: `task.yaml` is at `implement` / `approved` (or `verify` / `approved` when re-running), approval is recorded, and `plan.md` has no content edits since the approval (check its git history while the task branch is open). An edited plan takes the plan route in step 7.
3. Check base sync from `sh scripts/rpi-sync-check.sh --base <base_branch> --task <task_branch>`. A moved base is never a failed verification (`FAIL`):
   - If `BASE_SYNC=in_sync`: proceed.
   - If `BASE_SYNC=indeterminate`: report `BASE_SYNC_REASON` under `## Blocked`; never claim it is out of sync or `FAIL`.
   - If `BASE_SYNC=moved`: inspect the upstream diff (`git diff "$MERGE_BASE..$BASE_OID" -- <planned-files>` when planned files appear in `CHANGED_FILE`). If the upstream change actually affects the plan, return to `plan` / `draft` (clear `approved_by`, `approved_at`, and implement attribution, and log the reason) without writing a failing `verify.md` or recording `FAIL`. Otherwise, stop without changing files, writing `verify.md`, or invalidating approval, and report that Implement should merge the moved base.
4. Trivial skip: if `type` is `trivial` and `verify_skipped_reason` is nonblank, write no report. Set `phase: "verify"` and `status: "verified"`, leave the verify attribution blank, close out, then publish the skip reason in the pull request and mark it ready. No other type can skip Verify.
5. Check every `- AC-N` line in `plan.md` independently, before changing any file:
   - Choose a method from the criterion, the plan, and the diff. For a `spike`, check ACs against `docs/tasks/<id>/report.md` and inspect the branch diff to confirm no production files changed outside `docs/tasks/<id>/` (only `docs/tasks/<id>/prototype/` when declared disposable). For an `epic`, confirm every listed child is non-`epic` and `verified` with a non-skipped `verify.md` on its own branch and PR, and verify epic-level ACs against the completed children.
   - Run every checkable command yourself, at least `sh scripts/check.sh` (every check must pass, including for the adoption task), and every command the plan names (for example `sh scripts/test-rpi-check.sh` and `dash scripts/test-rpi-check.sh` when the plan lists them for a criterion).
   - If the task introduces a check or guard, exercise that check or guard against this task branch itself and record the result.
   - For file-review criteria, cite `path:line`.
   - Record the actual output or a concise reference to it.
   - `FAIL` means the criterion was checked and is not met. Data that cannot be obtained is not a `FAIL`; see `## Blocked`.
6. Set `phase: "verify"` (status stays `approved`), record the verifier attribution, and write `docs/tasks/<id>/verify.md` from the template: the verifier, the `Session:` disclosure, the synced revision as an informative reference only, one `Implemented by:` line listing every distinct implementing pair from the collected `log.md` markers in first-appearance order separated by `; ` (for older entries without the marker, use the tool and model that entry names, or `unknown` when missing), one `AC ID | Method | Evidence | Result` row per defined AC ID, and `Overall verdict:` (`PASS` only if every Result is `PASS`).
7. Close out by result:
   - **All `PASS`:** set `status: "verified"`, run `sh scripts/check.sh`, commit, and push. Only after the push, put the evidence table in the pull request description and mark the pull request ready. Verify is the only phase that makes the pull request ready.
   - **Any `FAIL`:** run the check, then commit and push the failing report at `verify` / `approved`, preserving the failing evidence in git history for this attempt. The pull request stays a draft. Never fix code or edit the plan body. Before removing `verify.md`, preserve the failing report's verifier, session, informative revision, evidence table, overall verdict, and route/reason in `docs/tasks/<id>/log.md`. If the automatic loop is at its cap, keep the pushed report at `verify` / `approved` and stop for a human decision; otherwise follow the "Backward transitions and defect loop" section in a second commit: remove `verify.md`, clear `verify_tool`, `verify_model`, and `verify_skipped_reason`, and choose the route:
     - **Code misses a correct plan:** set `implement` / `approved` and log the defect in `log.md` for Implement to fix. Verify runs again after the fix.
     - **Plan is wrong, incomplete, edited after approval, or a planned file changed upstream:** set `plan` / `draft`, clear `approved_by`, `approved_at`, and the implement attribution, and log the reason. The next Plan round records the amendment and waits for fresh named approval.
     - **Automatic loop:** read only the `Automatic repair cycle: N of 2` markers since the latest `Approval:` entry to count completed repair cycles (not as evidence). If fewer than two have been used and the approved plan requires the failing behavior, route to Implement; after the repair is pushed, start a fresh Verify context. Plan changes and blockers also stop for a human; do not reinterpret a `FAIL` to continue.
   - Run the check, commit, push, report the verdict, the commit hashes as informative references only, and the push outcome, then stop.

## Blocked

Verify is blocked when data it needs cannot be obtained: for example, the remote or the pull request API is unreachable or returns an error, or a command cannot run for a reason outside the task. Retry the failing operation once. If it still fails:

- Write no verdict and no `verify.md`, and do not change `task.yaml` or the pull request. Discard any uncommitted changes this run made to the task folder.
- Report the exact blocker (the command or request and its error output), then stop.

Blocked is not `FAIL`: it starts no backward transition. Run Verify again once the blocker is resolved. If pushing or a pull request operation fails during closeout, follow the "Preflight and closeout" section of the workflow: keep the local commit, report the exact error, and stop.

Results bind to the synced revision recorded in `verify.md`; the revision is an informative reference only. Any later code change needs a new Verify run.

## Output

- `docs/tasks/<id>/verify.md` with the evidence table and overall verdict, or a published `trivial` skip reason.
- `docs/tasks/<id>/task.yaml` at `verify` / `verified`, or returned to Implement or Plan with failing evidence preserved in `docs/tasks/<id>/log.md` before `verify.md` is removed.
- On success, the evidence table in the pull request description and the pull request marked ready.

## Exit criteria

- `sh scripts/check.sh` exits 0 at every pushed commit.
- `status: "verified"` only when every Result is `PASS` or a valid `trivial` skip applies.
- No code or plan content was changed by the verifier.
