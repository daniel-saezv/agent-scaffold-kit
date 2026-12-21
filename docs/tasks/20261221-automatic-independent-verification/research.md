# Research: Automatic isolated independent verification

## Question

How should rpi-kit automatically run independent verification after Implement, preserve isolation from implementation context and claims, retry implementation defects within a bounded limit, and provide a safe manual handoff on platforms that cannot start a subagent?

## Findings

- The current lifecycle makes Implement and Verify separate phases: Implement remains active until Verify can publish a report; Verify independently checks the task and only a passing Verify can make the pull request ready (`.agents/rpi/WORKFLOW.md:62-65`). The Implement skill closes out by pushing and reporting that the task is ready for Verify, rather than launching a verifier (`.agents/skills/rpi-implement/SKILL.md:8-9`).
- Verify already has independence safeguards, but they are preferences rather than a platform-aware execution contract: it prefers a session that did not implement the task and ideally another tool or model provider; it excludes implementation logs, commit messages, and PR claims as evidence (`.agents/skills/rpi-verify/SKILL.md:13-17`). The workflow defines how a failed verification routes back to Implement or Plan, but neither the workflow nor the Verify skill describes automatic startup after Implement or an attempt limit (`.agents/rpi/WORKFLOW.md:63-65`; `.agents/skills/rpi-verify/SKILL.md:46`).
- The repository's framework is designed to be vendor-neutral and file-based (`README.md:3-5`). The workflow and the four RPI skills are framework-owned and exported (`.agents/rpi/WORKFLOW.md:144-152`; `.agents/rpi/export-paths.txt:1-10`), so the likely behavior belongs in those shared instructions rather than platform-specific automation. Issue #24 also explicitly identifies this as a dedicated workflow task.
- Independent Plan review is already implemented as optional reviewer attribution in schema 2 (`.agents/rpi/WORKFLOW.md:45-51`), and its completed task records that the feature concerns review before approval (`docs/tasks/20261220-independent-plan-review/plan.md:13,20`). Issue #24 concerns isolated verification after Implement, so it extends a different lifecycle point.
- The repository currently reports version `0.3.3` (`.agents/rpi/VERSION:1`). The release procedure requires a dedicated workflow task for a version change, matching the installer skill's pinned version and README upgrade example, and passing release checks before merge (`docs/DEVELOPMENT.md:82-90`). Issue #24 requests the 0.4.0 release, so planning should account for those version-coupled files and checks.

## Overlapping work

none. The open-PR query returned no results; the remote has only `main`; and every existing task folder on the base branch is `verified`. The completed independent Plan review task is related context but is not open work.

## Open questions

- What is the maximum number of automatic Implement→Verify defect-repair attempts before pausing for a human decision?
- Should each verification attempt require a newly created execution context, or is a separate session sufficient when the platform cannot guarantee a stronger isolation boundary?
- For platforms without subagent launch capability, should the handoff prompt require the human to start a new session from the task branch and include only the plan and task instructions, or should it also specify particular evidence files or commands?
