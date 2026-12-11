# Crossing Runner

**Status: completed prototype — question answered, development stopped.**
The question was "is chasing a closing tear fun on its own?" After 10 headless
playtest agents (mean ~4/10 across all lenses) and human play, the answer is
no: one objective, one verb, distance-compensated timers — there is no
decision in the loop. The chase should be a mechanic inside a larger game,
not the whole game. Kept as reference infrastructure, not a product.

Arcade prototype for the *There Comes a Time* universe, Paper Worlds art
direction. Dash through openings before they close; each crossing moves you
between Rust Desert and Deep Winter.

Run from the repo root:

```sh
"$HOME/Apps/Godot.app/Contents/MacOS/Godot" --path games/crossing-runner/src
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
"$HOME/Apps/Godot.app/Contents/MacOS/Godot" --headless --path games/crossing-runner/src -- --agent [--playtest] [--seed=N]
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

`../../docs/paper-worlds.html` is the chosen art-direction study; keep `_draw`
output aligned with it when touching visuals.

## What to harvest for the next game

- `-- --agent` autopilot + `--playtest` logging: headless agent playtests
  found real design failures no code review caught.
- `--shot=N --shot-out=path` frame capture: rendered real PNGs so critics
  could judge pixels instead of inferring visuals from draw code.
- Tilted-diorama projection (`screen_y = world_y * TILT`, upright elements
  drawn at their projected ground point) with y-sort depth.
- Camera rig: unparented follow, deadzone, crossing look-ahead,
  board-edge clamping, trauma shake, hit-stop (`_hit_stop`).
- Generated-audio cue helper (`_make_tone`) as a placeholder-audio pattern.

## What failed (do not repeat)

- Core loop with one objective and one verb: no decisions, boring within
  minutes. Distance-compensated timers removed even time pressure.
- Pure code-drawn flat polygons as final art: critics consistently scored
  the look ~4/10 — no texture, no paper physicality, hard ceiling. Next
  game uses crafted/generated textured assets instead.
- Static visual mockups mislead: critics anchored on a fixed trapezoid
  composition no scrolling camera can hold. Judge art in motion, in engine.
