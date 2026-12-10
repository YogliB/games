# AGENTS.md

This repo is home to games in the *There Comes a Time* universe.
Read [UNIVERSE.md](UNIVERSE.md) before anything else. Each game gets
its own directory and docs when it exists — no shared code yet.

## Conventions

- **One directory per game**, with its own README covering how to run,
  controls, rules, structure, and agent mode.
- **Assets:** original or free/open-licensed only. Procedurally generated
  visuals (code-drawn) preferred while prototyping — no external downloads.
- **Palettes/data over conditionals:** per-world look lives in tables
  (e.g. `PALETTES`), not scattered `if world ==` branches.
- **Playable by humans and agents:** every game needs a human input path
  (InputMap actions, keyboard + gamepad) and an agent path
  (`-- --agent` autopilot + `--playtest` logs at minimum).
- **Verify before done:** headless run (`--headless --path <game>`) must
  start and tick without script errors; run a `--playtest` session for
  gameplay changes.
- Keep visual studies (`*-worlds.html` etc.) only for the chosen direction;
  delete rejected drafts rather than letting them pile up in the root.
