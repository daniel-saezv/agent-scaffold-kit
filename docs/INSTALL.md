# Installing agent-scaffold-kit

This is the full reference for `scripts/install.sh` and the agent install skill. For the short version, see the quick start in the [README](../README.md). To move an existing install to a newer version, see [UPGRADE.md](UPGRADE.md).

## Install

Run the dependency-free POSIX `sh` installer against a new or existing directory:

```sh
sh scripts/install.sh /path/to/your-repo
```

The installer:

1. Copies every framework-owned path listed in `.agents/rpi/export-paths.txt` into the target directory.
2. Copies the generic project seeds from `.agents/rpi/seeds/` (`AGENTS.md`, `README.md`, and executable `scripts/check.sh`).
3. **Never overwrites existing files.** Pre-existing files at either seed or framework paths are skipped and reported.
4. When the target is a git repository, sets `core.hooksPath` to `.agents/rpi/hooks` if it is unset (or already set to `.agents/rpi/hooks`). If another `core.hooksPath` is already configured, or the target is not a git repository, it prints a warning and leaves git config unchanged.

## Repositories that already have an agent setup

```sh
sh scripts/install.sh --dry-run /path/to/your-repo   # report the plan, change nothing
sh scripts/install.sh /path/to/your-repo              # asks once (default no) when run in a terminal
sh scripts/install.sh --yes /path/to/your-repo        # consent to edits without a terminal
```

- **Instruction files.** Existing `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`, `.cursorrules`, `.windsurfrules`, `.clinerules`, `CONVENTIONS.md`, `.cursor/rules/*.md|*.mdc`, and `.github/instructions/*.instructions.md` each get a block between `<!-- rpi-kit:begin read-first -->` and `<!-- rpi-kit:end read-first -->` that points to `.agents/rpi/WORKFLOW.md`. Tool-specific files are never created. A symlinked file is edited once through its target. A file that already mentions `.agents/rpi/WORKFLOW.md` is left alone.
- **`scripts/check.sh`.** An existing shell script gets a block between `# rpi-kit:begin run-check` and `# rpi-kit:end run-check` that runs `scripts/rpi-check.sh` (before a final `exit`, otherwise at the end). Scripts that are not shell scripts, have CRLF line endings, or already mention `rpi-check.sh` are reported (with manual instructions) and not edited.
- **Consent.** The installer prints a summary of every planned edit to an existing file first. In a terminal it asks once (default no). Without a terminal it edits nothing existing unless `--yes` is passed, and reports the pending edits. New files never need consent.
- **Conflicts.** If `rpi-research`, `rpi-plan`, `rpi-implement`, or `rpi-verify` already exists under `.agents/skills/` or `.claude/skills/` with different content, the installer refuses and changes nothing.
- **Hooks.** If another hook manager is detected (`core.hooksPath` already set in any git config scope, an executable or symlinked real hook under the active hooks directory, husky, lefthook, pre-commit, simple-git-hooks), git config is left unchanged. Default `.sample` hook files do not block setup. The installer reports that the framework hooks are not active; chain them by calling `sh .agents/rpi/hooks/pre-push "$@"` from your existing pre-push hook (stdin must reach it), or at least run `sh scripts/rpi-check.sh`.
- **Idempotent and removable.** Rerunning changes nothing; upgrade reports the blocks and refuses on malformed markers. To remove a block, delete the lines from its begin marker through its end marker, for example `sed '/rpi-kit:begin read-first/,/rpi-kit:end read-first/d' FILE > FILE.new && mv FILE.new FILE` (use `run-check` for `scripts/check.sh`). A file that had no final newline gets its last line ended by the installer, so removal restores it plus that one final newline.
- **Next step.** The installer lists the instruction files it found and recommends making the install the first commit of the adoption task on the same branch and draft pull request to reconcile them with `.agents/rpi/WORKFLOW.md` and make all checks pass.

`scripts/install.sh` never upgrades; use the upgrade command below.

The upgrade command is described in [UPGRADE.md](UPGRADE.md).

## Install with an agent

`skills/install-rpi-kit/SKILL.md` is a self-contained skill in Agent Skills format that lets you ask any coding agent to install agent-scaffold-kit into the repository it is working in. Either copy the `skills/install-rpi-kit/` folder into your tool's user-level skills directory (for example `~/.claude/skills/` or `~/.agents/skills/`), or point the agent at the file in a kit checkout and ask it to follow it.

The skill fetches the pinned kit version (`Pinned version:` in the skill, tag `v<version>`), refuses if the fetched `.agents/rpi/VERSION` differs, and stops on a dirty working tree or an existing install (use the upgrade command instead). It creates a new branch `rpi-kit/install-<version>` from the base branch, runs the installer dry-run, shows you the summary, and waits for your explicit approval before anything is installed or any existing file is edited. After approval it installs, runs `sh scripts/rpi-check.sh` (without gating on project checks), commits as the first commit of the adoption task, pushes only the new branch, and opens a draft pull request to the base branch; it never commits or pushes to the base branch. If you decline, it installs nothing and deletes the branch. Reconciling existing agent instructions and making all project checks pass belong to the adoption task on that same branch and draft pull request (it is the only task that may close Research, Plan, or Implement while project checks fail; `rpi-check.sh` must always pass, and its Verify requires every check in `sh scripts/check.sh` to pass).

The skill lives only in the kit and is not installed into adopting repositories.

## What gets installed

- **Framework-owned runtime:** `.agents/rpi/WORKFLOW.md`, the on-demand references `REWORK.md`, `PROFILES.md` and `SETUP.md`, `CHECKER.md`, `VERSION`, `task-schemas.txt`, `export-paths.txt`, `hooks/pre-push`, the four `rpi-*` skills, `docs/tasks/_template/`, and `scripts/rpi-check.sh`.
- **License:** the kit's MIT license is installed at `.agents/rpi/LICENSE`. It covers the kit's files, not your project, and your own root `LICENSE` is never touched.
- **Seeds copied when absent (project-owned thereafter):** `AGENTS.md`, `README.md`, and `scripts/check.sh`.

## Git hooks and host enforcement

The framework-owned `pre-push` hook at `.agents/rpi/hooks/pre-push` blocks direct pushes (including deletions) to the resolved remote base branch and runs `sh scripts/rpi-check.sh` on all other pushes. Client-side hooks can be bypassed (for example with `--no-verify`). Host enforcement such as branch protection or required CI is optional and never assumed.
