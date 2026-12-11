# Surveyor (working title) — one-page design

First game in the *There Comes a Time* universe. Genre: exploration mystery.
Canon rules: read `../../../docs/UNIVERSE.md` — everything the player experiences must
follow them.

## Player fantasy

You are a crossing surveyor: one of the few people whose job is to walk
through doors nobody understands and come back with the truth. You chart
newly opened crossings, log the place and era each one leads to, and sell
fresh intel — because in this universe, knowledge is milk, not wine.

## Core loop

1. At the hub, watch the crossing board: which doors are open, closing,
   or rumored.
2. When a door opens, go through — you can't choose when, only whether.
3. Explore the destination: a compact hand-built era diorama. Find the
   chart point, gather intel, discover what this place and time is.
4. Get back — the return crossing opens when it opens. Waiting costs
   supplies (**scarcity wait**): food, warmth, patience. You can barter
   locally with trinkets from other eras. Run dry and you lose the haul.
5. Log the intel, sell it while it's fresh, upgrade, watch the board.

## What makes it this universe

- Exploration is gated by physics, not locks: you can only go where a
  door is open. The map fills in pulses.
- Every trip is a supply budget: push deeper for one more discovery, or
  turn back while the door is still open?
- Multi-era mystery: two crossings can lead to the same world at
  different times. Comparing eras is how the player pieces together what
  the network is — who built it, where it ends, why humanity's first
  contact was hostile.
- Waiting is the texture of travel: stranded travelers are normal people
  in this universe, and the player becomes one regularly.

## Mystery arc (win condition)

Uncover what the crossing network IS. Revelations are earned by charting
specific combinations of crossings and comparing eras. Final answer is
canon-controlled (see UNIVERSE.md open questions) — the game's job is to
make the player want it.

## Presentation

- **Pixel HD-2D**: pixel sprites + modern lighting (bloom, dynamic
  shadows, depth of field). Target reference: Sea of Stars.
- **Camera**: tilted diorama — ground plane tilted toward the viewer,
  upright elements standing on it. Proven in crossing-runner.
- Destinations should read as era-specific hand-built dioramas: a living
  civilization's market, a dead era's ruins, an alien winter. Palette and
  props carry the era; no text labels needed to tell 1200s desert from
  deep-future ice.
- The crossing itself: a standing tear of light/purple glow — readable
  at a glance from anywhere in the scene.

## Systems sketch (scope-controlled)

- **Supplies**: food + warmth + trinkets. Consume per time unit abroad.
  Restock at hub or barter locally.
- **Openings scheduler**: seeded but unpredictable within a run. Each
  door has visible state: closed / opening soon / open / closing.
- **Charting**: reach the chart point + hold position briefly. Intel
  entries accumulate in a journal: place, era, what you saw, sketch.
- **Intel decay**: unsold intel loses value over time. Selling fresh is
  the economy's heartbeat.
- **Upgrades**: better carrying capacity, cold/heat gear (unlocks harsher
  eras), door-state forecasting (small prediction windows).
- NO combat in v1. Danger comes from environment, weather, scarcity.

## Scope for first game

- 1 hub scene, 4-6 destination scenes, 1 movement scheme, journal UI,
  supply/economy sim, mystery with 3-5 revelations.
- Success test (from UNIVERSE.md): would I play one more expedition even
  knowing nothing about the lore?
- Must be playable by agents: headless mode with autopilot + deterministic
  seeds + playtest event logging, like crossing-runner.

## Deferred / not in v1

- NPC dialogue trees, combat, multiplayer, base building, era-accurate
  languages, multiple playable characters, procedural destinations.
- Waiting as time-skip meta-pressure (Rip Van Winkle at home) — v2
  campaign layer.
