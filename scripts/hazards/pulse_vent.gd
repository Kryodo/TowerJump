extends Area2D
## Timed landing hazard. Its visual cycle is deliberately readable:
## calm -> warm warning -> bright pulse -> calm.
## Cartoon-arcade styling is drawn directly in Godot so it stays crisp at gameplay scale.

@export_range(1.5, 5.0, 0.1) var cycle_duration: float = 2.8
@export_range(0.2, 1.2, 0.05) var warning_duration: float = 0.72
@export_range(0.1, 0.8, 0.05) var active_duration: float = 0.38
@export_range(0.0, 3.0, 0.05) var phase_offset: float = 0.98
@export var push_direction: Vector2 = Vector2(0.75, -0.65)
@export_range(100.0, 1000.0, 10.0) var push_strength: float = 540.0

var _clock: float = 0.0
var _active: bool = false
var _warning: bool = false
var _pulse: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	var cycle: float = maxf(cycle_duration, 0.1)
	var phase: float = fposmod(_clock + phase_offset, cycle)
	var active_start: float = maxf(cycle - active_duration, 0.0)
	var warning_start: float = maxf(cycle - warning_duration, 0.0)

	_active = phase >= active_start
	_warning = phase >= warning_start and not _active
	if _active:
		_pulse = 0.5 + 0.5 * sin(_clock * 14.0)
	elif _warning:
		_pulse = 0.5 + 0.5 * sin(_clock * 8.0)
	else:
		_pulse = 0.5 + 0.5 * sin(_clock * 2.2)

	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if not _active or not body.has_method("apply_hazard_impulse"):
		return

	var direction: Vector2 = push_direction.normalized()
	if direction.length_squared() < 0.01:
		direction = Vector2.UP
	body.call("apply_hazard_impulse", direction * push_strength)


func _draw() -> void:
	var core_y: float = sin(_clock * 2.2) * 1.5
	var glow_strength: float = 0.12
	if _warning:
		glow_strength = 0.22 + _pulse * 0.12
	elif _active:
		glow_strength = 0.30 + _pulse * 0.18

	# Soft glow and a broad, rounded housing; no hard mechanical outlines.
	draw_circle(Vector2(0, 5), 46.0, Color(0.25, 0.10, 0.55, glow_strength))
	draw_circle(Vector2(0, 7), 36.0, Color("#15112C"))
	draw_circle(Vector2(0, 3), 31.0, Color("#302052"))
	draw_arc(Vector2(0, 3), 30.0, 0.12, TAU - 0.12, 48, Color("#8C75D8"), 4.0, true)

	# Small sculpted side fins make the device feel playful rather than industrial.
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-29, 0), Vector2(-39, -9), Vector2(-36, 8), Vector2(-25, 14)
		]),
		Color("#6950AA")
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(29, 0), Vector2(39, -9), Vector2(36, 8), Vector2(25, 14)
		]),
		Color("#6950AA")
	)

	# The central energy well changes colour and intensity as the pulse charges.
	var core_color: Color = Color("#58DDF2")
	if _warning:
		core_color = Color("#FF9A83")
	elif _active:
		core_color = Color("#FFF0B0")

	draw_circle(Vector2(0, core_y), 21.0, Color(0.12, 0.78, 0.94, 0.12 + glow_strength))
	draw_circle(Vector2(0, core_y), 15.0, Color("#201C48"))
	draw_circle(Vector2(0, core_y), 10.5, core_color)
	draw_circle(Vector2(-3.5, core_y - 4.0), 3.2, Color("#FFFFFF"))

	# Expanding rings and short rays communicate the active window at a glance.
	if _warning or _active:
		var ring_radius: float = 37.0 + _pulse * (15.0 if _active else 7.0)
		var ring_color: Color = Color("#FF987E") if _warning else Color("#78F4FF")
		draw_arc(Vector2.ZERO, ring_radius, 0.0, TAU, 48, ring_color, 3.5, true)

	if _active:
		for i in range(8):
			var angle: float = TAU * float(i) / 8.0
			var start: Vector2 = Vector2.from_angle(angle) * 30.0
			var finish: Vector2 = Vector2.from_angle(angle) * 48.0
			draw_line(start, finish, Color("#86F7FF"), 3.2, true)
