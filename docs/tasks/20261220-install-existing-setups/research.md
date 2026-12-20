# Research: Make install safe and effective in repositories that already have an agent setup

## Question

How should `scripts/install.sh` (and `scripts/upgrade.sh`) change so that installing the RPI framework into a repository that already has agent instruction files, a `scripts/check.sh`, another hook manager, or a same-named skill is safe (nothing existing is altered without consent) and effective (an agent reading any existing instruction file is pointed at `.agents/rpi/WORKFLOW.md`, and the framework check actually runs)?

Requirements from the human: never create tool-specific files; add a marked read-first pointer to each existing instruction file; add a marked block to an existing `scripts/check.sh` that runs `scripts/rpi-check.sh`; edits to existing files need explicit confirmation (one default-no prompt with a terminal, an explicit flag without one) after a summary of all planned changes; leave other hook managers and `core.hooksPath` alone and report how to chain `pre-push`; refuse, changing nothing, if a same-named skill exists; all edits idempotent, recognized by upgrade, removable by marker; add a dry-run mode; afterwards list the instruction files found and recommend reconciling them as the first RPI task.

This is a dedicated workflow task: it changes framework-owned `WORKFLOW.md` and kit-only scripts.

## Findings

Current installer behavior (`scripts/install.sh`):

- It takes exactly one argument (`scripts/install.sh:14-17`) and runs `mkdir -p` on the target before any other check (`:34`), so a refusal after that point would already have changed something. All refusal checks (and dry-run) must run before the first write, including target-directory creation.
- `copy_file` skips any existing path and counts it as skipped (`:40-55`). It does not distinguish "our own earlier install" from "someone else's file that happens to share the path".
- Seeds (`AGENTS.md`, `README.md`, `scripts/check.sh`) are copied only when absent (`:85-88`). An existing `AGENTS.md` therefore never gets a pointer to `WORKFLOW.md`, and an existing `scripts/check.sh` never runs `scripts/rpi-check.sh`, so the framework checks and the `pre-push` hook (which runs `scripts/check.sh`, `.agents/rpi/hooks/pre-push`) silently do nothing about the workflow.
- Hooks: `core.hooksPath` is set only if unset or already ours; any other value gives a warning (`:90-105`). The hook-manager gap is that "unset" does not mean "no hook manager": lefthook and pre-commit install shims into `.git/hooks/`, and husky-style setups set `core.hooksPath` themselves. Setting `core.hooksPath` over an unset value would silently disable shims in `.git/hooks/pre-push`. Detection needs to look at `.git/hooks/pre-push` (non-`.sample`), `.husky/`, `lefthook.yml`/`lefthook.yaml`, `.pre-commit-config.yaml`, and similar, in addition to the config value.
- `.agents/rpi/hooks/pre-push` reads ref lines from stdin (the `while read` loop), so a chained call must forward stdin; the minimum safe chain is `sh scripts/check.sh`.

Ownership and checker constraints:

- `WORKFLOW.md` section 10 lists `AGENTS.md`, `README.md`, `scripts/check.sh` as project-owned and never overwritten or removed on upgrade (`.agents/rpi/WORKFLOW.md:146-147`). Marked blocks are a narrow, documented exception that must be stated there. `WORKFLOW.md` is 149 lines against a 160-line guideline (`:55`), so about 11 lines of room.
- `scripts/install.sh`, `scripts/upgrade.sh`, `scripts/test-install.sh`, `scripts/test-upgrade.sh` are kit-only (`.agents/rpi/export-paths.txt` lists only framework paths; `docs/DEVELOPMENT.md` "Installing into a project"). Most of this work is therefore kit-only and does not need checker rules; the checker only requires `AGENTS.md`, `README.md`, and `scripts/check.sh` to exist (`scripts/rpi-check.sh:750-753`) and does not read their content. No checker rule is needed unless the human wants one.
- Upgrade replaces framework paths and never touches project files (`scripts/upgrade.sh:1-14`). "Recognized by upgrade" therefore means upgrade must at least not damage the blocks and should detect and report them; today it would not notice a malformed block at all.

Existing tests: `scripts/test-install.sh` case 4 asserts existing `AGENTS.md` and `scripts/check.sh` stay byte-identical and are reported `skip (exists)` (`:99-122`). That stays true in a non-terminal run without the explicit flag, so the case keeps its meaning if the tests run with stdin not a terminal. Cases 1-5 run under `sh` and `dash`. No terminal can be simulated in plain POSIX sh; `script(1)` and `python3` exist here but are not guaranteed on other machines, so the interactive path needs either an optional pty test that skips when unavailable, or a documented test seam.

Design facts the plan can rely on:

- Marker syntax: HTML comments for Markdown and plain-text instruction files (`<!-- rpi-kit:begin read-first -->` ... `<!-- rpi-kit:end read-first -->`), `#` comments for shell (`# rpi-kit:begin run-check` ... `# rpi-kit:end run-check`). Idempotence check = begin marker present; removal = delete lines from begin to end inclusive. A begin without an end, a duplicate begin, or an end without begin is "malformed" and must be reported, not "fixed".
- Instruction-file candidates at the repo root: `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`, `.cursorrules`, `.cursor/rules/*` (`.md`, `.mdc`), `.windsurfrules`, `.clinerules`, `.github/instructions/*.instructions.md`, `CONVENTIONS.md`. Appending at end is safe for `.mdc` (frontmatter is at the top). Files that are symlinks to another candidate (common: `CLAUDE.md -> AGENTS.md`) must be edited once, via the real file, and reported as such. Preserve a missing trailing newline and CRLF line endings.
- Edits to `scripts/check.sh`: only when it is a shell script (no shebang, or sh/bash/dash/ksh) and does not already mention `rpi-check.sh`. If the last non-blank line is a top-level `exit`, the block must go before it, otherwise at the end. The block must be self-contained (it cannot assume the seed's `ROOT`/`fail` helpers exist) and must fail the script when `rpi-check.sh` fails. Non-shell check scripts are reported with manual instructions, not edited.
- Skill conflict: the four framework skills are `rpi-research`, `rpi-plan`, `rpi-implement`, `rpi-verify` (`.agents/rpi/export-paths.txt`). A same-named directory is a conflict unless it is byte-identical to the kit's (so reinstalling over our own install stays idempotent). Other tools read skills from their own directories (for example `.claude/skills/`), so conflict detection should cover a small list of known skill directories, not only `.agents/skills/`.
- Dry-run and confirmation share one planner: compute the full plan (new files, edits, hook action, conflicts) first, print the summary, then either stop (dry-run), prompt (stdin is a terminal), apply with an explicit flag, or skip edits of existing files (non-terminal, no flag) while still installing new files. A declined or skipped edit must be reported as pending with the exact rerun command so a later run finishes the job.

## Overlapping work

Open pull requests: none (`gh api repos/daniel-saezv/agent-scaffold-kit/pulls?state=open` returned no entries; only `origin/main` and this session's branch exist on the remote). Other task folders on `main` are all `verified` and touch `scripts/install.sh` historically (`docs/tasks/20261220-install-command/`, `docs/tasks/20261220-upgrade-command/`), which this task builds on. Paths likely changed here: `scripts/install.sh`, `scripts/upgrade.sh`, `scripts/test-install.sh`, `scripts/test-upgrade.sh`, `.agents/rpi/WORKFLOW.md`, `README.md`, `docs/DEVELOPMENT.md`. No concurrent work touches them.

## Open questions

Each has a recommended default; the human can answer "use the recommended approach for each question".

1. Flag names. Recommended: `--dry-run` and `--yes` (the explicit consent flag for edits to existing files when there is no terminal). Order-independent, one target path, still exactly one positional argument.
2. Skill-conflict scope. Recommended: refuse when any of the four skill names exists in `.agents/skills/` or `.claude/skills/` and is not byte-identical to the kit's; skipping identical copies keeps reinstall idempotent.
3. Instruction-file list. Recommended: the root candidates listed in Findings, edited at the real path once, symlinks reported.
4. What "recognized by upgrade" means. Recommended: upgrade reports blocks it finds, refuses (changing nothing) on malformed markers, and never rewrites blocks; block text is not refreshed on upgrade.
5. Removal. Recommended: markers plus a documented one-line removal recipe in `README.md`, with no separate uninstall command in this task.
6. Hook-manager detection breadth. Recommended: treat an existing non-sample `.git/hooks/pre-push`, `.husky/`, `lefthook.yml`/`.yaml`, `.pre-commit-config.yaml`, or `package.json` husky/simple-git-hooks entries as another manager, leave git config unchanged, and print chain instructions.
7. Interactive-path testing. Recommended: a pty test via `script(1)` that is skipped with a visible notice when unavailable, plus all non-terminal and flag paths tested under `sh` and `dash`.
8. Release marker. Recommended: do not bump `.agents/rpi/VERSION` in this task (maintainer release decision); only `WORKFLOW.md` changes ship in `.agents/rpi/`.
9. Is enabling `core.hooksPath` (a git config change, not a file edit) outside the confirmation? Recommended: yes, keep today's automatic behavior, but include it in the printed summary.
