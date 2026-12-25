# The Other Side

One-battle tactical prototype in the *There Comes a Time* universe. Three
small squads invade an unknown dusk world through a controlled crossing and
try to seize a hilltop waystation before the operation deadline.

The playable vertical slice uses procedural stylized 3D: a coastal platform,
the monumental violet crossing, a mustard train dividing the field, and the
footbridge crossing it. The approved [visual direction](docs/ART.md) is the
benchmark. The reference images are design material, not assets loaded by the
game.

## Run

Requires Godot 4.8 as `godot` in `PATH`. From the repository root:

```bash
# Play fullscreen (add --windowed before --path for a window)
godot --path games/the-other-side

# Headless startup and ticking check
godot --headless --path games/the-other-side --fixed-fps 60 --quit-after 180

# Watch the autopilot fullscreen
godot --path games/the-other-side -- --agent

# Timed headless playtest; implies --agent and prints one state line per second
godot --headless --path games/the-other-side --fixed-fps 60 -- --playtest 245

# Contract tests
godot --headless --path games/the-other-side --script res://tests/battle_test.gd

# Inspectable stills; these need a real display and fail clearly under --headless
godot --path games/the-other-side -- --screenshot /tmp/other-side-start.png
godot --path games/the-other-side -- --agent --screenshot /tmp/other-side-play.png
```

On Linux, use the software-rendering fallback when no display GL context is
available:

```bash
xvfb-run -a env LIBGL_ALWAYS_SOFTWARE=1 godot --audio-driver Dummy --rendering-method gl_compatibility --path games/the-other-side -- --screenshot /tmp/side.png
```

All game arguments go after `--`.

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Select squad | Click squad/card or `1`/`2`/`3` | - |
| Cycle living squads | `Tab` | Right shoulder |
| Move tile cursor | Arrow keys | D-pad or left stick |
| Select/order at cursor | `Enter` | A |
| Cancel selection | Right click, `Esc` or `B` | B |
| Restart | `R` | Start |
| Pause/resume plans | `Space` | X |
| Order destination | Left click a tile | - |
| Replay from result card | Click REPLAY | A or Start |
| Zoom camera | Mouse wheel or `-`/`=` | Triggers |
| Rotate camera | `Q`/`E` | Right stick left/right |
| Pan camera | `W`/`A`/`S`/`D` or middle-mouse drag | - |

Selecting and issuing orders runs at normal speed. To compose orders for
several squads, pause manually with `Space`, X, or the top pause control;
orders queued while manually paused wait for manual resume. Squads without
replacement orders continue their existing routes. Orders still target tile
centers, but squads travel in straight lines across open ground, keep their
exact position when reordered in flight, and use the static visibility graph
to route around the train and clipped corners without grazing blocked tiles.
The footbridge tile at the center of the train line is passable. The cursor
can pass over impassable tiles, but orders there are rejected.

## Rules

- The first legal order starts the four-minute clock unless manually paused.
- Guards are mobile, Rangers are fragile with range three, and the Heavy is
  slow and tough. Each squad is six figures; survivor pips and health bars
  fall as the squad takes damage.
- Squads stop to fight enemies in reach, then resume their orders. Ordering a
  squad away briefly overrides engagement so retreats and repositioning work;
  ordering its current tile does not.
- High ground extends attack reach. The station terrace is the high ground
  near the upper side of the board.
- Rangers need a clear line of sight; the train cars and clipped corners block
  their shots. Melee squads are unaffected.
- The crossing closes permanently 45 seconds into the operation. If a living
  friendly squad is on or beside the gate and no living enemy contests it at
  that moment, all surviving squads are refilled once. Otherwise the reserve
  opportunity is lost; the empty arch remains.
- Capture the waystation by occupying its tile or a cardinal neighbor while
  no enemy is there. Capture pauses while contested and slowly decays while
  abandoned. Ten seconds of capture starts the hold phase.
- Hold the same foothold for 120 seconds of uncontested occupation. Losing
  the foothold resets hold progress to zero. Three telegraphed counterattacks
  arrive from different flanks as hold progress passes 5, 42, and 82 seconds.
- Win by completing the hold. Lose if all three squads are destroyed or the
  240-second deadline expires.

## Agent mode and logs

`--agent` uses only normal `order()` calls: the Heavy initially covers the
crossing for the reserve decision, Guards and Rangers advance on separate
station approaches, and the Heavy joins the foothold after the crossing
decision. `--playtest <seconds>` implies `--agent`, logs phase, operation
time, capture/hold progress, squad strengths, living enemy count, crossing
state, and reinforcement state once per second, prints a terminal outcome,
then exits on terminal state or the time limit.

`--screenshot <path>` writes one PNG after `frame_post_draw`, logs the written
path, and quits. The path must end in `.png` and contain no `..` segments;
invalid paths fail with exit 1 before any file operation. With `--agent`, it
first fast-forwards about 25 simulated seconds through the same tick and
agent-order functions, so the capture shows live gameplay rather than the
opening board.

## Structure

- `docs/BRIEF.md` - throwaway-prototype question and keep/retune/drop criteria.
- `project.godot`, `main.tscn` - standalone Godot 4.8 project, 1280x720,
  `canvas_items`, `gl_compatibility`.
- `src/battle.gd` - renderer-independent simulation: squad stats and state,
  tile mask, visibility-graph routes, combat, capture and hold objectives, gate reserves,
  flank and counterattack spawning, timeout, and the agent commander.
- `src/battlefield.gd` - 3D world construction and presentation: orthographic
  camera, sky, sun and fill light, water, terraced island columns, tracks,
  train, footbridge, gate, station, props, vegetation, picking, selection and
  cursor markers, route beads, destination flags, warnings, and squad animation.
- `src/travelers.gd` - skinned KayKit character figures with role kitbashing
  (ivory brims, packs, bedroll, scarf, side bags, stolen knight sword/shield),
  palette-swapped expedition and warden textures, formation slots, animation
  state machine (idle/walk/attack/death), casualty death clips, combat flashes.
- `assets/kaykit/` - KayKit Adventurers Character Pack 1.0 (`Knight.glb`,
  `Rogue.glb`, `Barbarian.glb`, `Rogue_Hooded.glb`) by Kay Lousberg, CC0; see
  `assets/kaykit/LICENSE.txt`. The three `traveler_*.png` / `warden_cloth.png`
  textures are palette-swapped derivatives of the pack's embedded palette
  atlases (cloth hues shifted to expedition orange and warden indigo).
- `assets/gen/` - AI-generated painterly source images commissioned for this
  game (no third-party content): `grass.png`, `sand.png`, `rock.jpg`,
  `paving.jpg`, `gravel.jpg` tileable surface textures (world-planar mapped
  with shader-side mirror tiling), `tree.png` plus its alpha-cropped derivative
  `tree_alpha.png` for camera-facing billboard trees, and `train.png`, a
  reference sheet for the procedural train rebuild (not loaded by the game).
- `src/world_labels.gd` - 2D overlay for camera-projected squad banners,
  health bars, and destination numbers.
- `src/main.gd` - programmatic InputMap, mouse/keyboard/gamepad control,
  tactical pause input, restart, CLI parsing, autopilot ticking, playtest logs,
  fast-forward, and screenshot capture.
- `src/hud.gd` - fixed paper-and-ink HUD, objective/progress, deadline,
  crossing state, clickable pause and squad cards, hints, warnings, and result card.
- `tests/battle_test.gd` - headless `SceneTree` contract tests; exits 1 when
  any check fails. Mouse clicks derive from the 3D camera projection rather
  than fixed pixels.

Scripts use local `preload()` constants rather than `class_name`, so the
project works from a fresh clone without depending on generated class cache
state. `.godot/` is ignored.

## Quirks learned

- `draw_ellipse()` in Godot 4.8 takes a center `Vector2`, separate width and
  height floats, color, then fill/line parameters; passing radii as a Vector2
  is a parse error.
- Headless script-load failures can still exit 0, so inspect logs for
  `SCRIPT ERROR`/`ERROR` in addition to the process status.
- `Node3D.look_at()` requires the node to be inside the scene tree. Use
  `look_at_from_position()` when a camera or prop transform is configured
  before insertion.
- `Camera3D.unproject_position()` also requires the camera to be inside the
  scene. `SceneTree` contract tests need `await process_frame` before relying
  on automatically ready nodes or camera projection.
- New image/audio/model files only become loadable after the import scan
  (`godot --headless --path . --import`); a `load()` before reimport fails
  with "No loader found for resource".
- KayKit character glbs embed every weapon variant visible at the hand slots;
  hide the unused meshes per role. `handslot.l/r` import as bones with
  auto-created `BoneAttachment3D` parents, so gear can attach or be stolen
  across characters sharing the rig. Bone-local axes are world-aligned at
  rest and the chibi head is ~1.1 units wide — accessories need chibi scale.
- Orthographic `Camera3D.size` is the full vertical world height. In
  `gl_compatibility`, sky ambient alone can leave shadowed faces nearly black;
  the slice uses a low-energy shadowless fill light while keeping the warm
  shadow-casting sun.
- On macOS Retina displays, `--windowed` screenshot files can use the physical
  backing-store size rather than logical 1280x720. The stretched composition is
  still the same; inspect content rather than treating the larger dimensions as
  a game-resolution bug.

## Prototype status

3D vertical slice: the train-line reshape is in place and the agent still wins.
Result: 2026-12-15 retune - player wants normal-speed selection; only manual pause holds orders for group planning.
