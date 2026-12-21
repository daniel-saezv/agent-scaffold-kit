# Research: Upgrade the kit by asking an agent

## Question

How can a person trigger an upgrade with a short request or a link and receive a pull request after approving the proposed changes? See [issue #51](https://github.com/daniel-saezv/agent-scaffold-kit/issues/51).

## Findings

- The README links an agent install skill, but its upgrade section starts with a manual checkout. The install skill stops on an installed version and sends the person to the command. An installed agent reads the workflow, which directs upgrade questions to the exported setup reference. See `README.md`, `skills/install-rpi-kit/SKILL.md` step 2, `.agents/rpi/WORKFLOW.md` under “When something else happens,” and `.agents/rpi/export-paths.txt`.
- The installed version lives in `.agents/rpi/VERSION`. Releases are published to GitHub after tagged versions pass checks. GitHub reported [v0.5.2](https://github.com/daniel-saezv/agent-scaffold-kit/releases/tag/v0.5.2) as the latest stable release when researched. See `docs/DEVELOPMENT.md` under “Releasing” and `.github/workflows/release.yml`.
- The existing upgrader validates the requested version, rejects downgrades and invalid input, and previews marked-block edits. Its framework preview describes replacements as a group. An isolated application to the exact base revision can provide the complete Git diff, including additions, removals and marked-block edits, without touching the target checkout. See `scripts/upgrade.sh` around lines 75–105 and 299–343 and `docs/UPGRADE.md`.
- The manual upgrader can migrate schema-1 task states. The agent route needs to refuse any upgrade whose preview changes an existing task, so issue #51 can preserve task files byte for byte while the manual migration remains available. The framework template at `docs/tasks/_template/` is separately listed in the manifest. See `scripts/upgrade.sh` around lines 348–370 and 408–416 and `.agents/rpi/export-paths.txt`.
- An upgrade needs the target project's full check suite. The install skill only gates on the workflow checker to allow the adoption task to fix project setup. The general workflow requires the full check at normal closeout. See `skills/install-rpi-kit/SKILL.md` step 7, `.agents/rpi/SETUP.md` under “Adoption task,” and `.agents/rpi/WORKFLOW.md` under “Closeout.”

## Overlapping work

None. GitHub reported zero open pull requests, the remote had no `task/*` branches, and every existing real task on `main` was marked `verified`.

## Open questions

No decision is needed before Plan. The proposed defaults are the official latest stable release, a preview based on the resolved remote default branch, and refusal when preserving existing tasks would require a separate migration.
