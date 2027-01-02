extends "res://scripts/hazards/hazard_base.gd"
## A living-looking energy bloom rooted into the platform deck.
## Its petals flare open briefly, turning part of the landing surface into a
## fast, readable danger zone.

@export_range(1.0, 3.0, 0.05) var cycle_duration: float = 1.65
@export_range(0.15, 0.5, 0.01) var warning_duration: float = 0.24
@export_range(0.2, 0.55, 0.01) var active_duration: float = 0.34
@export_range(350.0, 1100.0, 10.0) var horizontal_impulse: float = 780.0
@export_range(500.0, 1500.0, 10.0) var downward_impulse: float = 1120.0

@onready var _danger_area: Area2D = $DangerArea

var _clock: float = 0.0
var _warning: bool = false
var _active: bool = false
var _openness: float = 0.25
var _pulse: float = 0.0


func _ready() -> void:
	_danger_area.body_entered.connect(_on_body_entered)
	_danger_area.monitoring = false
	queue_redraw()


func _on_hazard_activated() -> void:
	# Resume the phase machine from a non-active state after platform reactivation.
	_active = false
	_danger_area.monitoring = false


func _process(delta: float) -> void:
	_clock += delta
	var cycle: float = maxf(cycle_duration, 0.1)
	var phase: float = fposmod(_clock, cycle)
	var active_start: float = cycle - active_duration
	var warning_start: float = active_start - warning_duration

	_warning = phase >= warning_start
	var next_active: bool = phase >= active_start
	if next_active != _active:
		_active = next_active
		_danger_area.monitoring = _active

	var pulse_speed: float = 2.8
	if _warning:
		pulse_speed = 10.0
	if _active:
		pulse_speed = 17.0
	_pulse = 0.5 + 0.5 * sin(_clock * pulse_speed)
	var target_openness: float = 0.30
	if _warning:
		target_openness = 0.72 + _pulse * 0.14
	if _active:
		target_openness = 1.12
	_openness = lerpf(_openness, target_openness, 1.0 - exp(-18.0 * delta))
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if not _active or not body.has_method("apply_hazard_impulse"):
		return

	var side: float = signf(body.global_position.x - global_position.x)
	if absf(side) < 0.1:
		side = 1.0
	apply_impulse(body, Vector2(side * horizontal_impulse, downward_impulse))


func _draw() -> void:
	# The lower crown is deliberately buried into the platform's top edge.
	_draw_ellipse(Vector2(0.0, 21.0), Vector2(34.0, 12.0), Color(0.19, 0.08, 0.36, 0.95))
	_draw_ellipse(Vector2(0.0, 15.0), Vector2(27.0, 9.0), Color("#5A3D91"))
	draw_line(Vector2(-28.0, 13.0), Vector2(28.0, 13.0), Color("#9C7BE1"), 4.0, true)

	var halo_alpha: float = 0.10
	if _warning:
		halo_alpha = 0.18 + _pulse * 0.12
	if _active:
		halo_alpha = 0.25 + _pulse * 0.15
	draw_circle(Vector2.ZERO, 53.0 + _pulse * 5.0, Color(0.48, 0.18, 0.86, halo_alpha))

	# Five broad, rounded petals grow out from the central crown.
	for i in range(5):
		var angle: float = -PI * 0.5 + float(i) * TAU / 5.0
		_draw_petal(angle, 25.0 + _openness * 30.0)

	# Soft side leaves make the bloom visibly merge into the platform surface.
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-5.0, 11.0), Vector2(-35.0, 18.0),
			Vector2(-25.0, 4.0), Vector2(-7.0, 0.0)
		]),
		Color("#6954A7")
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(5.0, 11.0), Vector2(35.0, 18.0),
			Vector2(25.0, 4.0), Vector2(7.0, 0.0)
		]),
		Color("#6954A7")
	)

	var core_color: Color = Color("#65EAF3")
	if _warning:
		core_color = Color("#FFB08E")
	if _active:
		core_color = Color("#FFF0BC")
	draw_circle(Vector2(0.0, -2.0), 19.0, Color("#24183F"))
	draw_circle(Vector2(0.0, -3.0), 13.0, core_color)
	draw_circle(Vector2(-4.0, -7.0), 4.2, Color("#FFFFFF"))


func _draw_petal(angle: float, reach: float) -> void:
	var direction := Vector2.RIGHT.rotated(angle)
	var side := direction.rotated(PI * 0.5)
	var base := direction * 7.0
	var tip := direction * reach
	var points := PackedVector2Array([
		base - side * 11.0,
		direction * (reach * 0.64) - side * 13.0,
		tip,
		direction * (reach * 0.64) + side * 13.0,
		base + side * 11.0
	])
	draw_colored_polygon(points, Color("#332052"))
	draw_colored_polygon(
		PackedVector2Array([
			base - side * 7.0,
			direction * (reach * 0.62) - side * 8.0,
			tip - direction * 4.0,
			direction * (reach * 0.62) + side * 8.0,
			base + side * 7.0
		]),
		Color("#9275D4")
	)
	draw_line(base, tip * 0.72, Color("#B69AEF"), 4.0, true)
	draw_circle(tip, 8.0, Color("#F18CA8") if _active else Color("#7A68C5"))


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(25):
		var angle: float = TAU * float(i) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
