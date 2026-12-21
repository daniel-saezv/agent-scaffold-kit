# Research: 20261221-deviations-leading-blank

## Request

> Read AGENTS.md. New task: when an agent adds a "## Deviations" section to an approved plan with a blank line above it, the workflow says the plan changed after approval, although the approved text is the same. Fix it. Work in autonomous mode

## Findings

- In `.agents/wf.sh` line 90-91:
  ```sh
  # The approved plan is everything above "## Deviations".
  plan_sha() { awk '/^## Deviations/ { exit } { print }' "$1/plan.md" | git hash-object --stdin; }
  ```
- When `plan.md` is approved without a `## Deviations` section (ending with a single newline), `plan_sha` hashes the lines up to the last non-empty line with no trailing blank line.
- When an agent later appends a blank line followed by `## Deviations` (standard Markdown formatting, as instructed by `.agents/wf.sh` line 265), `awk` prints that trailing blank line before matching `/^## Deviations/ { exit }`. That extra `\n` changes the SHA-1 from `git hash-object --stdin`.
- Call sites of `plan_sha`:
  - `.agents/wf.sh:367` (`wf check`)
  - `.agents/wf.sh:429` (`wf done` in `implement` phase)
  - `.agents/wf.sh:494` (`wf approve` records `plan_sha`)
- Tests in `scripts/test-wf.sh`:
  - Line 181-183 verifies that editing `plan.md` after approval is caught (`changed after approval`).
  - There are currently no tests covering `## Deviations` (with or without a blank line above it).
- Release / version rules (`AGENTS.md`, `scripts/release-check.sh`):
  - Current `WF_VERSION=0.8.1` in `.agents/wf.sh:26` and `Pinned version: 0.8.1` in `skills/install-rpi-kit/SKILL.md:8`.
  - Modifying `.agents/wf.sh` requires bumping `WF_VERSION` (to `0.8.2`) and updating `Pinned version` in `skills/install-rpi-kit/SKILL.md` to match.
- Other open tasks from `sh .agents/wf.sh status`:
  - `20261221-check-stale-verify` (phase `research`, branch `task/20261221-check-stale-verify`)
  - `20261221-deviations-blank-line` (phase `research`, branch `task/20261221-deviations-blank-line`) — likely an earlier/parallel task for the same issue; we avoid touching that branch.

## Reproduction (baseline)

Running the current `plan_sha` logic on a temp `plan.md`:
- baseline (`# Plan\n\n## Acceptance criteria\n\n- AC-1: works\n`): `79e7d1e8755816edce5ad07205b2688ec421324b`
- with `## Deviations` immediately after: `79e7d1e8755816edce5ad07205b2688ec421324b` (match=True)
- with blank line before `## Deviations`: `1027ebd4f07481de0d54a0feae6601c925d51c34` (match=False)

## Dependents and constraints

- POSIX `sh` and git only; tests run under `sh` and `dash` (`scripts/check.sh`).
- Workflow block stays within 300 words and each `next` guide within 220 words (`scripts/test-wf.sh` enforces both). No wording change is needed here.
- Existing approved plans without trailing blank lines keep the exact same SHA-1 hash under trailing-blank stripping.

## Options

1. **Strip trailing blank lines (and whitespace-only lines) in `plan_sha()` before `^## Deviations` or EOF** using a tiny POSIX `awk` buffer:
   ```sh
   plan_sha() {
   	awk '/^## Deviations/ { exit } /^[ \t]*$/ { b = b $0 "\n"; next } { printf "%s%s\n", b, $0; b = "" }' "$1/plan.md" | git hash-object --stdin
   }
   ```
   - Pros: Keeps identical hash for all normal approved plans; ignores one or more blank lines added above `## Deviations`; still preserves internal blank lines so edits inside the approved text are caught; POSIX `awk`, one line, no extra dependencies.
   - Cons: If a plan was previously approved with trailing blank line(s) at EOF under 0.8.1, its stored `plan_sha` would differ from the new calculation (rare edge case).
2. **Only strip a single blank line directly before `^## Deviations`**:
   - Pros: Doesn't alter hash if EOF already had trailing blank lines.
   - Cons: More fragile (fails if an agent adds two blank lines before `## Deviations`), and still differs from EOF handling if the plan ended with a newline.

Option 1 is cleaner, simpler, and handles both single and multiple blank lines reliably.

## Open questions

None blocking.
