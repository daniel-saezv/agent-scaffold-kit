# Verify: attribution when several sessions or tools implement one task

Verifier: copilot-cli / unknown. Session: separate verification session; no shared session, tool, or model with Implement (cursor / composer-2.5).
Synced revision: 09bb3adc6628ae559ff30fb6455e57ae160bea29 (informative reference only).

Implemented by: cursor / composer-2.5

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | File review | `.agents/rpi/WORKFLOW.md:80-84` defines `implement_tool` / `implement_model` as the last Implement session and `log.md` markers as the complete record; `.agents/rpi/WORKFLOW.md:147` requires defect-loop fixes to log their own marker. | PASS |
| AC-2 | File review | `.agents/rpi/WORKFLOW.md:104-106` requires exactly one nonblank `Implemented by:` line before the evidence table. | PASS |
| AC-3 | File review | `.agents/skills/rpi-implement/SKILL.md:24-25` requires implementing sessions to overwrite the single attribution pair and requires one marker per work-item or defect-loop tool/model pair, including delegated or second tools and no other log entry type. | PASS |
| AC-4 | File review | `docs/tasks/_template/log.md:8` contains `- Implemented by: <tool> / <model>`; line 7 contains the work-item line without a tool or model pair. | PASS |
| AC-5 | File review | `.agents/skills/rpi-verify/SKILL.md:13` restricts `log.md` to attribution; its Independence and step 6 rules cover all collected pairs and first-appearance disclosure with fallback handling. | PASS |
| AC-6 | File review | `docs/tasks/_template/verify.md:6` contains `Implemented by: <tool> / <model>[; <tool> / <model> ...]` between the header and evidence table. | PASS |
| AC-7 | File review and `git diff` | Each of the six listed reports has exactly one pre-table line, and `git diff origin/main...HEAD --` for those files showed only the added `Implemented by:` line; matched pairs reflect distinct implementation entries in each task's log. | PASS |
| AC-8 | Execute test suites and inspect checker | `sh scripts/test-rpi-check.sh` and `dash scripts/test-rpi-check.sh` passed 189 cases; `sh scripts/check.sh` and `dash scripts/check.sh` passed; checker implementation includes missing, blank, duplicate, and post-table handling in `scripts/rpi-check.sh`. | PASS |
| AC-9 | File review and execute all named checks | `.agents/rpi/VERSION` is `0.1.0`; `.agents/rpi/task-schemas.txt` is `1`; the task template has 21 keys; `git diff --name-only origin/main...HEAD` is limited to planned files and this task folder. All eight named sh/dash check and test commands exited 0. | PASS |

Overall verdict: PASS
