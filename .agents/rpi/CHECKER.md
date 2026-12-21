# RPI Checker Rules

Read this to interpret a `scripts/rpi-check.sh` diagnostic, to write `task.yaml` or skill frontmatter by hand, or to change a rule. The checker enforces exactly these rules, offline; it does not check branch names, pull request readiness, merges, or whether evidence is true.

A rule's stable ID (`RPI-` and uppercase hyphenated words) starts its bullet and each of its diagnostics: `FAIL: [<ID>] <path>[:<line>]: <message>`, with the path last in a few scaffold diagnostics. IDs are never renamed or reused; a removed rule's ID joins the retired list. `scripts/test-rpi-check.sh` requires every ID here to be enforced and tested failing and passing, and every enforced ID to be here. Notes explain rules and are not checked on their own.

Retired rule IDs: none.

**Syntax and schema**

- `RPI-FLAT-SYNTAX` Every `task.yaml`, the template `task.yaml`, and every `SKILL.md` frontmatter use the flat subset syntax below.
- Note: flat subset syntax. One top-level `key: "value"` per line, in column 1, one space after the colon. A key is a lowercase letter, then lowercase letters, digits or underscores. A value is double-quoted on one line: no backslashes, no control characters (tabs included), nothing after the closing quote; `""` is blank. Empty lines and column-1 `#` comments are allowed; a UTF-8 BOM and CRLF are tolerated. Anything else (duplicate keys, indentation, `---`/`...`, anchors, aliases, lists, inline maps, block or multiline values) is rejected with path and line.
- `RPI-TASK-SCHEMA` A `task.yaml` (task or template) has a supported `schema` and exactly that schema's keys: none missing, none unknown.
- Note: schema `"2"` has 23 keys: `schema`, `id`, `type`, `status`, `phase`; `research_tool`, `research_model`, `plan_tool`, `plan_model`, `implement_tool`, `implement_model`, `verify_tool`, `verify_model`; `plan_review_tool`, `plan_review_model`; `research_skipped_reason`, `verify_skipped_reason`; `approved_by`, `approved_at`; `base_branch`, `task_branch`, `pull_request`; `updated`. A task with a syntax error, an unsupported `schema`, or a missing or unknown key gets no further state checks until that is fixed.

**Scaffold**

- `RPI-SCAFFOLD-FILES` Required: `AGENTS.md`, `README.md`, `scripts/check.sh`, `scripts/rpi-check.sh`, `.agents/rpi/WORKFLOW.md`, `.agents/rpi/CHECKER.md`, `.agents/rpi/hooks/pre-push`, `SKILL.md` in `.agents/skills/rpi-research`, `rpi-plan`, `rpi-implement` and `rpi-verify`, and `task.yaml`, `research.md`, `plan.md`, `log.md` and `verify.md` in `docs/tasks/_template/`.
- `RPI-HOOK-EXECUTABLE` `.agents/rpi/hooks/pre-push` is executable.
- `RPI-SKILL-FRONTMATTER` Every `SKILL.md` under `.agents/skills/rpi-*` starts on line 1 with `---` (after an optional BOM) and has a closing `---` line; other keys are allowed.
- `RPI-SKILL-NAME` Its frontmatter has `name`, equal to the skill's folder name.
- `RPI-SKILL-DESCRIPTION` Its frontmatter has a nonblank `description`.
- Note: project-owned skills (folders under `.agents/skills/` not starting with `rpi-`) are not checked and may use any valid Agent Skills frontmatter.
- Note: the template `task.yaml` is checked only by `RPI-FLAT-SYNTAX` and `RPI-TASK-SCHEMA`, so placeholders are allowed there.

**Task folders and identity**

- `RPI-TASK-STATE-FILE` Every non-hidden folder in `docs/tasks/` other than `_template` is a task and needs `task.yaml`.
- `RPI-TASK-FOLDER-NAME` The folder name is `YYYYMMDD-slug`: a valid calendar date, a hyphen, and lowercase alphanumeric segments joined by single hyphens.
- `RPI-TASK-ID` `id` equals the folder name.
- `RPI-MD-FRONTMATTER` No `.md` file in a task folder or in `_template/` starts with a `---` line (after an optional BOM).
- `RPI-PLACEHOLDER` Outside `docs/tasks/_template/`, no value contains a `<...>` segment (such as `<tool>` or `task/<YYYYMMDD-slug>`).

**Type, status, and phase**

- `RPI-TYPE` `type` is one of `change`, `trivial`, `spike`, `epic`. Only `trivial` may skip a phase; each non-`change` type has its own rules.
- `RPI-LIFECYCLE` `status` is `draft`, `approved` or `verified`; `phase` is `research`, `plan`, `implement` or `verify`. The only valid pairs are `research`/`draft`, `plan`/`draft`, `implement`/`approved`, `verify`/`approved` and `verify`/`verified`.
- `RPI-DATES` `updated`, and `approved_at` when nonblank, are valid ISO `YYYY-MM-DD` dates.
- `RPI-BRANCHES` `base_branch` and `task_branch` are nonblank. `task_branch` is not compared with `id`.

**Approval and PR**

- `RPI-APPROVAL-REQUIRED` With `status` `approved` or `verified`, `approved_by`, `approved_at` and `pull_request` are nonblank. `pull_request` may be blank only while `draft`.
- `RPI-DRAFT-UNAPPROVED` With `status` `draft`, `approved_by` and `approved_at` are blank.
- `RPI-APPROVER-FORMAT` `approved_by` is `"<user> (<where approved>)"`: the approver's code-host handle (letters, digits, dots, underscores, hyphens; first a letter or digit), a space, and a nonblank place in parentheses with none inside, for example `"jane.doe_2 (chat)"`.

**Phase attribution**

- `RPI-ATTRIBUTION-COMPLETED` Phases run research, plan, implement, verify. `<phase>_tool` and `<phase>_model` are nonblank for every earlier phase that was not skipped, and for `verify` once `status` is `verified`. Use `unknown` or `unspecified` when the real value is not available.
- `RPI-ATTRIBUTION-PENDING` Both are blank for every later phase and for a skipped phase, so going back to `plan` / `draft` clears implement and verify attribution, and to `implement` / `approved` clears verify attribution.
- Note: the current phase's attribution may be blank or filled.
- Note: `implement_tool` / `implement_model` name the last session that changed files in Implement, a defect-loop fix included. The `- Implemented by: <tool> / <model>` lines in `log.md` are the complete record.

**Optional Plan review**

- `RPI-PLAN-REVIEW-PAIR` `plan_review_tool` and `plan_review_model` are both blank or both nonblank.
- `RPI-PLAN-REVIEW-PHASE` They are blank during Research; a filled pair is allowed from Plan onward. Values equal to the author's are valid, because separate sessions can use the same tool and model.

**Skips**

- `RPI-SKIP-TRIVIAL` `research_skipped_reason` and `verify_skipped_reason` may be nonblank only when `type` is `trivial`. A nonblank reason means the phase is skipped.
- `RPI-SKIP-RESEARCH-PHASE` Research cannot be skipped while `phase` is `research`.
- `RPI-SKIP-RESEARCH-LINE` When research is skipped and `plan.md` exists, `plan.md` has a line exactly of the form `Research: skipped - <reason>`: in column 1, a hyphen between single spaces, and a nonblank reason.

**Required documents**

- `RPI-DOC-RESEARCH` `research.md` is required in every phase unless research is skipped.
- `RPI-DOC-PLAN` `plan.md` is required in `plan`, `implement` and `verify`.
- `RPI-DOC-LOG` `log.md` is required in `implement` and `verify`.
- `RPI-DOC-VERIFY` In `verify`, `verify.md` is required unless Verify is skipped.
- `RPI-VERIFY-PHASE-ONLY` `verify.md` exists only in the `verify` phase.
- `RPI-VERIFY-SKIP-EXCLUSIVE` `verify.md` cannot coexist with `verify_skipped_reason`.
- `RPI-VERIFY-NEEDS-PLAN` `verify.md` requires `plan.md`.

**Acceptance criteria (`plan.md`)**

- `RPI-AC-FORMAT` Criteria are the lines under `## Acceptance criteria`, up to the next `#` or `##` heading. Each line there starting with `- AC-` is `- AC-N: <text>`, with N a positive integer without leading zeros and nonblank text. Other lines are ignored.
- `RPI-AC-UNIQUE` Criterion IDs are unique within `plan.md`.
- `RPI-AC-REQUIRED` An `approved` or `verified` plan has at least one criterion.
- Note: an ID is also never reused after approval; the checker sees only the current file, not history.

**Verify report (`verify.md`)**

- `RPI-REPORT-IMPLEMENTED-BY` Exactly one line starts with `Implemented by:` before the evidence table, with a nonblank value.
- `RPI-REPORT-TABLE` The first table with the header `| AC ID | Method | Evidence | Result |` (cells trimmed) is the evidence table. The next line is a separator of `|`, `-`, `:`, spaces and tabs with at least one `-`. Rows run until the first line not starting with `|` (leading spaces and tabs ignored, here and in the header).
- `RPI-REPORT-ROW` Each row has exactly 4 cells (write a literal pipe as `&#124;`), an `AC-N` ID, and nonblank Method and Evidence. The trimmed Result is exactly `PASS`, `FAIL` or `HUMAN`; these words elsewhere are ignored.
- `RPI-REPORT-HUMAN` A `HUMAN` row is allowed only for a criterion whose text in `plan.md` starts with `Human check (<reason>): ` followed by nonblank text, where the reason is nonblank and has no parentheses: `- AC-N: Human check (<reason>): <behaviour>`.
- `RPI-REPORT-COVERAGE` Exactly one row per criterion in `plan.md`, and no row for an undefined ID.
- `RPI-REPORT-VERDICT` A line starting with `Overall verdict:` follows the table.
- Note: the value after `Overall verdict:` is not checked.
- `RPI-VERIFIED-PASS` `status: "verified"` needs a report that passes all these rules with every Result `PASS` or `HUMAN`, or a valid `trivial` Verify skip.
- Note: a `HUMAN` row is a check the approved plan leaves to a person, performed before merging; it is never `PASS`.

**Spike profile**

- `RPI-SPIKE-REPORT` For `type: "spike"`, `report.md` is required in `verify` (not earlier).
- `RPI-SPIKE-PROTOTYPE` For `type: "spike"`, an existing `plan.md` has a column-1 line matching `^Prototype: none$` or `^Prototype: disposable - [^[:space:]]`.

**Epic profile**

- `RPI-EPIC-CHILD-FORMAT` For `type: "epic"`, child entries are the lines under `## Child tasks` in an existing `plan.md`, up to the next `#` or `##` heading. Each line there starting with `- Child:` is `- Child: <YYYYMMDD-slug>: <summary>`, with a valid date, a valid lowercase hyphenated slug and a nonblank summary. Other lines are ignored.
- `RPI-EPIC-CHILD-UNIQUE` Child IDs under `## Child tasks` are unique and differ from the epic's own `id`.
- `RPI-EPIC-CHILD-REQUIRED` An `approved` or `verified` `epic` plan has at least one valid `- Child:` entry.
- `RPI-EPIC-CHILD-VERIFIED` For a `verified` `epic`, every listed child has a `docs/tasks/<child-id>/task.yaml` with valid flat syntax, schema `"2"`, `type` not `"epic"`, `status: "verified"`, blank `verify_skipped_reason`, a `verify.md`, and a nonblank `task_branch` and `pull_request` unlike the epic's and every other child's.
