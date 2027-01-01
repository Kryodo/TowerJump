@tool
extends Node2D
## Hand-drawn embossed token study. Visual only; gameplay coin logic is untouched.

@export_range(16.0, 42.0, 1.0) var coin_radius: float = 28.0:
	set(value):
		coin_radius = clampf(value, 16.0, 42.0)
		queue_redraw()

const OUTLINE := Color("#35203C")
const DROP_SHADOW := Color(0.008, 0.003, 0.018, 0.46)
const RIM_DARK := Color("#9B531F")
const RIM_LIGHT := Color("#F6C04A")
const FACE_BASE := Color("#ECA62E")
const FACE_LIGHT := Color("#FFD765")
const FACE_SHADOW := Color("#D78125")
const EMBLEM_SHADOW := Color("#A95C20")
const EMBLEM_LIGHT := Color("#FFF0A0")
const GLINT := Color("#FFF6CB")


func _draw() -> void:
	var radius: float = maxf(coin_radius, 16.0)

	draw_circle(Vector2(2.0, 4.0), radius + 2.0, DROP_SHADOW)
	draw_circle(Vector2.ZERO, radius + 2.0, OUTLINE)
	draw_circle(Vector2.ZERO, radius, RIM_DARK)
	draw_circle(Vector2(-1.0, -1.0), radius - 3.0, RIM_LIGHT)
	draw_circle(Vector2(-1.5, -2.0), radius - 6.0, FACE_BASE)

	draw_colored_polygon(
		_make_sector(Vector2(-1.5, -2.0), radius - 7.0, 0.18, PI - 0.18, 28),
		FACE_SHADOW
	)
	draw_circle(Vector2(-2.0, -2.5), radius - 10.0, FACE_LIGHT)
	draw_arc(
		Vector2(-2.0, -2.5),
		radius - 10.0,
		deg_to_rad(8.0),
		deg_to_rad(172.0),
		28,
		Color("#D48A29"),
		1.8,
		true
	)

	var diamond_shadow := PackedVector2Array([
		Vector2(0.0, -radius * 0.48) + Vector2(1.5, 2.5),
		Vector2(radius * 0.37, 0.0) + Vector2(1.5, 2.5),
		Vector2(0.0, radius * 0.48) + Vector2(1.5, 2.5),
		Vector2(-radius * 0.37, 0.0) + Vector2(1.5, 2.5),
	])
	draw_colored_polygon(diamond_shadow, EMBLEM_SHADOW)

	var diamond := PackedVector2Array([
		Vector2(0.0, -radius * 0.48),
		Vector2(radius * 0.34, -1.0),
		Vector2(0.0, radius * 0.42),
		Vector2(-radius * 0.34, -1.0),
	])
	draw_colored_polygon(diamond, EMBLEM_LIGHT)
	draw_polyline(
		PackedVector2Array([
			diamond[0],
			diamond[1],
			diamond[2],
			diamond[3],
			diamond[0],
		]),
		Color("#B56A25"),
		1.8,
		true
	)
	draw_line(
		Vector2(0.0, -radius * 0.43),
		Vector2(0.0, radius * 0.34),
		Color("#E8A33D"),
		1.5,
		true
	)

	draw_arc(
		Vector2.ZERO,
		radius - 3.5,
		deg_to_rad(205.0),
		deg_to_rad(285.0),
		18,
		GLINT,
		3.0,
		true
	)
	draw_circle(
		Vector2(-radius * 0.31, -radius * 0.43),
		radius * 0.075,
		Color("#FFFFFF")
	)
	draw_arc(Vector2.ZERO, radius + 1.0, 0.0, TAU, 48, OUTLINE, 3.2, true)


func _make_sector(
	center: Vector2,
	radius: float,
	start_angle: float,
	end_angle: float,
	segments: int
) -> PackedVector2Array:
	var points := PackedVector2Array()
	points.append(center)
	for index in range(segments + 1):
		var t: float = float(index) / float(segments)
		var angle: float = lerpf(start_angle, end_angle, t)
		points.append(center + Vector2(cos(angle), sin(angle)) * radius)
	return points
