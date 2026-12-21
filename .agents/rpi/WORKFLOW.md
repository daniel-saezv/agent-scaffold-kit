# WORKFLOW.md

The rules for **Research → Plan → Implement → Verify** (RPI). Everything works by reading and writing files in this repository; add no tool-specific files, folders or syntax.

## Phases

All task state lives in `docs/tasks/<id>/`, never in a tool's memory or task list. `task.yaml` is the only structured state; the Markdown files are prose without frontmatter.

| Phase | Writes | Skill |
|---|---|---|
| Research | `task.yaml`, `research.md` | `.agents/skills/rpi-research/SKILL.md` |
| Plan | `plan.md` | `.agents/skills/rpi-plan/SKILL.md` |
| Implement | code changes, `log.md` | `.agents/skills/rpi-implement/SKILL.md` |
| Verify | `verify.md` | `.agents/skills/rpi-verify/SKILL.md` |

## Always

- **Preflight.** Before any phase or revision, run `git status`. If anything is staged, unstaged or untracked, report the paths and wait without changing them.
- **Sync.** An existing task works on its `task_branch`. Run `sh scripts/rpi-sync-check.sh --base <base_branch> --task <task_branch>` and act on its output:
  - `indeterminate` (`TASK_REMOTE` or `BASE_SYNC`): report its `*_REASON` and never claim the branch is out of sync. In Verify it blocks ("Verify blocked" in `REWORK.md`); elsewhere it does not block.
  - `BASE_SYNC=in_sync`: nothing to merge; continue, in Verify too.
  - `BASE_SYNC=moved`: when `CHANGED_FILE` lists a planned file, inspect `git diff "$MERGE_BASE..$BASE_OID" -- <planned files>`. If the change affects the plan's work items or criteria, take "Plan route" in `REWORK.md`.
  - `BASE_SYNC=moved` without such an effect: Implement merges `FETCH_HEAD` and runs the check; Verify stops without changing files and reports that Implement should merge. A moved base is never a failed verification.
  - Never rebase or force-push an open task branch. This does not restrict how the pull request is merged.
- **Check.** `sh scripts/check.sh` passes at every closeout. If a check fails, fix the files, not the script.
- **Base branch.** Never commit or push to the base branch.
- **Approval gate.** Nothing is implemented until `task.yaml` records `status: "approved"`, `approved_by` and `approved_at` for an approval of the current `plan.md`, given as "Who drives" says. Publishing a draft is not approval. Any content edit to an approved plan cancels the approval ("Plan route" in `REWORK.md`).
- **Independent Verify.** Claims in `log.md`, commit messages or the pull request are not evidence. The verifier never fixes code or edits the plan, and a Verify result is never changed or reinterpreted.
- **Files, not history.** Anything needed after merge lives in `docs/tasks/<id>/`. Commit hashes are informative references only. Merge commits, squash merges and rebase merges all work.
- **Finished tasks.** `verified` is the final status. A `verified` task merged to the base branch is complete: there is no `done` status and no follow-up pull request.
- **Other tasks.** To find open tasks, read only the `status` in their `task.yaml`. Do not read Markdown from `verified` task folders unless the request explicitly references a finished task.
- **Framework files.** Change framework-owned paths only in a dedicated workflow task: `.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, `scripts/rpi-sync-check.sh` and `scripts/test-rpi-check.sh`.

## Lifecycle

| `phase` / `status` | Entry | Exit |
|---|---|---|
| `research` / `draft` | A task was started ("Starting a task"). | `research.md` holds cited findings, overlapping work and open questions; the check passes; committed and pushed. |
| `plan` / `draft` | Research is recorded, or skipped as allowed. | `plan.md` is written and self-reviewed; a draft pull request is open and recorded in `pull_request`; the check passes; pushed; waiting for approval. |
| `implement` / `approved` | The plan is approved and the approval is quoted in `log.md`. | Every work item in scope is implemented; deviations and `- Implemented by:` lines are in `log.md`; the check passes; pushed to the draft pull request; Verify starts. |
| `verify` / `approved` | Implement pushed its work, or Verify runs again. | `verify.md` has one evidence row per criterion. All `PASS` moves on; any `FAIL` follows "Verify FAIL" in `REWORK.md`. |
| `verify` / `verified` | Every Result is `PASS`, or Verify was skipped as allowed. | The checked state is pushed; then the evidence (or skip reason) is in the pull request, which is marked ready, and the remote result of the last push is observed ("Remote result" in `REWORK.md`). Final. |

## Who drives

This is the only section that says who acts.

- **Starting phases.** A person starts Research by giving a task. Plan follows in the same session, unless the research leaves an open question only the person can answer.
- **Approval.** A person approves the plan by naming `docs/tasks/<id>/plan.md` in the current session. Implement then records `approved_by` as `<handle> (<where approved>)`, `approved_at`, and a quote of the approval in `log.md`. Implement starts after that.
- **Verify.** After the final Implement push, Verify starts in a fresh subagent context when the tool supports subagents. Give it only the task ID, the branch and the file paths, never implementation context, summaries or claims, and wait for its result.
- **Verify without subagents.** Stop and give the person this prompt for a new session: `On branch <task_branch>, perform RPI Verify for task <id>. Read AGENTS.md, .agents/rpi/WORKFLOW.md, .agents/skills/rpi-verify/SKILL.md, task.yaml, and the approved plan with amendments. Inspect the branch diff and files yourself; do not rely on implementation conversation, summaries, commit messages, or PR claims as evidence. Run the required checks and follow the Verify skill. Do not fix implementation code.`
- **After Verify.** On `PASS`, stop only after Verify publishes the evidence, marks the pull request ready, and observes the remote result of its last push ("Remote result" in `REWORK.md`). On `FAIL`, follow the route Verify recorded ("Verify FAIL" in `REWORK.md`); an automatic repair starts a new fresh Verify.
- **Non-interactive mode.** Without an approved plan, write `plan.md` at `plan` / `draft`, commit, push only the task branch, report, and stop.
- **Stop points.** To stop is to commit, push, report, and then wait for a decision by a person. Stop:
  - after Research, when an open question needs the person's answer;
  - after the plan is published;
  - when Verify is blocked or the remote result is unobservable;
  - when a remote blocker requires a human;
  - when the repair limit is reached;
  - when the plan needs to change;
  - on a request during Implement that changes, or may change, the plan;
  - when a push fails: keep the local commit and report the exact error;
  - when pull request operations are unavailable: report the exact blocker.

## Starting a task

1. Resolve the base branch with `git ls-remote --symref origin HEAD`; do not assume `main`. Use another target only if it was named in the chat, and record it in `plan.md`.
2. Pick the ID `<YYYYMMDD-slug>`: today's date and a lowercase alphanumeric slug with single hyphens. On a collision, add a short random suffix. Never derive IDs from other tasks; there is no registry.
3. Copy `task.yaml`, `research.md`, `plan.md` and `log.md` from `docs/tasks/_template/` to `docs/tasks/<id>/`. Leave `verify.md` out; Verify creates it from the template.
4. Create the task branch `task/<id>` from the up-to-date base branch.
5. Record `base_branch` and `task_branch` in `task.yaml`. `task_branch` is not checked against the ID.

## When something else happens

| When | Read |
|---|---|
| A Verify `FAIL`, a blocked Verify, a remote check/merge result to observe, a plan that must change, a request during Implement that may change the plan, or a defect found after merge | `.agents/rpi/REWORK.md` |
| `type` is `trivial`, `spike` or `epic`, or an independent plan review is wanted | `.agents/rpi/PROFILES.md` |
| The adoption task (the first task after an install), the git hook, project-owned files, marked blocks, seeds, or an upgrade | `.agents/rpi/SETUP.md` |
| A checker diagnostic, writing `task.yaml` or skill frontmatter by hand, or a checker rule change | `.agents/rpi/CHECKER.md` |

## Closeout

At the end of each phase and plan round:

1. Run `sh scripts/check.sh`.
2. Commit only the changes the current phase or work item owns, on the task branch.
3. Push only the task branch. This is allowed in non-interactive mode too.
4. Report the commit hash, as an informative reference only, and the push outcome.
