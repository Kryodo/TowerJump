# Neon Arcade Visual Foundations — V0.1

Branch: experiment/neon-arcade-visual-foundations-v0.1
Base: experiment/orb-material-refinement-v0.1

## Intent

Establish a coherent first visual foundation for TowerJump directly in the real gameplay scene.

Target direction: a distinctive neon arcade universe with expressive, slightly cartoon-like objects. The style should come from recognizable silhouettes, broad colour planes, clear highlights and shadows, and a controlled relationship between solid materials and energy — not from extra decoration or bulky construction.

This is a gameplay-facing experiment. No test scene or concept-only preview scene is added.

## Shared visual language

- Solid objects use saturated violet, indigo and lavender with darker plum shadow planes.
- Warm coral and peach are secondary reflected-light accents, not a competing palette.
- Cyan is reserved for energized states and key energy feedback.
- Surfaces use a small number of broad, readable colour regions.
- Highlights are deliberate and large enough to read at mobile scale.
- Shapes stay simple, tactile and slightly expressive. Avoid mechanical seams, tiny ornaments, and unnecessary stacked geometry.
- The environment remains the existing subdued deep-navy atmosphere.

## Object foundations

### Platform — low-profile enamel pad

- Keep the real rectangular landing collision and all existing platform types and behaviours.
- Reduce the artwork's lower body depth and simplify the layered construction.
- Use a broad, shallow lavender landing crown, a compact shaded fascia and a restrained under-lip.
- Retain the live bilateral charging strip, including its violet idle state, advancing charge fronts, cyan activated state, landing confirmation and idle sheen.
- The charging strip is a core TowerJump identity feature; it is not replaced by a static outline or whole-platform glow.

### Player orb — preserve the signature swirl

- Keep the spherical mask, internal purple/cyan/pink/lavender currents and the existing motion/landing/COMBO feedback.
- Strengthen the dark silhouette slightly and broaden the enamel highlight.
- Reduce the tiny luminous tracing around the internal currents so the swirls read more like broad inlaid colour forms.

### Player orb — gameplay-scale presence

- Increase the physical radius from 30 to 36 world units (60 to 72 units in diameter, +20%) so the character reads more clearly at ordinary gameplay scale.
- Scale the 128×128 alpha-mask sprite, its outer rim aura and the quality ring proportionally; keep the same mask because the surface colour and swirl are generated in UV space by the shader.
- Keep the existing squash-and-stretch, movement forces and shader-driven colour pattern intact.
- The collision circle is generated from `ball.radius`; landing contact guidance and screen-wrap margins already read that same value.
- Update the trail's surface-radius fallback and rear attachment/emission offset to match the enlarged orb. Its measured attachment path continues to use the actual scaled mask boundary.

### Trail — one light purple ribbon

- Keep the existing sampled trail path, attachment, taper curve, landing pulses and activation feedback.
- Reduce its authored width modestly.
- Replace the noisy multi-cloud shader surface with a simpler purple-to-indigo body, one broad moving sheen and a soft shaded cross-section.
- Keep the trail attached to the orb's rear emission colour.

### Collectible — illustrated energy token

- Keep the coin's collision radius, pool lifecycle, GameManager reward and collection animation.
- Replace the plain circle and single shine dot with a compact, slightly faceted medallion.
- Use a warm peach/gold face, plum silhouette, one broad highlight, one warm shadow plane and a simple central sparkle.
- Preserve instant recognition at the original 28-unit diameter.

## Scope

Production-facing resources changed:
- scenes/gameplay/ball.tscn
- scripts/player/ball.gd
- scripts/player/ball_trail.gd
- scripts/landing/quality_ring_indicator.gd
- scripts/platform/platform.gd
- scripts/economy/coin.gd
- shaders/platform/platform.gdshader
- shaders/platform/platform_top_deck.gdshader
- shaders/player/ball.gdshader
- shaders/player/unified_comet.gdshader

The player radius and collision circle are intentionally enlarged in this follow-up. Landing guidance and screen-wrap margins already derive from the same radius. Platform collision geometry, jump forces, camera framing, environment, spawning, pooling, scoring rules and rewards remain unchanged.

## Validation

Source changes are committed for direct inspection in the real gameplay scene. Godot editor import, shader compilation, rendered screenshots, full gameplay and Android/mobile performance have not been run by the assistant. These must be checked locally in Godot 4.7.x.

Primary review should happen in scenes/gameplay/main.tscn, not in an isolated test scene. Judge the platform silhouette and charging animation while jumping, the orb-to-trail connection during movement, and collectible readability at ordinary gameplay scale.


## Sleeker default platform refinement

Follow-up to the first gameplay integration:

- Reduced lower shell depth from 6.0 to 2.5 world units while leaving the collision rectangle exactly unchanged.
- Reduced the crown height from 9.0 to 7.0 world units.
- Replaced rounded rectangular body/deck/inlay outlines with a restrained chamfered-pad silhouette: broad straight landing span, diagonal upper shoulders, and a more tapered underside.
- Added matching clipped transitions to the charging seam so its shape belongs to the platform rather than appearing as a separate generic capsule.
- Shortened and tapered the fascia toward the underside to reduce the block-like impression.
- Preserved the original charge shader, bilateral progression, cyan activated state, landing confirmation, resonance, platform variants and pooling behaviour.

This is a visual refinement of the same production platform resource, not a new platform scene. Inspect in scenes/gameplay/main.tscn during ordinary jumps and landings. Source edits are committed, but Godot rendering and visual acceptance still require local verification.
