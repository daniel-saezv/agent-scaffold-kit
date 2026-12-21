# Plan: Verification checks real behaviour

## Goal

Make Verify establish each acceptance criterion from behaviour it observes, have plans state criteria as observable behaviour, record as `HUMAN` the criteria that the approved plan says this environment cannot observe, and start Verify from one fixed instruction in both routes, with `verify.md` recording whether it received anything else ([P12](https://github.com/daniel-saezv/agent-scaffold-kit/issues/57)). Ship it as kit version `0.7.0`.

Decisions (the person's direction, quoted in `log.md`, and `research.md` with its addendum):

- **One fixed instruction** in "Who drives" replaces both current Verify bullets and is used verbatim by the subagent route and the new-session route, with nothing added.
- **`Started with:` is a prose line** in the `verify.md` template, unchecked: `fixed instruction only`, or each addition quoted with its source.
- **`HUMAN` Result in the one evidence table.** The Method cell holds the steps and the expected observation. `HUMAN` is never `PASS`. Verify finishes as usual: when every row is `PASS` or `HUMAN`, the task can reach `verified` and the pull request is marked ready. The person performs the `HUMAN` rows before merging, and merging is their acceptance. No stop, no second Verify session, no separate list.
- **Only the approved plan marks human checks**, in the criterion text: `- AC-N: Human check (<reason>): <observable behaviour>`. The reason says why this environment cannot observe it. Starting the app, running commands or scripts, or calling the code is always possible, so it is never a reason. Verify uses `HUMAN` only for marked criteria. A criterion the plan treats as observable that Verify cannot observe is "Verify blocked", not `HUMAN`.
- **Checker.** `RPI-REPORT-ROW` accepts `HUMAN`; `RPI-VERIFIED-PASS` (ID unchanged) accepts rows that are `PASS` or `HUMAN`; a new `RPI-REPORT-HUMAN` allows `HUMAN` only for a criterion whose `plan.md` text carries the marker with a nonblank reason. Finished reports, here and in adopting repositories, hold only `PASS`/`FAIL` and stay valid without changes; no task schema change, no migration.
- **Release.** `.agents/rpi/VERSION` becomes `0.7.0`, with the install skill pin and the `README.md` examples in sync, so merging the pull request publishes `v0.7.0` through the existing release workflow.
- Kept as is: the table header and columns, the checks Verify runs, its step order.

This is a dedicated workflow task. Base branch `main`; delivery on the host-assigned task branch `claude/epic-franklin-ho9hcj` in draft pull request #58.

## Overlapping work

none: the only open pull request is this task's (#58), the only branches are `main` and this task's, and there are no open task folders (rechecked for the planned paths). Related open issues without work started: #47, #55, #45, #38.

## Work items

1. **Checker accepts `HUMAN`.** Files: `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`, `.agents/rpi/CHECKER.md`. `RPI-REPORT-ROW` accepts `PASS`, `FAIL` or `HUMAN`, and its message names all three. `RPI-VERIFIED-PASS` passes when every Result is `PASS` or `HUMAN`, and its message says so. New rule `RPI-REPORT-HUMAN`: a `HUMAN` row is allowed only for a criterion whose text in `plan.md` starts with `Human check (<reason>): ` with a nonblank reason and nonblank text after it. Document both rules and the marker format in `CHECKER.md`, and add failing and passing tagged cases. **AC-1, AC-2, AC-3, AC-10.**
2. **Fixed instruction and lifecycle in `WORKFLOW.md`.** Files: `.agents/rpi/WORKFLOW.md`. In "Who drives", replace the "Verify" and "Verify without subagents" bullets with one bullet holding the fixed instruction as a single code-formatted line whose only placeholders are `<id>` and `<task_branch>`: passed verbatim to a fresh subagent when the tool has subagents, otherwise given to the person to start a new session, with nothing added in either case. In the lifecycle table, the `verify` rows say every Result is `PASS` or `HUMAN`. In "Finished tasks" (or "After Verify"), say the person performs the `HUMAN` rows before merging and merging is their acceptance. **AC-4, AC-6, AC-11.**
3. **"Verify blocked" cause in `REWORK.md`.** Files: `.agents/rpi/REWORK.md`. Add to the causes of "Verify blocked": a criterion the plan does not mark as a human check cannot be observed in this environment. **AC-6.**
4. **Verify skill and `verify.md` template.** Files: `.agents/skills/rpi-verify/SKILL.md`, `docs/tasks/_template/verify.md`.
   - Entry: Verify starts from the fixed instruction in "Who drives"; anything else it received, in that message or before it, is not evidence.
   - Step 5: observe the behaviour itself wherever it can be observed (run the command, script, test suite or app on the path a user or caller takes, and record what it showed); reading the code, or a test written in the same task, is a proxy that alone never passes a criterion about behaviour; file review is the method only for a criterion about file content; the Method cell says which was used.
   - `HUMAN`: only for a criterion the plan marks `Human check (<reason>)`, with the steps and the expected observation in the Method cell and what Verify could gather in Evidence; never `PASS`. An unmarked criterion Verify cannot observe is "Verify blocked".
   - Step 8: a `Started with:` line; `Overall verdict:` is `PASS` when every Result is `PASS` or `HUMAN`, naming the number of `HUMAN` rows.
   - Step 9: "every Result is `PASS`" becomes "every Result is `PASS` or `HUMAN`"; the pull request description shows the `HUMAN` rows for the person to perform before merging.
   - Template: add `Started with: <fixed instruction only, or quote each addition and its source>` before `Implemented by:`, and name observation, file review and `HUMAN` in the placeholders.
   **AC-5, AC-6, AC-7, AC-11.**
5. **Plan skill and `plan.md` template.** Files: `.agents/skills/rpi-plan/SKILL.md`, `docs/tasks/_template/plan.md`. Step 6: each criterion states observable behaviour (what is done or run, and what is then seen), file content only for a criterion about a file; a criterion this environment cannot observe is written `- AC-N: Human check (<reason>): <behaviour>`, and starting the app, running commands or scripts, or calling the code is never a reason. Add an **Observable** self-review check recording, per criterion, how it will be observed or why it is a human check. Template: an observable-behaviour placeholder and a commented example of the human-check form. **AC-8, AC-11.**
6. **Implement skill.** Files: `.agents/skills/rpi-implement/SKILL.md`. Step 14: start Verify with the fixed instruction in "Who drives", adding nothing. **AC-9, AC-11.**
7. **Release `0.7.0`.** Files: `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md`. Set `0.7.0` in `VERSION`, `Pinned version:`, the quick-start clone command and both `scripts/upgrade.sh` examples. Update the Verify row of the phase table in `README.md` so it no longer says the pull request becomes ready only if all criteria pass. **AC-12.**

Every work item also keeps the repository checks green: **AC-10**.

## Acceptance criteria

- AC-1: In a temporary copy of the repository with a `verified` task whose `plan.md` has `- AC-2: Human check (needs a physical keyboard): ...` and whose `verify.md` has AC-1 `PASS` and AC-2 `HUMAN`, `sh scripts/rpi-check.sh <copy>` exits 0.
- AC-2: In that copy, changing AC-2's plan text so it no longer starts with `Human check (<reason>): `, or leaving the reason blank, makes `sh scripts/rpi-check.sh <copy>` exit non-zero with an `[RPI-REPORT-HUMAN]` diagnostic naming AC-2; a Result `pending` still fails with `[RPI-REPORT-ROW]`, and a `FAIL` row on a `verified` task still fails with `[RPI-VERIFIED-PASS]`.
- AC-3: Finished reports stay valid: `sh scripts/rpi-check.sh .` passes on the branch with every existing task folder unchanged (`git diff origin/main -- 'docs/tasks/2*' ':!docs/tasks/20261221-verify-observed-behaviour'` is empty); and in a temporary repository installed from `origin/main` (0.6.0) holding a copy of a finished task from `main`, running this branch's `scripts/upgrade.sh --yes <target> 0.7.0` and then `sh scripts/rpi-check.sh <target>` exits 0 with the task's files unchanged.
- AC-4: In `.agents/rpi/WORKFLOW.md` "Who drives", exactly one code-formatted Verify instruction exists, its only placeholders are `<id>` and `<task_branch>`, the text says both the subagent route and the new-session route use it verbatim with nothing added, and the former separate "Verify without subagents" prompt no longer exists.
- AC-5: `.agents/skills/rpi-verify/SKILL.md` says anything Verify received beyond the fixed instruction is not evidence and requires a `Started with:` line that states `fixed instruction only` or quotes each addition and its source; `docs/tasks/_template/verify.md` has a `Started with:` line before `Implemented by:`.
- AC-6: `.agents/skills/rpi-verify/SKILL.md` allows `HUMAN` only for a criterion the plan marks as a human check, puts the steps and expected observation in the Method cell, never turns it into `PASS`, and lets the task reach `verified` and the pull request become ready when every Result is `PASS` or `HUMAN`; `.agents/rpi/REWORK.md` "Verify blocked" covers an unmarked criterion Verify cannot observe; `.agents/rpi/WORKFLOW.md` says the person performs the `HUMAN` rows before merging and merging is their acceptance; no file adds a stop, a second Verify session or a separate list for human checks.
- AC-7: `.agents/skills/rpi-verify/SKILL.md` requires observing the behaviour wherever it can be observed, states that reading code or a test written in the same task alone never passes a behavioural criterion, limits file review to criteria about file content, and requires the Method cell to say which method was used.
- AC-8: `.agents/skills/rpi-plan/SKILL.md` requires criteria stated as observable behaviour, defines the `Human check (<reason>): ` form, states that starting the app, running commands or scripts, or calling the code is never a reason, and has an Observable self-review check; `docs/tasks/_template/plan.md` shows the observable-behaviour placeholder and the human-check form.
- AC-9: `.agents/skills/rpi-implement/SKILL.md` says to start Verify with the fixed instruction from "Who drives" and to add nothing.
- AC-10: On the task branch, `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh` and `sh scripts/test-upgrade.sh` each exit 0, and `scripts/test-rpi-check.sh` reports no missing coverage for `RPI-REPORT-HUMAN`.
- AC-11: `wc -l` shows `.agents/rpi/WORKFLOW.md` at most 160 lines and each `.agents/skills/rpi-*/SKILL.md` at most 80 lines.
- AC-12: `cat .agents/rpi/VERSION` prints `0.7.0`; `sh scripts/release-check.sh framework origin/main` exits 0; `grep -n '0\.7\.0'` finds the version in `Pinned version:` of `skills/install-rpi-kit/SKILL.md` and in the clone command and both `scripts/upgrade.sh` examples of `README.md`, and `grep -n '0\.6\.0' README.md skills/install-rpi-kit/SKILL.md` finds nothing.

## Risks and out of scope

- **Residual steering.** A fixed instruction does not stop a parent agent from sending something else; `Started with:` makes it visible but is written by the verifier. A checked rule on it is out of scope.
- **Reason quality is not machine-checked.** The checker requires the marker and a nonblank reason, not a valid one; the plan's Observable self-review and the approval judge it.
- **`HUMAN` rows can be merged unperformed.** Merging is the person's acceptance by design; the pull request description lists the rows so they are visible.
- **Adopters see a new Result value.** Tools of their own that parse `verify.md` may need to accept `HUMAN`; the kit's own checker and existing reports are unaffected.
- **Behavioural verification of this task.** AC-1 to AC-3, AC-10 to AC-12 are observed by running commands; AC-4 to AC-9 are about instruction text, so file review is their method. A trial run of a fresh agent is nondeterministic and fits #50.
- Out of scope: how an autonomous mode treats `HUMAN` rows (#47), scripting how Verify starts (#55), `CONTRIBUTING.md`, `docs/INSTALL.md`, `docs/UPGRADE.md`, `docs/DEVELOPMENT.md`.

## Self-review

- Dependencies: WI-1 (checker) precedes WI-4 and WI-5, which describe the format it enforces; WI-2 defines the fixed instruction referred to by WI-4 and WI-6; WI-3 precedes WI-4, which refers to it; WI-7 comes last so the release carries every change. Order WI-1 … WI-7 holds. Pass.
- Non-circular: no criterion depends on this task's Verify running, its `verify.md`, the pull request becoming ready, or the release being published; AC-1 to AC-3 use temporary copies and AC-12 checks files and the local release guard. Pass.
- Coverage:
  - WI-1: `HUMAN` accepted, marked criteria -> AC-1; marker enforcement, old failures kept -> AC-2; finished reports valid -> AC-3; tests and coverage -> AC-10.
  - WI-2: fixed instruction -> AC-4; lifecycle and merge acceptance -> AC-6; budget -> AC-11.
  - WI-3: blocked cause -> AC-6.
  - WI-4: Entry rule and `Started with:` -> AC-5; `HUMAN` rules, verdict, ready -> AC-6; observation-first method -> AC-7; budget -> AC-11.
  - WI-5: observable criteria, marker, reason rule, Observable check, template -> AC-8; budget -> AC-11.
  - WI-6: fixed instruction in Implement -> AC-9; budget -> AC-11.
  - WI-7: version, pin, README examples and phase row -> AC-12.
  Every criterion is covered by a work item. Pass.
- Consistency: 12 criteria compared pairwise and with the Goal decisions. AC-1/AC-2 (checker accepts only marked `HUMAN`) match AC-6/AC-8 (only the plan marks human checks). AC-3 (finished reports unchanged and valid) matches the decision to widen, not tighten, `RPI-VERIFIED-PASS`. AC-6 (no stop, no second session) replaces the earlier draft's stop and is the only human-check flow. AC-12 bumps the version that AC-3's upgrade uses. No conflicts found.
- Observable: AC-1, AC-2, AC-3, AC-10, AC-11, AC-12 are observed by running commands; AC-4 to AC-9 are about file content, checked by file review with `path:line`. No human checks.
- Size: 7 work items, 13 distinct repository files outside the task folder, 12 criteria. Larger than the first draft but mechanical outside WI-1 and WI-4; fits one session. Pass.

## Amendments
