# Plan: Add brief RPI origin and evolution context to README

## Changes

- `README.md`: add a short `### From RPI to this workflow` subsection immediately after `### Two modes` (before `## Install`), keeping it to one brief paragraph (two sentences, ~95 words) that matches the tone and English language of `README.md`:

```markdown
### From RPI to this workflow

The first three phases come from the **Research → Plan → Implement (RPI)** pattern popularized by HumanLayer in [*Advanced Context Engineering for Coding Agents*](https://github.com/humanlayer/advanced-context-engineering-for-coding-agents/blob/main/ace-fca.md): understand the codebase first, write a concrete plan second, and only then change code. This kit enforces that loop in `.agents/wf.sh` and extends it in two ways: an explicit **observational verification** phase (`Verify`), where a fresh agent checks real behaviour and records the command and output for every acceptance criterion, and an explicit **autonomous mode**, granted only by a person's own message while keeping that independent check.
```

No other files are modified (`.agents/wf.sh`, `seeds/`, and `AGENTS.md` stay untouched, so no `WF_VERSION` bump is required).

## Acceptance criteria

- AC-1: Reading `README.md` shows a brief `### From RPI to this workflow` subsection after `### Two modes` and before `## Install`, with a link to `https://github.com/humanlayer/advanced-context-engineering-for-coding-agents/blob/main/ace-fca.md`.
- AC-2: The new subsection explicitly mentions the origin of RPI (`Research → Plan → Implement`), the explicit observational verification phase (`Verify`), and the explicit autonomous mode, in no more than 120 words.
- AC-3: Running `git diff --name-only origin/main...HEAD` (excluding `docs/tasks/20261222-readme-rpi-context/`) lists only `README.md`.
- AC-4: Running `sh scripts/check.sh` exits 0 and prints `OK`.
