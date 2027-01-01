extends Node2D
## Orchestrates the main scene and detects when the ball falls below the view.

@export var ball_path: NodePath
@export var camera_path: NodePath
@export var death_margin: float = 100.0

@export_category("Respawn Materialization Prototype")
@export var respawn_on_every_fail_for_testing: bool = true
@export_range(0.05, 0.35, 0.01) var respawn_screen_height_fraction: float = 0.18
@export_range(0.5, 1.0, 0.01) var respawn_launch_multiplier: float = 0.82

@onready var _ball: CharacterBody2D = get_node(ball_path)
@onready var _camera: Camera2D = get_node(camera_path)

var _game_over: bool = false
var _respawning: bool = false
var _start_y: float


func _ready() -> void:
	_start_y = _ball.global_position.y
	GameManager.reset()


func _process(_delta: float) -> void:
	if _game_over or _respawning:
		return

	GameManager.report_height(_start_y - _ball.global_position.y)

	var viewport_height: float = get_viewport_rect().size.y
	var death_y: float = _camera.global_position.y + viewport_height * 0.5 + death_margin
	if _ball.global_position.y > death_y:
		if respawn_on_every_fail_for_testing:
			_respawning = true
			_respawn_after_fall()
		else:
			_game_over = true
			GameManager.trigger_game_over()
			get_tree().paused = true


func _respawn_after_fall() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	var camera_zoom := Vector2(
		maxf(_camera.zoom.x, 0.001),
		maxf(_camera.zoom.y, 0.001)
	)
	var visible_world_size: Vector2 = viewport_size / camera_zoom
	var camera_center: Vector2 = _camera.get_screen_center_position()
	var half_visible_width: float = visible_world_size.x * 0.5
	var ball_radius: float = float(_ball.get("radius"))
	var horizontal_margin: float = ball_radius + 12.0
	var spawn_x: float = clampf(
		_ball.global_position.x,
		camera_center.x - half_visible_width + horizontal_margin,
		camera_center.x + half_visible_width - horizontal_margin
	)
	var spawn_y: float = camera_center.y + visible_world_size.y * respawn_screen_height_fraction

	await _ball.call(
		"respawn_at",
		Vector2(spawn_x, spawn_y),
		respawn_launch_multiplier
	)
	_respawning = false
