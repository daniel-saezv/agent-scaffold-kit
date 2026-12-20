# Verify: Release 0.3.2 with a lighter installer

Verifier: copilot / gemini-helium. Session: separate session, but shares tool (`copilot`) with the implementer.
Synced revision: 5c9178a971864fa9e6ef7c15e1ea6f110e3a5ece (informative reference only; base `main` moved ahead to `ccbf4f729404abc1e995547c0de9ff923a68c95e` after merge base `b83d72b29812eaf59a7667f90823691d36a769c`).

Implemented by: copilot / unspecified

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | Read `.agents/rpi/export-paths.txt` | Lists 12 explicit runtime paths (`WORKFLOW.md`, `CHECKER.md`, `VERSION`, `task-schemas.txt`, `export-paths.txt`, `hooks/pre-push`, 4 `rpi-*` SKILL.md files, `docs/tasks/_template`, `scripts/rpi-check.sh`); omits `scripts/test-rpi-check.sh`, `.agents/rpi/seeds/`, `scripts/install.sh`, `scripts/upgrade.sh`, `docs/DEVELOPMENT.md`, and `skills/install-rpi-kit/`. | PASS |
| AC-2 | Run `sh scripts/test-install.sh` and `dash scripts/test-install.sh` | Both exited 0: `test-install: OK (72 cases)`. | PASS |
| AC-3 | Run `sh scripts/test-upgrade.sh` and `dash scripts/test-upgrade.sh` | Both exited 0: `test-upgrade: OK (22 cases)`. | PASS |
| AC-4 | Run `sh scripts/test-install.sh` and `dash scripts/test-install.sh` | Both exited 0: `test-install: OK (72 cases)` (includes hook preservation and sample-hook cases). | PASS |
| AC-5 | Read `skills/install-rpi-kit/SKILL.md` | 8 top-level numbered steps (`1.`–`8.`), one explicit approval question in step 5, no unapproved edits/installs, and no base-branch commit/push. | PASS |
| AC-6 | Compare `main...task/20261220-release-032-light-installer` via GitHub API; read `docs/DEVELOPMENT.md` and `README.md` | Planned file `docs/DEVELOPMENT.md` changed upstream on `main` since merge base `b83d72b29812eaf59a7667f90823691d36a769c` (PR #19 merged at `ccbf4f7`; 7 additions / 7 deletions). Also `docs/DEVELOPMENT.md:69` still references "step 8" and "step 10" for the 8-step skill, and `docs/DEVELOPMENT.md:94` still says `VERSION` and `task-schemas.txt` are "exported with `.agents/rpi/`" without documenting upgrade pruning. | FAIL |
| AC-7 | Read `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md:8`, `README.md:53`; run `sh`/`dash` check and test scripts | `VERSION` is `0.3.2`, `SKILL.md:8` is `Pinned version: 0.3.2`, `README.md:53` is `sh scripts/upgrade.sh /path/to/your-repo 0.3.2`. `sh` and `dash` runs of `scripts/check.sh`, `scripts/test-rpi-check.sh` (`242 cases passed under sh and dash (484 runs); 48 rules covered by failing and passing cases; 18 hook runs passed`), `scripts/test-install.sh` (`72 cases`), and `scripts/test-upgrade.sh` (`22 cases`) all exited 0. | PASS |

Overall verdict: FAIL
