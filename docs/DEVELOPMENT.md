# Development Guide

Contributor notes for developing this workflow kit itself. This file is **not** exported to adopting projects (it is intentionally omitted from `.agents/rpi/export-paths.txt`).

## Generic seeds

Dedicated generic seeds for adopting repositories live under `.agents/rpi/seeds/` (framework-owned, included in `.agents/rpi/`):

- `.agents/rpi/seeds/AGENTS.md` — copied to `AGENTS.md` when absent
- `.agents/rpi/seeds/README.md` — copied to `README.md` when absent
- `.agents/rpi/seeds/check.sh` — copied to `scripts/check.sh` (executable) when absent

Keep these seed files generic and usable in any adopting project without edits (no kit-specific contributor notes, internal task references, or links to `docs/DEVELOPMENT.md`). The repository's own root `README.md` describes `rpi-kit` itself and is not exported.

## Framework development

Modify framework-owned files only in a dedicated workflow task, following `.agents/rpi/WORKFLOW.md`. The framework-owned paths are:

- `.agents/rpi/` (including `seeds/`)
- `.agents/skills/rpi-research/`
- `.agents/skills/rpi-plan/`
- `.agents/skills/rpi-implement/`
- `.agents/skills/rpi-verify/`
- `docs/tasks/_template/`
- `scripts/rpi-check.sh`
- `scripts/test-rpi-check.sh`

Before finishing any phase or opening a pull request, run both entry points and both test harnesses under both `sh` and `dash`:

```sh
sh scripts/check.sh
dash scripts/check.sh
sh scripts/test-rpi-check.sh
dash scripts/test-rpi-check.sh
sh scripts/test-install.sh
dash scripts/test-install.sh
sh scripts/test-upgrade.sh
dash scripts/test-upgrade.sh
```

Enable the framework-owned `pre-push` hook locally with `git config core.hooksPath .agents/rpi/hooks`. This repository also includes an optional, informational GitHub Actions workflow at `.github/workflows/ci.yml` that runs the eight commands above on `pull_request` and `push`. It applies to `rpi-kit`'s own repository only and is intentionally **not** exported (omitted from `.agents/rpi/export-paths.txt`). Host enforcement such as branch protection or required CI is optional and never assumed.

### Self-hosted runner

`.github/workflows/ci.yml` can run on a self-hosted runner that you register yourself. It is safe to keep when the repository is public: the runner is used only for trusted code.

1. Register the runner: Settings -> Actions -> Runners -> New self-hosted runner. Give it a dedicated label (for example `oci-ci`) and install it as a service.
2. Set the repository variable `CI_RUNNER` (Settings -> Secrets and variables -> Actions -> Variables) to that label. Unset or empty means GitHub-hosted `ubuntu-latest`.

Which runner a run uses (`CI_RUNNER` set to a label):

| Event | Runner |
|---|---|
| `push` | `CI_RUNNER` |
| `pull_request` from a branch of this repository | `CI_RUNNER` |
| `pull_request` from a fork | `ubuntu-latest` |
| any event, `CI_RUNNER` unset or empty | `ubuntu-latest` |

`scripts/check-ci-safety.sh` (called by `scripts/check.sh`) fails if a workflow uses `pull_request_target` or `workflow_run`, or if a `runs-on` that is not a plain GitHub-hosted label lacks the fork guard. Settings a workflow file cannot enforce, to apply on GitHub and on the runner host:

- Register the runner as ephemeral (`config.sh --ephemeral`) and run it as a non-root user.
- Put it in a runner group limited to this repository, with a dedicated label.
- Keep secrets, SSH keys, cloud credentials and the Docker socket off that host.
- Settings -> Actions -> General -> "Fork pull request workflows": require approval for all outside collaborators.
- Pushes and same-repository pull requests come from people with write access, so treat write access as the trust boundary.

`scripts/test-rpi-check.sh`, `scripts/test-install.sh`, and `scripts/test-upgrade.sh` create isolated temporary fixtures outside the repository and clean them up on exit. Do not commit test fixtures to the repository.

### Checker rule IDs

Every rule that `scripts/rpi-check.sh` enforces has a stable ID (`RPI-...`). The ID is printed in each rule's diagnostics as `FAIL: [<ID>] ...` and documented at the start of the rule's bullet in `.agents/rpi/CHECKER.md`. Add or change detailed rules only in that reference; keep routine state syntax and lifecycle instructions in `.agents/rpi/WORKFLOW.md`. Adding a rule to `scripts/rpi-check.sh` requires all of the following:

- a new ID passed to `fail` (or to the awk `err` helpers), never a renamed or reused one;
- a bullet for it in `.agents/rpi/CHECKER.md` starting with the ID in backticks;
- in `scripts/test-rpi-check.sh`, at least one failing case (a `run_case 1` whose expected diagnostic starts with `[<ID>] `) and at least one passing case (a `run_case 0` tagged with the ID).

`scripts/test-rpi-check.sh` fails, naming the ID, if any of these is missing, or if `CHECKER.md` documents an ID that the checker does not use. It extracts IDs from the reference, so the reference and checker remain the coverage contract. Any `RPI-...` token in `scripts/rpi-check.sh` counts as a rule, so do not write literal IDs in its comments. To retire a rule, remove it from the checker, its bullet, and its test cases, and add its ID to the retired list.

## Installing into a project

Use the dependency-free POSIX `sh` installer:

```sh
sh scripts/install.sh /path/to/target-repo
```

`.agents/rpi/export-paths.txt` lists the framework-owned paths only (one literal repository-relative file or directory per line, with no globs). It omits root `AGENTS.md`, `README.md`, `scripts/check.sh`, `scripts/install.sh`, `scripts/test-install.sh`, `skills/install-rpi-kit/`, `docs/DEVELOPMENT.md`, and `.github/workflows/ci.yml`.

`scripts/install.sh [--dry-run] [--yes] <target>` also handles repositories with an existing agent setup: it plans everything before writing, refuses on a differing same-named skill (`.agents/skills/` and `.claude/skills/`), and, with consent (one prompt in a terminal, otherwise `--yes`), appends marked `read-first` blocks to existing instruction files and a marked `run-check` block to an existing shell `scripts/check.sh`. It leaves git config alone when another hook manager is detected. `scripts/upgrade.sh` reports the blocks and refuses on malformed markers but never rewrites them. The block markers are `rpi-kit:begin <name>` / `rpi-kit:end <name>`; the candidate file list lives in both `scripts/install.sh` and `scripts/upgrade.sh` and must be kept in sync. Hook chaining: when another hook manager is detected (`core.hooksPath` in any scope, an existing `.git/hooks/pre-push`, husky, lefthook, pre-commit, simple-git-hooks), the installer leaves git config alone and prints how to chain: call `sh .agents/rpi/hooks/pre-push "$@"` from the existing pre-push hook with stdin forwarded, or at minimum run `sh scripts/rpi-check.sh`. Removal recipe: delete the lines from `rpi-kit:begin <name>` through `rpi-kit:end <name>`, for example `sed '/rpi-kit:begin read-first/,/rpi-kit:end read-first/d' FILE > FILE.new && mv FILE.new FILE`; a file that had no final newline is restored plus one final newline. A shell `scripts/check.sh` with CRLF line endings is reported, not edited. `scripts/test-install.sh` exercises the prompt through `script(1)` and prints a SKIP notice where it is unavailable.

### Install skill

`skills/install-rpi-kit/SKILL.md` is a kit-only skill in Agent Skills format that tells any agent how to install rpi-kit into its current repository (fetch a pinned version, dry-run, wait for approval, install, check with `sh scripts/rpi-check.sh` without gating on project checks, commit as the first commit of the adoption task on a new branch, and open a draft pull request reused by the adoption task). It is intentionally **not** exported (not in `.agents/rpi/export-paths.txt`) and does not live under `.agents/skills/`, so it is neither framework-owned nor picked up as a skill of the kit's own repository. `scripts/test-install.sh` checks its frontmatter (`name` equal to the folder name, lowercase letters, digits, and single hyphens of at most 64 characters; nonblank `description` of at most 1024 characters), that its `Pinned version:` line equals `.agents/rpi/VERSION`, that step 8 gates only on `sh scripts/rpi-check.sh` and step 10 opens a draft pull request, that the manifest does not list `skills`, and that an install does not create `skills/`.

The skill fetches the tag `v<version>` by default; see [Releasing](#releasing) for the steps.

`scripts/install.sh` copies each manifest entry and each seed from `.agents/rpi/seeds/` without overwriting any existing file, and sets `core.hooksPath` to `.agents/rpi/hooks` when the target is a git repository with no conflicting `core.hooksPath`. `scripts/install.sh` never upgrades.

## Releasing

A release is a version bump merged to the base branch, followed by a tag. Do the release as a dedicated workflow task, because `.agents/rpi/VERSION` is framework-owned.

1. Write the new `MAJOR.MINOR.PATCH` to `.agents/rpi/VERSION`.
2. Set `Pinned version:` in `skills/install-rpi-kit/SKILL.md` and the version in the `scripts/upgrade.sh` example in `README.md` to the same value. `scripts/test-install.sh` fails if the skill pin differs from `VERSION`; the tests do not hardcode the version.
3. Run the eight commands listed under "Framework development"; all must exit 0.
4. Merge the pull request to the base branch.
5. After the merge, the human creates and pushes the annotated tag on the merge result: `git tag -a v<version> -m "rpi-kit <version>" <commit>` and `git push origin v<version>`. Agents never create the tag.
6. Check the tag: `git clone --depth 1 --branch v<version> <repository-url> <empty-dir>` and confirm that `<empty-dir>/.agents/rpi/VERSION` equals `<version>`.

Until the tag exists, the install skill reports a missing tag and asks for a commit hash. `scripts/test-install.sh` ignores the caller's global and system git configuration (it unsets `GIT_CONFIG_GLOBAL`, `GIT_CONFIG_SYSTEM`, and related variables and uses an empty `HOME`), so it passes regardless of the environment.

## Upgrading a project

```sh
sh scripts/upgrade.sh /path/to/target-repo <version>
```

`.agents/rpi/VERSION` holds the kit version (`MAJOR.MINOR.PATCH`) and `.agents/rpi/task-schemas.txt` lists the supported task `schema` values, one per line. Both are exported with `.agents/rpi/`, so an installed project records the version it holds. Bump `VERSION` when releasing, and update `task-schemas.txt` and `scripts/rpi-check.sh` together when a task schema changes. `scripts/upgrade.sh` and `scripts/test-upgrade.sh` are kit-only and not in `.agents/rpi/export-paths.txt`. Version 0.2.0 migrates real schema-1 task states to schema 2, adding blank independent Plan review fields and preserving other state. It stages schema migrations and framework paths before writes, rejects symlinked task paths, supports retries with mixed schema-1/schema-2 states, and writes the new version marker after migrations. It refuses without changing anything on a version mismatch, downgrade, missing install, symlinked framework or task path, or unsupported real-task schema.
