extends Node2D
## Playable, looping foreground art-direction slice.
## Uses the production ball scene and its movement/trail implementation, with
## isolated test platforms and a lightweight upward-recycling layout.

const PLATFORM_SCENE := preload(
	"res://scenes/tests/gameplay/foreground_art_loop_platform.tscn"
)
const COIN_SCENE := preload(
	"res://scenes/tests/gameplay/foreground_art_loop_coin.tscn"
)

const INITIAL_PLATFORM_Y: float = 850.0
const FIRST_PLATFORM_GAP: float = 275.0
const PLATFORM_GAP: float = 232.0
const RECYCLE_BELOW_CAMERA: float = 780.0
const CAMERA_LOOK_AHEAD: float = 180.0
const CAMERA_FOLLOW_SPEED: float = 4.5
const FALL_RESET_MARGIN: float = 900.0

const INITIAL_X := [
	360.0, 455.0, 275.0, 460.0, 280.0,
	445.0, 290.0, 455.0, 265.0, 440.0
]
const INITIAL_WIDTHS := [
	320.0, 250.0, 240.0, 255.0, 240.0,
	250.0, 245.0, 255.0, 240.0, 250.0
]
const LOOP_X := [
	270.0, 455.0, 295.0, 450.0, 275.0,
	440.0, 305.0, 465.0, 260.0, 430.0
]
const LOOP_WIDTHS := [
	245.0, 250.0, 240.0, 255.0, 240.0,
	250.0, 245.0, 255.0, 240.0, 250.0
]

@onready var _ball: CharacterBody2D = $Ball
@onready var _camera: Camera2D = $Camera2D
@onready var _status_label: Label = $HUD/StatusLabel

var _platforms: Array[StaticBody2D] = []
var _coins_by_platform: Dictionary = {}
var _highest_platform_y: float = 0.0
var _next_route_index: int = 0
var _best_height: float = 0.0
var _collected_tokens: int = 0


func _ready() -> void:
	_camera.make_current()
	_reset_slice()


func _process(delta: float) -> void:
	_update_camera(delta)
	_recycle_platforms()
	_update_height()
	_update_status()


func _unhandled_input(event: InputEvent) -> void:
	if (
		event is InputEventKey
		and event.pressed
		and not event.echo
		and event.keycode == KEY_R
	):
		_reset_slice()


func _reset_slice() -> void:
	for coin in get_tree().get_nodes_in_group("foreground_art_loop_coins"):
		coin.queue_free()
	_coins_by_platform.clear()
	for platform in _platforms:
		if is_instance_valid(platform):
			platform.queue_free()
	_platforms.clear()

	_ball.global_position = Vector2(360.0, 640.0)
	_ball.velocity = Vector2.ZERO
	_camera.global_position = Vector2(360.0, 640.0)

	_best_height = 0.0
	_collected_tokens = 0
	_highest_platform_y = INITIAL_PLATFORM_Y

	for index in range(INITIAL_X.size()):
		var platform := PLATFORM_SCENE.instantiate() as StaticBody2D
		add_child(platform)
		var vertical_offset: float = 0.0
		if index > 0:
			vertical_offset = FIRST_PLATFORM_GAP + float(index - 1) * PLATFORM_GAP
		var platform_y: float = INITIAL_PLATFORM_Y - vertical_offset
		var platform_x: float = float(INITIAL_X[index])
		var platform_width: float = float(INITIAL_WIDTHS[index])
		platform.call(
			"configure",
			Vector2(platform_x, platform_y),
			platform_width
		)
		_platforms.append(platform)
		_highest_platform_y = minf(_highest_platform_y, platform_y)
		_spawn_coin_for_route_index(platform, index)

	_next_route_index = INITIAL_X.size()
	_update_status()


func _update_camera(delta: float) -> void:
	var desired_y: float = _ball.global_position.y + CAMERA_LOOK_AHEAD
	if desired_y < _camera.global_position.y:
		var follow_weight: float = clampf(CAMERA_FOLLOW_SPEED * delta, 0.0, 1.0)
		_camera.global_position.y = lerpf(
			_camera.global_position.y,
			desired_y,
			follow_weight
		)

	if _ball.global_position.y > _camera.global_position.y + FALL_RESET_MARGIN:
		_reset_slice()


func _recycle_platforms() -> void:
	var recycle_y: float = (
		_camera.global_position.y + RECYCLE_BELOW_CAMERA
	)
	for platform in _platforms:
		if platform.global_position.y <= recycle_y:
			continue

		_remove_coin_for_platform(platform)
		_highest_platform_y -= PLATFORM_GAP

		var route_index: int = _next_route_index
		var platform_x: float = _route_x(route_index)
		var platform_width: float = _route_width(route_index)
		platform.call(
			"configure",
			Vector2(platform_x, _highest_platform_y),
			platform_width
		)
		_spawn_coin_for_route_index(platform, route_index)
		_next_route_index += 1


func _route_x(index: int) -> float:
	if index < INITIAL_X.size():
		return float(INITIAL_X[index])
	return float(LOOP_X[(index - INITIAL_X.size()) % LOOP_X.size()])


func _route_width(index: int) -> float:
	if index < INITIAL_WIDTHS.size():
		return float(INITIAL_WIDTHS[index])
	return float(LOOP_WIDTHS[(index - INITIAL_WIDTHS.size()) % LOOP_WIDTHS.size()])


func _spawn_coin_for_route_index(platform: StaticBody2D, route_index: int) -> void:
	if route_index % 2 != 0:
		return

	var next_x: float = _route_x(route_index + 1)
	var platform_x: float = platform.global_position.x
	var gap_above: float = FIRST_PLATFORM_GAP if route_index == 0 else PLATFORM_GAP
	var coin_position := Vector2(
		clampf(lerpf(platform_x, next_x, 0.52), 58.0, 662.0),
		platform.global_position.y - gap_above * 0.52
	)

	var coin := COIN_SCENE.instantiate() as Area2D
	add_child(coin)
	coin.global_position = coin_position
	var platform_instance_id: int = platform.get_instance_id()
	coin.connect(
		"collected",
		Callable(self, "_on_coin_collected").bind(platform_instance_id)
	)
	_coins_by_platform[platform_instance_id] = coin


func _remove_coin_for_platform(platform: StaticBody2D) -> void:
	var instance_id: int = platform.get_instance_id()
	if not _coins_by_platform.has(instance_id):
		return

	# Keep this lookup untyped until after the validity check. A collected
	# token can already be freed while its Object reference is still in the map.
	var coin: Variant = _coins_by_platform[instance_id]
	_coins_by_platform.erase(instance_id)
	if is_instance_valid(coin):
		coin.queue_free()


func _on_coin_collected(platform_instance_id: int) -> void:
	# The token frees itself after its collection animation. Remove the stale
	# platform mapping immediately, before that deferred free can occur.
	_coins_by_platform.erase(platform_instance_id)
	_collected_tokens += 1
	_update_status()


func _update_height() -> void:
	var current_height: float = 640.0 - _ball.global_position.y
	_best_height = maxf(_best_height, current_height)


func _update_status() -> void:
	if not is_instance_valid(_status_label):
		return
	var height_value: int = maxi(roundi(_best_height), 0)
	_status_label.text = "HEIGHT  %04d     TOKENS  %02d" % [
		height_value,
		_collected_tokens
	]
