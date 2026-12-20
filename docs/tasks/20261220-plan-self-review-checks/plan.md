# Plan: strengthen the plan self-review

## Goal

Close the gaps found in `research.md`: the Plan self-review in `.agents/skills/rpi-plan/SKILL.md` must show that every requirement stated in a work item is covered by an acceptance criterion, check criteria pairwise (and against the work items and Goal) for contradictions, and, after approval, check each amendment against the approved body. This is a dedicated workflow task, so framework-owned paths may change.

Design decisions (from `research.md` open questions; the human accepted the recommended answers in chat with "Accept and plan"):

- **Requirement coverage:** the Coverage check requires every distinct requirement a work item states (each behavior, file change, or rule it promises) to be covered by at least one AC that work item names, and the self-review records the mapping per work item (for example `WI-1: new step -> AC-1`). A requirement with no AC gets one or is removed from the work item. Every AC must still be covered by a work item.
- **Consistency:** a new check compares every pair of current ACs, and each AC against the work items and Goal decisions. The record names each conflict found, or states that all pairs were checked and none found, with the number of ACs checked. Any conflict fails the check and is resolved before publishing.
- **Amendment:** a new check, only after approval, verifies that (a) the approved body outside `## Acceptance criteria` and `## Amendments` is unchanged since the approval commit (by `git diff`), (b) `## Acceptance criteria` equals the approved set minus retired IDs plus added IDs with no ID reused, (c) every part of the approved body the amendment overrides is named in the amendment and no unchanged work item names a retired AC, and (d) Coverage and Consistency are run on the plan with its amendments applied.
- **Where recorded:** an amendment's self-review goes in a `#### Self-review` subsection inside its dated amendment; the approved `## Self-review` stays unchanged.
- **Workflow:** one sentence in `.agents/rpi/WORKFLOW.md` "Amending an approved plan"; `docs/tasks/_template/plan.md` unchanged.
- **Version:** `.agents/rpi/VERSION` stays `0.1.0`.

Delivery branch: `claude/wonderful-dijkstra-6od6qp` (the session's branch, recorded as `task_branch`) targeting `main` via a draft pull request.

## Overlapping work

none — rechecked at plan time: `gh api repos/daniel-saezv/agent-scaffold-kit/pulls?state=open` returned no pull requests, `origin/main` is unchanged since research (`2ad81f3`), and all other `docs/tasks/` folders are `verified` and merged. Planned paths: `.agents/skills/rpi-plan/SKILL.md` and `.agents/rpi/WORKFLOW.md`; both are framework-owned and allowed because this is a dedicated workflow task.

## Work items

1. **Strengthen the self-review in the Plan skill.** Files: `.agents/skills/rpi-plan/SKILL.md`. Rewrite the Coverage check for per-requirement coverage with a recorded mapping (AC-1). Add a Consistency check (AC-2). Add an Amendment check that applies only after approval (AC-3). State where an amendment's self-review is recorded, make "Scope changes" step 4 point to the Amendment check and that location, and extend the exit criteria with the coverage mapping and consistency result (AC-4). **AC-1, AC-2, AC-3, AC-4.**
2. **State the amendment self-review in the workflow.** Files: `.agents/rpi/WORKFLOW.md`. In "Amending an approved plan", add that each amendment's self-review checks it against the approved body and is recorded in a `#### Self-review` subsection of the dated amendment, pointing to `.agents/skills/rpi-plan/SKILL.md` for the checks (AC-5). **AC-5.**

AC-6 (scope and checks) applies to both work items.

## Acceptance criteria

- AC-1: The Coverage check in `## Self-review` of `.agents/skills/rpi-plan/SKILL.md` requires every distinct requirement stated in a work item to be covered by at least one AC named by that work item, requires the self-review to record the requirement-to-AC mapping per work item, says a requirement with no AC is given one or removed from the work item, and still requires every AC to be covered by a work item.
- AC-2: `## Self-review` of `.agents/skills/rpi-plan/SKILL.md` has a Consistency check that compares every pair of current ACs and each AC against the work items and Goal decisions, requires the record to name each conflict found or state that all pairs were checked with none found together with the number of ACs checked, and states that any conflict fails the check and must be resolved before publishing.
- AC-3: `## Self-review` of `.agents/skills/rpi-plan/SKILL.md` has an Amendment check, applying only after approval, that requires: (a) the approved body outside `## Acceptance criteria` and `## Amendments` to be unchanged since the approval commit, checked with `git diff`; (b) `## Acceptance criteria` to equal the approved set minus retired IDs plus added IDs, with no ID reused; (c) every part of the approved body the amendment overrides to be named in the amendment, and no unchanged work item to name a retired AC; (d) Coverage and Consistency to be run on the plan with its amendments applied.
- AC-4: `.agents/skills/rpi-plan/SKILL.md` states that an amendment's self-review is recorded in a `#### Self-review` subsection inside its dated amendment and that the approved `## Self-review` stays unchanged; "Scope changes" step 4 refers to the Amendment check and that location; and the exit criteria require the coverage mapping and the consistency result to be recorded.
- AC-5: The "Amending an approved plan" subsection of `.agents/rpi/WORKFLOW.md` states that each amendment's self-review checks it against the approved body and is recorded in a `#### Self-review` subsection inside the dated amendment, and references `.agents/skills/rpi-plan/SKILL.md`.
- AC-6: `.agents/rpi/VERSION` is still `0.1.0`; the diff against `main` touches only `.agents/skills/rpi-plan/SKILL.md`, `.agents/rpi/WORKFLOW.md`, and `docs/tasks/20261220-plan-self-review-checks/`; `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` exit 0.

## Risks and out of scope

- **Behavioral rule, not enforced:** `scripts/rpi-check.sh` cannot judge coverage or contradictions in prose; the checks rely on agents following the skill. Checker enforcement is out of scope.
- **Judgment:** what counts as a distinct requirement or a contradiction is judgment; the recorded mapping and conflict list make that judgment reviewable by the human before approval.
- **Cost:** pairwise checks grow quadratically with the AC count; the Size check already pushes large plans toward splits.
- **Out of scope:** version bump, template, README and seed changes, checker or test changes, and rewriting self-reviews of already verified tasks.

## Self-review

This review applies the checks proposed above as well as the current ones.

- **Dependencies:** PASS — WI-2 points to the checks added in WI-1 and comes after it; WI-1 depends on nothing.
- **Non-circular ACs:** PASS — AC-1 to AC-5 are file-review criteria; AC-6 uses file contents, the diff, and script exit codes. None depends on Verify or on the pull request becoming ready.
- **Coverage (per requirement):** PASS.
  - WI-1: per-requirement Coverage with mapping -> AC-1; Consistency check -> AC-2; Amendment check (a)-(d) -> AC-3; recording location, "Scope changes" step 4, exit criteria -> AC-4; only the planned file changes -> AC-6.
  - WI-2: workflow sentence and skill reference -> AC-5; only the planned file changes -> AC-6.
  - Every AC is covered: AC-1 to AC-4 by WI-1, AC-5 by WI-2, AC-6 by both.
- **Consistency:** PASS — all 15 pairs of the 6 ACs checked, and each AC against the work items and Goal decisions; no conflicts. AC-4 and AC-5 state the same recording location; AC-6 limits the diff to exactly the files the work items name and the Goal keeps the template and version unchanged, matching AC-6.
- **Amendment:** not applicable — the plan has not been approved.
- **Size:** 2 work items, 2 distinct repository files, 6 acceptance criteria. PASS — one session.

## Amendments
