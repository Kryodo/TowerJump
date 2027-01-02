extends Node2D
## Floating sentry with a clear charge tell and one aimed, avoidable projectile.

@export var projectile_scene: PackedScene
@export_range(0.4, 2.0, 0.05) var initial_delay: float = 1.0
@export_range(1.5, 4.0, 0.1) var fire_interval: float = 2.65
@export_range(0.3, 1.0, 0.05) var telegraph_duration: float = 0.62
@export_range(300.0, 650.0, 10.0) var projectile_speed: float = 470.0

var _clock: float = 0.0
var _cooldown: float = 1.0
var _aiming: bool = false
var _aim_remaining: float = 0.0
var _locked_direction: Vector2 = Vector2.RIGHT


func _ready() -> void:
	_cooldown = initial_delay
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta

	# Keep the sentry dormant until the player is within roughly one view-height.
	# This prevents off-screen projectiles being spawned throughout the whole climb.
	var player: Node2D = get_tree().get_first_node_in_group("player_ball") as Node2D
	if player == null or global_position.distance_to(player.global_position) > 900.0:
		_aiming = false
		_aim_remaining = 0.0
		_cooldown = initial_delay
		queue_redraw()
		return

	if not _aiming:
		_cooldown -= delta
		if _cooldown <= 0.0:
			_begin_aim()
	else:
		_aim_remaining -= delta
		if _aim_remaining <= 0.0:
			_fire()
			_aiming = false
			_cooldown = fire_interval

	queue_redraw()


func _begin_aim() -> void:
	var player: Node2D = get_tree().get_first_node_in_group("player_ball") as Node2D
	if player != null:
		var toward_player: Vector2 = player.global_position - global_position
		if toward_player.length_squared() > 0.01:
			_locked_direction = toward_player.normalized()

	_aiming = true
	_aim_remaining = telegraph_duration


func _fire() -> void:
	if projectile_scene == null or not is_inside_tree():
		return

	var projectile: Area2D = projectile_scene.instantiate() as Area2D
	if projectile == null:
		return

	get_parent().add_child(projectile)
	projectile.global_position = global_position + _locked_direction * 49.0
	projectile.call("launch", _locked_direction)
	projectile.set("speed", projectile_speed)


func _draw() -> void:
	var bob: float = sin(_clock * 2.1) * 4.0
	var body_points := PackedVector2Array([
		Vector2(0, -43), Vector2(29, -26), Vector2(42, -4),
		Vector2(31, 25), Vector2(0, 38), Vector2(-31, 25),
		Vector2(-42, -4), Vector2(-29, -26)
	])

	draw_set_transform(Vector2(0, bob + 6.0), 0.0, Vector2.ONE)
	draw_circle(Vector2.ZERO, 50.0, Color(0.24, 0.12, 0.55, 0.13))
	draw_colored_polygon(body_points, Color("#17132F"))
	draw_circle(Vector2.ZERO, 34.0, Color("#39265F"))
	draw_arc(Vector2.ZERO, 36.0, 0.15, TAU - 0.15, 48, Color("#8F76D9"), 4.0, true)

	# Small cheek-like side pods and a rounded front lens.
	draw_circle(Vector2(-33, 5), 11.0, Color("#58DDF2"))
	draw_circle(Vector2(33, 5), 11.0, Color("#F078A4"))
	draw_circle(Vector2.ZERO, 22.0, Color("#201D4B"))
	draw_circle(Vector2.ZERO, 16.0, Color("#55DCEB"))
	draw_circle(Vector2(-5, -6), 5.0, Color("#FFFFFF"))

	# The nozzle follows the locked shot direction.
	draw_line(Vector2.ZERO, _locked_direction * 47.0, Color("#24183F"), 19.0, true)
	draw_line(Vector2(4, 0), _locked_direction * 43.0, Color("#A88BE4"), 10.0, true)
	draw_circle(_locked_direction * 43.0, 11.0, Color("#FF9A83"))
	draw_circle(_locked_direction * 45.0 + Vector2(-2, -3), 3.5, Color("#FFE1D6"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# During the warning window, short dashes preview the locked firing direction.
	if _aiming:
		var warning_pulse: float = 0.5 + 0.5 * sin(_clock * 16.0)
		for i in range(5):
			var start_distance: float = 65.0 + float(i) * 22.0
			var start: Vector2 = _locked_direction * start_distance
			var finish: Vector2 = _locked_direction * (start_distance + 11.0)
			draw_line(start, finish, Color(1.0, 0.55 + warning_pulse * 0.25, 0.46, 0.9), 4.0, true)
		draw_circle(_locked_direction * 164.0, 5.0 + warning_pulse * 2.0, Color("#FFD2A8"))
