# Plan: Automatic isolated independent verification

## Goal

Update the vendor-neutral RPI workflow so every Implement handoff automatically starts Verify in a fresh context when the agent platform supports subagents. Keep the verifier independent from implementation context and claims, never let Implement reinterpret a verifier result, route defects through bounded repair cycles, and provide an exact new-session prompt when subagents are unavailable. Release the framework changes as 0.4.0 on `task/20261221-automatic-independent-verification` with a draft pull request to `main`.

## Overlapping work

none. The open pull-request query found no results, and the only remote branches are `main` and this task branch. Existing task folders on the base branch are verified; the completed independent Plan review task concerns pre-approval review, not post-Implement Verify.

## Work items

1. Define automatic isolated verification, the no-subagent handoff, the verifier's independence and authority, and bounded Implement/Verify defect loops in the workflow and Implement/Verify skills. Set the limit to at most two automatic defect-repair cycles (three Verify attempts total); at the limit, stop and defer the next decision to the human. Require any new check or guard introduced by a task to be exercised on that task's branch during Verify. Files: `.agents/rpi/WORKFLOW.md`, `.agents/skills/rpi-implement/SKILL.md`, `.agents/skills/rpi-verify/SKILL.md`. **AC-1, AC-2, AC-3, AC-4.**
2. Set the release version to 0.4.0 and synchronize the installer skill pin and README upgrade example. Files: `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md`. **AC-5.**

## Acceptance criteria

- AC-1: The shared workflow and Implement skill require Verify to start automatically in a fresh context after Implement when subagent launch is supported, and otherwise stop with an exact prompt for a human to launch Verify in a new session.
- AC-2: The workflow and skills define the automatic failure loop, distinguish implementation defects from plan changes and blockers, cap retries at two defect-repair cycles (three Verify attempts total), and require a human decision at the cap; only a passing Verify can mark the pull request ready.
- AC-3: The Verify instructions require evidence from the task branch itself, exclude implementer claims as evidence, and prohibit Implement from changing or reinterpreting a verifier result.
- AC-4: The Verify instructions require every new check or guard introduced by a task to be exercised on that same task branch.
- AC-5: `.agents/rpi/VERSION`, the installer skill's `Pinned version:`, and the README upgrade command example all specify `0.4.0`, and all four framework-development commands in `docs/DEVELOPMENT.md` pass.

## Risks and out of scope

- The retry cap is a policy choice: two automatic repair cycles allow a fresh verification after each repair and one final verification while ensuring repeated failures return to human judgment.
- The workflow is vendor-neutral and cannot guarantee identical subagent capabilities or context-isolation mechanics on every platform; platforms without launch support use the prescribed human handoff.
- No platform-specific automation, general PR review, schema change, or change to the independent Plan review feature is in scope.

## Self-review

- Dependencies: WI-1 and WI-2 are independent; neither depends on a later work item.
- Non-circular ACs: all five criteria check documented requirements or repository checks and do not depend on their own result, the Verify phase running, or PR readiness.
- Coverage: WI-1 automatic fresh-context launch and manual fallback -> AC-1; failure routing, retry cap, and ready-state authority -> AC-2; evidence independence and no implementer reinterpretation -> AC-3; exercising new checks and guards on the task -> AC-4. WI-2 version, pin, and README example -> AC-5.
- Consistency: all 10 pairs of the 5 acceptance criteria were checked against one another and the work items; no conflicts were found.
- Size: 2 work items, 6 distinct repository files, 5 acceptance criteria. The changes fit in one implementation session.
- Amendment: not applicable; this plan has not been approved.

## Amendments
