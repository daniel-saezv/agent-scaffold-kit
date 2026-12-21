# Verify: Exclude verify.md when scaffolding a new task

Verifier: GitHub Copilot CLI / unknown. Session: separate session; shares tool (`GitHub Copilot CLI`) with the WI-1/WI-2 implementer (verifier model unavailable).
Synced revision: 4b2761e27690d33b9f90dac30a7f4fad3e4a6bd5 (informative reference only).

Implemented by: GitHub Copilot / gpt-6-luna; GitHub Copilot CLI / gemini-helium

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | File review and branch diff (`git diff origin/main...HEAD`) | `.agents/rpi/WORKFLOW.md:21` and `.agents/skills/rpi-research/SKILL.md:17` both instruct copying `task.yaml`, `research.md`, `plan.md`, and `log.md` from `docs/tasks/_template/` and leaving `verify.md` out until Verify. | PASS |
| AC-2 | File review, `sh scripts/check.sh`, and temporary Research-phase probe without `verify.md` | `.agents/rpi/WORKFLOW.md:21` and `.agents/skills/rpi-research/SKILL.md:17` state `verify.md` is created from the template during Verify. `sh scripts/check.sh` exited 0 (`rpi-check: OK`, `OK`). Probe task at `docs/tasks/20261221-verify-probe` (`phase: "research"`, no `verify.md`) passed `sh scripts/rpi-check.sh` (`PROBE_RC=0`) and was removed. | PASS |
| AC-3 | File review and `sh scripts/release-check.sh framework 58c24424a1c943bfd506d45714f8775db8690764` | `.agents/rpi/VERSION:1` is `0.4.4`; `skills/install-rpi-kit/SKILL.md:8` is `Pinned version: 0.4.4`; `README.md:54` uses `--branch v0.4.4`; `README.md:77-78` use `0.4.4` for both `scripts/upgrade.sh` examples. `release-check.sh` exited 0 (`version 0.4.4 and skill pin match`, `framework version guard passed`). | PASS |

Overall verdict: PASS
