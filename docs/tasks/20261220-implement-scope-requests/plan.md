# Plan: route human requests that contradict the approved plan during Implement

## Goal

Close the gap found in `research.md`: during Implement, a human request that contradicts the approved `plan.md` (read with its amendments applied) or its acceptance criteria, or that adds behavior the plan does not describe, must not be applied as a defect fix. The agent says so before changing any file and, if the human confirms, uses the scope-change procedure in `.agents/skills/rpi-plan/SKILL.md`. This is a dedicated workflow task, so framework-owned paths may change.

Design decisions (from `research.md` open questions; the human accepted the recommended answers in chat with "Accept and plan"):

- **Where the rule lives:** the operative step in `.agents/skills/rpi-implement/SKILL.md`, a narrowed defect wording in its step 7, one sentence in `.agents/rpi/WORKFLOW.md` section 7, and an explicit trigger in the "Scope changes" list of `.agents/skills/rpi-plan/SKILL.md`.
- **Defect test:** a request is a defect fix only if the approved plan with its amendments applied already requires the requested behavior, so the code is what misses it.
- **Extensions count:** a request adding behavior the plan does not describe is treated like a contradiction.
- **Ambiguity:** when the agent cannot tell, it asks the human and changes no files until answered.
- **Say so first:** before changing any file, the agent names the conflicting work item or AC IDs and states that confirming returns the task to `plan` / `draft` and invalidates approval.
- **Confirmation is not approval:** confirmation only starts the scope-change procedure, with the quoted request logged as the trigger; the amended plan still needs fresh approval naming `docs/tasks/<id>/plan.md`. A withdrawn request leaves the task at `implement` / `approved` unchanged.
- **Version:** `.agents/rpi/VERSION` stays `0.1.0`.

Delivery branch: `claude/sweet-clarke-ivuzrx` (the session's branch, recorded as `task_branch`) targeting `main` via a draft pull request.

## Overlapping work

none — rechecked at plan time: `gh api repos/daniel-saezv/agent-scaffold-kit/pulls?state=open` returned no pull requests, `origin/main` is unchanged since research, and all other `docs/tasks/` folders are `verified` and merged. Planned paths: `.agents/skills/rpi-implement/SKILL.md`, `.agents/rpi/WORKFLOW.md`, `.agents/skills/rpi-plan/SKILL.md`; all are framework-owned and allowed because this is a dedicated workflow task.

## Work items

1. **Add the human-request rule to Implement.** Files: `.agents/skills/rpi-implement/SKILL.md`. Add a step, after the ownership check, for human requests received during Implement, carrying the defect test, the extension and ambiguity rules, the say-so-first behavior, and the confirm/withdraw outcomes from the Goal. Narrow step 7's defect wording so a defect is only behavior the approved plan with its amendments already requires, and state that a human request qualifies only under that test. Add a matching exit criterion. **AC-1, AC-2, AC-3.**
2. **Classify the case in the workflow.** Files: `.agents/rpi/WORKFLOW.md`. In section 7, state that a human request during Implement that contradicts or extends the approved plan or its ACs takes the plan route, not the defect loop, and point to `.agents/skills/rpi-implement/SKILL.md` for the procedure. **AC-4.**
3. **Name the trigger in the scope-change procedure.** Files: `.agents/skills/rpi-plan/SKILL.md`. In the "Scope changes" opening trigger list, name a human request during Implement that contradicts or extends the approved plan or its ACs, and in its logging step say the trigger is recorded with the quoted request when there is one. **AC-5.**

## Acceptance criteria

- AC-1: `.agents/skills/rpi-implement/SKILL.md` has a step stating that when a human asks during Implement for a change that contradicts the approved plan (with amendments applied) or any of its ACs, or adds behavior the plan does not describe, the agent changes no files, tells the human which work item or AC IDs the request conflicts with, and states that confirming returns the task to `plan` / `draft` and invalidates approval.
- AC-2: The same step states that on confirmation the agent applies the scope-change procedure in `.agents/skills/rpi-plan/SKILL.md`, logging the quoted request as its trigger, and that the amended plan needs fresh approval naming `docs/tasks/<id>/plan.md`; that a withdrawn request leaves the task at `implement` / `approved` unchanged; and that when the agent cannot tell whether the plan already requires the behavior it asks the human and changes no files until answered.
- AC-3: Step 7 of `.agents/skills/rpi-implement/SKILL.md` limits defect fixes to behavior the approved plan with its amendments applied already requires, and states that a human request is handled as a defect only under that test; the skill's exit criteria include that no human request contradicting or extending the plan was applied in this phase.
- AC-4: `.agents/rpi/WORKFLOW.md` section 7 states that a human request during Implement that contradicts or extends the approved plan or its ACs takes the plan route and is not a defect, and references `.agents/skills/rpi-implement/SKILL.md`.
- AC-5: The "Scope changes" section of `.agents/skills/rpi-plan/SKILL.md` lists a human request during Implement that contradicts or extends the approved plan or its ACs among its triggers, and its logging step records the quoted request as the trigger when there is one.
- AC-6: `.agents/rpi/VERSION` is still `0.1.0`; the diff against `main` touches only the three planned files and `docs/tasks/20261220-implement-scope-requests/`; `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` exit 0.

## Risks and out of scope

- **Behavioral rule, not enforced:** `scripts/rpi-check.sh` cannot detect a request applied as a defect; the rule relies on agents following the skills. Adding enforcement is out of scope.
- **Judgment in the defect test:** deciding whether the plan "already requires" a behavior is judgment; the ambiguity rule (ask, change nothing) limits the risk.
- **Requests in other phases:** Plan already rewrites in place before approval, and the verifier never fixes code; this task covers Implement only.
- **Out of scope:** version bump, README or seed summaries (they do not describe the defect loop), checker or test changes.

## Self-review

- **Dependencies:** PASS — the three work items edit independent files; WI-2 and WI-3 reference the rule added in WI-1 and come after it.
- **Non-circular ACs:** PASS — AC-1 to AC-5 are file-review criteria; AC-6 uses file contents, the diff, and script exit codes. None depends on Verify or PR readiness.
- **Coverage:** PASS — WI-1 covers AC-1, AC-2, AC-3; WI-2 covers AC-4; WI-3 covers AC-5; AC-6 is covered by every work item (scope limited to planned files, checks pass).
- **Size:** 3 work items, 3 distinct repository files, 6 acceptance criteria. PASS — one session.

## Amendments
