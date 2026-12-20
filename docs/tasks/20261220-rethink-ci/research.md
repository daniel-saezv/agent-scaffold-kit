# Research: Rethink CI so every check earns its place

## Question

From issue #22 ("[P1] Rethink CI so every check earns its place"):

- Audit every CI workflow, job, trigger, and check in this repository so every check earns its place.
- Checks that protect the default branch (`main`) should be required and meaningful; redundant, slow, or low-value checks should be removed or redesigned.
- Keep CI fast.
- Ensure CI results actually run and are visible on pull requests opened by agents, and document anything a human must configure on the host (rulesets/branch protection/Actions settings).

## Findings

### Current workflows and triggers

1. **`.github/workflows/ci.yml`** (lines 1-60):
   - Named `CI (optional, informational)` with header comments marking it optional and informational.
   - Triggers on `pull_request:` and unfiltered `push:` (lines 8-10). Every push to a branch with an open PR therefore triggers **two identical CI runs** (`push` and `pull_request`). Confirmed on PR #20 commit `2d8c84ee992b925dffbae26559a6d1d4b4afa836`, where `Release and framework version guard` and `Workflow checks (sh and dash)` each appeared twice in `check-runs`.
   - No `concurrency:` block is defined, so superseded runs on rapid pushes are not cancelled.
   - Has two jobs:
     - `release-guard` (`Release and framework version guard`, lines 16-39): fetches full history, resolves `BASE_SHA`, runs `sh scripts/release-check.sh validate` and `sh scripts/release-check.sh framework "$BASE_SHA"`. Runs in ~4s (plus ~6s queue) on run `50679371831`.
     - `check` (`Workflow checks (sh and dash)`, lines 40-59): has `needs: release-guard` (line 42), so it waits for `release-guard` to complete and then queues again (~11s extra latency before starting). Runs 10 commands sequentially in a single step (~73s runtime on run `50679371831`).
2. **`.github/workflows/release.yml`** (lines 1-42):
   - Named `Publish rpi-kit release`, triggers on `push` to `main` (lines 3-6) with `permissions: contents: write`.
   - Guards `if: github.ref == format('refs/heads/{0}', github.event.repository.default_branch)` (line 14).
   - Reruns the exact same 10 shell check commands as `ci.yml` (lines 20-31) before calling `sh scripts/release-check.sh publish "$BASE_SHA" "$GITHUB_SHA"` (line 41). On merge to `main`, both `ci.yml` (`push` on `main`) and `release.yml` run the same 10 commands concurrently.
   - `scripts/test-release-check.sh` extracts and executes the `Publish changed version if needed` step directly from `.github/workflows/release.yml` using `awk`, so that step name and indentation must stay intact (or the test updated in lockstep).

### Redundancy and timings inside the 10-command matrix

Measured locally (where `/bin/sh` is a symlink to `/usr/bin/dash`):

| Command | Local time | Notes |
|---|---|---|
| `sh scripts/check.sh` | ~2.2s | Runs `sh scripts/rpi-check.sh "$ROOT"`, `sh scripts/test-release-check.sh sh`, and `dash scripts/test-release-check.sh dash` (`scripts/check.sh:18-20`). |
| `sh scripts/test-rpi-check.sh` | ~22.7s | Already loops `for shell in sh dash` internally (`scripts/test-rpi-check.sh:202,1094`) — prints `242 cases passed under sh and dash (484 runs); 48 rules covered by failing and passing cases; 18 hook runs passed`. |
| `sh scripts/test-install.sh` | ~16.6s | Runs 72 installer test cases. |
| `sh scripts/test-upgrade.sh` | ~8.6s | Runs 22 upgrade test cases. |
| `sh scripts/test-release-check.sh sh` | ~1.0s | Runs 16 release-check test cases under `sh`. |

- Running both `sh scripts/test-rpi-check.sh` and `dash scripts/test-rpi-check.sh` doubles the slowest suite (~23s -> ~46s) to execute 968 runs instead of 484 for identical coverage.
- Running `sh scripts/check.sh`, `dash scripts/check.sh`, `sh scripts/test-release-check.sh sh`, and `dash scripts/test-release-check.sh dash` executes `test-release-check.sh` **6 times** per workflow run (2 times inside `sh check.sh`, 2 inside `dash check.sh`, and 2 explicitly).
- Because `/bin/sh` points to `dash` on standard Ubuntu runners (`ubuntu-latest`), running `test-install.sh` and `test-upgrade.sh` under both `sh` and `dash` executes the exact same interpreter twice. Running `bash` isn't required for POSIX scripts, and if a distinct shell check is ever desired, `sh` + `dash` only differs where `/bin/sh` is not `dash` (e.g., macOS or Alpine/busybox) or when invoked explicitly.
- Splitting or parallelizing independent suites (`rpi-check` + `release-check` guard/tests, `test-rpi-check.sh`, `test-install.sh`, `test-upgrade.sh`) cuts wall-clock time further while keeping failure reporting clear.

### Host enforcement, ruleset, and agent PR visibility

- **`gh api repos/daniel-saezv/agent-scaffold-kit/rulesets/30067321`** (`default`, active on `~DEFAULT_BRANCH`):
  - Enforces `deletion`, `non_fast_forward`, `pull_request` (`required_approving_review_count: 0`, `require_extra_approval_for_unattributed_changes: true`, `allowed_merge_methods: ["merge","squash","rebase"]`), `code_scanning` (CodeQL `medium_or_higher` security alerts, `errors` alerts), and `required_signatures`.
  - **`required_status_checks` is empty (`[]`)** — no GitHub Actions workflow check is actually required before merging to `main`.
- **`gh api .../branches/main/protection`**, **`.../actions/permissions`**, and **`.../actions/permissions/workflow`** all returned HTTP `403 Resource not accessible by integration`, so agents cannot inspect or modify branch protection, ruleset required checks, or Actions approval settings. A human must configure them on the host.
- On PR #20 (`task/20261220-release-032-light-installer`), five earlier workflow runs (`50676329085`, `50676334072`, `50676381650`, `50676383142`... `50677581425`) ended as `completed/failure` with `jobs: []` and identical `updated_at` (`2026-12-20T21:01:12Z`, the merge timestamp of PR #20), while the final push succeeded on `run_attempt: 2` (`50678547358`).
- `pull_request` triggers run automatically on PRs from same-repo branches opened by agents (unlike fork PRs from first-time contributors, which wait for maintainer approval, or workflows restricted by repo Actions policy). Adding a brief **Host configuration** checklist in `docs/DEVELOPMENT.md` lets the human mark the new CI check(s) as required in ruleset `default` and verify Actions permissions for agent-authored PRs.

### Ownership

- All candidate files are **project-owned** (kit-only, omitted from `.agents/rpi/export-paths.txt`):
  - `.github/workflows/ci.yml`
  - `.github/workflows/release.yml`
  - `scripts/check.sh`
  - `docs/DEVELOPMENT.md`
  - `README.md` (only if cross-referenced wording needs adjustment)
- No framework-owned paths (`.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`) need modification.

## Overlapping work

`none` — `list_pull_requests` returned `[]`, `git ls-remote --heads origin` returned only `refs/heads/main`, and every existing task under `docs/tasks/` (excluding `_template`) has `status: "verified"`.

## Open questions

1. Should `ci.yml` keep running on `push` to `main` after switching branch pushes off `push:` (so `main` shows CI status independently of `release.yml`), or rely on `release.yml` on `main` pushes? (Proposal in Plan: trigger `ci.yml` on `pull_request` targeting `main` and `push` to `main`? Better yet: trigger `ci.yml` on `pull_request` only for PR checks, and keep `release.yml` running the deduplicated checks on `push` to `main` — or call a single reusable workflow `_checks.yml` from both, eliminating duplication completely!)
2. Should `test-install.sh` and `test-upgrade.sh` run once via `sh` on `ubuntu-latest` (where `/bin/sh` is `dash`), or also under `dash` explicitly for clarity/portability? (Proposal: run `sh scripts/test-install.sh` and `sh scripts/test-upgrade.sh` once in CI, plus `test-rpi-check.sh` once since it already loops over `sh` and `dash` internally, and `sh scripts/check.sh` once since it already runs `rpi-check.sh` + `test-release-check.sh` under both `sh` and `dash`.)
3. Which exact check name(s) should the human add to ruleset `default` -> `required_status_checks` on GitHub after this merges? (Proposal: keep stable, concise job/workflow names and list them explicitly in `docs/DEVELOPMENT.md`.)
4. Is `dash scripts/check.sh` still useful in `docs/DEVELOPMENT.md` local contributor guidance? (Same deduplication applies.)

