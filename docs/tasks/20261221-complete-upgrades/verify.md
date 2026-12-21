# Verify: Complete upgrades (0.4.2)

Verifier: GitHub Copilot CLI / unspecified. Session: fresh Verify context; shares the GitHub Copilot CLI tool (and possibly model) with earlier implementers but not an implementation session.
Synced revision: 67ff663 (informative reference only).

Implemented by: GitHub Copilot CLI / gemini-helium; GitHub Copilot CLI / claude-sonnet-5.5

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | Code review and runtime probes | `scripts/upgrade.sh:18-38` parses `--dry-run`/`--yes` and exits 2 with usage on unknown flag, missing or extra args; ran `--bogus` and extra-arg cases, both printed usage. | PASS |
| AC-2 | Code review and runtime probes | Refusals precede dry-run exit (`scripts/upgrade.sh:296-320`); malformed marker, downgrade-style version mismatch refused (exit 1); target md5 listing identical before/after in both `--dry-run --yes` and normal modes. `sh`/`dash scripts/test-upgrade.sh` refusal cases pass. | PASS |
| AC-3 | Runtime probe | `--dry-run` on a 0.4.1 target printed planned framework and block changes and "Dry run: nothing changed."; md5 of all files unchanged. | PASS |
| AC-4 | Runtime probe and review | Symlinked `CLAUDE.md` reported `linked` and edited once (`-ef`, `scripts/upgrade.sh:235`); missing read-first/run-check blocks added, including path `.cursor/rules/project rules.md` containing a space; run-check inserted before final `exit 0`; second run reported `present`; CRLF `scripts/check.sh` reported `manual` (`:271`) and left byte-identical; `points` handling at `:249-251,:280-282`. | PASS |
| AC-5 | Runtime probe | Outdated CRLF `read-first` block (no final newline after `suffix`) updated; bytes outside markers preserved (`\r\nsuffix` retained with no added newline), CRLF kept in block; outdated `run-check` replaced in place, surrounding lines and mode 750 preserved; symlink `CLAUDE.md` stayed a symlink. | PASS |
| AC-6 | Runtime probe | Non-TTY run without `--yes` completed framework upgrade, left AGENTS.md untouched (`x`), printed `sh scripts/upgrade.sh --yes 't1' '0.4.2'` (`:497`); `--yes` applied edits. PTY prompt covered by passing `scripts/test-upgrade.sh`. | PASS |
| AC-7 | Runtime probe | Same-version `--yes` run applied pending edits ("Applied version 0.4.2 marked-block edits."); immediate rerun printed "Already at version 0.4.2; nothing changed." and all blocks `present`. | PASS |
| AC-8 | Probe and review | `core.hooksPath` was `.h` before and after upgrades; `scripts/upgrade.sh` has no `git config` invocation (only a comment at line 11). | PASS |
| AC-9 | File review | `.agents/rpi/VERSION` = `0.4.2`; `skills/install-rpi-kit/SKILL.md:8` `Pinned version: 0.4.2`; `README.md:53-54` uses `0.4.2`. | PASS |
| AC-10 | File review | `.agents/rpi/WORKFLOW.md:152-153` (154 lines total, ≤160); `README.md:57`; `docs/DEVELOPMENT.md:72,101-103` describe `--dry-run`, `--yes`, consent, add/update of blocks, same-version reruns, consistent with the probed behavior. | PASS |
| AC-11 | Commands run | `sh scripts/check.sh` OK (rpi-check, release-check OK); `sh scripts/test-rpi-check.sh` OK (242 cases, sh and dash); `sh scripts/test-install.sh` OK (72 cases); `sh scripts/test-upgrade.sh` OK (32 cases) and `dash scripts/test-upgrade.sh` OK (32 cases). | PASS |

Overall verdict: PASS
