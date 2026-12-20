# Log: Rethink CI so every check earns its place

## Entries

### 2026-12-20 Plan round 1

- Trigger: Initial plan from issue #22 and Research findings in `docs/tasks/20261220-rethink-ci/research.md`.
- Research impact: none (initial plan round).
- Actions: Drafted `docs/tasks/20261220-rethink-ci/plan.md` covering `.github/workflows/ci.yml`, `.github/workflows/release.yml`, and `docs/DEVELOPMENT.md`. Set `task.yaml` to `phase: "plan"`, `status: "draft"`.
- Self-review: 3 work items, 3 distinct files, 9 ACs; dependencies, non-circular ACs, coverage, consistency (36 pairs, 0 conflicts), and size all PASS.

### 2026-12-20 Approval

- Approval: the human replied "I approve the plan" in chat, approving `docs/tasks/20261220-rethink-ci/plan.md`. Recorded as `approved_by: "daniel-saezv (chat)"`, `approved_at: "2026-12-20"`.
- Preflight: working tree clean; `task/20261220-rethink-ci` matches `origin/task/20261220-rethink-ci`.
- Sync: `origin/main` is an ancestor of `HEAD` (`UP_TO_DATE`), no merge or scope change needed.

### 2026-12-20 WI-1 implementation (AC-1, AC-2, AC-3, AC-4, AC-5)

- Work item: 1 (AC-1, AC-2, AC-3, AC-4, AC-5)
- Implemented by: copilot-cli / gemini-helium
- Preflight: clean working tree; `task/20261220-rethink-ci` synced with `origin/main`.
- Actions: Rewrote `.github/workflows/ci.yml` as `CI` (kit-only, not exported), triggered only on `pull_request` targeting `main`, with a `concurrency` group (`cancel-in-progress: true`), two parallel jobs (`Release guard` and `Checks`, no `needs:`), `release-guard` running `validate` and `framework "$BASE_SHA"`, and `checks` running the 4 deduplicated commands (`sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, `sh scripts/test-upgrade.sh`).
- Deviations: none.
- Check results: YAML parsed cleanly; PR CI verification happens on push.

### 2026-12-20 WI-2 implementation (AC-6, AC-7)

- Work item: 2 (AC-6, AC-7)
- Implemented by: copilot-cli / gemini-helium
- Preflight: clean working tree; `task/20261220-rethink-ci` synced with `origin/main`.
- Actions: Updated `.github/workflows/release.yml` to run the same 4 deduplicated commands in `Run deduplicated checks`, preserving `on: push: branches: [main]`, full-ref `if:` guard, `permissions: contents: write`, and the `Publish changed version if needed` step.
- Deviations: none.
- Check results: YAML parsed cleanly; all 4 local commands exited 0.

### 2026-12-20 WI-3 implementation (AC-8, AC-9)

- Work item: 3 (AC-8, AC-9)
- Implemented by: copilot-cli / gemini-helium
- Preflight: clean working tree; `task/20261220-rethink-ci` synced with `origin/main`.
- Actions: Updated `docs/DEVELOPMENT.md` to reflect the 4 deduplicated commands (including the `## Releasing` reference), the renamed `CI` workflow (`pull_request` on `main`, parallel `Release guard` and `Checks`), and added `### Host configuration (required for enforcement)` documenting the human-only ruleset and Actions settings.
- Deviations: none.
- Check results: `grep` confirmed no stale `eight` (command list) or `optional, informational` references remain; `sh scripts/check.sh` exited 0.
