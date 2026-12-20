# Log: self-hosted runner for this repository's CI, safe for a public repository

## Entries

### 2026-12-20

- Round: Research and Plan, published together. Self-review counts: 3 work items, 4 files, 6 ACs.
- Planned by: claude-code / claude-sonnet-5-5
- Preflight: working tree clean; base `main` resolved with `git ls-remote --symref origin HEAD`; branch is up to date with `origin/main`.
- Actions: wrote `research.md` and `plan.md`; no independent plan review requested.
- Deviations: `task_branch` is `claude/serene-ride-x61gr4`, not `task/<id>`, because the session may push only to that branch.
- Check results: see commit report.

### 2026-12-20 (Implement)

- Approval: human message "Apruebo el plan" in response to the request "¿Apruebas docs/tasks/20261220-self-hosted-runner/plan.md para implementarlo?"; recorded in `task.yaml` as `approved_by` daniel-saezv (chat), `approved_at` 2026-12-20.
- Work item: 1, 2, 3 (AC-1 to AC-6)
- Implemented by: claude-code / claude-sonnet-5-5
- Preflight: working tree clean; `origin/main` has not moved past the task branch, so no sync merge was needed (PRs 19 and 20 are still open).
- Actions: `ci.yml` runner expression, `timeout-minutes`, `persist-credentials: false`; new `scripts/check-ci-safety.sh` called from `scripts/check.sh`; "Self-hosted runner" section in `docs/DEVELOPMENT.md`. Guard script tried on a copy with `pull_request_target` (exit 1), a copy with `runs-on: self-hosted` (exit 1) and the real workflows (exit 0), under sh and dash.
- Deviations: none.
- Check results: see commit report.
