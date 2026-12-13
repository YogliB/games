# AGENTS.md

This repo is home to games in the *There Comes a Time* universe.
Read [UNIVERSE.md](docs/UNIVERSE.md) before anything else. Each game gets
its own directory and docs when it exists — no shared code yet.

## Conventions

- **No comments in code:** Code must self-explain: named constants,
  descriptive names, small functions. If a comment feels needed, rename
  or restructure instead. Strip comments you touch, never add new ones.
- **One directory per game**, with its own README covering how to run,
  controls, rules, structure, and agent mode.
- **Assets:** original or free/open-licensed only. Procedurally generated
  visuals (code-drawn) preferred while prototyping — no external downloads.
- **Art direction:** all games follow the selected clean-line print/comic
  style in `docs/waystation-gate-clean-line.png` — thin outlines, flat
  colors, hard shadows.
- **Godot scripting:** for Godot games, default to GDScript; use C# only
  when a specific need justifies the extra toolchain.
- **Palettes/data over conditionals:** per-world look lives in tables
  (e.g. `PALETTES`), not scattered `if world ==` branches.
- **Playable by humans and agents:** every game needs a human input path
  (InputMap actions, keyboard + gamepad) and an agent path
  (`-- --agent` autopilot + `--playtest` logs at minimum).
- **Agent-visible checks:** for games with rendered output, expose a
  headless capture command (e.g. `--screenshot <path>` or engine
  equivalent) that writes a single inspectable frame on demand without
  human input and logs the written path; if true headless capture is not
  supported, document a software-rendering fallback in the game's README.
- **Verify before done:** headless run (`--headless --path <game>`) must
  start and tick without script errors; run a `--playtest` session for
  gameplay changes.
- **Persist non-obvious learnings:** when you discover something a future
  agent would otherwise have to rediscover by trial and error — commands,
  quirks, constraints — record it in the game's README; add it to
  `AGENTS.md` only if it applies to every game. Never record secrets,
  credentials, or local machine paths.
- **Keep visual studies:** (`*-worlds.html` etc.) only for the chosen
  direction; delete rejected drafts rather than letting them pile up in
  the root.

## Agent workflow

- **Work fast:** batch independent tool calls; parallelize safe
  independent work.
- **Check your work:** run the narrowest relevant verification and inspect
  the result; if a needed tool is missing, flag it.
- **Ask to verify:** after checks, ask the user to verify when the change
  affects player-facing behavior or cannot be checked automatically.
