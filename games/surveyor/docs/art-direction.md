# Surveyor art direction — pixel HD-2D

## Technical frame

- Engine: Godot 4.8, tilted-diorama camera (ground plane tilted toward
  viewer, upright elements stand on it)
- Native display: 1280x720, zoom ~1.3
- Sprite resolution: character 32x48px, door 64x96px, props 16-48px,
  tiles 32x32px. Import with nearest filtering, no mipmaps.
- Palette: limited, per-scene. Shared ink (#1d2433) for outlines/shadows.
  Era palettes defined per destination; hub is warm-neutral.
- Lighting: painted into sprites (light from upper-left) + engine HD-2D
  effects (bloom, soft shadows) on top.

## Visual system (target: Sea of Stars readability)

- Clean silhouettes first; detail inside the silhouette, never on the edge.
- 1-2px ink outline on characters/props; NO outline on terrain.
- Hue-shifted shading (shadows shift toward blue/purple, highlights toward
  warm) — not just darker/lighter of the same hue.
- Sparse dithering for texture transitions only; never noise-sprinkle.
- The crossing door is the visual anchor of every scene: vertical jagged
  tear of violet light, bright enough to read at thumbnail size.

## Pipeline

1. Gemini generates concept/sprite PNGs → drop in `src/surveyor/assets/raw/`
2. `normalize.py` snaps to pixel grid, quantizes to palette, extracts real
   alpha, re-slices frames → writes to `src/surveyor/assets/clean/`
3. QA: contact sheet + in-engine scene check before any asset ships.

## Provenance

Record per-asset: tool (Gemini app), prompt file used, date. Entries in
`src/surveyor/assets/manifest.json`. Steam AI disclosure: pixel sprites
are AI-generated then hand-normalized — record `source.kind: ai-generated`
with the normalization step noted.
