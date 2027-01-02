# Cartoon-Arcade Hazard Playground v0.1

**Experiment branch:** `experiment/cartoon-arcade-hazard-playground-v0.1`  
**Test scene:** `scenes/tests/gameplay/hazard_test_room.tscn`  
**Runtime validation:** pending owner-side Godot 4.7.2 playtest.

## Design direction established by the first experiment

The initial Pulse Vent, Sweeper Arm and Pulse Sentry proved useful as a test of the integration path, but not as accepted hazard designs. Their generic vector-art appearance, weak connection to the platform, slow behaviour and low-impact hits did not fit TowerJump's eventual pacing.

The active set below is a direction for continued exploration: purpose-built, expressive cartoon-neon threats that attach to the gameplay world or intersect the player's climbing trajectory. Their reaction windows and movement must remain relevant at higher climbing speeds. These remain non-lethal prototypes; they apply physical disruption rather than introducing a health system.

## Active hazard concepts

### 01 — Snap Bloom

A living-looking energy bloom rooted into the platform's top deck. Its five broad petals flare open during a short warning and active window. The active area denies a section of the landing surface; a hit pushes the ball sideways and downward to disrupt the landing.

### Neon Lash — archived prototype

The first tendril implementation did not fit TowerJump's concept well enough and is no longer in the active course. Its source is retained only as an experiment; the idea would need a more fitting redesign before reuse.

### 02 — Interceptor Wisp

An airborne plasma creature that predicts the player's near-future position, telegraphs a brief intercept lane, and fires a fast energy shot. The shot is still avoidable, but its speed and stronger knockback make the interaction relevant to a faster climb. This is a redesigned successor to the original shooting-sentry idea, not an accepted preservation of the old art or behaviour.

### 03 — Comet Fall (global redesign pending)

The signature high-impact concept. The current prototype still uses a local target marker and world-space fall, but this is only a placeholder. The intended redesign is a viewport-level environmental event: the comet enters from outside the visible camera bounds, targets a moving platform or route section, uses a clear platform-linked warning, and creates a dimensional impact with a meaningful route consequence.

The current prototype applies the strongest impulse in the set, but the complete impact presentation and gameplay consequence have not yet been implemented. The final event should make the player change route before impact and should visibly disturb the surrounding gameplay space.

## Corrected playtest environment and pacing

The test scene reuses the production `main.tscn` presentation and gameplay setup: the same dark navy background layer, ambient mote particle layers, WorldEnvironment/glow, camera follow and responsive framing, landing feedback/score systems, HUD, and existing respawn flow.

Only the production PlatformSpawner and CoinSpawner are replaced by a deterministic hazard course. The production main scene itself is not changed.

The course has 29 platforms spanning 7,840 world pixels, with 280px vertical gaps. One platform is configured as MOVING to exercise root-motion attachment. The framework test mounts Snap Bloom to the moving platform at index 6, then uses world-level ownership for the Interceptor Wisp at index 18 and Comet Fall at index 24. Neon Lash remains available as an archived prototype but is no longer placed in the active course.

The course uses the accepted production platform scene. The player ball renders above the hazards so its movement and collisions remain visible.

## Shared hazard framework

The experiment now has a reusable foundation for platform-mounted hazards and world-level threats.

### Shared hazard contract

`scripts/hazards/hazard_base.gd` is the common lifecycle and interaction base. Concrete hazards inherit it and share:
- A stable hazard identifier and scope (platform, airborne or global).
- Platform compatibility through optional `allowed_platform_types`.
- Mount/unmount callbacks with the owning platform and its `spawn_generation`.
- Activation/deactivation and recycle cleanup.
- One shared `apply_impulse()` helper that reports successful hits through `hazard_triggered`.

### Platform mounting

Every production platform scene now has a `HazardMount` beneath `VisualMotion`. Available anchors are `DECK_CENTER`, `DECK_LEFT`, `DECK_RIGHT`, `FRONT_EDGE`, `UNDERSIDE`, `LEFT_SIDE` and `RIGHT_SIDE`.

Use the platform API `mount_hazard(PackedScene, anchor, local_offset)` with a named value such as `PlatformScript.HazardAnchor.DECK_LEFT`. The mount positions its sockets from the platform's current width and height, checks the hazard's compatibility, and attaches the instance beneath the visual transform. This makes it inherit normal idle drift, moving-platform travel and landing response without transforming the StaticBody2D or its CollisionShape2D.

The platform clears mounted hazards in `spawn_as()` before a pooled instance is reused. Breakable platforms deactivate mounted hazard processing and Area2D monitoring when their break sequence begins. This prevents stale hazards or collision areas from surviving platform state changes.

### World-level ownership

`HazardDirector` owns airborne hazards and global events. It provides spawn, despawn, clear-all and active-list operations. World-level hazards use the same base contract but are not attached to an individual platform; their projectiles can be siblings under the director.

The test course now mounts Snap Bloom to a moving platform to verify the attachment path, and spawns the Interceptor Wisp and Comet Fall through the director. Comet Fall is only classified as global-scope in this framework pass; its actual viewport-wide event behaviour and impact presentation remain a separate redesign.

## Player interaction

Concrete hazards use the shared `apply_impulse()` helper on the hazard base, which forwards to the ball's existing `apply_hazard_impulse()` entry point and emits a hit signal only when the ball accepts the impulse. The ball remains responsible for movement, speed clamping, and its short hit cooldown.

The Comet Fall keeps its stronger prototype impulse for now. Its full global impact event has not yet been redesigned.

## Deliberate scope limits

- No life drain, health system, direct damage, or new fail state.
- No changes to the production main scene, platform generator, platform type implementations, or accepted platform/orb/trail visuals.
- No automated hazard scheduling, difficulty director or global-event timing system yet; HazardDirector currently provides ownership and lifecycle only.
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
