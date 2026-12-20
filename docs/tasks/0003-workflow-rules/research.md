---
status: done
task: 0003-workflow-rules
phase: research
tool: copilot-cli
model: gemini-helium
updated: 2026-12-20
---

# Research: workflow rules, template hygiene, and checker hardening

## Question

What is the current behaviour of each requested adjustment (sections A–E, items 1–20), what options exist for template history hygiene (item 9) and parallel task-number collisions (item 10), and what conflicts exist with tasks `0001-bootstrap` and `0002-review-frontmatter`?

## Findings

### Baseline environment

- Remote `origin` points to `https://github.com/daniel-saezv/agent-scaffold-kit`. `refs/remotes/origin/HEAD` is unset locally; `git ls-remote --symref origin HEAD` resolves the default branch to `main` (`e58ce90fa5324ddbfbbe1f5c4302c3213d248a6d`).
- Both `sh` and `dash` (`/usr/bin/dash`) are installed, along with `gh` (`/usr/bin/gh`). `shellcheck` is not installed in `PATH`.
- Baseline `sh scripts/check.sh` and `dash scripts/check.sh` both print `OK` and exit `0`.
- Current line counts: `AGENTS.md` is 62 lines (budget: `<= 80`), `README.md` is 19 lines, `scripts/check.sh` is 251 lines.

### Current behaviour by item

#### A. Workflow rules (`AGENTS.md` + skills)

1. **Approval gate**: `AGENTS.md:33-35` requires `status: approved` before implementation, and `AGENTS.md:37-39` tells non-interactive runs to leave `plan.md` at `status: draft` and stop. Neither requires stopping unconditionally after writing a plan, nor requires explicit human approval referring to that plan in the current session, nor defines `approved_by`/`approved_at`, nor requires quoting the approval message in `log.md`. `rpi-plan/SKILL.md:21` says "stop and wait for human approval" without the explicit-reference rule. `rpi-implement/SKILL.md:15` checks only for `status: approved`.
2. **Invalidating approval on content edits**: Not documented anywhere in `AGENTS.md` or `.agents/skills/`.
3. **Defect loop**: Not documented anywhere in `AGENTS.md`, `.agents/skills/`, or `README.md`.
4. **Definition of done vs. status values**: `AGENTS.md:9` defines `scripts/check.sh` as the definition of "done". `rpi-implement/SKILL.md:19,24-25,32` tells agents to set both `log.md` and `plan.md` to `status: done` immediately when checks pass, with no pull-request merge gate.
5. **Plan-wrong halt in `rpi-implement`**: `rpi-implement/SKILL.md:17` only tells agents to record deviations in `log.md` with rationale; it does not stop implementation, revert `plan.md` to `draft`, or add an amendment when the plan is wrong or scope changes.
6. **Skipping research**: `rpi-plan/SKILL.md:10` says "(with `status: done` when research is applicable)". Nothing restricts skipping to trivial tasks or requires `"Research: skipped"` with a reason in `plan.md`.
7. **Duplication between `AGENTS.md` and skills**:
   - Plan-mode rule is repeated verbatim in `AGENTS.md:29-31` and `rpi-plan/SKILL.md:19`.
   - Approval-gate check is repeated in `AGENTS.md:33-35` and `rpi-implement/SKILL.md:15`.
   - Six-key frontmatter list is repeated in `AGENTS.md:43-60`, `rpi-research/SKILL.md:17,23`, `rpi-plan/SKILL.md:20,25`, and `rpi-implement/SKILL.md:24`.
   - Fixing files rather than loosening `scripts/check.sh` is repeated in `AGENTS.md:9` and `rpi-implement/SKILL.md:18`.

#### B. Templates

8. **`docs/tasks/_template/plan.md`**: Lines `1-7` have only the six basic frontmatter keys (no `approved_by` or `approved_at`), and lines `9-20` have `Goal`, `Files`, `Acceptance criteria`, `Risks`, and `Out of scope` (no `## Amendments` section).

#### C. Template hygiene

9. **Task history in template repo**: `docs/tasks/` currently contains `_template/`, `0001-bootstrap/`, `0002-review-frontmatter/`, and now `0003-workflow-rules/`. `README.md:7` instructs users to click **Use this template** or clone and remove `.git`, which copies all existing `000*` task folders into the new project. `AGENTS.md:62` says to copy `_template/` using the next sequential 4-digit number, and `scripts/check.sh:211-223` checks every `*.md` file under `docs/tasks/`.
10. **Parallel task-number collisions**: `AGENTS.md:62` and `README.md:11` say only to use the next sequential 4-digit number. There is no rule for two parallel branches/PRs selecting the same `NNNN` number.

#### D. `scripts/check.sh`

11. **YAML escape decoder**: `scripts/check.sh:41-103` implements a full double-quoted escape decoder (`\x`, `\u`, `\U`, `\a`, `\b`, `\t`, `\n`, `\N`, `\_`, `\L`, `\P`, etc.) and single-quoted `''` escaping (`scripts/check.sh:59-63`). It accepts `status: "draft"`, `status: 'draft'`, and `status: draft # comment`, and rejects trailing garbage after closing quotes (`scripts/check.sh:64-65`).
12. **Missing syntax rejections and BOM**:
    - `scripts/check.sh:107-108` uses `index(line, key ":") == 1` and passes `substr(line, length(key) + 2)` to `scalar()`, so `status:draft` (no space after `:`) is silently accepted as `draft`.
    - `scripts/check.sh:111-112` exits on the first matching key, so duplicate keys are silently ignored.
    - `scalar()` at `scripts/check.sh:47-54` does not reject block scalars (`>`, `|`, `>-`, `|+`, etc.) — `status: |` is treated as the plain string `|`.
    - `extract_frontmatter()` at `scripts/check.sh:22-26` checks `$0 != "---"` on `NR == 1` without stripping a leading UTF-8 BOM (`\xef\xbb\xbf`), so a BOM-prefixed file fails as missing frontmatter.
13. **Outside `_template/` validations**: `check_artifact()` (`scripts/check.sh:121-152`) validates only that all six keys exist and are non-empty and that `status` ∈ `{draft, approved, done}` (`scripts/check.sh:141-148`). It does not validate `phase` enum or filename match, `updated` ISO date format, `task` matching the folder name, or remaining template placeholders (`<tool>`, `<model>`, `NNNN-slug`, `YYYY-MM-DD`).
14. **Cross-file coherence**: `scripts/check.sh:211-220` checks each file independently inside a loop. There are no checks for:
    - `approved_by` and `approved_at` on `approved`/`done` `plan.md`;
    - `log.md` `status: done` requiring `plan.md` `status: done`;
    - `plan.md` `status: approved|done` requiring `research.md` `status: done` (when `research.md` exists) unless the plan states research was skipped.
15. **POSIX `sh` / `dash` and failure accumulation**: `scripts/check.sh:1-2` uses `#!/bin/sh` and `set -eu` with no external dependencies beyond standard POSIX utilities (`awk`, `find`, `sort`, `basename`, `dirname`, `printf`). Failures are accumulated via `fail()` (`scripts/check.sh:7-10`) and `loop_bad` (`scripts/check.sh:213-218`, `228-233`) before exiting at `scripts/check.sh:246-249`.

#### E. Delivery rules

16–20. **Branching and PR delivery**: None of `AGENTS.md`, `README.md`, or `.agents/skills/` mention branches, base-branch resolution from the remote, one branch per task, pull requests, PR description contents, or stopping when push/PR creation is unavailable.

### Options and recommendation for item 9 (template history hygiene)

- **Option 1 — Remove `docs/tasks/000*` from the default branch (`main`) and rely on git history / merged PRs (Recommended)**:
  - Keep only `docs/tasks/_template/` inside `docs/tasks/` on `main`.
  - GitHub **Use this template** gives downstream projects zero inherited task history and starts cleanly at `0001`.
  - `rpi-kit`'s own task history (`0001`–`0003`) remains preserved in git commits, closed/merged PRs, and (optionally) a tag.
  - `AGENTS.md` and `README.md` document that `rpi-kit` itself tracks workflow tasks on task branches/PRs and keeps `docs/tasks/` clean on the default branch (removing finished `000*` folders before or after merge — note: removing in a cleanup commit on a task's PR vs. keeping on the branch until review finishes; during review of task `0003`, `0003-workflow-rules/` stays in the PR so reviewers see it, and `0001`/`0002` are removed in task `0003`).
  - Trade-off: `0001`–`0003` are no longer browsable as files on `main` (only via git history/PRs). Note: to also keep `0003` out of `main` once merged, a tiny cleanup PR or pre-merge commit after review approval can remove `docs/tasks/0003-workflow-rules/` — documented as part of the template-repo rule.
- **Option 2 — Move `rpi-kit`'s tasks to a separate directory (e.g. `meta/tasks/`)**:
  - `docs/tasks/` stays clean on `main` so downstream tasks start at `0001`, and `rpi-kit`'s artifacts remain readable files.
  - Trade-off: Projects created via **Use this template** *still inherit* `meta/tasks/` and have to delete it manually. Also requires deciding whether `scripts/check.sh` validates `meta/tasks/`.
- **Option 3 — Document a post-clone cleanup step in `README.md` (e.g. `rm -rf docs/tasks/[0-9][0-9][0-9][0-9]-*`)**:
  - Keeps all files on `main` and preserves dogfooding artifacts in place.
  - Trade-off: Projects created via **Use this template** inherit `0001`–`0003` until a human remembers to run the cleanup command; fails the strict requirement that new projects must not inherit `rpi-kit`'s task history.

**Recommendation**: Option 1, because it is the only option where GitHub **Use this template** delivers a clean `docs/tasks/` with no inherited task history and no manual cleanup step. For `0001` and `0002`, task `0003` removes them from `docs/tasks/` on `main` (they remain in git history and PRs). `0003-workflow-rules/` itself stays on this PR branch for review and can be removed in a final cleanup commit/PR once reviewed, keeping the rule explicit in `AGENTS.md` and `README.md`.

### Options and recommendation for item 10 (task-number collisions)

- **Option 1 — Rebase and renumber on collision (Recommended)**:
  - Always pick the next sequential 4-digit number from the up-to-date base branch when starting a task.
  - If two parallel PRs choose the same `NNNN` number, the first PR merged keeps the number; the second PR rebases onto the updated base branch and renames its `docs/tasks/<NNNN-slug>/` folder and `task:` frontmatter field to the next free 4-digit number before merging.
  - Simple, human-readable, zero extra tooling or state files.
- **Option 2 — Date/timestamp or random-hash task IDs (e.g. `20261220-a1b2-slug`)**:
  - Virtually eliminates collisions without rebasing.
  - Trade-off: Breaks the existing 4-digit sequential `NNNN-slug` convention across `AGENTS.md`, `README.md`, templates, and existing tasks.
- **Option 3 — Central reservation issue/file**:
  - Trade-off: Adds coordination overhead and a shared-file merge conflict hotspot.

**Recommendation**: Option 1 (first merged keeps the number; second rebases and renumbers).

### Conflicts with existing tasks `0001-bootstrap` and `0002-review-frontmatter`

- **`docs/tasks/0001-bootstrap/`**:
  - `plan.md:2` has `status: done` with no `approved_by` or `approved_at` → **conflicts** with new rule 14.
  - `research.md` is absent and `plan.md` does not contain `Research: skipped` → coherent with rule 14 (which checks `research.md` only when it exists), though older than rule 6.
  - `log.md:2` is `status: done`, coherent with `plan.md:2`.
  - No placeholders remain in `plan.md` or `log.md`.
- **`docs/tasks/0002-review-frontmatter/`**:
  - `plan.md:2` has `status: done` with no `approved_by` or `approved_at` → **conflicts** with new rule 14.
  - `research.md:2` is `status: done` and `log.md:2` is `status: done` → coherent with rule 14.
  - `research.md:5`, `plan.md:5`, and `log.md:5` use `model: unspecified` → **passes** if item 13 allows non-placeholder values such as `unknown`/`unspecified` (recommended), or fails if those are disallowed.
- **Resolution**: Under item 9 Option 1, `docs/tasks/0001-bootstrap/` and `docs/tasks/0002-review-frontmatter/` are removed from `docs/tasks/` (preserving them in git history/PRs), so no migration of old approval metadata is required. If Option 2 or 3 were chosen instead, both `0001-bootstrap/plan.md` and `0002-review-frontmatter/plan.md` would need backfilled `approved_by`/`approved_at` (with e.g. `unknown` or git history lookup) to pass `scripts/check.sh`.

## Open questions

- **Item 9 confirmation**: Does removing `0001-bootstrap/` and `0002-review-frontmatter/` in task `0003` (and noting in `README.md`/`AGENTS.md` that `rpi-kit` removes merged `000*` folders to keep the template clean) match your intent for Option 1, or do you prefer keeping them under a separate folder like `meta/tasks/`?
- **Item 13 (`tool`/`model` values)**: Proposed policy is to allow `unknown` and `unspecified` for `tool`/`model` and reject only literal template placeholders (`<tool>`, `<model>`, `NNNN-slug`, `YYYY-MM-DD`). Confirm during plan review.
- **Item 4 (`done` timing)**: Proposed mapping sets `plan.md` and `log.md` to `status: done` in the final commit on the PR branch *after* review and QA pass and right before merge (so nothing is ever committed directly to `main`). Confirm during plan review.

