# Verification: Complete upgrades (0.4.2)

Verifier: GitHub Copilot CLI / unspecified

Session: Fresh Verify context; shares the GitHub Copilot CLI tool with Implement. Implement model is recorded as gemini-helium; Verify model is unspecified.

Synced revision: `a7ce6f73e54e5f638df160bb2e292bf0b13eb05f` (task branch tip; informative reference only).

Implemented by: GitHub Copilot CLI / gemini-helium

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | Inspected argument parsing and exercised valid and invalid options. | `scripts/upgrade.sh:18-38` accepts `--dry-run` and `--yes`, rejects unknown options and invalid argument counts. `sh scripts/test-upgrade.sh` passed; ad hoc invalid-option probe exited non-zero, and `--yes` / `--dry-run` probes succeeded. | PASS |
| AC-2 | Ran refusal regression tests and inspected the ordering of preflight checks and writes. | `sh scripts/test-upgrade.sh` passed under both `sh` and `dash`; it snapshots targets for malformed version, version mismatch, missing install, downgrade, unsupported/missing schema, symlink, and malformed markers. Preflight runs before the dry-run exit (`scripts/upgrade.sh:101-293`, `315-318`) and before target writes. | PASS |
| AC-3 | Ran a dry-run against a fixture with missing and outdated blocks and compared file checksums before and after. | Output listed planned `read-first` and `run-check` changes and linked-file deduplication; target checksums were unchanged and output ended with `Dry run: nothing changed.` | PASS |
| AC-4 | Inspected candidate classification and probed a CRLF `scripts/check.sh` containing an outdated marked block. | New-block cases report `points` / `manual` at `scripts/upgrade.sh:280-287`, but the existing-block branch at `scripts/upgrade.sh:269-276` classifies and updates before checking CRLF. In a PTY `--yes` probe, an outdated marked block in CRLF `scripts/check.sh` was edited instead of reported as manual. This contradicts the plan's CRLF manual-only requirement. | FAIL |
| AC-5 | Inspected block replacement and probed updates to read-first and run-check blocks. | `scripts/upgrade.sh:417-441,444-470` writes through the existing file path, preserving mode and symlink identity while replacing only marked bodies. Fixture probe confirmed surrounding content, read-first CRLF, and `scripts/check.sh` mode 640 were retained. | PASS |
| AC-6 | Exercised non-TTY no-consent and terminal affirmative-consent paths. | Non-TTY run updated the framework version but left project files unchanged and printed the correctly shell-quoted `--yes` rerun command for a path containing an apostrophe. PTY probe accepted `y`, displayed the `[y/N]` prompt, and applied the edit (`scripts/upgrade.sh:315-329,481-485`). | PASS |
| AC-7 | Ran same-version no-op, same-version pending-edit, and subsequent no-op probes. | `sh scripts/test-upgrade.sh` passed. Same-version pending edits were applied without framework replacement; the next rerun left the target unchanged and printed `Already at version 0.4.2; nothing changed.` (`scripts/upgrade.sh:297-300,331,487-492`). | PASS |
| AC-8 | Inspected upgrade implementation and ran the hook-config regression case. | `scripts/upgrade.sh` does not invoke git config; `scripts/test-upgrade.sh:144,174` confirms `core.hooksPath` remains `.custom-hooks` after upgrade. | PASS |
| AC-9 | Checked version files and README upgrade example. | `.agents/rpi/VERSION:1` is `0.4.2`; `skills/install-rpi-kit/SKILL.md:8` is pinned to `0.4.2`; `README.md:53-54` uses `0.4.2`. | PASS |
| AC-10 | Reviewed upgrade documentation and counted workflow lines. | `.agents/rpi/WORKFLOW.md` is 154 lines and documents flags, consent, block add/update, and reruns (`:152-153`); `README.md:50-57` and `docs/DEVELOPMENT.md:103` cover the required upgrade behavior. | PASS |
| AC-11 | Ran every required command. | `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` all exited 0. Upgrade regression suite reported 26 cases and exercises both `sh` and `dash`. | PASS |

Overall verdict: FAIL
