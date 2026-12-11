# There Comes a Time (working title)

Universe bible — captured 2026-12-10. Pre-production: no genre chosen,
no code yet. This doc is the source of truth for the shared universe;
individual games can stand alone.

## Premise

What if the universe isn't empty, but its civilizations almost never
overlap in time? Humanity never cracked interstellar travel at speeds
that make ordinary journeys practical. Instead, people can physically
travel to other solar systems through crossings that lead to a fixed
place in a specific era. You can go there, but you can't choose when
you arrive. Time is part of the geography, whether or not the player
ever sees a map.

The universe works less like open space and more like a train:
reachable places are stations on fixed lines, each station existing in
exactly one era. Lines can branch, but nobody lays them — crossings
appear where they appear and lead where they lead, beyond anyone's
control. The "edge of the universe" isn't a frontier in space — it's
wherever the line ends.

## World rules

- Crossings are not a way to revisit and rewrite history.
- A destination isn't available in multiple eras; conventional travel is
  too slow to offer a practical way around that constraint.
- Crossings are bi-directional — a door that brought you somewhere can
  take you back, but return is still an opening like any other:
  unpredictable, unscheduled, never guaranteed.
- Crossings can't happen anywhere — they only occur at certain fixed
  places, like stations on the lines.
- Control technology can gatekeep or open crossings at those fixed
  sites, but it can't guarantee a specific time — openings stay
  probabilistic even for the civs that control them.
- "Era" is per-world local time — every civilization keeps its own
  clock; there is no universal timeline.
- A place can be reachable at multiple eras through distinct crossings —
  unless a controlling civilization gatekeeps, restricting which eras
  or places outsiders can reach.
- The universe is sparse-to-moderate: enough civilizations and crossing
  sites for routes and partnerships to exist, but the chance of meeting
  another civilization in your own time is near absolute zero — all
  meaningful contact is cross-era, through crossings.
- People can make choices that matter to the people they meet without
  the game having to track butterfly effects across timelines.

## Shared universe

Discworld for the storytelling model, Mass Effect for the feeling of
humanity joining something bigger. Each game or story stands on its
own. They can share places, characters, or events, but none of that is
required, and they don't have to share a genre. When an element does
repeat, its core stays canon across games — the same place, event, or
rule underneath, even if each game renders it in its own graphics and
style. Humanity's first
generation of travelers is a possible backdrop, not the central plot of
the universe.

## Story seed

Before crossings become understood or routine, openings appear
unpredictably. People encounter them without knowing what they are or
how long they'll stay open.

Rule: when a crossing opens is unpredictable, but where and when it
leads is fixed. Characters get something to discover without the story
becoming a paradox puzzle.

The phenomenon is real and recurrent: openings and closings just
happen. Only a few civilizations ever managed to control it, and even
they may not know who created the technology or how it works.

Humanity's arc: the first crossing humanity encountered was hostile.
Humanity later tried and failed to develop crossing technology on its
own — and in the far future received it as a gift from another
civilization instead.

## Game ideas

- Racing across time — courses that run through crossings into
  different eras.
- RPG — played from the perspective of a member of a first-generation
  civilization, one that just got connected to the rest of the
  universe.
- Delivery across time — deliveries that pass through crossings
  between eras.
- Crossing surveyor — exploration: chart newly opened crossings,
  logging the place and era each one leads to.
- Crossing runner — arcade: openings appear unpredictably; spot them
  and dash through before they close, chasing whatever's on the other
  side.
- Waystation — light management: a hub where travelers arrive in the
  wrong era; route each one home through the fixed destinations
  available.
- Era trader — buy goods in one era, sell in another; fixed crossings
  make routes permanent, so the game is knowing which market is which.
- Stranded — survival: a crossing dropped you somewhere with no
  warning; hold out in that era until the next opening appears.

## Design rules

- Every game in this repo must be playable by humans and by agents.

## First game

**Decided 2026-12-11: exploration mystery — the crossing surveyor.**
Design doc: `games/surveyor/docs/DESIGN.md`. Camera: tilted diorama. Visuals: pixel
HD-2D. Win condition: uncover what the crossing network is. Waiting costs
supplies. Original prototype constraints (kept for any prototype):

- Small — first game, programmer's first game.
- Something the creator would actually want to play.
- Fixed-screen point-and-click is out.
- Test: would I play one more round even knowing nothing about the lore?

## Title & tone

- "There Comes a Time" is a candidate, not final. It should sound like
  an ordinary phrase about a moment in life before its literal meaning
  clicks.
- Keep the world open to interpretation.
- Don't make the title sound overtly sci-fi.

## Design space

Working exploration from design discussions — candidate
mechanics and the problems they create, not yet canon.

### Crossings timeline (clarified)

- First crossings: appear randomly, uncontrollable, but each always leads
  the same way — destination is fixed from the first opening.
- Later: control technology lets some civilizations hold openings open,
  predict them, or gate who passes.
- Crossings are the ONLY real interstellar connection. No comms, no faster
  route. The galaxy communicates in pulses: everything — messages, goods,
  armies, diseases, ideas — moves through a door that only sometimes opens.

### Problems the universe generates

#### From the core rules

- **You can't go home.** Your city still exists in space, but the crossing
  back leads to the wrong era, hasn't opened yet, or never will. Every
  journey is a permanent farewell with a small print of hope.
- **Rendezvous is near-impossible.** Nobody controls openings (early era),
  so even a fixed destination can't be a meeting point. Two people trying
  to reunite face a coordination problem with probabilistic doors.
- **Information is perishable.** A charted crossing is valuable only while
  open or about to reopen. Knowledge decays; the scout's map is milk, not
  wine.
- **Most contacts are alive-then, dead-now.** A civilization extinct for a
  millennium is busy and alive in the era your crossing reaches. First
  contact is often with someone's past — living ruins you can talk to.
- **Prophecy is impossible; precedent isn't.** You can't know another
  world's future, but you've watched your own world's version of their
  movie. "Careful, this is where the plague starts" is real, monetizable,
  deniable wisdom.
- **Crossings are boomtown → ghost town events.** An opening is a natural
  disaster and a gold rush at once. Economies oscillate on an event nobody
  schedules.
- **Some crossings are cursed.** The destination era is fixed and
  knowable — a door to a battlefield stays a door to a battlefield. The
  map of crossings is a map of fortunes and horrors.
- **Every trip gambles your timeline.** A trip that feels like weeks can
  mean decades at home — no relativity, just rare openings. Rip Van
  Winkle is the standard travel case; the stranded are legally dead.
  Children grow up, houses are sold, friends die. Return isn't Tuesday.
- **Cargo crosses unmanned.** You can throw goods, messages, weapons,
  plagues through a door without going through it. Quarantine,
  smuggling, and message-in-a-bottle economics need zero travelers.
- **The end of the line is a place.** Where lines end, there's no future
  connection. Everyone there is stuck permanently, and knows it.

#### From the control layer

- **Forced border contact.** A civ's line can pass through or near another
  civ's space-time whether they want it or not. Unplanned arrivals,
  immigration, contraband, contamination — with no mechanism to negotiate
  *when* the door opens. Arrival is uncontrollable; response is
  controllable. The civ that prepares beats the civ that owns the line.
- **Control is a knowledge war.** Control tech can gatekeep or trigger
  openings at fixed crossing sites — it shifts the odds, never the
  certainty. Whoever cracks it first gets asymmetric leverage: they can
  make a door open more often, hold it longer, or keep rivals waiting.
  You can't spy through a door that never opens for you — intelligence
  runs on guesses, defection, and reading the other's physics.
- **Border discrimination.** A controlled crossing can open for ally X,
  delay for the unaligned, close for enemy Y — even though the destination
  is fixed. Lottery-era doors are democratic; controlled doors are policy.
- **The stranded are a permanent underclass.** People dumped somewhere
  with no return path aren't visitors — they're settlers, whether they
  chose it or not. Whole civilizations are accumulated accidents.

### Partnerships and borders

A "border" here isn't a wall — it's a line someone else's crossing uses,
or a shared destination space. A partnership is literally someone agreeing
to hold the door.

Three shapes:

1. **Symmetric control** — both civs own tech, negotiate a shared
   schedule. The border is a customs union: joint checkpoints, agreed
   inspection, coordinated quarantine. Diplomacy is infrastructure.
2. **Asymmetric** — one side has control, the other doesn't. The border
   is dependence: the controller grants access and extracts tribute —
   markets, knowledge, migration rights — for it.
3. **The neutral junction** — a world or era reachable from two civs'
   lines. A free port in time. Everyone transits, nobody owns it, everyone
   wants to buy it.

Because arrivals are unpredictable, border facilities must run at fixed
coordinates 24/7: inspection, quarantine, markets positioned to catch the
flow. Border towns are where permanent residents meet random arrivals —
the natural game board for this universe.

### Gameplay candidates (ranked by decision density)

1. **Border town management / diplomacy** — unpredictable arrivals meet
   permanent residents; the border policy is who the owner lets through.
   Constant pressure, no quiet stretches; the door always threatens to
   open.
2. **Trading/scouting under perishable knowledge** — information ages,
   openings are events, timing is everything.
3. **Control-tech struggle** — asymmetric leverage, espionage-by-absence,
   whoever reads the other's physics wins.
4. **Evacuation / cursed doors** — high-stakes one-way risk decisions.
5. **Surveyor exploration** — chart crossings, log era+place, sell the
   fresh intel. Needs content depth.


## Open questions

- What does "control" mean for the few civilizations that have it —
  can they hold openings open, only predict them, or something else?
- Can lines loop, or does every branch lead somewhere new?
- Who or what created the crossing technology? (In-universe unknown;
  is it also out-of-universe undecided forever, or may a game reveal
  it?)
- What does "playable by agents" concretely require — a headless/API
  interface, a CLI, input injection?
- When an element repeats across games, what counts as its fixed core
  and what is each game free to re-skin?
- How often do openings happen, roughly? (Sparse-to-moderate density is
  decided; the actual cadence is not.)
- What does control technology concretely do — hold open, predict, or
  filter by traveler? Can a controlled crossing discriminate by identity?
- Do partnerships create shared infrastructure, or just shared schedules?
- Is there a galactic "civilization" layer, or only bilateral civ-to-civ?
