# AGENTS.md

Before doing anything else, read .agents/rpi/WORKFLOW.md. Do not edit files or run git commands until you have read it.

## Project notes

Replace this section with project-specific architecture, conventions, and commands.

## Verification

Run `sh scripts/check.sh` before finishing any phase or opening a pull request. Add project-specific test, lint, typecheck, and build commands in the project-checks section of `scripts/check.sh`.

## Ownership

`AGENTS.md` and `scripts/check.sh` are project-owned and are not overwritten during framework upgrades. The workflow definition lives in `.agents/rpi/WORKFLOW.md`.
