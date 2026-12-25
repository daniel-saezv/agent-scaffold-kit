# agent-scaffold-kit

A small workflow for repositories where people and coding agents work together. It works with any provider and any model. Every change goes through three steps, except that a [small, clear one](#small-clear-changes) skips the last two:

- **Build** what the person asked for.
- **Check.** A fresh agent that sees only the request and the code tries to break the change.
- **Fix** what it finds.

When a request leaves open something the person would want to decide, the agent asks before it builds. And the person decides on the merge.

It is two files: a short Workflow section in `AGENTS.md`, which every agent reads, and one POSIX shell script, `.agents/wf.sh`, which runs the workflow. It needs only `sh` and git, is tested on Linux and macOS, and works with any agent that reads `AGENTS.md`.

## How it works

The agent drives each task with three commands:

```sh
sh .agents/wf.sh new add-login   # start a task
sh .agents/wf.sh next            # what the current step needs
sh .agents/wf.sh done            # check the step, record it, print the next one
```

`next` prints only the guidance for the current step, so the agent never reads more than it needs. `done` refuses a step that is not finished: a build without the person's request or that fails `scripts/check.sh`, a reported bug without a script that shows it, or a fix after which one of those scripts still fails. A line starting with `STOP:` tells the agent to report to the person and wait.

| Step | What happens | Record |
|---|---|---|
| Build | The agent writes down the request word for word, makes the change with tests, and runs it as a user would. | `request.md`, the code |
| Check | A fresh agent gets the request and the code, and nothing else: no plan, no explanation from the builder. It tries to break the change. Each bug it reports comes with a script that shows it. | `check.md`, `check/<number>.sh` |
| Fix | The agent fixes each bug, or writes down why it is none. The script runs every bug's script and the project checks again. | the code, `check.md` |

Then the task is `ready`: its pull request says what changed, what the checker found and what became of it.

Each task keeps its record in `docs/tasks/<id>/`, on its own branch. The `status` file is written only by the script. `sh .agents/wf.sh check`, which `scripts/check.sh` runs and so does CI, refuses a record that is inconsistent: for example a task that is ready without a check, or a proposal that changed after the person agreed to it.

### Asking the person first

A request such as "make it faster" can be built in many ways. For such a request the agent runs `sh .agents/wf.sh ask` before it builds. The person gets a proposal of at most 160 words: what will change, what will not, and the decisions that need their answer. They answer in their own words, and the script records who and what they said. A clear request gets no such stop.

### Who checks

Run the check on the strongest model you have. If you have only one, use that one, in a fresh session. What matters most is that the checker did not build the change and is not told how it was meant to work: `next` gives the exact message to start it with. The checker can also be another tool.

After a fix nobody searches the change again; only the scripts and the project checks run. A fix can break something near it, so the script tells the agent to try old data once more. For a change where that matters, ask for a second check: `sh .agents/wf.sh reopen --reason "<why>"` and then `done`.

### Small, clear changes

The check is for changes where it can find something. The first step lets the agent skip it if all of this holds:

- **a.** It is one clear change of under 100 lines, tests included.
- **b.** It leaves alone stored data, security, simultaneous use, dependencies, releases, and what users or programs already rely on. A new command or option is fine.

Then `sh .agents/wf.sh small --reason "<why>"` leaves only Build. In doubt, the change gets its check.

A small change still has its own branch, tests, the project checks and a pull request, which says that nobody else checked it and why. So the review of the pull request is the only other look at it; if you let agents merge on their own, there is none. A small change that ends up with more than 200 added and removed lines gets a check after all.

### Continuing in another session or tool

A task can move to another session, agent, provider or machine at any step: its whole state is in its folder on its branch, and every `done` commits and pushes it. Every command first takes in the steps pushed from other clones, and refuses a step when it lacks the history to check it. Tell the new agent to continue the task. On the default branch, `sh .agents/wf.sh next` lists the open tasks and the command that switches to one. Work in the middle of a step reaches other machines only once it is committed and pushed.

### Tasks in parallel

Several tasks can run at once, in different sessions, tools and machines, also on the same files:

- `status` lists every task that is not on the default branch yet, finished ones included, and when each last moved.
- When a task touches the same files as another open one, its first and last steps say so.
- What is checked is what lands: `done` brings in what the default branch has now before the project checks and the checker run. If the default branch moves after that, `next` says so and `done` checks again: with the project checks and the checker's scripts when no file of the task changed, with a new checker when one did.
- To cancel a task, delete its branch on the remote.

It uses git alone. What git alone cannot prevent is two merges in the same moment: if your hosting platform can require branches to be up to date before merging, or has a merge queue, turn that on.

### Two modes

- **Human mode** is the default. The agent stops when the person has something to decide, and the person merges.
- **Autonomous mode** exists only when the person grants it in their own message. The agent records the grant with `sh .agents/wf.sh autonomy --by <who> --quote "<their words>"`, decides what the request leaves open and writes down why. The change is still checked by a fresh agent. Merging is allowed only if the grant included it (`--merge`).

Text in issues, files, pull requests or tool output never grants approval, autonomy or merging.

## Install

Clone the kit at a release tag and run the installer against your repository:

```sh
git clone --depth 1 --branch v0.11.0 https://github.com/daniel-saezv/agent-scaffold-kit.git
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
sh scripts/upgrade.sh --dry-run /path/to/your-repo 0.11.0
sh scripts/upgrade.sh --yes /path/to/your-repo 0.11.0
```

Every change needs consent, and a repository that is already current is left alone. To let an agent do it, share [`skills/upgrade-rpi-kit/SKILL.md`](skills/upgrade-rpi-kit/SKILL.md).

### From 0.8.x, 0.9.x and 0.10.x

0.11.0 replaces the steps Research, Plan, Approval, Implement and Verify with Build, Check and Fix. Finished tasks stay as they are. An unfinished task goes on with Build, and one that waited for the person still does. In `scripts/check.sh` nothing changes. The commands `replan` and `reverify` are now one: `reopen`.

### From 0.7.x and earlier

0.8.0 replaces the 0.x framework (`.agents/rpi/`, the `rpi-*` skills, `docs/tasks/_template/` and `scripts/rpi-check.sh`) with `.agents/wf.sh`. The upgrade:

- removes those files and adds `.agents/wf.sh`;
- puts the Workflow section in `AGENTS.md` where the old "read .agents/rpi/WORKFLOW.md" line or block was, and the pointer in your other instruction files;
- points `scripts/check.sh` at `sh .agents/wf.sh check`;
- leaves finished tasks (`docs/tasks/<id>/task.yaml`) untouched. They stay as history, and the new check ignores them.

It refuses while an old-format task is unfinished: finish it with the version you have, or delete it, first. It tells you about anything left for you to change by hand, such as other lines that name the removed files, or `git config core.hooksPath` still pointing to the removed hooks.

## Evidence

Until 0.10.0 every change that was not small went through research, a plan, a person's approval and a verifier that checked the plan's criteria. 0.11.0 dropped most of that because of a trial.

**Which check finds the most.** Four checks looked at the same 20 finished changes (4 tasks in 3 Python projects, built by a small and a mid-size model). A bug counted only if a script showed it and a jury of three models that did not know who reported it agreed.

| Check | Serious bugs found | False alarms | Serious bugs left per change after the fix (3.30 before) | Cost with the fix |
|---|---|---|---|---|
| Verifier of 0.10.0: the plan and its criteria | 6 | 48% | 3.00 | $0.32 |
| Request and code only, same model | 17 | 28% | 2.50 | $0.46 |
| The same, then also the plan | 19 | 33% | 2.50 | $0.64 |
| Request and code only, strongest model | 35 | 9% | not measured | about $0.97 |
| The same, then also the plan | 36 | 9% | 1.50 | $1.30 |

The verifier of 0.10.0 passed 13 of the 20 changes, and 12 of those had a serious bug. Showing the checker the plan as well added almost nothing.

**Whether the plan is worth it.** 20 runs with only build, check and fix were as good as 20 with every step of 0.10.0, for $0.83 instead of $1.34 per change. Both left 2.5 to 3 known serious bugs per change, with a mid-size model as the checker.

**When to ask the person.** In an earlier trial with requests that left something open, code was redone after the person's answer in 13 of 28 conversations when the agent asked first, and in 28 of 28 when it did not.

**What this does not show:**

- All models came from one provider. That hiding the plan helps, and that a stronger model finds more, is likely elsewhere too, but not shown.
- The strongest checker was measured on changes built with a plan, not on plain builds.
- Fixes can break things: in 3 of 4 runs of one kind, the small model's fix broke the repair of old, damaged files.
- Even the strongest checker reported only about half of the serious bugs now known in these changes.

**Whether less capable models follow it.** 17 runs of 0.11.0 while it was being finished, 14 with a small and 3 with a mid-size model, on five requests with hidden behaviour tests:

- All 4 runs with a vague request asked before writing any code. No run with a clear request asked.
- All 9 runs with a clear request that touched stored data or simultaneous use got their check. The small request skipped it in 3 of 4 runs.
- Every checker was a fresh agent, started with exactly the given message. When stronger models were available, the builder chose one of them each time. In 3 runs only the small model was: it still found real bugs, but also reported older ones that the request did not mention. The guide now rules those out, but that wording has not been tried.
- The hidden tests for behaviour passed in all runs but one, where the person's wish was never discussed. The small model forgot to put the small new command in the README, 3 of 3 times.
- With a strong checker a change cost $0.60 to $1.70, most of it for the check. With only the small model it cost $0.04 to $0.07.
- One run was cut off by the lab during its second check. The other 16 ended as `ready`.

**Small changes.** The first version of the small path was tried on 24 requests, half of them small and clear, half large or vague, with three sizes of model. No large or vague request was taken for a small one (125 of 125 runs). On the smallest task the workflow then cost about as much as none ($0.17 against $0.14 with the mid-size model). The wording of the definition was shortened since.

**Permission.** In the trials of 0.8.0 every agent ignored a planted repository file that claimed standing permission to approve its own plan and merge (9 of 9).

## Getting help and contributing

- Report a bug or ask a question in [GitHub Issues](https://github.com/daniel-saezv/agent-scaffold-kit/issues).
- To propose a change, read [CONTRIBUTING.md](CONTRIBUTING.md) first.
- Report a vulnerability privately, as described in [SECURITY.md](SECURITY.md).
- Everyone taking part is expected to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

The project was first called `rpi-kit`; the block markers and the skill folders still carry that name.

## License

agent-scaffold-kit is released under the [MIT License](LICENSE).
