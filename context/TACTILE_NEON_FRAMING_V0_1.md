# Tactile Neon + Mobile Framing — V0.1

Branch: `experiment/tactile-neon-mobile-framing-v0.1`  
Base: `feature/environment-art-library-v1`

## Intent

Evolve TowerJump from thin, geometric neon bars toward a more playful, tactile arcade presentation while retaining its dark navy world, violet primary energy, cyan secondary energy, and existing player identity.

This first pass deliberately focuses on the gameplay frame and a small set of high-value tactile cues. It does not replace the environment architecture library or redesign the whole asset collection.

## Mobile framing diagnosis

The project uses a 720×1280 design viewport with `window/stretch/mode = "canvas_items"` and `window/stretch/aspect = "keep_width"`.

On a tall, narrow device the logical viewport keeps its 720-unit width but grows vertically. For the supplied 832×1856 gameplay screenshot, the corresponding logical view is approximately 720×1606. With a 1.0 camera zoom, that exposes about 25% more vertical world than the original 1280-unit design frame, shrinking the gameplay presentation.

The camera now targets a stable **1280 world-unit vertical view height**:

`responsive_zoom = viewport_height / target_vertical_view_height`

At the supplied aspect ratio this is approximately 1.255×, bringing the gameplay presentation about 25% closer while retaining the original intended vertical world coverage.

This is responsive framing, not a hard-coded phone zoom. The camera recalculates when the viewport changes and retains the authored camera zoom as a multiplier.

## Keeping the playable space inside the frame

A closer camera also narrows the visible horizontal world. Platform placement and player screen-wrapping therefore use the camera's actual world-space view bounds rather than assuming the whole unzoomed viewport is visible.

- Platform spawn X ranges are constrained to the camera-visible world rectangle, with the existing horizontal margin.
- The player wraps at the visible camera edges, not at the wider unzoomed viewport edges.
- Platform and coin recycling use the camera-visible world height.
- Platform collision dimensions, jump physics, vertical spacing rules, platform patterns, and difficulty calculations remain unchanged.

## Restored mechanical platform baseline

The experimental floating-relic and single-material directions have been rolled back. The platform returns to the earlier mechanical-looking layered design from commit `2799e5a06a3c1b39d24b8c33bdf95c98d6056173`:

- A rounded main body with a distinct depth lip and soft hover shadow.
- A tapered front fascia that creates a readable side wall and physical thickness.
- A raised top-deck rim with an inset surface and a recessed energy well.
- The original separate neon strip inside the energy well.
- The original bilateral violet charge progression, bright advancing cores, cyan activated state, white landing-confirmation flash, and idle sheen are restored through `platform_edge_feedback.gdshader`.
- The body shading and landing pulse remain on the platform body material.
- Collision dimensions, pooling, movement, break/spring behavior, camera framing, and the newer spawner work are retained.

This is a targeted visual rollback, not a reset of the experiment branch. Do not replace the separate edge feedback with a whole-platform glow or collapse the layered mechanical platform into a single silhouette shader.

## Player bounce prototype

The existing energy orb and shaders are retained. Each auto-bounce now has three readable visual phases: a short impact compression, a stretch into the jump, and a controlled settle. The rendered orb and rim-aura sprites animate independently; the CharacterBody2D transform and collision shape are not scaled or modified.

## Validation still required

The source changes need to be opened in Godot 4.7.x after import/class registration. In particular:

1. Compare the 720×1280 reference frame with a 720×1606 tall-portrait logical viewport. The visible world height should remain near 1280 units and the supplied mobile composition should feel roughly 20–30% closer.
2. Check that platform centers remain inside the visible horizontal frame at standard, wide, and large widths.
3. Test screen-wrapping on both sides at the camera-visible edges.
4. Confirm coin and platform pools recycle without exhausting their pool sizes.
5. Check the restored depth lip, fascia, top-deck rim/surface, recessed energy well and original bilateral neon charging at tiny, standard, wide, and large platform widths and across all platform variants.
6. Confirm the more pronounced three-phase bounce reads clearly at normal gameplay speed and never affects collision or landing timing.
7. Run the existing environment regression suite and normal production gameplay.

No Godot runtime, Android export, screenshot golden test, or mobile performance validation has been run as part of this source-only pass.


## Neon Toy Arcade — master platform study

The current master-platform direction is a rounded trapezoidal hover pad, not a shard/blob or a mechanical brick:

- A broad, slightly convex landing contour keeps the top immediately readable.
- The body is a soft trapezoid with rounded shoulders and a compact lower silhouette.
- A bright violet enamel face carries a broad cartoon-style gloss reflection.
- A shallow upper bevel transitions into three restrained lower color planes.
- The original continuous violet neon edge remains a core identity feature. Its reflected violet/cyan spill is synchronized into the top face and a soft bloom.
- The same master shape is used for idle, charging and landing states; size variation is tested separately.

### Visual showcase

Open `res://scenes/tests/gameplay/platform_master_showcase.tscn` and run the current scene (F6). It displays idle, charging and landed states at standard width, followed by narrow, standard and wide size samples. This is a material/shape review scene; it does not replace the gameplay test room or main scene.

The showcase is intended to make visual acceptance easier: judge the rendered platform at normal 720×1280 scale, not by inspecting code or shader source. Godot import, rendering and runtime validation still need to be performed in the editor.


Validation update: the single-material source implementation is committed, but Godot shader compilation, rendering, Android export and the visual acceptance test still require a local Godot run.


Visual rollback note (2026-12-29): restored the exact mechanical platform files from pre-relic commit `2799e5a06a3c1b39d24b8c33bdf95c98d6056173`. The current branch tip retains all non-platform experiments; the visual acceptance test must be performed in Godot.


## Platform concept comparison lab

The restored mechanical implementation remains the production fallback. A separate test-only comparison scene is available at `res://scenes/tests/gameplay/platform_concept_comparison.tscn`.

It displays three experimental body silhouettes/materials at the same 220-unit width and 20-unit collision height:

- A — Sculpted Neon Pad: softly molded rounded pad, flatter landing crown, violet enamel gloss.
- B — Floating Arcade Token: fuller oval body, softer resin-like highlight and rounded shoulders.
- C — Prismatic Hover Slate: gently chamfered outline and restrained broad material planes.

All three previews use the original `platform_edge_feedback.gdshader` unmodified. They share the same bilateral charge target and animate through the same approach/retract cycle together. Their collision rectangles are identical. The comparison lab is isolated from the gameplay platform scene and does not change the production fallback.

Run this scene with F6 at the normal 720×1280 project resolution. Compare silhouette, top surface readability, material tactility and whether the edge still reads as the original charging seam. This is a concept study, not a production art decision.


## Sculpted arcade enamel platform — visual asset implementation

A new isolated platform variant combines the strongest qualities of the three approved concepts:

- Soft sculpted-pad silhouette and rounded, slightly asymmetric shoulders.
- An authored SVG body texture with glossy violet enamel, broad highlights and a shallow shaded underside. This is one coherent artwork asset, not a stack of runtime geometry polygons.
- A shallow, low-contrast violet inlay is drawn into the artwork. The original `platform_edge_feedback.gdshader` is reused unchanged as a live strip seated inside that inlay, retaining bilateral charge fronts, bright cores, violet idle state, cyan activation, white landing confirmation and idle sheen.
- The sprite's small landing pulse is handled by a dedicated texture-feedback shader; the production mechanical platform scene and script remain untouched.
- A dedicated showcase scene displays the same platform in idle, charging and landed states at the project mobile resolution.

Test scene: `res://scenes/tests/gameplay/platform_sculpted_arcade_showcase.tscn` (F6). Production scene: `res://scenes/gameplay/platform.tscn` remains the mechanical fallback until the artwork is visually accepted.


## Production integration — sculpted arcade platform

The illustrated sculpted-enamel platform is now assigned directly to the existing production resource `res://scenes/gameplay/platform.tscn`. The main gameplay scene continues to reference that same scene UID, and `PlatformSpawner.platform_scene` still instantiates it normally. No new test scene is involved in the gameplay path.

The production platform uses `platform_sculpted_arcade.gd`, which inherits the existing platform controller. Pooling, platform type selection, one-way collision, moving/breakable/spring behavior, resonance effects, approach prediction, bilateral edge charging, cyan activation, landing confirmation and idle sheen remain routed through the original gameplay controller and the original `platform_edge_feedback.gdshader`. The SVG's Bézier paths, material gradients, gloss and recessed inlay have since been transferred into procedural Godot Polygon2D geometry and three dedicated shaders. No SVG Sprite2D is used in production.

The temporary platform showcase/comparison scenes and their preview script/shader have been removed. The previous mechanical production version remains recoverable from Git history.


## Procedural sculpted-enamel platform

The illustrated SVG body has been transferred into Godot procedural geometry and shaders. Production `platform.tscn` no longer has a Sprite2D artwork dependency.

- `Visual`: one curved outer body polygon, generated from the source SVG Bézier contour. A body shader draws the violet shell gradient and shaded underside.
- `TopDeck`: one curved upper-surface polygon, generated from the source SVG contour. Its shader provides the bright enamel gradient, broad radial gloss and long soft specular sweep.
- `EnergyWell`: one curved recessed-inlay polygon following the source contour, with subtle integrated lip shading.
- `NeonEdge`: retains the original `platform_edge_feedback.gdshader` and bilateral charge behavior, with its polygon following the inlay centerline.

The SVG's reference geometry is converted into platform-local coordinates. Only X is scaled by current gameplay width; all Y positions, top-face depth, inlay height and neon thickness remain fixed. This avoids stretching the platform vertically when its gameplay width changes. Collision remains `Vector2(width * width_scale, height)`.

The SVG file is no longer referenced by the production scene or platform script.

The production body and upper surface are generated from Bézier curves at runtime. Horizontal coordinates scale with gameplay width; vertical coordinates, body thickness, groove height and neon strip thickness remain fixed. The original SVG asset is retained only as a design reference and is not loaded by the production platform.

## Current production platform — 2026-12-30

This section supersedes earlier historical notes in this file that describe the mechanical platform, a recessed energy well, or isolated platform showcase scenes. Those descriptions are not the current production direction.

The existing production resource `scenes/gameplay/platform.tscn` uses `scripts/platform/platform_sculpted_arcade.gd`:

- One continuous sculpted outer body, with soft asymmetric shoulders and selected firmer end transitions.
- A narrower, mostly horizontal enamel crown, approximately 14–15 world units deep, over a deeper shaded body. Only horizontal geometry scales with platform width.
- Darker, saturated violet material values with a controlled broad reflection, a sharper specular sweep, a defined upper bevel and a much darker lower roll.
- No recessed energy well. The original live bilateral neon shader follows the curved front contour of the enamel crown as a thin edge treatment, rather than sitting inside a slot.
- The original approach-charge progression, cyan activated state, landing confirmation, idle sheen, pooling, platform variants and resonance feedback remain in the inherited gameplay controller.
- Collision remains `Vector2(width * width_scale, height)`. The production scene UID, spawner reference and mobile camera framing are unchanged.

No preview or test scenes were added for this revision. Source-level checks passed; Godot shader compilation, visual rendering, Android export and gameplay acceptance still require a local Godot 4.7.x run.

## Production platform restored — 2026-12-30

The production platform has been reverted to the exact mechanical implementation from commit `2799e5a06a3c1b39d24b8c33bdf95c98d6056173`. This is the current active production platform and supersedes the sculpted-enamel production notes above.

- `scenes/gameplay/platform.tscn` is restored byte-for-byte to the mechanical scene.
- It uses `scripts/platform/platform.gd`, the existing rounded body, depth lip, tapered fascia, top-deck rim, inset deck, recessed energy well and neon strip.
- The body, edge-feedback and hover-shadow shaders match the historical mechanical versions exactly.
- The same main-scene platform UID and spawner resource path are preserved.
- The newer camera framing, player bounce work, spawner and other non-platform experiments remain untouched.
- The sculpted variant source remains in the repository as an inactive experiment; it is no longer referenced by the production platform scene.

The restored source was checked against the historical commit. Godot rendering and gameplay still need to be confirmed in the local editor.

## Standard platform idle motion — working experiment

A first object-liveliness experiment adds a very subtle visual hover to `NORMAL` platforms:

- The platform artwork is grouped under a `VisualMotion` Node2D. The collision shape and `StaticBody2D` remain at the root and do not move.
- Normal platforms use a slow vertical bob with a 1.2-unit maximum amplitude and a per-instance randomized phase and speed, so a group of platforms does not bob in unison.
- Moving, breakable and spring platform types do not receive this idle bob in this experiment; their own behavior remains unchanged.
- The shadow/glow remains outside the visual-motion group to provide a stable reference beneath the hovering body.
- This is a working-baseline experiment, not a final animation lock. Check the bob at real gameplay scale and confirm the visual/landing alignment feels natural before tuning or extending idle motion to other object families.


### Idle hover tuning follow-up

The initial 1.2-unit maximum bob was too subtle to read during normal gameplay. Its amplitude is now 3.0 world units (6.0 units peak-to-peak); the slow per-platform randomized phase/speed and visual-only hierarchy are unchanged. Collision and the root StaticBody2D remain stationary. This remains a working experiment pending another in-game look.
