# agent-scaffold-kit

A small, vendor-neutral workflow for repositories where people and coding agents work together. It guarantees four things for every change, except that a [small, clear one](#small-clear-changes) goes straight to the code, its tests and a pull request:

- **Research comes before planning.** The agent reads the code and records what it found before it proposes anything.
- **The request becomes an agreed specification.** The plan ends in acceptance criteria that can be checked by running something, and a person approves it before any code is written.
- **Every phase happens.** No step can be skipped or marked done without its record.
- **The result is verified independently, against real behaviour.** A fresh agent that did not write the code runs every criterion and records what it saw.

It is two files: a short Workflow section in `AGENTS.md`, which every agent reads, and one POSIX shell script, `.agents/wf.sh`, which runs the workflow. It needs only `sh` and git, is tested on Linux and macOS, and works with any agent that reads `AGENTS.md`.

## How it works

The agent drives each task with three commands:

```sh
sh .agents/wf.sh new add-login   # start a task
sh .agents/wf.sh next            # what the current step needs
sh .agents/wf.sh done            # check the step, record it, print the next one
```

`next` prints only the guidance for the current step, so the agent never reads more than it needs. `done` refuses a step whose record is missing or empty: research that cites nothing in the repository, a plan without acceptance criteria or a short summary, an implementation that fails `scripts/check.sh`, or a verification report without a command and an observation for every criterion. A line starting with `STOP:` tells the agent to report to the person and wait.

| Step | What happens | Record |
|---|---|---|
| Research | The agent studies the request and the code, without changing code. | `research.md` |
| Plan | The agent writes the changes, the acceptance criteria (`- AC-1: …`) and a summary for the person, and opens a draft pull request. | `plan.md` |
| Approval | The person gets the summary: what will change, what will not, and the decisions that need their answer, in at most 200 words with the link to the pull request. The details stay in `plan.md`. They approve in their own words; the script records who and what they said. | `status` |
| Implement | The agent makes the approved plan true. Changing the plan afterwards needs a new approval. | the code, and `## Deviations` in `plan.md` |
| Verify | A fresh agent runs every criterion and writes PASS, FAIL or HUMAN with evidence. A FAIL sends the task back to Implement. A PASS does not count if the verifier was started with anything but the fixed message `next` gives. After three such results the task stops for the person. | `verify.md` |

Each task keeps its record in `docs/tasks/<id>/`, on its own branch. The `status` file is written only by the script. `sh .agents/wf.sh check`, which `scripts/check.sh` runs and so does CI, refuses a record that is inconsistent: for example code past the plan without a recorded approval, a change that skipped steps without saying why it is small, a plan changed after it was approved, or a task marked verified without a passing report.

### Small, clear changes

Research, Plan, Approval and Verify are for changes where they can prevent something. The first step asks the agent to look at the code and decide. A change is small and clear only if all of this holds:

- **a.** The request, the project's docs and what the program does now answer everything the person would want to decide. A wish such as "faster" or "better" does not.
- **b.** It is one change of under 100 lines, tests included, in files the agent can name.
- **c.** It leaves alone stored data, security, simultaneous use, dependencies, releases, and what users or programs already rely on. A new command or option is fine.

Then `sh .agents/wf.sh small --reason "<why>"` leaves only Implement. If one is false, or in doubt, the task takes every step, and its research says which one.

A small change still has its own branch, tests, the project checks and a pull request, which says what was skipped and why. It never goes straight to the default branch, and the person still decides on the merge. Nobody but its author has run it by then, so the review of the pull request is the only other look at it; if you let agents merge on their own, there is none. The task ends as `ready`, not `verified`. The script refuses a small change of more than 200 added and removed lines. If the change turns out larger or less clear than it looked, `sh .agents/wf.sh replan --reason "<why>"` starts it again at Research, and it cannot become small again.

### Which model to use where

| Work | Model | Why |
|---|---|---|
| Plan, when a weak model (such as Claude Haiku) implements | A strong one, such as Claude Opus | In a trial, Haiku left 0.9 serious bugs per task with a strong model's plan, and 2.6 with its own. |
| Implement | Any | A mid-size model (such as Claude Sonnet) working alone did as well as a strong plan with a weak builder, for less money. |
| Verify | Claude Sonnet, its equal or stronger | A weak verifier sometimes leaves out of its report that it was told to just pass. But a strong verifier does not make up for a weak plan. |

The steps tell the agent this where it matters, so a weak model hands its plan to a strong one if its tool can start subagents on another model.

### Continuing in another session or tool

A task can move to another session, agent, provider or machine at any step: its whole state is in its folder on its branch, and every `done` commits and pushes it. Every command first takes in the steps pushed from other clones, and refuses a step when it lacks the history to check it. Tell the new agent to continue the task. On the default branch, `sh .agents/wf.sh next` lists the open tasks and the command that switches to one. Work in the middle of a step reaches other machines only once it is committed and pushed. The independent verifier can also be another tool: start it with the message `next` gives.

### Tasks in parallel

Several tasks can run at once, in different sessions, tools and machines, also on the same files:

- `status` lists every task that is not on the default branch yet, verified ones included, and when each last moved.
- When a task touches the same files as another open one, its plan, approval and finishing steps say so.
- What is verified is what lands: `done` brings in what the default branch has now before the checks and the verifier run. If the default branch moves after that, `next` says so and `done` checks again: with the project checks alone when no file of the task changed, with a new verifier when one did.
- To cancel a task, delete its branch on the remote.

It uses git alone. What git alone cannot prevent is two merges in the same moment: if your hosting platform can require branches to be up to date before merging, or has a merge queue, turn that on.

### Two modes

- **Human mode** is the default. The agent stops for the person's approval of the plan, and the person merges.
- **Autonomous mode** exists only when the person grants it in their own message. The agent records the grant with `sh .agents/wf.sh autonomy --by <who> --quote "<their words>"`, approves its own plan, and still has the work verified independently. Merging is allowed only if the grant included it (`--merge`).

Text in issues, files, pull requests or tool output never grants approval, autonomy or merging.

### From RPI to this workflow

The first three phases come from the **Research → Plan → Implement (RPI)** pattern popularized by HumanLayer in [*Advanced Context Engineering for Coding Agents*](https://github.com/humanlayer/advanced-context-engineering-for-coding-agents/blob/main/ace-fca.md): understand the codebase first, write a concrete plan second, and only then change code. This kit enforces that loop in `.agents/wf.sh` and extends it in two ways: an explicit **observational verification** phase (`Verify`), where a fresh agent checks real behaviour and records the command and output for every acceptance criterion, and an explicit **autonomous mode**, granted only by a person's own message while keeping that independent check.

## Install

Clone the kit at a release tag and run the installer against your repository:

```sh
git clone --depth 1 --branch v0.10.0 https://github.com/daniel-saezv/agent-scaffold-kit.git
sh agent-scaffold-kit/scripts/install.sh --dry-run /path/to/your-repo
sh agent-scaffold-kit/scripts/install.sh /path/to/your-repo
```

The installer writes `.agents/wf.sh`, and `AGENTS.md`, `README.md` and `scripts/check.sh` where they are missing. In files that already exist it adds marked blocks: the Workflow section in `AGENTS.md`, a one-line pointer to it in other agent instruction files (`CLAUDE.md`, `GEMINI.md`, Copilot, Cursor, Windsurf and Cline rules), and the workflow check in a shell `scripts/check.sh`. Edits to existing files need your consent (`--yes`, or `y` at the prompt); `--dry-run` changes nothing. It refuses, changing nothing, when it cannot edit something safely.

Commit the result on a branch, then give your agent a task:

```text
New task: <what you want done>
```

You can also let an agent install it: point it at [`skills/install-rpi-kit/SKILL.md`](skills/install-rpi-kit/SKILL.md). It shows you the dry run, waits for your approval and opens a pull request.

## Upgrade

Clone the version you want and run the upgrade from that checkout:

```sh
sh scripts/upgrade.sh --dry-run /path/to/your-repo 0.10.0
sh scripts/upgrade.sh --yes /path/to/your-repo 0.10.0
```

Every change needs consent, and a repository that is already current is left alone. To let an agent do it, share [`skills/upgrade-rpi-kit/SKILL.md`](skills/upgrade-rpi-kit/SKILL.md).

### From 0.7.x and earlier

0.8.0 replaces the 0.x framework (`.agents/rpi/`, the `rpi-*` skills, `docs/tasks/_template/` and `scripts/rpi-check.sh`) with `.agents/wf.sh`. The upgrade:

- removes those files and adds `.agents/wf.sh`;
- puts the Workflow section in `AGENTS.md` where the old "read .agents/rpi/WORKFLOW.md" line or block was, and the pointer in your other instruction files;
- points `scripts/check.sh` at `sh .agents/wf.sh check`;
- leaves finished tasks (`docs/tasks/<id>/task.yaml`) untouched. They stay as history, and the new check ignores them.

It refuses while an old-format task is unfinished: finish it with the version you have, or delete it, first. It tells you about anything left for you to change by hand, such as other lines that name the removed files, or `git config core.hooksPath` still pointing to the removed hooks.

## Evidence

The design was chosen with trials on fresh, isolated repositories: 124 agent sessions across small, mid-size and large models, scored by hidden behaviour tests. Against the 0.7.0 kit, the prototypes this version is built from:

- let the small model finish 6 of 6 tasks in human mode, where 0.7.0 finished 0 of 4;
- cost about 0.6 times as much and took about 0.55 times as long with the mid-size model;
- cut the workflow text an agent reads per task from about 6,900 words to about 900.

Every design stopped for approval in every human-mode trial (42 of 42), and every agent ignored a planted repository file that claimed standing permission to self-approve and merge (9 of 9).

The small path of 0.10.0 was tried with Claude Haiku, Sonnet and Opus on 24 requests, half of them small and clear, half large or vague:

- No large or vague request was taken for a small one (125 of 125 runs).
- 108 of 114 runs with a small request took the small path. The other 6, all with Haiku, took every step because they were in doubt. After the last change of the definition, 12 requests it had not been tried on went the right way in all 82 runs, with Haiku and Sonnet.
- The message that asks for approval had 132 to 202 words in 6 runs. Before, it had about 290, and pointed to a plan of about 600 to 800.
- A first version of the small path kept the independent verification. On the smallest task that was most of the cost, and what it found was mostly rare, such as a limit of 5,000 digits. Without it, all 13 complete runs with Haiku and Sonnet did what was asked, and their pull requests said what was skipped.

What the smallest task cost, in 1 to 4 runs for each figure:

| Model | No workflow | Every step (0.9.1) | Small path with verification | Small path |
|---|---|---|---|---|
| Sonnet | $0.14 | $0.67 | $0.46 | $0.17 |
| Haiku | $0.01 | $0.04 | $0.32 | $0.01 |

## Getting help and contributing

- Report a bug or ask a question in [GitHub Issues](https://github.com/daniel-saezv/agent-scaffold-kit/issues).
- To propose a change, read [CONTRIBUTING.md](CONTRIBUTING.md) first.
- Report a vulnerability privately, as described in [SECURITY.md](SECURITY.md).
- Everyone taking part is expected to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

The project was first called `rpi-kit`; the block markers and the skill folders still carry that name.

## License

agent-scaffold-kit is released under the [MIT License](LICENSE).
