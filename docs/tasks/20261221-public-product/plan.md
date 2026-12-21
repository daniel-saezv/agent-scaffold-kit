# Plan: Prepare the repository as a public product

## Goal

Make the public repository read as a product (issue #27). A first-time visitor should understand from `README.md`, in a couple of minutes, why rpi-kit exists, what it gives them, how it works, and how to install it, and should find the terms of use (MIT) and the way to report problems or contribute. Delivery is on `claude/peaceful-dirac-wxmwfs`, targeting `main` through one draft pull request.

Decisions taken from the human's answers on 2026-12-21:

- The license is MIT with the line `Copyright (c) 2026 Daniel Saez Vilarrubia`.
- Community files in scope: `LICENSE`, `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, and issue templates. A pull request template is not in scope.
- The README becomes a short landing page; the detailed install and upgrade reference moves to `docs/`.
- Naming: the answer was "Agent-scaffold-kit". This plan reads it as: the repository keeps the name `agent-scaffold-kit`, the product keeps the name rpi-kit, and the README states the relation once next to the clone URL. If the answer meant that the product itself should be called agent-scaffold-kit, say so before approving, because that changes the README, the release names, and the install skill.

This task changes no framework-owned path, so it needs no version bump and produces no release.

## Overlapping work

none. Rechecked on 2026-12-21: no open pull requests, the only remote branches are `main` and this task branch, and every other task folder has `status: "verified"`.

## Work items

1. Add the MIT license text with the agreed copyright line. Files: `LICENSE`. **AC-1.**
2. Move the detailed reference out of the README without losing content. `docs/INSTALL.md` receives the current README sections "Repositories that already have an agent setup", "Install with an agent", "What gets installed", and "Git hooks and host enforcement", plus the numbered description of what the installer does. `docs/UPGRADE.md` receives the current "Upgrade" section, with `<version>` in its command examples so the release procedure keeps a single place to update. Files: `docs/INSTALL.md`, `docs/UPGRADE.md`. **AC-4.**
3. Rewrite `README.md` as a landing page of at most 120 lines with these second-level sections in this order: "Why rpi-kit", "What you get", "How it works", "Quick start", "Upgrade", "Documentation", "Getting help and contributing", "License". "Why rpi-kit" names the problem (agent work that is unreviewed, unverified, and tied to one tool's memory) and "What you get" lists the concrete benefits (a human approval gate before any implementation, independent verification with evidence per acceptance criterion, all state in plain files so any agent or person can resume, an offline checker and pre-push hook, no dependencies beyond POSIX `sh` and git, upgrades that never overwrite project files). "How it works" shows the four phases and the layout of one task folder. "Quick start" is self-sufficient: clone the kit at the current release tag from `https://github.com/daniel-saezv/agent-scaffold-kit.git` (with one sentence explaining that the repository is named `agent-scaffold-kit` and the product rpi-kit), run the installer against a target, and start the first task; it also names the agent install skill as the alternative. "Upgrade" keeps the two-line `scripts/upgrade.sh` example with the current version. Files: `README.md`. **AC-2, AC-3, AC-9.**
4. Write the contribution entry point: where to report a bug or ask a question (GitHub Issues), that a change should start with an issue before a pull request, that every change follows the RPI workflow with a human-approved plan, the four verification commands, a link to `docs/DEVELOPMENT.md` for maintainer detail, and that contributions are licensed under MIT. Files: `CONTRIBUTING.md`. **AC-5, AC-9.**
5. Write the security policy: only the latest release is supported, vulnerabilities are reported privately through GitHub's "Report a vulnerability" form on the repository's Security tab and never in a public issue, and what the reporter can expect. Files: `SECURITY.md`. **AC-6, AC-9.**
6. Add the Contributor Covenant 2.1 as the code of conduct, unmodified except for the enforcement contact, which is the maintainer's GitHub profile `https://github.com/daniel-saezv` unless the human supplies another contact before approval. Files: `CODE_OF_CONDUCT.md`. **AC-7.**
7. Add issue forms for a bug report (kit version, command or phase, expected and actual behavior, shell and OS) and a feature request (problem, proposed change), and a chooser configuration that keeps blank issues enabled and links to the security policy for vulnerabilities. Files: `.github/ISSUE_TEMPLATE/bug_report.yml`, `.github/ISSUE_TEMPLATE/feature_request.yml`, `.github/ISSUE_TEMPLATE/config.yml`. **AC-8.**
8. Update `docs/DEVELOPMENT.md`: add the new kit-only files to the list of paths that are not exported, and point to `CONTRIBUTING.md` as the entry point. The release step that names the `scripts/upgrade.sh` example in `README.md` stays as it is. Then run the four verification commands and the framework release guard. Files: `docs/DEVELOPMENT.md`. **AC-9, AC-10.**

## Acceptance criteria

- AC-1: `LICENSE` exists at the repository root, contains the standard MIT License text, and contains the line `Copyright (c) 2026 Daniel Saez Vilarrubia`.
- AC-2: `README.md` has at most 120 physical lines and contains exactly these second-level headings in this order: `## Why rpi-kit`, `## What you get`, `## How it works`, `## Quick start`, `## Upgrade`, `## Documentation`, `## Getting help and contributing`, `## License`. The "License" section names MIT and links to `LICENSE`; "Getting help and contributing" links to the repository's issues, `CONTRIBUTING.md`, `SECURITY.md`, and `CODE_OF_CONDUCT.md`; "Documentation" links to `docs/INSTALL.md`, `docs/UPGRADE.md`, `.agents/rpi/WORKFLOW.md`, and `docs/DEVELOPMENT.md`.
- AC-3: The "Quick start" commands in `README.md` work as written: the clone command uses `https://github.com/daniel-saezv/agent-scaffold-kit.git` with `--branch v<V>`, and the "Upgrade" example uses `<V>`, where `<V>` is the content of `.agents/rpi/VERSION`. Running the clone and install commands from the README against a new empty git repository exits 0, and `sh scripts/rpi-check.sh` then exits 0 in that repository.
- AC-4: `docs/INSTALL.md` and `docs/UPGRADE.md` exist, and every sentence of the sections "Install", "Upgrade", "What gets installed", and "Git hooks and host enforcement" of `README.md` at the base revision appears in one of the two files, with only these differences allowed: heading levels, relative link targets, and the version number in upgrade command examples replaced by `<version>`.
- AC-5: `CONTRIBUTING.md` exists and states each of the following: bugs and questions go to the repository's GitHub Issues; a change starts with an issue before a pull request; changes follow `.agents/rpi/WORKFLOW.md` and need a human-approved plan; the four commands `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` must pass; `docs/DEVELOPMENT.md` holds the maintainer detail; contributions are licensed under the MIT License.
- AC-6: `SECURITY.md` exists and states that the latest release is the supported version, that vulnerabilities are reported through GitHub's private "Report a vulnerability" form on the repository, and that they must not be reported in public issues.
- AC-7: `CODE_OF_CONDUCT.md` exists and equals the published Contributor Covenant version 2.1 Markdown text, except for the enforcement contact placeholder, which is replaced by the contact recorded in work item 6.
- AC-8: `.github/ISSUE_TEMPLATE/bug_report.yml` and `.github/ISSUE_TEMPLATE/feature_request.yml` parse as YAML and each has a nonblank `name`, a nonblank `description`, and a `body` list whose entries each have a `type`; every non-`markdown` entry has an `id` that is unique within its file and an `attributes.label`. `.github/ISSUE_TEMPLATE/config.yml` parses as YAML, sets `blank_issues_enabled: true`, and has a `contact_links` entry whose `url` is the repository's security policy page.
- AC-9: Every relative link in `README.md`, `CONTRIBUTING.md`, `SECURITY.md`, `docs/INSTALL.md`, `docs/UPGRADE.md`, and `docs/DEVELOPMENT.md` resolves to an existing file in the repository, and `docs/DEVELOPMENT.md` names `LICENSE`, `CONTRIBUTING.md`, `SECURITY.md`, `CODE_OF_CONDUCT.md`, `docs/INSTALL.md`, `docs/UPGRADE.md`, and `.github/ISSUE_TEMPLATE/` among the paths that are not exported.
- AC-10: Compared with the base branch, nothing changed under `.agents/`, `docs/tasks/_template/`, `scripts/`, or `skills/`; `sh scripts/release-check.sh framework origin/main` exits 0; and `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` all exit 0.

## Risks and out of scope

- Owner actions that an agent cannot perform (repository settings), needed for the result to be complete: set the repository description and topics, and enable "Private vulnerability reporting" under Settings, Security, so the path named in `SECURITY.md` works. Proposed description: "Vendor-neutral Research → Plan → Implement → Verify workflow for humans and coding agents, kept as plain files in git." Proposed topics: `ai-agents`, `coding-agents`, `agents-md`, `workflow`, `developer-tools`, `posix-shell`. Until private reporting is enabled, `SECURITY.md` points at a form that does not exist.
- The code of conduct needs an enforcement contact. The plan uses the maintainer's GitHub profile; a private channel such as an email address is the usual choice and would be the human's to provide.
- License notice in adopting repositories: the installer copies framework files without a copyright notice, while MIT asks for the notice to accompany copies. Shipping a notice with the installed files means changing `.agents/rpi/export-paths.txt` or the installer, which is a framework change with a version bump, so it is left to a separate dedicated task.
- The README quick start clones the tag of the current version; the release procedure already updates the version in the README by hand (`docs/DEVELOPMENT.md`, "Releasing", step 2), and the clone command adds a second occurrence on the same page. A check that keeps README versions equal to `VERSION` would change `scripts/`, so it is out of scope.
- The seed `.agents/rpi/seeds/README.md` copied into adopting repositories is framework-owned and is not changed.
- Out of scope: renaming the repository, a pull request template, a changelog file (GitHub Releases remain the change history), enabling Discussions, badges that depend on external services, and any change to scripts, skills, or the workflow.

## Self-review

- **Dependencies:** WI-1 has none. WI-2 creates the reference documents before WI-3 rewrites the README that links to them. WI-4 to WI-7 create the files the README links to; because WI-3 comes earlier, its links to those files are checked by AC-9 only after all files exist, at the end. WI-8 comes last because it lists the files created by WI-1 to WI-7 and runs the checks. No item depends on a later item for its own content.
- **Non-circular ACs:** all 10 ACs check file contents, link targets, parse results, or command exit codes. None depends on Verify running or on the pull request becoming ready.
- **Coverage:**
  - WI-1: MIT text and copyright line -> AC-1.
  - WI-2: both reference files exist and keep all moved content, with `<version>` in upgrade examples -> AC-4.
  - WI-3: line budget, section names and order, links in the last three sections -> AC-2; self-sufficient quick start, clone URL, current version in clone and upgrade examples -> AC-3; links resolve -> AC-9. The wording of "Why rpi-kit", "What you get", and "How it works" is editorial and is covered only by the presence and order of the sections in AC-2.
  - WI-4: each stated topic of the contributing guide -> AC-5; links resolve -> AC-9.
  - WI-5: supported version, private reporting, no public issues -> AC-6; links resolve -> AC-9.
  - WI-6: Covenant 2.1 text with the contact -> AC-7.
  - WI-7: two forms and the chooser configuration -> AC-8.
  - WI-8: non-exported list -> AC-9; framework paths untouched, release guard, four commands -> AC-10. The pointer to `CONTRIBUTING.md` is covered by the link check in AC-9.
  - Every AC from AC-1 to AC-10 is named by at least one work item.
- **Consistency:** all 45 pairs among AC-1..AC-10 were compared with one another, with the work items, and with the decisions in `## Goal`; no conflicts found. Two points were checked with care: AC-4 requires the old "Upgrade" text to survive with `<version>` while AC-3 requires the current version in the README example, and they concern different files; AC-10 forbids changes under `skills/` and `.agents/`, and no work item touches them.
- **Amendment:** not applicable (draft, never approved).
- **Size:** 8 work items, 11 distinct repository files, 10 ACs. This fits one implementation and review session.

## Amendments
