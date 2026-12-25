# Check: 20261225-build-check-fix

## Tried 2026-12-25T09:11Z

- `sh scripts/check.sh` in a clone of this branch: passes.
- New tasks in throwaway repositories, from `new` to `ready`, with findings, rejected findings, `reopen`, `ask`, `approve` and `autonomy` in every order that the guides allow.
- Reports and records written wrong: findings in another form, a deleted `check.md`, changed scripts, committed or not.
- Odd input: requests and answers with Markdown headings, quotes, backslashes and several lines.
- Tasks made with the real `wf.sh` of 0.9.2 and 0.10.0, in autonomous and human mode, waiting for approval, blocked, or verified with a HUMAN row, then `next` of 0.11.0 against what their own version said.
- `done` killed just before its commit in Build, Check and Fix; two `done` at once in one clone. A kill in Build leaves the checker's `done` refused until `status` is restored; 0.10.0 found the start of a step in the same way, so it is not a finding.
- `main` changing a file of the task while it is in Fix.
- Provider and model names in everything but tests and task records: only the file names `CLAUDE.md` and `GEMINI.md` are left.
- Every script below also run on a copy of `wf.sh` with that defect patched: each then exits 0.
- Not tried: macOS, and how real agents follow the new guides.

## Findings

- 1 serious: a finding that was never fixed is lost by `reopen`: from Fix, `reopen`, build, a new check that adds nothing, and the task is `ready` while `check/1.sh` still exits 10. Neither `done` in Build nor `done` in Check runs the earlier scripts, though a comment there says those findings are "fixed or rejected already". They should run, and stop the task.
- 2 serious: in Fix, `done` notices a changed script of the checker only if the change is committed. With `exit 0` written to `check/1.sh` and not committed, it runs the changed script, commits it and makes the task `ready` with nothing fixed. It should refuse, as it does for a committed change.
- 3 serious: a finding without a script that is not written exactly as asked ("- serious: ...", "1. serious: ...", "- 1 Serious: ...") is dropped in silence: the task becomes `ready` and `next` has the pull request say that the check found nothing. `done` should refuse any line under "## Findings" that it does not understand.
- 4 serious: a verified 0.10.0 task with merge permission and a HUMAN row, which a person must check: `next` now says "merge the pull request at once". 0.10.0 said so only if `verify.md` has no HUMAN rows, and asked to show those rows to the person. That should stay for finished older tasks.
- 5 minor: the request must hold the person's exact words, but words with Markdown headings stop Build: a request that starts with "## Problem" counts as empty, and one with its own "## Proposal" is refused until the person approves it, in autonomous mode too. Both should pass.
- 6 minor: an older task that was blocked after three failed verifications in autonomous mode waited for the person. `next` now prints Build without STOP and without a word about the failures, though the README says that a task that waited for the person still does.
- 7 minor: for a 0.8 or 0.9 task that waits for approval, `next` says to send the person the "## Summary" of `plan.md` and nothing else. Plans had no such section before 0.10.0, so there is nothing to send. It should name the plan, as those versions did.
- 8 minor: `reopen` keeps the answer to an earlier proposal, so for new and vague work the Build guide no longer says to run `ask`. `replan` cleared the approval. It should do so too.
- 9 minor: when the person answers a proposal by granting autonomy, `autonomy` records it and still prints STOP, wait for the person, build nothing. In 0.10.0 the task could go on. In autonomous mode the agent decides what is open, so it should go back to Build.
- 10 minor: if the default branch changes a file of the task after the check and before the end of Fix, `done` merges it and the task is `ready` without a new check. The README promises a new checker in that case, and a `ready` task gets one. "No second checker after a fix" was decided for the fix, not for what others changed.
