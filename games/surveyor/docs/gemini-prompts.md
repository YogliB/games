# Gemini prompts — copy-paste ready

Paste each block into the Gemini app. Save the result as PNG into
`games/surveyor/src/assets/raw/` with the filename given. Generate in
order — asset 01 is the visual target everything else derives from.

## 01 — hub concept frame (THE visual target — generate this first)

Save as: `raw/01-hub-concept.png`

```
A pixel art game scene in HD-2D style like Sea of Stars: a small desert
waystation at dusk, viewed at a slight tilted top-down angle. A lone
surveyor in a navy coat and red scarf stands near a tall vertical tear of
violet light floating just above the ground — a jagged rip in reality
glowing from within. Wooden crates, a brass lantern post, a large notice
board. Warm terracotta ground, long soft shadows from upper-left light,
cinematic bloom on the door glow. Limited color palette, clean pixel
clusters, no text, no UI. Muted warm palette with one saturated violet
accent.
```

## 02 — surveyor character sprite

Save as: `raw/02-surveyor.png`

```
A single pixel art character sprite for a game, 32x48 pixels, shown alone
on a plain solid magenta background: a traveler in a long navy-blue coat,
red scarf trailing, cream-colored face, simple dot eyes, facing slightly
right and toward the viewer, idle standing pose. Style: Sea of Stars /
HD-2D, clean silhouette, 1-2px dark outline, hue-shifted shading, no
anti-aliasing, crisp square pixels. No text, no scenery, no other objects.
```

## 03 — crossing door sprite

Save as: `raw/03-crossing-door.png`

```
A single pixel art game object sprite, 64x96 pixels, alone on a plain
solid magenta background: a tall vertical jagged tear in reality, like a
rip in paper glowing from within — violet and purple light, bright core,
darker crackled edges, small light particles around it. Style: Sea of
Stars / HD-2D pixel art, crisp square pixels, no anti-aliasing, no text,
no scenery, no characters.
```

## 04 — desert props sheet (crates, lantern, signpost)

Save as: `raw/04-props.png`

```
Pixel art game props on a plain solid magenta background, arranged in a
neat row with clear space between them: a wooden crate, a brass lantern
on a short post, a weathered wooden signpost, a small canvas bedroll,
a clay jug. Style: Sea of Stars / HD-2D, warm desert palette, hue-shifted
shading, light from upper-left, crisp square pixels, no anti-aliasing,
no text, no characters.
```

## Rules for generating

- If output is blurry or anti-aliased, reply "redo with crisp square
  pixels, no anti-aliasing" — don't accept blurry.
- If the background isn't solid flat magenta, reply "plain solid magenta
  background #FF00FF" — we need it for automatic alpha extraction.
- Don't accept text, watermarks, or scene framing in sprite outputs.
- Save whatever you get even if imperfect — the normalizer and I judge
  against the brief, and rejected outputs teach us what to reprompt.
