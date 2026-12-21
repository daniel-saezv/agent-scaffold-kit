# REWORK.md

Read this when a task has to go back or cannot go on: a Verify `FAIL`, a blocked Verify, a plan that must change, a request during Implement that may change the plan, or a defect found after merge. Every stop here is a stop point in "Who drives" in `WORKFLOW.md`.

## Going back

Before any move back to `implement` / `approved` or `plan` / `draft`:

1. If the pull request was marked ready, return it to draft.
2. Invalidate the verification state: clear `verify_tool`, `verify_model` and `verify_skipped_reason`.
3. Before removing `verify.md`, record in `log.md` the failing report's commit hash (informative reference) and the route with its reason.

## Code route

Use it when the code misses behaviour that the approved plan, with its amendments applied, already requires. That is a defect.

1. Do "Going back".
2. Set `implement` / `approved` on the same branch and pull request. Approval stays.
3. Log the defect in `log.md`.
4. Fix the code. The fix gets its own `log.md` entry with its own `- Implemented by: <tool> / <model>` line.
5. Add `Automatic repair cycle: N of 2` to that entry when the repair is automatic.
6. Push, then run a fresh Verify.

A defect found in earlier work of the same Implement phase, while the plan is still correct, is fixed and logged the same way.

Repair limit:

- At most two automatic repair cycles follow one approval, so Verify runs at most three times.
- Count the `Automatic repair cycle:` markers in `log.md` after the latest `Approval:` entry. The markers are a count, not evidence.
- A new approval starts a new count.
- With two cycles used, stop.

## Plan route

Use it when the plan is wrong or incomplete, the scope changes, an approved plan was edited, or a change on the base branch affects the plan's work items or acceptance criteria.

1. Run the preflight in "Always" in `WORKFLOW.md`.
2. Recheck overlapping work, and check ownership of any new path.
3. If the findings change, append a dated `## Addendum (YYYY-MM-DD): <topic>` to `research.md` and leave earlier findings as they are. Otherwise write `no research impact` in this round's log entry.
4. Edit the plan:
   - Never approved: rewrite the affected sections in place.
   - Approved: do "Going back", set `plan` / `draft`, clear `approved_by`, `approved_at` and the implement attribution, then amend as in "Amending an approved plan".
5. Redo the self-review of the Plan skill.
6. Record in `log.md` the quoted scope-change request (when it is a request) and what changed.
7. Run the check, commit, push to the same draft pull request, report, and stop for a fresh approval.

From Verify, the plan route writes no failing `verify.md` and records no `FAIL`.

## Amending an approved plan

- `## Acceptance criteria` always holds the current set: remove retired IDs, add new ones. Never reuse an ID.
- Record the delta in a dated subsection of `## Amendments`: what changes, the affected work items and files, the added criteria, and each retired ID with its reason.
- Leave the rest of the approved body unchanged.
- Where an amendment changes another part of the approved body, the amendment wins. Implement and Verify read the plan with its amendments applied.
- Record the amendment's self-review in a `#### Self-review` subsection inside it. The approved `## Self-review` stays unchanged.
- The amendment self-review checks:
  - the approved body outside `## Acceptance criteria` and `## Amendments` is unchanged since the approval commit (`git diff`);
  - `## Acceptance criteria` equals the approved set minus retired IDs plus added IDs, with no ID reused;
  - every overridden part of the body is named in the amendment, and no unchanged work item names a retired criterion;
  - Coverage and Consistency pass on the plan with its amendments applied.

## Verify FAIL

1. Run the check, then commit and push the failing report at `verify` / `approved`. The pull request stays a draft.
2. Never fix code, edit the plan body, or reinterpret the result.
3. If the repair limit is reached, keep the pushed report and stop.
4. Otherwise, in a second commit, do "Going back", remove `verify.md`, and choose a route:
   - Code misses a correct plan: "Code route". Verify runs again after the fix.
   - Plan wrong, incomplete, edited after approval, or a planned file changed upstream: "Plan route".
5. Run the check, commit, push, report the verdict and push outcome, and stop.

Repair only behaviour the approved plan requires. A plan change or a blocker stops the loop.

## Verify blocked

Verify is blocked when data it needs cannot be obtained: the remote or the pull request host fails, the sync check reports `indeterminate`, a command cannot run for a reason outside the task, or a criterion the plan does not mark `Human check (<reason>): ` cannot be observed in this environment (never record it as `HUMAN`).

1. Retry the failing operation once.
2. If it still fails, write no verdict and no `verify.md`, and change neither `task.yaml` nor the pull request.
3. Discard this run's uncommitted changes to the task folder.
4. Report the exact command or request and its error output, and stop.

Blocked is not `FAIL` and starts no move back. Run Verify again once the blocker is resolved.

## Remote result

After its last push, Verify observes whatever the hosting platform reports for the pull request—checks, statuses, and anything preventing merge. Assume no specific platform, check set, merge requirement, or trigger timing; in particular, some checks only run once a pull request is no longer a draft.

Verify never fixes code, commits, settings, or pull requests.

- **Pending checks.** Wait in bounded intervals with a clear time limit so waiting never blocks indefinitely. If the limit expires before checks settle, treat the remote state as unobservable.
- **Unobservable remote state.** When the host is unreachable, access or tooling is missing, the status is unknown, or the wait bound expires, handle it as "Verify blocked". Never report unobservable state as `PASS`.
- **Code- or commit-fixable failure.** When a reported check or merge blocker can be fixed within the task's code or commits, do "Going back" (returning a ready pull request to draft) and take "Code route" with the failure evidence inside the existing `Automatic repair cycle: N of 2` limit. If two cycles are already used, stop.
- **Human-required blocker.** When a blocker requires a person—permissions, repository settings, approvals, commit signing, or anything else outside the task—do not enter the repair loop and do not set `status: "verified"`. Report the exact blocker, ask a precise question, and stop.
- **Clean result.** Only when the observed remote result for the last push has no failing checks and no unresolved merge blockers (or the platform reports no checks/requirements for it) is the task done.

## Requests during Implement

A request received during Implement is a defect fix only if the approved plan, with its amendments applied, already requires the requested behaviour. Then take "Code route".

If the request contradicts the plan or any criterion, or adds behaviour the plan does not describe:

1. Change no files.
2. Name the work items or criteria it conflicts with.
3. Say that confirming it returns the task to `plan` / `draft` and invalidates approval.
4. If confirmed, take "Plan route" with the quoted request as its trigger. The amended plan needs a fresh approval naming `docs/tasks/<id>/plan.md`.
5. If withdrawn, the task stays at `implement` / `approved` unchanged.

If it is unclear whether the plan already requires the behaviour, ask, and change no files until answered.

## After merge

A defect found after merge, or outside the task's scope, starts a new task and pull request.
