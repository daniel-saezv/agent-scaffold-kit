# Verify: Checker specification and context budgets

Verifier: GitHub Copilot / unspecified. Session: independence from the implementing session is unconfirmed; the implementing tool is also GitHub Copilot and its model is unspecified.
Synced revision: d7aecdbf6699c85f1ae39d0343cb3d990cbb14b2 (informative reference only).

Implemented by: GitHub Copilot / unspecified

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | Compare original workflow and relocated specification | The rule bullets and IDs were relocated, but `.agents/rpi/WORKFLOW.md:30-46` omits existing syntax/schema details, including that other frontmatter keys are allowed and invalid schema or syntax stops further state checks (base `WORKFLOW.md:36-41`). The change also removes workflow safeguards contrary to the plan's goal: for example, the approval gate no longer requires approval in the current session (`.agents/rpi/WORKFLOW.md:66-68`; base line 153), and amendment precedence and non-interactive rules were removed (base lines 174-179 and 212-214). | FAIL |
| AC-2 | Count physical lines; inspect budget and checker diff | `.agents/rpi/WORKFLOW.md:50` states guidance only. `wc -l` reports 87 workflow lines and 40, 70, 35, and 62 skill lines. The checker diff adds only the required scaffold path, not budget enforcement. | PASS |
| AC-3 | Inspect checker diff and scaffold fixtures | `.agents/rpi/CHECKER.md:16`, `scripts/rpi-check.sh:531-540`, and `scripts/test-rpi-check.sh:30-33,694-699` cover the required reference; other checker logic is unchanged. However, `scripts/rpi-check.sh:8-10` directs readers to section 3 of `CHECKER.md`, which has no numbered sections (`.agents/rpi/CHECKER.md:1-82`). | FAIL |
| AC-4 | Inspect coverage gate and maintainer guidance; run checker suite | `scripts/test-rpi-check.sh:776-813` reads the new reference and compares documented, enforced, passing, and failing IDs; `docs/DEVELOPMENT.md:45-53` describes the contract. The suite passed 203 cases under both sh and dash, covering 40 rules. | PASS |
| AC-5 | Run all four named commands and inspect export assertions | `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` exited 0; install and upgrade reported 14 and 18 cases. `scripts/test-install.sh:74-75` and `scripts/test-upgrade.sh:138` compare the delivered reference. | PASS |

Overall verdict: FAIL
