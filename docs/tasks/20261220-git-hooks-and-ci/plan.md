# Plan: Framework-owned git hooks and optional CI

## Goal

Add a framework-owned POSIX `sh` `pre-push` git hook under `.agents/rpi/hooks/pre-push` that blocks direct pushes (and deletions) to the resolved remote base branch and runs `scripts/check.sh` on other pushes. Update workflow and seed docs to document enabling the hook and to state clearly that host enforcement such as branch protection or required CI is optional and never assumed. Add an optional, informational GitHub Actions CI workflow (`.github/workflows/ci.yml`) for rpi-kit's own repository only, omitted from `.agents/rpi/export-paths.txt`.

Delivery branch: `task/20261220-git-hooks-and-ci` targeting `main` via a draft pull request.

## Overlapping work

`none` — checked `gh pr list --state open` (empty), `git ls-remote --heads origin` (only `refs/heads/main`), and `docs/tasks/` (only completed `20261220-workflow-rules`).

## Work items

1. **Add framework-owned `pre-push` hook.** Files: `.agents/rpi/hooks/pre-push`. Create an executable POSIX `sh` hook inside the already-exported `.agents/rpi/` directory. Resolve the repository root with `git rev-parse --show-toplevel` and the base branch from `git symbolic-ref --quiet --short refs/remotes/origin/HEAD` (stripping `origin/`), falling back to `git ls-remote --symref origin HEAD` without assuming `main`; fail closed if neither resolves. Read `<local ref> <local oid> <remote ref> <remote oid>` lines from stdin, reject any push or deletion whose remote ref is `refs/heads/<base_branch>`, and otherwise run `sh "$ROOT/scripts/check.sh"`, exiting non-zero on failure. **AC-1, AC-2, AC-3, AC-4.**
2. **Validate and test the hook in the checker suite.** Files: `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`. Require `.agents/rpi/hooks/pre-push` to exist and be executable in `scripts/rpi-check.sh`. Update the generated baseline fixture in `scripts/test-rpi-check.sh` to include the hook and add isolated temporary-repo tests covering base-branch push blocking, base-branch deletion blocking, non-base push with passing and failing `scripts/check.sh`, non-`main` base branch resolution, and fail-closed behavior when the base branch cannot be resolved. **AC-5, AC-6.**
3. **Update docs for hook setup and optional host enforcement.** Files: `.agents/rpi/WORKFLOW.md`, `README.md`, `docs/DEVELOPMENT.md`. Document `git config core.hooksPath .agents/rpi/hooks` in `.agents/rpi/WORKFLOW.md` and `README.md`, add `.agents/rpi/hooks/pre-push` to the required scaffold list in `.agents/rpi/WORKFLOW.md`, and state explicitly in both that host enforcement (such as branch protection or required CI) is optional and never assumed. Keep `README.md` generic with no kit-specific notes or links to `docs/DEVELOPMENT.md`. In non-exported `docs/DEVELOPMENT.md`, document the hook setup and the optional, informational CI workflow for rpi-kit's own repository only. **AC-7, AC-8.**
4. **Add optional, informational CI workflow for rpi-kit only.** Files: `.github/workflows/ci.yml`. Create a workflow triggered on `pull_request` and `push` that runs `sh scripts/check.sh`, `dash scripts/check.sh`, `sh scripts/test-rpi-check.sh`, and `dash scripts/test-rpi-check.sh`, clearly commented as optional and informational. Leave `.agents/rpi/export-paths.txt` unchanged so `.github/workflows/ci.yml` is not exported. **AC-9, AC-10.**

## Acceptance criteria

- AC-1: `.agents/rpi/hooks/pre-push` exists, is executable, uses POSIX `sh`, and is included by `.agents/rpi` in `.agents/rpi/export-paths.txt`.
- AC-2: Executing `.agents/rpi/hooks/pre-push` with a stdin ref line updating or deleting `refs/heads/<base_branch>` exits non-zero and prints a diagnostic explaining that direct pushes to the base branch are blocked.
- AC-3: Executing `.agents/rpi/hooks/pre-push` with a stdin ref line pushing a non-base branch runs `sh scripts/check.sh`, exiting 0 when it passes and non-zero when it fails.
- AC-4: `.agents/rpi/hooks/pre-push` resolves the base branch from `refs/remotes/origin/HEAD` or `git ls-remote --symref origin HEAD` without assuming `main`, and exits non-zero when neither resolves.
- AC-5: `scripts/rpi-check.sh` fails when `.agents/rpi/hooks/pre-push` is missing or not executable.
- AC-6: `sh scripts/test-rpi-check.sh` and `dash scripts/test-rpi-check.sh` exit 0 and verify base-branch push blocking, base-branch deletion blocking, non-base push with passing and failing `scripts/check.sh`, non-`main` base branch resolution, and unresolvable base-branch fail-closed behavior in isolated temporary git repositories.
- AC-7: `.agents/rpi/WORKFLOW.md` and `README.md` document enabling the hook via `git config core.hooksPath .agents/rpi/hooks` and explicitly state that host enforcement such as branch protection or required CI is optional and never assumed; `README.md` remains generic with no kit-specific notes or links to `docs/DEVELOPMENT.md`.
- AC-8: `docs/DEVELOPMENT.md` documents the optional, informational CI workflow as belonging only to rpi-kit's own repository and not exported.
- AC-9: `.github/workflows/ci.yml` is valid YAML triggered on `pull_request` and `push`, runs `sh scripts/check.sh`, `dash scripts/check.sh`, `sh scripts/test-rpi-check.sh`, and `dash scripts/test-rpi-check.sh`, and is commented as optional and informational.
- AC-10: A clean export generated from `.agents/rpi/export-paths.txt` using the `git archive` procedure in `docs/DEVELOPMENT.md` contains `.agents/rpi/hooks/pre-push`, excludes `.github/workflows/ci.yml` and `docs/DEVELOPMENT.md`, and passes `sh scripts/check.sh` unchanged.

## Risks and out of scope

- Git does not activate tracked hooks automatically for security reasons; adopting repositories and contributors must opt in by running `git config core.hooksPath .agents/rpi/hooks`.
- Using `--no-verify` bypasses client-side git hooks; host-side branch protection and required CI remain optional defenses that are never assumed.
- If a repository already uses `core.hooksPath` for project-specific hooks, configuring `.agents/rpi/hooks` replaces that setting; composing custom hooks is out of scope for this task.
- Installer/updater scripts, dedicated `.agents/rpi/seeds/` files, and server-side branch protection configuration are out of scope.

## Self-review

- **Dependencies:** PASS — WI-1 adds the hook; WI-2 validates and tests it; WI-3 documents the hook and optional enforcement; WI-4 adds the non-exported CI workflow calling the checks. No item depends on a later one.
- **Non-circular ACs:** PASS — Every AC is objectively checkable against files, script exit codes, or a clean export; none depends on Verify running or PR readiness.
- **Coverage:** PASS — WI-1 covers AC-1..AC-4; WI-2 covers AC-5..AC-6; WI-3 covers AC-7..AC-8; WI-4 covers AC-9..AC-10.
- **Size:** 4 work items, 7 distinct repository files, 10 acceptance criteria. PASS — fits cleanly in one implementation and review session.

## Amendments
