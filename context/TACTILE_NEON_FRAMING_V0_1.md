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

## Tactile floating-platform prototype

The platform is now composed as a simple floating object rather than a luminous bar on a slab:

- A softened rectangular pad silhouette rather than a capsule/pill shape.
- A front-facing tapered fascia separates the top deck from the lower body and creates a simple 2.5D side wall.
- Two soft UV-driven ellipses underneath it: a violet hover glow and a tighter dark contact shadow.
- A raised purple top-deck rim and a clearly lighter inset deck face establish a visible upper surface.
- The violet/cyan charging channel sits in a dark recessed well inside the top deck, with material visible around it.
- Explicit Polygon2D UVs drive the body gradient; without them the earlier shader finish rendered too flat.
- The existing charging, predicted landing position, cyan activation, confirmation flash, and resonance feedback logic are preserved.
- Every platform type shares this same base silhouette. Existing type-specific movement, break, spring, and resonance behavior remains separate.

The shadow shader is a low-cost canvas-item falloff applied to two quads per platform; it does not add particles or physics bodies. The platform is intentionally not a full perspective model: it uses a readable 2D silhouette, a tapered front face, layered deck and controlled glow.

## Player bounce prototype

The existing energy orb and shaders are retained. Each auto-bounce now has three readable visual phases: a short impact compression, a stretch into the jump, and a controlled settle. The rendered orb and rim-aura sprites animate independently; the CharacterBody2D transform and collision shape are not scaled or modified.

## Validation still required

The source changes need to be opened in Godot 4.7.x after import/class registration. In particular:

1. Compare the 720×1280 reference frame with a 720×1606 tall-portrait logical viewport. The visible world height should remain near 1280 units and the supplied mobile composition should feel roughly 20–30% closer.
2. Check that platform centers remain inside the visible horizontal frame at standard, wide, and large widths.
3. Test screen-wrapping on both sides at the camera-visible edges.
4. Confirm coin and platform pools recycle without exhausting their pool sizes.
5. Check the rounded-rectangle body, tapered fascia, visible top deck, recessed channel and hover shadow at tiny, standard, wide, and large platform widths and across all platform variants.
6. Confirm the more pronounced three-phase bounce reads clearly at normal gameplay speed and never affects collision or landing timing.
7. Run the existing environment regression suite and normal production gameplay.

No Godot runtime, Android export, screenshot golden test, or mobile performance validation has been run as part of this source-only pass.
