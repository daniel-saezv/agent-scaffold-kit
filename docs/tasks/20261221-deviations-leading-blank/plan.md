# Plan: 20261221-deviations-leading-blank

## Changes

1. **`.agents/wf.sh`**:
   - Update `plan_sha()` (line 91) to buffer blank/whitespace-only lines before `^## Deviations` or EOF and only emit them when followed by a non-blank line before `^## Deviations` (or EOF). This strips trailing blank lines above `## Deviations` (and at EOF) while preserving all internal blank lines and content.
   - Update the comment on line 90 to document that trailing blank lines before `## Deviations` are ignored.
   - Bump `WF_VERSION` from `0.8.1` to `0.8.2` (line 26).
2. **`skills/install-rpi-kit/SKILL.md`**:
   - Update `Pinned version:` from `0.8.1` to `0.8.2` (line 8) to match `WF_VERSION`.
3. **`scripts/test-wf.sh`**:
   - Add tests verifying that after plan approval:
     - appending `## Deviations` immediately after the plan passes `wf check`,
     - appending one blank line then `## Deviations` passes `wf check`,
     - appending multiple blank lines then `## Deviations` passes `wf check`,
     - editing approved content above `## Deviations` still fails `wf check` with `changed after approval`.

No prompt or agent-facing instruction text is changed (only `plan_sha()` logic and version numbers).

## Acceptance criteria

- AC-1: After approving a plan, appending `\n## Deviations\n\n- reason\n` (one blank line above `## Deviations`) passes `sh .agents/wf.sh check` with exit code 0.
- AC-2: After approving a plan, appending `\n\n## Deviations\n\n- reason\n` (multiple blank lines above `## Deviations`) and appending `## Deviations\n\n- reason\n` (no blank line above) both pass `sh .agents/wf.sh check` with exit code 0.
- AC-3: Editing any non-blank text or internal blank line above `## Deviations` after approval still causes `sh .agents/wf.sh check` to fail reporting `changed after approval`.
- AC-4: `sh scripts/check.sh` passes under both `sh` and `dash`, and `sh scripts/release-check.sh framework main` passes with `WF_VERSION` and `Pinned version` both equal to `0.8.2`.

## Risks and out of scope

- Risk: An existing in-progress task approved under `0.8.1` whose `plan.md` literally ended with trailing blank line(s) at approval time would see a different `plan_sha`. Normal Markdown files ending with a single newline produce the exact same SHA-1.
- Out of scope: Changing `## Deviations` heading matching (e.g., case sensitivity or level), modifying other open tasks (`20261221-check-stale-verify`, `20261221-deviations-blank-line`), or changing any workflow guidance text.
