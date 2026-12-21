# Research: Prepare the repository as a public product

## Question

Issue #27: rpi-kit is now a public repository and should be presented as a product. What does a first-time visitor currently find, and what is missing for them to understand within a couple of minutes why the kit exists, what value it brings, how it works, and how to install it, and to know the terms of use (MIT) and how to report problems or contribute?

## Findings

### What a visitor sees today

- The repository is public, but GitHub shows no description, no homepage, no topics, and no detected license; Discussions and the wiki are off, Issues are on. GitHub's community profile scores it 14% and reports only a README: no license, contributing guide, code of conduct, issue template, or pull request template (GitHub API `repos/daniel-saezv/agent-scaffold-kit` and `.../community/profile`, read 2026-12-21).
- The repository root holds only `AGENTS.md`, `README.md`, `.agents/`, `.github/`, `docs/`, `scripts/`, and `skills/`. There is no `LICENSE`, `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, or `CHANGELOG.md`, and `.github/` contains only `workflows/ci.yml` and `workflows/release.yml`.
- The repository is named `agent-scaffold-kit`, while the product calls itself `rpi-kit` everywhere (`README.md:1`, release names such as "rpi-kit 0.4.2", `skills/install-rpi-kit/SKILL.md:10`). A visitor meets two names.
- Five releases exist up to `v0.4.2`, matching `.agents/rpi/VERSION` (`0.4.2`). GitHub Releases are the only change history.

### README as a landing page

- `README.md:1-5` says what the kit is in two sentences, but nothing says why it exists, which problem it solves, or what a team gains. There is no example of what a task looks like in practice.
- `README.md:7-13` starts the install with `sh scripts/install.sh /path/to/your-repo` and never says to obtain the kit first. The clone URL and tag appear only inside the agent skill (`skills/install-rpi-kit/SKILL.md:10,21`). A new reader cannot follow the install from the README alone.
- `README.md:15-46` then gives exhaustive reference detail (consent rules, hook-manager detection, marker removal recipes, the install skill's internals) before the reader has seen how the workflow works. `README.md:48-59` does the same for upgrade, including schema-migration history for 0.2.0.
- The explanation of how it works comes last (`README.md:66-75`, "Workflow at a glance"), after about sixty lines of installer reference.
- `README.md:81-83` is the whole contributing section: a pointer to `docs/DEVELOPMENT.md`. Nothing says how to report a bug, ask a question, or propose a change, and there is no license statement.
- `docs/DEVELOPMENT.md` is an accurate maintainer reference (checks, CI, rule IDs, releasing), but it is written for someone already inside the project, not as a contribution entry point.

### Constraints on the change

- The root `README.md` is project-owned and describes the kit itself; it is not exported. The file copied into adopting repositories is `.agents/rpi/seeds/README.md` (`scripts/install.sh:349`, `docs/DEVELOPMENT.md:13`). Rewriting the root README does not change what adopters receive.
- `.agents/rpi/export-paths.txt` is an allowlist, so new root files (`LICENSE`, `CONTRIBUTING.md`, templates under `.github/`) are not installed into adopting repositories unless added to it.
- None of those files is framework-owned (`.agents/rpi/WORKFLOW.md` section 10), and `scripts/release-check.sh:36-45` requires a version bump only for changes under `.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, and `scripts/test-rpi-check.sh`. This task therefore needs no version bump and no release, provided it stays out of those paths.
- The root README must keep existing (`RPI-SCAFFOLD-FILES`, `.agents/rpi/CHECKER.md:16`), but no script or test checks its content: the only README assertions in `scripts/test-install.sh` and `scripts/test-upgrade.sh` concern the seed and target fixtures.
- The upgrade example in `README.md:53-54` carries the current version, and the release procedure updates it by hand (`docs/DEVELOPMENT.md:87`). Wherever that example moves, the release step must keep pointing at it.
- `docs/DEVELOPMENT.md:70` lists the kit-only paths left out of the export allowlist; new kit-only files belong in that list.
- Files under `.github/ISSUE_TEMPLATE/` or a pull request template do not collide with the installer's instruction-file detection, which looks only at `.github/copilot-instructions.md` and `.github/instructions/*.instructions.md` (`scripts/install.sh:107,112`), and only in the target repository.
- The repository description, topics, and features such as Discussions or private vulnerability reporting are repository settings. The agent's GitHub access has read-only administration permission, so a human has to set them; the task can only propose the text.

## Overlapping work

none. Checked on 2026-12-21: there are no open pull requests, the only remote branch is `main`, and every existing task folder has `status: "verified"`. Issue #27 is the only open issue.

## Open questions

1. Copyright line for the MIT license: which holder name and year should it carry (for example "2026 Daniel Sáez" or the GitHub handle)?
2. Naming: keep the repository as `agent-scaffold-kit` with the product called rpi-kit and explain it in one line, or will the repository be renamed? A rename changes the clone URL in `skills/install-rpi-kit/SKILL.md`, which is outside framework-owned paths but pinned to releases.
3. Scope of community files: `LICENSE` and `CONTRIBUTING.md` are implied by the issue. Should the task also add issue templates, a pull request template, `SECURITY.md`, and a code of conduct, or stay minimal?
4. Where should problems be reported: GitHub Issues only, or should Discussions be enabled for questions? Should security reports go through GitHub private vulnerability reporting (a setting only the owner can enable)?
5. README shape: is it acceptable to move the detailed install and upgrade reference out of the README into a separate document under `docs/`, leaving the README with a short quick start, so the landing page stays readable in a couple of minutes?
6. Are outside code contributions welcome now, given that every change must follow the RPI workflow with a human-approved plan, or should the contributing guide ask for an issue first?
7. Assumption: the repository description and topics will be set by the owner from text proposed in the plan.

## Addendum (2026-12-21): product rename to agent-scaffold-kit

The human decided on 2026-12-21 that the product is called agent-scaffold-kit, the same as the repository. The old name `rpi-kit` appears in two different roles outside task folders.

- As a product name in prose: `README.md` (8 occurrences), `docs/DEVELOPMENT.md` (6, some of them identifiers), and a comment in `.github/workflows/ci.yml:1`.
- As an identifier that programs or adopters depend on:
  - The marked-block markers `rpi-kit:begin <name>` and `rpi-kit:end <name>`, written into adopters' own files by `scripts/install.sh` and `scripts/upgrade.sh`, asserted in `scripts/test-install.sh` and `scripts/test-upgrade.sh`, and documented in the framework-owned `.agents/rpi/WORKFLOW.md:152`. Existing installs contain these strings, and the upgrader refuses on malformed markers, so changing them is a compatibility break that needs a migration.
  - The install skill folder and name `skills/install-rpi-kit/`, read by path in `scripts/release-check.sh:7` and checked by `scripts/test-install.sh`.
  - The install branch name `rpi-kit/install-<version>` in the skill.
  - The release tag message and Release title `rpi-kit <version>` in `scripts/release-check.sh:137,152`, covered by `scripts/test-release-check.sh`, and the workflow name `Publish rpi-kit release` in `.github/workflows/release.yml:1`.
  - Messages printed by `scripts/install.sh` and `scripts/upgrade.sh` (for example "rpi-kit checkout"), asserted by their tests.
- "RPI" as the name of the workflow (Research, Plan, Implement, Verify) is separate from the product name: `.agents/rpi/`, the `rpi-*` skills, `scripts/rpi-check.sh`, and the `RPI-...` rule IDs name the workflow, not the product.
- The quick start clones the release tag. At tag `v0.4.2` the skill folder is `skills/install-rpi-kit/`, so a README that names a renamed folder would be wrong for anyone following the quick start until a new release exists.
- Renaming the identifiers changes scripts, tests, the skill, the release workflow, and a framework-owned file, and therefore needs a version bump and a release (`scripts/release-check.sh:36-45`).

## Addendum (2026-12-21): license notice in installed copies

The human asked on 2026-12-21 whether this task should also fix the installer, because installations otherwise carry no copyright file.

- `scripts/install.sh:46` and `scripts/upgrade.sh:42` copy exactly the paths listed in `.agents/rpi/export-paths.txt`. A license file listed there is installed into new targets and delivered to existing installs by the next upgrade, with no change to either script.
- `.agents/rpi/` is framework-owned as a whole (`.agents/rpi/WORKFLOW.md` section 10), so a file `.agents/rpi/LICENSE` needs no change to the ownership rules, and placing it there cannot collide with an adopting project's own root `LICENSE`.
- `scripts/test-install.sh:453-502` only checks that the manifest does not list `skills`; no test fixes the full list of manifest entries. `scripts/test-upgrade.sh` does not read the manifest.
- Adding the file and the manifest line changes framework-owned paths, so `scripts/release-check.sh:36-45` requires a version bump, and merging publishes a release (`docs/DEVELOPMENT.md`, "Releasing"). The bump touches `.agents/rpi/VERSION`, the pin in `skills/install-rpi-kit/SKILL.md`, and the version in `README.md`.
- The tag for the new version exists only after the merge, so a quick start that clones `v<new version>` cannot be executed against GitHub before the merge; it can be executed against a local clone of the task branch.
