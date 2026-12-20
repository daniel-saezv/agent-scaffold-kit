# Plan: self-hosted runner for this repository's CI, safe for a public repository

## Goal

Let `.github/workflows/ci.yml` run on a self-hosted runner that the owner registers later, selected by the repository variable `CI_RUNNER`, while staying safe if the repository becomes public: untrusted code (fork pull requests) never reaches the self-hosted runner. Delivery: branch `claude/serene-ride-x61gr4` (the session's mandated branch) to `main`, in one draft pull request. The owner registers the runner and sets the repository settings; this plan only prepares the workflow, a guard check, and the documentation.

## Overlapping work

Open PR 19 (`task/20261220-release-automation`) changes `.github/workflows/ci.yml`, `docs/DEVELOPMENT.md` and `scripts/check.sh`. Open PR 20 changes `docs/DEVELOPMENT.md`. Implement and Verify must sync against the base branch first and resolve conflicts if either has merged.

## Work items

1. Runner selection and hardening in `.github/workflows/ci.yml`. Set `runs-on` to `${{ (vars.CI_RUNNER != '' && (github.event_name != 'pull_request' || github.event.pull_request.head.repo.full_name == github.repository)) && vars.CI_RUNNER || 'ubuntu-latest' }}`. Add `timeout-minutes: 10`, `persist-credentials: false` on checkout, and keep `permissions: contents: read`. Files: `.github/workflows/ci.yml`. **AC-1, AC-2, AC-3.**
2. Guard check `scripts/check-ci-safety.sh`, called from the project-checks section of `scripts/check.sh`. For every `.github/workflows/*.yml` it fails if the file uses `pull_request_target` or `workflow_run`, or if a `runs-on` mentions `self-hosted`, `vars.` or a runner label without the fork guard expression `github.event.pull_request.head.repo.full_name == github.repository`. Files: `scripts/check-ci-safety.sh`, `scripts/check.sh`. **AC-4, AC-5.**
3. Document the setup in a new "Self-hosted runner" section of `docs/DEVELOPMENT.md`: registering the runner, setting `CI_RUNNER`, the runner/fork truth table, and the hardening that lives in GitHub settings (ephemeral runner, non-root user, dedicated runner group for this repository only, no secrets or Docker socket on the host, "Require approval for all outside collaborators", fork PR workflows from outside collaborators set to require approval). Files: `docs/DEVELOPMENT.md`. **AC-6.**

## Acceptance criteria

- AC-1: With `CI_RUNNER` unset or empty, `runs-on` evaluates to `ubuntu-latest` (the truth table in `docs/DEVELOPMENT.md` shows it and the expression in `ci.yml` has the `vars.CI_RUNNER != ''` condition).
- AC-2: `ci.yml`'s `runs-on` returns `vars.CI_RUNNER` only when the event is not `pull_request` or the PR's head repository equals `github.repository`; a fork PR therefore runs on `ubuntu-latest`.
- AC-3: `ci.yml` keeps `permissions: contents: read`, has no `pull_request_target`, has `timeout-minutes`, and its checkout step sets `persist-credentials: false`.
- AC-4: `sh scripts/check-ci-safety.sh` exits 0 on the repository's workflows, and exits non-zero with a `FAIL:` line when run against a copy of `ci.yml` that contains `pull_request_target` and against a copy whose `runs-on` is `self-hosted` without the fork guard.
- AC-5: `sh scripts/check.sh` calls `scripts/check-ci-safety.sh`, and `sh scripts/check.sh` and `dash scripts/check.sh` exit 0.
- AC-6: `docs/DEVELOPMENT.md` has a "Self-hosted runner" section containing the registration steps, the `CI_RUNNER` variable, the truth table, and each hardening item listed in work item 3.

## Risks and out of scope

- The expression logic cannot be executed here (no Actions API access); it is verified by reading the expression and the truth table, and the first real run on the owner's runner confirms it.
- A same-repository branch PR from a collaborator with write access still runs on the self-hosted runner; that is the accepted trust boundary. Dependabot PRs are same-repository and also trusted.
- Out of scope: registering the runner (the owner does it), repository settings, other workflows (this repository has only `ci.yml` today), release automation (PR 19).

## Self-review

- Dependencies: WI-2 checks the workflow produced by WI-1 and WI-3 documents both; no item depends on a later one.
- Non-circular ACs: none depends on its own verification, Verify running, or the PR becoming ready.
- Coverage: WI-1: runner expression -> AC-1, AC-2; hardening keys -> AC-3. WI-2: guard script -> AC-4; hook in `check.sh` -> AC-5. WI-3: documentation -> AC-6. Every AC is covered by a work item.
- Consistency: all 15 pairs of the 6 ACs were checked against each other, the work items and the Goal, and no conflict was found.
- Size: 3 work items, 4 distinct files (`.github/workflows/ci.yml`, `scripts/check-ci-safety.sh`, `scripts/check.sh`, `docs/DEVELOPMENT.md`), 6 ACs. Small enough for one session.

## Amendments
