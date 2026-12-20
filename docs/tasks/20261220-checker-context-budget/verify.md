# Verify: Checker specification and context budgets

Verifier: Codex / unspecified. Session: Codex also implemented the defect-loop fix in this session. The original implementation lists GitHub Copilot / unspecified.
Synced revision: f070db26d63db8a25f588fff81c802403c2ee69b (informative reference only).

Implemented by: Codex / unspecified; GitHub Copilot / unspecified

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | Compare the workflow and checker specification against `origin/main` | The workflow text outside the relocated section matches `main`, including state syntax, schema, approval, amendment precedence, and non-interactive rules. `.agents/rpi/WORKFLOW.md:50` points to the reference only for diagnostics or checker changes. `.agents/rpi/CHECKER.md:3` retains the diagnostic contract, retired list, and all 40 rule IDs. | PASS |
| AC-2 | Count physical lines and inspect the checker diff | `.agents/rpi/WORKFLOW.md:52` documents guidance with frontmatter and blank lines included. The workflow has 144 of 160 allowed lines. The four skills have 40, 70, 35, and 62 of 80 allowed lines. The checker adds only the scaffold requirement. | PASS |
| AC-3 | Compare checker execution and run scaffold fixtures | `scripts/rpi-check.sh:9` points to the reference and `scripts/rpi-check.sh:537` requires it. The executable body differs from `main` only by that required path. The default fixture passes with the reference present and the missing-file case at `scripts/test-rpi-check.sh:694` emits the expected scaffold diagnostic. | PASS |
| AC-4 | Inspect the coverage gate and run the checker suite under `sh` and `dash` | `scripts/test-rpi-check.sh:778` reads `CHECKER.md` and checks for ID mismatches and both missing passing and failing cases. Each invocation reported 203 passing cases under both shells, 40 covered rules, and 14 passing hook runs. `docs/DEVELOPMENT.md:47` describes the coverage contract. | PASS |
| AC-5 | Run all four plan commands and inspect export fixtures | `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` exited 0. Install and upgrade passed 14 and 18 cases. `scripts/test-install.sh:74` and `scripts/test-upgrade.sh:138` check that the delivered reference matches the source. | PASS |

Overall verdict: PASS
