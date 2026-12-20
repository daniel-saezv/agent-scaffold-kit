# Log: Define and enforce spike and epic profiles

## Entries

### 2026-12-20 (Plan round 1)

- Trigger: Human replied `"use the recommended approach for each question"` to the Research open questions.
- Research impact: no research impact (decisions resolve the open questions recorded in `research.md`).
- Changes: Set `task.yaml` to `plan` / `draft` with `plan_tool: "Antigravity"` and `plan_model: "unspecified"`; drafted `plan.md` staying on schema `"2"` with 6 new offline checker rule IDs (`RPI-SPIKE-REPORT`, `RPI-SPIKE-PROTOTYPE`, `RPI-EPIC-CHILD-FORMAT`, `RPI-EPIC-CHILD-UNIQUE`, `RPI-EPIC-CHILD-REQUIRED`, `RPI-EPIC-CHILD-VERIFIED`), workflow/skill/template updates (including fixing the stale `WORKFLOW.md:39` heading), and test coverage updates in `scripts/test-rpi-check.sh`.
- Self-review: Dependencies pass; non-circular ACs pass (8 checked); coverage pass (WI-1..WI-3 mapped to AC-1..AC-8); consistency pass (28/28 pairs checked, 0 conflicts); size: 3 work items, 9 distinct files, 8 ACs.
- Independent review: not requested.
