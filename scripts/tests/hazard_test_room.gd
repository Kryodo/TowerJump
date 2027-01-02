extends Node2D
## Extended hazard playtest course using the production gameplay scene's
## existing background, camera, HUD, score/landing systems and respawn flow.
## This script only supplies a fixed, repeatable sequence of ordinary platforms
## and three hazard placements. No production generator or main scene is changed.

const PlatformScript := preload("res://scripts/platform/platform.gd")

@export var platform_scene: PackedScene
@export var pulse_vent_scene: PackedScene
@export var sweeper_arm_scene: PackedScene
@export var pulse_sentry_scene: PackedScene

const BASE_WIDTH: float = 220.0
const PLATFORM_HEIGHT: float = 30.0
const START_PLATFORM_Y: float = 760.0
const VERTICAL_SPACING: float = 190.0
const VENT_PLATFORM_INDEX: int = 7
const SWEEPER_PLATFORM_INDEX: int = 15
const SENTRY_PLATFORM_INDEX: int = 22

var _platform_positions: Array[Vector2] = []
var _platform_widths: Array[float] = []


func _ready() -> void:
	_build_long_course()
	_place_hazards()


func _build_long_course() -> void:
	# 29 reachable platforms span over 5,300 world pixels (more than four
	# portrait view-heights). Each hazard is separated by seven or eight jumps.
	var x_positions: Array[float] = [
		360.0, 490.0, 300.0, 450.0, 260.0, 440.0, 300.0, 500.0,
		340.0, 190.0, 420.0, 560.0, 360.0, 170.0, 390.0, 540.0,
		330.0, 180.0, 430.0, 570.0, 360.0, 200.0, 440.0, 560.0,
		350.0, 170.0, 400.0, 540.0, 330.0
	]

	for i in range(x_positions.size()):
		var y: float = START_PLATFORM_Y - float(i) * VERTICAL_SPACING
		var width_px: float = 250.0 if i % 4 == 0 else 220.0
		if i == VENT_PLATFORM_INDEX or i == SWEEPER_PLATFORM_INDEX:
			width_px = 270.0
		if i == SENTRY_PLATFORM_INDEX or i == SENTRY_PLATFORM_INDEX + 1:
			width_px = 250.0

		var position := Vector2(x_positions[i], y)
		_spawn_platform(position, width_px)
		_platform_positions.append(position)
		_platform_widths.append(width_px)


func _place_hazards() -> void:
	if _platform_positions.size() <= SENTRY_PLATFORM_INDEX + 1:
		push_warning("HazardTestCourse: course is too short for all hazard placements.")
		return

	# 01 — Pulse Vent sits partially embedded in the platform top deck.
	if pulse_vent_scene != null:
		var vent: Node2D = pulse_vent_scene.instantiate() as Node2D
		add_child(vent)
		vent.z_index = 1
		var vent_platform: Vector2 = _platform_positions[VENT_PLATFORM_INDEX]
		vent.global_position = Vector2(vent_platform.x, vent_platform.y - 27.0)

	# 02 — Sweeper anchor is just inside the platform's left edge; the arm sweeps
	# across its top and into the player's approach space.
	if sweeper_arm_scene != null:
		var sweeper: Node2D = sweeper_arm_scene.instantiate() as Node2D
		add_child(sweeper)
		sweeper.z_index = 1
		var sweeper_platform: Vector2 = _platform_positions[SWEEPER_PLATFORM_INDEX]
		var anchor_x: float = sweeper_platform.x - _platform_widths[SWEEPER_PLATFORM_INDEX] * 0.43
		sweeper.global_position = Vector2(anchor_x, sweeper_platform.y - 43.0)

	# 03 — Pulse Sentry occupies the open-air flight corridor between two landings.
	if pulse_sentry_scene != null:
		var sentry: Node2D = pulse_sentry_scene.instantiate() as Node2D
		add_child(sentry)
		sentry.z_index = 1
		var lower: Vector2 = _platform_positions[SENTRY_PLATFORM_INDEX]
		var upper: Vector2 = _platform_positions[SENTRY_PLATFORM_INDEX + 1]
		sentry.global_position = Vector2(
			lerpf(lower.x, upper.x, 0.5),
			lerpf(lower.y, upper.y, 0.5)
		)

	_add_section_label(
		"PULSE VENT  /  TIME THE LANDING",
		Vector2(_platform_positions[VENT_PLATFORM_INDEX].x - 130.0, _platform_positions[VENT_PLATFORM_INDEX].y - 115.0)
	)
	_add_section_label(
		"SWEEPER ARM  /  READ THE ARC",
		Vector2(_platform_positions[SWEEPER_PLATFORM_INDEX].x - 130.0, _platform_positions[SWEEPER_PLATFORM_INDEX].y - 125.0)
	)
	_add_section_label(
		"PULSE SENTRY  /  DODGE THE SHOT",
		Vector2(_platform_positions[SENTRY_PLATFORM_INDEX].x - 135.0, _platform_positions[SENTRY_PLATFORM_INDEX].y - 115.0)
	)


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
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color("#B8D7F2"))
	label.add_theme_color_override("font_shadow_color", Color(0.015, 0.025, 0.06, 0.95))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.z_index = 5
	add_child(label)
