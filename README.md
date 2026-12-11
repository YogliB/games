# There Comes a Time

Home for games in a shared universe. Start with
[docs/UNIVERSE.md](docs/UNIVERSE.md).

## Layout

- `docs/` — cross-game written material: universe bible, shared art
  direction, visual studies and mockups. Docs are code: they live in
  git, get reviewed, and are expected to stay true to what ships.
- `src/` — everything runnable. Each game is a directory
  (`crossing-runner/`, `surveyor/`) with its own `docs/` for
  game-specific design and a README. Shared pipelines like
  `paper-craft/` live alongside.
- `AGENTS.md`, `LICENSE.md`, this file stay at root. Everything else is
  in `docs/`, a game's `docs/`, or `src/`.
