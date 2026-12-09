# Architecture

Bevy 0.20 game, everything in `src/main.rs`. `--headless` flag selects
`MinimalPlugins` + `ScheduleRunnerPlugin` (16ms ≈ 50Hz, no window/GPU);
default is `DefaultPlugins` + winit window 1280x720.

## Flow

```
stdin thread → mpsc channel → AgentRx(Mutex<Receiver>) ─┐
keyboard → ButtonInput<Key> ────────────────────────────┤
                                                        ▼
Startup `setup`: camera, player, 5 coins, score text, stdin thread,
                 WakeUp thread (windowed only)
Update `.chain()`: agent_commands → player_movement → collect_coins → restart_game
```

## Systems

| System | Schedule | Does |
|---|---|---|
| `setup` | Startup | spawn world + threads |
| `agent_commands` | Update | drain `AgentRx` → `AgentInput{dir,restart,quit}` |
| `player_movement` | Update | merge kb+agent dir, move, clamp ±620/±340; `quit`/`Esc` → `process::exit(0)` |
| `collect_coins` | Update | dist<30px → score++, print `coins: N/5`, update text |
| `restart_game` | Update | reset score/coins/player on flag or `R` |

Markers: `Player`, `Coin`, `Scoreboard`. Resources: `GameState{score,won}`,
`AgentInput`, `AgentRx`.

## Non-obvious decisions — don't regress

- **WakeUp thread** (windowed only): Bevy 0.20 ticks `app.update()` once per
  OS `RedrawRequested`; unfocused/occluded windows starve redraws → frozen
  game. Thread sends `WinitUserEvent::WakeUp` via `EventLoopProxy` every 16ms.
  `WinitSettings::continuous()` is also set.
- **`process::exit(0)` for quit**: `AppExit` messages never reached the winit
  runner's `should_exit` poll in this setup. Don't reintroduce without
  verifying real exit.
- **30px/frame movement cap**: below the 30px collect radius — prevents coin
  tunneling when frame `dt` spikes. Revisit if `SPEED` or coin size changes.
- **stdin→mpsc→Mutex**: stdin can't touch ECS directly; `agent_commands`
  drains once per Update.
- **Headless mode exists** because windowed mode depends on OS window events;
  agents/CI get a timer-driven sim instead.

## External surface

stdin command protocol (contract in `USAGE.md` — changes are breaking),
stdout `coins: N/5` progress lines, exit code 0. No network, no disk writes,
no deps beyond `bevy`.
