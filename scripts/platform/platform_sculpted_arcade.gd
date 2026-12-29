extends "res://scripts/platform/platform.gd"
## Procedural reconstruction of the sculpted enamel platform artwork.
## X geometry follows gameplay width; Y proportions remain fixed so wide and
## narrow platforms retain the same visual thickness and charging-inlay height.

const ART_REFERENCE_WIDTH: float = 220.0
const ART_REFERENCE_SCALE: float = ART_REFERENCE_WIDTH / 512.0
const ART_CENTER_X: float = 256.0
const ART_CENTER_Y: float = 56.0
const ART_EDGE_HEIGHT: float = 3.8
const CURVE_SAMPLES: int = 8

var _top_landing_tween: Tween = null


func _apply_geometry() -> void:
	var total_width: float = width * width_scale
	var horizontal_scale: float = total_width / ART_REFERENCE_WIDTH
	var half_platform_width: float = total_width * 0.5

	# Preserve the actual gameplay collision footprint. Artwork extends around
	# it visually, exactly as the SVG reference did, but never changes physics.
	var collision := RectangleShape2D.new()
	collision.size = Vector2(total_width, height)
	_collision_shape.shape = collision

	# Retain a subtle atmospheric shadow beneath the sculpted body.
	var visual_top: float = -20.6
	var visual_bottom: float = 22.3
	_set_soft_shadow_geometry(
		_hover_glow,
		half_platform_width * 1.08,
		7.0,
		visual_bottom + 5.0
	)
	_set_soft_shadow_geometry(
		_hover_shadow,
		half_platform_width * 0.90,
		4.0,
		visual_bottom + 3.0
	)

	# The body is one continuous curved silhouette. Its shader supplies the
	# enamel gradient and shaded lower volume.
	_depth_lip.visible = false
	_front_fascia.visible = false
	_top_deck_rim.visible = false
	_visual.visible = true
	_visual.position = Vector2.ZERO
	_visual.polygon = _build_outer_body(horizontal_scale)
	_set_polygon_uv_bounds(
		_visual,
		-half_platform_width * 0.94,
		visual_top,
		half_platform_width * 0.94,
		visual_bottom
	)
	_visual.color = Color.WHITE
	_visual.set_instance_shader_parameter("platform_width", total_width)
	_visual.set_instance_shader_parameter("landing_pulse", 0.0)

	# One inset upper surface reproduces the SVG's softly raised enamel crown.
	# Its own shader supplies the curved highlight, edge falloff and gloss.
	_top_deck.visible = true
	_top_deck.position = Vector2.ZERO
	_top_deck.polygon = _build_top_surface(horizontal_scale)
	_set_polygon_uv_bounds(
		_top_deck,
		-half_platform_width * 0.90,
		-16.5,
		half_platform_width * 0.90,
		7.8
	)
	_top_deck.color = Color.WHITE
	_top_deck.set_instance_shader_parameter("landing_pulse", 0.0)

	# The charging strip sits inside a shallow, dark-violet inlay that is
	# part of the sculpted surface, not a mechanical slot or attached frame.
	_energy_well.visible = true
	_energy_well.position = Vector2.ZERO
	_energy_well.polygon = _build_neon_inlay(horizontal_scale)
	_set_polygon_uv_bounds(
		_energy_well,
		-half_platform_width * 0.80,
		-15.1,
		half_platform_width * 0.80,
		-6.8
	)
	_energy_well.color = Color.WHITE

	# Reuse the original live bilateral neon shader unchanged. Its path matches
	# the upper/lower curves of the inlay; only X stretches with gameplay width.
	_neon_edge.visible = true
	_neon_edge.position = Vector2.ZERO
	_neon_edge.z_index = 2
	_neon_edge.polygon = _build_neon_edge(horizontal_scale)
	_neon_edge.color = Color.WHITE
	_neon_edge.set_instance_shader_parameter("platform_width", total_width)
	_neon_edge.set_instance_shader_parameter("platform_height", height)
	_neon_edge.set_instance_shader_parameter("edge_height", ART_EDGE_HEIGHT)
	_neon_edge.set_instance_shader_parameter("edge_top", -15.0)
	_neon_edge.set_instance_shader_parameter("approach_charge", 0.0)
	_neon_edge.set_instance_shader_parameter("approach_target_x", 0.5)
	_neon_edge.set_instance_shader_parameter("activated", 0.0)
	_neon_edge.set_instance_shader_parameter("landing_confirm", 0.0)
	_neon_edge.set_instance_shader_parameter("idle_sheen_progress", -1.0)

	# Keep legacy construction nodes present for the inherited controller and
	# future platform families, but they are not part of this visual design.
	_depth_lip.visible = false
	_front_fascia.visible = false
	_top_deck_rim.visible = false

	if _resonance_field != null and is_instance_valid(_resonance_field):
		_resonance_field.call(
			"configure",
			int(platform_type),
			total_width,
			height
		)


func _svg_to_local(source_point: Vector2, horizontal_scale: float) -> Vector2:
	return Vector2(
		(source_point.x - ART_CENTER_X) * ART_REFERENCE_SCALE * horizontal_scale,
		(source_point.y - ART_CENTER_Y) * ART_REFERENCE_SCALE
	)


func _append_svg_curve(
	points: PackedVector2Array,
	start_point: Vector2,
	control_one: Vector2,
	control_two: Vector2,
	end_point: Vector2,
	horizontal_scale: float
) -> void:
	for sample_index in range(1, CURVE_SAMPLES + 1):
		var t: float = float(sample_index) / float(CURVE_SAMPLES)
		var inverse_t: float = 1.0 - t
		var point := (
			start_point * inverse_t * inverse_t * inverse_t
			+ control_one * 3.0 * inverse_t * inverse_t * t
			+ control_two * 3.0 * inverse_t * t * t
			+ end_point * t * t * t
		)
		points.append(_svg_to_local(point, horizontal_scale))


func _append_svg_line(
	points: PackedVector2Array,
	source_point: Vector2,
	horizontal_scale: float
) -> void:
	points.append(_svg_to_local(source_point, horizontal_scale))


func _build_outer_body(horizontal_scale: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var p := Vector2(20.0, 46.0)
	points.append(_svg_to_local(p, horizontal_scale))

	_append_svg_curve(points, p, Vector2(19, 29), Vector2(34, 18), Vector2(55, 16), horizontal_scale)
	p = Vector2(55, 16)
	_append_svg_curve(points, p, Vector2(145, 8), Vector2(367, 10), Vector2(457, 17), horizontal_scale)
	p = Vector2(457, 17)
	_append_svg_curve(points, p, Vector2(480, 19), Vector2(494, 31), Vector2(493, 47), horizontal_scale)
	_append_svg_line(points, Vector2(489, 75), horizontal_scale)
	p = Vector2(489, 75)
	_append_svg_curve(points, p, Vector2(487, 89), Vector2(472, 98), Vector2(451, 102), horizontal_scale)
	p = Vector2(451, 102)
	_append_svg_curve(points, p, Vector2(356, 108), Vector2(158, 108), Vector2(62, 102), horizontal_scale)
	p = Vector2(62, 102)
	_append_svg_curve(points, p, Vector2(41, 99), Vector2(26, 90), Vector2(23, 76), horizontal_scale)
	p = Vector2(23, 76)
	_append_svg_curve(points, p, Vector2(18, 65), Vector2(18, 54), Vector2(20, 46), horizontal_scale)
	points.remove_at(points.size() - 1)
	return points


func _build_top_surface(horizontal_scale: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var p := Vector2(29, 47)
	points.append(_svg_to_local(p, horizontal_scale))
	_append_svg_curve(points, p, Vector2(27, 34), Vector2(41, 25), Vector2(62, 23), horizontal_scale)
	p = Vector2(62, 23)
	_append_svg_curve(points, p, Vector2(154, 15), Vector2(359, 17), Vector2(450, 24), horizontal_scale)
	p = Vector2(450, 24)
	_append_svg_curve(points, p, Vector2(472, 26), Vector2(484, 35), Vector2(480, 48), horizontal_scale)
	_append_svg_line(points, Vector2(474, 66), horizontal_scale)
	p = Vector2(474, 66)
	_append_svg_curve(points, p, Vector2(415, 72), Vector2(345, 74), Vector2(256, 74), horizontal_scale)
	p = Vector2(256, 74)
	_append_svg_curve(points, p, Vector2(167, 74), Vector2(97, 71), Vector2(38, 65), horizontal_scale)
	p = Vector2(38, 65)
	_append_svg_curve(points, p, Vector2(28, 60), Vector2(26, 52), Vector2(29, 47), horizontal_scale)
	points.remove_at(points.size() - 1)
	return points


func _build_neon_inlay(horizontal_scale: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var p := Vector2(58, 32)
	points.append(_svg_to_local(p, horizontal_scale))
	_append_svg_curve(points, p, Vector2(125, 23), Vector2(190, 21), Vector2(256, 21), horizontal_scale)
	p = Vector2(256, 21)
	_append_svg_curve(points, p, Vector2(322, 21), Vector2(387, 23), Vector2(454, 32), horizontal_scale)
	_append_svg_line(points, Vector2(451, 40), horizontal_scale)
	p = Vector2(451, 40)
	_append_svg_curve(points, p, Vector2(384, 32), Vector2(320, 30), Vector2(256, 30), horizontal_scale)
	p = Vector2(256, 30)
	_append_svg_curve(points, p, Vector2(192, 30), Vector2(128, 32), Vector2(61, 40), horizontal_scale)
	return points


func _build_neon_edge(horizontal_scale: float) -> PackedVector2Array:
	var upper_profile := PackedVector2Array()
	var p := Vector2(58, 32)
	upper_profile.append(_svg_to_local(p, horizontal_scale))
	_append_svg_curve(
		upper_profile,
		p,
		Vector2(125, 23),
		Vector2(190, 21),
		Vector2(256, 21),
		horizontal_scale
	)
	p = Vector2(256, 21)
	_append_svg_curve(
		upper_profile,
		p,
		Vector2(322, 21),
		Vector2(387, 23),
		Vector2(454, 32),
		horizontal_scale
	)

	var polygon := upper_profile.duplicate()
	for index in range(upper_profile.size() - 1, -1, -1):
		var lower_point: Vector2 = upper_profile[index]
		lower_point.y += ART_EDGE_HEIGHT
		polygon.append(lower_point)
	return polygon


func _set_polygon_uv_bounds(
	node: Polygon2D,
	left: float,
	top: float,
	right: float,
	bottom: float
) -> void:
	var polygon_uv := PackedVector2Array()
	for vertex in node.polygon:
		polygon_uv.append(Vector2(
			clampf(inverse_lerp(left, right, vertex.x), 0.0, 1.0),
			clampf(inverse_lerp(top, bottom, vertex.y), 0.0, 1.0)
		))
	node.uv = polygon_uv


func _set_top_landing_pulse(value: float) -> void:
	if is_instance_valid(_top_deck):
		_top_deck.set_instance_shader_parameter("landing_pulse", value)


func play_landing_confirmation(strength: float = 1.0) -> void:
	super.play_landing_confirmation(strength)
	if _top_landing_tween != null and _top_landing_tween.is_valid():
		_top_landing_tween.kill()
	_top_landing_tween = create_tween()
	_top_landing_tween.tween_method(
		_set_top_landing_pulse,
		0.0,
		strength,
		0.12
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_top_landing_tween.tween_method(
		_set_top_landing_pulse,
		strength,
		0.0,
		0.30
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_top_landing_tween.tween_callback(
		func() -> void:
			_top_landing_tween = null
	)


func reset_landing_feedback_visual() -> void:
	super.reset_landing_feedback_visual()
	if _top_landing_tween != null and _top_landing_tween.is_valid():
		_top_landing_tween.kill()
	_top_landing_tween = null
	_set_top_landing_pulse(0.0)
