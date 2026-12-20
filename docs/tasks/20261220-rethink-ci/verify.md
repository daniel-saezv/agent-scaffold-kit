# Verify: Rethink CI so every check earns its place

Verifier: copilot-cli / gemini-helium. Session: separate session; shares tool and model (`copilot-cli / gemini-helium`) with the implementing entries.
Synced revision: d4ffc4038f5f13b719032f100c11deea39db0c73 (informative reference only).

Implemented by: copilot-cli / gemini-helium

| AC ID | Method | Evidence | Result |
|---|---|---|---|
| AC-1 | YAML parse (`ruby -ryaml`) and file review | Valid YAML: `name="CI"`, `on={"pull_request" => {"branches" => ["main"]}}` (no `push:`). `.github/workflows/ci.yml:1-3` marks it kit-only (not exported); `:12-14` sets `concurrency` with `cancel-in-progress: true`. | PASS |
| AC-2 | YAML parse, file review, and Actions run `50680338310` | `jobs=["release-guard", "checks"]`. `.github/workflows/ci.yml:20-21` (`Release guard`) and `:37-38` (`Checks`) have no `needs:`. Run `50680338310` ran them in parallel (`Checks` started `21:12:50Z`, `Release guard` `21:12:51Z`). | PASS |
| AC-3 | File review | `.github/workflows/ci.yml:27-35` resolves `BASE_SHA` from `github.event.pull_request.base.sha` and runs `sh scripts/release-check.sh validate` and `sh scripts/release-check.sh framework "$BASE_SHA"`. | PASS |
| AC-4 | File review | `.github/workflows/ci.yml:42-47` (`Run deduplicated checks`) runs only `sh scripts/check.sh`, `sh scripts/test-rpi-check.sh`, `sh scripts/test-install.sh`, and `sh scripts/test-upgrade.sh`. | PASS |
| AC-5 | `gh run list` and `gh run view 50680338310` | Exactly one run triggered for `d4ffc4038f5f13b719032f100c11deea39db0c73` (`50680338310`, `event: "pull_request"`, no `push` run); both `Release guard` and `Checks` completed with `conclusion: "success"`. (GitHub displays default-branch name `CI (optional, informational)` until merged to `main`.) | PASS |
| AC-6 | YAML parse and diff review | Valid YAML: `name="Publish rpi-kit release"`, `on={"push" => {"branches" => ["main"]}}`. `.github/workflows/release.yml:8-9` keeps `permissions: contents: write`; `:14` keeps the full-ref `if:` guard; `:20-25` runs the exact four deduplicated commands; `:26-35` preserves `Publish changed version if needed`. | PASS |
| AC-7 | Local command execution | All four exited 0: `sh scripts/check.sh` (`rpi-check: OK`, `release-check-test: OK` x2 including `PASS: actual workflow step skips simulated non-release push`, `OK`), `sh scripts/test-rpi-check.sh` (`242 cases passed under sh and dash (484 runs); 48 rules covered by failing and passing cases; 18 hook runs passed`), `sh scripts/test-install.sh` (`OK (72 cases)`), `sh scripts/test-upgrade.sh` (`OK (22 cases)`). | PASS |
| AC-8 | File review | `docs/DEVELOPMENT.md:28-39` and `:88` document the four deduplicated commands and the kit-only, non-exported `CI` workflow (`pull_request` on `main`, `concurrency`, parallel `Release guard` and `Checks`) with no stale command-matrix or `CI (optional, informational)` references. | PASS |
| AC-9 | File review | `docs/DEVELOPMENT.md:41-48` adds `### Host configuration (required for enforcement)` naming `Release guard` and `Checks` for ruleset `default` and **Settings → Actions → General** for agent-opened PR workflow approvals. | PASS |

Overall verdict: PASS
