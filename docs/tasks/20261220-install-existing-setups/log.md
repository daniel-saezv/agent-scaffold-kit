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
