extends Area2D
## Fast plasma dart fired by the Interceptor Wisp.
## A swept capsule query prevents tunnelling through the player's circular body
## between physics frames. Platforms are ignored and do not consume the shot.

@export_range(500.0, 1500.0, 10.0) var speed: float = 1080.0
@export_range(550.0, 1200.0, 10.0) var knockback_strength: float = 890.0
@export_range(500.0, 1150.0, 10.0) var downward_bonus: float = 760.0
@export_range(0.6, 3.0, 0.1) var lifetime: float = 2.2
@export_range(8.0, 20.0, 1.0) var projectile_collision_radius: float = 13.0
@export_flags_2d_physics var collision_mask: int = 1

var _direction: Vector2 = Vector2.RIGHT
var _remaining_life: float = 2.2
var _clock: float = 0.0
var _consumed: bool = false
var _sweep_shape: CapsuleShape2D


func _ready() -> void:
	_remaining_life = lifetime
	_sweep_shape = CapsuleShape2D.new()
	_sweep_shape.radius = projectile_collision_radius
	body_entered.connect(_on_body_entered)
	queue_redraw()


func launch(direction: Vector2, speed_override: float = -1.0) -> void:
	_direction = direction.normalized()
	if _direction.length_squared() < 0.01:
		_direction = Vector2.RIGHT
	if speed_override > 0.0:
		speed = speed_override
	rotation = _direction.angle()


func _physics_process(delta: float) -> void:
	if _consumed:
		return
	_clock += delta
	var previous_position: Vector2 = global_position
	var next_position: Vector2 = previous_position + _direction * speed * delta

	if _try_swept_player_hit(previous_position, next_position):
		return

	global_position = next_position
	_remaining_life -= delta
	if _remaining_life <= 0.0:
		queue_free()
		return
	queue_redraw()


func _try_swept_player_hit(from_position: Vector2, to_position: Vector2) -> bool:
	var travel: Vector2 = to_position - from_position
	var travel_length: float = travel.length()
	if travel_length <= 0.001 or get_world_2d() == null:
		return false

	# Capsule's long axis is vertical by default, so rotate it to follow travel.
	_sweep_shape.height = maxf(
		travel_length + projectile_collision_radius * 2.0,
		projectile_collision_radius * 2.0
	)
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = _sweep_shape
	query.transform = Transform2D(
		travel.angle() + PI * 0.5,
		(from_position + to_position) * 0.5
	)
	query.collision_mask = collision_mask
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [get_rid()]

	var hits: Array[Dictionary] = get_world_2d().direct_space_state.intersect_shape(query, 24)
	for hit in hits:
		var collider := hit.get("collider") as Node2D
		if collider != null and collider.is_in_group("player_ball"):
			_resolve_player_hit(collider)
			return true
	return false


func _on_body_entered(body: Node2D) -> void:
	# Area monitoring provides a fallback for stationary overlap and editor
	# physics updates; the swept query handles the fast-travel case.
	if body.is_in_group("player_ball"):
		_resolve_player_hit(body)


func _resolve_player_hit(player: Node2D) -> void:
	if _consumed:
		return
	_consumed = true
	var horizontal: float = _direction.x * knockback_strength
	var vertical: float = maxf(
		_direction.y * knockback_strength + downward_bonus,
		downward_bonus * 0.8
	)
	if player.has_method("apply_hazard_impulse"):
		player.call("apply_hazard_impulse", Vector2(horizontal, vertical))
	queue_free()


func _draw() -> void:
	var pulse: float = 0.78 + 0.22 * sin(_clock * 23.0)
	# Layered tapered wake, dark shell and bright inner plasma.
	draw_line(Vector2(-68.0, 2.0), Vector2(-10.0, 0.0), Color(0.12, 0.72, 0.96, 0.15), 31.0, true)
	draw_line(Vector2(-58.0, 1.0), Vector2(-11.0, 0.0), Color(0.78, 0.29, 0.73, 0.42), 16.0, true)
	draw_line(Vector2(-46.0, -3.0), Vector2(-12.0, -1.0), Color("#A48AE9"), 7.0, true)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-22.0, -12.0), Vector2(9.0, -15.0),
			Vector2(27.0, -5.0), Vector2(33.0, 0.0),
			Vector2(27.0, 5.0), Vector2(9.0, 15.0),
			Vector2(-22.0, 12.0), Vector2(-12.0, 0.0)
		]),
		Color("#21183F")
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-16.0, -8.0), Vector2(9.0, -10.0),
			Vector2(25.0, -3.0), Vector2(28.0, 0.0),
			Vector2(22.0, 4.0), Vector2(7.0, 10.0),
			Vector2(-15.0, 8.0)
		]),
		Color("#6656A9")
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-5.0, -5.0), Vector2(11.0, -8.0),
			Vector2(25.0, -1.0), Vector2(25.0, 2.0),
			Vector2(10.0, 7.0), Vector2(-4.0, 5.0)
		]),
		Color("#8C7AD3")
	)
	draw_circle(Vector2(10.0, 0.0), 11.0, Color("#2A315B"))
	draw_circle(Vector2(12.0, 0.0), 8.2, Color("#58DDEB"))
	draw_circle(Vector2(15.0, -3.0), 4.0 * pulse, Color("#F0FFFF"))
	draw_arc(Vector2(10.0, 0.0), 14.0, -0.9, 0.9, 20, Color("#C7FFFF"), 2.2, true)
