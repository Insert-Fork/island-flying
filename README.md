# Formula racing

Single-seaters, serious handling and circuits made by the people who drive them.

**Nothing to play yet.** The project opens, the checks run and the first tasks are waiting.

## First version

One car and one circuit, with handling that feels right. In the first version you can:

- drive one car with a keyboard, a gamepad or a wheel
- lose grip when you ask too much of the tyres
- complete laps on one circuit and see your times
- race the ghost of your best lap

## Point your agent at it

Paste this into Codex, Claude Code, Cursor or the coding agent you use:

```
Clone https://github.com/Insert-Fork/formula-racing and read AGENTS.md first. Suggest one or two open tasks from the Core milestone that nobody has taken, with a short plan, and wait for my answer. Then do the one I choose, run tools/check.sh, and help me try it before opening a pull request from my fork.
```

It will follow [AGENTS.md](AGENTS.md). You choose the task, you play the result and you answer for it.

## Work by hand

1. Install [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/).
2. Fork this repo, clone your fork and open `project.godot`.
3. Choose a task and comment on it.
4. Run `bash tools/check.sh` before you open a pull request.

## Progress

- **[Core](https://github.com/Insert-Fork/formula-racing/issues?q=is%3Aissue+milestone%3ACore):** what the first version needs. We build all of it, with no vote.
- **[Community](https://github.com/Insert-Fork/formula-racing/issues?q=is%3Aissue+milestone%3ACommunity+sort%3Areactions-%2B1-desc):** what comes next. Add a 👍 to the ideas you want, and the most voted ones go first.
- **[Milestones](https://github.com/Insert-Fork/formula-racing/milestones):** how far along we are.

## Looking for a lead

This game needs someone to decide what goes in, play it often and review what people send. If that's you, [say so here](https://github.com/Insert-Fork/.github/issues/1) and tell us what you'd build first.

Built in Godot. The car handling should work on its own, so Open city can use it.

Read [how to contribute](https://github.com/Insert-Fork/.github/blob/main/CONTRIBUTING.md) and the [AI policy](https://github.com/Insert-Fork/.github/blob/main/AI_POLICY.md). Code is under the [MIT license](LICENSE), and art and sound under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) unless a file says otherwise.
