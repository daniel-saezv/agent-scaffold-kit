# Log: route human requests that contradict the approved plan during Implement

## Entries

### 2026-12-20

- Round: plan round 1 (claude-code / claude-opus-5-5)
- Preflight: working tree clean; task branch matches its remote; `origin/main` unchanged since research.
- Actions: wrote `plan.md` from `research.md` using the recommended answers the human accepted in chat ("Accept and plan"); set `task.yaml` to `plan` / `draft`.
- Research impact: no research impact.
- Deviations: none.
- Self-review: dependencies PASS, non-circular ACs PASS, coverage PASS; size 3 work items, 3 files, 6 ACs.

### 2026-12-20 - Implement

- Approval: human message "Yes, I approve docs/tasks/20261220-implement-scope-requests/plan.md, handle is daniel-saezv". Recorded `approved_by: "daniel-saezv (chat)"`, `approved_at: "2026-12-20"`, `implement` / `approved`.
- Work items: WI-1 (AC-1, AC-2, AC-3), WI-2 (AC-4), WI-3 (AC-5), all in one session (claude-code / claude-sonnet-5-5).
- Preflight and sync: working tree clean; task branch matches its remote; `origin/main` unchanged (860650a), no merge needed.
- Actions: added step 5 to `rpi-implement/SKILL.md` (renumbered later steps), narrowed the defect wording, added an exit criterion; added a sentence to `WORKFLOW.md` section 7; named the trigger and quoted-request logging in `rpi-plan/SKILL.md` Scope changes.
- Deviations: none. `VERSION` unchanged.

### 2026-12-20 - Verify FAIL preserved

- Verifier: cursor / grok-4.7
- Session: separate verification session; this session did not implement the task. Implementation used claude-code / claude-sonnet-5-5.
- Informative revision: d8aaec23da778a141770f924eb88b90c7f3fe145
- Evidence table:

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | File review of the Implement skill | `.agents/skills/rpi-implement/SKILL.md:23` is step 5. It handles human requests during Implement, uses the approved plan with its amendments applied as the defect test, and says that if the request contradicts the plan or any of its ACs, or adds behavior the plan does not describe, the agent changes no files, tells the human which work item or AC IDs it conflicts with, and states that confirming returns the task to `plan` / `draft` and invalidates approval. | PASS |
| AC-2 | File review of the same Implement step | `.agents/skills/rpi-implement/SKILL.md:23` states that on confirmation the agent applies the scope-change procedure in `.agents/skills/rpi-plan/SKILL.md`, logging the quoted request as its trigger, and that the amended plan needs fresh approval naming `docs/tasks/<id>/plan.md`; that a withdrawn request leaves the task at `implement` / `approved` unchanged; and that if the agent cannot tell whether the plan already requires the behavior it asks the human and changes no files until answered. | PASS |
| AC-3 | File review of step 7 and the exit criteria | `.agents/skills/rpi-implement/SKILL.md:25` is step 7 and only records `implement_tool` / `implement_model`. The required defect limit and the rule that a human request is a defect only under that test are at line 26, which is step 8. The exit criterion at line 40 is present: no human request that contradicts or extends the plan was applied in this phase. Step 7 does not contain the required defect wording. | FAIL |
| AC-4 | File review of WORKFLOW.md section 7 | `.agents/rpi/WORKFLOW.md:148` is in section 7 and states that a human request during Implement that contradicts or extends the approved plan or its acceptance criteria is not a defect and takes the plan route, citing `.agents/skills/rpi-implement/SKILL.md`. | PASS |
| AC-5 | File review of the Plan skill Scope changes section | `.agents/skills/rpi-plan/SKILL.md:45` lists a human request during Implement that contradicts or extends the approved plan or its acceptance criteria among the Scope changes triggers. Line 54 records the trigger as the quoted human request when there is one. | PASS |
| AC-6 | Version file, diff against main, and named scripts | `.agents/rpi/VERSION` is `0.1.0`. `git diff --name-status origin/main...HEAD` lists only `.agents/rpi/WORKFLOW.md`, `.agents/skills/rpi-implement/SKILL.md`, `.agents/skills/rpi-plan/SKILL.md`, and `docs/tasks/20261220-implement-scope-requests/`. `sh scripts/check.sh` exited 0 (`rpi-check: OK`, `OK`). `sh scripts/test-rpi-check.sh` exited 0 (`184 cases passed under sh and dash (368 runs); 14 hook runs passed`). `sh scripts/test-install.sh` exited 0 (`test-install: OK (14 cases)`). `sh scripts/test-upgrade.sh` exited 0 (`test-upgrade: OK (18 cases)`). | PASS |

- Overall verdict: FAIL
- Route: code misses a correct plan. Return to `implement` / `approved`. The approved plan and AC-3 require step 7 of `.agents/skills/rpi-implement/SKILL.md` to limit defect fixes to behavior the approved plan with its amendments applied already requires, and to state that a human request is handled as a defect only under that test. After inserting the human-request step, that wording is on step 8; step 7 only records implement attribution. The pull request stays a draft.

### 2026-12-20 - Defect loop

- Defect: AC-3 is not met. Step 7 of `.agents/skills/rpi-implement/SKILL.md` does not limit defect fixes or state the human-request defect test; that text is on step 8.
- Plan remains approved and unchanged. Implement should place the AC-3 defect wording on step 7, then Verify runs again.

### 2026-12-20 - Implement (defect loop fix)

- Defect fixed: AC-3. In `rpi-implement/SKILL.md` the attribution step is merged into step 6, so the log-entry step with the narrowed defect wording is step 7 again; later steps are back to their original numbers (8 close out, 9 report).
- Tool and model: claude-code / claude-sonnet-5-5. Plan unchanged and still approved. Sync: `origin/main` unchanged.
- Deviations: none.
