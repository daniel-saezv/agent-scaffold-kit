# Research: self-hosted runner for this repository's CI, safe for a public repository

## Question

How should `.github/workflows/ci.yml` use a self-hosted runner (to be registered later by the owner) so that it also stays safe when the repository becomes public?

## Findings

- `.github/workflows/ci.yml` has one job, `check`, with `runs-on: ubuntu-latest`, triggers `pull_request` and `push`, and `permissions: contents: read`. It is rpi-kit's own optional CI and is not exported (`docs/DEVELOPMENT.md` line 63), so it is project-owned, not framework-owned.
- The repository is currently private (`gh api repos/daniel-saezv/agent-scaffold-kit`: `private` is true).
- The owner's whatsapp bot repository (`daniel-saezv/whatsapp-claude-bot`, `.github/workflows/deploy.yml`) chooses the runner with `runs-on: ${{ vars.CI_RUNNER || 'ubuntu-latest' }}`: a repository variable switches between the VM runner `oci-ci` and GitHub-hosted. The same convention is reused here. That repository's `image-samples.yml` already restricts PR runs on the VM runner to trusted PRs.
- Risk on a public repository: a pull request from a fork runs the fork's workflow code. On a self-hosted runner that is arbitrary code execution on the owner's VM. GitHub's mitigations are repository settings (approval for outside contributors, runner groups) plus workflow design. `pull_request_target` and secrets must not be mixed with untrusted checkout.
- Safe design: use the self-hosted runner only when the code is trusted: `push` (branches of this repository, so the pusher has write access) and `pull_request` whose head repository equals `github.repository`. Fork PRs fall back to `ubuntu-latest`.
- Complementary hardening that cannot live in a workflow file (documented for the owner): register the runner as ephemeral, as a non-root user, with a dedicated label and a runner group limited to this repository; no secrets or Docker socket on that host for this job; Settings -> Actions -> "Require approval for all outside collaborators".
- `scripts/check.sh` has a project-checks section for adding checks; `docs/DEVELOPMENT.md` documents the optional CI (line 41).

## Overlapping work

Open PR https://github.com/daniel-saezv/agent-scaffold-kit/pull/19 (task `20261220-release-automation`) changes `.github/workflows/ci.yml`, `docs/DEVELOPMENT.md` and `scripts/check.sh`, the same files this task will change. Open PR 20 (`20261220-release-032-light-installer`) changes `docs/DEVELOPMENT.md`. Whichever merges second must sync against the base branch first. No other open task folders touch these paths.

## Open questions

- Label name of the runner: assumed to be set through the `CI_RUNNER` repository variable (for example `oci-ci`), so no label is hard-coded.
- Branch: the session must push to `claude/serene-ride-x61gr4`, so that is recorded as `task_branch` instead of `task/<id>`.
