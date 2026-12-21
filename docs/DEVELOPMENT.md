# Development Guide

Maintainer notes for developing this workflow kit itself. If you want to report a problem or propose a change, start with [CONTRIBUTING.md](../CONTRIBUTING.md). This file is **not** exported to adopting projects (it is intentionally omitted from `.agents/rpi/export-paths.txt`).

## Generic seeds

Dedicated generic seeds for adopting repositories live under `.agents/rpi/seeds/` (framework-owned kit source, but not exported into an adopting project):

- `.agents/rpi/seeds/AGENTS.md` — copied to `AGENTS.md` when absent
- `.agents/rpi/seeds/README.md` — copied to `README.md` when absent
- `.agents/rpi/seeds/check.sh` — copied to `scripts/check.sh` (executable) when absent

Keep these seed files generic and usable in any adopting project without edits (no kit-specific contributor notes, internal task references, or links to `docs/DEVELOPMENT.md`). The repository's own root `README.md` describes `agent-scaffold-kit` itself and is not exported.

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

Keep `.agents/rpi/WORKFLOW.md` to at most 160 physical lines and each `.agents/skills/rpi-*/SKILL.md` to at most 80 physical lines, including frontmatter and blank lines. These budgets are guidance only. Rare cases belong in the on-demand references (`REWORK.md`, `PROFILES.md`, `SETUP.md`) and file formats in `CHECKER.md`, so the routine reads stay short.

Before finishing any phase or opening a pull request, run the four deduplicated verification commands:

```sh
sh scripts/check.sh
sh scripts/test-rpi-check.sh
sh scripts/test-install.sh
sh scripts/test-upgrade.sh
```

`scripts/check.sh` already runs `scripts/rpi-check.sh` and `scripts/test-release-check.sh` under both `sh` and `dash`, and `scripts/test-rpi-check.sh` already runs every case under both `sh` and `dash` internally. On `ubuntu-latest`, `/bin/sh` is `dash`.

Enable the framework-owned `pre-push` hook locally with `git config core.hooksPath .agents/rpi/hooks`. This repository includes a kit-only GitHub Actions workflow named `CI` at `.github/workflows/ci.yml` that runs on `pull_request` targeting `main` (no duplicate branch `push` trigger), cancels superseded runs via `concurrency`, and executes two parallel jobs: `Release guard` and `Checks` (running the four commands above). It applies to `agent-scaffold-kit`'s own repository only and is intentionally **not** exported (omitted from `.agents/rpi/export-paths.txt`). For adopting repositories, host enforcement remains optional and never assumed.

### Host configuration (required for enforcement)

Repository ruleset and Actions settings APIs return HTTP `403` to agents, so a human must configure the host once in GitHub:

1. **Require status checks on `main`:** Open **Settings → Rules → Rulesets → `default` → Require status checks to pass**, and add the exact check names:
   - `Release guard`
   - `Checks`
2. **Allow agent-opened PR workflows to run automatically:** Open **Settings → Actions → General**, confirm Actions permissions allow workflows to run on pull requests opened by agents/collaborators without manual approval stalling checks.

`scripts/test-rpi-check.sh`, `scripts/test-install.sh`, and `scripts/test-upgrade.sh` create isolated temporary fixtures outside the repository and clean them up on exit. Do not commit test fixtures to the repository.

### Checker rule IDs

Every rule that `scripts/rpi-check.sh` enforces has a stable ID (`RPI-...`). The ID is printed in each rule's diagnostics as `FAIL: [<ID>] ...` and documented at the start of the rule's bullet in `.agents/rpi/CHECKER.md`. Add or change detailed rules and file formats only in that reference; keep the lifecycle and routine instructions in `.agents/rpi/WORKFLOW.md`. Adding a rule to `scripts/rpi-check.sh` requires all of the following:

- a new ID passed to `fail` (or to the awk `err` helpers), never a renamed or reused one;
- a bullet for it in `.agents/rpi/CHECKER.md` starting with the ID in backticks;
- in `scripts/test-rpi-check.sh`, at least one failing case (a `run_case 1` whose expected diagnostic starts with `[<ID>] `) and at least one passing case (a `run_case 0` tagged with the ID).

`scripts/test-rpi-check.sh` fails, naming the ID, if any of these is missing, or if `CHECKER.md` documents an ID that the checker does not use. It extracts IDs from the reference, so the reference and checker remain the coverage contract. Any `RPI-...` token in `scripts/rpi-check.sh` counts as a rule, so do not write literal IDs in its comments. To retire a rule, remove it from the checker, its bullet, and its test cases, and add its ID to the retired list.

## Installing into a project

Use the dependency-free POSIX `sh` installer:

```sh
sh scripts/install.sh /path/to/target-repo
```

`.agents/rpi/export-paths.txt` is an explicit allowlist of the framework-owned runtime paths only (one literal repository-relative file or directory per line, with no globs). It omits `.agents/rpi/seeds/`, `scripts/test-rpi-check.sh`, root `AGENTS.md`, `README.md`, `scripts/check.sh`, `scripts/install.sh`, `scripts/test-install.sh`, `scripts/upgrade.sh`, `scripts/test-upgrade.sh`, `skills/install-rpi-kit/`, `docs/DEVELOPMENT.md`, and `.github/workflows/ci.yml`. The public-product files are kit-only as well and are not exported: root `LICENSE`, `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, `docs/INSTALL.md`, `docs/UPGRADE.md`, and `.github/ISSUE_TEMPLATE/`.

The license reaches adopting repositories through `.agents/rpi/LICENSE`, which is listed in the manifest. It must stay byte-identical to the root `LICENSE`; `scripts/test-install.sh` fails when the two differ.

`scripts/install.sh [--dry-run] [--yes] <target>` also handles repositories with an existing agent setup: it plans everything before writing, refuses on a differing same-named skill (`.agents/skills/` and `.claude/skills/`), and, with consent (one prompt in a terminal, otherwise `--yes`), appends marked `read-first` blocks to existing instruction files and a marked `run-check` block to an existing shell `scripts/check.sh`. It leaves git config alone when another hook manager is detected. `scripts/upgrade.sh [--dry-run] [--yes] <target> <version>` uses the same consent model, adds missing marked blocks, and updates outdated marked block bodies while refusing malformed markers. The block markers are `rpi-kit:begin <name>` / `rpi-kit:end <name>`; the candidate file list lives in both `scripts/install.sh` and `scripts/upgrade.sh` and must be kept in sync. Hook chaining: when another hook manager or real active hook is detected (`core.hooksPath` in any scope, an executable or symlinked hook under the active hooks directory, husky, lefthook, pre-commit, simple-git-hooks), the installer leaves git config alone and prints how to chain: call `sh .agents/rpi/hooks/pre-push "$@"` from the existing pre-push hook with stdin forwarded, or at minimum run `sh scripts/rpi-check.sh`. `.sample` hook files are ignored. Removal recipe: delete the lines from `rpi-kit:begin <name>` through `rpi-kit:end <name>`, for example `sed '/rpi-kit:begin read-first/,/rpi-kit:end read-first/d' FILE > FILE.new && mv FILE.new FILE`; a file that had no final newline is restored plus one final newline. A shell `scripts/check.sh` with CRLF line endings is reported, not edited. `scripts/test-install.sh` exercises the prompt through `script(1)` and prints a SKIP notice where it is unavailable.

### Install skill

`skills/install-rpi-kit/SKILL.md` is a kit-only skill in Agent Skills format that tells any agent how to install agent-scaffold-kit into its current repository (fetch a pinned version, preflight, create the install branch, dry-run, ask one explicit approval question, stop on decline, install and check with `sh scripts/rpi-check.sh` without gating on project checks, and deliver the first commit of the adoption task in a draft pull request). It is intentionally **not** exported (not in `.agents/rpi/export-paths.txt`) and does not live under `.agents/skills/`, so it is neither framework-owned nor picked up as a skill of the kit's own repository. `scripts/test-install.sh` checks its frontmatter (`name` equal to the folder name, lowercase letters, digits, and single hyphens of at most 64 characters; nonblank `description` of at most 1024 characters), that its `Pinned version:` line equals `.agents/rpi/VERSION`, that it has at most eight top-level numbered steps, that step 7 gates only on `sh scripts/rpi-check.sh` (not `sh scripts/check.sh`) and step 8 opens a draft pull request, that the manifest does not list `skills`, and that an install does not create `skills/`.

The skill fetches the tag `v<version>` by default; see [Releasing](#releasing) for the steps.

`scripts/install.sh` copies each manifest entry and each seed from `.agents/rpi/seeds/` without overwriting any existing file, and sets `core.hooksPath` to `.agents/rpi/hooks` only when the target is a git repository with no active hooks or detected hook-manager configuration (`.sample` files are ignored). `scripts/install.sh` never upgrades.

## Releasing

A release is automatic: merging a version bump to the base branch is the sole human release decision. Do the version change as a dedicated workflow task, because `.agents/rpi/VERSION` is framework-owned.

1. Write the new `MAJOR.MINOR.PATCH` to `.agents/rpi/VERSION`.
2. Set `Pinned version:` in `skills/install-rpi-kit/SKILL.md` and the version in both the quick-start clone command (`--branch v<version>`) and the `scripts/upgrade.sh` example in `README.md` to the same value. `scripts/test-install.sh` fails if the skill pin differs from `VERSION`.
3. Run the four commands listed under "Framework development"; all must exit 0. Pull-request CI also runs `scripts/release-check.sh` and requires framework-owned changes to include a version bump.
4. Merge the pull request to the base branch. The human makes no separate tag decision.
5. Push to the default branch triggers `.github/workflows/release.yml`. It reruns every check and skips publication successfully when the version is unchanged. For a version change, it creates an annotated `v<version>` tag at the merge commit and publishes the GitHub Release.
6. Verify the tag: `git clone --depth 1 --branch v<version> <repository-url> <empty-dir>` and confirm that `<empty-dir>/.agents/rpi/VERSION` equals `<version>`.

Agents never create, update, delete, or force-move tags or releases. A published tag and Release are immutable. A rerun accepts an existing tag only when it resolves to the same commit, and creates a missing Release without moving that tag; a tag at another commit or a failed lookup stops publication. `scripts/test-release-check.sh` verifies the version, tag, and publication guards under `sh` and `dash`; `scripts/test-install.sh` isolates caller git configuration.

## Upgrading a project

The [upgrade skill](../skills/upgrade-rpi-kit/SKILL.md) is a kit-only Agent Skills entry point. The exported `SETUP.md` links to it for short upgrade requests. It uses the official latest stable release, previews the full patch outside the target working tree, and replays the approved patch on a new branch in a linked worktree. The commit and push use the original checkout’s resolved hooks directory, including hooks generated in ignored paths.

### Exercise the agent workflow

Use a throwaway Git repository with a disposable bare remote and a default branch other than `main`. Install an older version, add a real schema-2 task with an executable file, and remove a current framework file to exercise a preview addition. Add a stale file under `docs/tasks/_template/` and use an `AGENTS.md` missing its workflow block to exercise a deletion and a marked-block addition. Commit that fixture and push only to the fixture remote.

1. Follow the skill from the short prompt and the skill link. Verify the release and tag commit against the official GitHub release. Compare the dry run and full staged diff with the expected changed paths, and compare the original checkout and remote refs before and after the preview. Exercise an ambiguous reply and a decline, then confirm that both leave the target untouched.
2. Approve a fresh preview and replay it in a linked worktree. Compare the full staged tree to the preview and compare real-task bytes and modes before and after. Run both target checks, verify the commit parent and destination ref, and confirm the configured hook runs. To cover relative hook paths, configure a path to an ignored directory in the original checkout and place a pre-commit hook there that refuses the commit. The replay should stop at the hook failure and leave the remote untouched. Use a provider stub or a disposable repository with PR support to check that the PR names the correct head and base, includes the check results, and is reused on retry.
3. Repeat with a schema-1 task to confirm refusal before approval. Exercise a dirty original checkout, missing version marker, unavailable or mismatched release, downgrade, moved base, replay difference, failed project check, occupied remote ref, and an empty upgrade. Confirm that these cases stop before delivery or require a new preview as specified by the skill.

### Manual upgrade command

```sh
sh scripts/upgrade.sh /path/to/target-repo <version>
```

`.agents/rpi/VERSION` holds the kit version (`MAJOR.MINOR.PATCH`) and `.agents/rpi/task-schemas.txt` lists the supported task `schema` values, one per line. Both are listed explicitly in `.agents/rpi/export-paths.txt`, so an installed project records the version it holds without receiving `.agents/rpi/seeds/` or `scripts/test-rpi-check.sh`. When upgrading from an older 0.3.x footprint, `scripts/upgrade.sh` prunes stale `.agents/rpi/seeds/` and `scripts/test-rpi-check.sh` entries while preserving project-owned files, real task folders, git config, and marked blocks. Bump `VERSION` when releasing, and update `task-schemas.txt` and `scripts/rpi-check.sh` together when a task schema changes. `scripts/upgrade.sh` and `scripts/test-upgrade.sh` are kit-only and not in `.agents/rpi/export-paths.txt`. Version 0.2.0 migrates real schema-1 task states to schema 2, adding blank independent Plan review fields and preserving other state. It stages schema migrations and framework paths before writes, rejects symlinked task paths, supports retries with mixed schema-1/schema-2 states, and writes the new version marker after migrations. It refuses without changing anything on a version mismatch, downgrade, missing install, symlinked framework or task path, malformed marked-block markers, or unsupported real-task schema.

Version 0.4.2 completes project-file reconciliation. `scripts/upgrade.sh [--dry-run] [--yes] <target-dir> <version>` previews missing and outdated canonical `read-first` / `run-check` blocks, applies framework replacements, and asks for the same affirmative consent as install before editing existing project-owned files. `--dry-run` changes nothing; `--yes` applies them non-interactively; a non-TTY run without `--yes` prints a shell-quoted rerun command. Linked instruction files are deduplicated, matching blocks are unchanged, already-wired project files are reported and skipped, and CRLF `scripts/check.sh` files remain manual-only. Same-version reruns apply pending marked-block edits and remain a no-op otherwise. Upgrade does not modify git hook configuration.
