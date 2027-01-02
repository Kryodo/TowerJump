# Cartoon-Arcade Hazard Playground v0.1

**Experiment branch:** \`experiment/cartoon-arcade-hazard-playground-v0.1\`  
**Test scene:** \`scenes/tests/gameplay/hazard_test_room.tscn\`  
**Runtime validation:** pending owner-side Godot 4.7.2 playtest.

## Design direction established by the first experiment

The initial Pulse Vent, Sweeper Arm and Pulse Sentry proved useful as a test of the integration path, but not as accepted hazard designs. Their generic vector-art appearance, weak connection to the platform, slow behaviour and low-impact hits did not fit TowerJump's eventual pacing.

The active set below is a new direction: purpose-built, expressive cartoon-neon threats that are attached to the gameplay world or intersect the player's climbing trajectory. Their reaction windows and movement are designed to remain relevant at higher climbing speeds. The hazards remain non-lethal prototypes; they apply physical disruption rather than introducing a health system.

## Active hazard concepts

### 01 — Snap Bloom

A living-looking energy bloom rooted into the platform's top deck. Its five broad petals flare open during a short warning and active window. The active area denies a section of the landing surface; a hit pushes the ball sideways and downward to disrupt the landing.

### 02 — Neon Lash

A flexible, layered energy tendril rooted into the platform edge. It rapidly lashes across the approach space, with its hitbox following the rendered movement. Contact applies a strong tangential and downward impulse. It is designed to challenge the player's travel path rather than sit as a slow rotating obstacle.

### 03 — Interceptor Wisp

An airborne plasma creature that predicts the player's near-future position, telegraphs a brief intercept lane, and fires a fast energy shot. The shot is still avoidable, but its speed and stronger knockback make the interaction relevant to a faster climb. This is a redesigned successor to the original shooting-sentry idea, not an accepted preservation of the old art or behaviour.

### 04 — Comet Fall

The signature high-impact threat in this set. A bright target marker appears on the platform surface before a comet rapidly descends through the marked lane. The marker has a pulsing ring, crosshair, dashed descent path and downward chevrons so the incoming danger is legible before impact.

A successful hit applies the strongest impulse in the set: a large horizontal deflection and a substantial downward velocity change, intended to interrupt an upward climb and force a recovery. The target marker is the central gameplay read; the comet's fall is deliberately short and fast rather than a slow-motion meteor animation.

## Corrected playtest environment and pacing

The test scene reuses the production \`main.tscn\` presentation and gameplay setup: the same dark navy background layer, ambient mote particle layers, WorldEnvironment/glow, camera follow and responsive framing, landing feedback/score systems, HUD, and existing respawn flow.

Only the production PlatformSpawner and CoinSpawner are replaced by a deterministic hazard course. The production main scene itself is not changed.

The course has 29 ordinary platforms spanning 7,840 world pixels, with 280px vertical gaps. The four encounters are distributed at platform indexes 6, 12, 18 and 24, with several ordinary platforms between each encounter.

The course uses the accepted production platform scene. The player ball renders above the hazards so its movement and collisions remain visible.

## Player interaction

All four hazards use Area2D detection against the player's existing collision layer. They call the ball's existing \`apply_hazard_impulse()\` entry point. The ball remains responsible for movement, speed clamping, and its short hit cooldown.

The Comet Fall uses the largest downward and horizontal impulse so a hit should materially change the player's trajectory, not merely add a small nudge. The other three hazards also use stronger impulses than the first prototypes.

## Deliberate scope limits

- No life drain, health system, direct damage, or new fail state.
- No changes to the production main scene, platform generator, platform type implementations, or accepted platform/orb/trail visuals.
- No generalized hazard manager or runtime hazard spawner.
- No imported art assets; visuals are drawn in the scripts at gameplay scale.
- The initial Pulse Vent, Sweeper Arm and Pulse Sentry scenes/scripts remain in the branch as archived first-pass experiments, but are no longer used by the active test course.
- The Comet Fall indicator and target are part of the encounter; the falling hazard does not begin without its warning phase.

## Playtest questions

1. Do the hazards visually feel attached to the platform/world and consistent with TowerJump's visual identity?
2. Can each encounter still challenge the player as movement gets faster?
3. Is the Comet Fall indicator understandable immediately, and does it provide enough warning to react?
4. Does a Comet Fall hit substantially disrupt the climb and require a meaningful recovery?
5. Do the other hazards create different decisions instead of feeling like four versions of the same obstacle?

Source files and scene references have been added to the experiment branch. This has not been compiled or visually validated in Godot by the assistant; the test scene must be opened and played in Godot 4.7.2.
