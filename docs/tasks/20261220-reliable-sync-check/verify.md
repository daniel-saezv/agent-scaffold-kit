# Verify: Reliable sync check in limited environments (0.3.3)

Verifier: GitHub Copilot / unknown. Session: Separate verification session; shares the GitHub Copilot tool with the implementation pair.
Synced revision: da5ce083dd70cee4b7f7a51c643220633a7ee3f3 (informative reference only).

Implemented by: GitHub Copilot / gemini-helium

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | Checked tracked file, executable bit, export entry, and POSIX syntax under both shells. | `scripts/rpi-sync-check.sh` exists and is executable; `.agents/rpi/export-paths.txt` contains it; `sh -n` and `dash -n` both exited 0. | PASS |
| AC-2 | Ran `sh scripts/rpi-sync-check.sh --base main --task task/20261220-reliable-sync-check`; compared working tree and local branch refs before/after; reviewed helper and isolated tests. | `TASK_REMOTE=in_sync`; working tree and local branch refs unchanged. The test suite also passed ahead, behind, diverged, not-pushed, and unreachable-remote cases. | PASS |
| AC-3 | Ran the sync helper and reviewed base-fetch logic and isolated moved/shallow/single-branch tests. | Current run: `BASE_OID=1efb517776300fb8c459d0890016c1dfce06fad8`, `BASE_SYNC=in_sync`, `SHALLOW=true`. `sh` and `dash` test runs passed moved-base output (`MERGE_BASE`, `CHANGED_FILE`), missing/stale tracking-ref, and shallow missing-merge-base indeterminate cases. | PASS |
| AC-4 | Checked helper exit status and test coverage for indeterminate and invalid inputs. | Current `in_sync` invocation exited 0. Both shell test runs passed exit-0 shallow/offline indeterminate cases and non-zero invalid-argument/outside-repository cases. | PASS |
| AC-5 | Reviewed `scripts/check.sh`; ran the isolated tests under `sh` and `dash`, then ran `sh scripts/check.sh`. | `scripts/check.sh` invokes the sync tests under both shells. Both isolated runs passed all 11 cases; project check exited 0 (`OK`). | PASS |
| AC-6 | Reviewed workflow and all four RPI skill files. | `.agents/rpi/WORKFLOW.md:63-64,94,148` covers helper use, indeterminate/moved-base handling, plan impact, and ownership. `.agents/skills/rpi-research/SKILL.md:17`, `.agents/skills/rpi-plan/SKILL.md:16,48`, `.agents/skills/rpi-implement/SKILL.md:16,21-24`, and `.agents/skills/rpi-verify/SKILL.md:23-28` use the helper and preserve indeterminate/plan-impact behavior. | PASS |
| AC-7 | Reviewed the Verify moved-base procedure. | `.agents/skills/rpi-verify/SKILL.md:25-28` states moved is never `FAIL`, routes plan-affecting changes to Plan without a failing report, and otherwise stops without invalidation or a report. | PASS |
| AC-8 | Counted physical lines in the workflow and four skills. | `WORKFLOW.md` 152; `rpi-research` 35; `rpi-plan` 71; `rpi-implement` 43; `rpi-verify` 65. All within limits. | PASS |
| AC-9 | Checked the version file, install skill pin, and README upgrade example. | `.agents/rpi/VERSION` is `0.3.3`; `skills/install-rpi-kit/SKILL.md:8` pins `0.3.3`; `README.md:53` uses `0.3.3`. | PASS |
| AC-10 | Ran every specified release and project check. | `sh scripts/release-check.sh validate`, `sh scripts/release-check.sh framework origin/main`, `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` all exited 0. | PASS |

Overall verdict: PASS
