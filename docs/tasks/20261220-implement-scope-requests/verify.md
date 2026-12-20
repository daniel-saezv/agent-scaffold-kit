# Verify: route human requests that contradict the approved plan during Implement

Verifier: cursor / grok-4.7. Session: separate verification session; this session did not implement the task. Implementation used claude-code / claude-sonnet-5-5.
Synced revision: ea7b752a5171d8395c506fbe34ffd705c4dbade8 (informative reference only).

Implemented by: claude-code / claude-sonnet-5-5

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | File review of the Implement skill | `.agents/skills/rpi-implement/SKILL.md:23` is step 5. It handles human requests during Implement, uses the approved plan with its amendments applied as the defect test, and says that if the request contradicts the plan or any of its ACs, or adds behavior the plan does not describe, the agent changes no files, tells the human which work item or AC IDs it conflicts with, and states that confirming returns the task to `plan` / `draft` and invalidates approval. | PASS |
| AC-2 | File review of the same Implement step | `.agents/skills/rpi-implement/SKILL.md:23` states that on confirmation the agent applies the scope-change procedure in `.agents/skills/rpi-plan/SKILL.md`, logging the quoted request as its trigger, and that the amended plan needs fresh approval naming `docs/tasks/<id>/plan.md`; that a withdrawn request leaves the task at `implement` / `approved` unchanged; and that if the agent cannot tell whether the plan already requires the behavior it asks the human and changes no files until answered. | PASS |
| AC-3 | File review of step 7 and the exit criteria | `.agents/skills/rpi-implement/SKILL.md:25` is step 7. It states that a defect is behavior the approved plan with its amendments applied already requires but the code misses, and that a human request is handled as a defect only under this test (step 5). The exit criterion at line 39 is present: no human request that contradicts or extends the plan was applied in this phase. | PASS |
| AC-4 | File review of WORKFLOW.md section 7 | `.agents/rpi/WORKFLOW.md:148` is in section 7 and states that a human request during Implement that contradicts or extends the approved plan or its acceptance criteria is not a defect and takes the plan route, citing `.agents/skills/rpi-implement/SKILL.md`. | PASS |
| AC-5 | File review of the Plan skill Scope changes section | `.agents/skills/rpi-plan/SKILL.md:45` lists a human request during Implement that contradicts or extends the approved plan or its acceptance criteria among the Scope changes triggers. Line 54 records the trigger as the quoted human request when there is one. | PASS |
| AC-6 | Version file, diff against main, and named scripts | `.agents/rpi/VERSION` is `0.1.0`. `git diff --name-only origin/main...HEAD` lists only `.agents/rpi/WORKFLOW.md`, `.agents/skills/rpi-implement/SKILL.md`, `.agents/skills/rpi-plan/SKILL.md`, and `docs/tasks/20261220-implement-scope-requests/`. `sh scripts/check.sh` exited 0 (`rpi-check: OK`, `OK`). `sh scripts/test-rpi-check.sh` exited 0 (`184 cases passed under sh and dash (368 runs); 14 hook runs passed`). `sh scripts/test-install.sh` exited 0 (`test-install: OK (14 cases)`). `sh scripts/test-upgrade.sh` exited 0 (`test-upgrade: OK (18 cases)`). | PASS |

Overall verdict: PASS
