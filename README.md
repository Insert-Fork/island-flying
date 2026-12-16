# Island flying

A free, open source flight simulator made by its community. Small planes, real physics and people waiting for what you carry.

**You can fly a small plane with realistic physics and take deliveries between two islands.** The islands are made up, and the plane's numbers are compared with published data of real ones.

**[Download the latest version for Windows](https://github.com/Insert-Fork/island-flying/releases/download/latest-build/island-flying-windows.zip).** It updates every time a change is accepted. Windows may warn you that it doesn't know the app, because we don't sign our builds yet.

You can also [try it in your browser](https://insert-fork.github.io/island-flying/), with simpler graphics.

[What we're making](VISION.md) explains the goal, and the [roadmap](ROADMAP.md) says what comes first. You can also [add your own plane](game/aircraft/README.md) without writing code.

## First version

One plane and two islands, from take-off to landing. In the first version you can:

- take off, fly and land one small plane
- feel the wind on the way down
- fly between two islands
- complete one delivery

## Point your agent at it

Paste this into Codex, Claude Code, Cursor or the coding agent you use:

```
Clone https://github.com/Insert-Fork/island-flying and read AGENTS.md first. Suggest one or two open tasks from the Core milestone that nobody has taken, with a short plan, and wait for my answer. Then do the one I choose, run tools/check.sh, and help me try it before opening a pull request from my fork.
```

It will follow [AGENTS.md](AGENTS.md). You choose the task, you play the result and you answer for it.

## Work by hand

1. Install [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/).
2. Fork this repo, clone your fork and open `project.godot`.
3. Choose a task and comment on it.
4. Run `bash tools/check.sh` before you open a pull request.

## Progress

- **[Core](https://github.com/Insert-Fork/island-flying/issues?q=is%3Aissue+milestone%3ACore):** what the first version needs. We build all of it, with no vote.
- **[Community](https://github.com/Insert-Fork/island-flying/issues?q=is%3Aissue+milestone%3ACommunity+sort%3Areactions-%2B1-desc):** what comes next. Add a 👍 to the ideas you want, and the most voted ones go first.
- **Mac and Linux:** each has its own milestone, for people who want to bring the game there.
- **[Milestones](https://github.com/Insert-Fork/island-flying/milestones):** how far along we are.

## Looking for a lead

This game needs someone to decide what goes in, play it often and review what people send. If that's you, [say so here](https://github.com/Insert-Fork/.github/issues/3) and tell us what you'd build first.

Built in Godot. It's the smallest of our games, so it's a good one to start with.

Read [how to contribute](https://github.com/Insert-Fork/.github/blob/main/CONTRIBUTING.md) and the [AI policy](https://github.com/Insert-Fork/.github/blob/main/AI_POLICY.md). Code is under the [MIT license](LICENSE), and art and sound under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) unless a file says otherwise.
