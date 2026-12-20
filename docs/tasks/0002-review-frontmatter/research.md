---
status: done
task: 0002-review-frontmatter
phase: research
tool: copilot-coding-agent
model: unspecified
updated: 2026-12-20
---

# Research: review follow-up

## Question

What minimal changes address the three authorized review threads: quote the implementation skill description, parse quoted/commented YAML scalar values in the checker, and document the plan phase after research?

## Findings

- `.agents/skills/rpi-implement/SKILL.md:3` has an unquoted `description` containing `status: approved`; quoting the full description will make the colon-containing text a valid YAML string.
- `scripts/check.sh:39-56` extracts the raw text after a frontmatter key and compares it as-is. `scripts/check.sh:76-83` compares that text directly against the allowed status values, and `scripts/check.sh:89-...` uses the same helper for skill names, so quoted values and trailing YAML comments are not normalized before comparison.
- `README.md:11-15` prompts only for the research phase, then tells the reader to review and approve `plan.md`; it does not direct the reader to generate the plan after research.
- `AGENTS.md:33-39` requires an approved plan before implementation, and `.agents/skills/rpi-plan/SKILL.md` specifies a draft plan followed by waiting for human approval. The repository currently has only task `0001-bootstrap`, whose plan is done, so this follow-up needs a new sequential task and a separate approval-gated plan.
- Baseline `sh scripts/check.sh` passes. The available implementation tools include POSIX `sh` and `awk`; no YAML parser dependency is present.

## Open questions

- The repository requires a human to set the new plan to `status: approved` before implementation. This non-interactive session will leave the plan in draft and stop before editing source files.
