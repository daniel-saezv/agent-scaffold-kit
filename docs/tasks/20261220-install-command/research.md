# Research: POSIX sh install command and dedicated seeds

## Question

How should rpi-kit provide a dependency-free POSIX `sh` install command that installs the framework into a new or existing repository, enables its git hooks, moves the generic seeds into `.agents/rpi/seeds/`, never overwrites existing project files, and rewrites the root `README.md` to describe rpi-kit itself (with upgrades out of scope)?

## Findings

- **Current root seeds double as repository files** (`docs/DEVELOPMENT.md`, lines 5-10): root `AGENTS.md`, `README.md`, and `scripts/check.sh` currently act as clean-export seeds for adopting repositories.
  - `AGENTS.md` (lines 1-11): generic agent entry point pointing to `.agents/rpi/WORKFLOW.md` and `sh scripts/check.sh`.
  - `README.md` (lines 1-51): generic `# Project` overview describing the RPI workflow, task IDs, ownership, and git hooks.
  - `scripts/check.sh` (lines 1-32): generic verification entry point calling `scripts/rpi-check.sh` and containing an empty `Project checks` section.
- **Export manifest** (`.agents/rpi/export-paths.txt`, lines 1-10): currently lists `.agents/rpi`, `.agents/skills/rpi-research`, `.agents/skills/rpi-plan`, `.agents/skills/rpi-implement`, `.agents/skills/rpi-verify`, `docs/tasks/_template`, `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`, `AGENTS.md`, `README.md`, and `scripts/check.sh`. Moving seeds into `.agents/rpi/seeds/` places them inside the already-listed `.agents/rpi` directory.
- **Framework-owned checker** (`scripts/rpi-check.sh`, lines 409-437): requires `AGENTS.md`, `README.md`, `scripts/check.sh`, `scripts/rpi-check.sh`, `.agents/rpi/WORKFLOW.md`, executable `.agents/rpi/hooks/pre-push`, the four `rpi-*` skills under `.agents/skills/`, and `docs/tasks/_template/` with all five template files. It validates any repository root passed as `$1` (defaulting to the parent of `scripts/`).
- **Git hook** (`.agents/rpi/hooks/pre-push`): executable POSIX `sh` script that resolves the remote base branch from `refs/remotes/origin/HEAD` or `git ls-remote --symref origin HEAD`, blocks direct pushes and deletions to that branch, and runs `sh "$ROOT/scripts/check.sh"` on other pushes. Enabled locally via `git config core.hooksPath .agents/rpi/hooks`.
- **Ownership docs** (`.agents/rpi/WORKFLOW.md`, lines 155-161): states that `.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, and `scripts/test-rpi-check.sh` are framework-owned, while `AGENTS.md`, `scripts/check.sh`, and real `docs/tasks/<id>/` folders are project-owned. Line 161 still notes `README.md` as an export seed rather than describing `.agents/rpi/seeds/`.
- **Existing tests and CI**: `scripts/test-rpi-check.sh` runs under both `sh` and `dash` using isolated temporary directories outside the repository. `.github/workflows/ci.yml` (non-exported) runs `sh scripts/check.sh`, `dash scripts/check.sh`, `sh scripts/test-rpi-check.sh`, and `dash scripts/test-rpi-check.sh`.
- **Install command placement**: no installer script exists yet (`scripts/` contains only `check.sh`, `rpi-check.sh`, and `test-rpi-check.sh`). Adding `scripts/install.sh` (POSIX `sh`, executable, no external dependencies beyond POSIX utilities and `git` for hook activation) matches existing script conventions.

## Overlapping work

`none` — checked `gh pr list --state open` (empty), `git ls-remote --heads origin` (only `refs/heads/main`), and `docs/tasks/` (only completed `20261220-workflow-rules`, `20261220-merge-strategy-agnostic`, and `20261220-git-hooks-and-ci`).

## Open questions

- Should `scripts/install.sh` live in `scripts/install.sh` and be excluded from `.agents/rpi/export-paths.txt` (kit-only tool, like `.github/workflows/ci.yml` and `docs/DEVELOPMENT.md`), or exported to adopting repos?
- Should `scripts/install.sh` fail or warn-and-skip hook configuration if the target directory is not yet a git repository (when installing into a new directory before `git init`)?
- If the target repository already has `core.hooksPath` set to a different path, should `scripts/install.sh` warn and leave it unchanged, or override it?
- Should `.agents/rpi/export-paths.txt` drop `AGENTS.md`, `README.md`, and `scripts/check.sh` once generic seeds move into `.agents/rpi/seeds/` so that `rpi-kit`'s own root `README.md` is never copied into adopting projects?
- Should `scripts/check.sh` (in rpi-kit itself) remain the generic seed copy, or stay as rpi-kit's project verification entry point (it is already generic and calls `scripts/rpi-check.sh`)?
