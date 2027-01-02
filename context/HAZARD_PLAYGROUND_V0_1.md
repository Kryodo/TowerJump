# Cartoon-Arcade Hazard Playground v0.1

**Experiment branch:** \`experiment/cartoon-arcade-hazard-playground-v0.1\`  
**Test scene:** \`scenes/tests/gameplay/hazard_test_room.tscn\`  
**Runtime validation:** pending owner-side Godot 4.7.2 playtest.

## Art direction

New gameplay objects should extend TowerJump's accepted identity: a distinctive neon arcade universe with expressive, slightly cartoon-like objects.

The hazard prototypes are drawn procedurally in Godot at gameplay scale. They use rounded silhouettes, layered body colours, broad highlights and shadows, bright energy cores, cyan/lavender/coral accents, and readable animation states. They avoid thick outlines, photorealistic machinery, and generic industrial props.

The accepted default platform, cosmic orb, cape-like trail, dark navy environment, and normal-platform landing response are not redesigned by this experiment.

## Prototypes

### 01 — Pulse Vent
A timed hazard integrated into a platform's top surface. It cycles through calm, warning, and active states. Entering its small trigger area during the active window applies a directional impulse to the ball.

### 02 — Sweeper Arm
A platform-mounted arm swings through a predictable arc. Its hitbox rotates with the rendered arm. Contact applies a tangential push based on the current sweep direction.

### 03 — Pulse Sentry
A floating sentry periodically locks onto the ball's current position, shows a short directional warning, then fires one slow energy projectile. A hit redirects the ball rather than damaging or killing it.

## Corrected playtest environment and pacing

The test scene is now a copy of the production \`main.tscn\` presentation and gameplay setup: the same dark navy background layer, ambient mote particle layers, WorldEnvironment/glow, camera follow and responsive framing, landing feedback/score systems, HUD, and existing respawn flow.

Only the production PlatformSpawner and CoinSpawner are replaced by a deterministic hazard course. The production main scene itself is not changed.

The course has 29 ordinary platforms spanning more than 5,300 world pixels (over four 720x1280 portrait view-heights), with 190px vertical gaps. The three hazards are separated by seven or eight platform transitions, giving the player meaningful approach, avoidance, recovery and observation time rather than a brief 2-second slice.

The course uses the accepted production platform scene. The player ball renders above the hazards so its motion and collisions remain visible.

## Player interaction

All prototype collisions use Area2D detection against the player's existing collision layer. Hazards call the ball's single apply_hazard_impulse() entry point. The ball remains responsible for movement, speed clamping, and its short hit cooldown.

## Deliberate scope limits

- No life drain, health system, instant death, or new fail state.
- No changes to the production main scene, platform generator, platform type implementations, or accepted foreground visuals.
- No generalized hazard manager or runtime hazard spawner.
- No new imported art assets; visuals are drawn in the scripts.
- The sentry telegraphs its locked firing direction before each shot.
- The pulse vent begins with a slightly offset cycle for a visible warning/active phase during early playtesting; it continues cycling normally.

## Playtest questions

1. Is each hazard readable before the player reaches it?
2. Can the player avoid or time around the hazard with current steering?
3. Does the push feel physical without removing too much control?
4. Does the hazard create a meaningful next-landing decision?
5. Does the section invite another attempt?

Source-level implementation is committed. This has not been compiled or visually validated in Godot by the assistant; the test scene must be opened and played in Godot 4.7.2.
