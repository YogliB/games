# Contributing

Welcome. The bar is low and the game is small — keep it that way.

## Setup

```bash
cargo build
cargo run                    # play it
cargo run -- --headless      # scripted runs, no window
```

Stable Rust + Bevy 0.20. No services, assets, or network.

## Code rules

- Everything lives in `src/main.rs`. Split a file only when a system earns
  a module.
- No comments — rename or restructure until the code explains itself.
- `cargo fmt` and `cargo clippy` clean before every commit.
- Bevy idioms over ad-hoc state: systems, resources, queries.

## Testing

No test suite — verification is scripted headless runs:

```bash
{ sleep 2; echo right; sleep 0.5; echo quit; } | ./target/debug/bevy-hello --headless
```

Expect `coins: N/5` lines and a clean exit. Timing bites — read
`TROUBLESHOOTING.md` first.

## Docs — enforced, not optional

Commits touching `src/` or `Cargo.toml`/`Cargo.lock` must update the docs in
the same commit; the `commit-msg` hook blocks otherwise:

- `docs/ARCHITECTURE.md` — structure, systems, threads
- `docs/USAGE.md` — protocol, controls, world, timing
- `docs/TROUBLESHOOTING.md` — bug fixes, new failure modes

Truly no doc impact? `[no-doc]` in the commit title bypasses — explain in
the body.

Style: agent-facing docs terse, human-facing docs friendly, and never write
down what the code already says.

## Commits

Short imperative subject (`feat:`, `fix:`, `docs:`). Docs ride in the same
commit as the change they describe.
