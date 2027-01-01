@tool
extends Node2D
## Illustrated arcade platform artwork.
## A deliberately readable game-platform profile: broad flat deck, visible front
## fascia, shallow bevels and a solid rectangular footprint. Width can vary.

@export_range(180.0, 520.0, 1.0) var platform_width: float = 260.0:
	set(value):
		platform_width = clampf(value, 180.0, 520.0)
		queue_redraw()

const OUTLINE := Color("#28183D")
const BODY := Color("#69478E")
const FASCIA := Color("#74416F")
const FASCIA_SHADE := Color("#4B2D60")
const FASCIA_HIGHLIGHT := Color("#B76598")
const DECK_RIM := Color("#E18AB9")
const DECK_FACE := Color("#A77CD2")
const DECK_LIGHT := Color("#D7B5EF")
const DECK_GLINT := Color("#F0DFFF")
const DECK_FRONT_BEVEL := Color("#79549F")
const DECK_EDGE := Color("#4C3069")
const CYAN_ACCENT := Color("#72DCE7")
const PEACH_ACCENT := Color("#F4B7A7")
const SHADOW := Color(0.008, 0.003, 0.022, 0.40)


func _draw() -> void:
	var width: float = maxf(platform_width, 180.0)
	var half_width: float = width * 0.5

	# A short, soft shadow under the slab; intentionally not a circular halo.
	draw_colored_polygon(
		_rounded_rect_points(
			Rect2(-half_width + 13.0, 20.0, width - 26.0, 13.0),
			6.0
		),
		SHADOW
	)

	var outer := _rounded_rect_points(
		Rect2(-half_width, -12.0, width, 39.0),
		13.0
	)
	draw_colored_polygon(_offset_points(outer, Vector2(0.0, 3.0)), OUTLINE)
	draw_colored_polygon(outer, OUTLINE)

	var body_inner := _rounded_rect_points(
		Rect2(-half_width + 3.5, -9.0, width - 7.0, 32.5),
		10.0
	)
	draw_colored_polygon(body_inner, BODY)

	_draw_fascia(width)
	_draw_deck(width)
	_draw_endcap_accents(half_width)


func _draw_fascia(width: float) -> void:
	var half_width: float = width * 0.5

	# Flat front plane with modest chamfered ends. Its long horizontal edge
	# makes the object read as a platform instead of a floating disc.
	var face := PackedVector2Array([
		Vector2(-half_width + 15.0, -1.0),
		Vector2(half_width - 15.0, -1.0),
		Vector2(half_width - 21.0, 15.0),
		Vector2(half_width - 31.0, 23.0),
		Vector2(-half_width + 31.0, 23.0),
		Vector2(-half_width + 21.0, 15.0),
	])
	draw_colored_polygon(face, FASCIA)
	_stroke_closed(face, OUTLINE, 3.2)

	# Broad lower shadow facet, kept inside the face and away from the contour.
	var lower_facet := PackedVector2Array([
		Vector2(-half_width + 37.0, 15.0),
		Vector2(-half_width + 31.0, 20.0),
		Vector2(0.0, 22.0),
		Vector2(half_width - 31.0, 20.0),
		Vector2(half_width - 37.0, 15.0),
	])
	draw_colored_polygon(lower_facet, FASCIA_SHADE)

	# One restrained painted reflection across the fascia.
	draw_polyline(
		PackedVector2Array([
			Vector2(-half_width + 35.0, 5.0),
			Vector2(-half_width + width * 0.30, 8.0),
			Vector2(0.0, 9.0),
			Vector2(half_width - width * 0.30, 8.0),
			Vector2(half_width - 35.0, 5.0),
		]),
		FASCIA_HIGHLIGHT,
		2.4,
		true
	)

	# The front lip is a nearly straight line, not a glowing circular rail.
	draw_line(
		Vector2(-half_width + 27.0, 0.0),
		Vector2(half_width - 27.0, 0.0),
		Color("#F2A5C8"),
		3.0,
		true
	)


func _draw_deck(width: float) -> void:
	var half_width: float = width * 0.5

	var rim := _rounded_rect_points(
		Rect2(-half_width + 3.0, -14.0, width - 6.0, 17.0),
		7.0
	)
	draw_colored_polygon(rim, DECK_RIM)
	_stroke_closed(rim, OUTLINE, 3.2)

	var surface := _rounded_rect_points(
		Rect2(-half_width + 8.0, -12.0, width - 16.0, 11.0),
		5.0
	)
	draw_colored_polygon(surface, DECK_FACE)
	_stroke_closed(surface, DECK_EDGE, 2.0)

	# Broad, mostly horizontal highlight plane across the top surface.
	var half_inner: float = half_width - 17.0
	var highlight := PackedVector2Array([
		Vector2(-half_inner + 28.0, -9.5),
		Vector2(-half_inner + 42.0, -11.0),
		Vector2(half_inner - 42.0, -11.0),
		Vector2(half_inner - 28.0, -9.5),
		Vector2(half_inner - 45.0, -7.0),
		Vector2(-half_inner + 45.0, -7.0),
	])
	draw_colored_polygon(highlight, DECK_LIGHT)

	draw_line(
		Vector2(-half_width + 31.0, -8.8),
		Vector2(half_width - 31.0, -8.8),
		DECK_GLINT,
		1.8,
		true
	)

	# The front edge of the deck is a small shaded bevel over the fascia.
	var front_bevel := PackedVector2Array([
		Vector2(-half_width + 18.0, -2.0),
		Vector2(half_width - 18.0, -2.0),
		Vector2(half_width - 25.0, 1.0),
		Vector2(-half_width + 25.0, 1.0),
	])
	draw_colored_polygon(front_bevel, DECK_FRONT_BEVEL)


func _draw_endcap_accents(half_width: float) -> void:
	# Tiny inlaid colour marks on the two ends; they follow the slab's direction.
	draw_line(
		Vector2(-half_width + 13.0, 8.0),
		Vector2(-half_width + 17.0, 15.0),
		CYAN_ACCENT,
		2.6,
		true
	)
	draw_line(
		Vector2(half_width - 13.0, 8.0),
		Vector2(half_width - 17.0, 15.0),
		PEACH_ACCENT,
		2.6,
		true
	)


func _rounded_rect_points(
	rect: Rect2,
	radius: float,
	segments_per_corner: int = 5
) -> PackedVector2Array:
	var r: float = clampf(
		radius,
		0.0,
		minf(rect.size.x, rect.size.y) * 0.5
	)
	var left: float = rect.position.x
	var top: float = rect.position.y
	var right: float = rect.position.x + rect.size.x
	var bottom: float = rect.position.y + rect.size.y
	var centers: Array[Vector2] = [
		Vector2(right - r, top + r),
		Vector2(right - r, bottom - r),
		Vector2(left + r, bottom - r),
		Vector2(left + r, top + r),
	]
	var points := PackedVector2Array()
	for corner_index in range(4):
		var start_angle: float = -PI * 0.5 + float(corner_index) * PI * 0.5
		for sample_index in range(segments_per_corner + 1):
			if corner_index > 0 and sample_index == 0:
				continue
			var angle: float = start_angle + (
				PI * 0.5 * float(sample_index) / float(segments_per_corner)
			)
			points.append(
				centers[corner_index]
				+ Vector2(cos(angle), sin(angle)) * r
			)
	return points


func _offset_points(points: PackedVector2Array, offset: Vector2) -> PackedVector2Array:
	var shifted := PackedVector2Array()
	for point in points:
		shifted.append(point + offset)
	return shifted


func _stroke_closed(points: PackedVector2Array, color: Color, width: float) -> void:
	if points.size() < 3:
		return
	var path := points.duplicate()
	path.append(points[0])
	draw_polyline(path, color, width, true)
