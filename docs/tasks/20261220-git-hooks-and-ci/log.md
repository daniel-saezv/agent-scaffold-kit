# Log: Framework-owned git hooks and optional CI

## Entries

### 2026-12-20

- Work item: Plan round 1, copilot-cli / gemini-helium
- Preflight: clean working tree on `task/20261220-git-hooks-and-ci`, matching `origin/task/20261220-git-hooks-and-ci` (`2c1a7d2`).
- Actions: Drafted `plan.md` covering framework-owned `.agents/rpi/hooks/pre-push`, checker validation and temp-repo tests, docs stating host enforcement is optional and never assumed, and optional non-exported `.github/workflows/ci.yml`. Self-review: dependencies PASS, non-circular ACs PASS, coverage PASS, size 4 work items / 7 files / 10 ACs PASS.
- Deviations: none.
- Check results: `sh scripts/check.sh` exited 0 (`rpi-check: OK`, `OK`). Draft PR opened and recorded in `task.yaml`.

### 2026-12-20 — Approval

- Approved by: `daniel-saezv (chat)`
- Approval quote: `"I approve docs/tasks/20261220-git-hooks-and-ci/plan.md"`
- Preflight and sync: clean tree on `task/20261220-git-hooks-and-ci`, remote task branch matched `HEAD` (`65c63bd`); `git fetch origin main` showed 0 commits ahead of `HEAD`.

### 2026-12-20 — Work item 1

- Work item: 1 (AC-1, AC-2, AC-3, AC-4), copilot-cli / gemini-helium
- Preflight: clean tree, synced with `origin/main`.
- Actions: Added executable POSIX `sh` hook `.agents/rpi/hooks/pre-push` (mode `0755`). Resolves base branch from `refs/remotes/origin/HEAD` or `git ls-remote --symref origin HEAD` without assuming `main`; fails closed if unresolved; blocks direct pushes and deletions to `refs/heads/<base_branch>`; runs `sh "$ROOT/scripts/check.sh"` on other pushes.
- Deviations: none.
- Check results: `sh scripts/check.sh` and `dash scripts/check.sh` exit 0.

### 2026-12-20 — Work item 2

- Work item: 2 (AC-5, AC-6), copilot-cli / gemini-helium
- Preflight: clean relative to planned files.
- Actions: Updated `scripts/rpi-check.sh` to require `.agents/rpi/hooks/pre-push` to exist and be executable. Updated `scripts/test-rpi-check.sh` baseline scaffold, added missing/non-executable hook cases, and added 14 isolated temp-repo hook tests (7 cases under both `sh` and `dash`) using inline author/committer env vars so tests work without global git user config.
- Deviations: none.
- Check results: `sh scripts/test-rpi-check.sh` and `dash scripts/test-rpi-check.sh` each passed 184 cases (368 runs) and 14 hook runs.

### 2026-12-20 — Work item 3

- Work item: 3 (AC-7, AC-8), copilot-cli / gemini-helium
- Preflight: clean relative to planned files.
- Actions: Updated `.agents/rpi/WORKFLOW.md` (required scaffold list and `Git hooks and host enforcement` section), `README.md` (generic hook setup and optional host enforcement wording, replacing CI-enforcement assumption), and `docs/DEVELOPMENT.md` (hook setup and optional non-exported CI note).
- Deviations: none.
- Check results: `sh scripts/check.sh` and `dash scripts/check.sh` exit 0.

### 2026-12-20 — Work item 4

- Work item: 4 (AC-9, AC-10), copilot-cli / gemini-helium
- Preflight: clean relative to planned files.
- Actions: Added `.github/workflows/ci.yml` (optional, informational; triggered on `pull_request` and `push`; runs `sh`/`dash` checks and test harness). Left `.agents/rpi/export-paths.txt` unchanged so CI is not exported.
- Deviations: none.
- Check results: YAML validated via `ruby -ryaml` (`ci.yml: valid YAML`). Clean export check will be verified independently in Verify (and pre-commit check passed).
