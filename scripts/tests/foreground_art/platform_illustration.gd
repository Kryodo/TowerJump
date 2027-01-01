@tool
extends Node2D
## Hand-drawn illustrated arcade platform study.
## This is a visual-only test component: gameplay collision and production platform
## behavior remain untouched. Width is variable so the same visual grammar can be
## evaluated on different platform spans.

@export_range(180.0, 520.0, 1.0) var platform_width: float = 390.0:
	set(value):
		platform_width = clampf(value, 180.0, 520.0)
		queue_redraw()

const OUTLINE := Color("#28183D")
const OUTER_SHADOW := Color("#160E25")
const BODY_BASE := Color("#69478E")
const FASCIA_BASE := Color("#51336F")
const FASCIA_SHADOW := Color("#332148")
const FASCIA_TRIM := Color("#C76B9D")
const FASCIA_TRIM_LIGHT := Color("#F0A5C5")
const TOP_RIM := Color("#E18AB9")
const TOP_SURFACE := Color("#A77CD2")
const TOP_HIGHLIGHT := Color("#D7B5EF")
const TOP_HIGHLIGHT_LIGHT := Color("#F0DFFF")
const TOP_FRONT_PLANE := Color("#79549F")
const TOP_EDGE := Color("#4C3069")
const CYAN_ACCENT := Color("#72DCE7")
const PEACH_ACCENT := Color("#F4B7A7")


func _draw() -> void:
	var width: float = maxf(platform_width, 180.0)
	var half_width: float = width * 0.5

	draw_colored_polygon(
		_make_ellipse(Vector2(0.0, 39.0), width * 0.40, 7.5, 48),
		Color(0.008, 0.003, 0.022, 0.38)
	)

	var silhouette := _build_body_silhouette(width)
	draw_colored_polygon(_offset_points(silhouette, Vector2(0.0, 5.0)), OUTER_SHADOW)
	draw_colored_polygon(silhouette, BODY_BASE)
	_stroke_closed(silhouette, OUTLINE, 4.5)

	_draw_front_fascia(width)
	_draw_top_deck(width)
	_draw_side_accents(half_width)


func _draw_front_fascia(width: float) -> void:
	var half_width: float = width * 0.5
	var fascia := _build_front_fascia_shape(width)
	draw_colored_polygon(fascia, FASCIA_BASE)

	# One monotonic contour keeps the lower painted facet simple and
	# triangulatable: left shoulder -> center low point -> right shoulder.
	# The previous inset zig-zag crossed the upper edge near the center.
	var lower_plane := PackedVector2Array([
		Vector2(-half_width + width * 0.20, 13.0),
		Vector2(-half_width + width * 0.25, 21.0),
		Vector2(-width * 0.12, 27.0),
		Vector2(0.0, 29.0),
		Vector2(width * 0.12, 27.0),
		Vector2(half_width - width * 0.25, 21.0),
		Vector2(half_width - width * 0.20, 13.0),
	])
	draw_colored_polygon(lower_plane, FASCIA_SHADOW)

	var trim_path := PackedVector2Array([
		Vector2(-half_width + width * 0.15, 0.5),
		Vector2(-half_width + width * 0.26, 4.0),
		Vector2(-width * 0.12, 7.2),
		Vector2(width * 0.12, 7.2),
		Vector2(half_width - width * 0.26, 4.0),
		Vector2(half_width - width * 0.15, 0.5),
	])
	draw_polyline(trim_path, FASCIA_TRIM, 5.0, true)
	draw_polyline(
		PackedVector2Array([
			Vector2(-half_width + width * 0.18, 0.0),
			Vector2(-half_width + width * 0.29, 3.0),
			Vector2(0.0, 5.4),
			Vector2(half_width - width * 0.29, 3.0),
			Vector2(half_width - width * 0.18, 0.0),
		]),
		FASCIA_TRIM_LIGHT,
		1.8,
		true
	)

	var lower_edge := PackedVector2Array([
		Vector2(-half_width + width * 0.22, 24.0),
		Vector2(-half_width + width * 0.34, 29.0),
		Vector2(0.0, 31.0),
		Vector2(half_width - width * 0.34, 29.0),
		Vector2(half_width - width * 0.22, 24.0),
	])
	draw_polyline(lower_edge, Color("#241634"), 2.2, true)


func _draw_top_deck(width: float) -> void:
	var rim := _build_deck_shape(width * 0.88, -27.0, -0.5)
	draw_colored_polygon(rim, TOP_RIM)
	_stroke_closed(rim, OUTLINE, 3.2)

	var surface := _build_deck_shape(width * 0.84, -27.5, -4.5)
	draw_colored_polygon(surface, TOP_SURFACE)
	_stroke_closed(surface, TOP_EDGE, 2.4)

	var half_width: float = width * 0.42
	var highlight := PackedVector2Array([
		Vector2(-half_width + width * 0.11, -21.0),
		Vector2(-half_width + width * 0.22, -28.0),
		Vector2(-width * 0.13, -30.0),
		Vector2(width * 0.13, -28.0),
		Vector2(width * 0.24, -23.0),
		Vector2(width * 0.06, -19.5),
		Vector2(-width * 0.21, -19.5),
	])
	draw_colored_polygon(highlight, TOP_HIGHLIGHT)

	var front_plane := PackedVector2Array([
		Vector2(-half_width + width * 0.18, -12.0),
		Vector2(-half_width + width * 0.28, -7.5),
		Vector2(0.0, -5.2),
		Vector2(half_width - width * 0.28, -7.5),
		Vector2(half_width - width * 0.18, -12.0),
		Vector2(half_width - width * 0.22, -6.5),
		Vector2(0.0, -1.5),
		Vector2(-half_width + width * 0.22, -6.5),
	])
	draw_colored_polygon(front_plane, TOP_FRONT_PLANE)

	var shine := PackedVector2Array([
		Vector2(-half_width + width * 0.20, -23.0),
		Vector2(-half_width + width * 0.31, -27.0),
		Vector2(-width * 0.16, -28.0),
		Vector2(width * 0.02, -27.0),
	])
	draw_polyline(shine, TOP_HIGHLIGHT_LIGHT, 3.0, true)


func _draw_side_accents(half_width: float) -> void:
	draw_arc(
		Vector2(-half_width + 13.0, -1.0),
		7.0,
		deg_to_rad(292.0),
		deg_to_rad(430.0),
		12,
		CYAN_ACCENT,
		2.8,
		true
	)
	draw_arc(
		Vector2(half_width - 13.0, -1.0),
		7.0,
		deg_to_rad(112.0),
		deg_to_rad(250.0),
		12,
		PEACH_ACCENT,
		2.8,
		true
	)


func _build_body_silhouette(width: float) -> PackedVector2Array:
	var half_width: float = width * 0.5
	var cap: float = width * 0.13
	var points := PackedVector2Array()
	var point := Vector2(-half_width + cap, -22.0)
	points.append(point)

	_append_cubic(
		points, point,
		Vector2(-half_width + width * 0.31, -34.0),
		Vector2(half_width - width * 0.31, -34.0),
		Vector2(half_width - cap, -22.0)
	)
	point = Vector2(half_width - cap, -22.0)
	_append_cubic(
		points, point,
		Vector2(half_width - cap * 0.22, -20.0),
		Vector2(half_width + 2.0, -12.0),
		Vector2(half_width, -4.0)
	)
	point = Vector2(half_width, -4.0)
	_append_cubic(
		points, point,
		Vector2(half_width + 1.0, 11.0),
		Vector2(half_width - 10.0, 22.0),
		Vector2(half_width - cap * 0.58, 25.0)
	)
	point = Vector2(half_width - cap * 0.58, 25.0)
	_append_cubic(
		points, point,
		Vector2(half_width - width * 0.25, 31.0),
		Vector2(-half_width + width * 0.25, 31.0),
		Vector2(-half_width + cap * 0.58, 25.0)
	)
	point = Vector2(-half_width + cap * 0.58, 25.0)
	_append_cubic(
		points, point,
		Vector2(-half_width + 10.0, 22.0),
		Vector2(-half_width - 1.0, 11.0),
		Vector2(-half_width, -4.0)
	)
	point = Vector2(-half_width, -4.0)
	_append_cubic(
		points, point,
		Vector2(-half_width - 2.0, -12.0),
		Vector2(-half_width + cap * 0.22, -20.0),
		Vector2(-half_width + cap, -22.0)
	)
	points.remove_at(points.size() - 1)
	return points


func _build_front_fascia_shape(width: float) -> PackedVector2Array:
	var half_width: float = width * 0.5
	var points := PackedVector2Array()
	var point := Vector2(-half_width + 21.0, -2.0)
	points.append(point)

	_append_cubic(
		points, point,
		Vector2(-half_width + width * 0.28, 5.0),
		Vector2(half_width - width * 0.28, 5.0),
		Vector2(half_width - 21.0, -2.0)
	)
	point = Vector2(half_width - 21.0, -2.0)
	_append_cubic(
		points, point,
		Vector2(half_width - 24.0, 11.0),
		Vector2(half_width - 30.0, 21.0),
		Vector2(half_width - width * 0.18, 25.0)
	)
	point = Vector2(half_width - width * 0.18, 25.0)
	_append_cubic(
		points, point,
		Vector2(half_width - width * 0.28, 29.0),
		Vector2(-half_width + width * 0.28, 29.0),
		Vector2(-half_width + width * 0.18, 25.0)
	)
	point = Vector2(-half_width + width * 0.18, 25.0)
	_append_cubic(
		points, point,
		Vector2(-half_width + 30.0, 21.0),
		Vector2(-half_width + 24.0, 11.0),
		Vector2(-half_width + 21.0, -2.0)
	)
	points.remove_at(points.size() - 1)
	return points


func _build_deck_shape(width: float, top_y: float, front_y: float) -> PackedVector2Array:
	var half_width: float = width * 0.5
	var cap: float = width * 0.13
	var points := PackedVector2Array()
	var point := Vector2(-half_width + cap, top_y + 7.0)
	points.append(point)

	_append_cubic(
		points, point,
		Vector2(-half_width + width * 0.30, top_y - 1.5),
		Vector2(half_width - width * 0.30, top_y - 1.5),
		Vector2(half_width - cap, top_y + 7.0)
	)
	point = Vector2(half_width - cap, top_y + 7.0)
	_append_cubic(
		points, point,
		Vector2(half_width - 5.0, top_y + 10.0),
		Vector2(half_width + 1.0, top_y + 15.0),
		Vector2(half_width, front_y - 6.0)
	)
	point = Vector2(half_width, front_y - 6.0)
	_append_cubic(
		points, point,
		Vector2(half_width - 3.0, front_y - 1.5),
		Vector2(half_width - cap * 0.45, front_y),
		Vector2(half_width - cap, front_y)
	)
	point = Vector2(half_width - cap, front_y)
	_append_cubic(
		points, point,
		Vector2(width * 0.18, front_y + 1.8),
		Vector2(-width * 0.18, front_y + 1.8),
		Vector2(-half_width + cap, front_y)
	)
	point = Vector2(-half_width + cap, front_y)
	_append_cubic(
		points, point,
		Vector2(-half_width + cap * 0.45, front_y),
		Vector2(-half_width + 3.0, front_y - 1.5),
		Vector2(-half_width, front_y - 6.0)
	)
	point = Vector2(-half_width, front_y - 6.0)
	_append_cubic(
		points, point,
		Vector2(-half_width - 1.0, top_y + 15.0),
		Vector2(-half_width + 5.0, top_y + 10.0),
		Vector2(-half_width + cap, top_y + 7.0)
	)
	points.remove_at(points.size() - 1)
	return points


func _append_cubic(
	points: PackedVector2Array,
	start: Vector2,
	control_one: Vector2,
	control_two: Vector2,
	finish: Vector2,
	subdivisions: int = 8
) -> void:
	for index in range(1, subdivisions + 1):
		var t: float = float(index) / float(subdivisions)
		var inverse_t: float = 1.0 - t
		var point := (
			start * inverse_t * inverse_t * inverse_t
			+ control_one * 3.0 * inverse_t * inverse_t * t
			+ control_two * 3.0 * inverse_t * t * t
			+ finish * t * t * t
		)
		points.append(point)


func _make_ellipse(
	center: Vector2,
	radius_x: float,
	radius_y: float,
	segments: int
) -> PackedVector2Array:
	var points := PackedVector2Array()
	for index in range(segments):
		var angle: float = TAU * float(index) / float(segments)
		points.append(center + Vector2(cos(angle) * radius_x, sin(angle) * radius_y))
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
