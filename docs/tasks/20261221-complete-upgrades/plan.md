# Plan: Complete upgrades (0.4.2)

## Goal

Update `scripts/upgrade.sh` so upgrading a project brings it fully up to date—including the marked `read-first` and `run-check` blocks that `scripts/install.sh` manages in project-owned files—using the same `--dry-run`, `--yes`, and interactive consent rules as `scripts/install.sh`. Release the change as version `0.4.2` on branch `task/20261221-complete-upgrades` and deliver via a draft pull request targeting `main`.

Scope boundaries:
- Framework-owned files modified in this dedicated workflow task: `.agents/rpi/VERSION` and `.agents/rpi/WORKFLOW.md`.
- Kit-only files modified: `scripts/upgrade.sh`, `scripts/test-upgrade.sh`, `skills/install-rpi-kit/SKILL.md`, `README.md`, and `docs/DEVELOPMENT.md`.
- `git config` (`core.hooksPath`) stays untouched on upgrade; project seeds (`AGENTS.md`, `README.md`, `scripts/check.sh`) are still never overwritten wholesale, and only their marked blocks are added or updated with consent.

## Overlapping work

Rechecked via `git ls-remote --heads origin 'task/*'`, `gh pr list --state open`, and `grep -H '^status:' docs/tasks/*/task.yaml` for the planned paths (`scripts/upgrade.sh`, `scripts/test-upgrade.sh`, `.agents/rpi/VERSION`, `.agents/rpi/WORKFLOW.md`, `skills/install-rpi-kit/SKILL.md`, `README.md`, `docs/DEVELOPMENT.md`): `none`.

## Work items

1. **WI-1: Add `--dry-run`, consent flow, symlink deduplication, and marked-block add/update to `scripts/upgrade.sh`.**
   Files: `scripts/upgrade.sh`.
   Requirements:
   - Accept optional `--dry-run` and `--yes` flags alongside `<target-dir> <version>`.
   - Keep all existing preflight refusals (usage, version format/mismatch, downgrade, missing install, symlinked framework/task paths, unsupported task schemas, malformed block markers) active in both normal and `--dry-run` modes, changing nothing on refusal.
   - Deduplicate linked instruction files via `-ef` using the same candidate list and `read-first` / `run-check` markers and canonical bodies as `scripts/install.sh`.
   - Plan missing-block additions (skipping `points` and `manual` cases exactly as `scripts/install.sh` does) and in-place updates for existing marked blocks whose content differs from the current canonical block; leave matching blocks untouched (`present`).
   - Print the planned summary before any edit. With `--dry-run`, change nothing. Without `--dry-run`, apply framework replacements/migrations as before and apply project-file edits only with `--yes` or an affirmative answer to one `[y/N]` terminal prompt (default no); otherwise leave existing project-owned files untouched and print a shell-quoted rerun command `sh scripts/upgrade.sh --yes '<target>' <version>`.
   - On edits, preserve everything outside the markers, preserve CRLF line endings for `read-first` files, add a newline before an appended block if the file lacks a final newline, insert `run-check` before a final `exit` line or at EOF, and preserve file permissions and symlinks.
   - Allow same-version reruns (`INSTALLED == PINNED`) to apply pending marked-block edits without re-replacing framework files, while remaining a no-op (`Already at version <v>; nothing changed.`) when nothing is pending.
   - Keep `git config` untouched.
   **AC-1, AC-2, AC-3, AC-4, AC-5, AC-6, AC-7, AC-8.**

2. **WI-2: Bump release version to `0.4.2`.**
   Files: `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`.
   Requirements:
   - Set `.agents/rpi/VERSION` to `0.4.2` and `Pinned version:` in `skills/install-rpi-kit/SKILL.md` to `0.4.2`.
   **AC-9.**

3. **WI-3: Update workflow and kit documentation.**
   Files: `.agents/rpi/WORKFLOW.md`, `README.md`, `docs/DEVELOPMENT.md`.
   Requirements:
   - Update `.agents/rpi/WORKFLOW.md` (keeping total lines at most 160), `README.md` (updating the upgrade example to `0.4.2`), and `docs/DEVELOPMENT.md` to document `--dry-run`, `--yes`, interactive consent, adding missing marked blocks, updating outdated marked blocks, and same-version reruns.
   **AC-9, AC-10.**

4. **WI-4: Expand `scripts/test-upgrade.sh` for complete-upgrade behavior.**
   Files: `scripts/test-upgrade.sh`.
   Requirements:
   - Keep existing refusal, migration, stale-pruning, and symlink tests passing under `sh` and `dash`.
   - Replace the old "block kept as is" expectation with tests for `--dry-run`, up-to-date blocks, outdated `read-first` (including CRLF) and `run-check` updates, missing block additions with symlink deduplication (`-ef`), `points` and `manual` skips, non-TTY no-consent with shell-quoted rerun command, same-version rerun applying pending edits and second rerun being a no-op, interactive PTY prompt via `script(1)` (with `SKIP` if unavailable), and untouched `git config core.hooksPath`.
   **AC-11.**

## Acceptance criteria

- AC-1: `scripts/upgrade.sh` accepts optional `--dry-run` and `--yes` flags with `<target-dir> <version>`, and rejects invalid usage or flags with a non-zero exit code.
- AC-2: Every existing preflight refusal (version mismatch, downgrade, missing install, symlinked framework or task path, unsupported/missing task schema, malformed markers) exits non-zero and leaves the target byte-identical in both normal and `--dry-run` modes.
- AC-3: Running `sh scripts/upgrade.sh --dry-run <target> <version>` prints the planned framework and marked-block changes (and notes) and leaves the target byte-identical.
- AC-4: `scripts/upgrade.sh` deduplicates symlinked/hardlinked instruction files via `-ef` (reporting `linked` and editing once), adds missing canonical `read-first` and `run-check` blocks on eligible files, skips `points` (already referencing `.agents/rpi/WORKFLOW.md` or `rpi-check.sh`) and `manual` (non-shell or CRLF `scripts/check.sh`) files, and leaves matching blocks untouched (`present`).
- AC-5: When an existing `read-first` or `run-check` block differs from the current canonical block, `scripts/upgrade.sh` replaces only the lines between its begin and end markers, preserving surrounding content, file permissions, symlinks, and CRLF line endings for `read-first` files.
- AC-6: Without `--dry-run`, existing project-owned file edits are applied only with `--yes` or an affirmative `[y/N]` answer on a terminal (default no); otherwise framework replacements and version update still complete, existing project-owned files remain byte-identical, and a shell-quoted `sh scripts/upgrade.sh --yes '<target>' <version>` rerun command is printed.
- AC-7: When `INSTALLED == PINNED`, `scripts/upgrade.sh` skips framework replacement and schema migration, applies any pending marked-block edits subject to consent, and prints `Already at version <version>; nothing changed.` without modifying files when no edits are pending.
- AC-8: `scripts/upgrade.sh` never modifies `git config` (`core.hooksPath`).
- AC-9: `.agents/rpi/VERSION` equals `0.4.2`, `Pinned version:` in `skills/install-rpi-kit/SKILL.md` equals `0.4.2`, and the upgrade example in `README.md` uses `0.4.2`.
- AC-10: `.agents/rpi/WORKFLOW.md` (at most 160 physical lines), `README.md`, and `docs/DEVELOPMENT.md` describe upgrade's `--dry-run`, `--yes`, consent rules, marked-block add/update behavior, and same-version rerun behavior without contradicting `scripts/upgrade.sh`.
- AC-11: `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` all exit 0 (covering both `sh` and `dash` for the upgrade tests).

## Risks and out of scope

- **Duplicated candidate list and block helpers:** `scripts/install.sh` and `scripts/upgrade.sh` remain standalone POSIX `sh` scripts so neither depends on a new kit-only helper file. Risk of drift is mitigated by the existing note in `docs/DEVELOPMENT.md` and direct tests in both `test-install.sh` and `test-upgrade.sh`.
- **Out of scope:** Changing `scripts/install.sh` behavior; modifying `git config` (`core.hooksPath`) during upgrade; overwriting project seeds wholesale; modifying `.agents/rpi/export-paths.txt` or checker rules.
- **Line-ending preservation in `scripts/check.sh`:** As in `scripts/install.sh`, a CRLF `scripts/check.sh` is reported as `manual` and not edited.

## Self-review

- **Dependencies:** WI-1 (`scripts/upgrade.sh`) has no dependencies on later items. WI-2 (version bump), WI-3 (docs), and WI-4 (tests) follow WI-1 and do not create backward dependencies.
- **Non-circular ACs:** Checked all 11 ACs (`AC-1` through `AC-11`); none depends on its own verification result, the Verify phase running, or the PR becoming ready.
- **Coverage:**
  - WI-1: CLI flags/usage -> AC-1; preflight refusals including `--dry-run` -> AC-2; `--dry-run` preview without changes -> AC-3; symlink deduplication, missing block add, `points`/`manual`/`present` handling -> AC-4; in-place block updates preserving surrounding content/CRLF/permissions/symlinks -> AC-5; consent prompt, `--yes`, non-TTY no-consent, shell-quoted rerun command -> AC-6; same-version rerun and no-op -> AC-7; untouched `git config` -> AC-8.
  - WI-2: `VERSION` and `install-rpi-kit` pin bumped to `0.4.2` -> AC-9.
  - WI-3: `README.md` upgrade example `0.4.2` -> AC-9; `WORKFLOW.md` (<=160 lines), `README.md`, and `docs/DEVELOPMENT.md` updated to match -> AC-10.
  - WI-4: `scripts/test-upgrade.sh` expanded and all four checks passing -> AC-11.
  - Every AC (`AC-1`–`AC-11`) is covered by at least one work item.
- **Consistency:** Compared all 55 pairs of the 11 ACs and compared each AC against WI-1–WI-4 and `## Goal`. No conflicts found (11 ACs checked).
- **Size:** 4 work items, 7 distinct repository files, 11 ACs. Small and cohesive enough to implement and review in a single session.

## Amendments
