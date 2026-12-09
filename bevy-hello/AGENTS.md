# AGENTS.md

Bevy 0.20 coin-collector, single file `src/main.rs`. Two modes:
`cargo run` (windowed, humans) / `cargo run -- --headless` (~50Hz sim, no
window — for agents/CI). Agents steer via stdin lines
`up|down|left|right|stop|restart|quit` (held directions, last wins); score
prints to stdout as `coins: N/5`.

## Docs map

| File | Audience | Contents |
|---|---|---|
| `README.md` | humans | quickstart, controls, protocol summary |
| `docs/USAGE.md` | both | run modes, controls, agent protocol, timing, world layout |
| `docs/ARCHITECTURE.md` | agents | systems, resources, threads, non-obvious decisions |
| `docs/TROUBLESHOOTING.md` | agents | real failure modes + fixes |
| `docs/CONTRIBUTING.md` | humans | setup, code rules, commit style |

Read `ARCHITECTURE.md` before touching `src/`. Read `TROUBLESHOOTING.md`
before debugging anything timing- or window-related — the gotchas are real.

## Docs style — always follow

- Agent-facing docs (`AGENTS.md`, `ARCHITECTURE.md`, `TROUBLESHOOTING.md`):
  short, clear, concise. Tables and bullets over prose.
- Human-facing docs (`README.md`, `USAGE.md`, `CONTRIBUTING.md`): short,
  clear, concise, readable, a little fun.
- Never document what the code already says. Docs carry what code can't:
  contracts, whys, timing rules, failure modes.
- This file is the condensed version of the docs plus agent-only rules —
  keep it a digest, not a duplicate; point to `docs/` for depth.

## Doc-update rule — enforced by `commit-msg` hook

Any commit touching `src/` or `Cargo.toml`/`Cargo.lock` must stage all three
behavior docs in the same commit:

- `docs/ARCHITECTURE.md` — systems, resources, threads, structure, deps, CLI flags
- `docs/USAGE.md` — protocol, controls, commands, world layout, timing, run instructions
- `docs/TROUBLESHOOTING.md` — bug fixes, newly discovered failure modes

Change has no doc impact? Put `[no-doc]` in the commit title to bypass and
say why in the commit body.

## Code rules

- No comments in source. `cargo fmt` + `cargo clippy` must stay clean.
- Verify with `cargo check`, then smoke test:
  `{ sleep 2; echo right; sleep 0.5; echo quit; } | ./target/debug/bevy-hello --headless`
