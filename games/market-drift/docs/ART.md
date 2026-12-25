# Market Drift art notes

The race is a moving 3D interpretation of the yellow drift car concept, not a
recreation of the still. The low chase camera puts the car, amber chevrons and
striped awnings in the foreground. A peach-and-violet sunset, rock faces and
bridge supports define the cliffside beyond the road. Ink-dark trim and a
limited flat palette keep forms readable at speed.

All meshes, face colors, awnings, rail markings, sky and tire smoke are built
in GDScript in `src/scenery.gd` and `src/main.gd`. The HUD is drawn in
`src/hud.gd`. There are no imported models, textures or audio; the generated
geometry and drawing code use the repository's license. System fonts may differ
across platforms; Godot's fallback font keeps the HUD readable without them.

Unshaded vertex colors and modeled outlines work in Godot's Compatibility
renderer on desktop and WebGL 2. Weather, network play, damage and full vehicle
physics are outside this prototype.
