# How the skill for agents is written

`omarchydive-computer-use`, in `pkg/requirements/instructions.blood`, is what every agent reads before it uses the screen. Its text decides how many turns a task takes, and an agent's own turns are most of the time of a task, so it is written and measured with the care of code.

- [brief.md](brief.md) holds the facts, the aim, and the limits, and is the source of the text. When a command changes what an agent can do or how fast, the brief changes in the same pull request, and the text is written again from it. New sentences are not added to the old text: after a few of them it says things twice and still teaches the slower way.
- The writer is another strong model that sees only the brief, never the present text, because a writer keeps words it has seen. In a checkout of HolyAgent, `mise run write:clean <brief> <output>` does this: it starts `agy` with Gemini 4 Neon in an empty place where the projects and the settings are hidden. The model with the clearest writing at the time is the right one.
- Each sentence of the draft is then checked against the brief and against the commands themselves. A mistake is corrected in the brief and the text is written again.
- The new text is kept when agents do the same task with it at least as well as with the old one: right results first, then time, turns, and cost. Nothing else heavy runs on the computer meanwhile, which `holyagent-cli lease run --measure` sees to. `tests/speed.sh` measures the commands alone.
