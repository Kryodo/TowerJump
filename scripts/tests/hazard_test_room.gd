extends Node2D
## Three-section hazard playground. Reuses the real ball, camera and platform
## scene while keeping all experimental hazards out of the production scene.

const PlatformScript := preload("res://scripts/platform/platform.gd")

@export var platform_scene: PackedScene
@export var pulse_vent_scene: PackedScene
@export var sweeper_arm_scene: PackedScene
@export var pulse_sentry_scene: PackedScene
@export var ball_path: NodePath

const BASE_WIDTH: float = 220.0
const PLATFORM_HEIGHT: float = 30.0

@onready var _ball: CharacterBody2D = get_node(ball_path)


func _ready() -> void:
	_build_course()


func _build_course() -> void:
	# Start and recovery platforms use the accepted default platform visuals.
	_spawn_platform(Vector2(360.0, 750.0), 300.0)
	_spawn_platform(Vector2(500.0, 550.0), 260.0)
	_spawn_platform(Vector2(230.0, 350.0), 270.0)
	_spawn_platform(Vector2(480.0, 150.0), 280.0)
	_spawn_platform(Vector2(260.0, -65.0), 290.0)

	# 01: timed pulse sits directly on the landing surface.
	if pulse_vent_scene != null:
		var vent: Node2D = pulse_vent_scene.instantiate() as Node2D
		add_child(vent)
		vent.global_position = Vector2(500.0, 529.0)

	# 02: the sweeper is anchored at the left edge and reaches over the deck.
	if sweeper_arm_scene != null:
		var sweeper: Node2D = sweeper_arm_scene.instantiate() as Node2D
		add_child(sweeper)
		sweeper.global_position = Vector2(112.0, 315.0)

	# 03: airborne sentry occupies the flight corridor between two landings.
	if pulse_sentry_scene != null:
		var sentry: Node2D = pulse_sentry_scene.instantiate() as Node2D
		add_child(sentry)
		sentry.global_position = Vector2(360.0, 235.0)

	_add_section_label("01  /  PULSE VENT   -   TIME THE LANDING", Vector2(356.0, 455.0))
	_add_section_label("02  /  SWEEPER ARM   -   WATCH ITS ARC", Vector2(24.0, 225.0))
	_add_section_label("03  /  PULSE SENTRY   -   DODGE THE SHOT", Vector2(372.0, 40.0))


func _spawn_platform(world_position: Vector2, width_px: float) -> void:
	if platform_scene == null:
		return

	var platform: Node2D = platform_scene.instantiate() as Node2D
	add_child(platform)
	platform.set("width", BASE_WIDTH)
	platform.set("height", PLATFORM_HEIGHT)
	platform.call(
		"spawn_as",
		PlatformScript.PlatformType.NORMAL,
		world_position,
		width_px / BASE_WIDTH
	)


func _add_section_label(label_text: String, world_position: Vector2) -> void:
	var label := Label.new()
	label.text = label_text
	label.position = world_position
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color("#B8D7F2"))
	label.add_theme_color_override("font_shadow_color", Color(0.015, 0.025, 0.06, 0.95))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 5
	add_child(label)
