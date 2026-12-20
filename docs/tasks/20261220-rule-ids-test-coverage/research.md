# Research: Stable rule IDs and enforced test coverage for rpi-check.sh

## Question

How can every rule enforced by `scripts/rpi-check.sh` get a stable ID, and how can `scripts/test-rpi-check.sh` fail whenever a rule lacks at least one failing case and one passing case?

## Findings

### Ownership

- `scripts/rpi-check.sh`, `scripts/test-rpi-check.sh`, and `.agents/rpi/WORKFLOW.md` are framework-owned (`.agents/rpi/WORKFLOW.md` section 10; `docs/DEVELOPMENT.md` "Framework development"). The human asked for this as a dedicated workflow task, so changing them here is allowed.
- `.agents/rpi/export-paths.txt` exports both scripts and `.agents/rpi/`, so adopting projects get the IDs and the coverage gate on upgrade.

### How the checker reports today

- Every diagnostic goes through `fail()` (`scripts/rpi-check.sh:29-32`) as `FAIL: <path>[:<line>]: <message>`. Nothing in a diagnostic names the rule it enforces.
- Diagnostics come from three places:
  1. Shell `fail` calls in `check_template` (`:308-319`), `check_task` (`:321-489`), `check_skill` (`:494-525`), and the main block (`:530-563`).
  2. `FLAT_AWK` parser errors (`:41-116`), shared by `task.yaml`, the template `task.yaml`, and `SKILL.md` frontmatter, emitted as `E<TAB>line<TAB>message` and turned into diagnostics by `report_errors` (`:123-133`).
  3. `AC_AWK` errors for `plan.md` and `verify.md` (`:163-248`), emitted as `E<TAB>path<TAB>line<TAB>message` and printed at `:472-480`.
- Any rule ID therefore has to travel through both awk record formats as well as through `fail`.

### How the harness works today

- `scripts/test-rpi-check.sh` builds one valid baseline scaffold (`:21-94`), copies it per case (`start_case`, `:118-150`), mutates it, and calls `run_case <exit> [diagnostic...]` (`:154-187`). `run_case` compares exact stdout and stderr under both `sh` and `dash`.
- A failing case already states its exact expected diagnostics, so if each diagnostic carried its rule ID, the harness could tell which rules a failing case covers with no extra tagging.
- Passing cases call `run_case 0` with no further arguments (for example `:217`, `:259`, `:265`, `:294`, `:299`, `:319`). Nothing records which rule a passing case exercises, so passing coverage has to be declared explicitly.
- The harness has no concept of rule coverage and does not read `WORKFLOW.md`. It currently reports `189 cases passed under sh and dash (378 runs); 14 hook runs passed`.

### The rules, as written

`.agents/rpi/WORKFLOW.md` section 3 "Rules enforced by `scripts/rpi-check.sh`" (lines 50-113) lists the rules as bullets under ten bold group headings; the "Flat subset syntax" (lines 30-38) and schema-key paragraphs (lines 40-48) above it are also enforced. Some bullets bundle several independently checked conditions (for example the `verify.md` bullet at line 97 covers "verify phase only", "required unless skipped", "cannot coexist with a skip reason", and "requires `plan.md`"), and a few bullets describe behavior that the checker does not enforce:

- "IDs are unique and never reused for new criteria after approval" (line 102): only uniqueness within the current file is checked (`scripts/rpi-check.sh:185`); reuse across history is not.
- The `implement_tool` / `implement_model` overwrite bullet (line 83) and "current phase's attribution may be blank or filled" (line 86) are guidance or permissions, not failure conditions.
- "`Overall verdict:` value is not checked" (line 111) is a permission attached to an enforced rule (the line must exist after the table).

### Current coverage, per diagnostic

Every diagnostic has a failing case except these:

- `missing frontmatter: file is empty` for an empty `SKILL.md` (`scripts/rpi-check.sh:110`): no case.
- The line-start anchor/alias diagnostic `anchors and aliases are not supported` (`scripts/rpi-check.sh:69`): only the value forms (`&ref`, `*ref` after `key: `, `:86-87`) are tested (`scripts/test-rpi-check.sh:247-248`).
- `missing required file: .agents/skills/<name>/SKILL.md` inside `check_skill` (`scripts/rpi-check.sh:498-501`) is unreachable: the caller skips directories without `SKILL.md` (`:549`), and the required-skill message comes from the main block (`:545`).

Rules without a targeted passing case (that is, only the untouched baseline passes them) include: the pre-push hook executable bit, Markdown frontmatter (a `---` line that is not line 1), `task_branch` not compared with `id`, `pull_request` filled while `draft`, valid folder names other than the baseline, schema key order, and `approved_by` beyond the single baseline value. Most other rules already have a natural passing case, for example `profile-*` (`:296-300`), `trivial-research-skip` (`:316-319`), `current-phase-blank` (`:487-490`), `template-values-unchecked` (`:651-654`), `additional-skill` (`:679-682`), and `approved-result-fail` (`:617-620`).

### Other consumers of the diagnostic format

- `scripts/check.sh` and `.agents/rpi/seeds/check.sh` only look at the checker's exit status (`scripts/check.sh:18`).
- `.agents/rpi/hooks/pre-push` runs `scripts/check.sh` and inspects only its exit status.
- `scripts/test-install.sh` and `scripts/test-upgrade.sh` do not parse `rpi-check.sh` diagnostics (only `rpi-check.sh` file contents in `scripts/test-upgrade.sh:123-182`).
- So adding a rule ID to each diagnostic line only affects `scripts/test-rpi-check.sh`'s expected output, plus anyone who greps diagnostics by hand.
- The string `RPI-` does not occur in `scripts/`, `.agents/`, `README.md`, or `docs/DEVELOPMENT.md`, so an `RPI-` prefix can be found reliably with grep.

### Versioning

`.agents/rpi/VERSION` is `0.1.0`. Earlier framework tasks did not bump it (`docs/tasks/20261220-plan-self-review-checks/plan.md` AC-6 requires it to stay `0.1.0`).

### Candidate design

1. **IDs:** one ID per enforced rule, in the form `RPI-<AREA>-<NAME>` (uppercase letters and digits joined by hyphens, for example `RPI-SKILL-NAME`), listed next to its rule in `WORKFLOW.md` section 3. Bundled bullets are split so that each bullet holds one rule. IDs are never renamed or reused; a retired ID stays listed as retired.
2. **Diagnostics:** `FAIL: [<ID>] <path>[:<line>]: <message>`. `fail` takes the ID as its first argument, and both awk record formats gain an ID field.
3. **Coverage gate in the harness:**
   - Enforced IDs are those that occur in `scripts/rpi-check.sh`, found by grep. Documented IDs are those in `WORKFLOW.md`. The two sets must be equal.
   - A rule has a failing case when a `run_case 1` that matched under both shells expected a diagnostic with that ID.
   - A rule has a passing case when a `run_case 0` that matched under both shells named that ID (passing cases list the IDs they exercise: `run_case 0 RPI-...`). An unknown ID in a tag fails the harness.
   - The harness exits 1 and names each rule that lacks a failing case, a passing case, or documentation.

## Overlapping work

none. `gh api repos/daniel-saezv/agent-scaffold-kit/pulls?state=open` returned no open pull requests, the only remote branches are `main` and this session's branch, and every existing task folder in `docs/tasks/` is `verify` / `verified`.

## Open questions

1. **ID format:** mnemonic `RPI-<AREA>-<NAME>` (recommended: readable in diagnostics and stable as long as names are never reused) or numbered `RPI-NNN` (compact, but meaningless without the table)?
2. **Diagnostic format change:** is it acceptable to prefix each diagnostic with `[<ID>]`? This is a visible output change for adopters. The alternative (IDs only in source comments and the harness) cannot prove that a failing case triggered the rule it claims to cover.
3. **Rule granularity:** one ID per independently checked condition (split bundled bullets), rather than one ID per existing bullet or one per diagnostic message. Recommended: per condition, with all `FLAT_AWK` syntax errors sharing a single `RPI-FLAT-SYNTAX` ID.
4. **Unenforced statements:** the bullets about criterion IDs not being reused across history and implement-attribution overwrite are not enforced. Recommended: give them no ID, and move or reword them so that the "Rules enforced" section lists only enforced rules.
5. **Dead code:** remove the unreachable `check_skill` missing-file branch (`scripts/rpi-check.sh:498-501`) rather than invent a case for it. Recommended: remove it.
6. **Baseline as passing case:** should the untouched baseline count as a passing case for a rule? Recommended: no. Each rule needs a named passing case that exercises it, so some new small passing cases are needed.
7. **VERSION:** keep `.agents/rpi/VERSION` at `0.1.0`, as earlier framework tasks did?

## Addendum (2026-12-20): diagnostic shapes

- The first Verify run found that not every diagnostic starts with a path. Five scaffold diagnostics put the message first and the path last:
  - `missing required file: <path>` (`scripts/rpi-check.sh:315`, `:538`, `:545`);
  - `not executable: .agents/rpi/hooks/pre-push` (`:541`);
  - `missing directory: docs/tasks/_template` (`:556`).
- These message texts predate this task: they are the same on `origin/main` apart from the new prefix.
- All other diagnostics have the form `<path>[:<line>]: <message>`.
- The format "`FAIL: <path>[:<line>]: <message>`" in the checker's original header comment was therefore already imprecise before this task.
- The amendment documents the prefix as `FAIL: [<ID>] <diagnostic>`, with `<diagnostic>` unchanged from before.
