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

## Neon Toy Arcade — unified master platform

The multi-polygon construction was rejected because, in TowerJump's side-on 2D view, the stacked face/facet/bevel/bloom polygons read as separate horizontal strips rather than one molded object.

The platform is now rendered by one `Polygon2D` and one unified material:

- The single rounded-trapezoid silhouette defines the complete object.
- The material shader creates the brighter violet enamel, broad glossy reflection, molded upper transition, shaded lower body and soft edge treatment in one continuous pixel calculation.
- The original violet/cyan edge feedback, bilateral charging, landing flash and idle sheen are integrated into that same shader. There is no separate NeonEdge or bloom sprite.
- The independent resonance field remains a gameplay/environment effect behind the platform; it is not part of the platform's body construction.
- The collision rectangle and platform movement/break/spring behavior remain unchanged.

This is the new visual baseline. Do not reintroduce separate top-face, bevel, side-facet, bloom or neon-edge polygons for the normal platform.

## Player bounce prototype

The existing energy orb and shaders are retained. Each auto-bounce now has three readable visual phases: a short impact compression, a stretch into the jump, and a controlled settle. The rendered orb and rim-aura sprites animate independently; the CharacterBody2D transform and collision shape are not scaled or modified.

## Validation still required

The source changes need to be opened in Godot 4.7.x after import/class registration. In particular:

1. Compare the 720×1280 reference frame with a 720×1606 tall-portrait logical viewport. The visible world height should remain near 1280 units and the supplied mobile composition should feel roughly 20–30% closer.
2. Check that platform centers remain inside the visible horizontal frame at standard, wide, and large widths.
3. Test screen-wrapping on both sides at the camera-visible edges.
4. Confirm coin and platform pools recycle without exhausting their pool sizes.
5. Check the authored top-face polygon, connected upper bevel, three underside facets, neon-edge integration and charging response at tiny, standard, wide, and large platform widths and across all platform variants.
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
