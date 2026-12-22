# Research: 20261222-promo-video

## Request

> Haz un vídeo promocional destacando este framework, debe durar 1 minuto, ser en ingles, tener energia y mostrar casos de uso reales, entre los distintos proveedores comerciales, te permite no depender de un proveedor o harness comercial, retomar tareas en otro momento, en otra sesión o proveedor, modo humano y modo autonomo, verificación independiente por un subagente, ejecución de agentes en paralelo sobre el mismo repositorio. Debe tener la vibe de los vídeos promocionales de openai, google o claude. No evites mostrar interfaces de los productos comerciales de hoy en día para mostrar los casos de uso reales (codex, claude desktop, github copilot, antigravity), si necesitas mostrarlos, hazlo

> No tienes por que usar la skill de hyperframes, utiliza todas las herramientas que tengas de openai para realizarlo

## Findings

- The audience is developers and teams who switch coding tools. README.md describes two installed components, the AGENTS.md instructions and .agents/wf.sh (0.9.0). Their users depend on a working shell, Git and an agent following the instructions. No tracked promo, visual identity or soundtrack was found in the repository.
- Running sh .agents/wf.sh new promo-video created a branch and printed the research guide in human mode. Running sh .agents/wf.sh status listed four open tasks across three phases including this one. None of the other three concerned a video.
- README.md and scripts/test-wf.sh (handoff and parallel tasks) show how another checkout picks up a pushed step with next. The durable record is the task folder on the branch. A chat transcript and unsaved edits do not travel. Multiple agents can work on separate task branches in the same repository. The kit reports overlap. The developer or host starts the agents.
- AGENTS.md and .agents/wf.sh distinguish default human approval from explicitly delegated self-approval. Merge permission is separate. A fresh agent tests the criteria in both modes. scripts/check.sh runs checks under sh and dash. A film requires no change to the kit, its installed dependencies or release version.
- The production environment has FFmpeg, ffprobe and local rendering and audio tools. HyperFrames is optional per the follow-up. Its initial npm lookup failed in the restricted environment. OpenAI image generation and independent verification are available. No dedicated OpenAI video generator is exposed here.
- Official visual references include [Codex workspace](https://developers.openai.com/blog/run-long-horizon-tasks-with-codex), [Claude Code in Desktop](https://code.claude.com/docs/en/desktop), [GitHub Copilot in VS Code](https://code.visualstudio.com/updates/v1_142) and [Google Antigravity projects](https://antigravity.google/docs/projects/). These document the products. They do not prove any vendor ran this particular demonstration.

## Options

- Follow a double booking bug from a failing test to a single ticket. The same seat provides a visual check across every handoff. This leaves less time for installation details.
- Follow a day in a developer's life through four tools. More room for lifestyle imagery, less time for verifiable outcomes.
- Race two branches to a release using split screen. Strong for concurrency but harder to follow the provider switch within one task.

The first approach supports one clear ending and a short parallel sequence. Use public product imagery for context and actual workflow output from a disposable demo for the proof. Keep production dependencies outside the installed framework.

## Open questions

No unresolved research question blocks a plan. The creative direction and acceptance criteria go to the requester for approval.
