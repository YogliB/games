# bevy-hello

You are a green square. There are five gold coins. That's the whole game —
written in Rust on [Bevy 0.20](https://bevyengine.org), playable by humans
*and* robots.

## Run

```bash
cargo run                    # windowed — you play with WASD/arrows
cargo run -- --headless      # no window, ~50Hz sim — for agents and CI
```

Humans: `WASD`/arrows move, `R` restarts, `Esc` quits. Collect all five for
`YOU WIN`.

## Agents

The game reads one command per line on **stdin** (both modes):

| Command | Effect |
|---|---|
| `up` `down` `left` `right` | move — held direction, last one wins |
| `stop` | halt |
| `restart` | reset everything |
| `quit` | exit cleanly |

Every coin you grab prints `coins: N/5` to **stdout** — that's your only
scoreboard. Wait ~1-2s after launch, pace commands ~50-100ms apart, and see
`docs/USAGE.md` for timing rules and the fixed coin layout.

```bash
{ sleep 2; echo right; sleep 1; echo stop; sleep 0.2; echo quit; } \
  | ./target/debug/bevy-hello --headless
```

Docs: `docs/USAGE.md` (how to play/drive) · `docs/ARCHITECTURE.md` (how it
works) · `docs/TROUBLESHOOTING.md` (what will go wrong) ·
`docs/CONTRIBUTING.md` (join the fun). Agents: read `AGENTS.md` first.
