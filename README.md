# There Comes a Time

Home for games in a shared universe. Start with
[docs/UNIVERSE.md](docs/UNIVERSE.md).

## Layout

- `docs/` — cross-game written material: the universe bible, its
  non-canon design space, and the selected concept art. Docs are code:
  they live in git, get reviewed, and are expected to stay true to what
  ships.
- `games/` — one directory per game, each with its own `src/` (the
  runnable project), `docs/` (game design) and README.
- `AGENTS.md`, `LICENSE.md`, this file stay at root. Everything else is
  in `docs/` or `games/`.

## Agent checks

From the repository root, with Godot 4.8 and Node.js installed:

```bash
godot --headless --path games/brick-breaker --fixed-fps 60 -- --playtest 15
godot --headless --path games/the-other-side --import
godot --headless --path games/the-other-side --fixed-fps 60 -- --playtest 245
godot --headless --path games/the-other-side --script res://tests/battle_test.gd
node --test games/crossing-dash/tests
```

Each game's README also documents its autopilot and screenshot commands.
