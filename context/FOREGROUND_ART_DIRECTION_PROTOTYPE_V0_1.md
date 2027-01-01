# Foreground Art Direction Prototype v0.2 — Playable Loop Slice

Branch: \`experiment/cartoon-arcade-foreground-art-v0.1\`

## Open and play

Open \`scenes/tests/gameplay/foreground_art_direction_prototype.tscn\` in Godot 4.7.2 and use **Run Current Scene (F6)**.

- Desktop: use Left / Right arrow keys to steer.
- Mobile: use the existing touch-zone controls.
- Land on the next platform; the layout recycles platforms above the camera.
- Press R to reset the slice.

## What changed in v0.2

The previous saucer-like silhouette has been replaced with a recognizable platform profile: broad flat horizontal deck, visible front-facing fascia, shallow top bevel and a solid, slightly rounded rectangular footprint. It is deliberately less domed and has no circular edge rails.

The scene is now playable:
- It instances the actual production \`scenes/gameplay/ball.tscn\`, retaining ball movement, the purple swirl, rim aura and existing feathered trail.
- It uses dedicated test-only \`StaticBody2D\` platforms with one-way rectangle collision shapes aligned to the drawn deck.
- Ten platforms form the initial jump route. The first gap is 275 px; subsequent gaps are 232 px, all below the production ball's approximate 400 px maximum jump height.
- Platforms recycle above the camera to create an endless loop.
- The camera follows upward only, as in the actual game.
- Test coins are collectible and respawn with recycled platform routes.
- The background, ambient motes and glow settings remain matched to the established dark navy game atmosphere.

## Boundaries

All gameplay changes are test-only. Production ball scene/script, platform system, coin system, main scene, shaders, resonance field and environment resources are not edited. This slice is intended to judge the platform artwork while actually jumping, not to replace the production platform implementation.

## Validation status

Source has been authored and committed. The assistant cannot run Godot 4.7.2 here, so editor parsing, collision behavior and the visual result remain to be checked by running the scene locally.
