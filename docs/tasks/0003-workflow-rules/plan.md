---
status: draft
task: 0003-workflow-rules
phase: plan
tool: copilot-cli
model: gemini-helium
updated: 2026-12-20
---

# Plan: workflow rules, template hygiene, and checker hardening

## Branch and target

- Base branch (resolved from `git ls-remote --symref origin HEAD`): `main`
- Task branch: `task/0003-workflow-rules`

## Goal

Update `AGENTS.md`, the three RPI skills, `README.md`, `docs/tasks/_template/plan.md`, and `scripts/check.sh` to enforce the new approval gate, defect loop, PR-based delivery, template hygiene, minimal YAML parsing, stricter metadata validation, and cross-file coherence checks while keeping everything vendor-neutral, `AGENTS.md <= 80` lines, and `scripts/check.sh` strict POSIX `sh`/`dash`.

## Decisions

- **Item 9 (template hygiene) — Option 1**: Remove `docs/tasks/0001-bootstrap/` and `docs/tasks/0002-review-frontmatter/` from `docs/tasks/` (preserved in git history and merged PRs) so projects created via **Use this template** inherit only `docs/tasks/_template/`. Document in `AGENTS.md` and `README.md` that `rpi-kit` itself keeps `docs/tasks/` free of finished meta-tasks on the default branch (`0003-workflow-rules/` stays on the PR branch for review and is cleaned up before or right after merge as a repo-hygiene rule).
- **Item 10 (parallel task-number collisions) — Option 1**: When starting a task, pick the next sequential 4-digit number from the up-to-date base branch. If two parallel PRs pick the same number, the first merged PR keeps it; the second rebases onto the updated base branch and renames its task folder and `task:` frontmatter field to the next free 4-digit number before merging.
- **Item 13 (`tool`/`model` values)**: Allow non-placeholder values such as `unknown` or `unspecified` when an agent cannot determine its exact tool or model ID; reject only explicit template placeholders (`<tool>`, `<model>`, `NNNN-slug`, `YYYY-MM-DD`).
- **Item 4 (`status` mapping)**: Keep `{draft, approved, done}`:
  - `research.md`: `draft` while exploring → `done` once findings/open questions are written and checks pass.
  - `plan.md`: `draft` while writing or amending → `approved` after explicit human approval in the current session (remains `approved` through implementation, PR review, and QA) → `done` only when PR review and QA pass, in the final commit right before merge.
  - `log.md`: `draft` during implementation, review, and QA fixes → `done` alongside `plan.md` right before merge.

## Work items (in dependency order)

### 1. Update `docs/tasks/_template/plan.md` (item 8)
- **Files**: `docs/tasks/_template/plan.md`
- **Changes**:
  - Add commented/optional guidance or blank? Keep template valid under `scripts/check.sh`: add `## Amendments` section after `## Out of scope`, and document `approved_by`/`approved_at` in frontmatter? Wait: `check.sh` rule 14 requires `approved_by`/`approved_at` *only* when `status` is `approved` or `done`, and rule 13 rejects placeholders outside `_template/`. In `_template/plan.md`, include `approved_by:` / `approved_at:` as YAML comments (so the template stays `status: draft` with non-empty required keys only, and shows the exact field names) OR omit until approval. Prefer commented lines:
    ```yaml
    # approved_by: <name> (chat)   # required when status is approved or done
    # approved_at: YYYY-MM-DD      # required when status is approved or done
    ```
    plus `## Amendments` section in the body.
- **Acceptance criteria**:
  - `docs/tasks/_template/plan.md` contains `## Amendments` and documents `approved_by` and `approved_at`.
  - `sh scripts/check.sh` and `dash scripts/check.sh` pass with `_template/plan.md` at `status: draft`.

### 2. Rewrite `AGENTS.md` (items 1–7, 9–10, 13, 16–20)
- **Files**: `AGENTS.md`
- **Changes**: Keep `AGENTS.md` concise (`<= 80` lines) as the single source of truth for workflow rules:
  - **Verification & done definition**: `scripts/check.sh` must pass before finishing any phase; fix files rather than loosening it. A task is `done` only when its PR is merged after review and QA (status mapping defined once here).
  - **Phases, state, and skills**: `research.md`, `plan.md`, `code + log.md` under `docs/tasks/<NNNN-slug>/`; read `.agents/skills/rpi-<phase>/SKILL.md`. Keep plan-mode rule once here (remove from `rpi-plan`).
  - **Approval gate**: Always stop after writing `plan.md`. Set `status: approved` only after explicit human approval in the current session naming that plan (never in non-interactive mode). Record `approved_by` (e.g. `<name> (chat)`) and `approved_at` (`YYYY-MM-DD`), and quote the approval message in `log.md`. Any content edit to an approved plan (other than status/approval fields) resets it to `draft`.
  - **Defect loop**:
    - Plan right, code wrong → same task, branch, and PR; log entry; no re-approval.
    - Plan wrong/incomplete → same task and branch; set `plan.md` to `draft`; add delta under `## Amendments`; stop for approval.
    - PR merged or out of scope → new task, branch, and PR.
  - **Delivery**: Every task uses a PR from `task/<NNNN-slug>` branched off the remote default branch (read from remote, never hard-coded; different target only if explicitly named in chat and recorded in `plan.md`). Never commit directly to the base branch. Open the PR after implement passes `check.sh` (linking task folder, summarizing acceptance criteria and check results). If push/PR is unavailable, stop and report what is missing.
  - **Artifacts, starting a task, hygiene, collisions**: Six required frontmatter keys + `approved_by`/`approved_at` when `approved`/`done`; `unknown`/`unspecified` allowed for `tool`/`model`; copy `_template/` using next sequential 4-digit number from up-to-date base branch; on collision, first merged PR keeps the number and the second rebases and renumbers. In `rpi-kit` itself, keep `docs/tasks/` clean of finished `000*` task folders on the default branch.
- **Acceptance criteria**:
  - `wc -l AGENTS.md` is `<= 80`.
  - Vendor-neutral (no tool-specific names/paths).
  - All rules 1–7, 9–10, 13, and 16–20 are explicitly stated without duplication.

### 3. Update the three RPI skills (items 1–7, 16–20)
- **Files**:
  - `.agents/skills/rpi-research/SKILL.md`
  - `.agents/skills/rpi-plan/SKILL.md`
  - `.agents/skills/rpi-implement/SKILL.md`
- **Changes**:
  - Remove rules duplicated from `AGENTS.md` (plan-mode instruction, full frontmatter spec listing, fixing-checker phrasing); reference `AGENTS.md` instead.
  - `rpi-research`: note creating/working on the task branch from the resolved default branch; keep read-only exploration and `status: done` on `research.md`.
  - `rpi-plan`: remove "when applicable"; state research may be skipped only for trivial tasks, requiring `"Research: skipped"` with a reason in `plan.md`. Include `## Amendments`, resolved base branch, and task branch in `plan.md`. Always stop after writing `status: draft` awaiting explicit human approval.
  - `rpi-implement`: require `approved_by`/`approved_at` on `plan.md` and quoting the human approval message in `log.md`. If implementation shows the plan is wrong or changes scope, stop, revert `plan.md` to `draft`, and add a delta under `## Amendments` (do not continue past a scope-changing deviation). Keep `plan.md` as `approved` and `log.md` as `draft` when opening the PR; set both to `done` only when PR review and QA pass right before merge. Reference the defect loop in `AGENTS.md`.
- **Acceptance criteria**:
  - Each `SKILL.md` retains valid `name`/`description` frontmatter matching its folder and `Inputs`, `Steps`, `Output`, `Exit criteria` sections.
  - No plan-mode sentence in `rpi-plan/SKILL.md`; no "when applicable" wording in `rpi-plan/SKILL.md`.
  - `rpi-implement/SKILL.md` requires stopping on scope-changing deviations and does not mark `plan.md`/`log.md` `done` when `check.sh` first passes.

### 4. Update `README.md` (items 9, 10, 16–19)
- **Files**: `README.md`
- **Changes**:
  - Explain creating a project (Use this template / clone without `.git`), starting a task on `task/NNNN-slug` branched from the remote default branch, collision handling (rebase and renumber), RPI flow with explicit approval gate, PR delivery, and `rpi-kit`'s template hygiene (keeping `docs/tasks/` free of finished meta-tasks on the default branch).
  - Keep concise and vendor-neutral.
- **Acceptance criteria**:
  - `README.md` is consistent with `AGENTS.md` and `scripts/check.sh` on items 9, 10, and PR delivery.
  - No tool-specific references.

### 5. Harden `scripts/check.sh` (items 11–15)
- **Files**: `scripts/check.sh`
- **Changes**:
  - **Strip UTF-8 BOM** (`\xef\xbb\xbf`) on line 1 in `extract_frontmatter()` before checking `---`.
  - **Minimal YAML scalar parser** replacing lines `41-103`:
    - Require at least one space/tab after `key:` when a value is present (accept empty `key:` or `key:   `; reject `key:<non-space>` with clear error message).
    - Detect and reject duplicate keys within the same frontmatter block with a clear error message.
    - Reject block scalars starting with `>` or `|` (including `>-`, `|+`, etc.) with a clear error message.
    - Plain scalars: trim leading/trailing whitespace and strip trailing `# ...` comments (preceded by start-of-value or whitespace).
    - Single-quoted `'...'` and double-quoted `"..."` scalars: no escape sequences (reject `\` inside `"..."` and reject `''` or trailing non-comment text after the closing quote; reject unclosed quotes) with clear error messages.
    - Continue accepting `status: "draft"`, `status: 'draft'`, and `status: draft # comment`.
  - **Outside `_template/` artifact checks**:
    - `phase` ∈ `{research, plan, implement}` and matches filename (`research.md`→`research`, `plan.md`→`plan`, `log.md`→`implement`).
    - `updated` matches strict ISO date `^[0-9]{4}-(0[1-9]|1[0-2])-(0[1-9]|[12][0-9]|3[01])$`.
    - `task` equals the containing folder name.
    - Reject template placeholders: `<tool>`, `<model>`, `NNNN-slug`, `YYYY-MM-DD` (allow `unknown`, `unspecified`).
  - **Cross-file coherence per task folder (outside `_template/`)**:
    - `plan.md` with `status: approved` or `done` must have valid non-empty `approved_by` (no placeholder) and valid ISO-date `approved_at` (no placeholder).
    - `log.md` with `status: done` requires `plan.md` to exist and have `status: done`.
    - `plan.md` with `status: approved` or `done` fails if `research.md` exists and is not `status: done`, unless `plan.md` body contains `Research: skipped`.
  - Preserve strict POSIX `sh` / `dash`, `set -eu`, zero external dependencies beyond POSIX utilities, and full failure accumulation before exiting.
- **Acceptance criteria**:
  - `sh scripts/check.sh` and `dash scripts/check.sh` pass on the repo.
  - Every row in the negative-test matrix below fails/passes as expected in a temporary copy (not committed to the repo).

### 6. Remove `docs/tasks/0001-bootstrap/` and `docs/tasks/0002-review-frontmatter/` (item 9)
- **Files**: delete `docs/tasks/0001-bootstrap/*` and `docs/tasks/0002-review-frontmatter/*`
- **Rationale**: Per item 9 Option 1, downstream projects created from the template must not inherit `rpi-kit`'s task history. Removing `0001` and `0002` also avoids fabricating legacy `approved_by`/`approved_at` metadata. Their full history remains in git/PRs. `0003-workflow-rules/` stays on the task branch for review.
- **Acceptance criteria**:
  - `docs/tasks/` contains only `_template/` and `0003-workflow-rules/` on this PR branch.
  - `sh scripts/check.sh` and `dash scripts/check.sh` pass.

### 7. Verify negative-test matrix, finalize PR (items 15, 19)
- **Files**: `docs/tasks/0003-workflow-rules/log.md` (and PR description)
- **Changes**:
  - Run the full negative-test matrix in a temporary copy (`mktemp -d`) under both `sh` and `dash`, recording exact results in `log.md`. Delete the temporary directory afterward.
  - Run `sh scripts/check.sh`, `dash scripts/check.sh`, `wc -l AGENTS.md`, and vendor-neutral grep check.
  - Push `task/0003-workflow-rules` and open a PR against `main` linking `docs/tasks/0003-workflow-rules/`, summarizing acceptance criteria and check results.
  - Leave `plan.md` at `status: approved` and `log.md` at `status: draft` until review and QA pass (per item 4).
- **Acceptance criteria**:
  - PR opened against `main`; all matrix rows verified; no temp fixtures left in repo; working tree clean.

## Negative-test matrix for `scripts/check.sh`

Each row runs in an isolated temporary copy under both `sh` and `dash` (fixtures never committed):

| # | Rule | Failing fixture | Expected | Passing fixture | Expected |
|---|------|-----------------|----------|-----------------|----------|
| 1 | Quoted & commented scalars (item 11) | `status: "draft" extra` | FAIL | `status: "draft"`, `status: 'draft'`, `status: draft # comment` | OK |
| 2 | No escape sequences in quotes (item 11) | `tool: "foo\nbar"` and `tool: 'it''s'` | FAIL | `tool: "copilot-cli"` and `tool: 'copilot-cli'` | OK |
| 3 | Unclosed quote (item 11) | `status: "draft` | FAIL | `status: "draft"` | OK |
| 4 | Missing space after colon (item 12) | `status:draft` | FAIL | `status: draft` | OK |
| 5 | Duplicate key (item 12) | two `status:` lines in same frontmatter | FAIL | single `status:` line | OK |
| 6 | Block scalar (item 12) | `model: |` and `model: >` | FAIL | `model: gemini-helium` | OK |
| 7 | UTF-8 BOM tolerance (item 12) | N/A (accepted) | — | `\xef\xbb\xbf---` on line 1 | OK |
| 8 | `phase` enum & filename match (item 13) | `phase: review` and `phase: plan` in `research.md` | FAIL | `research.md`=`research`, `plan.md`=`plan`, `log.md`=`implement` | OK |
| 9 | `updated` ISO date (item 13) | `updated: 2026-13-01` and `updated: 20-12-2026` | FAIL | `updated: 2026-12-20` | OK |
| 10 | `task` matches folder name (item 13) | `task: 9999-other` in `0003-workflow-rules/` | FAIL | `task: 0003-workflow-rules` | OK |
| 11 | No placeholders outside `_template/` (item 13) | `tool: <tool>`, `model: <model>`, `task: NNNN-slug`, `updated: YYYY-MM-DD` | FAIL | `tool: unknown`, `model: unspecified` | OK |
| 12 | Approval fields required (item 14) | `plan.md` `status: approved` or `done` without `approved_by` or `approved_at` | FAIL | `plan.md` `status: approved` with `approved_by` and ISO `approved_at` | OK |
| 13 | `log.md` done requires `plan.md` done (item 14) | `log.md` `status: done` with `plan.md` `status: approved` | FAIL | both `status: done` (with approval fields) | OK |
| 14 | `plan.md` requires `research.md` done unless skipped (item 14) | `plan.md` `status: approved` while `research.md` is `status: draft` (no skip line) | FAIL | `research.md` `status: done`, OR `plan.md` contains `Research: skipped` | OK |
| 15 | Failure accumulation (item 15) | multiple invalid keys/files in same run | FAIL listing all errors | valid repo | OK |

## Risks

- **POSIX `awk` differences (`mawk` vs `gawk` vs busybox)**: Keep regexes POSIX ERE (`[0-9]`, no `\d`), avoid `match()` 3-argument form, and verify under both `sh` and `dash`.
- **Single-quote handling in `awk`**: Pass quote char via `sprintf("%c", 39)` and avoid fragile shell escaping.
- **Line budget on `AGENTS.md`**: Tight edits required to stay `<= 80` lines while covering all rules clearly; measure with `wc -l AGENTS.md`.
- **Removing `0001`/`0002` from `docs/tasks/`**: Acceptable because git history and PRs retain them; confirm with human during plan approval.
- **Circular approval timing**: Because `plan.md` itself is edited under the new rules, `plan.md` stays `status: approved` and `log.md` stays `status: draft` when the PR is opened; they move to `status: done` only after review and QA pass, right before merge.

## Out of scope

- GitHub Actions / CI workflows.
- Adding a permanent test-fixture directory to the repository.
- Tool-specific configuration files or integrations.
- Automated `git` / PR enforcement scripts inside `scripts/check.sh`.

## Amendments

