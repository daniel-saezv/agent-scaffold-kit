# Research: Verification checks real behaviour

## Question

Issue [P12](https://github.com/daniel-saezv/agent-scaffold-kit/issues/57), a dedicated workflow task. How must the framework change so that:

1. Verify establishes each acceptance criterion from the behaviour a user would see, observing it wherever it can, not from proxies such as reading code or a test written in the same task;
2. anything Verify cannot observe itself goes to a human as an explicit check and is never reported as passed;
3. plans state acceptance criteria as observable behaviour;
4. the implementing agent cannot steer Verify: Verify starts from the same fixed instruction in a subagent or a new session, carrying only what identifies the task, and `verify.md` shows whether it received anything else;

while keeping the evidence table with its Method column, the checks Verify runs and its current steps?

## Findings

### How a criterion is checked today

- `.agents/skills/rpi-verify/SKILL.md:24-30` (step 5) says "Choose a method from the criterion, the plan and the diff", requires running `sh scripts/check.sh` and every command the plan names, exercising any added check or guard, and citing `path:line` "for a file-review criterion". Nothing ranks methods, so reading the code is as acceptable as running the behaviour. This is the gap the issue describes (criteria passed by reading code).
- `.agents/skills/rpi-verify/SKILL.md:31` already separates `FAIL` (checked and not met) from data that cannot be obtained, which is "Verify blocked" (`.agents/rpi/REWORK.md:76-87`). Blocked writes no `verify.md` at all, so it is too coarse for "one criterion needs a person": the other criteria's evidence would be lost.
- `.agents/rpi/REWORK.md:101` ("Human-required blocker") already has the shape needed for a human check: report the exact blocker, ask a precise question, do not set `verified`, stop. It applies only to the remote result today.
- The evidence row Result is exactly `PASS` or `FAIL`: `RPI-REPORT-ROW` in `.agents/rpi/CHECKER.md` and `scripts/rpi-check.sh`; `RPI-VERIFIED-PASS` needs every Result `PASS` for `status: "verified"`. A criterion awaiting a human cannot be `PASS` (the issue forbids it) and is not `FAIL` (it was not found unmet). Any third value, or any new required line, is a checker rule change with tests in `scripts/test-rpi-check.sh`, which `.agents/rpi/CHECKER.md` (opening paragraph) requires for every rule ID.
- `docs/tasks/_template/verify.md:1-13` holds `Verifier:`/`Session:`, `Synced revision:`, `Implemented by:`, the table, `Overall verdict:` and `Remote observation:`. Only `Implemented by:`, the table and `Overall verdict:` are checked (`.agents/rpi/CHECKER.md`, "Verify report"); the other lines are free prose.

### How criteria are written today

- `.agents/skills/rpi-plan/SKILL.md:31` asks for "one `- AC-N: <criterion>` line per objectively checkable criterion". "Objectively checkable" is satisfied by "file X contains Y", which invites code-reading verification.
- The self-review checks (`.agents/skills/rpi-plan/SKILL.md:41-49`) cover dependencies, circularity, coverage, consistency and size, but not how each criterion would be observed.
- `docs/tasks/_template/plan.md:13-15` shows `- AC-1: <objectively checkable criterion>`.

### How Verify is started today

- `.agents/rpi/WORKFLOW.md:50` (subagent): give it "only the task ID, the branch and the file paths, never implementation context, summaries or claims". The wording of that message is left to the implementing agent, which can therefore phrase, order or add to it.
- `.agents/rpi/WORKFLOW.md:51` (no subagents): a different, longer fixed prompt that also lists files to read and rules. So the two routes start from different instructions, and the first is not fixed text.
- `.agents/skills/rpi-implement/SKILL.md:34` (step 14) points to "Who drives". `.agents/skills/rpi-verify/SKILL.md:13-14` lists what is not evidence but does not say how to treat extra content in the starting message.
- `verify.md` records the session relationship (`Session:` line, `.agents/skills/rpi-verify/SKILL.md:37`) but nothing about what the starting instruction contained. Existing reports show `Session:` used for tool/model disclosure only (for example `docs/tasks/20261220-first-release/verify.md:3`, read for format only).

### Constraints

- Budgets (`docs/DEVELOPMENT.md:28`): `WORKFLOW.md` at most 160 lines (now 89), each `SKILL.md` at most 80 (Verify 52, Plan 58, Implement 43). Rare cases belong in `REWORK.md` and formats in `CHECKER.md`.
- Framework-owned paths touched here (`.agents/rpi/`, `.agents/skills/rpi-*`, `docs/tasks/_template/`, and possibly `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`) may change only in a dedicated workflow task (`.agents/rpi/WORKFLOW.md:31`); the issue declares this one.
- Impact on installed projects: these paths are exported (`.agents/rpi/export-paths.txt`) and replaced on upgrade (`.agents/rpi/SETUP.md`, "Ownership and upgrades"). Real `verify.md` files of finished tasks are not migrated, so any new checker rule on `verify.md` must not fail on reports that predate it, or every adopting repository fails `sh scripts/check.sh` after upgrading. Prose-only changes to the template and skills carry no such risk.
- `README.md:18,34` and `CONTRIBUTING.md:23` describe Verify in one line each and stay accurate; `README.md` is project-owned in adopters but is the kit's own here.

## Overlapping work

- Open pull requests: none (`gh api repos/daniel-saezv/agent-scaffold-kit/pulls?state=open` returned nothing).
- Pushed branches: only `main` and this task's branch; no `task/*` branches.
- Open task folders: none; every `docs/tasks/*/task.yaml` other than `_template` is `verified` (status read only).
- Related open issues, no work started: #47 (autonomous loop; keeps independent Verify and needs human hand-offs that a loop can act on, so the human-check outcome should be machine-readable), #55 (scripts for mechanical steps, may later script starting Verify), #45 (research guidance), #38 (host-assigned task branches).

## Open questions

1. **Task branch.** The session must work on the host-assigned branch `claude/epic-franklin-ho9hcj`, not `task/<id>`; `task_branch` records it (allowed: `.agents/rpi/CHECKER.md`, `RPI-BRANCHES`). #38 covers making this explicit.
2. **How a human check is recorded.** Options:
   - (a) Keep `PASS`/`FAIL` only. An unobservable criterion makes Verify stop before `verified`, with the criterion and a precise check listed in `verify.md` under a `Human checks:` line; no checker change. A person's answer is then needed, and a fresh Verify records it as evidence.
   - (b) Add a third Result value (for example `HUMAN`) to the checker. Stronger and machine-readable, but a checker rule change with tests and a new value in an existing format.
   Recommendation: (a), because the issue asks to keep the format, and the checker already blocks `verified` unless every row is `PASS`. The row for that criterion cannot be `PASS` until a person's answer is recorded as its evidence.
3. **Recording what Verify received.** A free-prose `Started with:` line in the template (no checker rule, so finished reports stay valid) versus a checked line (needs a rule that ignores older reports). Recommendation: prose line, consistent with `Session:`.
4. **Where the fixed instruction lives.** One prompt in `WORKFLOW.md` "Who drives", used verbatim for both routes, with only `<id>` and `<task_branch>` substituted. Recommendation: yes; it replaces the two current bullets rather than adding text.

## Addendum (2026-12-21): HUMAN result and release in this task

The person revised the direction before approval (quoted in `log.md`): Result `HUMAN` in the single evidence table, allowed by the checker; no stop and no second Verify session; only the approved plan marks human checks; and a minor version bump in this task.

- **Where the Result is checked.** `scripts/rpi-check.sh:235-236` accepts only `PASS`/`FAIL` (`RPI-REPORT-ROW`) and sets the pass flag that `RPI-VERIFIED-PASS` reads at `scripts/rpi-check.sh:753-754`. The cases that pin these messages are at `scripts/test-rpi-check.sh:846-909`. Every rule ID needs a failing and a passing tagged case, and `CHECKER.md` must document every enforced ID (`docs/DEVELOPMENT.md:56-62`). IDs are never renamed, so `RPI-VERIFIED-PASS` keeps its ID with a widened meaning.
- **Linking a HUMAN row to the plan.** The checker already reads each criterion's text from `plan.md` (`RPI-AC-FORMAT`), so a marker in that text can be checked offline, for example `- AC-N: Human check (<reason>): <behaviour>`. That keeps the `- AC-N: <text>` format valid for every existing plan.
- **Finished reports stay valid.** No finished report in this repository uses a Result other than `PASS` (`grep` over `docs/tasks/*/verify.md`). Reports in adopting repositories passed the old rule, so they too hold only `PASS`/`FAIL`. A rule that only constrains `HUMAN` rows and only widens what `verified` accepts cannot fail them. No task schema change and no upgrade migration are needed.
- **"Blocked" already exists.** "Verify blocked" (`.agents/rpi/REWORK.md:76-87`) covers data that cannot be obtained. A criterion the plan says is observable but Verify cannot observe joins its causes.
- **Release.** `docs/DEVELOPMENT.md:84-97`: bump `.agents/rpi/VERSION`, set `Pinned version:` in `skills/install-rpi-kit/SKILL.md` and both version examples in `README.md` (`README.md:54,85-86`); merging to `main` runs `.github/workflows/release.yml`, which tags `v<version>` and publishes. CI's `scripts/release-check.sh framework <base>` already requires a bump for framework-owned changes (`scripts/release-check.sh:36-60`). Current version `0.6.0`, so the next minor is `0.7.0`.
- **README accuracy.** `README.md:34` says the pull request "becomes ready only if all pass", which is no longer true once `HUMAN` rows exist.
- Overlap recheck: the only open pull request is this task's (#58); branches are `main` and this task's branch.
