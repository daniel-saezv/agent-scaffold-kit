# Request: 20261225-build-check-fix

## Request

The person first asked for an experiment, in these words:

> Goal: find the best independent check for code written by agents: not biased by the plan, and trying to break the change. Prove it by measurement before changing agent-scaffold-kit.

> If E is as good as F or better, say so plainly, even if it means the kit should shrink.

(E: no workflow, only build, a check by a fresh agent and a fix. F: the full workflow of 0.10.0.)

The report recommended, as corrected after the person wrote "But the kit needs to be agnostic to any providee or model what you mean":

> Shrink the kit to three steps: build from the request; let a fresh agent that sees only the request and the code try to break it; let the builder fix what it finds.
>
> The kit names no provider or model. One line covers the choice: "Run the check on the strongest model you have. If you have only one, use that one, in a fresh session."
>
> - Drop the mandatory research, plan and criteria check for every change.
> - Keep the approval step for vague requests only.
> - Every reported bug must come with a script that shows it, as in this lab.
> - Remove the Claude model names that the kit has today: the `Models:` line in `AGENTS.md` and `seeds/AGENTS.md`, two guides in `.agents/wf.sh` and the model table in `README.md`.

The person was then asked: "Do you approve me starting the change in agent-scaffold-kit: shrink it to build, blind check and fix, keep plan approval for vague requests only, and remove all model names?"

They answered: "Yes"

## Decided

- The small path stays: a small, clear change skips the check, as before.
- Tasks that an older version left unfinished go on with Build; finished ones stay valid as they are.
- `replan` and `reverify` become one command, `reopen`. `approve --auto` is gone: without a plan there is nothing to approve in autonomous mode.
- After a fix the checker's scripts and the project checks run again, but no second checker starts by itself. It was not measured, and the person can ask for one with `reopen`.

After the change was built, the person also wrote: "Try it with the less capable models"
