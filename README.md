# agent-scaffold-kit

A vendor-neutral **Research → Plan → Implement → Verify** (RPI) workflow for repositories where people and coding agents work together. It is a set of plain files and POSIX shell scripts that you install into your own repository.

## Why agent-scaffold-kit

Coding agents write code quickly, and that creates three recurring problems:

- **Work starts before anyone agrees on it.** The agent picks an approach and the first thing a person sees is a finished diff.
- **"Done" is the agent's own claim.** The session that wrote the code also declares that it works.
- **Context lives in one tool.** The reasoning sits in a chat or in a tool's private memory, so another person, another agent, or the same agent tomorrow starts from nothing.

agent-scaffold-kit answers them with one small process kept in git: an agent researches, writes a plan, waits for a person to approve it, implements only that plan, and a separate session verifies the result against the plan's acceptance criteria.

## What you get

- **An approval gate.** Nothing is implemented until a person approves the plan by name.
- **Independent verification.** A fresh session checks every acceptance criterion and records the evidence. It never fixes code.
- **State in plain files.** Each task lives in `docs/tasks/<id>/`, so any person or agent can read where it stands and continue.
- **No lock-in.** It works with any agent that reads `AGENTS.md`. There are no tool-specific configuration files.
- **An offline checker.** `scripts/rpi-check.sh` validates task state, and a `pre-push` hook blocks direct pushes to the base branch.
- **No dependencies.** It needs only POSIX `sh` and git.
- **Safe install and upgrade.** Existing files are never overwritten, and edits to your own files happen only with your consent.

## How it works

Every task moves through four phases, each with its own file:

| Phase | What happens | Result |
|---|---|---|
| Research | The agent explores read-only and records findings and overlapping work. | `research.md` |
| Plan | The agent writes work items and acceptance criteria, opens a draft pull request, and waits. | `plan.md` |
| Implement | After you approve the plan by name, the agent implements it and records deviations and attribution. | code and `log.md` |
| Verify | A separate session checks each criterion; the pull request becomes ready only if each one passes or is a human check the plan left to a person before merging. | `verify.md` |

A task folder looks like this:

```text
docs/tasks/20260114-add-login/
  task.yaml     phase, status, approval, branch, pull request
  research.md   findings and open questions
  plan.md       work items and acceptance criteria
  log.md        approval, scope changes, deviations, attribution
  verify.md     evidence for each acceptance criterion
```

The full rules are in [`.agents/rpi/WORKFLOW.md`](.agents/rpi/WORKFLOW.md), which is also the file your agent reads first.

## Quick start

Clone the kit at a release tag and run the installer against your repository:

```sh
git clone --depth 1 --branch v0.7.0 https://github.com/daniel-saezv/agent-scaffold-kit.git
sh agent-scaffold-kit/scripts/install.sh /path/to/your-repo
```

The installer copies the workflow files, adds `AGENTS.md`, `README.md`, and `scripts/check.sh` only where they are missing, and prints what it did. If your repository already has agent instructions or a `scripts/check.sh`, run it with `--dry-run` first; it changes existing files only with your consent.

Then commit the result on a branch and give your agent its first task:

```text
Read AGENTS.md. New task: <what you want done>
```

The first task after an install is the adoption task, which reconciles your existing agent instructions with the workflow.

You can also let an agent do the installation: point it at `skills/install-rpi-kit/SKILL.md`. It shows you a dry run, asks for approval, and opens a draft pull request.

The project was first called `rpi-kit`; the block markers, the install skill folder, and release titles still carry that name.

## Upgrade

Ask your agent from the repository you want to upgrade.

```text
Upgrade agent-scaffold-kit in this repository.
```

You can also share the [upgrade skill](skills/upgrade-rpi-kit/SKILL.md) with the agent. It finds the latest stable release, shows the proposed diff, and waits for approval before opening a checked pull request.

For a manual upgrade, clone the version you want and run the preview and upgrade from that checkout.

```sh
sh scripts/upgrade.sh --dry-run /path/to/your-repo 0.7.0
sh scripts/upgrade.sh --yes /path/to/your-repo 0.7.0
```

The agent upgrade preserves real task folders and previews any edits to the kit's marked blocks in project-owned files. The [upgrade reference](docs/UPGRADE.md) documents manual schema migrations.

## Documentation

- [Installing](docs/INSTALL.md): every installer option, existing agent setups, hooks, and the agent install skill.
- [Upgrading](docs/UPGRADE.md): what an upgrade changes and when it refuses.
- [Workflow rules](.agents/rpi/WORKFLOW.md): the entry point your agent reads first: phases, the rules that always apply, the lifecycle, and who drives each step.
- On-demand references, read only when they apply: [REWORK.md](.agents/rpi/REWORK.md) (going back, failed or blocked Verify, plan changes), [PROFILES.md](.agents/rpi/PROFILES.md) (`trivial`, `spike` and `epic` tasks, plan review), [SETUP.md](.agents/rpi/SETUP.md) (adoption task, hooks, upgrades), and [CHECKER.md](.agents/rpi/CHECKER.md) (checker rules and file formats).
- [Development guide](docs/DEVELOPMENT.md): how the kit itself is built, tested, and released.

## Getting help and contributing

- Report a bug or ask a question in [GitHub Issues](https://github.com/daniel-saezv/agent-scaffold-kit/issues).
- To propose a change, read [CONTRIBUTING.md](CONTRIBUTING.md) first.
- Report a vulnerability privately, as described in [SECURITY.md](SECURITY.md).
- Everyone taking part is expected to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

## License

agent-scaffold-kit is released under the [MIT License](LICENSE).
