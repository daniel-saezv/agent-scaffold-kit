---
name: "install-rpi-kit"
description: "Install the rpi-kit Research, Plan, Implement, Verify workflow into the current git repository: fetch a pinned kit version, run the installer dry-run, show the summary and wait for explicit human approval, install, run rpi-check, and deliver the result on a new branch with a draft pull request as the first commit of the adoption task, never on the base branch. Use when a human asks to install, add, or set up rpi-kit or the RPI workflow in the repository you are working in."
---

# Install rpi-kit

Pinned version: 0.7.0

Default source: `https://github.com/daniel-saezv/agent-scaffold-kit.git`, tag `v<version>`.

## Rules

- Never commit to, push to, or open a pull request from the base branch.
- Never edit an existing target file before one explicit affirmative reply to the approval question; unrelated replies, silence, or questions are not approval.
- Never skip hooks, disable checks, or use `--no-verify`.
- On every refusal or failure, report the exact output and stop as directed below.

## Steps

1. **Fetch the pinned kit.** Create an empty temporary directory outside the target. Default to `git clone --depth 1 --branch v<version> <source> <kit>`; for a named full commit hash, clone normally and detach at that hash, asking for the version to hold. A named local checkout is acceptable only as a clone. Stop if the tag or expected version is missing or mismatches `.agents/rpi/VERSION`.
2. **Preflight the target.** It must be a git repository, have a clean working tree, and have a resolvable `origin` base branch. Record the starting branch. If `.agents/rpi/VERSION` is present, report the installed version and link to the [upgrade skill](https://github.com/daniel-saezv/agent-scaffold-kit/blob/main/skills/upgrade-rpi-kit/SKILL.md). Stop the install with the target unchanged.
3. **Create and fetch.** Fetch the resolved base branch and create `rpi-kit/install-<version>` from `FETCH_HEAD`. Stop if the branch name already exists.
4. **Dry-run.** Run `sh <kit>/scripts/install.sh --dry-run <target>` and show the complete output. Any non-zero exit is a refusal.
5. **Ask for one explicit approval.** Ask: "Install rpi-kit <version> into <target> as summarized above, including every listed existing-file edit and local git hook setting?" Wait. This is the only approval step.
6. **Stop on decline or refusal.** Return to the starting branch, delete `rpi-kit/install-<version>`, remove the temporary kit, and report that the target was unchanged.
7. **Install and check.** Only after explicit approval, run `sh <kit>/scripts/install.sh --yes <target> < /dev/null`, then `sh scripts/rpi-check.sh` in the target. Stop on installer or rpi-check failure; do not modify project files to bypass it.
8. **Deliver and report.** Commit only installer output as the adoption task's first commit, push only `rpi-kit/install-<version>`, and open a draft PR to the resolved base. Include the version/source, dry-run summary, rpi-check result, hook-setting result and chaining guidance, instruction-file findings, and the recommendation to reconcile them and project checks in the adoption task. If PR creation is unavailable, report the exact blocker and pushed branch. Do not mark the PR ready.
