# Research: Add brief RPI origin and evolution context to README

## Request

> Nueva tarea, añadir un poco de contexto breve en el readme sobre de donde viene RPI y como lo hemos evolucionado en este proyecto, con la fase explicita de review observacional y el modo autonomo. Tiene que ser muy breve pero para que se entienda de donde viene la parte de RPI y como encaja y la evoluciona el framework.

## Open tasks

`sh .agents/wf.sh status` shows three other open tasks (`20261221-check-stale-verify`, `20261221-deviations-leading-blank`, `20261221-deviations-blank-line`). None is for this request.

## Findings

- `README.md` (120 lines, written in English) introduces the kit, explains the five-step workflow (`Research → Plan → Approval → Implement → Verify`), documents parallel tasks and `### Two modes`, Install, Upgrade, Evidence, and contributing links.
- `README.md:115` mentions the original project name (`The project was first called rpi-kit; the block markers and the skill folders still carry that name.`), and `README.md:89` mentions `.agents/rpi/` and `rpi-*` skills from 0.7.x. Nowhere does `README.md` explain what RPI stands for, where it comes from, or how this kit evolves it.
- `README.md:24-30` already describes the five steps, including `Verify` (fresh agent runs every criterion and writes PASS, FAIL or HUMAN with evidence).
- `README.md:49-54` already describes `### Two modes` (Human mode default; Autonomous mode only when granted by the person in their own message, recorded via `wf.sh autonomy`, still independently verified, merging only with `--merge`).
- `scripts/release-check.sh` only requires a `WF_VERSION` bump when `.agents/wf.sh` or `seeds/` changes. Changing `README.md` alone does not require a version bump.
- `scripts/check.sh` checks that `AGENTS.md`'s Workflow block matches `seeds/AGENTS.md` and runs `wf.sh check`, `test-wf.sh`, `test-install.sh`, `test-release-check.sh`, and `release-check.sh`. None of them depend on `README.md` prose (aside from version examples during releases, noted in `CONTRIBUTING.md:50`).

## Who depends on the current behaviour

- Readers of the repository landing page on GitHub (people evaluating or installing `agent-scaffold-kit`).
- No scripts or agents parse the prose of `README.md` outside the version strings checked on release.

## Constraints and baseline

- `README.md` is 120 lines / 8,661 bytes, in English, with concise, matter-of-fact prose.
- The user explicitly asked for the addition to be **very brief** ("muy breve").
- Must not alter `.agents/wf.sh`, `seeds/`, or `AGENTS.md`.
- Must stay accurate to the repository's actual behaviour: the explicit observational verification phase is `Verify` (independent fresh agent checking real behaviour with command and observation for every acceptance criterion), and autonomous mode is the opt-in grant recorded via `wf.sh autonomy` (with merging only under `--merge`).

## Earlier decisions

- `README.md:115` retains the note that the project was first called `rpi-kit`.
- `CONTRIBUTING.md:29-34` emphasizes keeping text small and clear.

## Outside sources

- HumanLayer, *Advanced Context Engineering for Coding Agents* (`ace-fca.md`): https://github.com/humanlayer/advanced-context-engineering-for-coding-agents/blob/main/ace-fca.md — popularizes the **Research → Plan → Implement (RPI)** workflow for coding agents (separating understanding the codebase, planning the change, and executing it, with compacted/fresh contexts between phases).

## Options

1. **Short subsection `### Why RPI, and how this extends it` under `## How it works` (or right after `### Two modes`, or right before `## Install`).**
   - Pros: Gives clear visibility near the workflow table and modes, keeps the opening pitch focused, easy to scan and link to.
   - Cons: Adds a small heading under `## How it works`.
2. **Short paragraph (2–3 sentences) at the top of `README.md` or right after the `## How it works` intro.**
   - Pros: Zero extra headings, ultra-compact.
   - Cons: Slightly less discoverable if someone skims headings for "RPI".
3. **Standalone `## Background` or `## Origin` section near the bottom (before `## Getting help and contributing`).**
   - Pros: Doesn't interrupt the operational flow (`How it works` → `Install` → `Upgrade`).
   - Cons: Further away from the workflow table and `### Two modes` that it contextualizes.

Option 1 (a concise 3–4 line subsection `## Why RPI` or `### Where RPI fits` right after `### Two modes` or right after the intro table) is the clearest and shortest match for "que se entienda de donde viene la parte de RPI y como encaja y la evoluciona el framework". Specifically, placing a short 3–4 line paragraph under a compact `### From RPI to this workflow` heading immediately after `### Two modes` (before `## Install`) ties together the table above it and the two modes right above it, without cluttering the intro or burying the context at the bottom.

## Questions only the person can answer

None blocking the plan. Language is English to match the rest of `README.md`; the person can ask for changes during plan approval if they prefer a different placement or wording.
