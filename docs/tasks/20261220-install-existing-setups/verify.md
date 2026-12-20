# Verify: Make install safe and effective in repositories that already have an agent setup

Verifier: Claude Code subagent / claude-sonnet-5-5. Session: separate subagent (attempt 2) with no access to the implementer's reasoning, but the same tool and model as the implementer and spawned from the implementing session (not a different tool or provider).
Synced revision: e86b8f0 (informative reference only).

Implemented by: Claude Code / claude-sonnet-5-5

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | `--dry-run` (also with `--yes`) on an existing-setup fixture and a nonexistent target, sh and dash; cksum snapshot | Planned edits, hook action and "would install" lines printed, rc 0, snapshot identical, directory not created | PASS |
| AC-2 | Differing `rpi-plan` in `.claude/skills`, differing `rpi-verify` in `.agents/skills`, dangling symlink, with `--yes`; identical copy | Each exits 1 naming skill and path, snapshot identical; identical copy rc 0 | PASS |
| AC-4 | Symlinks to an in-tree file, an AGENTS.md, and an outside file | Real file gets one block, links kept, report names the link | PASS |
| AC-5 | check.sh with final `exit`, without, trailing blanks, stub failing rpi-check run from three cwds; wired and python variants | Block placed correctly, edited script exits 1 when rpi-check fails, wired and python files untouched with notes | PASS |
| AC-6 | Install with stdin from /dev/null and no `--yes` | Existing files unchanged, new files installed, `Pending:` with rerun command | PASS |
| AC-7 | `script(1)` pty runs, sh and dash; `--yes` | One prompt; empty, `n` and EOF apply nothing; `y`/`yes` apply all; `--yes` no prompt | PASS |
| AC-8 | Output order in pty and non-tty runs | Summary with path and block name at line 3, prompt at line 7 | PASS |
| AC-9 | `--yes` twice over 12 files, whole-target snapshot, sh and dash | Second run prints `present:` for all, no planned edits, snapshot identical | PASS |
| AC-10 | Begin-only, duplicate, end-only, reversed markers; malformed check.sh | `malformed:` reported, file unchanged, other files still edited | PASS |
| AC-12 | Local and signal-based hook managers (hooksPath, `.git/hooks/pre-push`, husky, lefthook, pre-commit, package.json); none; sample hook | Config unchanged with "NOT active" and chain text; set when none or only a sample | PASS |
| AC-13 | End of installer output | Instruction file list and reconcile recommendation printed | PASS |
| AC-14 | Install, VERSION 0.1.0, `upgrade.sh 0.2.0`; removed end markers; doubled block | Blocks reported and byte-identical, rc 0; malformed markers rc 1, nothing changed | PASS |
| AC-15 | Read `WORKFLOW.md`, `README.md`, `docs/DEVELOPMENT.md` | `WORKFLOW.md` 150 lines with the "Marked blocks" bullet; README and `docs/DEVELOPMENT.md:65` document flags, markers, consent, hook chaining, removal recipe | PASS |
| AC-16 | Base `d14a9aa` test-install diff (258 insertions, 0 deletions); eight DEVELOPMENT.md commands | Old cases unchanged; all eight exit 0 | PASS |
| AC-17 | File naming `.agents/rpi/WORKFLOW.md`; seeded AGENTS.md rerun; absent candidates | `points:` note and no edit; seeded file never gets a block; no tool files created | PASS |
| AC-18 | Removed begin..end lines from LF, CRLF, mixed, empty, no-final-newline files and check.sh; documented sed recipe | Exact restore for files ending in newline; no-final-newline file restored plus one newline (also CRLF form); README states it | PASS |
| AC-19 | Target path with spaces, apostrophe and quotes; `eval` of the printed command | Printed command correctly quoted and edits the right file | PASS |
| AC-20 | Global and system `core.hooksPath` other and equal to ours | Other: local unset, "NOT active" and chain text; ours: "already", nothing set locally | PASS |
| AC-21 | CRLF `#!/bin/sh` check.sh; README | File unchanged, `manual:` note printed, README states it | PASS |

Overall verdict: PASS

Other observations (none fail an AC by its literal text): `--dry-run` exits 1 on a skill conflict (AC-2 and AC-1 differ; the code follows AC-2); the `Pending:` command for a relative target is only valid from the original working directory; the chain text goes to stderr; a dry run on a nonexistent non-git target prints a "not a git repository" warning.
