# Verify: Release 0.3.2 with a lighter installer

Verifier: copilot / gemini-helium. Session: separate session, but shares tool (`copilot`) with both implementing entries and model (`gemini-helium`) with the Amendment 1 WI-3 implementer.
Synced revision: ef05b2ca0700901b54b11ce80395cad26113342b (informative reference only).

Implemented by: copilot / unspecified; copilot / gemini-helium

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | Read `.agents/rpi/export-paths.txt` | Lists 12 explicit runtime paths (`.agents/rpi/WORKFLOW.md`, `.agents/rpi/CHECKER.md`, `.agents/rpi/VERSION`, `.agents/rpi/task-schemas.txt`, `.agents/rpi/export-paths.txt`, `.agents/rpi/hooks/pre-push`, the 4 `.agents/skills/rpi-*/SKILL.md` files, `docs/tasks/_template`, `scripts/rpi-check.sh`); omits `scripts/test-rpi-check.sh`, `.agents/rpi/seeds/`, `scripts/install.sh`, `scripts/upgrade.sh`, `docs/DEVELOPMENT.md`, and `skills/install-rpi-kit/`. | PASS |
| AC-2 | Run `sh scripts/test-install.sh` and `dash scripts/test-install.sh` | Both exited 0: `test-install: OK (72 cases)`. | PASS |
| AC-3 | Run `sh scripts/test-upgrade.sh` and `dash scripts/test-upgrade.sh` | Both exited 0: `test-upgrade: OK (22 cases)`. | PASS |
| AC-4 | Run `sh scripts/test-install.sh` and `dash scripts/test-install.sh` | Both exited 0: `test-install: OK (72 cases)` (covers active hooks, custom `core.hooksPath`, hook managers, chaining guidance, and ignoring `*.sample`). | PASS |
| AC-5 | Read `skills/install-rpi-kit/SKILL.md` | 8 top-level numbered steps (`1.`–`8.`), one explicit approval question in step 5, no unapproved edit/install, and no base-branch commit or push. | PASS |
| AC-6 | Compare `main...task/20261220-release-032-light-installer` via GitHub API; read `docs/DEVELOPMENT.md` and `README.md` | Branch is synced with `main` (`ccbf4f729404abc1e995547c0de9ff923a68c95e`; `behind_by: 0`, `ahead_by: 9`, merge base equals `main`). `docs/DEVELOPMENT.md:63,65,69,94` and `README.md:17,44,53,56,62` match the explicit runtime allowlist, 8-step install skill (step 7 `rpi-check.sh`, step 8 draft PR), conservative hook behavior (`.sample` ignored), and upgrade pruning of `.agents/rpi/seeds/` and `scripts/test-rpi-check.sh`. | PASS |
| AC-7 | Read `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md:8`, `README.md:53`; run `sh`/`dash` check and test scripts | `VERSION` is `0.3.2`, `SKILL.md:8` is `Pinned version: 0.3.2`, `README.md:53` is `sh scripts/upgrade.sh /path/to/your-repo 0.3.2`. `sh` and `dash` runs of `scripts/check.sh`, `scripts/test-rpi-check.sh` (`242 cases passed under sh and dash (484 runs); 48 rules covered by failing and passing cases; 18 hook runs passed`), `scripts/test-install.sh` (`72 cases`), and `scripts/test-upgrade.sh` (`22 cases`) all exited 0. | PASS |

Overall verdict: PASS
