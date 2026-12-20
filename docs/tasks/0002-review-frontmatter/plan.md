---
status: approved
task: 0002-review-frontmatter
phase: plan
tool: copilot-coding-agent
model: unspecified
updated: 2026-12-20
---

# Plan: review follow-up

## Goal

Address only the three review requests: make the implementation skill description valid YAML, normalize quoted/commented frontmatter scalar values in the checker, and instruct users to run the plan phase after research and before approval.

## Files

- `.agents/skills/rpi-implement/SKILL.md`: quote the full `description` value.
- `scripts/check.sh`: parse quoted frontmatter scalar values and remove YAML comments before comparing values, retaining POSIX `sh`/`awk` compatibility.
- `README.md`: explicitly direct users to run the plan phase after research and review the generated `plan.md` before approving it.

## Acceptance criteria

- The implementation skill's full description is enclosed in quotes, and `sh scripts/check.sh` and `dash scripts/check.sh` both pass.
- The checker accepts `status: "draft"`, `status: 'draft'`, and `status: draft # awaiting review`; it also accepts a quoted skill name that matches its containing directory.
- The checker still rejects unsupported status values and skill names that do not match their directory.
- The README explicitly places running the plan phase between research and reviewing/approving `plan.md`.
- No other files or behavior are changed beyond these three review requests.

## Risks

- Frontmatter parsing is implemented with POSIX `awk`, so handling quote delimiters and comment markers must avoid shell-specific behavior and preserve literal `#` characters inside quoted scalars.
- The existing checker has no dedicated automated test suite for parser edge cases; validate the requested positive and negative cases using temporary fixture copies, without retaining fixtures in the repository.

## Out of scope

- Changes to the RPI workflow, task artifacts outside this follow-up, dependencies, and unrelated checker behavior.
