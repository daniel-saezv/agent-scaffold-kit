# Log: Adoption without dead-ends (0.3.1)

## Entries

### 2026-12-20 (Plan round 1)

- Phase: plan / draft (copilot / gemini-helium)
- Trigger: Initial plan from `docs/tasks/20261220-adoption-no-dead-end/research.md`.
- Research impact: none (research completed in preceding commit).
- Changes: Created `plan.md` with 5 work items, 17 distinct repository files, and 11 acceptance criteria covering `rpi-*`-only skill checks, `pre-push` running only `scripts/rpi-check.sh`, the adoption-task exception, installer and `install-rpi-kit` draft-PR adoption flow, and `0.3.1` release bump.
- Self-review: dependencies OK, non-circular ACs OK, coverage OK (all 5 WIs and 11 ACs mapped), consistency OK (55/55 pairs checked, 0 conflicts), size: 5 work items / 17 distinct files / 11 ACs.
- Check results: `sh scripts/check.sh` exited 0 (`rpi-check: OK`, `OK`).
