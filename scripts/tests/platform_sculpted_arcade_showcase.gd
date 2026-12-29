extends Node2D
## Visual acceptance scene for the sculpted enamel platform artwork.
## All three platforms use the same SVG asset, scale and original neon shader.

const PLATFORM_SCENE: PackedScene = preload(
	"res://scenes/gameplay/platform_sculpted_arcade.tscn"
)
const PLATFORM_WIDTH: float = 220.0
const PLATFORM_HEIGHT: float = 20.0
const CHARGE_TARGET: float = 0.63

var _charging_edge: Polygon2D
var _elapsed: float = 0.0


func _ready() -> void:
	_spawn_platform(Vector2(360.0, 350.0))

	var charging_platform := _spawn_platform(Vector2(360.0, 650.0))
	# Keep the showcase's own charge driver authoritative; disable only the
	# platform's random idle-sheen timer for this preview instance.
	charging_platform.set_process(false)
	_charging_edge = charging_platform.get_node("NeonEdge") as Polygon2D
	_charging_edge.set_instance_shader_parameter("approach_target_x", CHARGE_TARGET)

	var landed_platform := _spawn_platform(Vector2(360.0, 950.0))
	landed_platform.call("complete_landing_approach_feedback")
	landed_platform.call("play_landing_confirmation", 0.92)

	queue_redraw()


func _spawn_platform(world_position: Vector2) -> Node:
	var platform = PLATFORM_SCENE.instantiate()
	platform.set("width", PLATFORM_WIDTH)
	platform.set("height", PLATFORM_HEIGHT)
	add_child(platform)
	platform.call("spawn_as", 0, world_position, 1.0)
	return platform


func _process(delta: float) -> void:
	if not is_instance_valid(_charging_edge):
		return
	_elapsed = fposmod(_elapsed + delta, 4.8)
	var charge: float
	if _elapsed < 2.0:
		charge = _elapsed / 2.0
	elif _elapsed < 3.0:
		charge = 1.0
	else:
		charge = 1.0 - clampf((_elapsed - 3.0) / 1.8, 0.0, 1.0)

	_charging_edge.set_instance_shader_parameter("approach_charge", charge)
	_charging_edge.set_instance_shader_parameter("approach_target_x", CHARGE_TARGET)
	_charging_edge.set_instance_shader_parameter("activated", 0.0)
	_charging_edge.set_instance_shader_parameter("landing_confirm", 0.0)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(720.0, 1280.0)), Color("#030713"))
	for index in range(66):
		var x: float = float((index * 97 + 41) % 720)
		var y: float = float((index * 173 + 83) % 1280)
		var radius: float = 0.55 + float(index % 3) * 0.26
		var alpha: float = 0.13 + float(index % 4) * 0.035
		draw_circle(Vector2(x, y), radius, Color(0.18, 0.56, 0.78, alpha))

	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(28.0, 70.0), "TOWERJUMP  /  SCULPTED ARCADE PLATFORM", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 19, Color("#E8DFF8"))
	draw_string(font, Vector2(30.0, 110.0), "ILLUSTRATED ENAMEL BODY  /  ORIGINAL NEON EDGE FEEDBACK", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color("#827A98"))
	draw_string(font, Vector2(30.0, 265.0), "01  IDLE  /  VIOLET", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("#C7B1E4"))
	draw_string(font, Vector2(30.0, 565.0), "02  APPROACH  /  BILATERAL CHARGE", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("#C7B1E4"))
	draw_string(font, Vector2(30.0, 865.0), "03  LANDED  /  CYAN", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("#C7B1E4"))
