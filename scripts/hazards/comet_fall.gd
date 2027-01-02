extends "res://scripts/hazards/hazard_base.gd"
## Camera-aware global comet event.
## It selects a visible platform ahead of the player, attaches its warning
## visually to that platform, enters from beyond the viewport, then detonates
## with a short knockback window and a dimensional burst.

enum EventState {
	WAITING,
	WARNING,
	INBOUND,
	IMPACT,
	RECOVERY,
}

@export_range(700.0, 1900.0, 50.0) var activation_distance: float = 1280.0
@export_range(1.0, 5.0, 0.1) var initial_delay: float = 1.8
@export_range(3.0, 10.0, 0.25) var repeat_interval: float = 5.8
@export_range(0.65, 1.5, 0.05) var warning_duration: float = 1.05
@export_range(0.38, 0.9, 0.02) var flight_duration: float = 0.62
@export_range(0.35, 0.9, 0.05) var impact_duration: float = 0.56
@export_range(0.35, 1.1, 0.05) var recovery_duration: float = 0.72
@export_range(65.0, 125.0, 5.0) var impact_radius: float = 94.0
@export_range(750.0, 1600.0, 25.0) var impact_horizontal_impulse: float = 1180.0
@export_range(900.0, 1800.0, 25.0) var impact_downward_impulse: float = 1420.0
@export_range(120.0, 240.0, 10.0) var warning_lane_height: float = 190.0

@onready var _impact_area: Area2D = $ImpactArea
@onready var _impact_shape: CollisionShape2D = $ImpactArea/CollisionShape2D

var _state: EventState = EventState.WAITING
var _clock: float = 0.0
var _state_timer: float = 0.0
var _cooldown: float = 1.8
var _target_platform: Node2D
var _target_generation: int = -1
var _target_local_offset: Vector2 = Vector2.ZERO
var _target_world_position: Vector2 = Vector2.ZERO
var _entry_position: Vector2 = Vector2.ZERO
var _control_a: Vector2 = Vector2.ZERO
var _control_b: Vector2 = Vector2.ZERO
var _comet_world_position: Vector2 = Vector2.ZERO
var _flight_direction: Vector2 = Vector2.DOWN
var _flight_progress: float = 0.0
var _impact_world_position: Vector2 = Vector2.ZERO
var _impact_hit: bool = false
var _fragments: Array[Dictionary] = []


func _ready() -> void:
	_cooldown = initial_delay
	var circle := _impact_shape.shape as CircleShape2D
	if circle != null:
		circle.radius = impact_radius
	_impact_area.body_entered.connect(_on_impact_body_entered)
	_impact_area.monitoring = false
	queue_redraw()


func _on_hazard_activated() -> void:
	_state = EventState.WAITING
	_cooldown = initial_delay
	_state_timer = 0.0
	_target_platform = null
	_target_generation = -1
	_impact_hit = false
	_fragments.clear()
	_impact_area.set_deferred("monitoring", false)


func _on_hazard_deactivated() -> void:
	_impact_area.set_deferred("monitoring", false)
	_target_platform = null
	_fragments.clear()


func _process(delta: float) -> void:
	if not is_hazard_active():
		return
	_clock += delta

	var player := get_tree().get_first_node_in_group("player_ball") as Node2D
	var camera := get_viewport().get_camera_2d()
	if player == null or camera == null:
		queue_redraw()
		return
	# The event is anchored to its course/world spawn region. It does not fire
	# at the start of the test; it activates only as the player reaches this zone.
	if global_position.distance_to(player.global_position) > activation_distance:
		if _state != EventState.WAITING:
			_cancel_event()
		else:
			_cooldown = initial_delay
		queue_redraw()
		return

	match _state:
		EventState.WAITING:
			_cooldown -= delta
			if _cooldown <= 0.0:
				_begin_warning(player, camera)
		EventState.WARNING:
			if not _refresh_target_position():
				_cancel_event()
			else:
				_state_timer -= delta
				if _state_timer <= 0.0:
					_begin_inbound(camera)
		EventState.INBOUND:
			if not _refresh_target_position():
				_cancel_event()
			else:
				_update_inbound(delta)
		EventState.IMPACT:
			_update_impact(delta)
		EventState.RECOVERY:
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = EventState.WAITING
				_cooldown = repeat_interval
				_target_platform = null

	queue_redraw()


func _begin_warning(player: Node2D, camera: Camera2D) -> void:
	var viewport_rect: Rect2 = _camera_world_rect(camera)
	var best_platform: Node2D
	var best_score: float = INF

	for candidate in get_tree().get_nodes_in_group("platforms"):
		var platform := candidate as Node2D
		if platform == null or not is_instance_valid(platform) or not platform.visible:
			continue
		if platform.is_queued_for_deletion() or not platform.has_method("half_width"):
			continue
		var target_y: float = platform.global_position.y - float(platform.get("height")) * 0.5 - 4.0
		# Only platforms ahead of the player's current climb and inside the camera.
		if target_y >= player.global_position.y - 55.0:
			continue
		if target_y < viewport_rect.position.y + 70.0 or target_y > viewport_rect.end.y - 100.0:
			continue
		var half_width: float = float(platform.call("half_width"))
		if platform.global_position.x + half_width < viewport_rect.position.x + 35.0:
			continue
		if platform.global_position.x - half_width > viewport_rect.end.x - 35.0:
			continue
		var score: float = (
			absf(player.global_position.y - target_y)
			+ absf(player.global_position.x - platform.global_position.x) * 0.12
		)
		if score < best_score:
			best_score = score
			best_platform = platform

	if best_platform == null:
		_cooldown = 0.9
		return

	_target_platform = best_platform
	_target_generation = int(best_platform.get("spawn_generation"))
	var safe_offset_x: float = maxf(float(best_platform.call("half_width")) * 0.24, 0.0)
	_target_local_offset = Vector2(
		randf_range(-safe_offset_x, safe_offset_x),
		-float(best_platform.get("height")) * 0.5 - 4.0
	)
	_refresh_target_position()
	_state = EventState.WARNING
	_state_timer = warning_duration
	_impact_hit = false
	_fragments.clear()


func _refresh_target_position() -> bool:
	if _target_platform == null or not is_instance_valid(_target_platform):
		return false
	if _target_platform.is_queued_for_deletion() or not _target_platform.visible:
		return false
	if int(_target_platform.get("spawn_generation")) != _target_generation:
		return false
	_target_world_position = _target_platform.to_global(_target_local_offset)
	return true


func _begin_inbound(camera: Camera2D) -> void:
	var viewport_rect: Rect2 = _camera_world_rect(camera)
	var side: float = -1.0 if randf() < 0.5 else 1.0
	# The entry point is always outside the visible horizontal camera bounds.
	_entry_position = Vector2(
		viewport_rect.get_center().x + side * (viewport_rect.size.x * 0.5 + 150.0),
		_target_world_position.y - randf_range(270.0, 350.0)
	)
	_control_a = _entry_position + Vector2(-side * 170.0, 110.0)
	_control_b = _target_world_position + Vector2(side * 125.0, -190.0)
	_comet_world_position = _entry_position
	_flight_direction = (_target_world_position - _entry_position).normalized()
	_flight_progress = 0.0
	_state = EventState.INBOUND


func _update_inbound(delta: float) -> void:
	_flight_progress = minf(_flight_progress + delta / maxf(flight_duration, 0.01), 1.0)
	_control_b = _target_world_position + Vector2(
		_sign_nonzero(_entry_position.x - _target_world_position.x) * 125.0,
		-190.0
	)
	var previous_position: Vector2 = _comet_world_position
	_comet_world_position = _cubic_bezier(
		_entry_position,
		_control_a,
		_control_b,
		_target_world_position,
		_flight_progress
	)
	var look_ahead: float = minf(_flight_progress + 0.018, 1.0)
	var next_position: Vector2 = _cubic_bezier(
		_entry_position,
		_control_a,
		_control_b,
		_target_world_position,
		look_ahead
	)
	var direction: Vector2 = next_position - previous_position
	if direction.length_squared() > 0.01:
		_flight_direction = direction.normalized()

	if _flight_progress >= 1.0:
		_start_impact()


func _start_impact() -> void:
	_impact_world_position = _target_world_position
	_comet_world_position = _impact_world_position
	_state = EventState.IMPACT
	_state_timer = 0.0
	_impact_hit = false
	_impact_area.global_position = _impact_world_position
	_impact_area.set_deferred("monitoring", true)
	_create_impact_fragments()


func _update_impact(delta: float) -> void:
	_state_timer += delta
	for i in range(_fragments.size()):
		var fragment: Dictionary = _fragments[i]
		var position: Vector2 = fragment["position"]
		var velocity: Vector2 = fragment["velocity"]
		var life: float = float(fragment["life"]) - delta
		position += velocity * delta
		velocity *= exp(-3.4 * delta)
		fragment["position"] = position
		fragment["velocity"] = velocity
		fragment["life"] = life
		_fragments[i] = fragment

	if _state_timer >= 0.20:
		_impact_area.set_deferred("monitoring", false)
	if _state_timer >= impact_duration:
		_impact_area.set_deferred("monitoring", false)
		_state = EventState.RECOVERY
		_state_timer = recovery_duration


func _on_impact_body_entered(body: Node2D) -> void:
	if _state != EventState.IMPACT or _impact_hit:
		return
	if not body.is_in_group("player_ball"):
		return
	_impact_hit = true
	var side: float = signf(body.global_position.x - _impact_world_position.x)
	if absf(side) < 0.1:
		side = 1.0
	var impulse := Vector2(side * impact_horizontal_impulse, impact_downward_impulse)
	apply_impulse(body, impulse)


func _create_impact_fragments() -> void:
	_fragments.clear()
	for i in range(14):
		var angle: float = TAU * float(i) / 14.0 + randf_range(-0.12, 0.12)
		var velocity := Vector2.from_angle(angle) * randf_range(190.0, 430.0)
		_fragments.append({
			"position": Vector2.ZERO,
			"velocity": velocity,
			"life": randf_range(0.34, 0.62),
			"max_life": 0.62,
			"size": randf_range(3.0, 7.0),
		})
	queue_redraw()


func _cancel_event() -> void:
	_impact_area.set_deferred("monitoring", false)
	_state = EventState.WAITING
	_cooldown = 1.1
	_target_platform = null
	_fragments.clear()


func _camera_world_rect(camera: Camera2D) -> Rect2:
	var visible_size: Vector2 = get_viewport_rect().size / Vector2(
		maxf(camera.zoom.x, 0.001),
		maxf(camera.zoom.y, 0.001)
	)
	return Rect2(
		camera.get_screen_center_position() - visible_size * 0.5,
		visible_size
	)


func _cubic_bezier(a: Vector2, b: Vector2, c: Vector2, d: Vector2, t: float) -> Vector2:
	var inverse_t: float = 1.0 - t
	return (
		a * inverse_t * inverse_t * inverse_t
		+ b * 3.0 * inverse_t * inverse_t * t
		+ c * 3.0 * inverse_t * t * t
		+ d * t * t * t
	)


func _sign_nonzero(value: float) -> float:
	return -1.0 if value < 0.0 else 1.0


func _draw() -> void:
	if _state == EventState.WAITING:
		return

	var draw_target: Vector2 = (
		_impact_world_position
		if _state == EventState.IMPACT or _state == EventState.RECOVERY
		else _target_world_position
	)
	var marker: Vector2 = to_local(draw_target)
	if _state == EventState.WARNING or _state == EventState.INBOUND:
		_draw_platform_warning(marker)

	if _state == EventState.INBOUND:
		_draw_comet(to_local(_comet_world_position), _flight_direction.angle())
	elif _state == EventState.IMPACT:
		_draw_impact(to_local(_impact_world_position))
	elif _state == EventState.RECOVERY:
		var recovery: float = clampf(_state_timer / maxf(recovery_duration, 0.01), 0.0, 1.0)
		draw_arc(marker, lerpf(118.0, 166.0, 1.0 - recovery), 0.0, TAU, 56, Color(1.0, 0.42, 0.25, 0.26 * recovery), 3.0, true)


func _draw_platform_warning(center: Vector2) -> void:
	var pulse: float = 0.5 + 0.5 * sin(_clock * 17.0)
	var progress: float = 0.0
	if _state == EventState.WARNING:
		progress = 1.0 - clampf(_state_timer / maxf(warning_duration, 0.01), 0.0, 1.0)
	else:
		progress = 1.0

	# Broad platform-anchored target with an inner reticle and a clear descent lane.
	draw_circle(center + Vector2(0.0, 4.0), 71.0, Color(0.94, 0.22, 0.18, 0.09 + pulse * 0.08))
	draw_arc(center, 48.0 + pulse * 8.0, 0.0, TAU, 56, Color(1.0, 0.47, 0.31, 0.58 + pulse * 0.22), 4.5, true)
	draw_arc(center, 27.0 + progress * 4.0, 0.0, TAU, 44, Color("#FFD29D"), 2.5, true)
	draw_line(center + Vector2(-18.0, -18.0), center + Vector2(18.0, 18.0), Color("#FFE5C6"), 3.0, true)
	draw_line(center + Vector2(18.0, -18.0), center + Vector2(-18.0, 18.0), Color("#FFE5C6"), 3.0, true)
	draw_circle(center, 6.0 + pulse * 3.0, Color("#FFF4D8"))

	var lane_top: Vector2 = center + Vector2(0.0, -warning_lane_height)
	for i in range(6):
		var y: float = lerpf(lane_top.y, center.y - 68.0, float(i) / 5.0)
		draw_line(Vector2(center.x, y), Vector2(center.x, y + 15.0), Color(1.0, 0.59, 0.38, 0.32 + progress * 0.35), 3.5, true)
	for i in range(3):
		var y: float = lane_top.y + 30.0 + float(i) * 24.0
		draw_line(Vector2(center.x - 12.0, y), Vector2(center.x, y + 11.0), Color("#FFD0A8"), 3.5, true)
		draw_line(Vector2(center.x + 12.0, y), Vector2(center.x, y + 11.0), Color("#FFD0A8"), 3.5, true)


func _draw_comet(position: Vector2, angle: float) -> void:
	draw_set_transform(position, angle, Vector2.ONE)
	# Long layered tail communicates direction and speed before the hot core arrives.
	draw_line(Vector2(-190.0, 0.0), Vector2(-10.0, 0.0), Color(1.0, 0.29, 0.18, 0.13), 58.0, true)
	draw_line(Vector2(-160.0, -5.0), Vector2(-13.0, -2.0), Color("#B94E72"), 32.0, true)
	draw_line(Vector2(-122.0, 4.0), Vector2(-15.0, 2.0), Color("#FF875D"), 18.0, true)
	draw_line(Vector2(-92.0, -2.0), Vector2(-18.0, -1.0), Color("#FFD08B"), 7.0, true)

	var shell := PackedVector2Array([
		Vector2(-39.0, -16.0), Vector2(-24.0, -34.0),
		Vector2(4.0, -38.0), Vector2(31.0, -22.0),
		Vector2(40.0, 2.0), Vector2(20.0, 30.0),
		Vector2(-12.0, 34.0), Vector2(-38.0, 13.0)
	])
	var core := PackedVector2Array([
		Vector2(-25.0, -11.0), Vector2(-14.0, -27.0),
		Vector2(7.0, -29.0), Vector2(28.0, -15.0),
		Vector2(31.0, 2.0), Vector2(15.0, 20.0),
		Vector2(-10.0, 23.0), Vector2(-27.0, 8.0)
	])
	draw_colored_polygon(shell, Color("#622B53"))
	draw_colored_polygon(core, Color("#E86A58"))
	draw_circle(Vector2(5.0, 1.0), 20.0, Color("#FF9A5E"))
	draw_circle(Vector2(8.0, -4.0), 12.0, Color("#FFD28D"))
	draw_circle(Vector2(2.0, -12.0), 6.0, Color("#FFFFFF"))
	draw_arc(Vector2(4.0, 0.0), 34.0, -2.0, 1.1, 36, Color("#FFCA98"), 3.0, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_impact(center: Vector2) -> void:
	var progress: float = clampf(_state_timer / maxf(impact_duration, 0.01), 0.0, 1.0)
	var eased: float = 1.0 - pow(1.0 - progress, 2.0)
	var outer_radius: float = lerpf(36.0, 178.0, eased)
	var alpha: float = 1.0 - progress

	# A short, bright contact flash followed by layered expanding shock rings.
	draw_circle(center, lerpf(44.0, 10.0, progress), Color(1.0, 0.55, 0.29, 0.22 * alpha))
	draw_arc(center, outer_radius, 0.0, TAU, 64, Color(1.0, 0.50, 0.29, 0.82 * alpha), 7.0 * (1.0 - progress * 0.55), true)
	draw_arc(center, outer_radius * 0.72, 0.0, TAU, 56, Color(1.0, 0.79, 0.48, 0.55 * alpha), 3.0, true)
	draw_arc(center, outer_radius * 0.46, 0.0, TAU, 48, Color(0.45, 0.89, 1.0, 0.36 * alpha), 2.5, true)

	for fragment in _fragments:
		var life: float = maxf(float(fragment["life"]), 0.0)
		if life <= 0.0:
			continue
		var fragment_position: Vector2 = center + fragment["position"]
		var fragment_velocity: Vector2 = fragment["velocity"]
		var fragment_size: float = float(fragment["size"])
		var fragment_alpha: float = clampf(life / float(fragment["max_life"]), 0.0, 1.0)
		draw_line(
			fragment_position,
			fragment_position - fragment_velocity.normalized() * 15.0,
			Color(1.0, 0.59, 0.35, fragment_alpha),
			fragment_size,
			true
		)
		draw_circle(fragment_position, fragment_size * 0.55, Color(1.0, 0.83, 0.56, fragment_alpha))
