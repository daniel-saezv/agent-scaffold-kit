# Project

Work in this repository, by people and coding agents, follows a small workflow driven by `sh .agents/wf.sh`: build what was asked, let a fresh agent try to break it, fix what that agent finds. The rules agents follow are in the Workflow section of `AGENTS.md`.

Each task keeps its record in its own folder under `docs/tasks/`. When a request leaves open something the person would want to decide, the agent asks before it builds. A small, clear change needs no check by another agent. Every change has tests and lands through a pull request.

Run `sh scripts/check.sh` before opening a pull request, and add the project's own test, lint, typecheck and build commands to it.
