# Market Drift

A small 3D arcade race in the *There Comes a Time* universe. Drive a yellow
coupe through a cliffside market at sunset, against five rivals over three laps.

## Run

Open `games/market-drift/src/project.godot` in Godot 4 Standard (verified on
4.8 stable), then press F6 on `main.tscn` or F5 from anywhere. From the repo root:

```sh
godot --path games/market-drift/src
```

| Action | Keyboard | Gamepad |
| --- | --- | --- |
| Start | Enter or gas | Start or right trigger |
| Gas / brake | Up / Down, or W / S | Right / left trigger |
| Steer | Left / Right, or A / D | Left stick or D-pad |
| Drift | Space | X or B |
| Retry | R | Start or gas after the finish |

On a phone, the game fills the available browser area in portrait and landscape.
Hold GAS and use the separate steering, BRAKE and DRIFT buttons. Slide between
the arrows without lifting your steering thumb.
The car loosely follows the road; steer to hold a line, and slow down if you're
about to hit a rail. Hold drift while steering, then release after the gauge
reaches about 37% to boost. Rails slow you down and cancel the boost. The rivals
run their own lines and don't physically collide with you in this prototype.

## Run in a browser
Live: https://yoglib.github.io/games/market-drift/

Install the export templates that match your Godot version. The `Web` preset
uses the Compatibility renderer without threads, so it can run from a plain
HTTP server with WebGL 2. Export outside `src/` to avoid importing build files:

```sh
mkdir -p /tmp/market-drift-web
godot --headless --path games/market-drift/src --export-release Web /tmp/market-drift-web/index.html
python3 -m http.server --directory /tmp/market-drift-web 8000
```

Open `http://localhost:8000/`. Add `?agent` to watch the autopilot drive.
The touch layout uses CSS-pixel-sized targets and limits 3D rendering resolution
on high-density phone screens without reducing the HUD resolution.

To check the mobile viewport and hold, slide, multi-touch, brake and cancellation
behavior in Chromium, run this against a running Web build:

```sh
python -m pip install playwright Pillow
python -m playwright install chromium
python games/market-drift/tests/mobile_web.py http://localhost:8000/
```

## Agent and verification

```sh
godot --headless --path games/market-drift/src --quit-after 120
godot --headless --path games/market-drift/src -- --playtest
godot --path games/market-drift/src -- --agent
```

The playtest runs a full simulated race and exits nonzero if it doesn't see a
finish, lap progression, a position change and a charged drift boost. It prints
JSON race stats. For one screenshot without interaction, use rendered mode (the
headless renderer doesn't produce pixels):

```sh
godot --path games/market-drift/src -- --screenshot /tmp/market-drift.png --at 2.8
```

On Linux without a display, add `xvfb-run -a` before the Godot command and
`--audio-driver Dummy --fixed-fps 15` before `--`. Fixed FPS speeds up software
capture; the shot still represents the requested simulation time.

## Structure

- `src/circuit.gd`: closed spline, arcade handling, lap timing, position and rival lines.
- `src/scenery.gd`: generated road, town, canyon, low-poly cars, silhouettes and sunset.
- `src/main.gd` and `src/main.tscn`: game loop, input, chase camera and drift smoke.
- `src/hud.gd`: drawn comic panels, HUD and touch controls.
- [Art notes](docs/ART.md): palette and asset provenance.
