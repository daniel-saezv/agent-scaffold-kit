# Log: Prepare the repository as a public product

## Entries

### 2026-12-21 (Plan round 1)

- Phase: `plan` / `draft`
- Preflight: clean working tree on `claude/peaceful-dirac-wxmwfs`; `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync` (`BASE_OID=e502d7ef98ed8b039ec96b9269dd967f667b6463`, shallow clone).
- Overlap check: none (no open pull requests; remote branches are `main` and this task branch; other task folders are `verified`).
- Human answers to the research questions, given in chat on 2026-12-21: copyright holder "Daniel Saez Vilarrubia"; additional community files "Issue templates, SECURITY.md, Code of conduct"; README shape "Short README + docs (Recommended)"; naming "Agent-scaffold-kit". The naming answer is ambiguous and the plan records its reading in `## Goal`.
- Actions: drafted `plan.md` and set `task.yaml` to `plan` / `draft` with plan attribution.
- Self-review counts: 8 work items, 11 distinct repository files, 10 ACs; 45 AC pairs checked with 0 conflicts.
- Independent review: not requested.

### 2026-12-21 (Plan round 2)

- Phase: `plan` / `draft`
- Trigger: the human approved the plan ("I approve docs/tasks/20261221-public-product/plan.md"), interrupted before the approval was recorded, withdrew it ("I dont approve"), and then asked: "rename the product to agent-scaffold-kit in the plan". No approval was ever recorded in `task.yaml`, so the plan was rewritten in place.
- Preflight: clean working tree on `claude/peaceful-dirac-wxmwfs`; `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync` (`BASE_OID=e502d7ef98ed8b039ec96b9269dd967f667b6463`, shallow clone).
- Overlap check: none (unchanged; the only open pull request is this task's #33).
- Research impact: appended `## Addendum (2026-12-21): product rename to agent-scaffold-kit` to `research.md`.
- Actions: the plan now names the product agent-scaffold-kit in all documentation, adds AC-11, extends the allowed differences in AC-4, and proposes the rename of identifiers (markers, skill folder, install branch, release titles, script messages) as a separate dedicated task because it needs a migration and a release.
- Self-review counts: 8 work items, 11 distinct repository files, 11 ACs; 55 AC pairs checked with 0 conflicts.
- Independent review: not requested.

### 2026-12-21 (Plan round 3)

- Phase: `plan` / `draft`
- Trigger: human message during round 2: "We should add on this scope the fix for installation? Because if not theres installations without copyright files". The agent recommended including it and revised the draft; the plan was never approved, so it was rewritten in place.
- Preflight: clean working tree on `claude/peaceful-dirac-wxmwfs` after the round 2 push; `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Overlap check: none (unchanged; the only open pull request is this task's #33).
- Research impact: appended `## Addendum (2026-12-21): license notice in installed copies` to `research.md`.
- Ownership: the plan now changes framework-owned paths (`.agents/rpi/LICENSE`, `.agents/rpi/export-paths.txt`, `.agents/rpi/VERSION`). They are planned explicitly at the human's request, with a version bump to 0.4.3.
- Actions: added work item 9 and AC-12 and AC-13, rewrote AC-3 and AC-10, moved the check run from work item 8 to work item 9, and updated risks and self-review.
- Self-review counts: 9 work items, 17 distinct repository files, 13 ACs; 78 AC pairs checked with 0 conflicts.
- Independent review: not requested.

### 2026-12-21 (Approval)

- Approval: "I approve docs/tasks/20261221-public-product/plan.md" — `daniel-saezv (chat)` on `2026-12-21`, given after plan round 3 was published.
- Preflight: clean working tree on `claude/peaceful-dirac-wxmwfs`; `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync` (`BASE_OID=e502d7ef98ed8b039ec96b9269dd967f667b6463`, shallow clone).

### 2026-12-21 (Work item 1)

- Work item: 1 (AC-1)
- Implemented by: Claude Code / unspecified
- Preflight: clean; `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: added `LICENSE` with the standard MIT License text and the line `Copyright (c) 2026 Daniel Saez Vilarrubia`.
- Deviations: none.
- Check results: `sh scripts/check.sh` passed.

### 2026-12-21 (Work item 2)

- Work item: 2 (AC-4, AC-11)
- Implemented by: Claude Code / unspecified
- Preflight: clean; `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: generated `docs/INSTALL.md` and `docs/UPGRADE.md` from the base `README.md` text (lines 9-46, 61-64, and 77-79 into the install reference; lines 50-59 into the upgrade reference), replaced the product name in prose, kept identifiers, and used `<version>` in the upgrade examples. Each file got a title, a short introduction with links, and the install reference a pointer to `UPGRADE.md` after the sentence that mentions "the upgrade command below".
- Deviations: none.
- Check results: `sh scripts/check.sh` passed.

### 2026-12-21 (Work item 3)

- Work item: 3 (AC-2, AC-3, AC-9, AC-11)
- Implemented by: Claude Code / unspecified
- Preflight: clean; `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: rewrote `README.md` as a 99-line landing page with the eight planned sections, the clone command at `v0.4.3`, the upgrade example at `0.4.3`, and one sentence naming `rpi-kit` as the earlier name.
- Deviations: none. The links to `CONTRIBUTING.md`, `SECURITY.md`, and `CODE_OF_CONDUCT.md` resolve only after work items 4 to 6, as the plan's dependency note says.
- Check results: `sh scripts/check.sh` passed.

### 2026-12-21 (Work item 4)

- Work item: 4 (AC-5, AC-9, AC-11)
- Implemented by: Claude Code / unspecified
- Preflight: clean; `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: added `CONTRIBUTING.md` covering issues for bugs and questions, issue before pull request, the RPI workflow with a human-approved plan, the four check commands, the pointer to `docs/DEVELOPMENT.md`, and the MIT license for contributions.
- Deviations: none.
- Check results: `sh scripts/check.sh` passed.

### 2026-12-21 (Work item 5)

- Work item: 5 (AC-6, AC-9, AC-11)
- Implemented by: Claude Code / unspecified
- Preflight: clean; `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: added `SECURITY.md`: the latest release is the supported version, reports go through the private "Report a vulnerability" form on the Security tab, never public issues, and what the reporter can expect.
- Deviations: none.
- Check results: `sh scripts/check.sh` passed.

### 2026-12-21 (Work item 6)

- Work item: 6 (AC-7)
- Implemented by: Claude Code / unspecified
- Preflight: clean; `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: added `CODE_OF_CONDUCT.md` from the Contributor Covenant 2.1 source (`content/version/2/1/code_of_conduct.md` in `EthicalSource/contributor_covenant`, branch `release`), without its site front matter, and replaced `[INSERT CONTACT METHOD]` with `https://github.com/daniel-saezv`.
- Deviations: none. The human supplied no other contact before approval.
- Check results: `sh scripts/check.sh` passed.

### 2026-12-21 (Work item 7)

- Work item: 7 (AC-8, AC-11)
- Implemented by: Claude Code / unspecified
- Preflight: clean; `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: added the issue forms `bug_report.yml` (kit version, command or phase, expected and actual behavior, shell and OS, optional coding agent) and `feature_request.yml` (problem, proposed change, optional alternatives), and `config.yml` with blank issues enabled and a contact link to the security policy page. All three parse as YAML.
- Deviations: none.
- Check results: `sh scripts/check.sh` passed.

### 2026-12-21 (Work item 8)

- Work item: 8 (AC-9, AC-11, AC-12, AC-13)
- Implemented by: Claude Code / unspecified
- Preflight: clean; `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: in `docs/DEVELOPMENT.md`, replaced the product name in prose (identifiers unchanged), added the pointer to `CONTRIBUTING.md`, listed the new kit-only files as not exported, added the note that `.agents/rpi/LICENSE` must stay identical to the root `LICENSE`, and extended release step 2 to name the quick-start clone command.
- Deviations: none. The note says `scripts/test-install.sh` fails when the two license files differ; that assertion arrives with work item 9.
- Check results: `sh scripts/check.sh` passed.

### 2026-12-21 (Work item 9)

- Work item: 9 (AC-10, AC-12, AC-13)
- Implemented by: Claude Code / unspecified
- Preflight: clean; `TASK_REMOTE=in_sync`, `BASE_SYNC=in_sync`.
- Actions: added `.agents/rpi/LICENSE` as a copy of the root `LICENSE` and listed it in `.agents/rpi/export-paths.txt`; added the license bullet to "What gets installed" in `docs/INSTALL.md`; extended `scripts/test-install.sh` (license copies identical, fresh install contains `.agents/rpi/LICENSE`, no root `LICENSE` exported) and `scripts/test-upgrade.sh` (the upgrade cases remove the file first and assert that the upgrade adds it and creates no root `LICENSE`); bumped `.agents/rpi/VERSION` and the skill's `Pinned version:` to `0.4.3`.
- Deviations: none.
- Check results: `sh scripts/check.sh` passed; `sh scripts/test-rpi-check.sh` passed (242 cases under sh and dash); `sh scripts/test-install.sh` passed (72 cases); `sh scripts/test-upgrade.sh` passed (32 cases); `sh scripts/release-check.sh framework origin/main` passed with version 0.4.3. A manual upgrade of a target installed from the `v0.4.2` tag added `.agents/rpi/LICENSE` and left no root `LICENSE`.
