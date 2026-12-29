extends "res://scripts/platform/platform.gd"
## Procedural arcade platform: a thin horizontal cap over a deeper, shaded
## front face. The live bilateral neon is a seam at the cap/front break rather
## than a recessed channel. X follows gameplay width; Y remains fixed.

const REFERENCE_WIDTH: float = 220.0

var _top_landing_tween: Tween = null


func _apply_geometry() -> void:
	var total_width: float = width * width_scale
	var horizontal_scale: float = total_width / REFERENCE_WIDTH
	var half_platform_width: float = total_width * 0.5
	var visual_top: float = -19.0
	var visual_bottom: float = 23.0

	# Physics remains the exact gameplay footprint.
	var collision := RectangleShape2D.new()
	collision.size = Vector2(total_width, height)
	_collision_shape.shape = collision

	# Keep the atmospheric separation beneath the thicker, more horizontal
	# silhouette. No camera, spawn, or collision dimensions are changed.
	_set_soft_shadow_geometry(
		_hover_glow,
		half_platform_width * 1.08,
		6.5,
		visual_bottom + 5.0
	)
	_set_soft_shadow_geometry(
		_hover_shadow,
		half_platform_width * 0.90,
		3.5,
		visual_bottom + 3.0
	)
	_hover_glow.z_index = -2
	_hover_shadow.z_index = -1

	# Dark outer shell: straight top and bottom runs with deliberate chamfered
	# corners. This gives the object a recognisable horizontal arcade profile.
	_visual.visible = true
	_visual.z_index = 0
	_visual.position = Vector2.ZERO
	_visual.polygon = _build_body_shell(horizontal_scale)
	_set_polygon_uv_bounds(
		_visual,
		-half_platform_width,
		visual_top,
		half_platform_width,
		visual_bottom
	)
	_visual.color = Color.WHITE
	_visual.set_instance_shader_parameter("platform_width", total_width)
	_visual.set_instance_shader_parameter("landing_pulse", 0.0)

	# A narrow lower return creates thickness without turning the body into a
	# rounded capsule. It peeks out only below the front face.
	_depth_lip.visible = true
	_depth_lip.z_index = 1
	_depth_lip.position = Vector2.ZERO
	_depth_lip.polygon = _build_depth_lip(horizontal_scale)
	_depth_lip.color = Color(0.018, 0.010, 0.030, 1.0)

	# The front face is now the dominant depth plane: dark, tapered, and
	# deliberately faceted at its ends.
	_front_fascia.visible = true
	_front_fascia.z_index = 2
	_front_fascia.position = Vector2.ZERO
	_front_fascia.polygon = _build_front_fascia(horizontal_scale)
	_set_polygon_uv_bounds(
		_front_fascia,
		-half_platform_width * 0.96,
		-7.5,
		half_platform_width * 0.96,
		21.0
	)
	_front_fascia.color = Color.WHITE
	_front_fascia.set_instance_shader_parameter("landing_pulse", 0.0)

	# The upper deck is a thin, almost level cap. A restrained bevel border
	# gives it a hard edge without introducing extra mechanical plates.
	_top_deck_rim.visible = true
	_top_deck_rim.z_index = 3
	_top_deck_rim.position = Vector2.ZERO
	_top_deck_rim.polygon = _build_top_rim(horizontal_scale)
	_top_deck_rim.color = Color(0.19, 0.115, 0.29, 1.0)

	_top_deck.visible = true
	_top_deck.z_index = 4
	_top_deck.position = Vector2.ZERO
	_top_deck.polygon = _build_top_surface(horizontal_scale)
	_set_polygon_uv_bounds(
		_top_deck,
		-half_platform_width * 0.92,
		-16.5,
		half_platform_width * 0.92,
		-9.4
	)
	_top_deck.color = Color.WHITE
	_top_deck.set_instance_shader_parameter("landing_pulse", 0.0)

	# No dark groove or well: the neon sits directly on the cap/front seam.
	_energy_well.visible = false
	_energy_well.polygon = PackedVector2Array()

	_neon_edge.visible = true
	_neon_edge.z_index = 5
	_neon_edge.position = Vector2.ZERO
	_neon_edge.polygon = _build_neon_seam(horizontal_scale)
	_neon_edge.color = Color.WHITE
	_neon_edge.set_instance_shader_parameter("platform_width", total_width)
	_neon_edge.set_instance_shader_parameter("platform_height", height)
	_neon_edge.set_instance_shader_parameter("edge_height", 1.9)
	_neon_edge.set_instance_shader_parameter("edge_top", -7.7)
	_neon_edge.set_instance_shader_parameter("approach_charge", 0.0)
	_neon_edge.set_instance_shader_parameter("approach_target_x", 0.5)
	_neon_edge.set_instance_shader_parameter("activated", 0.0)
	_neon_edge.set_instance_shader_parameter("landing_confirm", 0.0)
	_neon_edge.set_instance_shader_parameter("idle_sheen_progress", -1.0)

	if _resonance_field != null and is_instance_valid(_resonance_field):
		_resonance_field.call(
			"configure",
			int(platform_type),
			total_width,
			height
		)


func _build_polygon(
	source_points: Array[Vector2],
	horizontal_scale: float
) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	for point in source_points:
		polygon.append(Vector2(point.x * horizontal_scale, point.y))
	return polygon


func _build_body_shell(horizontal_scale: float) -> PackedVector2Array:
	return _build_polygon([
		Vector2(-101.0, -19.0),
		Vector2(101.0, -19.0),
		Vector2(110.0, -10.0),
		Vector2(110.0, 13.0),
		Vector2(100.0, 23.0),
		Vector2(-100.0, 23.0),
		Vector2(-110.0, 13.0),
		Vector2(-110.0, -10.0)
	], horizontal_scale)


func _build_depth_lip(horizontal_scale: float) -> PackedVector2Array:
	return _build_polygon([
		Vector2(-96.0, 17.0),
		Vector2(96.0, 17.0),
		Vector2(91.0, 23.0),
		Vector2(-91.0, 23.0)
	], horizontal_scale)


func _build_front_fascia(horizontal_scale: float) -> PackedVector2Array:
	return _build_polygon([
		Vector2(-104.0, -7.5),
		Vector2(104.0, -7.5),
		Vector2(100.0, 15.0),
		Vector2(93.0, 21.0),
		Vector2(-93.0, 21.0),
		Vector2(-100.0, 15.0)
	], horizontal_scale)


func _build_top_rim(horizontal_scale: float) -> PackedVector2Array:
	return _build_polygon([
		Vector2(-97.0, -18.0),
		Vector2(97.0, -18.0),
		Vector2(104.0, -11.0),
		Vector2(104.0, -7.4),
		Vector2(-104.0, -7.4),
		Vector2(-104.0, -11.0)
	], horizontal_scale)


func _build_top_surface(horizontal_scale: float) -> PackedVector2Array:
	return _build_polygon([
		Vector2(-93.0, -16.3),
		Vector2(93.0, -16.3),
		Vector2(99.0, -10.8),
		Vector2(99.0, -9.3),
		Vector2(-99.0, -9.3),
		Vector2(-99.0, -10.8)
	], horizontal_scale)


func _build_neon_seam(horizontal_scale: float) -> PackedVector2Array:
	return _build_polygon([
		Vector2(-91.0, -7.7),
		Vector2(91.0, -7.7),
		Vector2(93.0, -6.8),
		Vector2(91.0, -5.8),
		Vector2(-91.0, -5.8),
		Vector2(-93.0, -6.8)
	], horizontal_scale)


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
