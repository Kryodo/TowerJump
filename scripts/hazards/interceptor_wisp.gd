extends "res://scripts/hazards/hazard_base.gd"
## A mobile plasma wisp that predicts the player's movement, telegraphs a
## short intercept lane, then fires a fast and avoidable energy shot.

@export var projectile_scene: PackedScene
@export_range(0.3, 1.5, 0.05) var initial_delay: float = 0.8
@export_range(1.2, 3.0, 0.05) var fire_interval: float = 1.9
@export_range(0.18, 0.6, 0.02) var telegraph_duration: float = 0.34
@export_range(600.0, 1200.0, 10.0) var projectile_speed: float = 900.0

var _clock: float = 0.0
var _cooldown: float = 0.8
var _aiming: bool = false
var _aim_remaining: float = 0.0
var _locked_direction: Vector2 = Vector2.RIGHT


func _ready() -> void:
	_cooldown = initial_delay
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	var player := get_tree().get_first_node_in_group("player_ball") as CharacterBody2D
	if player == null or global_position.distance_to(player.global_position) > 980.0:
		_aiming = false
		_aim_remaining = 0.0
		_cooldown = initial_delay
		queue_redraw()
		return

	if not _aiming:
		_cooldown -= delta
		if _cooldown <= 0.0:
			_begin_aim(player)
	else:
		_aim_remaining -= delta
		if _aim_remaining <= 0.0:
			_fire()
			_aiming = false
			_cooldown = fire_interval

	queue_redraw()


func _begin_aim(player: CharacterBody2D) -> void:
	var predicted_position: Vector2 = player.global_position + player.velocity * 0.16
	var toward_player: Vector2 = predicted_position - global_position
	if toward_player.length_squared() > 0.01:
		_locked_direction = toward_player.normalized()

	_aiming = true
	_aim_remaining = telegraph_duration


func _fire() -> void:
	if projectile_scene == null or not is_inside_tree():
		return

	var projectile := projectile_scene.instantiate() as Area2D
	if projectile == null:
		return

	get_parent().add_child(projectile)
	projectile.global_position = global_position + _locked_direction * 40.0
	projectile.call("launch", _locked_direction)
	projectile.set("speed", projectile_speed)


func _draw() -> void:
	var bob: float = sin(_clock * 5.2) * 7.0
	var tilt: float = sin(_clock * 2.7) * 0.16
	draw_circle(Vector2(0.0, bob), 50.0, Color(0.24, 0.12, 0.55, 0.14))
	draw_arc(Vector2(0.0, bob), 39.0, 0.25, TAU - 0.25, 36, Color("#8067CB"), 3.0, true)

	draw_set_transform(Vector2(0.0, bob), tilt, Vector2.ONE)
	# Trailing fins give the wisp a forward-moving, creature-like silhouette.
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-13.0, 4.0), Vector2(-48.0, -15.0),
			Vector2(-36.0, 5.0), Vector2(-49.0, 21.0),
			Vector2(-12.0, 15.0)
		]),
		Color("#51408D")
	)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(10.0, -11.0), Vector2(-24.0, -34.0),
			Vector2(-14.0, -9.0), Vector2(7.0, 1.0)
		]),
		Color("#8E73D2")
	)
	draw_circle(Vector2.ZERO, 31.0, Color("#211A45"))
	draw_circle(Vector2.ZERO, 25.0, Color("#6F5AB5"))
	draw_circle(Vector2(4.0, 1.0), 18.0, Color("#5BE4EF"))
	draw_circle(Vector2(-2.0, -7.0), 8.0, Color("#E7FFFF"))
	draw_circle(Vector2(-5.0, -10.0), 3.5, Color("#FFFFFF"))
	draw_circle(Vector2(25.0, 9.0), 8.0, Color("#F078A4"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if _aiming:
		var warning_pulse: float = 0.5 + 0.5 * sin(_clock * 20.0)
		var target_point: Vector2 = _locked_direction * 190.0
		draw_line(
			_locked_direction * 51.0,
			target_point,
			Color(1.0, 0.52, 0.43, 0.28 + warning_pulse * 0.22),
			14.0,
			true
		)
		for i in range(4):
			var start_distance: float = 66.0 + float(i) * 28.0
			draw_line(
				_locked_direction * start_distance,
				_locked_direction * (start_distance + 13.0),
				Color("#FFAA8A"),
				5.0,
				true
			)
		draw_arc(target_point, 16.0 + warning_pulse * 4.0, 0.0, TAU, 32, Color("#FFD0AA"), 3.0, true)
