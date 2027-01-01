# Foreground Art Direction Prototype v0.1

Branch: \`experiment/cartoon-arcade-foreground-art-v0.1\`

## Purpose

A dedicated, visual-only Godot drawing study for TowerJump's foreground objects. This is the first attempt to establish a coherent illustrated arcade language through geometry and layered colour planes drawn directly by Godot, rather than by continuing to tune the existing production shaders.

## Open and run

Open \`scenes/tests/gameplay/foreground_art_direction_prototype.tscn\` in Godot 4.7.2 and use **Run Current Scene (F6)**. The project's configured main scene is not changed.

## What is in the study

- **Platform:** authored cubic contours, a slightly exaggerated rounded silhouette, dark plum contour, distinct front fascia, raised deck rim, broad painted light/shadow planes and restrained cyan/peach edge accents. The same script is shown at two widths to test whether the design survives resizing.
- **Orb and trail:** the existing production \`scenes/gameplay/ball.tscn\` is instanced without editing its texture, shader, swirl, rim aura or trail implementation. Physics is paused in the preview and a static trail path is supplied only to make the existing feathered ribbon visible for inspection.
- **Coin:** a test-only embossed token built from circles, arcs and polygonal light/shadow planes. Production coin logic and resources are not changed.
- **Environment:** the preview repeats the gameplay scene's deep navy background, ambient mote emitters and WorldEnvironment glow settings. It does not add scenery, platforms-as-islands, hazards or environmental props.

## Boundaries

All new code is under \`scripts/tests/foreground_art/\` or the test-scene path. No production gameplay scene, production platform/coin/ball script, shader, asset, physics, resonance field or environment resource is modified. This is an art-direction prototype, not a production replacement.

## Evaluation points

1. Does the platform read as a tangible, slightly exaggerated illustrated arcade object rather than a geometric slab or glowing panel?
2. Do the top deck, raised rim and fascia read as deliberately designed form layers?
3. Does the gold token share the same contour and colour-plane language?
4. Does the production orb still feel distinctive beside the newly drawn objects?
5. Does the same platform language remain convincing at both widths?

The scene has been authored against the repository structure, but it has not been opened or rendered in Godot by the assistant. Check parsing and the actual on-device/editor appearance before treating this as validated.
