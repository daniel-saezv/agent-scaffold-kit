# Research: Automate immutable rpi-kit releases

## Question

How should rpi-kit replace the human-created tag with an automated release triggered only by merging a version change, while ensuring checks pass and framework changes cannot merge without an unchanged or missing version bump?

## Findings

- `.agents/rpi/VERSION:1` is `0.3.1`, and `skills/install-rpi-kit/SKILL.md:8` pins `Pinned version: 0.3.1`; the pin must track the same value for a tag to be usable (`.agents/rpi/WORKFLOW.md:151`, `skills/install-rpi-kit/SKILL.md:1-13`).
- The current `.github/workflows/ci.yml:1-25` is optional informational CI for the kit repository only. It runs on pull requests and every push, but it has no version-bump enforcement and no release publication.
- The repository has no existing release automation and no tags are visible in local state beyond `v0.3.1`; `.git/refs/tags` and remote tag state must not be assumed sufficient because workflows must compare tags atomically.
- `docs/DEVELOPMENT.md:77-86` still describes a human-initiated release: merge a version bump, then the human creates and pushes an annotated tag. This task must reverse that dependency so merging the version change is the sole human release decision.
- Framework-owned paths are defined in `.agents/rpi/WORKFLOW.md:146-153`: `.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, and `scripts/test-rpi-check.sh`. A PR guard should compare these paths and the framework version against the merge base.
- The pre-push hook is optional and CI is currently informational (`.agents/rpi/WORKFLOW.md:121-125`, `.github/workflows/ci.yml:1-4`). The release workflow therefore needs GitHub Actions checks as a hard gate, not local hooks or optional status.
- A safe release workflow should first run the complete kit checks, validate `VERSION` and the skill pin, detect that `VERSION` differs from its previous main value, verify `v<VERSION>` does not already exist, and only then create a GitHub Release and tag. Existing tags must never be deleted or force-moved.
- A PR guard should fail when a framework-owned path changes and `.agents/rpi/VERSION` remains identical to the base branch. It should also reject a version value that is malformed or does not match the install skill pin, so a merge cannot create an invalid release.
- The same version may appear in a real framework task, but release automation must not publish on ordinary pushes: it should require a changed version from the prior commit and should either derive a `GITHUB_TOKEN` release or explicitly refuse same-version reruns.

## Overlapping work

none. `gh pr list --state open` returned no open pull requests, `git ls-remote --heads origin` shows only `main`, and no existing task folder names this release automation work.

## Open questions

- Implementation mechanism: whether to keep guard logic in shell scripts called by CI or place all logic directly in workflow expressions. A shell helper would be easier to test under `sh` and `dash`, but the plan must decide exact file ownership.
- Release asset scope: whether to publish only a GitHub tag/release or also attach archive assets. The existing skill already fetches a repository tag and archive is sufficient, so the default is tag/release publication without extra assets.

## Addendum (2026-12-20): Review findings and release behavior

- The task branch changes `.agents/rpi/WORKFLOW.md` without changing `.agents/rpi/VERSION`. After fetching the full history, `sh scripts/release-check.sh framework origin/main` fails on this branch with `framework-owned changes require a .agents/rpi/VERSION bump`. The release section is kit development policy, but `.agents/rpi/` is exported to installed projects.
- `release.yml` invokes release mode unconditionally on default-branch pushes; `scripts/release-check.sh` rejects an unchanged version and every existing tag. Thus ordinary pushes and reruns of an already-published release fail. A same-version push must be distinguished from a version-changing release candidate before checking the candidate's tag.
- `release.yml` creates a lightweight ref directly at the commit. `git cat-file -t v0.3.0` and `git cat-file -t v0.3.1` both report `tag`: the existing release tags are annotated.
- Open PR #20 plans changes to the export manifest, installer, upgrade tests, install skill, `docs/DEVELOPMENT.md`, and the 0.3.2 version pin. Its current PR contains task documents only, but the plans overlap in development documentation and release behavior. Coordinate or reconcile those paths if either branch merges first.
- The prior verification checked a temporary fixture and workflow configuration, not the guard against this actual branch or publication behavior for a non-release push.
