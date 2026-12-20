# Research: Checker specification and context budgets

## Question

How can agents load less routine workflow context by moving the detailed checker specification to a file read only when needed, and documenting line budgets for the workflow and each skill?

## Findings

- `AGENTS.md` requires agents to read `.agents/rpi/WORKFLOW.md` before doing anything else; all four RPI skills also list it as input (`AGENTS.md`; `.agents/skills/rpi-research/SKILL.md`; `.agents/skills/rpi-plan/SKILL.md`; `.agents/skills/rpi-implement/SKILL.md`; `.agents/skills/rpi-verify/SKILL.md`).
- `.agents/rpi/WORKFLOW.md` has 223 lines. Its detailed checker rules occupy lines 50–131, while state syntax and schema precede them and lifecycle, approval, preflight, and ownership follow them. The current RPI skill files have 35 research, 70 plan, 40 implement, and 62 verify lines (`.agents/rpi/WORKFLOW.md`; `.agents/skills/rpi-research/SKILL.md`; `.agents/skills/rpi-plan/SKILL.md`; `.agents/skills/rpi-implement/SKILL.md`; `.agents/skills/rpi-verify/SKILL.md`).
- The checker specification defines stable rule IDs, their diagnostics, retired IDs, and a passing/failing test expectation. The coverage gate extracts documented rule IDs specifically from `.agents/rpi/WORKFLOW.md` and compares them with the checker and tagged cases; relocating those bullets without updating the gate breaks its coverage contract (`.agents/rpi/WORKFLOW.md:50-131`; `scripts/test-rpi-check.sh:152-155,775-802`).
- The checker currently requires `.agents/rpi/WORKFLOW.md` as a scaffold file; its header and contributor documentation point to the existing specification location. A new required reference file would also need corresponding fixture and missing-file coverage if it is added to the scaffold contract (`scripts/rpi-check.sh:1-11,531-546`; `scripts/test-rpi-check.sh:32,694-699`; `docs/DEVELOPMENT.md:45-53`).
- The export manifest includes all of `.agents/rpi/`, and install and upgrade process its entries, so a reference stored within that directory is included without adding an individual manifest entry (`.agents/rpi/export-paths.txt`; `scripts/install.sh:56-83`; `scripts/upgrade.sh:86-107`).
- No line budget is documented in the workflow or the existing skill files (`.agents/rpi/WORKFLOW.md`; `.agents/skills/rpi-research/SKILL.md`; `.agents/skills/rpi-plan/SKILL.md`; `.agents/skills/rpi-implement/SKILL.md`; `.agents/skills/rpi-verify/SKILL.md`).

## Overlapping work

None. The open pull request list and remote `task/*` branch list were empty. All nine existing task folders on the base branch have `status: "verified"` and are complete once merged (`docs/tasks/*/task.yaml`; `.agents/rpi/WORKFLOW.md:143-145`).

## Open questions

- Choose numerical budgets and whether they are documented guidance or mechanically enforced; preserve enough room for essential workflow and skill instructions.
- Decide the reference file name and exactly when agents should read it, retaining the concise state and lifecycle guidance needed for ordinary phases.
