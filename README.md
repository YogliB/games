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
node --test games/crossing-dash/tests/*.test.js
```

Each game's README also documents its autopilot and screenshot commands.

## Browser games

The [game catalog](https://yoglib.github.io/games/) lists the games published
on GitHub Pages. Merge a catalog change to `main` to deploy it. Pull requests
build the site without deploying it.

To publish another game, add its card and cover under `pages/`, add its Web
build (or static browser files) to `.github/scripts/build-pages.sh`, and add
the game directory to both workflow path filters in `.github/workflows/pages.yml`.
Each published game gets its own subdirectory. Other games stay unlisted.

To preview the catalog, install Godot 4.8 with its matching Web export template,
then run from the repository root (the output directory must not exist yet):

```bash
bash .github/scripts/build-pages.sh /tmp/there-comes-a-time-pages
python3 -m http.server --directory /tmp/there-comes-a-time-pages 8000
```
