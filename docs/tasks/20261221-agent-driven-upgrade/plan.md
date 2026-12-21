# Plan: Upgrade the kit by asking an agent

## Goal

Resolve [issue #51](https://github.com/daniel-saezv/agent-scaffold-kit/issues/51) so a person can ask an agent to upgrade the kit in the current repository, or point the agent to an upgrade skill, and receive a pull request after reviewing and approving the changes. This is a dedicated workflow task on `task/20261221-agent-driven-upgrade`, with one draft pull request targeting `main`.

## Overlapping work

None. There are no open pull requests, no other remote task branches, and no other non-verified real task folders on this branch.

## Work items

1. Write a vendor-neutral upgrade skill that discovers versions, pins the official release commit, previews the complete diff in an isolated checkout of the target base, and waits for explicit consent. Guide the agent through a checked replay on a fresh branch and PR delivery. File `skills/upgrade-rpi-kit/SKILL.md`. **AC-1, AC-2, AC-3, AC-4, AC-5.**
2. Link the skill from the exported setup reference, the install skill's already-installed path, and the public upgrade docs. Document how to verify the route, and include the normal release version update for the exported change. Files `.agents/rpi/SETUP.md`, `.agents/rpi/VERSION`, `skills/install-rpi-kit/SKILL.md`, `README.md`, `docs/UPGRADE.md`, and `docs/DEVELOPMENT.md`. **AC-6, AC-7.**

## Acceptance criteria

- AC-1: A walkthrough starting with either a short request routed through installed workflow docs or the published skill link identifies the current repository and its remote default branch, reads the installed marker from the exact base being proposed, and resolves the official latest stable GitHub Release without asking for a version or source. It pins the release tag to its fetched commit and checks that its version marker agrees. A missing or invalid installation, unavailable release, version mismatch, dirty target, or downgrade halts with a reason before any target change.
- AC-2: For a fixture with framework additions or deletions and a pending marked-block edit, the skill calls the pinned upgrader's dry run and presents the installed and proposed versions, source, base revision, and full proposed Git diff from an isolated checkout, including newly added files. Before an explicit affirmative reply covering that diff, there is no target change, branch push, or PR. Decline or ambiguous input never applies the upgrade. A moved base or different replay diff requires a fresh preview and consent.
- AC-3: The preview and approved replay both reject changes of any kind under real task folders and permit changes under `docs/tasks/_template/`. A schema-1 fixture requiring migration is refused and a schema-2 fixture preserves every real task file and its mode. The manual upgrade remains available for supported migrations.
- AC-4: After approval, an upgrade replays the pinned upgrader on a new branch off the previewed remote base, confirms only approved changes and no real task changes, runs `sh scripts/rpi-check.sh` and the target's full `sh scripts/check.sh`, then commits and pushes only the upgrade branch and opens a PR against the resolved base. The PR reports the versions, changed scope and check results. A failed check blocks pushing and opening a PR. An empty preview reports that no upgrade changes are needed and ends without a branch push or PR. Git hooks are honored and the base branch receives no commit or push.
- AC-5: The procedure keeps the original checkout and local git configuration intact and uses the existing versioned upgrader. If push or PR creation fails, it reports the exact blocker and preserves the upgrade commit or already-pushed branch as applicable. A retry never overwrites an existing branch or opens a duplicate PR.
- AC-6: The public README and upgrade reference show a short prompt and link to the new Agent Skills entry point, while retaining the manual commands. The exported setup docs point agents handling a short request to the official skill, the install skill directs existing installations there, and the development guide records the workflow and fixture walkthrough. The new skill stays out of the export manifest.
- AC-7: The exported setup change carries version `0.6.0`, with the install skill pin and README examples in sync. The framework release guard passes against the base SHA. `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` all exit zero.

## Risks and out of scope

- The manual script can migrate legacy task state. This entry point stops and reports the need for a separately authorized manual migration when preserving real task files makes the requested upgrade impossible.
- A target's checks may need credentials, dependencies, or services. A failing or unavailable check stops delivery and is reported with its output.
- Existing installs can use the published skill link. Installed discovery is delivered by the updated setup reference when the release is adopted. The release workflow publishes after merge.

## Self-review

- Dependencies passed. Work item 1 defines the flow before work item 2 links, documents and versions it.
- Non-circularity passed. Every criterion can be checked against repository files, target fixtures, commands, or observed Git and PR operations.
- Coverage passed. WI-1 version and source discovery → AC-1, preview and consent → AC-2, task preservation → AC-3, replay and checks with branch and PR delivery → AC-4, checkout preservation and failed delivery → AC-5. WI-2 public and installed discovery and maintainer guidance → AC-6, version alignment and release validation → AC-7.
- Consistency passed across 7 criteria and both work items. The manual migration exception is confined to the manual entry point and the base and task safeguards apply throughout the agent route.
- Size passed. 2 work items, 7 distinct implementation files, and 7 criteria.

## Amendments
