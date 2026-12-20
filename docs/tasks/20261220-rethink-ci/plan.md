# Plan: Rethink CI so every check earns its place

## Goal

Redesign this repository's kit-only GitHub Actions CI so every check earns its place, runs once without redundant duplication, runs automatically in parallel on pull requests targeting `main`, and protects `main` via two clean required status checks once the human enables them in the repository ruleset.

- **Scope:** project-owned, non-exported files only (`.github/workflows/ci.yml`, `.github/workflows/release.yml`, `docs/DEVELOPMENT.md`). No framework-owned files are modified.
- **Delivery:** branch `task/20261220-rethink-ci` → draft pull request against `main`.

## Overlapping work

`none` — `list_pull_requests` returned `[]`, `git ls-remote --heads origin` returned only `refs/heads/main`, and every existing task under `docs/tasks/` (excluding `_template`) has `status: "verified"`.

## Work items

1. **Redesign `.github/workflows/ci.yml` for PR protection, zero duplication, and speed.** Files: `.github/workflows/ci.yml`.
   - Rename workflow from `CI (optional, informational)` to `CI` and update its header comment to clarify it is kit-only (not exported) and designed to back required checks on `main`.
   - Trigger on `pull_request` targeting `main` (drop unfiltered `push:` so PR commits do not run twice; `release.yml` covers pushes to `main`).
   - Add a `concurrency` group keyed on workflow and PR number/ref with `cancel-in-progress: true` so rapid pushes cancel superseded runs.
   - Remove `needs: release-guard` so `release-guard` (`Release guard`) and `checks` (`Checks`) run in parallel.
   - In `checks`, replace the redundant 10-command matrix with the 4 deduplicated commands: `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh`.
   - **AC-1, AC-2, AC-3, AC-4, AC-5.**

2. **Align `.github/workflows/release.yml` with the deduplicated check commands.** Files: `.github/workflows/release.yml`.
   - Replace the redundant 10-command block in `Check and publish version` with the same 4 deduplicated commands (`sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, `sh scripts/test-upgrade.sh`).
   - Keep the `on: push: branches: [main]` trigger, full-ref `if:` guard, `permissions: contents: write`, and the exact `Publish changed version if needed` step name and script body so `scripts/test-release-check.sh` continues to extract and test it cleanly.
   - **AC-6, AC-7.**

3. **Document the redesigned CI and required host configuration in `docs/DEVELOPMENT.md`.** Files: `docs/DEVELOPMENT.md`.
   - Update the contributor verification command list and CI description to match the 4 deduplicated commands, the renamed `CI` workflow, the `pull_request` trigger (no duplicate branch `push`), and parallel execution.
   - Add a `### Host configuration (required for enforcement)` subsection listing the exact human-only GitHub settings (agents receive HTTP 403 on these endpoints): add `Release guard` and `Checks` to ruleset `default` (`required_status_checks`), and verify **Settings → Actions → General** allows workflows to run on pull requests opened by agents without manual approval stalls.
   - Keep the statement that `.github/workflows/ci.yml` is kit-only and not exported.
   - **AC-8, AC-9.**

## Acceptance criteria

- AC-1: `.github/workflows/ci.yml` is valid YAML named `CI`, triggered only on `pull_request` targeting `main` (no unfiltered `push:` trigger), with a `concurrency` group that sets `cancel-in-progress: true`, and header comments identifying it as kit-only (not exported).
- AC-2: `.github/workflows/ci.yml` defines exactly two jobs, `release-guard` (`name: Release guard`) and `checks` (`name: Checks`), with no `needs:` dependency between them so they run in parallel.
- AC-3: The `Release guard` job in `.github/workflows/ci.yml` runs `sh scripts/release-check.sh validate` and `sh scripts/release-check.sh framework "$BASE_SHA"` against the PR base revision.
- AC-4: The `Checks` job in `.github/workflows/ci.yml` runs exactly the four commands `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` (no duplicate `dash` runs of `check.sh`, `test-rpi-check.sh`, `test-install.sh`, `test-upgrade.sh`, or extra `test-release-check.sh` calls).
- AC-5: On a pull request commit pushed to `task/20261220-rethink-ci`, `CI` triggers once (not twice) and reports both `Release guard` and `Checks` passing.
- AC-6: `.github/workflows/release.yml` is valid YAML whose check step runs the exact four deduplicated commands (`sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, `sh scripts/test-upgrade.sh`) and preserves the `on: push: branches: [main]` trigger, full-ref `if:` guard, `permissions: contents: write`, and `Publish changed version if needed` step.
- AC-7: Running `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` locally all exit 0 (covering `scripts/test-release-check.sh`'s extraction of `.github/workflows/release.yml`).
- AC-8: `docs/DEVELOPMENT.md` describes the `CI` workflow accurately (kit-only, not exported, `pull_request` on `main`, parallel jobs, four deduplicated check commands) with no stale references to the old 8/10-command matrix or `CI (optional, informational)`.
- AC-9: `docs/DEVELOPMENT.md` includes a `### Host configuration (required for enforcement)` subsection naming `Release guard` and `Checks` for ruleset `default` (`required_status_checks`) and Actions PR approval settings for agent-opened pull requests.

## Risks and out of scope

- **Host configuration is human-only:** The repository ruleset API (`required_status_checks`) and Actions permissions API return HTTP 403 to agents, so enforcing `Release guard` and `Checks` on `main` requires a human to update GitHub settings after (or alongside) merge.
- **Portability:** On `ubuntu-latest`, `/bin/sh` is `dash`, and `test-rpi-check.sh` / `check.sh` already test `sh` and `dash` explicitly. If CI ever adds a non-Debian runner (e.g., macOS or Alpine), explicit shell matrix testing should be revisited in a separate task.
- **Out of scope:** Changing `scripts/check.sh`, `scripts/release-check.sh`, `scripts/test-release-check.sh`, `README.md`, or any framework-owned file (`.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`).

## Self-review

- **Dependencies:** WI-1 (`.github/workflows/ci.yml`), WI-2 (`.github/workflows/release.yml`), and WI-3 (`docs/DEVELOPMENT.md`) are independent or ordered naturally (workflows before docs). No work item depends on a later work item. **PASS.**
- **Non-circular ACs:** Every AC (AC-1 through AC-9) checks concrete file contents, local command exit codes, or a PR CI run on `task/20261220-rethink-ci`; none depends on its own verification result, Verify running, or marking the PR ready. **PASS.**
- **Coverage:**
  - WI-1: workflow name, kit-only comment, `pull_request` on `main` trigger (no unfiltered `push:`), `concurrency` with `cancel-in-progress: true` -> AC-1; two parallel jobs (`Release guard`, `Checks`, no `needs:`) -> AC-2; release guard commands -> AC-3; four deduplicated check commands -> AC-4; single PR trigger & visible passing checks -> AC-5.
  - WI-2: four deduplicated check commands and preserved trigger/`if:`/permissions/`Publish changed version if needed` step -> AC-6; local suite including `test-release-check.sh` extraction -> AC-7.
  - WI-3: updated CI description and 4-command list with no stale references -> AC-8; `### Host configuration (required for enforcement)` subsection naming `Release guard`, `Checks`, ruleset `default`, and Actions PR settings -> AC-9.
  - All 9 ACs are covered by a work item. **PASS.**
- **Consistency:** All 36 pairs of AC-1..AC-9 checked against each other, the 3 work items, and `## Goal`; no conflicts found. **PASS.**
- **Amendment:** Not applicable (initial draft, pre-approval).
- **Size:** 3 work items, 3 distinct repository files (`.github/workflows/ci.yml`, `.github/workflows/release.yml`, `docs/DEVELOPMENT.md`), 9 acceptance criteria. Fits easily in one session. **PASS.**

## Amendments
