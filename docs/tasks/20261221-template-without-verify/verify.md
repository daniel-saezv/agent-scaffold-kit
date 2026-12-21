# Verify: Exclude verify.md when scaffolding a new task

Verifier: GitHub Copilot CLI / unknown. Session: separate session; shares tool (`GitHub Copilot CLI`) with the WI-1 implementer (verifier model unavailable).
Synced revision: 0b460556f9c6885e4354de97b11cbdae79c0e150 (informative reference only).

Implemented by: GitHub Copilot / gpt-6-luna; GitHub Copilot CLI / gemini-helium

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | File review and branch diff (`git diff 58c24424a1c943bfd506d45714f8775db8690764...HEAD`) | `.agents/rpi/WORKFLOW.md:21` and `.agents/skills/rpi-research/SKILL.md:17` both instruct copying `task.yaml`, `research.md`, `plan.md`, and `log.md` from `docs/tasks/_template/` and leaving `verify.md` out until Verify. | PASS |
| AC-2 | File review, `sh scripts/check.sh`, and `sh scripts/rpi-check.sh` on a temporary Research-phase probe task without `verify.md` | `.agents/rpi/WORKFLOW.md:21`, `.agents/skills/rpi-research/SKILL.md:17`, and `.agents/skills/rpi-verify/SKILL.md:37` state `verify.md` is created from the template during Verify. `docs/tasks/_template/verify.md` is preserved. `sh scripts/check.sh` exited 0 (`rpi-check: OK`, sync-check and release-check tests passed, `OK`). Probe task at `phase: "research"` without `verify.md` passed `sh scripts/rpi-check.sh` (`rpi-check: OK`, exit 0); probe removed afterward. | PASS |

Overall verdict: PASS
