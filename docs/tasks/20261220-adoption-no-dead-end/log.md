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

### 2026-12-20 (WI-3)

- Work item: WI-3 (AC-5, AC-6, AC-11)
- Implemented by: copilot / gemini-helium
- Preflight: clean working tree after WI-2 push (`6ce4c22`); synced with `origin/main`.
- Actions: Updated `.agents/rpi/WORKFLOW.md` (152 lines <= 160), `.agents/skills/rpi-research/SKILL.md` (35 <= 80), `.agents/skills/rpi-plan/SKILL.md` (71 <= 80), `.agents/skills/rpi-implement/SKILL.md` (40 <= 80), and `.agents/skills/rpi-verify/SKILL.md` (62 <= 80) to document `rpi-*`-only skill frontmatter validation, `pre-push` running only `scripts/rpi-check.sh`, install as the first commit of the adoption task on the same branch and draft PR, the adoption-task exception (Research/Plan/Implement only, `rpi-check.sh` always required, Verify requires every check in `scripts/check.sh`), and normal rules for all later tasks. Updated `.agents/rpi/seeds/AGENTS.md` and `.agents/rpi/seeds/README.md`.
- Deviations: none.
- Check results: `sh scripts/check.sh` exited 0 (`rpi-check: OK`, `OK`).

### 2026-12-20 (WI-4)

- Work item: WI-4 (AC-7, AC-8, AC-9, AC-11)
- Implemented by: copilot / gemini-helium
- Preflight: clean working tree after WI-3 push (`4edc5ef`); synced with `origin/main`.
- Actions: Updated `scripts/install.sh` hook-chaining hint from `sh scripts/check.sh` to `sh scripts/rpi-check.sh` and updated its reconcile recommendation (preserving `reconcile these files`) to make install the first commit of the adoption task on the same branch and draft PR; updated `skills/install-rpi-kit/SKILL.md` so step 8 gates only on `sh scripts/rpi-check.sh`, step 9 commits install as the first commit of the adoption task, step 10 opens a draft PR, and step 11 starts the adoption task reusing that branch and draft PR until Verify passes every check in `sh scripts/check.sh`; added assertions for the hook-chaining hint and `install-rpi-kit` step 8/step 10 in `scripts/test-install.sh`.
- Deviations: none.
- Check results: `sh scripts/check.sh` exited 0 (`rpi-check: OK`, `OK`); `sh scripts/test-install.sh` exited 0 (72 cases).

### 2026-12-20 (WI-5)

- Work item: WI-5 (AC-10, AC-11)
- Implemented by: copilot / gemini-helium
- Preflight: clean working tree after WI-4 push (`6e6a593`); synced with `origin/main`.
- Actions: Bumped release version to `0.3.1` in `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md` (`Pinned version:`), and `README.md` (`scripts/upgrade.sh` example); updated `README.md` and `docs/DEVELOPMENT.md` for the `0.3.1` adoption flow and `pre-push` running `scripts/rpi-check.sh`.
- Deviations: none.
- Check results: all 8 commands in `docs/DEVELOPMENT.md` exited 0 (`sh`/`dash` `check.sh`: `rpi-check: OK`, `OK`; `sh`/`dash` `test-rpi-check.sh`: 242 cases, 48 rules, 18 hook runs; `sh`/`dash` `test-install.sh`: 72 cases; `sh`/`dash` `test-upgrade.sh`: 22 cases).
