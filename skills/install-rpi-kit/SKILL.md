---
name: "install-rpi-kit"
description: "Install the rpi-kit Research, Plan, Implement, Verify workflow into the current git repository: fetch a pinned kit version, run the installer dry-run, show the summary and wait for explicit human approval, install, run the checks, and deliver the result on a new branch with a pull request, never on the base branch. Use when a human asks to install, add, or set up rpi-kit or the RPI workflow in the repository you are working in."
---

# Install rpi-kit

Pinned version: 0.2.0

Default source: `https://github.com/daniel-saezv/agent-scaffold-kit.git`, tag `v<version>`.

This skill installs rpi-kit into the repository you are working in (the target) and hands the result to the human as a pull request. It is self-contained: copy this folder into your tool's user-level skills directory, or read this file directly from a kit checkout. It does not reconcile existing agent instructions; that is recommended as the first RPI task after install (step 11).

## Rules

- Never commit to, push to, or open a pull request from the base branch. All changes go on the new install branch.
- Never edit an existing file in the target before the human explicitly approves the dry-run summary in this conversation. Only an explicit affirmative reply to your approval question counts; silence, a question, or an unrelated reply is not approval.
- Never edit project files, skip or disable hooks, or use `--no-verify` to make checks pass.
- Report every failure with the exact command output, and stop where a step says stop.
- Below, `<target>` is the root of the target repository, `<kit>` is the temporary kit checkout from step 1, `<version>` is the expected version, and `<base>` is the base branch from step 2.

## Steps

1. **Fetch the pinned kit.** The expected version is the `Pinned version` above, unless the human names another source, version, or full commit hash in chat; then use theirs. Create a new empty temporary directory outside the target (for example `mktemp -d`) and fetch into `<kit>` inside it:
   - Default or a named version: `git clone --depth 1 --branch v<version> <source> <kit>`.
   - A named full commit hash: `git clone <source> <kit>` and `git -C <kit> checkout --detach <hash>`, and ask the human which version that commit should hold.
   - A named local kit checkout: clone it the same way, so the installer never runs from a working tree with local edits.
   If the tag does not exist, report that it is missing and ask the human for a full commit hash; change nothing. Then read `<kit>/.agents/rpi/VERSION`. If it does not equal the expected version, report both values and stop before any change to the target.
2. **Preflight the target.**
   - `git -C <target> rev-parse --show-toplevel` must succeed; otherwise report that the target is not a git repository and stop.
   - `git -C <target> status --porcelain --untracked-files=all` must print nothing. Otherwise report the paths, leave them untouched, and stop.
   - Resolve the base branch with `git -C <target> ls-remote --symref origin HEAD`; do not assume `main`. If the human named another target branch in chat, use that. If there is no `origin`, report it and stop.
   - If `<target>/.agents/rpi/VERSION` exists, rpi-kit is already installed: report the installed version, point the human to `sh scripts/upgrade.sh <target> <version>` run from a kit checkout at that version, and stop.
3. **Create the install branch.** Note the current branch so you can return to it. Run `git -C <target> fetch origin <base>` and `git -C <target> switch -c rpi-kit/install-<version> FETCH_HEAD`. If that branch name exists, stop and ask the human.
4. **Dry-run.** Run `sh <kit>/scripts/install.sh --dry-run <target>` and show its full output to the human verbatim, without summarizing it away. A non-zero exit (for example a conflicting skill) is a refusal: report it, go to step 6 to remove the branch, and stop.
5. **Ask and wait.** Ask one question that names the target and version, for example: "Install rpi-kit <version> into <target> as summarized above, including the listed edits to existing files and git hook setting?" Ask even when the summary lists no edits to existing files, because new files and the local git hook setting still change. Then stop and wait for the human's reply.
6. **Declined, unanswered, or refused.** Run no install. Switch back to the starting branch, delete `rpi-kit/install-<version>` with `git -C <target> branch -D`, and report that nothing in the target was changed. Go to step 12.
7. **Install.** Only after explicit approval, run `sh <kit>/scripts/install.sh --yes <target> < /dev/null` and show its output. A non-zero exit: report it and stop without committing.
8. **Check.** Run `sh scripts/check.sh` in `<target>`. If it fails, do not commit or push. Report the output, leave the changes on the install branch for the human, and wait. Do not change project files to make it pass.
9. **Commit and push.** Stage only the installer's output (`git -C <target> status` must show nothing else) and make one commit, for example `Install rpi-kit <version>`. Push only the install branch: `git -C <target> push -u origin rpi-kit/install-<version>`. If the push fails (the installed pre-push hook runs the checks), report the exact error and stop.
10. **Pull request.** Open a pull request from `rpi-kit/install-<version>` to `<base>` with whatever pull request tool you have for the host. The description must include:
    - the installed version and source (tag or commit);
    - the dry-run summary from step 4;
    - the check result from step 8;
    - that `core.hooksPath` is local git config, not part of the commit, and that each clone enables the pre-push hook with `git config core.hooksPath .agents/rpi/hooks` (or chains it from an existing hook manager as the installer reported);
    - the agent instruction files the installer found, with the recommendation in step 11.
    If you cannot open a pull request, report the exact blocker and the pushed branch so the human can open it.
11. **Recommend the first RPI task.** Reconciling existing agent instructions is out of scope for this skill. Recommend to the human, in the report and the pull request, to start the first RPI task in the repository (suggested slug `reconcile-agent-instructions`) to reconcile the instruction files the installer listed with `.agents/rpi/WORKFLOW.md`.
12. **Clean up and report.** Remove the temporary kit directory on every path, including refusals and declines. Report the outcome: version, branch, commit, pull request (or blocker), check result, and the recommendation.
