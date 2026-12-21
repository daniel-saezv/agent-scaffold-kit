# Contributing to agent-scaffold-kit

Thank you for taking the time to help. This page explains how to report a problem, ask a question, and propose a change.

## Reporting a bug or asking a question

Open an issue in [GitHub Issues](https://github.com/daniel-saezv/agent-scaffold-kit/issues). The bug form asks for the kit version (the content of `.agents/rpi/VERSION` in your repository), the command or workflow phase involved, and what you expected and saw. Questions are welcome as issues too.

Do not report security vulnerabilities in a public issue. Follow [SECURITY.md](SECURITY.md) instead.

## Proposing a change

Start with an issue before you open a pull request. Describe the problem you want solved and wait for a maintainer to agree on the direction. This saves you from writing something that cannot be merged.

## How changes are made

This repository uses its own workflow, so every change follows [`.agents/rpi/WORKFLOW.md`](.agents/rpi/WORKFLOW.md), whether a person or a coding agent writes it:

1. **Research.** Record findings in `docs/tasks/<id>/research.md`.
2. **Plan.** Write `docs/tasks/<id>/plan.md` with work items and acceptance criteria, and open a draft pull request.
3. **Approval.** A maintainer must approve the plan by name before anything is implemented. A change needs a human-approved plan.
4. **Implement.** Change only what the plan names and log each work item.
5. **Verify.** A separate session checks every acceptance criterion and records the evidence.

If you use a coding agent, tell it to read `AGENTS.md` first.

## Checks

These four commands must pass before a pull request can be merged. Run them from the repository root:

```sh
sh scripts/check.sh
sh scripts/test-rpi-check.sh
sh scripts/test-install.sh
sh scripts/test-upgrade.sh
```

The scripts must stay dependency-free POSIX `sh`; the tests run them under both `sh` and `dash`.

## Maintainer detail

[docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) holds the maintainer detail: which paths the kit owns, how checker rules and their tests are added, how CI is set up, and how releases are made.

## Conduct and license

Everyone taking part is expected to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

By contributing, you agree that your contributions are licensed under the [MIT License](LICENSE).
