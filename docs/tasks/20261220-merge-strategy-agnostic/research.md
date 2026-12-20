# Research: Merge-strategy-agnostic workflow

## Question

How should this dedicated workflow task make the RPI framework work with any merge strategy (merge commit, squash, or rebase), ensuring everything needed after merge lives in repository files rather than only in git history, with commit hashes treated as informative references only?

## Findings

1. **Ownership and dedicated task requirement:** `.agents/rpi/WORKFLOW.md` section 10 limits modifications to framework-owned paths (`.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`) to dedicated workflow tasks. The user explicitly requested this as a dedicated workflow task.
2. **Failing verification evidence is currently preserved only in git history:**
   - `.agents/rpi/WORKFLOW.md:139` instructs: "Preserve the preceding evidence in git history rather than as an active `verify.md`."
   - `.agents/skills/rpi-verify/SKILL.md:36` instructs on any `FAIL`: "commit and push the failing report at `verify` / `approved`, so git history keeps it... Then follow the 'Backward transitions and defect loop' section of the workflow in a second commit: remove `verify.md`, clear `verify_tool`, `verify_model`, and `verify_skipped_reason`, and choose the route."
   - `.agents/skills/rpi-verify/SKILL.md:55` repeats: "with the failing report kept in git history."
   - Under a **squash merge**, intermediate commits on the task branch are collapsed into one commit on the base branch, so a `verify.md` added in one commit and deleted in the next disappears from base-branch history completely. Under a **rebase merge**, original commit hashes also change.
3. **Why `verify.md` cannot simply remain active:** `scripts/rpi-check.sh:438` enforces `verify.md is only allowed in the verify phase` (and line 437 prevents it from coexisting with `verify_skipped_reason`). `log.md`, however, is prose-only Markdown with no YAML frontmatter and no strict section/table rules in `scripts/rpi-check.sh`. Preserving the failing verification evidence (verifier, session, informative revision, evidence table, and verdict/route reason) in `docs/tasks/<id>/log.md` before removing `verify.md` keeps it in files across all merge strategies without changing the `task.yaml` schema or adding a new required template file.
4. **Commit hashes are not explicitly marked as informative references only:**
   - `.agents/rpi/WORKFLOW.md:181` says "Report the commit hash and push outcome."
   - `.agents/skills/rpi-research/SKILL.md:23`, `.agents/skills/rpi-plan/SKILL.md:32`, `.agents/skills/rpi-implement/SKILL.md:27`, and `.agents/skills/rpi-verify/SKILL.md:39` repeat reporting commit hashes at closeout.
   - `docs/tasks/_template/verify.md:4` has `Synced revision: <commit>.`, and `.agents/skills/rpi-verify/SKILL.md:29` and `:49` state that results bind to the synced revision recorded in `verify.md`. After a squash or rebase merge, that task-branch commit hash may no longer exist on the base branch. Clarifying that commit hashes are informative references only (and that the evidence, verdict, and task state live in the committed files themselves) removes the dependency on immutable commit SHAs.
5. **Pre-merge task-branch history checks are scoped to the open branch:**
   - `.agents/skills/rpi-implement/SKILL.md:19` and `.agents/skills/rpi-verify/SKILL.md:24` instruct checking `plan.md`'s git history to confirm no content edits occurred since approval.
   - `.agents/skills/rpi-implement/SKILL.md:21` instructs merging (not rebasing or force-pushing) the base branch into the task branch when syncing an open branch.
   - These rules apply while the task branch is open and unmerged; they do not restrict which merge strategy (merge commit, squash, or rebase) is used to merge the PR into the base branch. Making that distinction explicit prevents confusion between open-branch syncing and PR merge strategy.
6. **Offline checker is already merge-strategy-agnostic:** `scripts/rpi-check.sh` inspects only files in the working tree (no `git` commands at all). `.agents/rpi/WORKFLOW.md:52` already states it checks files offline and does not check merges. No changes to `scripts/rpi-check.sh` or `scripts/test-rpi-check.sh` are required.
7. **Shallow clones reinforce the rule:** This repository checkout itself is grafted (single commit `1d85d5c` on `main`), confirming that post-merge workflows cannot assume full intermediate git history is available.
8. **Generic root seed constraint:** `docs/DEVELOPMENT.md:5-11` requires keeping `AGENTS.md`, `README.md`, and `scripts/check.sh` generic with no kit-specific contributor notes or links to `docs/DEVELOPMENT.md`. `README.md` currently describes lifecycle phases and `verified` completion (`README.md:5-14`) without stating merge-strategy independence.
9. **Export manifest:** `.agents/rpi/export-paths.txt` already covers `.agents/rpi`, all four `rpi-*` skills, `docs/tasks/_template`, and `README.md`. No changes to `.agents/rpi/export-paths.txt` are needed.

## Overlapping work

`none` — checked `gh pr list --state open` (empty), `git ls-remote --heads origin` (`refs/heads/main` and already-merged `refs/heads/task/20261220-git-hooks-and-ci`), and `docs/tasks/` (only completed `20261220-workflow-rules` and `20261220-git-hooks-and-ci`).

## Open questions

- **Where to preserve failing `verify.md` evidence:** This research recommends appending the failing report details (verifier, session, informative synced revision, evidence table, overall verdict, and transition route/reason) to `docs/tasks/<id>/log.md` before removing `verify.md`, rather than introducing a new file (such as `verify-history.md`) or changing `scripts/rpi-check.sh`. That keeps the file set and schema unchanged while ensuring failing verification evidence survives squash, rebase, and merge-commit strategies.
- **Open-branch sync vs. PR merge strategy:** Keep the existing rule to merge (not rebase or force-push) the base branch into an open task branch during Implement while explicitly documenting that merging the PR into the base branch may use merge commit, squash, or rebase.
- **Re-verifying pre-merge `plan.md` edits:** Keep checking `plan.md` git history while the PR branch is open, and clarify that this check is only for the open task branch (not post-merge history).
