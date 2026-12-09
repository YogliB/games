# Troubleshooting

Real failure modes hit during development. Format: symptom → cause → fix.

## Commands at launch do nothing / cancel each other

Stdin queues until the first update runs, then drains in one batch — `up` +
`stop` sent back-to-back cancel out. **Fix:** wait 1–2s after launch, pace
commands 50–100ms apart (`USAGE.md` → Timing rules).

## Windowed game freezes when unfocused/occluded (macOS)

Bevy 0.20 runs `app.update()` once per OS `RedrawRequested`; occluded windows
get few redraws → stalled updates. This also broke `AppExit` polling.
**Fix (already in):** `WinitSettings::continuous()` + WakeUp thread via
`EventLoopProxy`. For guaranteed operation use `--headless` — timer-driven,
no window events.

## `quit` doesn't exit

`AppExit` messages were buffered but the winit runner never polled
`should_exit` while idle. **Fix (already in):** `std::process::exit(0)` on
`quit`/`Esc`. If you reintroduce `AppExit`, verify real exit — buffering
a message proves nothing.

## Coins skipped on slow machines

Large frame `dt` can jump the 60px collect window (tunneling). **Fix
(already in):** movement capped at 30px/frame, below the collect radius.
Revisit if `SPEED` or coin size changes.

## First `cargo build` takes minutes

~570 crates from scratch — normal. Use `cargo check` while iterating.

## Release binary ~128MB

Symbol table + full renderer stack. Slim it in `Cargo.toml`:

```toml
[profile.release]
strip = "symbols"
lto = "fat"
codegen-units = 1
panic = "abort"
```

→ ~20–40MB. Trimming bevy features shrinks further but limits rendering.

## `.app` bundle / Gatekeeper

No bundle exists — plain binary. Unsigned → "unidentified developer" on
other machines. **Fix:** terminal run, or hand-roll `*.app/Contents/` +
`codesign -s -`. Notarization needs a paid Apple account.

## Headless on a display-less machine

`--headless` = `MinimalPlugins`, no winit/GPU/window. Works over SSH, CI,
containers. Only needs stdin for commands; stdout carries `coins: N/5`.
