# Log: Checker specification and context budgets

## Entries

### 2026-12-20 — Verify failure and return to Implement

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

Route: implement / approved. Restore the omitted syntax/schema details and workflow safeguards without weakening the approved plan, and correct the checker reference's nonexistent section. Rerun Verify after the fixes.

### 2026-12-20 — Defect-loop fix

- Scope: work items 1 and 2, AC-1 and AC-3. The preceding verification reached `FAIL` on both criteria and returned this task to Implement.
- Preflight and sync: clean worktree at the remote task head (`155e772`), with current `main` (`7890dd3`) already included and PR #12 in draft. The approved plan matched its original committed content.
- Restored the flat syntax and schema and the full lifecycle, approval, defect-loop, closeout, non-interactive, and framework ownership rules from `main`. Kept the detailed checker specification on demand and corrected the checker header to refer to its actual path.
- Check results: `sh scripts/check.sh` passed. A comparison with `main` confirmed that the detailed checker section is the only section replaced and that checker execution differs only by the required scaffold path. The workflow is 144 lines and the longest RPI skill is 70 lines. Fresh install and upgrade suites passed 14 and 18 cases.
- Implemented by: Codex / unspecified

### 2026-12-20 — Implementation approval

- Approval: "I Approve docs/tasks/20261220-checker-context-budget/plan.md"
- Preflight: clean working tree; task branch `task/20261220-checker-context-budget`; remote task branch matches the local branch.

### 2026-12-20 — Work item 1

- Scope: AC-1, AC-2. Moved the detailed checker specification to `.agents/rpi/CHECKER.md`, shortened `.agents/rpi/WORKFLOW.md` to retain state syntax and schema, added the on-demand checker reference pointer and maintainer line budgets.
- Preflight and sync: clean working tree; remote `main` was already contained in the task branch; no intervening base changes.
- Implemented by: GitHub Copilot / unspecified

### 2026-12-20 — Work item 2

- Scope: AC-3, AC-4. Updated the checker scaffold requirement and documentation pointer, redirected the rule coverage gate to extract documented IDs from `.agents/rpi/CHECKER.md`, and updated maintainer guidance.
- Preflight and sync: same implementation session and synchronized task branch; no base changes.
- Implemented by: GitHub Copilot / unspecified

### 2026-12-20 — Work item 3

- Scope: AC-5. Added fresh-install and upgrade assertions for delivery of `.agents/rpi/CHECKER.md` and exercised the required project and framework test suites.
- Preflight and sync: same implementation session and synchronized task branch; no base changes.
- Check results: `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` passed.
- Implemented by: GitHub Copilot / unspecified

### 2026-12-20 — Plan round 1

- Trigger: dedicated workflow task requested by the human.
- Research impact: none.
- Actions: prepared the initial plan for checker-specification relocation and documented context budgets.
- Self-review: 3 work items, 7 distinct repository files, 5 acceptance criteria; all pairs checked, no conflicts.
