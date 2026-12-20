# Log: Make install safe and effective in repositories that already have an agent setup

## Entries

### 2026-12-20 (Plan round 1)

- Trigger: Human replied `"Use recommended"` to the Research open questions.
- Research impact: no research impact (the replies resolve the recorded open questions).
- Changes: Set `task.yaml` to `plan` / `draft` with plan attribution; wrote `plan.md` with 6 work items, 16 ACs, and no new checker rules or `VERSION` bump.
- Self-review: dependencies pass; non-circular ACs pass (16 checked); coverage pass (WI-1..WI-6 mapped to AC-1..AC-16); consistency pass (120/120 pairs, 0 conflicts); size: 6 work items, 7 repository files, 16 ACs (borderline, one session per work item).
- Independent review: not requested.
- Pull request: not opened; the human has not asked for one in this session.

### 2026-12-20 (Approval)

- Approved by: `daniel-saezv (chat)` on `2026-12-20`
- Approval message: `"yes"`, answering the question "Do you approve `docs/tasks/20261220-install-existing-setups/plan.md`, and should I open a draft PR?" which named the plan path. The same reply asked for the draft PR, opened as https://github.com/daniel-saezv/agent-scaffold-kit/pull/15.
- Preflight: clean tree; `origin/main` at `d14a9aa55abbd1d53eec6998547838e5de7eef43`, equal to the merge base (no upstream changes).

### 2026-12-20 (WI-1 to WI-6: install into existing agent setups)

- Work items: 1-6 (AC-1 to AC-16), done in one session.
- Implemented by: Claude Code / claude-sonnet-5-5
- Preflight / sync: clean tree; `origin/main` unchanged at `d14a9aa55abbd1d53eec6998547838e5de7eef43`, equal to the merge base.
- Actions: Rewrote `scripts/install.sh` (flags, preflight skill refusal, planner, summary and consent, marked `read-first` and `run-check` blocks, hook-manager detection, reconcile recommendation). Added block recognition to `scripts/upgrade.sh`. Added fixtures to `scripts/test-install.sh` (38 cases, including a `script(1)` prompt test) and `scripts/test-upgrade.sh` (22 cases). Documented in `.agents/rpi/WORKFLOW.md` (150 lines), `README.md`, and `docs/DEVELOPMENT.md`.
- Deviations: (1) A candidate file that already mentions `.agents/rpi/WORKFLOW.md` outside markers gets no block (reported as `points:`), so a seed-created `AGENTS.md` is not edited on rerun; this refines AC-3 and keeps AC-9 true. (2) For a file with no trailing newline the installer must add a newline before the block, so removal by markers needs the extra step documented in `README.md` (strip the trailing newline); the test covers it. Plain marker deletion restores the bytes exactly for every file that ended with a newline.
- Check results: all eight commands in `docs/DEVELOPMENT.md` exit 0.

### 2026-12-20 (Verify attempt 1: FAIL, route to plan)

- Verifier: Claude Code subagent / claude-sonnet-5-5. Session: separate subagent spawned from the implementing session; same tool and model as the implementer. Informative revision: 32a78dc (failing report committed as edfc222).
- Evidence table: AC-1, AC-2, AC-4 to AC-10, AC-12 to AC-14, AC-16 PASS. AC-3 FAIL: a candidate file that already mentions `.agents/rpi/WORKFLOW.md` outside markers gets no block (`scripts/install.sh` `points:` branch). AC-11 FAIL: deleting the marker lines does not restore byte-for-byte a file that had no trailing newline (one extra `\n`), because the installer must terminate the last line before the block. AC-15 FAIL: `docs/DEVELOPMENT.md` lacks hook-chaining instructions and the removal recipe (README has them).
- Overall verdict: FAIL.
- Other defects reported: the `Pending:` rerun command does not quote the target path; hook detection reads only the local `core.hooksPath`, so a global one is overridden; a CRLF shell `check.sh` is reported as `manual`, not edited (not in the plan).
- Route: plan. AC-3 and AC-11 as approved cannot both hold with AC-9 (rerun idempotence with a seeded `AGENTS.md`) and the need to terminate a final line, so the plan needs an amendment: state the exemption for files already naming `.agents/rpi/WORKFLOW.md`, narrow AC-11 for files without a trailing newline (or replace it with a different mechanism), and decide the CRLF `check.sh` and global `core.hooksPath` cases. AC-15 is an implementation gap (docs) to fix after re-approval, along with quoting the pending command. `verify.md` removed, `task.yaml` set to `plan` / `draft`, approval and implement and verify attribution cleared. The pull request is still a draft.

### 2026-12-20 (Plan round 2: amendment after failed Verify)

- Trigger: Human replied `"Amend the plan"` after the failing Verify report (see the previous entry).
- Research impact: no research impact (the failures concern behavior, not findings).
- Changes: `plan.md` `## Acceptance criteria` now holds AC-1, AC-2, AC-4 to AC-10, AC-12 to AC-16 and new AC-17 to AC-21 (19 ACs); AC-3 and AC-11 retired. A dated subsection under `## Amendments` records the delta, the work items it overrides, and its `#### Self-review`. The approved body is unchanged (checked with `git diff` against the approval commit). `task.yaml` is at `plan` / `draft` with approval and implement and verify attribution cleared.
- Self-review (amendment): approved body unchanged pass; AC set pass (19, no reused ID); overrides named pass; coverage pass; consistency pass (171/171 pairs, 0 conflicts); size: 6 work items, 7 repository files, 19 ACs.
- Independent review: not requested.
- Pull request: draft https://github.com/daniel-saezv/agent-scaffold-kit/pull/15 stays draft.

### 2026-12-20 (Approval of amended plan)

- Approved by: `daniel-saezv (chat)` on `2026-12-20`
- Approval message: `"Approve plan"`, answering the question "Approve the amended docs/tasks/20261220-install-existing-setups/plan.md?" which named the plan path.
- Preflight: clean tree on `claude/quirky-gauss-r3xrq5`; `origin/main` unchanged at `d14a9aa55abbd1d53eec6998547838e5de7eef43`, equal to the merge base.

### 2026-12-20 (Defect loop: amended plan, AC-15 and AC-17 to AC-21)

- ACs: AC-15, AC-17, AC-18, AC-19, AC-20, AC-21 (AC-17 and AC-21 were already the behavior; now tested and documented)
- Implemented by: Claude Code / claude-sonnet-5-5
- Preflight / sync: clean tree; `origin/main` unchanged at `d14a9aa55abbd1d53eec6998547838e5de7eef43`, equal to the merge base.
- Actions: `scripts/install.sh` now reads the effective `core.hooksPath` (`git config --get`, any scope) and quotes the target in the `Pending:` rerun command. `scripts/test-install.sh` gained cases for the exemption (AC-17), the one-final-newline removal rule (AC-18, replacing the old no-newline check), the quoted path with spaces and a quote (AC-19), a global `core.hooksPath` other and ours (AC-20), and the CRLF `check.sh` (AC-21): 46 cases. `README.md` and `docs/DEVELOPMENT.md` document the removal rule, the CRLF case, any-scope detection, hook chaining and the removal recipe (AC-15).
- Deviations: none.
- Check results: all eight commands in `docs/DEVELOPMENT.md` exit 0; `WORKFLOW.md` stays at 150 lines.
