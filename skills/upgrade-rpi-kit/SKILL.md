---
name: "upgrade-rpi-kit"
description: "Upgrade agent-scaffold-kit (formerly rpi-kit) in the current git repository to the latest stable release: show the upgrade's dry run and full diff, wait for the person's explicit approval, run the checks, and deliver it on a new branch with a pull request, never on the default branch. Use when a person asks to upgrade or update the installed kit or its workflow."
---

# Upgrade agent-scaffold-kit

Official source: `https://github.com/daniel-saezv/agent-scaffold-kit`.

Never commit or push to the default branch. Never change finished tasks under `docs/tasks/`. On any refusal or failure, report the exact output and stop.

1. **Find the installed version.** The target is the git root of the current directory; its working tree must be clean. The version is the output of `sh .agents/wf.sh version`, or, before 0.8.0, the content of `.agents/rpi/VERSION`. Stop if neither exists.
2. **Fetch the latest release.** Find the [latest stable GitHub Release](https://github.com/daniel-saezv/agent-scaffold-kit/releases/latest) (no drafts or prereleases) and clone its tag into an empty temporary directory outside the target. Stop if `sh <kit>/.agents/wf.sh version` does not match the release, or if the installed version is newer.
3. **Preview.** Fetch the default branch and create `rpi-kit/upgrade-<version>` from `FETCH_HEAD` (stop if that branch exists). Run `sh <kit>/scripts/upgrade.sh --dry-run <target> <version>`. If it refuses because an old-format task is unfinished, report which task and stop: the person decides whether to finish or delete it first. Otherwise apply it with `sh <kit>/scripts/upgrade.sh --yes <target> <version> < /dev/null` and show the person the dry-run output, its notes and the full `git diff` (with `git add -A -N` first, so new files appear). If nothing changed, report that the kit is current, delete the branch and stop.
4. **Ask once.** "Upgrade agent-scaffold-kit from <installed> to <version> with exactly this diff?" Wait for the person's own reply. If it is not an explicit yes, discard the changes, return to the starting branch, delete the upgrade branch, and report that nothing changed.
5. **Check and deliver.** Run `sh scripts/check.sh`, and confirm with `git status` that nothing under `docs/tasks/` changed except the removed `docs/tasks/_template/`. Stop on any failure. Commit, push only the upgrade branch, and open a pull request to the default branch with both versions, the notes and the check result. Do not merge it. Tell the person about notes that need them, such as `git config --unset core.hooksPath`, which changes their local git configuration and is theirs to run. Remove the temporary kit.
