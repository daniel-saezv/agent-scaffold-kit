# Contributing to agent-scaffold-kit

Thank you for taking the time to help. This page explains how to report a problem, ask a question, and propose a change.

## Reporting a bug or asking a question

Open an issue in [GitHub Issues](https://github.com/daniel-saezv/agent-scaffold-kit/issues). The bug form asks for the kit version (`sh .agents/wf.sh version` in your repository), the command or step involved, and what you expected and saw. Questions are welcome as issues too.

Do not report security vulnerabilities in a public issue. Follow [SECURITY.md](SECURITY.md) instead.

## Proposing a change

Start with an issue before you open a pull request. Describe the problem you want solved and wait for a maintainer to agree on the direction. This saves you from writing something that cannot be merged.

## How changes are made

The kit is developed with its own workflow, whether a person or a coding agent writes the change. Start with `sh .agents/wf.sh new <short-slug>` and follow what `sh .agents/wf.sh next` prints: build the change, let a fresh agent try to break it, fix what that agent finds. A small, clear change needs no such check; the first step says which changes those are. If you use a coding agent, it reads `AGENTS.md` and does this by itself.

What is in the repository:

| Path | What it is |
|---|---|
| `.agents/wf.sh` | The whole framework: the steps, their checks and the guidance `next` prints. Its `WF_VERSION` line is the kit version. It is also the copy this repository runs. |
| `seeds/` | What install writes into a repository. The Workflow block of `seeds/AGENTS.md` must equal the one in this repository's `AGENTS.md`. |
| `scripts/install.sh`, `scripts/upgrade.sh` | Install and upgrade the kit in another repository. Not installed. |
| `scripts/test-*.sh` | The tests. `test-wf.sh` drives the workflow end to end in temporary repositories; `test-install.sh` installs, and upgrades real 0.8.0, 0.7.0 and 0.4.4 installs built from their tags; `test-release-check.sh` covers the release guard. |
| `skills/` | Agent instructions for installing and upgrading the kit in someone's repository. |

Rules for framework changes:

- **Stay small.** The Workflow block stays within 300 words and each `next` guide within 220; `scripts/test-wf.sh` enforces both. Every line agents read costs every task, so a new rule must replace prose with a check in `wf.sh` where it can.
- **Try it with an agent.** A change to what agents read changes how they behave. Try it with an agent, a less capable one included, and say in the pull request how and what happened.
- **Name no provider or model.** What is installed works with any of them, so it says "the strongest model you have". `scripts/test-wf.sh` checks it.
- **Keep installed repositories working.** An upgrade must never require rewriting finished tasks, and unfinished ones must go on after it. Test the upgrade path in `scripts/test-install.sh`.
- **POSIX `sh` and git only.** The tests run every script under `sh` and `dash`, on Linux and macOS.

## Checks

One command runs every check, and must pass before a pull request can be merged:

```sh
sh scripts/check.sh
```

CI runs it, with the release tags fetched, in the `Checks` job on Linux and the `Checks (macOS)` job on macOS. The `Release guard` job runs `scripts/release-check.sh`, which requires a new `WF_VERSION` whenever `.agents/wf.sh` or `seeds/` changes. All three jobs must be required status checks on `main` (**Settings → Rules → Rulesets**), with **Require branches to be up to date before merging**, and Actions must be allowed to run on pull requests opened by agents.

## Releasing

Merging a version change to `main` is the only release decision.

1. Set the new `MAJOR.MINOR.PATCH` in the `WF_VERSION` line of `.agents/wf.sh`, and the same value as `Pinned version:` in `skills/install-rpi-kit/SKILL.md` and in the clone and upgrade examples in `README.md`.
2. Run `sh scripts/check.sh`.
3. Merge the pull request. `.github/workflows/release.yml` reruns the checks and, when the version changed, creates the annotated tag `v<version>` at the merge commit and publishes the GitHub Release.

Tags and Releases are never moved or deleted. A rerun accepts an existing tag only when it points at the same commit.

## Conduct and license

Everyone taking part is expected to follow the [Code of Conduct](CODE_OF_CONDUCT.md).

By contributing, you agree that your contributions are licensed under the [MIT License](LICENSE).
