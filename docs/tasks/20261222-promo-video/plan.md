# Plan: 20261222-promo-video

## Changes

Produce **Keep the task** as a 60-second English launch film for agent-scaffold-kit. Use a single concert seat, A12, to connect the opening bug to the final test. Cut kinetic type, close-ups of the ticket, public product imagery and real terminal excerpts to original electronic music and tactile effects. The English copy carries the story without narration.

| Time | Picture and English copy direction |
| --- | --- |
| 00–05 | A double click prints two tickets for A12. “Two clicks. Two tickets. One seat.” |
| 05–13 | Codex, evening. Reproduce the duplicate booking. Introduce agent-scaffold-kit and the task branch. |
| 13–23 | Push the completed step. Morning, fresh session in Claude Desktop. Follow the same branch and run `sh .agents/wf.sh next`. “Switch providers. Keep your progress.” The workflow lives in Git, independent of any one commercial harness. |
| 23–33 | Show the human approval stop on the fix. On a second task, show an explicit grant of autonomous mode. “You decide who approves the plan.” |
| 33–43 | GitHub Copilot and Google Antigravity. Agents work on the booking fix and ticket delivery in separate branches of the same repository. Show both tasks in workflow status. |
| 43–54 | “A fresh subagent runs the test.” Replay the double click. One ticket emerges for A12. Show the observed result and independent verification. |
| 54–60 | “Change tools. Keep the task.” Land on agent-scaffold-kit and github.com/daniel-saezv/agent-scaffold-kit. |

Use OpenAI tools for creative assets where useful, product research and the fresh verification agent. Use local compositing and FFmpeg for exact timing and sound. Run the demonstration in an isolated Git sandbox. Identify it as a demo, with official interface excerpts or product names for orientation. Never fabricate vendor UI or imply that stock imagery records a live session.

Deliver `agent-scaffold-kit.mp4` in the local visualization workspace and link it directly in chat. Commit a compact companion `docs/promo/README.md` containing the English cue sheet, sources, demo reproduction steps and final media identification including the SHA-256 checksum. Record the local file location in the verification handoff through that document using a home-relative path. Keep intermediates and binary media out of the kit's Git history.

## Acceptance criteria

- AC-1: Running ffprobe on the delivered MP4 reports 60.000 seconds, 1,800 frames at 30 fps, 1920×1080 H.264 video and stereo AAC audio. FFmpeg decodes both streams without errors and the file checksum matches the companion.
- AC-2: Playing the film or sampling frames through the first 23 seconds shows A12 duplicated, Codex, the kit name, a pushed task branch, a later Claude Desktop session and the same task continuing via Git, with explicit provider and harness independence.
- AC-3: Reviewing 23–43 seconds shows human plan approval, autonomy granted by a person, GitHub Copilot and Google Antigravity and two concurrent tasks on different branches of one repository.
- AC-4: Reviewing 43–60 seconds shows a fresh independent subagent testing the double click, one A12 ticket and a readable kit name and correct repository URL held for at least two seconds.
- AC-5: Sampling every scene and listening to the audio reveals English copy, legible unclipped titles, rhythmic motion, music and synchronized effects. Public product visuals can be traced to the documented sources and demo outputs are distinguishable from vendor screens.
- AC-6: Following the companion's demo steps in a disposable repository reproduces the duplicate and fixed ticket counts, a resumed task and two open task branches. Running `sh scripts/check.sh` passes with the installed framework unchanged.

## Risks and out of scope

Use documented product names and actual terminal evidence wherever a clean public interface shot is unavailable. No personal accounts, private chats, implied endorsements, paid generation, automatic merging, changes to framework guidance or public video publication. The unrelated verification and plan-hashing branches do not touch these deliverables.
