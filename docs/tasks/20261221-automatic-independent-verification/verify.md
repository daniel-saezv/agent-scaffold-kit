# Verify: Automatic isolated independent verification

Verifier: GitHub Copilot / unspecified. Session: Fresh independent subagent context; shares the GitHub Copilot tool with Implement. The verifier model is not exposed here, so model sharing cannot be confirmed.
Synced revision: a4fd5e5c8186a054989697ca41fb8cd18118acbe (informative reference only).

Implemented by: GitHub Copilot / Auto

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | Reviewed the workflow and Implement handoff instructions on the task branch. | `.agents/rpi/WORKFLOW.md:63` requires automatic fresh-context Verify after implementation; `.agents/skills/rpi-implement/SKILL.md:36-37` specifies fresh subagent launch or the exact new-session prompt. | PASS |
| AC-2 | Reviewed the workflow and Implement/Verify failure-routing instructions. | `.agents/rpi/WORKFLOW.md:63-64` caps automatic repair at two cycles/three attempts, routes plan changes, blockers, and the cap to a human, and says FAIL cannot ready the PR. `.agents/skills/rpi-implement/SKILL.md:38-39` prohibits reinterpreting Verify and sets the repair-cycle limit. `.agents/skills/rpi-verify/SKILL.md:40-43` distinguishes code defects from plan changes/blockers and preserves the report at the cap. | PASS |
| AC-3 | Reviewed Verify input/evidence restrictions and Implement handoff authority. | `.agents/skills/rpi-verify/SKILL.md:11-19,30-35` requires the task-branch diff and excludes implementation claims, summaries, commit messages, and PR claims as evidence. `.agents/skills/rpi-implement/SKILL.md:36,38` requires the verifier to read the branch itself and prohibits changing or reinterpreting its report. | PASS |
| AC-4 | Reviewed the new Verify instruction and inspected the task branch diff for executable checks or guards. | `.agents/skills/rpi-verify/SKILL.md:33` requires any introduced check/guard to run against the task branch. The branch diff adds documentation and release metadata only; it introduces no executable check or guard, so none existed to exercise. The required existing checks were run (see AC-5). | PASS |
| AC-5 | Checked release version references and ran all four commands in `docs/DEVELOPMENT.md`. | `.agents/rpi/VERSION:1`, `skills/install-rpi-kit/SKILL.md:8`, and `README.md:53` specify `0.4.0`. Commands at `docs/DEVELOPMENT.md:31-34` all exited 0: `sh scripts/check.sh` (OK), `sh scripts/test-rpi-check.sh` (242 cases/484 runs; 48 rules; 18 hook runs), `sh scripts/test-install.sh` (72 cases), and `sh scripts/test-upgrade.sh` (22 cases). | PASS |

Overall verdict: PASS
