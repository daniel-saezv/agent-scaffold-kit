# Plan: Agent skill that installs rpi-kit into the current repository

## Goal

Add one kit-only skill in Agent Skills format, `skills/install-rpi-kit/SKILL.md`, that a human can ask any coding agent to follow to install rpi-kit into the repository the agent works in. The human chose the recommended answer to every open question in `research.md`. The decisions are:

- Location: `skills/install-rpi-kit/SKILL.md` at the kit root. It is not under `.agents/skills/`, its name does not start with `rpi-`, and it is not listed in `.agents/rpi/export-paths.txt`. It can be copied as a folder into a tool's user-level skills directory or read in place from the kit.
- Pin: the skill names a pinned version equal to `.agents/rpi/VERSION` (`0.2.0`) and fetches the tag `v<version>` from the default source `https://github.com/daniel-saezv/agent-scaffold-kit.git`, or from a fork, local kit checkout, other version, or full commit hash that the human names in chat. In every case it refuses unless the fetched `.agents/rpi/VERSION` equals the expected version. Creating the `v0.2.0` tag is a maintainer release step outside this task; while it is missing, the skill reports that and asks for a commit hash.
- Flow in the adopting repository: preflight (git repository, clean tree, resolved base, not already installed), new branch `rpi-kit/install-<version>` from the up-to-date base, dry-run, show the summary verbatim, wait for explicit approval, install with `--yes`, run `sh scripts/check.sh`, one commit, push only the new branch, open a pull request to the base branch.
- Decline: no install at all, delete the branch the skill created, report. Approval is needed even when the dry-run lists no edits to existing files.
- Check failure: no commit and no push; report the output and wait. Never edit project files, skip hooks, or pass `--no-verify` to get green.
- Already installed (`.agents/rpi/VERSION` exists in the target): stop and point to `scripts/upgrade.sh`.
- Reconciling existing agent instructions is out of scope; the skill recommends it in its report and in the pull request as the first RPI task (`reconcile-agent-instructions`).
- No framework-owned file changes and no `VERSION` bump.

Delivery: base branch `main`, task branch `claude/affectionate-euler-41ozck`, one pull request to `main`.

## Overlapping work

none. `gh api repos/daniel-saezv/agent-scaffold-kit/pulls?state=open` returned no entries, the only other remote branch is `main`, and every task folder on `main` is `verified`. The planned paths (`skills/install-rpi-kit/SKILL.md`, `scripts/test-install.sh`, `README.md`, `docs/DEVELOPMENT.md`) are touched by no open work.

## Work items

1. Write `skills/install-rpi-kit/SKILL.md`: frontmatter (`name`, `description`), a `Pinned version: <version>` line, the default source, and numbered steps for fetch and version check, preflight, branch, dry-run and approval, install, check, commit and push, pull request, report, and cleanup, following the decisions in `## Goal`. Files: `skills/install-rpi-kit/SKILL.md`. **AC-1, AC-2, AC-3, AC-4, AC-5, AC-6, AC-7, AC-8.**
2. Add kit-only checks for the skill to `scripts/test-install.sh`: frontmatter shape, pin equal to `.agents/rpi/VERSION`, and that neither the manifest nor an install ships `skills/`. Files: `scripts/test-install.sh`. **AC-9.**
3. Document the skill: how to use it (copy the folder to a user-level skills directory, or point the agent at the file in the kit) in `README.md`; in `docs/DEVELOPMENT.md`, list it as kit-only and add the release step (keep the pin equal to `VERSION`, push tag `v<version>`). Files: `README.md`, `docs/DEVELOPMENT.md`. **AC-10.**
4. Run the eight commands in `docs/DEVELOPMENT.md`. Files: none. **AC-11, AC-12.**

## Acceptance criteria

- AC-1: `skills/install-rpi-kit/SKILL.md` exists; its frontmatter starts on line 1 with `---` and ends at the next `---` line; `name` is `install-rpi-kit`; `description` is nonblank, at most 1024 characters, and says that it installs rpi-kit into the current repository and when to use it. `.agents/rpi/export-paths.txt` does not list `skills` or any path under it.
- AC-2: The skill contains a line `Pinned version: 0.2.0`, names `https://github.com/daniel-saezv/agent-scaffold-kit.git` as the default source, fetches with `git clone --depth 1 --branch v<version>` into a new temporary directory outside the target repository, runs the installer from that kit checkout, and stops before any change to the target unless the fetched `.agents/rpi/VERSION` equals the expected version. It states that a human-named fork, local checkout, version, or full commit hash replaces the default, with the same `VERSION` check, and that a missing tag is reported with a request for a commit hash.
- AC-3: Before creating a branch, the skill requires a git repository, reports and stops without changes on a dirty working tree (staged, unstaged, or untracked), resolves the base branch with `git ls-remote --symref origin HEAD`, and stops, pointing to `scripts/upgrade.sh`, when the target already has `.agents/rpi/VERSION`.
- AC-4: The skill creates branch `rpi-kit/install-<version>` from the freshly fetched remote base branch before running the installer, and states that it never commits to, pushes to, or opens a pull request from the base branch.
- AC-5: The skill runs `sh <kit>/scripts/install.sh --dry-run <target>`, shows its output to the human verbatim, stops and reports on a non-zero exit, then asks for explicit approval and waits. It states that only an explicit affirmative reply to that question counts, that approval is required even when the summary lists no edits to existing files, and that the real install runs only after approval, with `--yes`.
- AC-6: On a declined or unanswered approval the skill runs no install, switches back to the starting branch, deletes the branch it created, and reports that nothing was changed.
- AC-7: After install the skill runs `sh scripts/check.sh` in the target. On failure it does not commit or push, reports the output, and waits; it states that it never edits project files, skips the hook, or uses `--no-verify` to make checks pass. On success it makes one commit of the installer's output only and pushes only the new branch.
- AC-8: The skill opens a pull request from the new branch to the base branch whose description includes the installed version and source, the dry-run summary, the check result, a note that `core.hooksPath` is local git config that each clone enables with `git config core.hooksPath .agents/rpi/hooks`, and the instruction files found with the recommendation to reconcile them as the first RPI task (`reconcile-agent-instructions`). It states that reconciling is out of scope for the skill. If the pull request cannot be opened, it reports the exact blocker and the pushed branch. It removes the temporary kit directory at the end on every path.
- AC-9: `scripts/test-install.sh` fails, naming the problem, when the skill's frontmatter is missing or malformed, `name` differs from the folder name or is not lowercase letters, digits, and single hyphens of at most 64 characters, `description` is blank or longer than 1024 characters, the `Pinned version:` line differs from `.agents/rpi/VERSION`, the manifest lists `skills`, or an install into a fresh directory creates `skills/`; it passes on the committed files.
- AC-10: `README.md` has a section on installing with an agent that names `skills/install-rpi-kit/SKILL.md`, both ways to use it (copy the folder into a user-level skills directory, or read it from the kit), and that it waits for approval and delivers a pull request on a new branch. `docs/DEVELOPMENT.md` lists the skill as kit-only and not exported, and its release notes say to keep `Pinned version:` equal to `VERSION` and push tag `v<version>`.
- AC-11: No framework-owned path changes: `git diff main --stat -- .agents docs/tasks/_template scripts/rpi-check.sh scripts/test-rpi-check.sh` prints nothing, and `scripts/install.sh` and `scripts/upgrade.sh` are unchanged.
- AC-12: `sh scripts/check.sh`, `dash scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `dash scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, `dash scripts/test-install.sh`, `sh scripts/test-upgrade.sh`, and `dash scripts/test-upgrade.sh` each exit 0.

## Risks and out of scope

- The skill is instructions, not code; its behavior depends on the agent following it. Tests cover its shape and pin, not an agent run. Verify checks its text against AC-2 to AC-8.
- Until a maintainer pushes tag `v0.2.0`, the default fetch fails; the skill handles that by asking for a commit hash.
- Pull request creation depends on the host and the agent's tools; the skill reports a blocker rather than assuming one tool.
- Out of scope: reconciling existing agent instructions, creating release tags, changing `scripts/install.sh` or `scripts/upgrade.sh`, upgrades through the skill, and any framework-owned file.

## Self-review

- **Dependencies:** WI-2 tests the file WI-1 writes; WI-3 documents it; WI-4 runs all checks last. No work item depends on a later one. Pass.
- **Non-circular ACs:** none of the 12 ACs depends on its own verification, the Verify phase, or the pull request becoming ready. AC-8 is about the pull request the skill opens in an adopting repository, not this task's. Pass.
- **Coverage:** WI-1: frontmatter and location -> AC-1; pin, source, fetch, version check, overrides, missing tag -> AC-2; preflight and already-installed -> AC-3; branch and never-base -> AC-4; dry-run, verbatim summary, approval, `--yes` -> AC-5; decline -> AC-6; check, commit, push -> AC-7; pull request, reconcile recommendation, blocker, cleanup -> AC-8. WI-2: tests -> AC-9. WI-3: docs -> AC-10. WI-4: framework untouched -> AC-11; eight commands -> AC-12. Every AC is named by a work item. Pass.
- **Consistency:** all 66 pairs of the 12 ACs checked, 0 conflicts. Pairs examined with care: AC-6 vs AC-4 (the branch exists before the dry-run, so a decline deletes it); AC-7 vs AC-5 (no commit happens before approval and a passing check); AC-11 vs AC-1 (the manifest is framework-owned and stays unchanged, which is what AC-1 requires); AC-9 vs AC-11 (`scripts/test-install.sh` is kit-only, not framework-owned).
- **Size:** 4 work items, 4 repository files, 12 ACs. Fits one session.

## Amendments
