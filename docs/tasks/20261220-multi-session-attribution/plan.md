# Plan: attribution when several sessions or tools implement one task

## Goal

When more than one session, tool, or model implements parts of a task, the framework records every contribution in `log.md` with one fixed marker line, defines what the single `implement_tool` / `implement_model` pair in `task.yaml` means, and makes Verify disclose every implementing tool and model in `verify.md`, taken from those `log.md` lines. The checker requires the disclosure line in every Verify report.

This plan applies the recommended answers to the open questions in `research.md`, which the human accepted in chat ("Accept and plan"):

1. Schema `"1"` stays. `implement_tool` / `implement_model` name the last session that changed files in Implement, including a defect-loop fix; each implementing session overwrites them. `log.md` is the complete record.
2. Every Implement entry, including defect-loop fixes, carries one `- Implemented by: <tool> / <model>` line per tool/model pair that changed files under it (`unknown` / `unspecified` allowed). No other entry type uses this marker.
3. `verify.md` has a required `Implemented by: <tool> / <model>[; <tool> / <model> ...]` line listing every distinct pair from the `log.md` markers in first-appearance order, and the `Session:` line discloses a shared session, tool, or model with any of them. Verify still reads `log.md` only for attribution, never as evidence.
4. "Implemented any part" means changing files under a work item or a defect-loop fix, including a delegated sub-agent or a second tool used to write code (logged as its own pair). Research, plan rounds, and Verify do not count.
5. The checker requires exactly one nonblank `Implemented by:` line before the evidence table in `verify.md`. It does not cross-check the line against `log.md`.
6. This task adds the line to every existing `verify.md` in this repository, derived from its `log.md`.
7. `.agents/rpi/VERSION` stays `0.1.0`.
8. Delivery: branch `claude/brave-hamilton-gwthda` into the resolved base branch `main`, through one draft pull request opened in this Plan round.

Existing real example of the gap: `docs/tasks/20261220-workflow-rules/log.md` records three implementing pairs (`copilot-cli` / `gemini-helium`, `claude-code` / `unspecified`, `codex` / `gpt-6`), while its `task.yaml` and `verify.md` name only Claude Code with an unspecified model.

## Overlapping work

none — rechecked for the planned paths: `gh api 'repos/daniel-saezv/agent-scaffold-kit/pulls?state=open'` returned an empty list, `git ls-remote origin` shows only `refs/heads/main` (fd8fa16) and this task branch, and every other task folder is merged and `verified`. The six existing `docs/tasks/*/verify.md` files touched by work item 4 belong to merged, closed tasks.

## Work items

1. **Workflow rules.** In `.agents/rpi/WORKFLOW.md` section 3, "Phase attribution": state that `implement_tool` / `implement_model` name the last session that changed files in Implement (including a defect-loop fix), and that the `- Implemented by: <tool> / <model>` lines in `log.md` are the complete record of every implementing tool and model. In "Verify report (`verify.md`)": add the rule that the report has exactly one line starting with `Implemented by:` before the evidence table, with a nonblank value. In section 7, state that a defect-loop fix logs its own `Implemented by:` line. Files: `.agents/rpi/WORKFLOW.md`. **AC-1, AC-2.**
2. **Implement skill and log template.** In `.agents/skills/rpi-implement/SKILL.md`, step 6: each implementing session sets `implement_tool` / `implement_model` to its own values, overwriting earlier ones. Step 7: each work item entry and each defect-loop entry has one `- Implemented by: <tool> / <model>` line per tool/model pair that changed files under it, including a delegated sub-agent or a second tool; no other entry uses this marker. In `docs/tasks/_template/log.md`, replace `- Work item: <n> (<AC IDs>), <tool> / <model>` with `- Work item: <n> (<AC IDs>)` followed by `- Implemented by: <tool> / <model>`. Files: `.agents/skills/rpi-implement/SKILL.md`, `docs/tasks/_template/log.md`. **AC-3, AC-4.**
3. **Verify skill and report template.** In `.agents/skills/rpi-verify/SKILL.md`: Inputs say `log.md` is read only to collect the `Implemented by:` pairs, never as evidence; Independence compares the verifier with every collected pair and discloses any shared session, tool, or model on the `Session:` line; step 6 writes the `Implemented by:` line listing every distinct pair in first-appearance order separated by `; `, using the tool and model an implementation entry names (or `unknown`) when an older entry lacks the marker. In `docs/tasks/_template/verify.md`, add `Implemented by: <tool> / <model>[; <tool> / <model> ...]` between the `Verifier:` / `Session:` lines and the table. Files: `.agents/skills/rpi-verify/SKILL.md`, `docs/tasks/_template/verify.md`. **AC-5, AC-6.**
4. **Backfill existing reports.** Add one `Implemented by:` line before the evidence table in each existing report, listing the distinct implementing pairs from that task's `log.md` (implementation and defect-loop entries only, not plan rounds or Verify entries) in first-appearance order. No other change to those files. Files: `docs/tasks/20261220-workflow-rules/verify.md`, `docs/tasks/20261220-git-hooks-and-ci/verify.md`, `docs/tasks/20261220-merge-strategy-agnostic/verify.md`, `docs/tasks/20261220-install-command/verify.md`, `docs/tasks/20261220-upgrade-command/verify.md`, `docs/tasks/20261220-implement-scope-requests/verify.md`. **AC-7.**
5. **Checker and tests.** In `scripts/rpi-check.sh` (the `AC_AWK` program), before the evidence table header: report `missing "Implemented by:" line before the table` when there is none, `blank "Implemented by:" value` when the text after the colon is blank, and `duplicate "Implemented by:" line (first on line N)` for a second one, each with `path:line`, and count each as an invalid report. In `scripts/test-rpi-check.sh`, add the line to the baseline report (adjusting existing line-number edits as needed) and add cases: missing, blank, duplicate, only after the table (reported as missing), and a passing case with several pairs. Depends on work item 4 so `sh scripts/check.sh` passes on this repository. Files: `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`. **AC-8.**

Every work item is also covered by **AC-9** (scope, version, schema, and checks).

## Acceptance criteria

- AC-1: `.agents/rpi/WORKFLOW.md` section 3 "Phase attribution" states that `implement_tool` / `implement_model` name the last session that changed files in Implement, including a defect-loop fix, and that the `- Implemented by: <tool> / <model>` lines in `log.md` are the complete record of every implementing tool and model; section 7 states that a defect-loop fix logs its own `Implemented by:` line.
- AC-2: `.agents/rpi/WORKFLOW.md` section 3 "Verify report (`verify.md`)" states that the report has exactly one line starting with `Implemented by:` before the evidence table, with a nonblank value.
- AC-3: `.agents/skills/rpi-implement/SKILL.md` step 6 says each implementing session sets `implement_tool` / `implement_model` to its own values, overwriting earlier ones; step 7 requires one `- Implemented by: <tool> / <model>` line per tool/model pair that changed files in each work item entry and each defect-loop entry, names delegated sub-agents and second tools as their own pairs, and says no other log entry uses this marker.
- AC-4: `docs/tasks/_template/log.md` contains the line `- Implemented by: <tool> / <model>`, and its `- Work item:` line no longer carries a tool or model.
- AC-5: `.agents/skills/rpi-verify/SKILL.md` says `log.md` is read only to collect the `Implemented by:` pairs and never as evidence; requires the verifier to compare itself with every collected pair and disclose any shared session, tool, or model on the `Session:` line; and requires step 6 to write the `Implemented by:` line listing every distinct pair in first-appearance order separated by `; `, with the fallback for older entries without the marker.
- AC-6: `docs/tasks/_template/verify.md` contains `Implemented by: <tool> / <model>[; <tool> / <model> ...]` after the `Verifier:` line and before the evidence table.
- AC-7: Each of the six existing reports listed in work item 4 has exactly one `Implemented by:` line before its evidence table whose pairs match the implementation and defect-loop entries of that task's `log.md` in first-appearance order, and `git diff origin/main...HEAD` on those files shows only that added line.
- AC-8: `scripts/rpi-check.sh` reports a missing, blank, or duplicate `Implemented by:` line in `verify.md` with `path:line` and exit 1, and accepts a report with one nonblank line listing several pairs; `scripts/test-rpi-check.sh` has a case for each of these and for a line placed only after the table, and `sh scripts/test-rpi-check.sh` and `dash scripts/test-rpi-check.sh` exit 0.
- AC-9: `.agents/rpi/VERSION` is `0.1.0`, `.agents/rpi/task-schemas.txt` lists only `1`, and `docs/tasks/_template/task.yaml` has the same 21 keys; `git diff --name-only origin/main...HEAD` lists only the files named in the work items and `docs/tasks/20261220-multi-session-attribution/`; `sh scripts/check.sh`, `dash scripts/check.sh`, `sh scripts/test-install.sh`, `dash scripts/test-install.sh`, `sh scripts/test-upgrade.sh`, and `dash scripts/test-upgrade.sh` exit 0.

## Risks and out of scope

- **Adopting projects.** After upgrading the framework, an adopting project's existing verified reports without an `Implemented by:` line fail `scripts/check.sh` until they add one. Accepted by the human (research questions 5 and 6); the upgrade itself still runs, since `scripts/upgrade.sh` does not run the checker. Mention it in the pull request description.
- **Editing merged tasks' reports.** Work item 4 changes `verify.md` in closed tasks. The added line is attribution taken from their logs, not new evidence; their evidence tables and verdicts are unchanged.
- **No cross-check.** The checker cannot confirm the line matches `log.md` (log entries are prose); Verify is responsible for its truth, as for all evidence.
- **Existing logs are not rewritten.** Older `log.md` files keep their varied formats; only new entries use the marker. The Verify fallback covers older entries.
- Out of scope: multi-session attribution for Research and Plan, a schema `"2"` with list-valued keys, a version bump, and changes to `README.md`, the seeds, or the install and upgrade scripts.

## Self-review

- **Dependencies:** PASS. Work items 1-3 are independent text changes; work item 4 comes before work item 5, which needs every existing report to carry the line so the repository check passes.
- **Non-circular ACs:** PASS. No AC depends on Verify running, its result, or the pull request being ready; AC-7 checks the six pre-existing reports, not this task's own report.
- **Coverage:** PASS. WI-1 → AC-1, AC-2; WI-2 → AC-3, AC-4; WI-3 → AC-5, AC-6; WI-4 → AC-7; WI-5 → AC-8; AC-9 covers all work items. Every AC is covered.
- **Size:** 5 work items, 13 distinct repository files (6 of them one-line backfills), 9 ACs. PASS: small enough for one Implement session.

## Amendments
