extends Node2D
## Side-by-side platform art-direction lab.
## Identical width, collision footprint and original neon charge shader.

const BODY_SHADER: Shader = preload("res://shaders/platform/platform_concept_preview.gdshader")
const EDGE_SHADER: Shader = preload("res://shaders/platform/platform_edge_feedback.gdshader")

const PLATFORM_WIDTH: float = 220.0
const COLLISION_HEIGHT: float = 20.0
const EDGE_HEIGHT: float = 4.8
const CHARGE_TARGET: float = 0.63
const CYCLE_DURATION: float = 6.2

var _preview_items: Array[Dictionary] = []
var _elapsed: float = 0.0


func _ready() -> void:
	_create_preview(0, "SCULPTED NEON PAD", Vector2(360.0, 330.0))
	_create_preview(1, "FLOATING ARCADE TOKEN", Vector2(360.0, 650.0))
	_create_preview(2, "PRISMATIC HOVER SLATE", Vector2(360.0, 970.0))
	_update_feedback(0.0, -1.0)
	queue_redraw()


func _create_preview(style_id: int, title: String, preview_position: Vector2) -> void:
	var body := StaticBody2D.new()
	body.name = "Preview_%s" % style_id
	body.position = preview_position
	add_child(body)

	var collision := CollisionShape2D.new()
	var collision_rect := RectangleShape2D.new()
	collision_rect.size = Vector2(PLATFORM_WIDTH, COLLISION_HEIGHT)
	collision.shape = collision_rect
	collision.one_way_collision = true
	body.add_child(collision)

	var visual := Polygon2D.new()
	visual.name = "Visual"
	visual.polygon = _build_body_polygon(style_id)
	visual.uv = _build_uvs(visual.polygon)
	var body_material := ShaderMaterial.new()
	body_material.shader = BODY_SHADER
	visual.material = body_material
	visual.set_instance_shader_parameter("style_id", float(style_id))
	body.add_child(visual)

	var neon_edge := Polygon2D.new()
	neon_edge.name = "NeonEdge"
	neon_edge.polygon = _build_neon_polygon(style_id)
	var edge_material := ShaderMaterial.new()
	edge_material.shader = EDGE_SHADER
	neon_edge.material = edge_material
	neon_edge.set_instance_shader_parameter("platform_width", PLATFORM_WIDTH)
	neon_edge.set_instance_shader_parameter("platform_height", COLLISION_HEIGHT)
	neon_edge.set_instance_shader_parameter("edge_height", EDGE_HEIGHT)
	neon_edge.set_instance_shader_parameter("edge_top", -11.0)
	neon_edge.set_instance_shader_parameter("idle_sheen_progress", -1.0)
	body.add_child(neon_edge)

	_preview_items.append({"body": visual, "edge": neon_edge})


func _build_body_polygon(style_id: int) -> PackedVector2Array:
	var points: Array[Vector2] = []
	if style_id == 0:
		# A — flatter landing crown, round shoulders, tapered underside.
		points = [
			Vector2(-105, -9), Vector2(-100, -14), Vector2(-89, -17),
			Vector2(-62, -18), Vector2(-28, -17), Vector2(12, -18),
			Vector2(51, -17), Vector2(83, -16), Vector2(101, -11),
			Vector2(109, -4), Vector2(108, 7), Vector2(100, 14),
			Vector2(78, 20), Vector2(42, 23), Vector2(0, 24),
			Vector2(-42, 23), Vector2(-78, 20), Vector2(-100, 14),
			Vector2(-109, 7)
		]
	elif style_id == 1:
		# B — fuller, rounder body with a soft oval landing crown.
		points = [
			Vector2(-110, -3), Vector2(-106, -10), Vector2(-94, -15),
			Vector2(-72, -19), Vector2(-42, -21), Vector2(0, -22),
			Vector2(42, -21), Vector2(72, -19), Vector2(94, -15),
			Vector2(106, -10), Vector2(110, -3), Vector2(108, 7),
			Vector2(100, 15), Vector2(80, 21), Vector2(50, 25),
			Vector2(0, 27), Vector2(-50, 25), Vector2(-80, 21),
			Vector2(-100, 15), Vector2(-108, 7)
		]
	else:
		# C — soft chamfers and broad planes, never sharp crystal points.
		points = [
			Vector2(-94, -12), Vector2(-84, -17), Vector2(-54, -19),
			Vector2(-18, -18), Vector2(20, -17), Vector2(58, -19),
			Vector2(86, -16), Vector2(103, -9), Vector2(110, -1),
			Vector2(108, 8), Vector2(96, 15), Vector2(66, 21),
			Vector2(24, 24), Vector2(-22, 23), Vector2(-66, 20),
			Vector2(-96, 14), Vector2(-109, 5), Vector2(-106, -5)
		]
	return PackedVector2Array(points)


func _build_neon_polygon(style_id: int) -> PackedVector2Array:
	var upper: Array[Vector2] = []
	if style_id == 0:
		upper = [
			Vector2(-94, -10), Vector2(-82, -14), Vector2(-52, -15),
			Vector2(-18, -15), Vector2(20, -15), Vector2(55, -14),
			Vector2(83, -13), Vector2(94, -10)
		]
	elif style_id == 1:
		upper = [
			Vector2(-96, -5), Vector2(-82, -11), Vector2(-52, -15),
			Vector2(-18, -17), Vector2(20, -17), Vector2(55, -15),
			Vector2(82, -11), Vector2(96, -5)
		]
	else:
		upper = [
			Vector2(-91, -10), Vector2(-80, -14), Vector2(-52, -15),
			Vector2(-18, -14), Vector2(20, -14), Vector2(55, -15),
			Vector2(80, -13), Vector2(91, -9)
		]

	var polygon := PackedVector2Array()
	for upper_point in upper:
		polygon.append(upper_point)
	for index in range(upper.size() - 1, -1, -1):
		var lower_point: Vector2 = upper[index]
		polygon.append(lower_point + Vector2(0.0, EDGE_HEIGHT))
	return polygon


func _build_uvs(points: PackedVector2Array) -> PackedVector2Array:
	var uv := PackedVector2Array()
	for point in points:
		uv.append(Vector2(
			inverse_lerp(-110.0, 110.0, point.x),
			inverse_lerp(-22.0, 27.0, point.y)
		))
	return uv


func _update_feedback(charge: float, idle_sheen: float) -> void:
	for item in _preview_items:
		var body := item["body"] as Polygon2D
		var edge := item["edge"] as Polygon2D
		body.set_instance_shader_parameter("approach_charge", charge)
		body.set_instance_shader_parameter("activated", 0.0)
		body.set_instance_shader_parameter("landing_confirm", 0.0)
		edge.set_instance_shader_parameter("approach_charge", charge)
		edge.set_instance_shader_parameter("approach_target_x", CHARGE_TARGET)
		edge.set_instance_shader_parameter("activated", 0.0)
		edge.set_instance_shader_parameter("landing_confirm", 0.0)
		edge.set_instance_shader_parameter("idle_sheen_progress", idle_sheen)


func _process(delta: float) -> void:
	_elapsed = fposmod(_elapsed + delta, CYCLE_DURATION)
	var charge: float = 0.0
	var sheen: float = -1.0

	if _elapsed < 2.0:
		charge = _elapsed / 2.0
	elif _elapsed < 2.9:
		charge = 1.0
	elif _elapsed < 4.5:
		charge = 1.0 - (_elapsed - 2.9) / 1.6
	else:
		sheen = clampf((_elapsed - 4.5) / 1.3, 0.0, 1.0)

	_update_feedback(charge, sheen)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(720.0, 1280.0)), Color("#030713"))

	for star_index in range(64):
		var star_x: float = float((star_index * 97 + 41) % 720)
		var star_y: float = float((star_index * 173 + 83) % 1280)
		var radius: float = 0.55 + float(star_index % 3) * 0.26
		var alpha: float = 0.14 + float(star_index % 4) * 0.035
		draw_circle(Vector2(star_x, star_y), radius, Color(0.18, 0.56, 0.78, alpha))

	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(28, 72), "TOWERJUMP  /  PLATFORM ART STUDY", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20, Color("#E8DFF8"))
	draw_string(font, Vector2(30, 112), "SAME 220px WIDTH  /  SAME COLLISION  /  SAME NEON CHARGE", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color("#827A98"))
	draw_string(font, Vector2(30, 250), "A  /  SCULPTED NEON PAD", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, Color("#DCCCF5"))
	draw_string(font, Vector2(30, 570), "B  /  FLOATING ARCADE TOKEN", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, Color("#DCCCF5"))
	draw_string(font, Vector2(30, 890), "C  /  PRISMATIC HOVER SLATE", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, Color("#DCCCF5"))
	draw_string(font, Vector2(30, 1214), "CHARGE CYCLES TOGETHER  /  ORIGINAL BILATERAL EDGE FEEDBACK", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color("#827A98"))
