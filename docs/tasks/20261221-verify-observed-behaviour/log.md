# Log: Verification checks real behaviour

Record quoted approval and scope requests, deviations with reasons, `- Implemented by: <tool> / <model>`, `Automatic repair cycle:` markers, and plan review findings.

## Plan revision 1 (2026-12-21), before approval

Request (quoted from the person, in the chat of this session):

> Do not implement yet; this is not an approval. Revise the plan in place and publish it again for approval.
>
> Keep the fixed Verify instruction and the "Started with:" line as planned. Change how human checks work:
>
> - Keep a single evidence table. A criterion Verify cannot observe gets Result HUMAN, with the steps and the expected observation in the Method cell. It is never PASS.
> - No stop, no second Verify session and no separate list. Verify finishes; if every row is PASS or HUMAN the task can reach verified and the pull request becomes ready for review. I do the HUMAN rows before merging, and merging is my acceptance.
> - Only the approved plan decides which criteria are human checks, each with the reason this environment cannot observe it. Starting the app, running commands or scripts, or calling the code is always possible, so it is never a reason. Verify may use HUMAN only for criteria the plan marked that way; a criterion the plan says is observable but Verify cannot observe is blocked, not HUMAN.
> - Allow HUMAN in the checker. Reports of finished tasks, here and in repositories that already have the kit installed, must stay valid without changes.
> - How an autonomous mode treats HUMAN rows is out of scope.
>
> This change ships as a new kit version in this same task: bump to the next minor version, with the install skill pin and the README examples in sync, so that merging the pull request publishes it.
>
> Update the work items, acceptance criteria, risks and self-review to match.

What changed (never approved, so rewritten in place as "Plan route" in `.agents/rpi/REWORK.md` says):

- `research.md`: dated addendum on the checker rules, linking `HUMAN` to the plan, finished-report validity, "Verify blocked" and the release steps.
- `plan.md`: replaced the stop-and-new-session human check with a `HUMAN` Result marked by the plan (`Human check (<reason>): `) and allowed by the checker (new `RPI-REPORT-HUMAN`, widened `RPI-REPORT-ROW` and `RPI-VERIFIED-PASS`); added the `0.7.0` release; work items 5 -> 7, files 7 -> 13, criteria 9 -> 12; risks and self-review redone. The fixed instruction and `Started with:` are unchanged.
- Overlap recheck: only this task's pull request (#58) is open.

## Approval (2026-12-21)

Approval: daniel-saezv in the chat of this session, replying "Approve the plan" to the question "Approve docs/tasks/20261221-verify-observed-behaviour/plan.md?", for plan revision 1 (commit 9df037e).

> Approve the plan

## Implement (2026-12-21)

- Implemented by: claude-code / claude-opus-5-5
- WI-1: checker accepts `HUMAN` only for criteria marked `Human check (<reason>): `; tests added under `sh` and `dash`.
- WI-2: one fixed Verify instruction in "Who drives"; lifecycle and "Finished tasks" accept `HUMAN` rows, performed by a person before merging.
- WI-3: "Verify blocked" covers an unmarked criterion Verify cannot observe.
- WI-4: Verify skill observes behaviour first, records `HUMAN` for planned human checks and `Started with:`; template updated.
- WI-5: Plan skill and template require observable criteria, the human-check form and an Observable self-review check.
- WI-6: Implement starts Verify with the fixed instruction, adding nothing.
- WI-7: version 0.7.0 in `VERSION`, the install skill pin and the README clone and upgrade examples; README Verify row mentions human checks. No deviations from the approved plan.
