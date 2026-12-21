# Verify: Finished-task context growth (0.4.1)

Verifier: GitHub Copilot / unspecified. Session: fresh subagent context; shares tool (`GitHub Copilot`) with the implementer (`GitHub Copilot / gemini-helium`), and the verifier model is not exposed.
Synced revision: fcb527ad0809b77b4b65cfc411ad64570f95a87e (informative reference only).

Implemented by: GitHub Copilot / gemini-helium

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | File review and line count | `.agents/rpi/WORKFLOW.md:69` states starting a new task or checking overlap does not load Markdown files from `verified` task folders (only `task.yaml` `status` unless explicitly referenced by the human or an `epic` inspects its listed children); `wc -l .agents/rpi/WORKFLOW.md` = `154` (<= 160). | PASS |
| AC-2 | File review and line count | `.agents/skills/rpi-research/SKILL.md:21` directs listing open PRs, pushed `task/*` branches, and open task folders strictly from `task.yaml` (`status` not `"verified"`), and not reading `research.md`, `plan.md`, `log.md`, or `verify.md` of `verified` task folders unless explicitly referenced by the human or an `epic` inspects its listed children; `wc -l .agents/skills/rpi-research/SKILL.md` = `35` (<= 80). | PASS |
| AC-3 | Diff review | `git diff --name-status origin/main...HEAD -- docs/tasks scripts/rpi-check.sh .agents/rpi/CHECKER.md` lists only the 4 added files in `docs/tasks/20261221-finished-task-context/`; no existing task folders archived/deleted, and `scripts/rpi-check.sh` and `.agents/rpi/CHECKER.md` are unchanged. | PASS |
| AC-4 | File review and grep | `.agents/rpi/VERSION` = `0.4.1`; `skills/install-rpi-kit/SKILL.md:8` = `Pinned version: 0.4.1`; `README.md:53` = `sh scripts/upgrade.sh /path/to/your-repo 0.4.1`. | PASS |
| AC-5 | Run commands | All exited 0: `sh scripts/check.sh` (`rpi-check: OK`, `rpi-sync-check-test: OK`, `release-check-test: OK`, `OK`); `sh scripts/test-rpi-check.sh` (`242 cases passed under sh and dash (484 runs); 48 rules covered by failing and passing cases; 18 hook runs passed`); `sh scripts/test-install.sh` (`OK (72 cases)`); `sh scripts/test-upgrade.sh` (`OK (22 cases)`). | PASS |

Overall verdict: PASS
