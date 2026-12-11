# There Comes a Time

Home for games in a shared universe. Start with
[docs/UNIVERSE.md](docs/UNIVERSE.md).

## Layout

- `docs/` — cross-game written material: universe bible, shared art
  direction, visual studies and mockups. Docs are code: they live in
  git, get reviewed, and are expected to stay true to what ships.
- `games/` — one directory per game (`crossing-runner/`, `surveyor/`),
  each with its own `src/` (the runnable project), `docs/` (game design)
  and README.
- `src/` — shared code and pipelines used across games (`paper-craft/`).
- `AGENTS.md`, `LICENSE.md`, this file stay at root. Everything else is
  in `docs/`, `games/`, or `src/`.
