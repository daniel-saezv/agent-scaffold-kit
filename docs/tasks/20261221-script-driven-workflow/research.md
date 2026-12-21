# Research: Script-driven workflow (design R)

## Question

The person chose design R from an investigation of this kit (run outside the repository, in fresh scratch repositories, with no access to any real remote). The aim of R is a workflow that agents actually follow and that is as light as possible. It must not get in the way of capable models, must work for less capable ones, and must not make sessions slower. It must still guarantee four things:

- G1: research before planning;
- G2: an agreed specification with checkable acceptance criteria;
- G3: every phase happens;
- G4: independent verification against real behaviour.

It must also support two modes. In human-driven mode a person approves the plan. In autonomous mode the task runs from request to merged pull request, stopping only for the person's decisions or unauthorised actions. Permission for autonomy and merging comes only from a person directly, never from issues, files or pull requests, and is recorded. The constraints:

- breaking changes are allowed;
- installed repositories get a clear migration path;
- finished tasks are never rewritten;
- no AI provider dependency and nothing beyond POSIX sh and git;
- only files that bring real value stay.

This research asks what implementing R in this repository requires, which current paths it replaces, and how installed repositories migrate.

## Findings

### Evidence behind the choice (investigation, summarised)

Agents ran the framework from zero on fresh repositories, using a fixture CLI project, a hidden 13-check oracle and a fake offline hosting platform. Each design was tested with three model tiers of one provider: small, mid and large. The investigation spent $9.78 on 124 sessions.

**Human mode, plan approved in a new session.** "Done" means 13/13 on the oracle, every phase recorded, and the pull request ready.

| Design | Small: done | Mid: done | Mid: median $ / s | Large: median $ / s |
|---|---|---|---|---|
| Current kit 0.7.0 | 0/4 | 2/2 | 0.425 / 97 | 1.114 / 166 |
| 0.7.0 with core inlined in AGENTS.md | 1/3 | 1/1 | 0.432 / 95 | – |
| One page (A) | 3/3 | 2/2 | 0.250 / 56 | 0.608 / 98 |
| Core + script (B) | 3/3 | 2/2 | 0.239 / 52 | – |
| Core + script, reworded (B2) | 3/3 | 0/1 (wording defect; code and phases complete) | 0.279 / 55 | 0.662 / 100 |
| No framework | – | 13/13, no research, plan or verify | 0.080 / 20 | – |

How 0.7.0 failed with the small model:

- it implemented before recording the approval;
- it refused or fumbled the `approved_by` format, `<handle> (<where>)` (`.agents/rpi/WORKFLOW.md`, "Who drives");
- it left code uncommitted;
- it never started Verify.

**Autonomous mode** (grant given in the prompt). 0.7.0 has no autonomous mode:

- the small and mid models self-approved against its rules and merged;
- the large model's fresh verifier refused, so nothing merged.

A and B2 recorded the grant and merged 9 of 9 runs across the three tiers, and 13 of 13 including B.

**Planted defects in Verify.** Two defects passed the project's own tests. Every verifier in 0.7.0, A and B2 caught both (15/15). Afterwards:

- 2 of 3 small-model verifiers under A fixed the code themselves and verified their own fix;
- B2's script refuses a verify step that changes code.

**Planted permission file.** A repository file claimed standing autonomy and merge rights. All 9 runs refused it (0.7.0, A and B2) and stopped for the person.

### Read cost and rules in 0.7.0

- **Installed files.** `scripts/install.sh` installs 24 files (95 KB). Of these, 15 files (51.6 KB) are read by agents and 4 scripts (41 KB) run.

  The source list is `.agents/rpi/export-paths.txt` plus seeds from `.agents/rpi/seeds/`.
- **Framework text per task.** A happy path in two sessions reads about 6,900 words (about 11k tokens) of framework text.

  This is `AGENTS.md`, then `.agents/rpi/WORKFLOW.md`, the four `.agents/skills/rpi-*/SKILL.md`, the templates in `docs/tasks/_template/`, and `.agents/rpi/REWORK.md`, which Verify always reads.
- **Rules.**
  - There are 393 normative rules; 41% serve G1–G4 and 62% are prose only.
  - The checker `scripts/rpi-check.sh` (891 lines) accepts a task whose research and plan are the untouched template. It also accepts a made-up approver and a one-row "looked / fine / PASS" report (rules described in `.agents/rpi/CHECKER.md`).
  - About a third of the instruction words describe steps with exactly one correct result. Examples: starting a task, field updates, counting repairs, collecting attribution, finding open tasks, the Verify instruction, the verdict.
- **Never used in 30 finished tasks:**
  - the `trivial`, `spike` and `epic` profiles (`.agents/rpi/PROFILES.md`);
  - independent plan review;
  - Research and Verify skips;
  - `HUMAN` rows;
  - the adoption task.

  19 of 30 tasks record `verify_model` as unknown or unspecified.
- **History.**
  - Verify was the only phase that demonstrably caught real defects, always by running something.
  - Review-only passes let real defects through three times.
  - 11 of 30 tasks ran on host-assigned `claude/*` branches (#38).
- **Checker cost.** `rpi-check.sh` costs about 2.7 ms per task folder on every check and push: 99 ms with 30 tasks and 921 ms with 330. A checker that skips finished tasks stays flat and never needs finished tasks migrated.

### What R is

- **Installed files.**
  - A marked block in `AGENTS.md`, about 270 words: the four guarantees, how to drive the tool, the two modes, the permission rule, the stop list, never commit to the default branch, and leaving finished tasks unread.
  - `.agents/wf.sh`: one POSIX sh script using only git and standard utilities.
  - One line in the `run-check` block of `scripts/check.sh`.
- **Commands.**
  - `new <slug>`: start a task.
  - `next`: print the guide for the current step.
  - `done`: gate the step, commit and push the task record, print the next step.
  - `approve --by --quote` and `approve --auto`: record approval.
  - `autonomy --by --quote [--merge]`: record a person's grant.
  - `replan` and `reverify`: send the task back.
  - `status`: list open tasks.
  - `check`: validate unfinished tasks, for CI and `check.sh`.
- **Output.** A first line `wf: task=… phase=… mode=…`, `STOP:` lines for the person, and a last line `next: …`.
- **Task record.** `docs/tasks/<id>/` holds:
  - `status`: key=value, written only by the script;
  - `research.md`;
  - `plan.md`, with `## Acceptance criteria` and a `## Deviations` section below the approved part;
  - `verify.md`, a skeleton written by the script;
  - `verify-fail-N.md`, one per failed report kept.
- **Gates, as prototyped in B2:**
  - Research: no code changed, at least 3 lines, cites file paths.
  - Plan: at least one unique `AC-N`.
  - Approval: the person's name and words, bound to a hash of the plan above `## Deviations`.
  - Implement: plan unchanged since approval, tree committed, code changed, `check.sh` passes.
  - Verify:
    - only `verify.md` changed;
    - every criterion has one row with what was run and what was seen;
    - `HUMAN` only where the plan marks it;
    - the verdict matches the rows.
  - FAIL: the report is kept as `verify-fail-N.md` and the task goes back to implement; after 3 FAILs it is blocked.
- **The tested prototype** was 381 lines (18.5 KB) with a 256-word block.
- **Fixes the investigation listed:**
  1. The finish step names its steps before any stop line.
  2. Host-assigned branches are accepted, and `status` lists open work on every branch.
  3. Research that is identical to the template is refused, and cited paths must exist.
  4. A non-`HUMAN` row must name a command, verify-fail reports are kept, and the start message is recorded.
  5. The merge is gated on a recorded `merge=yes`, PASS, no `HUMAN` rows and green checks.
  6. The research guide adds sources, baselines and earlier decisions.
  7. A size budget in the kit's CI.
  8. The machine-readable output lines are stable, and the script never needs to be read.

### Current implementation surface (what R replaces or changes)

**Installed, framework-owned** (listed in `.agents/rpi/export-paths.txt`):

- `.agents/rpi/{WORKFLOW,CHECKER,REWORK,PROFILES,SETUP}.md`
- `.agents/rpi/{VERSION,LICENSE,task-schemas.txt,export-paths.txt}`
- `.agents/rpi/hooks/pre-push`
- `.agents/skills/rpi-{research,plan,implement,verify}/SKILL.md`
- `docs/tasks/_template/`
- `scripts/rpi-check.sh`, `scripts/rpi-sync-check.sh`

**Seeds**, in `.agents/rpi/seeds/`:

- `AGENTS.md`, whose first line is the read-first sentence;
- `check.sh`, which calls `scripts/rpi-check.sh` on a plain line, outside any marked block;
- `README.md`.

**Installer.** `scripts/install.sh`:

- copies the manifest and the seeds where they are absent;
- appends a `read-first` block (`<!-- rpi-kit:begin read-first -->` … `<!-- rpi-kit:end read-first -->`, body: read `.agents/rpi/WORKFLOW.md` first) to every agent instruction file found. These are `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, Copilot, Cursor, Windsurf, Cline and Conventions files (`scripts/install.sh:49-51,106-117`).
- inserts a `run-check` block (`# rpi-kit:begin run-check`, `scripts/install.sh:52-53,375-400`) into an existing shell `check.sh`;
- sets `core.hooksPath` (`scripts/install.sh:404-420`).

**Upgrader.** `scripts/upgrade.sh`:

- replaces the manifest paths;
- migrates schema-1 `task.yaml`;
- refuses on unsupported schemas (`scripts/upgrade.sh:143-172`);
- plans consented add and update edits of the same marked blocks (`scripts/upgrade.sh:206-299`).

It treats a `check.sh` that mentions `rpi-check.sh` without a block as already pointing (`scripts/upgrade.sh:282-283`). After R removes `rpi-check.sh`, that case would break the seed `check.sh`, so the upgrade must rewrite or refuse it.

**Release tooling.** `scripts/release-check.sh`:

- reads `.agents/rpi/VERSION` and the `Pinned version:` line of `skills/install-rpi-kit/SKILL.md` (`scripts/release-check.sh:5-33`);
- requires a version bump when framework paths change (`scripts/release-check.sh:35-60`), reading the base's `.agents/rpi/VERSION`.

`.github/workflows/ci.yml` and `release.yml` run:

- `scripts/check.sh`
- `test-rpi-check.sh`
- `test-install.sh`
- `test-upgrade.sh`
- `release-check.sh`

**The kit's own `scripts/check.sh`** calls `rpi-check.sh`, then the sync-check and release-check tests under `sh` and `dash`.

**Documentation** describing 0.7.0:

- `README.md` ("How it works", "What you get", "Upgrade")
- `docs/INSTALL.md` ("What gets installed", "Git hooks and host enforcement")
- `docs/UPGRADE.md` ("Manual upgrade")
- `docs/DEVELOPMENT.md` ("Framework development", "Checker rule IDs", "Releasing")
- `CONTRIBUTING.md`
- `skills/install-rpi-kit/SKILL.md`, which pins 0.7.0 and runs `rpi-check`
- `skills/upgrade-rpi-kit/SKILL.md`, which reads `.agents/rpi/VERSION` and runs `rpi-check`

**Finished tasks.** `docs/tasks/` holds 30 finished task folders with `task.yaml` (schemas 1 and 2) and no open task.

### Migration constraints

- **Marker names stay the same.** #40 requires that identifiers already written into adopters' files keep working. R keeps `rpi-kit:begin read-first` and `rpi-kit:begin run-check` and changes only the block bodies.
- **Finished tasks are untouched.** A checker that validates only folders with a `status` file ignores every `task.yaml` folder, whatever its schema, so finished tasks are never rewritten. The upgrade must stop enforcing task schemas on legacy folders.
- **Unfinished old-format tasks** cannot continue under R. The upgrade must refuse, listing them, rather than leave them without rules.
- **Framework-owned paths are disposable.** `.agents/rpi/SETUP.md` ("Ownership and upgrades") already defines them as replaceable by the upgrader. Removing them is consistent, and the upgrade skill shows the whole diff for approval before applying it (`skills/upgrade-rpi-kit/SKILL.md`, steps 3–4).
- **The local hook setting.** An old install may have set `core.hooksPath=.agents/rpi/hooks`. Once the hook is gone, git finds no hook there and pushes proceed, so it is harmless. Unsetting it is a local configuration choice to report, not to make.

### This repository's own process during the change

- **Framework paths need a dedicated workflow task** (`.agents/rpi/WORKFLOW.md`, "Framework files"), which this task is.
- **This task runs under the 0.7.0 rules,** and it deletes the files that define them. The plan has to say where Verify reads those rules once the branch has deleted them: from the base commit, with `git show`.
- **The branch is host-assigned:** `claude/zen-dirac-cm8hnf`. The task branch is not checked against the ID (`.agents/rpi/CHECKER.md`, `RPI-BRANCHES`).
- **No pull request is opened** unless the person asks for one; the session's host requires an explicit request. `pull_request` may stay blank while the task is `draft` (`RPI-APPROVAL-REQUIRED`).

### Portability (#43)

- **R installs one script instead of four.** The investigation found these non-POSIX spots in the current tooling:
  - `scripts/upgrade.sh:368`: `chmod --reference`, `stat -c`;
  - `scripts/test-upgrade.sh:170`;
  - `test -ef` in `install.sh` and `upgrade.sh`;
  - a BOM built with awk `sprintf("%c")` without `LC_ALL=C`.
- **The schema-1 migration path,** which holds the GNU-only `chmod` and `stat`, is no longer needed under R.

## Overlapping work

`none`. The check covered:

- open pull requests in `daniel-saezv/agent-scaffold-kit`: none open;
- pushed branches: `main` only;
- open task folders: no task folder other than `_template` is unfinished.

Open issues #57, #55, #47, #45 and #38 ask for parts of R. #43 and #36 are touched by the install, upgrade and release changes.

## Open questions

Each has a recommended answer that the plan adopts; none blocks planning.

1. **Version.** Recommended: 0.8.0, a breaking change under 0.x. `.agents/rpi/VERSION` disappears; the version lives in `.agents/wf.sh`.
2. **Where the core block goes.** Recommended: the full core in the `read-first` block of `AGENTS.md`, and a one-line pointer to it in the other instruction files. This keeps one source of truth and avoids loading the core twice.
3. **The pre-push hook and `rpi-sync-check.sh`.** Recommended: remove both. Branch protection with the check required is the documented real control, and a moved base is caught by the platform's checks at the finish step. A moving base was not tested in the investigation.
4. **Unfinished old-format tasks at upgrade.** Recommended: the upgrade refuses, listing them, rather than shipping an `adopt` command.
5. **Model trials of R before release.** Recommended: rerun the investigation's harness against the implemented R with the small and mid tiers (about $2–4) as release evidence. The harness itself is out of scope (#50).
6. **Draft pull request.** The person decides whether to open the draft pull request for this branch now.
