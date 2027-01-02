extends "res://scripts/hazards/hazard_base.gd"
## A mobile, dimensional plasma creature. It stalks ahead of the player,
## telegraphs one of two attacks, fires, then changes its orbit before attacking again.

enum AttackState {
	STALK,
	TELEGRAPH,
	RECOVER,
}

enum AttackPattern {
	NEEDLE,
	FAN,
}

@export var projectile_scene: PackedScene
@export_range(0.4, 1.8, 0.05) var initial_delay: float = 0.9
@export_range(0.9, 2.6, 0.05) var attack_interval_min: float = 1.25
@export_range(1.0, 3.0, 0.05) var attack_interval_max: float = 1.75
@export_range(0.28, 0.72, 0.02) var telegraph_duration: float = 0.48
@export_range(0.3, 0.9, 0.05) var recovery_duration: float = 0.54
@export_range(650.0, 1500.0, 10.0) var needle_speed: float = 1080.0
@export_range(550.0, 1200.0, 10.0) var fan_speed: float = 850.0
@export_range(8.0, 24.0, 1.0) var fan_spread_degrees: float = 15.0
@export_range(0.05, 0.45, 0.01) var prediction_lead: float = 0.22
@export_range(170.0, 340.0, 5.0) var orbit_radius_x: float = 245.0
@export_range(80.0, 220.0, 5.0) var orbit_radius_y: float = 138.0
@export_range(100.0, 260.0, 5.0) var orbit_height: float = 185.0
@export_range(160.0, 620.0, 10.0) var pursuit_speed: float = 440.0
@export_range(1.0, 6.0, 0.1) var pursuit_stiffness: float = 3.1
@export_range(1.0, 7.0, 0.1) var pursuit_damping: float = 2.4
@export_range(750.0, 1450.0, 25.0) var activation_distance: float = 1180.0

var _clock: float = 0.0
var _state: AttackState = AttackState.STALK
var _attack_pattern: AttackPattern = AttackPattern.NEEDLE
var _attack_number: int = 0
var _state_timer: float = 0.0
var _cooldown: float = 0.9
var _velocity: Vector2 = Vector2.ZERO
var _locked_direction: Vector2 = Vector2.RIGHT
var _locked_target: Vector2 = Vector2.ZERO
var _active_player: CharacterBody2D
var _orbit_phase: float = 0.0
var _facing_sign: float = 1.0


func _ready() -> void:
	_cooldown = initial_delay
	_orbit_phase = randf_range(0.0, TAU)
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	_active_player = get_tree().get_first_node_in_group("player_ball") as CharacterBody2D
	if _active_player == null:
		_velocity = _velocity.move_toward(Vector2.ZERO, pursuit_speed * delta)
		queue_redraw()
		return

	if global_position.distance_to(_active_player.global_position) > activation_distance:
		_state = AttackState.STALK
		_cooldown = initial_delay
		_velocity = Vector2.ZERO
		queue_redraw()
		return

	_update_pursuit(delta)
	if _state == AttackState.TELEGRAPH:
		# Keep the visual lane aimed at the locked world point while the Wisp drifts.
		var adjusted_aim: Vector2 = _locked_target - global_position
		if adjusted_aim.length_squared() > 0.01:
			_locked_direction = adjusted_aim.normalized()
	match _state:
		AttackState.STALK:
			_cooldown -= delta
			if _cooldown <= 0.0:
				_begin_attack()
		AttackState.TELEGRAPH:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_fire_attack()
				# Break the old orbit and reposition to the opposite flank during recovery.
				_orbit_phase += PI * 0.82
				_state = AttackState.RECOVER
				_state_timer = recovery_duration
		AttackState.RECOVER:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = AttackState.STALK
				_cooldown = randf_range(
					minf(attack_interval_min, attack_interval_max),
					maxf(attack_interval_min, attack_interval_max)
				)

	queue_redraw()


func _update_pursuit(delta: float) -> void:
	_orbit_phase += delta * 0.82
	var orbit_x: float = cos(_orbit_phase) * orbit_radius_x
	var orbit_y: float = sin(_orbit_phase * 1.13) * orbit_radius_y
	var desired := _active_player.global_position + Vector2(
		orbit_x,
		-orbit_height + orbit_y
	)

	var camera := get_viewport().get_camera_2d()
	if camera != null:
		var visible_size: Vector2 = get_viewport_rect().size / Vector2(
			maxf(camera.zoom.x, 0.001),
			maxf(camera.zoom.y, 0.001)
		)
		var camera_center: Vector2 = camera.get_screen_center_position()
		var view_rect := Rect2(camera_center - visible_size * 0.5, visible_size)
		desired.x = clampf(
			desired.x,
			view_rect.position.x + 82.0,
			view_rect.end.x - 82.0
		)
		desired.y = clampf(
			desired.y,
			view_rect.position.y + 110.0,
			view_rect.end.y - 130.0
		)

	var acceleration: Vector2 = (
		(desired - global_position) * pursuit_stiffness
		- _velocity * pursuit_damping
	)
	_velocity += acceleration * delta
	_velocity = _velocity.limit_length(pursuit_speed)
	global_position += _velocity * delta
	if absf(_velocity.x) > 12.0:
		_facing_sign = signf(_velocity.x)


func _begin_attack() -> void:
	_attack_pattern = (
		AttackPattern.NEEDLE
		if _attack_number % 2 == 0
		else AttackPattern.FAN
	)
	_attack_number += 1

	var lead: float = prediction_lead
	if _attack_pattern == AttackPattern.FAN:
		lead *= 0.65
	_locked_target = _active_player.global_position + _active_player.velocity * lead
	var toward_target: Vector2 = _locked_target - global_position
	if toward_target.length_squared() > 0.01:
		_locked_direction = toward_target.normalized()

	_state = AttackState.TELEGRAPH
	_state_timer = telegraph_duration
	queue_redraw()


func _fire_attack() -> void:
	if projectile_scene == null or not is_inside_tree():
		return
	var director: Node = get_parent()
	if director == null or not director.has_method("spawn_projectile"):
		push_warning("InterceptorWisp: parent must provide HazardDirector.spawn_projectile().")
		return

	if _attack_pattern == AttackPattern.NEEDLE:
		_spawn_shot(director, _locked_direction, needle_speed)
	else:
		var spread: float = deg_to_rad(fan_spread_degrees)
		_spawn_shot(director, _locked_direction.rotated(-spread), fan_speed)
		_spawn_shot(director, _locked_direction, fan_speed * 1.06)
		_spawn_shot(director, _locked_direction.rotated(spread), fan_speed)


func _spawn_shot(director: Node, direction: Vector2, shot_speed: float) -> void:
	director.call(
		"spawn_projectile",
		projectile_scene,
		global_position + direction.normalized() * 48.0,
		direction.normalized(),
		shot_speed
	)


func _draw() -> void:
	var bob: float = sin(_clock * 4.4) * 5.0
	var tilt: float = clampf(_velocity.x / maxf(pursuit_speed, 1.0), -1.0, 1.0) * 0.20
	var pulse: float = 0.5 + 0.5 * sin(_clock * 4.8)
	var shell_scale := Vector2(
		1.0 + sin(_clock * 3.1) * 0.025,
		1.0 - sin(_clock * 3.1) * 0.025
	)

	# Layered halo and trailing wake give the body depth against the dark world.
	_draw_ellipse(Vector2(0.0, bob + 4.0), Vector2(71.0, 57.0), Color(0.25, 0.10, 0.62, 0.10))
	_draw_ellipse(Vector2(-6.0, bob + 12.0), Vector2(59.0, 41.0), Color(0.04, 0.82, 0.94, 0.075))
	var wake := PackedVector2Array()
	for i in range(10):
		var t: float = float(i) / 9.0
		var x: float = lerpf(-24.0, -104.0, t) * _facing_sign
		var wave: float = sin(_clock * 5.5 - t * 5.7) * (4.0 + t * 8.0)
		wake.append(Vector2(x, bob + wave))
	draw_polyline(wake, Color(0.30, 0.18, 0.72, 0.24), 22.0, true)
	draw_polyline(wake, Color(0.30, 0.88, 1.0, 0.32), 5.0, true)

	draw_set_transform(
		Vector2(0.0, bob),
		tilt,
		Vector2(shell_scale.x * _facing_sign, shell_scale.y)
	)

	# Rear fins are layered like soft, curved membranes rather than flat spikes.
	_draw_membrane(
		PackedVector2Array([
			Vector2(-19.0, -7.0), Vector2(-70.0, -47.0),
			Vector2(-58.0, -9.0), Vector2(-83.0, 16.0),
			Vector2(-34.0, 25.0)
		]),
		PackedVector2Array([
			Vector2(-20.0, -4.0), Vector2(-61.0, -35.0),
			Vector2(-49.0, -7.0), Vector2(-71.0, 12.0),
			Vector2(-34.0, 18.0)
		]),
		Color("#35245F"),
		Color("#8266C8")
	)
	_draw_membrane(
		PackedVector2Array([
			Vector2(-17.0, 9.0), Vector2(-64.0, 51.0),
			Vector2(-53.0, 18.0), Vector2(-76.0, -1.0),
			Vector2(-32.0, -22.0)
		]),
		PackedVector2Array([
			Vector2(-19.0, 8.0), Vector2(-56.0, 40.0),
			Vector2(-47.0, 16.0), Vector2(-66.0, 0.0),
			Vector2(-32.0, -15.0)
		]),
		Color("#2D2055"),
		Color("#7057B8")
	)

	# The body is a sculpted, asymmetric shell with a dark underside and a
	# broad lavender crown highlight. No face or hard mechanical seams.
	_draw_ellipse(Vector2(3.0, 11.0), Vector2(47.0, 36.0), Color("#17122F"))
	_draw_ellipse(Vector2(1.0, 1.0), Vector2(43.0, 34.0), Color("#40316F"))
	_draw_ellipse(Vector2(7.0, -8.0), Vector2(33.0, 24.0), Color("#7966BC"))
	_draw_ellipse(Vector2(11.0, -14.0), Vector2(23.0, 15.0), Color("#9C89DA"))
	_draw_ellipse(Vector2(10.0, 18.0), Vector2(35.0, 20.0), Color("#29224F"))

	# A luminous internal current wraps around the central plasma heart.
	_draw_ellipse(Vector2(10.0, 2.0), Vector2(24.0, 25.0), Color("#1C244F"))
	draw_arc(Vector2(8.0, 2.0), 24.0, -1.15, 2.55, 42, Color("#65EAF3"), 5.0, true)
	draw_arc(Vector2(9.0, 3.0), 17.0, -0.9 + pulse * 0.18, 2.0 + pulse * 0.18, 36, Color("#BBA4F5"), 3.0, true)
	_draw_ellipse(Vector2(13.0, 0.0), Vector2(13.0, 17.0), Color("#42CFE6"))
	_draw_ellipse(Vector2(10.0, -6.0), Vector2(8.0, 10.0), Color("#E5FFFF"))
	_draw_ellipse(Vector2(7.0, -10.0), Vector2(3.8, 5.0), Color("#FFFFFF"))

	# Two short energy feelers flex independently, with coral tips.
	for side in [-1.0, 1.0]:
		var feeler := PackedVector2Array()
		for i in range(7):
			var t: float = float(i) / 6.0
			var base := Vector2(23.0, side * 13.0)
			var tip := Vector2(61.0 + sin(_clock * 5.0 + side) * 7.0, side * 33.0)
			var point: Vector2 = base.lerp(tip, t)
			point.y += sin(t * PI + _clock * 4.0 + side) * 5.0
			feeler.append(point)
		draw_polyline(feeler, Color("#33235D"), 9.0, true)
		draw_polyline(feeler, Color("#9A83DC"), 4.0, true)
		draw_circle(feeler[-1], 6.0, Color("#F18CA8"))
		draw_circle(feeler[-1] + Vector2(-2.0, -2.0), 2.0, Color("#FFE1D6"))

	# Floating energy motes orbit the shell at different depths.
	for i in range(3):
		var angle: float = _clock * (0.65 + float(i) * 0.13) + float(i) * TAU / 3.0
		var mote_position := Vector2(cos(angle) * 57.0, sin(angle) * 36.0)
		_draw_ellipse(mote_position + Vector2(1.5, 2.0), Vector2(6.5, 8.0), Color(0.06, 0.05, 0.16, 0.72))
		_draw_ellipse(mote_position, Vector2(4.0, 5.5), Color("#70EAF2"))
		draw_circle(mote_position + Vector2(-1.0, -2.0), 1.8, Color.WHITE)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _state == AttackState.TELEGRAPH:
		_draw_attack_telegraph()
	elif _state == AttackState.RECOVER:
		var recovery_pulse: float = 0.5 + 0.5 * sin(_clock * 15.0)
		draw_arc(Vector2(0.0, bob), 62.0 + recovery_pulse * 5.0, 0.0, TAU, 48, Color(0.40, 0.88, 1.0, 0.34), 3.0, true)


func _draw_attack_telegraph() -> void:
	var remaining_ratio: float = clampf(_state_timer / maxf(telegraph_duration, 0.01), 0.0, 1.0)
	var charge: float = 1.0 - remaining_ratio
	var pulse: float = 0.5 + 0.5 * sin(_clock * 18.0)
	var aim_length: float = 235.0
	var aim_color := Color(1.0, 0.52, 0.43, 0.18 + pulse * 0.20)

	if _attack_pattern == AttackPattern.NEEDLE:
		draw_line(_locked_direction * 54.0, _locked_direction * aim_length, aim_color, 5.0 + charge * 4.0, true)
		draw_arc(_locked_direction * aim_length, 13.0 + pulse * 5.0, 0.0, TAU, 32, Color("#FFD0B6"), 3.0, true)
	else:
		var spread: float = deg_to_rad(fan_spread_degrees)
		for angle_offset in [-spread, 0.0, spread]:
			var direction: Vector2 = _locked_direction.rotated(angle_offset)
			draw_line(direction * 54.0, direction * aim_length, Color(1.0, 0.58, 0.46, 0.20 + pulse * 0.17), 4.0, true)
			draw_arc(direction * aim_length, 8.0 + pulse * 3.0, 0.0, TAU, 24, Color("#FFD4B9"), 2.0, true)

	draw_arc(Vector2.ZERO, 52.0 + charge * 7.0, 0.0, TAU, 40, Color(1.0, 0.52, 0.43, 0.30 + pulse * 0.25), 3.0, true)


func _draw_membrane(
	outer_points: PackedVector2Array,
	inner_points: PackedVector2Array,
	base_color: Color,
	highlight_color: Color
) -> void:
	draw_colored_polygon(outer_points, base_color)
	draw_colored_polygon(inner_points, highlight_color)
	draw_polyline(inner_points, Color(0.76, 0.68, 0.96, 0.45), 2.0, true)


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(33):
		var angle: float = TAU * float(i) / 32.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
