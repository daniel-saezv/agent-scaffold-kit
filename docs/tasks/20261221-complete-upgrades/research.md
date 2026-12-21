# Research: Complete upgrades (0.4.2)

## Question

Issue #26 (`[P5] 0.4.2: Complete upgrades`) asks for a dedicated workflow task, released as `0.4.2`:

> Upgrading a project should bring it fully up to date, including what the installer added to the project's own files, with the same consent rules as installing.

What does `scripts/install.sh` add to or configure in project-owned files, how does `scripts/upgrade.sh` currently handle those items, what gaps exist, and what documentation, workflow rules, and tests are affected?

## Findings

1. **Ownership and release version.**
   - This is a dedicated workflow task requested by issue #26.
   - Current version is `0.4.1` in `.agents/rpi/VERSION:1`, `skills/install-rpi-kit/SKILL.md:8`, and the upgrade example in `README.md:57`.
   - `scripts/release-check.sh:34-58` requires a `.agents/rpi/VERSION` bump whenever framework-owned paths (`.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`) change, and `scripts/test-install.sh` requires `Pinned version:` in `skills/install-rpi-kit/SKILL.md` to match `.agents/rpi/VERSION` (`docs/DEVELOPMENT.md:102-104`).
   - `scripts/upgrade.sh`, `scripts/test-upgrade.sh`, `scripts/install.sh`, `scripts/test-install.sh`, `skills/install-rpi-kit/`, `README.md`, and `docs/DEVELOPMENT.md` are kit-only and omitted from `.agents/rpi/export-paths.txt` (`docs/DEVELOPMENT.md:81`).

2. **What `scripts/install.sh` adds to project-owned files (and configures locally).**
   - **Marked `read-first` blocks** (`scripts/install.sh:46-48`, `100-112`, `135-166`, `327-340`):
     - Markers: `<!-- rpi-kit:begin read-first -->` and `<!-- rpi-kit:end read-first -->`.
     - Canonical text: `Before doing anything else, read .agents/rpi/WORKFLOW.md. Do not edit files or run git commands until you have read it.`
     - Candidate instruction files: `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`, `.cursorrules`, `.windsurfrules`, `.clinerules`, `CONVENTIONS.md`, `.cursor/rules/*.md`, `.cursor/rules/*.mdc`, `.github/instructions/*.instructions.md`.
     - Deduplicates symlinks/hardlinks via `-ef` so linked files are edited once (`scripts/install.sh:138-150`).
     - Preserves CRLF line endings when present (`scripts/install.sh:327-340`) and ensures a newline before the begin marker if the file lacks a trailing newline.
     - Skips files that already reference `.agents/rpi/WORKFLOW.md` outside markers (`scripts/install.sh:159-165`), files with an existing block (`present`), or files with `malformed` markers (`scripts/install.sh:156-158`).
   - **Marked `run-check` block** (`scripts/install.sh:49-50`, `169-189`, `342-369`):
     - Markers: `# rpi-kit:begin run-check` and `# rpi-kit:end run-check`.
     - Canonical body: `sh "$(dirname -- "$0")/rpi-check.sh" "$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)" || { printf 'FAIL: workflow check: scripts/rpi-check.sh\n' >&2; exit 1; }`.
     - Inserted before a final `exit` line in `scripts/check.sh`, or appended at EOF (`scripts/install.sh:350-367`).
     - Skips non-shell shebangs, CRLF `scripts/check.sh`, files that already mention `rpi-check.sh`, `present`, and `malformed` (`scripts/install.sh:174-187`).
   - **Consent model** (`scripts/install.sh:25-39`, `240-274`, `377-380`):
     - Supports `--dry-run` and `--yes` flags.
     - Prints the planned edits summary before making any edit (`scripts/install.sh:240-258`).
     - `--dry-run` reports the plan and changes nothing (`scripts/install.sh:260-261`).
     - Without `--dry-run`, edits to existing files are applied only with `--yes` or after a single interactive `[y/N]` prompt (default no) when stdin is a terminal (`[ -t 0 ]`). Otherwise existing files are left untouched and a shell-quoted rerun command is printed (`scripts/install.sh:262-274`, `377-380`).
   - **Seeds** (`scripts/install.sh:318-320`): `AGENTS.md`, `README.md`, and `scripts/check.sh` are copied only when absent and are project-owned thereafter (never overwritten).
   - **Git hook configuration** (`scripts/install.sh:194-233`, `385-398`): sets `core.hooksPath=.agents/rpi/hooks` only when the target is a git repo and no other hook manager or active hook is detected.

3. **Current `scripts/upgrade.sh` behavior and gaps.**
   - Accepts only `<target-dir> <version>` with no `--dry-run` or `--yes` flags (`scripts/upgrade.sh:15-18`).
   - Validates version format, kit/pinned match, installed version, downgrade refusal, same-version no-op (`scripts/upgrade.sh:56-82`), symlink safety on framework paths and real task paths (`scripts/upgrade.sh:104-156`), and supported task schemas (`scripts/upgrade.sh:128-156`).
   - Recognizes marked blocks (`scripts/upgrade.sh:159-197`) and refuses on `malformed` markers, but only prints `block present (kept as is): ...` and never adds or updates marked blocks.
   - Does not deduplicate linked instruction files via `-ef` (`scripts/upgrade.sh:173-189`), unlike `scripts/install.sh:138-150`.
   - Does not compare existing `read-first` or `run-check` block contents against the current kit's canonical block content, nor does it add missing blocks to eligible project files (for example, a file where consent was declined during install or a new instruction file added later).
   - Current contract docs state that upgrade recognizes marked blocks and never rewrites them: `.agents/rpi/WORKFLOW.md:155`, `README.md:59`, `docs/DEVELOPMENT.md:83`, `scripts/upgrade.sh:10-12`, and `scripts/test-upgrade.sh:198-213`.
   - `scripts/upgrade.sh` also does not support `--dry-run` preview or `--yes` consent.
   - `scripts/upgrade.sh:211-233` stages schema-1 to schema-2 `task.yaml` migrations, prunes stale `.agents/rpi/seeds` and `scripts/test-rpi-check.sh` (`scripts/upgrade.sh:235-236`), replaces manifest paths (`scripts/upgrade.sh:239-265`), and writes `.agents/rpi/VERSION` last (`scripts/upgrade.sh:274`).

4. **Existing test coverage.**
   - `scripts/test-upgrade.sh` exercises refusals, framework replacement, stale pruning, schema-1 migration, symlink refusals, and (lines 198-213) currently asserts that `CLAUDE.md` with a `read-first` block is reported as `block present (kept as is)` and kept byte-identical.
   - `scripts/test-install.sh` exercises `--dry-run`, `--yes`, non-TTY no-consent with shell-quoted rerun command, interactive PTY prompt via `script(1)`, symlink deduplication, CRLF preservation, `check.sh` variants, malformed markers, and `skills/install-rpi-kit/SKILL.md` pin validation.

5. **Same-version reruns.**
   - When `INSTALLED == PINNED`, `scripts/upgrade.sh:74-77` exits 0 immediately with `Already at version <v>; nothing changed.`. If a user declines existing-file edits during an upgrade and later reruns `upgrade.sh --yes <target> <version>`, an early exit on equal version would prevent applying the pending edits (unlike `scripts/install.sh --yes`, which is idempotent and applies pending edits on rerun).

## Overlapping work

Checked via `git ls-remote --heads origin 'task/*'`, `gh pr list --state open`, and `grep -H '^status:' docs/tasks/*/task.yaml`:

- Pushed `task/*` branches: none.
- Open pull requests: none.
- Open task folders (`status` not `"verified"`): none (all existing real task folders have `status: "verified"`).

Result: `none`.

## Open questions

1. **Git hook config on upgrade:** Should `scripts/upgrade.sh` keep leaving `core.hooksPath` untouched (existing documented rule in `.agents/rpi/WORKFLOW.md` / `README.md` / `docs/DEVELOPMENT.md`, and asserted by `scripts/test-upgrade.sh:148`), or also configure it when unset with no other hook manager? Working assumption for the plan: keep `git config` untouched on upgrade (the issue specifically asks for "including what the installer added to the project's own files, with the same consent rules as installing"), and state that boundary clearly in the plan.
2. **Updating vs. adding marked blocks:** When an existing marked block's body matches the current canonical block, it is a no-op. When it differs from the current canonical block, upgrade should plan an in-place replacement between its begin and end markers (preserving CRLF if present in the file and everything outside the markers). When an eligible file has no block (and doesn't already reference `.agents/rpi/WORKFLOW.md` / `rpi-check.sh`), upgrade should plan adding the block, using the same rules and skip notes (`points`, `manual`, `linked`, `malformed`) as `scripts/install.sh`.
3. **Consent on non-TTY/declined edits during upgrade:** Follow `scripts/install.sh`'s exact model: framework-owned replacements and schema migrations happen on upgrade (unless `--dry-run` is passed), while edits to existing project-owned files require `--yes` or an affirmative answer to one `[y/N]` prompt on a terminal. If declined or non-TTY without `--yes`, print the shell-quoted rerun command `sh scripts/upgrade.sh --yes '<target>' <version>`. Allow rerunning at the same version to apply pending marked-block edits while skipping framework file replacement if already at the target version.
4. **Refusal behavior with `--dry-run`:** All existing preflight refusals (version mismatch, downgrade, missing install, symlinked framework/task paths, unsupported schemas, malformed markers) must still refuse and exit non-zero, changing nothing, in both normal and `--dry-run` modes.
