# Crossing Runner

Arcade prototype for the *There Comes a Time* universe, Paper Worlds art
direction. Dash through openings before they close; each crossing moves you
between Rust Desert and Deep Winter.

Run from the repo root:

```sh
"$HOME/Apps/Godot.app/Contents/MacOS/Godot" --path crossing-runner
```

Controls: arrows/WASD or left stick/D-pad moves, Space / joypad A dashes,
hold R (or joypad Back) to restart.

## Rules (prototype)

- A crossing opens at a distance-scaled lifetime
  (`distance/340 + 2.5s`, clamped 4.5–10s, shrinking slightly as you score).
- Enter before it closes: +1 point, ×3 for a close call (under 2s left),
  multiplied by your current streak.
- A miss costs your streak; 3 misses ends the run.

## Agent mode

```sh
"$HOME/Apps/Godot.app/Contents/MacOS/Godot" --headless --path crossing-runner -- --agent [--playtest] [--seed=N]
```

`--playtest` prints one `PLAYTEST ...` line per second plus open/cross/close
events. Test overrides: `--spawn=x,y`, `--crossing=x,y`,
`--crossing-time=N`, `--walk-speed=N`, `--dash-speed=N`, `--cooldown=N`.

## Structure

- `main.gd` is the whole game: top-level loop/state first, then one inner
  class per drawn object (`DirectionIndicator`, `WorldBackdrop`,
  `PaperObstacle`, `Crossing`, `Player`).
- All visuals are generated in `_draw()` — no external assets, per repo
  policy (original or open-licensed assets only).
- World palettes live in `WorldBackdrop.PALETTES`; add a world by adding one
  palette row + its band shapes in `BANDS`, not per-shape conditionals.
- Tunables are CLI args (above), not constants scattered through logic.

## Visual reference

`../paper-worlds.html` is the chosen art-direction study; keep `_draw`
output aligned with it when touching visuals.
