# Project

Work in this repository, by people and coding agents, follows a Research → Plan → Approval → Implement → Verify workflow driven by `sh .agents/wf.sh`. The rules agents follow are in the Workflow section of `AGENTS.md`.

Each task keeps its record in its own folder under `docs/tasks/`. A task is researched and planned first, implemented only after a person approves the plan (or grants autonomy), and verified by a fresh agent against real behaviour before its pull request is marked ready. A small, clear change skips the research, the plan and the approval, but not the verification or the pull request.

Run `sh scripts/check.sh` before opening a pull request, and add the project's own test, lint, typecheck and build commands to it.
