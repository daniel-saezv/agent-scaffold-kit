# Research: Framework-owned git hooks and optional CI

## Question

How should this dedicated workflow task add framework-owned git hooks (`pre-push` blocking direct pushes to the base branch and running `scripts/check.sh`), update docs so host enforcement (branch protection, required CI) is stated as optional and never assumed, and add an optional, informational CI workflow for rpi-kit's own repository that is not exported?

## Findings

1. **Ownership and dedicated task requirement:** `.agents/rpi/WORKFLOW.md:181-185` limits framework changes to dedicated workflow tasks and lists framework-owned paths (`.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`) vs. project-owned paths (`AGENTS.md`, `scripts/check.sh`, real `docs/tasks/<id>/`). This is a dedicated workflow task.
2. **Export manifest:** `.agents/rpi/export-paths.txt:1-10` is the sole export manifest (`docs/DEVELOPMENT.md:38`). It exports `.agents/rpi`, the four `rpi-*` skills, `docs/tasks/_template`, `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`, and the three generic root seeds (`AGENTS.md`, `README.md`, `scripts/check.sh`). It omits `docs/DEVELOPMENT.md` and does not list `.github/`.
3. **Current CI wording assumes enforcement:** `README.md:28-32` currently states: "Enforce `sh scripts/check.sh` in your CI pipeline on every pull request so workflow and project checks both block merges on failure." This treats required CI as mandatory/expected rather than optional and never assumed.
4. **No existing git hooks or CI workflow:** There are currently no `.github/` directory or git hook files in the repository. `scripts/check.sh:1-34` runs `sh "$ROOT/scripts/rpi-check.sh" "$ROOT"` and provides the project-checks hook section; `docs/DEVELOPMENT.md:26-32` also requires running `sh scripts/check.sh`, `dash scripts/check.sh`, `sh scripts/test-rpi-check.sh`, and `dash scripts/test-rpi-check.sh`.
5. **Base-branch resolution convention:** `.agents/rpi/WORKFLOW.md:17` requires resolving the remote base branch with `git ls-remote --symref origin HEAD` and never assuming `main`. A `pre-push` hook can resolve the base branch via `git symbolic-ref --quiet --short refs/remotes/origin/HEAD` (falling back to `git ls-remote --symref origin HEAD`) and fail closed if the remote base branch cannot be determined.
6. **Generic root seed constraint:** `docs/DEVELOPMENT.md:5-11` requires keeping `AGENTS.md`, `README.md`, and `scripts/check.sh` generic (no kit-specific contributor notes, internal task references, or links to `docs/DEVELOPMENT.md`).
7. **Checker scaffold requirements:** `scripts/rpi-check.sh:395-408` checks the required scaffold files and `docs/tasks/_template/`, and does not currently check for `.agents/rpi/hooks/pre-push` or any CI workflow. Adding `.agents/rpi/hooks/` keeps the hook inside an existing framework-owned, exported directory without creating a new top-level directory that could collide with an adopting project's own `.githooks/`.

## Overlapping work

`none` — checked `gh pr list --state open` (empty), `git ls-remote --heads origin` (only `refs/heads/main`), and existing task folders under `docs/tasks/` (only completed `20261220-workflow-rules`).

## Open questions

- **Hook location:** Place the framework-owned hook at `.agents/rpi/hooks/pre-push` (already covered by `.agents/rpi` in `export-paths.txt` and ownership lists, avoids colliding with project `.githooks/`) vs. a new top-level `.githooks/pre-push`. Plan recommends `.agents/rpi/hooks/pre-push`.
- **Base-branch resolution offline:** In offline environments without `refs/remotes/origin/HEAD` set locally, should `pre-push` fail closed with instructions to run `git remote set-head origin -a` or fall back to checking `origin`? Plan will use local `refs/remotes/origin/HEAD`, then `git ls-remote --symref origin HEAD`, and fail closed if neither resolves.
- **Test coverage:** Should `scripts/test-rpi-check.sh` remain focused on `rpi-check.sh` with a new standalone check/test for the `pre-push` hook (or a section in `scripts/check.sh`)? Plan will test `pre-push` behavior using isolated temp git repos without mutating this repository.
