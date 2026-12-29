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

## Luminous shard arcade platform prototype

This pass combines the original neon landing-edge identity with the best material qualities of the mechanical prototype, without retaining its bulky construction:

- A shallow, elongated shard silhouette with a broad, stable landing edge, restrained asymmetry and a few angular underside facets.
- Visual depth is limited to a compact underside; the object is not a capsule, blob, tall island or assembled mechanical brick.
- A richer violet surface carries a broad soft gloss highlight, midtone shading, two subtle diagonal material facets and restrained internal variation.
- The signature violet neon edge remains a separate, continuous high-contrast landing cue and preserves the original bilateral charge, cyan activation, idle sheen and landing-confirmation behavior.
- A soft violet hover haze and compact shadow separate the shard from the navy void without tracing its entire outline.
- Collision dimensions, charge targeting, movement, break and spring gameplay behavior remain unchanged.
- Per-spawn variation is restricted to the sides and underside; the top landing edge stays stable for gameplay readability.

The visual concept is a polished floating shard: mysterious and slightly organic in silhouette, but tactile and arcade-readable through its highlights, shading, facets and unmistakable neon edge.

## Player bounce prototype

The existing energy orb and shaders are retained. Each auto-bounce now has three readable visual phases: a short impact compression, a stretch into the jump, and a controlled settle. The rendered orb and rim-aura sprites animate independently; the CharacterBody2D transform and collision shape are not scaled or modified.

## Validation still required

The source changes need to be opened in Godot 4.7.x after import/class registration. In particular:

1. Compare the 720×1280 reference frame with a 720×1606 tall-portrait logical viewport. The visible world height should remain near 1280 units and the supplied mobile composition should feel roughly 20–30% closer.
2. Check that platform centers remain inside the visible horizontal frame at standard, wide, and large widths.
3. Test screen-wrapping on both sides at the camera-visible edges.
4. Confirm coin and platform pools recycle without exhausting their pool sizes.
5. Check the shallow shard silhouette, gloss highlight, underside facets, signature neon edge, charge behavior and hover haze at tiny, standard, wide, and large platform widths and across all platform variants.
6. Confirm the more pronounced three-phase bounce reads clearly at normal gameplay speed and never affects collision or landing timing.
7. Run the existing environment regression suite and normal production gameplay.

No Godot runtime, Android export, screenshot golden test, or mobile performance validation has been run as part of this source-only pass.
