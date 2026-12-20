# Plan: Checker specification and context budgets

## Goal

Reduce routine agent context without weakening the RPI workflow: move the detailed checker specification into an on-demand reference, and document line budgets for the workflow and each RPI skill. This is a dedicated workflow task on `task/20261220-checker-context-budget`, targeting `main` through one draft pull request.

## Overlapping work

None. The open pull request list was empty, the only pushed task branch is this task's branch, and all other task folders on the base are verified.

## Work items

1. Move the detailed checker-rule section into `.agents/rpi/CHECKER.md`, preserving its rules, IDs, retired list, and diagnostic contract; keep routine state syntax and schema in `.agents/rpi/WORKFLOW.md`, with a short pointer to read the reference only when interpreting diagnostics or changing checker rules. Document budgets there: at most 160 physical lines for `WORKFLOW.md` and 80 physical lines for each `.agents/skills/rpi-*/SKILL.md`, including frontmatter and blank lines; these are maintainer guidance, not new checker rules. Files: `.agents/rpi/WORKFLOW.md`, `.agents/rpi/CHECKER.md`. **AC-1, AC-2.**
2. Update the checker's specification pointer and required scaffold, the coverage gate and its fixtures, and maintainer guidance for the new reference; retain existing rule-coverage behavior and avoid changing other checker semantics. Files: `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`, `docs/DEVELOPMENT.md`. **AC-3, AC-4.**
3. Add assertions for delivery of the reference to the existing install and upgrade fixtures, and exercise the checker and exported framework using those test suites alongside the required project check. Files: `scripts/test-install.sh`, `scripts/test-upgrade.sh`. **AC-5.**

## Acceptance criteria

- AC-1: The complete detailed rule specification, stable and retired IDs, and diagnostic contract are in `.agents/rpi/CHECKER.md`; `.agents/rpi/WORKFLOW.md` retains ordinary state syntax and schema and directs agents to the reference only for checker diagnostics or checker changes.
- AC-2: `.agents/rpi/WORKFLOW.md` documents guidance budgets of 160 physical lines for itself and 80 physical lines for each `.agents/skills/rpi-*/SKILL.md`, counting blank lines and frontmatter; the current files meet those budgets, and no new budget enforcement rule is added.
- AC-3: The checker requires `.agents/rpi/CHECKER.md` as a scaffold file, identifies the new location in its documentation, and otherwise retains existing rule semantics; its test fixtures cover the required reference being present and missing.
- AC-4: `scripts/test-rpi-check.sh` extracts documented IDs from the new reference and still rejects mismatches against checker IDs or missing passing/failing cases; `docs/DEVELOPMENT.md` directs maintainers to the new location and describes the existing coverage contract.
- AC-5: `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` pass; fresh install and upgrade fixtures confirm that the new reference is delivered to target repositories.

## Risks and out of scope

Changing the rule registry path without changing its test gate would silently disconnect the documented specification. Maintain rule IDs and behavior; do not redesign the checker, relax existing rules, or add automated line-budget enforcement. Existing installers export `.agents/rpi/` as a directory; test the actual reference in fresh install and upgrade fixtures rather than relying only on the manifest.

## Self-review

- Dependencies: work item 1 establishes the reference before work item 2 redirects the checker and gate; work item 3 follows both.
- Non-circular ACs: all five criteria describe the resulting files or executable checks, not the Verify phase or PR state.
- Coverage: WI-1 rule relocation and on-demand pointer -> AC-1; state syntax and schema retained -> AC-1; numeric budgets and guidance-only status -> AC-2. WI-2 scaffold and fixture -> AC-3; checker pointer and unchanged semantics -> AC-3; registry coverage and maintainer guidance -> AC-4. WI-3 required checks, test suites, and export fixtures -> AC-5.
- Consistency: all pairs among the 5 ACs were checked against one another, the work items, and the goal; no conflicts found.
- Amendment: not applicable before approval.
- Size: 3 work items, 7 distinct repository files, 5 ACs. The scope fits one implementation and review session.

## Amendments
