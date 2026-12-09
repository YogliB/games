# Usage

Run it, drive it, win it. Internals: `ARCHITECTURE.md`. Problems:
`TROUBLESHOOTING.md`.

## Run

```bash
cargo run                  # windowed — for humans
cargo run -- --headless    # ~50Hz sim, no window — for agents/CI
./target/release/bevy-hello --headless   # release build, same flags
```

First `cargo build` compiles ~570 crates (minutes); after that it's fast.

## For humans

You are a green square. There are five gold coins. Walk into them.

| Input | Action |
|---|---|
| `WASD` / arrows | move |
| `R` | restart the run |
| `Esc` | quit |

Score is top-left. Get all five and the scoreboard says `YOU WIN`.

## For agents

One command per stdin line, both modes. Case-insensitive, whitespace
ignored, unknown lines ignored.

| Command | Effect |
|---|---|
| `up` `down` `left` `right` | set held direction — **last one wins** |
| `stop` | halt |
| `restart` | reset coins, score, position |
| `quit` | exit immediately, code 0 |

Directions are held state, not steps: `right` moves every frame until `stop`
or another direction. Emulate a discrete move: direction → wait → `stop`.

Progress comes back on **stdout**: `coins: N/5` per collect.

### Timing rules

- Wait 1–2s after launch before sending commands — everything sent earlier
  batches into the first frame and can cancel out.
- Pace commands 50–100ms apart so each lands in its own frame.
- Speed is 320 u/s, frame-rate independent. Arena clamp: x ±620, y ±340.

### World layout (fixed)

Player start `(0,-250)`; coins at `(-400,-150)`, `(0,200)`, `(400,-100)`,
`(-200,150)`, `(300,150)`; collect radius 30px.

### Examples

```bash
{ sleep 2; echo up; sleep 1.5; echo stop; sleep 0.3; echo quit; } \
  | ./target/debug/bevy-hello --headless
```

Agent loop: launch → wait for the startup banner → send direction/stop →
read `coins: N/5` → on `5/5` send `restart` or `quit`.

**Known limitation:** score is reported, position is not. Dead-reckon from
your commands (speed and bounds are deterministic) or extend the protocol.
