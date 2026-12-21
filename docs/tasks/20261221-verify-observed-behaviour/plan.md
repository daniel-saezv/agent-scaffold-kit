# Plan: Verification checks real behaviour

## Goal

Make Verify establish each acceptance criterion from behaviour it observes, hand anything it cannot observe to a person as an explicit human check that is never reported as passed, have plans state criteria as observable behaviour, and start Verify from one fixed instruction in both routes, with `verify.md` recording whether it received anything else ([P12](https://github.com/daniel-saezv/agent-scaffold-kit/issues/57)).

Decisions, from the open questions in `research.md`:

- **Human check, no checker change.** The Result stays `PASS` or `FAIL`. A criterion Verify cannot observe stops Verify before any `verify.md` is committed (new "Human check" section in `REWORK.md`). The person performs the listed checks and starts a new Verify session with the fixed instruction followed by their own results; that Verify records each such row with Method `human check (<handle>)` and the person's quoted observation. Verify itself never writes `PASS` for a criterion it did not observe.
- **`Started with:` is a prose line** in the `verify.md` template, unchecked, so reports of finished tasks in adopting repositories stay valid after an upgrade.
- **One fixed instruction** in "Who drives" replaces both current Verify bullets and is used verbatim by the subagent route and the new-session route.
- Kept as is: the evidence table and its Method column, the checks Verify runs, its step order, `CHECKER.md` and `scripts/rpi-check.sh`.

This is a dedicated workflow task. Base branch `main`; delivery on the host-assigned task branch `claude/epic-franklin-ho9hcj` with one draft pull request to `main`.

## Overlapping work

none: no open pull requests, no pushed `task/*` branches, and no open task folders (rechecked for the planned paths). Related open issues without work started: #47, #55, #45, #38 (`research.md`, "Overlapping work").

## Work items

1. **Fixed instruction and stop point in `WORKFLOW.md`.** Files: `.agents/rpi/WORKFLOW.md`. In "Who drives", replace the "Verify" and "Verify without subagents" bullets with one bullet holding the fixed instruction as a single code-formatted line whose only placeholders are `<id>` and `<task_branch>`. Say it is passed verbatim to a fresh subagent when the tool has subagents, and otherwise given to the person to start a new session, with nothing added in either case. Add "when Verify needs a human check" to the stop points and mention the human check in the `verify` / `approved` exit of the lifecycle table. **AC-1, AC-4, AC-9.**
2. **"Human check" in `REWORK.md`.** Files: `.agents/rpi/REWORK.md`. Add a short section: what counts as a human check (a criterion about behaviour that this environment cannot observe, for example a device, a display, sound or an account Verify lacks); Verify lists each with the exact steps and the expected observation, commits no `verify.md`, leaves `task.yaml` and the pull request unchanged, reports and stops; it is not `FAIL` and starts no move back; the person's results reach Verify only in a new Verify session that the person starts, after the fixed instruction, and are recorded as described in the Verify skill. Name it in the opening sentence. **AC-4.**
3. **Verify skill and `verify.md` template.** Files: `.agents/skills/rpi-verify/SKILL.md`, `docs/tasks/_template/verify.md`.
   - Entry: Verify starts from the fixed instruction in "Who drives"; anything else it received, in that message or before it, is not evidence.
   - Step 5: observe the behaviour itself wherever it can be observed (run the command, script, test suite or app on the path a user or caller takes, and record what it showed); reading the code, or a test written in the same task, is a proxy that alone never passes a criterion about behaviour; file review is the method only for a criterion about file content; the Method cell says which was used.
   - A new step: a criterion that cannot be observed is a human check ("Human check" in `REWORK.md`), never `PASS`; a person's result given in the starting message is recorded with Method `human check (<handle>)` and the quoted observation.
   - Step 8: a `Started with:` line, either `fixed instruction only` or each addition quoted with its source.
   - Template: add `Started with: <fixed instruction only, or quote each addition and its source>` before `Implemented by:`, and name observation, file review and human check in the Method placeholder.
   **AC-2, AC-3, AC-4, AC-8, AC-9.**
4. **Plan skill and `plan.md` template.** Files: `.agents/skills/rpi-plan/SKILL.md`, `docs/tasks/_template/plan.md`. Step 6: each criterion states observable behaviour (what is done or run, and what is then seen), and states file content only when the criterion is about a file. Add an **Observable** self-review check that records, per criterion, how it will be observed or that it is a human check and why. Template criterion placeholder: `<observable behaviour: doing X shows Y>`. **AC-5, AC-9.**
5. **Implement skill.** Files: `.agents/skills/rpi-implement/SKILL.md`. Step 14: start Verify with the fixed instruction in "Who drives", adding nothing. **AC-6, AC-9.**

Every work item also keeps the repository checks green: **AC-7**.

## Acceptance criteria

- AC-1: In `.agents/rpi/WORKFLOW.md` "Who drives", exactly one code-formatted Verify instruction exists, its only placeholders are `<id>` and `<task_branch>`, the text says both the subagent route and the new-session route use it verbatim with nothing added, and the former separate "Verify without subagents" prompt no longer exists.
- AC-2: `.agents/skills/rpi-verify/SKILL.md` says anything Verify received beyond the fixed instruction is not evidence and requires a `Started with:` line that states `fixed instruction only` or quotes each addition and its source; `docs/tasks/_template/verify.md` has a `Started with:` line before `Implemented by:`.
- AC-3: `.agents/skills/rpi-verify/SKILL.md` requires observing the behaviour wherever it can be observed, states that reading code or a test written in the same task alone never passes a behavioural criterion, limits file review to criteria about file content, and requires the Method cell to say which method was used.
- AC-4: Following `.agents/skills/rpi-verify/SKILL.md` and the "Human check" section of `.agents/rpi/REWORK.md`, a criterion Verify cannot observe is listed with exact steps and expected observation, is never `PASS` from Verify, and stops Verify with no `verify.md` committed and `task.yaml` and the pull request unchanged; the person's results enter only through a new Verify session the person starts and are recorded as Method `human check (<handle>)`; `WORKFLOW.md` lists this stop point.
- AC-5: `.agents/skills/rpi-plan/SKILL.md` requires criteria stated as observable behaviour (file content only for a criterion about a file) and has an Observable self-review check recording per criterion how it is observed or why it is a human check; `docs/tasks/_template/plan.md` shows an observable-behaviour placeholder.
- AC-6: `.agents/skills/rpi-implement/SKILL.md` says to start Verify with the fixed instruction from "Who drives" and to add nothing.
- AC-7: On the task branch, `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh` and `sh scripts/test-upgrade.sh` each exit 0.
- AC-8: Adopting repositories keep passing: `git diff origin/main -- scripts/rpi-check.sh .agents/rpi/CHECKER.md` is empty, and in a temporary copy of the repository, replacing a finished task's `verify.md` with one filled from the new template (including its `Started with:` line) and running `sh scripts/rpi-check.sh <copy>` exits 0 while the finished tasks' existing reports, which have no `Started with:` line, still pass.
- AC-9: `wc -l` shows `.agents/rpi/WORKFLOW.md` at most 160 lines and each `.agents/skills/rpi-*/SKILL.md` at most 80 lines.

## Risks and out of scope

- **Residual steering.** A fixed instruction does not stop a parent agent from sending something else; the `Started with:` line makes that visible but is self-reported by the verifier. A checked rule is out of scope (it would fail finished reports in adopting repositories).
- **Behavioural verification of this task itself.** These are instruction changes; the criteria about them are file-content criteria and file review is their legitimate method. A trial run of a fresh agent on a fixture task is nondeterministic and out of scope; it fits #50 (repeatable evaluations).
- **More stops.** Tasks whose criteria need a device or display now stop for a person instead of passing on code reading. That is the intended behaviour.
- Out of scope: a new Result value or checker rule, scripting how Verify starts (#55), autonomous approval policy (#47), release and version bump (separate release task), `README.md` and `CONTRIBUTING.md`, whose one-line Verify descriptions stay accurate.

## Self-review

- Dependencies: WI-2 (REWORK "Human check") precedes WI-3, which refers to it; WI-1 defines the fixed instruction referred to by WI-3 and WI-5. Order WI-1, WI-2, WI-3, WI-4, WI-5 holds. Pass.
- Non-circular: no criterion depends on this task's Verify running, on its `verify.md`, or on the pull request becoming ready; AC-8 uses a temporary copy. Pass.
- Coverage:
  - WI-1: fixed instruction, both routes, nothing added -> AC-1; stop point and lifecycle mention -> AC-4; budget -> AC-9.
  - WI-2: human-check section and its stop behaviour -> AC-4.
  - WI-3: Entry rule and `Started with:` -> AC-2; observation-first method -> AC-3; human-check step and recording -> AC-4; template line valid for checker -> AC-8; budget -> AC-9.
  - WI-4: observable criteria, Observable check, template placeholder -> AC-5; budget -> AC-9.
  - WI-5: fixed instruction in Implement -> AC-6; budget -> AC-9.
  - All work items: checks green -> AC-7.
  Every criterion is covered by at least one work item. Pass.
- Consistency: 9 criteria compared pairwise and with the Goal decisions. AC-4 (no `verify.md` committed on a human check) and AC-2 (`Started with:` in every report) agree, since the report that carries human-check rows is written by the later Verify. AC-8 (checker unchanged) agrees with the Goal's "no checker change". No conflicts found.
- Observable (applied to this plan): AC-7, AC-8 and AC-9 are observed by running commands. AC-1 to AC-6 are about file content and are checked by file review with `path:line`. No human checks.
- Size: 5 work items, 7 distinct repository files outside the task folder, 9 criteria. Fits one session. Pass.

## Amendments
