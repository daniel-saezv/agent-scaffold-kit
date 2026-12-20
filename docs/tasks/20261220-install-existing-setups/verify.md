# Verify: Make install safe and effective in repositories that already have an agent setup

Verifier: Claude Code subagent / claude-sonnet-5-5. Session: separate subagent context with no access to the implementer's reasoning, but the same tool and model as the implementer and spawned from the implementing session (not a different tool or provider).
Synced revision: 32a78dc (informative reference only).

Implemented by: Claude Code / claude-sonnet-5-5

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | Dry-run under sh and dash on a multi-file fixture and on a nonexistent target; before/after snapshot | Plan, hook action and "would install" lines printed, exit 0, snapshot identical, directory not created | PASS |
| AC-2 | Differing `rpi-plan` in `.agents/skills` and `.claude/skills`, with `--yes`, sh and dash; dangling symlink; identical copy | Each exited 1 with `skill ... already exists ... with different content`, snapshot identical; identical copy installed | PASS |
| AC-3 | Fixtures with existing instruction files; a file mentioning `.agents/rpi/WORKFLOW.md` | Normal files get exactly one block and no tool files are created, but `AGENTS.md` containing `See .agents/rpi/WORKFLOW.md` got no block (`points:` note, `scripts/install.sh` around line 170); the AC says each existing candidate file gets exactly one block | FAIL |
| AC-4 | Symlinked CLAUDE.md/GEMINI.md to AGENTS.md and to an outside file | Real file got one block, links kept, report names the link | PASS |
| AC-5 | check.sh variants (final exit, no exit, bare exit, no shebang, wired, python, failing rpi-check) | Block placed before exit or appended; edited script exits 1 when rpi-check fails (sh and dash); wired and python files untouched with notes. Edge: CRLF shell check.sh reported `manual` | PASS |
| AC-6 | Install with stdin from /dev/null and from a pipe, no `--yes` | Existing files byte-identical, new files installed, pending message with `sh scripts/install.sh --yes` | PASS |
| AC-7 | `--yes` run; pty run via python `pty` (sh only) | One `[y/N]` prompt; empty and `n` apply nothing, `y` and `yes` apply all; `--yes` no prompt | PASS |
| AC-8 | Output order in `--yes` and pty runs | "Planned edits to existing files (N)" with path lines printed before prompt and first edit | PASS |
| AC-9 | `--yes` twice, whole-target checksum snapshot, sh and dash | Identical; second run reports `present:` and no planned edits | PASS |
| AC-10 | Begin-only, duplicate begin, end-only markers, sh and dash | `malformed:` reported, file byte-identical, other files still edited with `--yes` | PASS |
| AC-11 | After `--yes`, deleted begin-to-end marker lines, compared with originals | AGENTS.md, CRLF file, copilot, `.mdc`, check.sh with final exit restored exactly; files with no trailing newline (GEMINI.md, `.cursor/rules/b.md`, check.sh with no exit) come back with one extra `\n` | FAIL |
| AC-12 | Git config before/after with each hook-manager signal, and with none | Config unchanged with "framework hooks are NOT active" and chain text for custom hooksPath, `.git/hooks/pre-push`, husky, lefthook, pre-commit, package.json; set when none | PASS |
| AC-13 | Output of installs and dry-runs on fixtures with instruction files | List and reconcile recommendation printed in every run | PASS |
| AC-14 | Install, set VERSION 0.1.0, `upgrade.sh U 0.2.0`; malformed markers | Blocks reported and byte-identical, rc 0; malformed markers exit 1 with nothing changed | PASS |
| AC-15 | Read `WORKFLOW.md`, `README.md`, `docs/DEVELOPMENT.md` | `WORKFLOW.md` 150 lines with the exception at line 148; README covers all items (lines 22-37); `docs/DEVELOPMENT.md` (line 65) lacks hook-chaining instructions and the removal recipe, which the AC requires there | FAIL |
| AC-16 | Ran base `d14a9aa` `test-install.sh` against the new `install.sh`; ran the eight DEVELOPMENT.md commands | Base tests OK (14 cases, sh and dash); all eight commands exit 0 | PASS |

Overall verdict: FAIL

Other defects found (outside the ACs): the `Pending:` rerun command does not quote the target path; hook detection reads only the local `core.hooksPath`, so a global one is overridden; the prompt test runs under `sh` and `dash` through `script(1)` only where available.
