---
name: "rpi-research"
description: "Run the read-only research phase of the RPI workflow and record findings in docs/tasks/<NNNN-slug>/research.md. Use when starting a task or investigating existing code, docs, and open questions before planning."
---

# RPI Research

## Inputs

- Task goal or question for `<NNNN-slug>`.
- `AGENTS.md` and existing repository files and documentation.

## Steps

1. Explore the repository read-only; do not edit source code or configuration.
2. Answer the task question and gather concrete evidence using file paths and line references where helpful.
3. Write findings to `docs/tasks/<NNNN-slug>/research.md` with the required six-key frontmatter, starting at `status: draft`.
4. List open questions, unknowns, and assumptions that must be resolved before implementation.
5. Set `status: done` in `research.md` and run `sh scripts/check.sh`.

## Output

- `docs/tasks/<NNNN-slug>/research.md` containing valid frontmatter (`status`, `task`, `phase: research`, `tool`, `model`, `updated`) and populated `Question`, `Findings`, and `Open questions` sections.

## Exit criteria

- Every factual finding cites relevant file paths.
- Open questions are explicitly listed.
- No code files were modified.
- `research.md` has `status: done` and `sh scripts/check.sh` exits 0.
