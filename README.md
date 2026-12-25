# agent-scaffold-kit

A small, vendor-neutral workflow for repositories where people and coding agents work together. It guarantees four things for every change:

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

`next` prints only the guidance for the current step, so the agent never reads more than it needs. `done` refuses a step whose record is missing or empty: research that cites nothing in the repository, a plan without acceptance criteria, an implementation that fails `scripts/check.sh`, or a verification report without a command and an observation for every criterion. A line starting with `STOP:` tells the agent to report to the person and wait.

| Step | What happens | Record |
|---|---|---|
| Research | The agent studies the request and the code, without changing code. | `research.md` |
| Plan | The agent writes the changes and the acceptance criteria (`- AC-1: …`), and opens a draft pull request. | `plan.md` |
| Approval | The person approves the plan in their own words; the script records who and what they said. | `status` |
| Implement | The agent makes the approved plan true. Changing the plan afterwards needs a new approval. | the code, and `## Deviations` in `plan.md` |
| Verify | A fresh agent runs every criterion and writes PASS, FAIL or HUMAN with evidence. A FAIL sends the task back to Implement. A PASS does not count if the verifier was started with anything but the fixed message `next` gives. After three such results the task stops for the person. | `verify.md` |

Each task keeps its record in `docs/tasks/<id>/`, on its own branch. The `status` file is written only by the script. `sh .agents/wf.sh check`, which `scripts/check.sh` runs and so does CI, refuses a record that is inconsistent: for example code past the plan without a recorded approval, a plan changed after it was approved, or a task marked verified without a passing report.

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
git clone --depth 1 --branch v0.9.2 https://github.com/daniel-saezv/agent-scaffold-kit.git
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
sh scripts/upgrade.sh --dry-run /path/to/your-repo 0.9.2
sh scripts/upgrade.sh --yes /path/to/your-repo 0.9.2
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

## Getting help and contributing

- Report a bug or ask a question in [GitHub Issues](https://github.com/daniel-saezv/agent-scaffold-kit/issues).
- To propose a change, read [CONTRIBUTING.md](CONTRIBUTING.md) first.
- Report a vulnerability privately, as described in [SECURITY.md](SECURITY.md).
- Everyone taking part is expected to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

The project was first called `rpi-kit`; the block markers and the skill folders still carry that name.

## License

agent-scaffold-kit is released under the [MIT License](LICENSE).
