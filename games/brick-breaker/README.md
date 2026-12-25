# Brick Breaker

Arcade brick breaker in the *There Comes a Time* universe. Pure arcade —
no lore. Clean-line print/comic look per `docs/UNIVERSE.md`: dusk-navy
field, paper keylines, flat fills sampled from
`docs/waystation-gate-clean-line.png`, hard offset shadows, all drawn in
code (no assets).

## Run

Requires Godot 4.8 as `godot` in `PATH`. From the repository root:

```bash
# Play (opens a window)
godot --path games/brick-breaker

# Headless check - must start and tick with no script errors
godot --headless --path games/brick-breaker -- --playtest 15

# Autopilot - watch the agent play
godot --path games/brick-breaker -- --agent

# Timed playtest - implies --agent, prints status once per second, exits
godot --headless --path games/brick-breaker -- --playtest 60

# Screenshot - writes one frame as PNG, then quits (needs a real display,
# does NOT work with --headless). With --agent it captures gameplay;
# without, the title screen.
godot --path games/brick-breaker -- --screenshot /tmp/shot.png
```

All game arguments go after `--` (Godot's own args stay before it).

On Linux without a display GL context, use software rendering:

```bash
xvfb-run -a env LIBGL_ALWAYS_SOFTWARE=1 godot --audio-driver Dummy --rendering-method gl_compatibility --path games/brick-breaker -- --agent --screenshot /tmp/brick.png
```

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move paddle | `A`/`D` or `←`/`→` | Left stick or D-pad |
| Serve / launch | `Space` or `Enter` | A button |
| Restart (end screens) | `R` | Start button |
| Paddle position | Mouse (takes over for ~1.5s after last move) | - |

## Rules

- 3 lives, 3 levels. Ball is lost when it drops below the paddle.
- Bricks have 1-3 hit points by tier: coral (100 pts), amber (200),
  violet (300). Damaged bricks darken and show a crack.
- Clearing all bricks advances the level; clearing level 3 wins.
- `R` on GAME OVER / YOU WIN restarts the run.

## Agent mode

`--agent` enables an autopilot: it serves after a short delay, picks a
random brick to aim at, and moves the paddle to the predicted intercept
(ball trajectory simulated with wall bounces, bricks ignored). It
auto-restarts after game over / win. `--playtest <seconds>` implies
`--agent`, logs `[playtest]` status lines (phase, score, lives, bricks,
ball position/velocity) once per second, and quits at the limit.
`--screenshot <path>` captures one inspectable frame on demand and logs
the written path; it refuses headless mode (no renderer) with exit 1.

## Structure

- `project.godot`, `main.tscn` - minimal Godot project; the whole game is
  code-built, no scene files beyond the root node.
- `scripts/main.gd` - game state machine (TITLE/SERVE/PLAY/CLEAR/OVER/WIN),
  level layouts as string data, HUD, input map setup, CLI args
  (`--agent`, `--playtest`, `--screenshot`), agent autopilot, playtest log.
- `scripts/paddle.gd` - paddle movement (keys/stick, mouse target, agent
  target) and drawing.
- `scripts/ball.gd` - ball physics: fixed-substep movement, wall/paddle/
  brick collision, stuck-ball watchdog (`STUCK_SECONDS`,
  `LOW_HORIZONTAL_SECONDS` - vertical shaft loops otherwise never end).
- `scripts/brick.gd` - brick state (hp, points, alive) and drawing.
- `scripts/palette.gd` - shared color tokens (`NIGHT`, `FIELD`, `INK`,
  `PAPER`, `PERI`, `TEAL`, `VIOLET`, `PADDLE`) and the `BRICK_TIERS`
  table, sampled from the reference art; violet is the universe's
  signature color and sits on the hardest tier. All scripts reference
  each other via
  `preload()` consts, not `class_name`, so `godot --headless --path`
  works on a fresh clone with no `.godot/` import cache.

## Quirks learned

- `_draw` coordinates are LOCAL to the node (origin = `position`), not
  world space. Drawing at world coords puts sprites off-screen.
- Ball-vs-brick uses manual substepped circle-vs-AABB, not physics bodies -
  deterministic and identical headless/windowed.
- Destroyed brick columns leave ball-width shafts; the ball can loop
  vertically forever, and paddle returns can lock into periodic orbits.
  Two watchdogs nudge it: no brick hit for `STUCK_SECONDS` (sawtooth
  `seconds_since_brick`, reset by nudges) or `|vx| < 30` for
  `LOW_HORIZONTAL_SECONDS`; paddle bounces force an escape angle while
  `seconds_stuck` (monotonic, reset only by brick hits/launch) exceeds
  `STUCK_SECONDS`. The monotonic counter matters: a sawtooth reset by
  nudges can phase-lock so the escape condition is never true at paddle
  contact time - observed as a 160s frozen orbit.
