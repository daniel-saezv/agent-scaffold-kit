# Project

This repository uses the **Research → Plan → Implement → Verify** (RPI) workflow for work done by people and coding agents. Read `AGENTS.md` and `.agents/rpi/WORKFLOW.md` before starting work.

Each task keeps its state in its own folder under `docs/tasks/`. A task is researched and planned first, implemented only after a person approves the plan, and verified independently before its pull request is marked ready.

Run `sh scripts/check.sh` before finishing any phase or opening a pull request, and add the project's own test, lint, typecheck and build commands to it.
