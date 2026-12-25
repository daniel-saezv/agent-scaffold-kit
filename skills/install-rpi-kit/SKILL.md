---
name: "install-rpi-kit"
description: "Install the agent-scaffold-kit workflow (Research, Plan, Approval, Implement, Verify, run by .agents/wf.sh) into the current git repository: fetch the pinned kit version, show the installer's dry run, wait for the person's explicit approval, install, run the checks, and deliver the result on a new branch with a pull request, never on the default branch. Use when a person asks to install, add or set up agent-scaffold-kit, rpi-kit or this workflow in the repository you are working in."
---

# Install agent-scaffold-kit

Pinned version: 0.10.0

Source: `https://github.com/daniel-saezv/agent-scaffold-kit.git`, tag `v<version>`.

Never commit or push to the default branch. Never skip hooks or checks. On any refusal or failure, report the exact output and stop.

1. **Fetch the kit.** In an empty temporary directory outside the target: `git clone --depth 1 --branch v<version> <source> <kit>`. Stop if `sh <kit>/.agents/wf.sh version` does not print the pinned version.
2. **Check the target.** It must be a git repository with a clean working tree and an `origin` whose default branch resolves. If `.agents/wf.sh` or `.agents/rpi/VERSION` exists, the kit is already installed: point the person to the [upgrade skill](https://github.com/daniel-saezv/agent-scaffold-kit/blob/main/skills/upgrade-rpi-kit/SKILL.md) and stop.
3. **Preview.** Run `sh <kit>/scripts/install.sh --dry-run <target>` and show its complete output. A non-zero exit is a refusal.
4. **Ask once.** "Install agent-scaffold-kit <version> into <target> as shown above, including every listed edit to existing files?" Wait for the person's own reply. Only an explicit yes is approval; anything else leaves the target unchanged.
5. **Install.** Fetch the default branch and create `rpi-kit/install-<version>` from `FETCH_HEAD` (stop if that branch exists). Run `sh <kit>/scripts/install.sh --yes <target> < /dev/null`, then `sh scripts/check.sh` in the target. Stop on any failure; do not change project files to make a check pass.
6. **Deliver.** Commit only the installer's output, push only that branch, and open a pull request to the default branch with the version, the dry-run output, any notes the installer printed and the check result. Do not merge it. If a pull request cannot be opened, report the pushed branch and the exact blocker. Remove the temporary kit.
