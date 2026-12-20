# Plan: POSIX sh install command and dedicated seeds

## Goal

Provide a dependency-free POSIX `sh` install command (`scripts/install.sh`) that installs the RPI framework into a new or existing repository and enables its `pre-push` git hook without overwriting existing project files. Move the generic root seeds into `.agents/rpi/seeds/` so they are separate from rpi-kit's own files, update `.agents/rpi/export-paths.txt` to list only framework-owned paths, and rewrite the root `README.md` to describe rpi-kit itself. Upgrades are out of scope.

Delivery branch: `task/20261220-install-command` targeting `main` via a draft pull request.

## Overlapping work

`none` — checked `gh pr list --state open` (empty), `git ls-remote --heads origin` (only `refs/heads/main`), and `docs/tasks/` (only completed `20261220-workflow-rules`, `20261220-merge-strategy-agnostic`, and `20261220-git-hooks-and-ci`).

## Work items

1. **Create dedicated generic seeds under `.agents/rpi/seeds/` and narrow `export-paths.txt`.** Files: `.agents/rpi/seeds/AGENTS.md`, `.agents/rpi/seeds/README.md`, `.agents/rpi/seeds/check.sh`, `.agents/rpi/export-paths.txt`. Copy the current generic root `AGENTS.md`, `README.md`, and `scripts/check.sh` into `.agents/rpi/seeds/` (with `check.sh` executable), keeping them generic with no kit-specific contributor notes or links to `docs/DEVELOPMENT.md`. Leave rpi-kit's own `AGENTS.md` and `scripts/check.sh` in place so rpi-kit continues to pass `scripts/rpi-check.sh`. Remove `AGENTS.md`, `README.md`, and `scripts/check.sh` from `.agents/rpi/export-paths.txt` so the manifest lists only framework-owned paths (which already include `.agents/rpi`, covering `seeds/`). **AC-1, AC-2.**
2. **Add POSIX `sh` installer `scripts/install.sh`.** Files: `scripts/install.sh`. Create an executable POSIX `sh` script with no external dependencies beyond POSIX utilities and `git`. Accept one argument (`<target-dir>`), reject missing/extra arguments or non-directory existing paths, and create `<target-dir>` if it does not exist. Copy each path listed in `.agents/rpi/export-paths.txt` from the kit root into `<target-dir>` file-by-file without ever overwriting an existing destination file (printing a skip message when a file already exists and preserving executable bits). Copy `.agents/rpi/seeds/AGENTS.md` to `AGENTS.md`, `.agents/rpi/seeds/README.md` to `README.md`, and `.agents/rpi/seeds/check.sh` to `scripts/check.sh` (executable) only when absent. When `<target-dir>` is inside a git work tree, set `core.hooksPath` to `.agents/rpi/hooks` only if it is unset or already `.agents/rpi/hooks`; if it is set to a different value, leave it unchanged and print a warning. If `<target-dir>` is not a git repository, print a warning without running `git init`. Do not list `scripts/install.sh` in `.agents/rpi/export-paths.txt`. **AC-3, AC-4, AC-5, AC-6, AC-7.**
3. **Rewrite root `README.md` and update workflow/contributor docs.** Files: `README.md`, `.agents/rpi/WORKFLOW.md`, `docs/DEVELOPMENT.md`. Rewrite the root `README.md` to describe rpi-kit itself (overview, install command, installed layout and ownership, git hook activation and optional host enforcement, upgrades out of scope, link to `docs/DEVELOPMENT.md`). Update `.agents/rpi/WORKFLOW.md` section 10 to document `.agents/rpi/seeds/` instead of root `README.md` as the seed location. Update `docs/DEVELOPMENT.md` to reflect dedicated seeds under `.agents/rpi/seeds/`, `scripts/install.sh`, `scripts/test-install.sh`, and the narrowed `.agents/rpi/export-paths.txt` manifest. **AC-8, AC-9.**
4. **Add installer tests and wire them into rpi-kit CI.** Files: `scripts/test-install.sh`, `.github/workflows/ci.yml`. Create an executable POSIX `sh` test script (`scripts/test-install.sh`) using isolated temporary directories outside the repository (cleaned up on exit) covering: fresh non-git directory install (passing `sh "$TARGET/scripts/check.sh"` and warning about git hook), existing git repo install (enabling `core.hooksPath` and passing `sh "$TARGET/scripts/check.sh"`), never overwriting existing project files or existing files at framework paths, leaving a custom pre-existing `core.hooksPath` untouched with a warning, and rejecting invalid arguments or a regular-file target. Update `.github/workflows/ci.yml` to run `sh scripts/test-install.sh` and `dash scripts/test-install.sh` alongside the existing checker runs. **AC-10.**

## Acceptance criteria

- AC-1: `.agents/rpi/seeds/AGENTS.md`, `.agents/rpi/seeds/README.md`, and executable `.agents/rpi/seeds/check.sh` exist, are generic (no kit-specific notes or links to `docs/DEVELOPMENT.md`), and are covered by `.agents/rpi` in `.agents/rpi/export-paths.txt`.
- AC-2: `.agents/rpi/export-paths.txt` lists only framework-owned paths and omits root `AGENTS.md`, `README.md`, `scripts/check.sh`, `scripts/install.sh`, `scripts/test-install.sh`, `docs/DEVELOPMENT.md`, and `.github/workflows/ci.yml`.
- AC-3: `scripts/install.sh` exists, is executable, uses POSIX `sh` with no non-POSIX or third-party dependencies, and exits non-zero with a diagnostic on missing arguments, extra arguments, or when the target path exists and is not a directory.
- AC-4: Running `scripts/install.sh` on a new non-git directory creates it, installs all manifest paths and the three seeds (preserving executable bits on `.agents/rpi/hooks/pre-push` and `scripts/check.sh`), prints a warning that git hook activation was skipped, and the installed directory passes `sh "$TARGET/scripts/check.sh"`.
- AC-5: Running `scripts/install.sh` on an existing git repository installs missing framework paths and seeds, sets local `core.hooksPath` to `.agents/rpi/hooks`, and the target repository passes `sh "$TARGET/scripts/check.sh"`.
- AC-6: Running `scripts/install.sh` on a directory with pre-existing `AGENTS.md`, `README.md`, `scripts/check.sh`, or files under framework-owned paths leaves every existing file byte-for-byte unchanged and reports each skipped file.
- AC-7: Running `scripts/install.sh` on a git repository whose local `core.hooksPath` is already set to another path leaves `core.hooksPath` unchanged and prints a warning.
- AC-8: Root `README.md` describes rpi-kit itself (including the `scripts/install.sh` command, `.agents/rpi/seeds/` layout, ownership, git hooks, and that upgrades are out of scope) rather than serving as a generic `# Project` seed.
- AC-9: `.agents/rpi/WORKFLOW.md` and `docs/DEVELOPMENT.md` describe `.agents/rpi/seeds/` as the generic seed location and accurately reflect the updated `.agents/rpi/export-paths.txt` manifest and `scripts/install.sh` usage.
- AC-10: `sh scripts/test-install.sh` and `dash scripts/test-install.sh` exit 0, and `.github/workflows/ci.yml` runs both commands alongside the existing checks.

## Risks and out of scope

- **Upgrades are out of scope:** `scripts/install.sh` never overwrites existing files, so re-running it on an already-installed repository will skip existing framework files rather than upgrading them.
- **Pre-existing custom `core.hooksPath`:** when a repository already sets `core.hooksPath` to a custom directory, the installer warns and leaves it unchanged rather than composing or overwriting hooks.
- **Non-git target directories:** when installing into a directory that is not yet a git repository, the installer does not run `git init`; the user must initialize git and enable the hook manually.
- **Remote/curl installation and host enforcement:** fetching rpi-kit over the network and configuring host-side branch protection or required CI are out of scope.

## Self-review

- **Dependencies:** PASS — WI-1 establishes `.agents/rpi/seeds/` and narrows `export-paths.txt`; WI-2 implements `scripts/install.sh` consuming both; WI-3 updates documentation; WI-4 tests the installer and wires it into CI. No item depends on a later one.
- **Non-circular ACs:** PASS — Every AC is objectively checkable against repository files, script exit codes, or isolated temp directories; none depends on Verify running or PR readiness.
- **Coverage:** PASS — WI-1 covers AC-1..AC-2; WI-2 covers AC-3..AC-7; WI-3 covers AC-8..AC-9; WI-4 covers AC-10.
- **Size:** 4 work items, 10 distinct repository files, 10 acceptance criteria. PASS — focused, minimal, and reviewable in one session.

## Amendments
