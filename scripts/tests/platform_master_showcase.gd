extends Node2D
## Focused art-direction review scene for the reusable master platform.
## Run this scene directly (F6) to inspect material states and width variants.

const BASE_PLATFORM_WIDTH: float = 190.0
const PLATFORM_HEIGHT: float = 20.0

@export var platform_scene: PackedScene

var _charging_platform: StaticBody2D
var _charge_cycle_time: float = 0.0


func _ready() -> void:
	# Three identical standard-width platforms isolate material state from size.
	_spawn_platform(Vector2(360.0, 260.0), BASE_PLATFORM_WIDTH)
	_charging_platform = _spawn_platform(
		Vector2(360.0, 535.0),
		BASE_PLATFORM_WIDTH
	)
	var landed_platform := _spawn_platform(
		Vector2(360.0, 810.0),
		BASE_PLATFORM_WIDTH
	)
	landed_platform.call("complete_landing_approach_feedback")
	landed_platform.call("play_landing_confirmation", 0.92)

	# Width study: all three instances use the same master geometry/material.
	_spawn_platform(Vector2(80.0, 1085.0), 100.0)
	_spawn_platform(Vector2(250.0, 1085.0), 190.0)
	_spawn_platform(Vector2(535.0, 1085.0), 300.0)

	queue_redraw()


func _spawn_platform(world_position: Vector2, width_px: float) -> StaticBody2D:
	var platform := platform_scene.instantiate() as StaticBody2D
	platform.set("width", BASE_PLATFORM_WIDTH)
	platform.set("height", PLATFORM_HEIGHT)
	add_child(platform)
	platform.call(
		"spawn_as",
		0,
		world_position,
		width_px / BASE_PLATFORM_WIDTH
	)
	return platform


func _process(delta: float) -> void:
	if not is_instance_valid(_charging_platform):
		return

	_charge_cycle_time += delta
	if _charge_cycle_time < 2.35:
		_charging_platform.call(
			"set_landing_approach_feedback",
			0.82,
			420.0,
			0.62,
			delta
		)
	elif _charge_cycle_time < 3.35:
		_charging_platform.call("retract_landing_approach_feedback", delta)
	else:
		_charging_platform.call("reset_landing_feedback_visual")
		_charge_cycle_time = 0.0


func _draw() -> void:
	draw_rect(
		Rect2(Vector2.ZERO, Vector2(720.0, 1280.0)),
		Color("#030714")
	)

	for star_index in range(72):
		var star_x: float = float((star_index * 97 + 41) % 720)
		var star_y: float = float((star_index * 173 + 83) % 1280)
		var radius: float = 0.55 + float(star_index % 3) * 0.28
		var alpha: float = 0.16 + float(star_index % 4) * 0.045
		draw_circle(
			Vector2(star_x, star_y),
			radius,
			Color(0.18, 0.56, 0.78, alpha)
		)

	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(28.0, 72.0), "NEON TOY ARCADE  /  MASTER PLATFORM", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 19, Color("#E7DCF9"))
	draw_string(font, Vector2(30.0, 192.0), "01  IDLE  /  VIOLET", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("#AFA1C8"))
	draw_string(font, Vector2(30.0, 467.0), "02  APPROACH  /  CHARGING", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("#AFA1C8"))
	draw_string(font, Vector2(30.0, 742.0), "03  LANDING  /  CYAN", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("#AFA1C8"))
	draw_string(font, Vector2(30.0, 1000.0), "SIZE STUDY", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, Color("#AFA1C8"))
	draw_string(font, Vector2(38.0, 1160.0), "NARROW", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color("#8C82A2"))
	draw_string(font, Vector2(203.0, 1160.0), "STANDARD", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color("#8C82A2"))
	draw_string(font, Vector2(500.0, 1160.0), "WIDE", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color("#8C82A2"))
