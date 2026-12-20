# Log: Adoption without dead-ends (0.3.1)

## Entries

### 2026-12-20 (Plan round 1)

- Phase: plan / draft (copilot / gemini-helium)
- Trigger: Initial plan from `docs/tasks/20261220-adoption-no-dead-end/research.md`.
- Research impact: none (research completed in preceding commit).
- Changes: Created `plan.md` with 5 work items, 17 distinct repository files, and 11 acceptance criteria covering `rpi-*`-only skill checks, `pre-push` running only `scripts/rpi-check.sh`, the adoption-task exception, installer and `install-rpi-kit` draft-PR adoption flow, and `0.3.1` release bump.
- Self-review: dependencies OK, non-circular ACs OK, coverage OK (all 5 WIs and 11 ACs mapped), consistency OK (55/55 pairs checked, 0 conflicts), size: 5 work items / 17 distinct files / 11 ACs.
- Check results: `sh scripts/check.sh` exited 0 (`rpi-check: OK`, `OK`).

### 2026-12-20 (Approval)

- Approved by: `daniel-saezv (chat)` on `2026-12-20`
- Approval quote: `approved docs/tasks/20261220-adoption-no-dead-end/plan.md`

### 2026-12-20 (WI-1)

- Work item: WI-1 (AC-1, AC-2, AC-4, AC-11)
- Implemented by: copilot / gemini-helium
- Preflight: clean working tree; `task/20261220-adoption-no-dead-end` matches remote (`6d2f1d8`); synced with `origin/main` (`0` behind, `3` ahead).
- Actions: Scoped skill loop in `scripts/rpi-check.sh` to `.agents/skills/rpi-*`; updated `RPI-SKILL-FRONTMATTER` scope and added project-owned skill note in `.agents/rpi/CHECKER.md` (no rule IDs added/renamed/retired); replaced non-`rpi-*` skill test with `project-owned-skill-exempt`, `additional-rpi-skill`, `malformed-additional-rpi-skill`, `additional-rpi-skill-name-mismatch`, and `additional-rpi-skill-blank-description` in `scripts/test-rpi-check.sh`.
- Deviations: none.
- Check results: `sh scripts/check.sh` exited 0 (`rpi-check: OK`, `OK`); `sh scripts/test-rpi-check.sh` exited 0 (242 cases under sh and dash, 48 rules covered, 14 hook runs passed).

### 2026-12-20 (WI-2)

- Work item: WI-2 (AC-3, AC-4, AC-11)
- Implemented by: copilot / gemini-helium
- Preflight: clean working tree after WI-1 push (`928df88`); synced with `origin/main`.
- Actions: Updated `.agents/rpi/hooks/pre-push` to check for and execute `sh "$ROOT/scripts/rpi-check.sh" "$ROOT"` (and updated its header comment), keeping base-branch push/deletion blocking and fail-closed base resolution unchanged; updated `scripts/test-rpi-check.sh` `make_hook_repo` to stub `scripts/rpi-check.sh` and added `allow-task-push-when-project-check-fails` and `fail-closed-missing-rpi-check` cases under both `sh` and `dash`.
- Deviations: none.
- Check results: `sh scripts/check.sh` exited 0 (`rpi-check: OK`, `OK`); `sh scripts/test-rpi-check.sh` exited 0 (242 cases under sh and dash, 48 rules covered, 18 hook runs passed).
