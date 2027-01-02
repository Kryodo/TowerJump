extends Node2D
## Extended hazard playtest course using the production gameplay scene's
## existing background, camera, HUD, score/landing systems and respawn flow.
## This script supplies a fixed, repeatable platform course for mounting, airborne
## and global-scope hazard lifecycle checks. No production generator or main scene is changed.

const PlatformScript := preload("res://scripts/platform/platform.gd")
const HazardBaseScript := preload("res://scripts/hazards/hazard_base.gd")

@export var platform_scene: PackedScene
@export var snap_bloom_scene: PackedScene
@export var interceptor_wisp_scene: PackedScene
@export var comet_fall_scene: PackedScene

const BASE_WIDTH: float = 220.0
const PLATFORM_HEIGHT: float = 30.0
const START_PLATFORM_Y: float = 760.0
const VERTICAL_SPACING: float = 280.0
const BLOOM_PLATFORM_INDEX: int = 6
const WISP_PLATFORM_INDEX: int = 18
const COMET_PLATFORM_INDEX: int = 24

var _platform_positions: Array[Vector2] = []
var _platform_nodes: Array[Node2D] = []

@onready var _hazard_director: Node2D = get_node("../HazardDirector")


func _ready() -> void:
	_build_long_course()
	_place_hazards()


func _build_long_course() -> void:
	# 29 reachable platforms span 7,840 world pixels (over six portrait
	# view-heights). Encounters are spaced across the full course.
	var x_positions: Array[float] = [
		360.0, 490.0, 300.0, 450.0, 260.0, 440.0, 300.0, 500.0,
		340.0, 190.0, 420.0, 560.0, 360.0, 170.0, 390.0, 540.0,
		330.0, 180.0, 430.0, 570.0, 360.0, 200.0, 440.0, 560.0,
		350.0, 170.0, 400.0, 540.0, 330.0
	]

	for i in range(x_positions.size()):
		var y: float = START_PLATFORM_Y - float(i) * VERTICAL_SPACING
		var width_px: float = 250.0 if i % 4 == 0 else 220.0
		if i == BLOOM_PLATFORM_INDEX:
			width_px = 270.0
		if i == WISP_PLATFORM_INDEX or i == WISP_PLATFORM_INDEX + 1:
			width_px = 250.0
		if i == COMET_PLATFORM_INDEX or i == COMET_PLATFORM_INDEX + 1:
			width_px = 270.0

		var platform_position := Vector2(x_positions[i], y)
		var platform_type: int = PlatformScript.PlatformType.NORMAL
		if i == BLOOM_PLATFORM_INDEX:
			# The mounted bloom follows real platform travel as well as VisualMotion.
			platform_type = PlatformScript.PlatformType.MOVING
		_spawn_platform(platform_position, width_px, platform_type)
		_platform_positions.append(platform_position)


func _place_hazards() -> void:
	if _platform_nodes.size() <= COMET_PLATFORM_INDEX + 1:
		push_warning("HazardTestCourse: course is too short for all hazard placements.")
		return

	# 01 — Mount Snap Bloom to a real moving platform. The mount follows both
	# the platform root and its VisualMotion child while leaving collision fixed.
	if snap_bloom_scene != null:
		var bloom_platform: Node2D = _platform_nodes[BLOOM_PLATFORM_INDEX]
		bloom_platform.call(
			"mount_hazard",
			snap_bloom_scene,
			PlatformScript.HazardAnchor.DECK_CENTER,
			Vector2(42.0, -10.5)
		)

	# 02 — Airborne threat spawned and owned by the shared world HazardDirector.
	if interceptor_wisp_scene != null:
		var lower: Vector2 = _platform_positions[WISP_PLATFORM_INDEX]
		var upper: Vector2 = _platform_positions[WISP_PLATFORM_INDEX + 1]
		var wisp_position := Vector2(
			lerpf(lower.x, upper.x, 0.5),
			lerpf(lower.y, upper.y, 0.5)
		)
		_hazard_director.call("spawn_hazard", interceptor_wisp_scene, wisp_position, HazardBaseScript.Scope.AIRBORNE)

	# 03 — Global-scope event is also owned by the director. Its local marker/
	# impact behaviour will be redesigned separately into the full viewport event.
	if comet_fall_scene != null:
		var comet_platform: Vector2 = _platform_positions[COMET_PLATFORM_INDEX]
		_hazard_director.call(
			"spawn_hazard",
			comet_fall_scene,
			Vector2(comet_platform.x + 12.0, comet_platform.y - 24.0),
			HazardBaseScript.Scope.GLOBAL
		)

	_add_section_label(
		"SNAP BLOOM  /  MOVING-PLATFORM MOUNT",
		Vector2(_platform_positions[BLOOM_PLATFORM_INDEX].x - 155.0, _platform_positions[BLOOM_PLATFORM_INDEX].y - 112.0)
	)
	_add_section_label(
		"INTERCEPTOR WISP  /  WORLD HAZARD",
		Vector2(_platform_positions[WISP_PLATFORM_INDEX].x - 155.0, _platform_positions[WISP_PLATFORM_INDEX].y - 118.0)
	)
	_add_section_label(
		"GLOBAL COMET  /  OFFSCREEN ENTRY + PLATFORM WARNING",
		Vector2(_platform_positions[COMET_PLATFORM_INDEX].x - 165.0, _platform_positions[COMET_PLATFORM_INDEX].y - 118.0)
	)


func _spawn_platform(
	world_position: Vector2,
	width_px: float,
	platform_type: int = PlatformScript.PlatformType.NORMAL
) -> Node2D:
	if platform_scene == null:
		return null

	var platform: Node2D = platform_scene.instantiate() as Node2D
	add_child(platform)
	platform.set("width", BASE_WIDTH)
	platform.set("height", PLATFORM_HEIGHT)
	platform.call(
		"spawn_as",
		platform_type,
		world_position,
		width_px / BASE_WIDTH
	)
	_platform_nodes.append(platform)
	return platform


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
