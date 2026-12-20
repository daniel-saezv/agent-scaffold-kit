# RPI Checker Rules

The checker enforces exactly the rules in this reference, offline. It does not check branch names, PR readiness, merges, or the truth of evidence.

Each enforced rule has a stable ID: `RPI-` followed by uppercase letters and digits in hyphen-separated words. Every bullet below that starts with an ID is one rule, and every diagnostic names the rule it enforces: `FAIL: [<ID>] <diagnostic>`. The diagnostic is usually `<path>[:<line>]: <message>`; a few scaffold diagnostics name the path last, such as `missing required file: <path>`. An ID is never renamed or reused. When a rule is removed, its ID moves to the retired list below and stays there. `scripts/test-rpi-check.sh` fails unless every ID in `scripts/rpi-check.sh` is listed here, every ID listed here is used by the checker, and every rule has at least one failing case and one passing case. Notes (bullets without an ID) explain the rules but are not checked on their own.

Retired rule IDs: none.

**Syntax and schema**

- `RPI-FLAT-SYNTAX` Every `task.yaml`, the template `task.yaml`, and every `SKILL.md` frontmatter use the flat subset syntax in `.agents/rpi/WORKFLOW.md`.
- `RPI-TASK-SCHEMA` A `task.yaml` (task or template) has a supported `schema` and exactly that schema's keys: no missing and no unknown keys.

**Scaffold**

- `RPI-SCAFFOLD-FILES` These files are required: `AGENTS.md`, `README.md`, `scripts/check.sh`, `scripts/rpi-check.sh`, `.agents/rpi/WORKFLOW.md`, `.agents/rpi/CHECKER.md`, `.agents/rpi/hooks/pre-push`, `SKILL.md` in each of `.agents/skills/rpi-research`, `rpi-plan`, `rpi-implement`, and `rpi-verify`, and `docs/tasks/_template/` with `task.yaml`, `research.md`, `plan.md`, `log.md`, and `verify.md`.
- `RPI-HOOK-EXECUTABLE` `.agents/rpi/hooks/pre-push` is executable.
- `RPI-SKILL-FRONTMATTER` Every `SKILL.md` under `.agents/skills/rpi-*` starts on line 1 with `---` (after an optional BOM) and has a closing `---` line.
- `RPI-SKILL-NAME` Its frontmatter has `name`, equal to the skill's folder name.
- `RPI-SKILL-DESCRIPTION` Its frontmatter has a nonblank `description`.
- Note: project-owned skills under `.agents/skills/` (directories not starting with `rpi-`) are not validated by `scripts/rpi-check.sh` and may use any valid Agent Skills frontmatter.
- Note: the template `task.yaml` is checked only by `RPI-FLAT-SYNTAX` and `RPI-TASK-SCHEMA` (exactly the 23 schema-2 keys). Its other values are not checked, so placeholders are allowed there.

**Task folders and identity**

- `RPI-TASK-STATE-FILE` Every non-hidden folder in `docs/tasks/` other than `_template` is a task and requires `task.yaml`.
- `RPI-TASK-FOLDER-NAME` The folder name is `YYYYMMDD-slug`: a valid calendar date, a hyphen, and lowercase alphanumeric segments separated by single hyphens.
- `RPI-TASK-ID` `id` equals the folder name.
- `RPI-MD-FRONTMATTER` No `.md` file in a task folder or in `_template/` may start with a `---` line (after an optional BOM).
- `RPI-PLACEHOLDER` Placeholders are allowed only inside `docs/tasks/_template/`. In real task state, a value that contains a `<...>` segment anywhere (such as `<tool>` or `task/<YYYYMMDD-slug>`) is rejected.

**Type, status, and phase**

- `RPI-TYPE` `type` is the closed set `change | trivial | spike | epic`. Only `trivial` may skip a phase; `trivial`, `spike`, and `epic` each have profile-specific rules.
- `RPI-LIFECYCLE` `status` is `draft`, `approved`, or `verified`; `phase` is `research`, `plan`, `implement`, or `verify`. The only valid pairs are those in the lifecycle table in `.agents/rpi/WORKFLOW.md`.
- `RPI-DATES` `updated` and nonblank `approved_at` must be valid ISO `YYYY-MM-DD` calendar dates.
- `RPI-BRANCHES` `base_branch` and `task_branch` are always nonblank. `task_branch` is not compared with `id`.

**Approval and PR**

- `RPI-APPROVAL-REQUIRED` With `status` `approved` or `verified`, `approved_by`, `approved_at`, and `pull_request` are nonblank. `pull_request` may be blank only while `draft` (for example, while drafting the first plan).
- `RPI-DRAFT-UNAPPROVED` With `status` `draft`, `approved_by` and `approved_at` must be blank.
- `RPI-APPROVER-FORMAT` `approved_by` has the form `"<user> (<where approved>)"`: `<user>` is the approver's handle on the code host (whichever host the repository uses), then one space, then where the approval was given in parentheses, for example `"jane.doe_2 (chat)"`. `<user>` contains only letters, digits, dots, underscores, and hyphens and starts with a letter or digit; the parenthesized part is nonblank and contains no parentheses.

**Phase attribution**

- `RPI-ATTRIBUTION-COMPLETED` Phases are ordered research, plan, implement, verify. `<phase>_tool` and `<phase>_model` are both nonblank for every phase before the current one that was not skipped, and for `verify` once `status` is `verified`. Use `unknown` or `unspecified` when the real value is not available.
- `RPI-ATTRIBUTION-PENDING` Both are blank for every phase after the current one and for a skipped phase. Moving back therefore clears attribution: returning to `plan` / `draft` clears implement and verify attribution, and returning to `implement` / `approved` clears verify attribution.
- Note: the current phase's attribution may be blank or filled.
- Note: for Implement, `implement_tool` / `implement_model` name the last session that changed files in Implement, including a defect-loop fix; each implementing session overwrites them. The `- Implemented by: <tool> / <model>` lines in `log.md` are the complete record of every implementing tool and model.

**Optional Plan review**

- `RPI-PLAN-REVIEW-PAIR` `plan_review_tool` and `plan_review_model` are both blank or both nonblank.
- `RPI-PLAN-REVIEW-PHASE` Review attribution is blank during Research; a populated pair is allowed from Plan onwards. Matching author/reviewer values are valid because distinct sessions can use the same tool and model.

**Skips**

- `RPI-SKIP-TRIVIAL` `research_skipped_reason` and `verify_skipped_reason` may be nonblank only when `type` is `trivial`. A nonblank reason means the phase is skipped.
- `RPI-SKIP-RESEARCH-PHASE` Research cannot be skipped while `phase` is `research`.
- `RPI-SKIP-RESEARCH-LINE` When research is skipped and `plan.md` exists, `plan.md` must contain a line of exactly the form `Research: skipped - <reason>`: starting in column 1, then a hyphen surrounded by single spaces, then a nonblank reason.

**Required documents**

- `RPI-DOC-RESEARCH` `research.md` is required in every phase unless research is skipped.
- `RPI-DOC-PLAN` `plan.md` is required in the `plan`, `implement`, and `verify` phases.
- `RPI-DOC-LOG` `log.md` is required in the `implement` and `verify` phases.
- `RPI-DOC-VERIFY` In the `verify` phase, `verify.md` is required unless Verify is skipped.
- `RPI-VERIFY-PHASE-ONLY` `verify.md` exists only in the `verify` phase.
- `RPI-VERIFY-SKIP-EXCLUSIVE` `verify.md` cannot coexist with `verify_skipped_reason`.
- `RPI-VERIFY-NEEDS-PLAN` `verify.md` requires `plan.md`.

**Acceptance criteria (`plan.md`)**

- `RPI-AC-FORMAT` Canonical criteria are lines under the `## Acceptance criteria` heading, up to the next `#` or `##` heading. Each line there that starts with `- AC-` must have the form `- AC-N: <text>`, with N a positive integer without leading zeros and nonblank text. Other lines in the section are ignored.
- `RPI-AC-UNIQUE` Criterion IDs are unique within `plan.md`.
- `RPI-AC-REQUIRED` An `approved` or `verified` plan needs at least one criterion.
- Note: criterion IDs are also never reused for new criteria after approval. The checker sees only the current file, so it cannot check reuse across history.

**Verify report (`verify.md`)**

- `RPI-REPORT-IMPLEMENTED-BY` The report has exactly one line starting with `Implemented by:` before the evidence table, with a nonblank value.
- `RPI-REPORT-TABLE` The report's first table with the header `| AC ID | Method | Evidence | Result |` (cells trimmed) is the evidence table. The next line is a separator row of `|`, `-`, `:`, spaces, and tabs, containing at least one `-`. Rows continue until the first line that does not start with `|` (leading spaces or tabs are ignored, here and in the header).
- `RPI-REPORT-ROW` Each row has exactly 4 cells (encode literal pipes as `&#124;`), an ID of the form `AC-N`, and nonblank Method and Evidence cells. The trimmed Result cell must be exactly `PASS` or `FAIL`; these words elsewhere are ignored.
- `RPI-REPORT-COVERAGE` There is exactly one row per criterion defined in `plan.md`, and no row for an undefined ID.
- `RPI-REPORT-VERDICT` A line starting with `Overall verdict:` follows the table.
- Note: the value of the `Overall verdict:` line is not checked.
- `RPI-VERIFIED-PASS` `status: "verified"` requires a report that passes all of these rules with every Result `PASS`, or a valid `trivial` Verify skip.

**Spike profile**

- `RPI-SPIKE-REPORT` For `type: "spike"`, `report.md` is required in the `verify` phase (and not required in earlier phases).
- `RPI-SPIKE-PROTOTYPE` For `type: "spike"`, when `plan.md` exists, it must contain a column-1 line matching `^Prototype: none$` or `^Prototype: disposable - [^[:space:]]`.

**Epic profile**

- `RPI-EPIC-CHILD-FORMAT` For `type: "epic"`, when `plan.md` exists, canonical child entries are lines under the `## Child tasks` heading, up to the next `#` or `##` heading. Each line there that starts with `- Child:` must have the form `- Child: <YYYYMMDD-slug>: <summary>`, with a valid calendar date, a valid lowercase hyphenated slug, and a nonblank summary. Other lines in the section are ignored.
- `RPI-EPIC-CHILD-UNIQUE` Child task IDs under `## Child tasks` must be unique within `plan.md` and must not equal the epic's own `id`.
- `RPI-EPIC-CHILD-REQUIRED` An `approved` or `verified` `epic` plan needs at least one valid `- Child:` entry under `## Child tasks`.
- `RPI-EPIC-CHILD-VERIFIED` For an `epic` with `status: "verified"`, every listed child task ID must exist at `docs/tasks/<child-id>/task.yaml` with valid flat syntax and schema `"2"`, `type` not `"epic"`, `status: "verified"`, blank `verify_skipped_reason`, an existing `verify.md`, nonblank `task_branch` distinct from the epic and from every other listed child, and nonblank `pull_request` distinct from the epic and from every other listed child.

