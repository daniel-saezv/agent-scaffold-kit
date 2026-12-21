# Verification: Complete upgrades (0.4.2)

Verifier: GitHub Copilot CLI / unspecified
Session: Fresh Verify context; shares the GitHub Copilot CLI tool with the implementer, but not the implementation session; verifier model is unspecified.
Synced revision: `1a0daa4979112b60f481bb546b0741da9def9754` (informative reference)
Implemented by: GitHub Copilot CLI / gemini-helium

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | CLI implementation review and upgrade test suite | `scripts/upgrade.sh:22-38` handles optional flags and rejects unknown options, missing and extra arguments; `sh scripts/test-upgrade.sh` passed (26 cases under `sh` and `dash`). | PASS |
| AC-2 | Preflight/control-flow review and refusal tests | `scripts/upgrade.sh:73-173,292-316,330` performs refusals before dry-run exit or any framework mutation; `scripts/test-upgrade.sh` passed, including refusal cases. | PASS |
| AC-3 | Dry-run implementation review and upgrade test suite | `scripts/upgrade.sh:294-315` prints the plan and exits before writes; `scripts/test-upgrade.sh` passed its dry-run unchanged-target case. | PASS |
| AC-4 | Marked-block planning review | `scripts/upgrade.sh:217-289` deduplicates instruction files with `-ef`, classifies `present`/`add`, and handles `points`/`manual`; `scripts/upgrade.sh:237,252-257,279-286`. | PASS |
| AC-5 | Canonical block comparison review | `scripts/upgrade.sh:268-275` marks a run-check block `present` if its body contains only the invocation substring. The canonical body at `scripts/upgrade.sh:448` also contains the target-root argument and failure handler, so stale bodies containing that substring are not updated. | FAIL |
| AC-6 | Consent and output control-flow review | `scripts/upgrade.sh:302-328,481-484` gates edits on `--yes` or affirmative terminal input, otherwise leaves them unapplied and prints a shell-quoted rerun command. | PASS |
| AC-7 | Same-version implementation review and upgrade tests | `scripts/upgrade.sh:296-300,487-492` avoids framework replacement at the pinned version and emits the no-op message; `scripts/test-upgrade.sh` passed no-op and same-version edit cases. | PASS |
| AC-8 | Source and integration test review | Upgrade code does not invoke git config; `scripts/test-upgrade.sh:177-178` verifies `core.hooksPath` remains `.custom-hooks`; test suite passed. | PASS |
| AC-9 | Version and documentation file review | `.agents/rpi/VERSION` is `0.4.2`; `skills/install-rpi-kit/SKILL.md:8` pins `0.4.2`; `README.md:53-54` uses `0.4.2`. | PASS |
| AC-10 | Documentation review | `.agents/rpi/WORKFLOW.md:152-154` and `README.md:57-59` describe the new behavior, but `docs/DEVELOPMENT.md:72` still says upgrade “never rewrites” marked blocks, contradicting `scripts/upgrade.sh:416-470`. | FAIL |
| AC-11 | Required commands executed | `sh scripts/check.sh` exited 0 (`rpi-check: OK`; sync/release checks passed); `sh scripts/test-rpi-check.sh` exited 0 (242 cases under `sh` and `dash`); `sh scripts/test-install.sh` exited 0 (72 cases); `sh scripts/test-upgrade.sh` exited 0 (26 cases under `sh` and `dash`). | PASS |

Overall verdict: FAIL
