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

An airborne plasma creature with a layered, dimensional shell, soft trailing membranes, orbiting motes and a bright internal energy current. It moves around and ahead of the player using a damped orbit/pursuit pattern, rather than remaining fixed in the air.

The Wisp alternates between two readable attack patterns: a predictive single Needle shot and a wider three-projectile Fan. Both attacks lock the aim during a brief telegraph, then the Wisp changes its orbit during recovery. Projectiles are owned by HazardDirector. Their swept capsule physics query follows each dart's full frame-to-frame travel, so a fast shot cannot tunnel through the player's circular collision body; non-player platforms are ignored.

### 03 — Comet Fall (global redesign pending)

A camera-aware global event, anchored to a course activation region rather than a fixed on-platform meteor. When the player reaches that region, the event selects a valid platform ahead of the player inside the current camera view. A pulsing reticle, crosshair and dashed descent lane stay linked to that platform's local position, even while the platform moves.

After the warning, the comet enters from beyond the viewport's left or right edge and curves into the marked impact point. Contact creates a layered flash, expanding shock rings, radial fragments and a short player-knockback window around the target. The event then recovers before it can select another platform.

The event is intended to make the player change route before impact and visibly disturb the surrounding gameplay space. Its current prototype impact is a short-area knockback rather than platform destruction or a new health/fail system.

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

The test course mounts Snap Bloom to a moving platform, spawns the Interceptor Wisp through the director and places the Global Comet event at a later course region. Wisp pursuit/attacks and Comet targeting are proximity-gated so neither event begins before the player reaches its encounter section.

## Player interaction

Concrete hazards use the shared `apply_impulse()` helper on the hazard base, which forwards to the ball's existing `apply_hazard_impulse()` entry point and emits a hit signal only when the ball accepts the impulse. The ball remains responsible for movement, speed clamping, and its short hit cooldown.

Wisp shots use a swept capsule query along their full physics-frame travel and only consume on contact with the player. They call the ball's existing `apply_hazard_impulse()` entry point. The Comet's impact area similarly filters to the player group and only stays active for the opening part of the impact animation; as a hazard, it reports its successful hit through the shared `HazardBase.apply_impulse()` contract. Movement and speed clamping remain with the ball.

## Deliberate scope limits

- No life drain, health system, direct damage, or new fail state.
- No changes to the production main scene, platform generator, platform type implementations, or accepted platform/orb/trail visuals.
- No full difficulty-based event scheduler yet. The Comet's local repeat timer and course activation zone are encounter behaviour, not a global pacing director.
- No imported art assets; visuals are drawn in the scripts at gameplay scale.
- The initial Pulse Vent, Sweeper Arm and Pulse Sentry scenes/scripts remain in the branch as archived first-pass experiments, but are no longer used by the active test course.
- The Comet Fall indicator and target are part of the encounter; the falling hazard does not begin without its warning phase.

## Playtest questions

1. Does the Wisp feel dimensional and alive while orbiting around the player's route?
2. Are Needle and Fan attacks immediately distinguishable, readable and avoidable?
3. Do fast projectiles reliably hit the ball without being blocked by platforms?
4. Does the Comet warning remain attached to its selected platform, including when that platform moves?
5. Is the offscreen comet entry and impact sequence clear, impactful and avoidable?

Source files and scene references have been added to the experiment branch. This has not been compiled or visually validated in Godot by the assistant; the test scene must be opened and played in Godot 4.7.2.
