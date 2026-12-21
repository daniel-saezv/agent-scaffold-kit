# Log: Upgrade the kit by asking an agent

## Entries

### 2026-12-21

- Plan round 1 defined the agent entry point, isolated preview and consent, task preservation, and checked PR delivery.
- Self-review passed for 2 work items, 7 distinct implementation files, and 7 acceptance criteria.

### 2026-12-21 Implement

Approval: “I approve docs/tasks/20261221-agent-driven-upgrade/plan.md”

- Implemented by: Codex / GPT-6
- Preflight passed. The working tree was clean, the task branch matched its remote, and the base was in sync.
- Work item 1 (AC-1 through AC-5). Added the upgrade skill with a disposable preview, explicit approval, protected task snapshots, a checked replay in a linked worktree, and pull request delivery.
- Check result for work item 1. `git diff --check` and `sh scripts/check.sh` passed.
- Work item 2 (AC-6 and AC-7). Linked the upgrade skill from the installed setup guide, install skill and public documentation. Added the maintainer fixture walkthrough and aligned the release version, install pin and README examples at 0.6.0.
- Fixture result. Replayed the official v0.5.2 release over a v0.5.1 install on a throwaway remote whose default branch was trunk. The preview contained a framework addition, template deletion and marked-block addition. The approved replay matched its tree, preserved real-task bytes and modes, and ran both target checks and the configured push hook. A subsequent push to the occupied ref was rejected. A legacy schema-1 preview changed a real task state, which the skill treats as a refusal.
- Check result for work item 2. `git diff --check`, `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh` passed.

## 2026-12-21 — Verify returned to Implement

Failing report: `0f3139e27dbef7d9f130ae70ffb7d3e85588c47e` (informative reference only).

Code route. AC-4 failed because the replay can omit a working relative hook from the original checkout and the skill does not require the versions, changed scope and check results in the pull request itself. The approved plan already covers both behaviors.

### 2026-12-21 Hook and pull request repair

- Implemented by: Codex / GPT-6
- Automatic repair cycle: 1 of 2
- Work items 1 and 2 (AC-4, AC-6). Resolve hooks from the original checkout for commit and push, document the relative-hook fixture, and require versions, changed scope and both check results in the pull request body.
- Check results. All four repository check commands passed. The fixture reproduced the original checkout’s relative ignored hooks from the upgrade worktree. Refusing hooks stopped commit and push without changing remote refs or repository configuration.
