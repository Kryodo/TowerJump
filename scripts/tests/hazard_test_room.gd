extends Node2D
## Extended hazard playtest course using the production gameplay scene's
## existing background, camera, HUD, score/landing systems and respawn flow.
## This script supplies a fixed, repeatable sequence of ordinary platforms and
## four purpose-built hazards. No production generator or main scene is changed.

const PlatformScript := preload("res://scripts/platform/platform.gd")

@export var platform_scene: PackedScene
@export var snap_bloom_scene: PackedScene
@export var neon_lash_scene: PackedScene
@export var interceptor_wisp_scene: PackedScene
@export var comet_fall_scene: PackedScene

const BASE_WIDTH: float = 220.0
const PLATFORM_HEIGHT: float = 30.0
const START_PLATFORM_Y: float = 760.0
const VERTICAL_SPACING: float = 280.0
const BLOOM_PLATFORM_INDEX: int = 6
const LASH_PLATFORM_INDEX: int = 12
const WISP_PLATFORM_INDEX: int = 18
const COMET_PLATFORM_INDEX: int = 24

var _platform_positions: Array[Vector2] = []
var _platform_widths: Array[float] = []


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
		if i == BLOOM_PLATFORM_INDEX or i == LASH_PLATFORM_INDEX:
			width_px = 270.0
		if i == WISP_PLATFORM_INDEX or i == WISP_PLATFORM_INDEX + 1:
			width_px = 250.0
		if i == COMET_PLATFORM_INDEX or i == COMET_PLATFORM_INDEX + 1:
			width_px = 270.0

		var platform_position := Vector2(x_positions[i], y)
		_spawn_platform(platform_position, width_px)
		_platform_positions.append(platform_position)
		_platform_widths.append(width_px)


func _place_hazards() -> void:
	if _platform_positions.size() <= COMET_PLATFORM_INDEX + 1:
		push_warning("HazardTestCourse: course is too short for all hazard placements.")
		return

	# 01 — Snap Bloom is rooted into the top deck and denies a live landing zone.
	if snap_bloom_scene != null:
		var bloom: Node2D = snap_bloom_scene.instantiate() as Node2D
		add_child(bloom)
		bloom.z_index = 1
		var bloom_platform: Vector2 = _platform_positions[BLOOM_PLATFORM_INDEX]
		bloom.global_position = Vector2(bloom_platform.x + 42.0, bloom_platform.y - 27.0)

	# 02 — Neon Lash grows from the platform edge and cuts across the approach.
	if neon_lash_scene != null:
		var lash: Node2D = neon_lash_scene.instantiate() as Node2D
		add_child(lash)
		lash.z_index = 1
		var lash_index: int = LASH_PLATFORM_INDEX
		var lash_platform: Vector2 = _platform_positions[lash_index]
		var anchor_x: float = lash_platform.x - _platform_widths[lash_index] * 0.43
		lash.global_position = Vector2(anchor_x, lash_platform.y - 58.0)

	# 03 — Interceptor Wisp occupies the flight lane between two landings.
	if interceptor_wisp_scene != null:
		var wisp: Node2D = interceptor_wisp_scene.instantiate() as Node2D
		add_child(wisp)
		wisp.z_index = 1
		var lower: Vector2 = _platform_positions[WISP_PLATFORM_INDEX]
		var upper: Vector2 = _platform_positions[WISP_PLATFORM_INDEX + 1]
		wisp.global_position = Vector2(
			lerpf(lower.x, upper.x, 0.5),
			lerpf(lower.y, upper.y, 0.5)
		)

	# 04 — Comet Fall marks its impact point on the platform before the descent.
	if comet_fall_scene != null:
		var comet: Node2D = comet_fall_scene.instantiate() as Node2D
		add_child(comet)
		comet.z_index = 1
		var comet_platform: Vector2 = _platform_positions[COMET_PLATFORM_INDEX]
		comet.global_position = Vector2(comet_platform.x + 12.0, comet_platform.y - 24.0)

	_add_section_label(
		"SNAP BLOOM  /  CLEAR THE LANDING ZONE",
		Vector2(_platform_positions[BLOOM_PLATFORM_INDEX].x - 155.0, _platform_positions[BLOOM_PLATFORM_INDEX].y - 112.0)
	)
	_add_section_label(
		"NEON LASH  /  READ THE CROSSING",
		Vector2(_platform_positions[LASH_PLATFORM_INDEX].x - 145.0, _platform_positions[LASH_PLATFORM_INDEX].y - 132.0)
	)
	_add_section_label(
		"INTERCEPTOR WISP  /  BREAK THE AIM",
		Vector2(_platform_positions[WISP_PLATFORM_INDEX].x - 155.0, _platform_positions[WISP_PLATFORM_INDEX].y - 118.0)
	)
	_add_section_label(
		"COMET FALL  /  WATCH THE IMPACT MARKER",
		Vector2(_platform_positions[COMET_PLATFORM_INDEX].x - 165.0, _platform_positions[COMET_PLATFORM_INDEX].y - 118.0)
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
