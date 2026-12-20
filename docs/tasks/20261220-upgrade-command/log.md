# Log: upgrade command for installed projects

## Entries

### 2026-12-20

- Round: plan round 1 (claude-code / claude-sonnet-5-5)
- Preflight: working tree clean; task branch matches its remote.
- Actions: wrote `plan.md` from `research.md` using the human's accepted recommendations; set `task.yaml` to `plan` / `draft`.
- Research impact: no research impact.
- Deviations: none.
- Self-review: dependencies PASS, non-circular ACs PASS, coverage PASS; size 4 work items, 8 files, 10 ACs.

### 2026-12-20 approval

- Approval: the human replied in chat "Approve plan.md" to the request to approve `docs/tasks/20261220-upgrade-command/plan.md`. Recorded as `approved_by: "daniel-saezv (chat)"`.
- Preflight: working tree clean; `origin/main` has no commits beyond the task branch's base, so no sync needed.

### 2026-12-20 implementation

- Work item: 1 (AC-1), claude-code / claude-sonnet-5-5 — added `.agents/rpi/VERSION` (`0.1.0`) and `.agents/rpi/task-schemas.txt` (`1`).
- Work item: 2 (AC-2 to AC-8) — added `scripts/upgrade.sh` (validation, staging, replace-and-prune, version record).
- Work item: 3 (AC-9) — added `scripts/test-upgrade.sh` (18 cases) and the two CI lines.
- Work item: 4 (AC-10) — documented the command in `README.md`, `docs/DEVELOPMENT.md`, and `WORKFLOW.md` section 10.
- Preflight and sync: clean tree; `origin/main` had no new commits.
- Deviations: none. `scripts/install.sh` unchanged. The test fixture's real task is removed before running the target's `scripts/check.sh`, because it is a template copy with placeholders.
- Check results: `sh`/`dash` of `scripts/check.sh`, `test-rpi-check.sh`, `test-install.sh`, `test-upgrade.sh` all pass.
