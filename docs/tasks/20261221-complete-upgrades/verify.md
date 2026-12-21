# Verification

Verifier: GitHub Copilot CLI / unspecified

Session: Fresh verification context; no implementation work performed here. The implementing tool in `task.yaml` is also GitHub Copilot CLI; verifier model is unavailable for comparison.

Synced revision: `65c644be3c1a7032d648d783a9828f6f15e17519` (informative reference)

Implemented by: GitHub Copilot CLI / gemini-helium

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | Code review; upgrade test suite under `sh` and `dash` | `scripts/upgrade.sh:22-39` parses both flags and rejects unknown flags, missing arguments, and extras; `test-upgrade: OK (28 cases)` | PASS |
| AC-2 | Code review; refusal tests under `sh` and `dash` | Preflight validations occur before target writes (`scripts/upgrade.sh:74-173,297-321`); `scripts/test-upgrade.sh` verifies target snapshots remain unchanged for refusal cases; suite passed under both shells. | PASS |
| AC-3 | Code review; dry-run test under `sh` and `dash` | `scripts/upgrade.sh:299-321` prints planned notes and framework changes before exiting without edits; `scripts/test-upgrade.sh:210-217` confirms the target snapshot is unchanged; test suite passed. | PASS |
| AC-4 | Code review; upgrade test suite under `sh` and `dash` | Candidate collection, `-ef` linked-file deduplication, `points`/`manual` handling, and `present`/`add` planning are implemented at `scripts/upgrade.sh:218-295`; existing canonical-block preservation is exercised at `scripts/test-upgrade.sh:253-264`. | PASS |
| AC-5 | Code review; upgrade test suite under `sh` and `dash` | In-place block updates preserve surrounding lines and write to the existing path at `scripts/upgrade.sh:421-475`; same-version outdated block updates are exercised at `scripts/test-upgrade.sh:219-227`; CRLF `scripts/check.sh` remains unchanged at `scripts/test-upgrade.sh:229-237`. | PASS |
| AC-6 | Code review | Consent gating and default-no prompt are at `scripts/upgrade.sh:307-330`; the shell-quoted non-TTY rerun command is at `scripts/upgrade.sh:485-489`; framework replacement is independent of whether block consent is granted (`scripts/upgrade.sh:331-419`). | PASS |
| AC-7 | Code review; same-version tests under `sh` and `dash` | Equal versions skip framework replacement (`scripts/upgrade.sh:301-305,331-419`); pending edits are applied after that branch and the no-op message is conditional (`scripts/upgrade.sh:477-497`); tests cover no-op and consented block updates (`scripts/test-upgrade.sh:201-227`). | PASS |
| AC-8 | Code review; upgrade test suite under `sh` and `dash` | Upgrade flow contains no git-config mutation; test fixtures set `core.hooksPath` and assert it remains `.custom-hooks` (`scripts/test-upgrade.sh:136-174`). | PASS |
| AC-9 | File review | `.agents/rpi/VERSION` is `0.4.2`; `skills/install-rpi-kit/SKILL.md:8` pins `0.4.2`; the README upgrade examples use `0.4.2` (`README.md:48-55`). | PASS |
| AC-10 | File review | Upgrade options, consent, marked-block additions/updates, and same-version behavior are documented in `.agents/rpi/WORKFLOW.md:151-154`, `README.md:57`, and `docs/DEVELOPMENT.md:103`; WORKFLOW is 154 lines (limit 160). | PASS |
| AC-11 | Ran every named command | `sh scripts/check.sh` → `OK`; `sh scripts/test-rpi-check.sh` → `242 cases passed under sh and dash (484 runs)`; `sh scripts/test-install.sh` → `OK (72 cases)`; `sh scripts/test-upgrade.sh` → `OK (28 cases)` (the upgrade suite runs under both `sh` and `dash`). All exited 0. | PASS |

Overall verdict: PASS
