# Plan: Merge-strategy-agnostic workflow

## Goal

Update the RPI framework rules, phase skills, verify template, and generic `README.md` seed so the workflow works cleanly with any PR merge strategy (merge commit, squash, or rebase). Anything needed after merge lives in repository files under `docs/tasks/<id>/` rather than only in git history, and commit hashes are treated as informative references only.

Delivery branch: `task/20261220-merge-strategy-agnostic` targeting `main` via a draft pull request.

## Overlapping work

`none` — checked `gh pr list --state open` (empty), `git ls-remote --heads origin` (`refs/heads/main` and already-merged `refs/heads/task/20261220-git-hooks-and-ci`), and `docs/tasks/` (only completed `20261220-workflow-rules` and `20261220-git-hooks-and-ci`).

## Work items

1. **Define merge-strategy independence and file-based preservation rules in `.agents/rpi/WORKFLOW.md`.** Files: `.agents/rpi/WORKFLOW.md`.
   - In section 4 (`Lifecycle`), state explicitly that the framework works with any PR merge strategy (merge commit, squash, or rebase), that anything needed after merge must live in files under `docs/tasks/<id>/` rather than only in git history, and that commit hashes are informative references only.
   - In section 7 (`Backward transitions and defect loop`), replace "Preserve the preceding evidence in git history rather than as an active `verify.md`" with preserving the preceding failing verification evidence (verifier, session, informative revision, evidence table, overall verdict, and route/reason) in `docs/tasks/<id>/log.md` before removing `verify.md`.
   - In section 8 (`Closeout`), clarify that reported commit hashes are informative references only.
   - **AC-1, AC-2, AC-3.**
2. **Align the four phase skills and verify template with merge-strategy independence.** Files: `.agents/skills/rpi-research/SKILL.md`, `.agents/skills/rpi-plan/SKILL.md`, `.agents/skills/rpi-implement/SKILL.md`, `.agents/skills/rpi-verify/SKILL.md`, `docs/tasks/_template/verify.md`.
   - In `.agents/skills/rpi-verify/SKILL.md`, update step 7 (`Any FAIL`) and `## Output` so failing verification evidence is preserved in `docs/tasks/<id>/log.md` before removing `verify.md` rather than relying only on git history; clarify in step 2 that checking `plan.md` git history applies while the task branch is open; clarify in step 6, step 7, and `## Blocked` that the synced revision and reported commit hashes are informative references only while evidence lives in `verify.md`.
   - In `.agents/skills/rpi-implement/SKILL.md`, clarify in steps 2 and 3 that checking `plan.md` git history and merging (never rebasing or force-pushing) the base branch apply only while syncing the open task branch and do not restrict the PR's merge strategy into the base branch; clarify in step 9 that reported commit hashes are informative references only.
   - In `.agents/skills/rpi-research/SKILL.md` (step 8) and `.agents/skills/rpi-plan/SKILL.md` (step 8.4), clarify that reported commit hashes are informative references only.
   - In `docs/tasks/_template/verify.md`, update the `Synced revision` line to mark `<commit>` as an informative reference only.
   - **AC-4, AC-5, AC-6, AC-7.**
3. **Document merge-strategy independence in the generic `README.md` seed and confirm checks pass.** Files: `README.md`.
   - Add a concise statement in `README.md` noting that the workflow works with any merge strategy (merge commit, squash, or rebase), that everything needed after merge lives in files under `docs/tasks/<id>/`, and that commit hashes are informative references only.
   - Keep `README.md` generic (no kit-specific contributor notes, internal task references, or links to `docs/DEVELOPMENT.md`).
   - Run the check and test suites to confirm no workflow or template regression.
   - **AC-8, AC-9.**

## Acceptance criteria

- AC-1: `.agents/rpi/WORKFLOW.md` states that the framework works with any merge strategy (merge commit, squash, or rebase), that anything needed after merge must live in files under `docs/tasks/<id>/` rather than only in git history, and that commit hashes are informative references only.
- AC-2: `.agents/rpi/WORKFLOW.md` section 7 instructs preserving preceding failing verification evidence in `docs/tasks/<id>/log.md` before removing `verify.md`, instead of preserving it only in git history.
- AC-3: `.agents/rpi/WORKFLOW.md` section 8 clarifies that commit hashes reported at closeout are informative references only.
- AC-4: `.agents/skills/rpi-verify/SKILL.md` instructs preserving failing verification evidence in `docs/tasks/<id>/log.md` before removing `verify.md` (in both step 7 and `## Output`), does not rely only on git history for failing reports, and clarifies that the synced revision and reported commit hashes are informative references only.
- AC-5: `.agents/skills/rpi-implement/SKILL.md` clarifies that checking `plan.md` git history and merging (not rebasing or force-pushing) when syncing apply to the open task branch only and do not restrict the PR merge strategy into the base branch, and clarifies that reported commit hashes are informative references only.
- AC-6: `.agents/skills/rpi-research/SKILL.md` and `.agents/skills/rpi-plan/SKILL.md` clarify that reported commit hashes are informative references only.
- AC-7: `docs/tasks/_template/verify.md` marks the `Synced revision` line as an informative reference only, has no YAML frontmatter, and preserves the valid evidence table format.
- AC-8: `README.md` states that the workflow works with any merge strategy (merge commit, squash, or rebase) with post-merge state and evidence living in files and commit hashes as informative references only, and remains generic with no kit-specific notes, internal task references, or links to `docs/DEVELOPMENT.md`.
- AC-9: `sh scripts/check.sh`, `dash scripts/check.sh`, `sh scripts/test-rpi-check.sh`, and `dash scripts/test-rpi-check.sh` all exit 0.

## Risks and out of scope

- Keeping failing verification evidence inside `log.md` makes `log.md` longer when multiple Verify attempts fail, but avoids introducing a new required file or changing `scripts/rpi-check.sh` and `task.yaml` schema `"1"`.
- No changes to `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`, `.agents/rpi/export-paths.txt`, `.agents/rpi/hooks/pre-push`, `AGENTS.md`, `scripts/check.sh`, `docs/DEVELOPMENT.md`, or `.github/workflows/ci.yml` are needed; the offline checker already ignores git history and merge topology.
- Retroactively rewriting completed task folders (`docs/tasks/20261220-*`) is out of scope.
- Enforcing server-side merge strategy settings or branch protection is out of scope.

## Self-review

- **Dependencies:** PASS — WI-1 defines the canonical workflow rules in `.agents/rpi/WORKFLOW.md`; WI-2 aligns the four phase skills and verify template with those rules; WI-3 updates the generic `README.md` seed and runs verification. No item depends on a later one.
- **Non-circular ACs:** PASS — Every AC is objectively checkable against file contents or shell command exit codes; none depends on Verify running or PR readiness.
- **Coverage:** PASS — WI-1 covers AC-1..AC-3; WI-2 covers AC-4..AC-7; WI-3 covers AC-8..AC-9.
- **Size:** 3 work items, 7 distinct repository files, 9 acceptance criteria. PASS — small, focused, and easy to implement and review in one session.

## Amendments
