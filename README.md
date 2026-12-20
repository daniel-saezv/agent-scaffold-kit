# rpi-kit

A minimal, vendor-neutral template for the RPI workflow (**Research → Plan → Implement**).

## Create a project

Click **Use this template** on GitHub, or clone this repository and remove `.git` before initializing your own history.

## Start a task

Copy `docs/tasks/_template/` to `docs/tasks/NNNN-slug/` using the next 4-digit number, then prompt any agent:

> Read AGENTS.md and run the research phase for task NNNN-slug.

After research, run the plan phase. Review the resulting `plan.md` and set `status: approved` before running the implement phase.

## Verify

Run `sh scripts/check.sh`. Add project-specific test and lint commands under the `Project checks` section.
