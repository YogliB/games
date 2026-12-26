# Crossing Dash

POC web arcade game in the *There Comes a Time* universe. Pilot a starship
through a line of crossings; each gate holds only one lane open. Slip
through the open lane, chain gates for a streak, and survive as the line
speeds up. Pure arcade, with code-drawn racing-comic panels, ink outlines,
speed lines and flat colors. No assets, no build step.

## Run

Open `index.html` in a browser, or serve the folder:

```bash
python3 -m http.server --directory games/crossing-dash 8000
```

Live: https://yoglib.github.io/games/crossing-dash/

## Controls

- Touch: tap left/right half of the screen, or swipe left/right.
- Keyboard: Left/Right or A/D. Space/Enter starts or restarts.
- Dev speed key: `F` cycles game speed 1x, 2x, 4x, 8x (also the on-screen
  `SPEED` button). The current multiplier shows in the HUD when above 1x.

## Rules

Pass through the open lane of each gate. Hitting a closed lane ends the
run. Three lanes, speed ramps with score.

Passing a gate flashes it green and pops a comic burst; every five gates
earns a streak callout. A collision highlights the blocked lane red and
opens a "BONK!" panel. A new personal best is celebrated there too. The
brief collision shake respects the device's reduced-motion preference.

## Agent mode

- `?agent` — autopilot plays the game.
- `?agent&speed=8` — start at a given speed multiplier.
- `?playtest=15` — autopilot for 15 simulated seconds, logs status once
  per second to the console and exposes the result on `window.playtest`.
  `done` marks completion, `gates` counts all cleared gates, and `losses`
  counts failed runs (the autopilot automatically restarts). `score` is the
  score in the current run.

## Structure

Single `index.html` with `game.js` and `style.css`. Fixed-step simulation
(`STEP_SECONDS`) so speed multiplier runs extra steps rather than larger
ones.

Run the headless agent playtest and feedback checks with
`node --test games/crossing-dash/tests`.
For a headless capture, serve the game and run
`google-chrome --headless --disable-gpu --screenshot=shot.png --window-size=390,780 'http://localhost:8000/?agent'`.
