extends "res://scripts/platform/platform.gd"
## Illustrated sculpted-enamel variant. Gameplay and charging behavior are
## inherited; only the platform artwork and the edge's inlay placement differ.

const ART_TEXTURE_WIDTH: float = 512.0
const ART_TEXTURE_HEIGHT: float = 112.0
const ART_REFERENCE_PLATFORM_WIDTH: float = 220.0
const ARTWORK_EDGE_HALF_WIDTH: float = 85.0
const ARTWORK_EDGE_HEIGHT: float = 3.8
const ARTWORK_EDGE_TOP: float = -13.0

@onready var _artwork: Sprite2D = $Artwork

var _artwork_landing_tween: Tween = null
var _artwork_base_scale: Vector2 = Vector2.ONE


func _apply_geometry() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width * width_scale, height)
	_collision_shape.shape = shape

	var half_platform_width: float = half_width()
	var platform_scale: float = width * width_scale / ART_REFERENCE_PLATFORM_WIDTH
	var artwork_scale: float = width * width_scale / ART_TEXTURE_WIDTH
	_artwork_base_scale = Vector2.ONE * artwork_scale
	_artwork.scale = _artwork_base_scale
	_artwork.position = Vector2(0.0, 0.0)
	_artwork.visible = true
	_artwork.z_index = 0
	_artwork.set_instance_shader_parameter("landing_pulse", 0.0)

	# Retain a restrained atmospheric hover shadow, but disable the old
	# mechanical geometry layers. The SVG is the complete body artwork.
	var visual_top: float = -ART_TEXTURE_HEIGHT * artwork_scale * 0.5
	var visual_bottom: float = ART_TEXTURE_HEIGHT * artwork_scale * 0.5
	_set_soft_shadow_geometry(
		_hover_glow,
		half_platform_width * 1.10,
		7.0,
		visual_bottom + 5.0
	)
	_set_soft_shadow_geometry(
		_hover_shadow,
		half_platform_width * 0.86,
		4.0,
		visual_bottom + 3.0
	)

	_depth_lip.visible = false
	_visual.visible = false
	_front_fascia.visible = false
	_top_deck_rim.visible = false
	_top_deck.visible = false
	_energy_well.visible = false

	# The original live edge is seated precisely in the shallow inlay drawn
	# into the SVG. Its original bilateral charge shader is not modified.
	_neon_edge.polygon = _build_artwork_edge_polygon(platform_scale)
	_neon_edge.color = Color.WHITE
	_neon_edge.z_index = 1
	_neon_edge.set_instance_shader_parameter("platform_width", width * width_scale)
	_neon_edge.set_instance_shader_parameter("platform_height", height)
	_neon_edge.set_instance_shader_parameter("edge_height", ARTWORK_EDGE_HEIGHT * platform_scale)
	_neon_edge.set_instance_shader_parameter("edge_top", ARTWORK_EDGE_TOP * platform_scale)
	_neon_edge.set_instance_shader_parameter("approach_charge", 0.0)
	_neon_edge.set_instance_shader_parameter("approach_target_x", 0.5)
	_neon_edge.set_instance_shader_parameter("activated", 0.0)
	_neon_edge.set_instance_shader_parameter("landing_confirm", 0.0)
	_neon_edge.set_instance_shader_parameter("idle_sheen_progress", -1.0)

	if _resonance_field != null and is_instance_valid(_resonance_field):
		_resonance_field.call(
			"configure",
			int(platform_type),
			width * width_scale,
			height
		)


func _build_artwork_edge_polygon(scale_factor: float) -> PackedVector2Array:
	var upper_profile: Array[Vector2] = [
		Vector2(-ARTWORK_EDGE_HALF_WIDTH, -10.3),
		Vector2(-56.0, -14.2),
		Vector2(-28.0, -14.8),
		Vector2(0.0, -15.0),
		Vector2(28.0, -14.8),
		Vector2(56.0, -14.2),
		Vector2(ARTWORK_EDGE_HALF_WIDTH, -10.3)
	]
	var polygon := PackedVector2Array()
	for upper_point in upper_profile:
		polygon.append(upper_point * scale_factor)
	for index in range(upper_profile.size() - 1, -1, -1):
		var lower_point: Vector2 = upper_profile[index] * scale_factor
		polygon.append(
			lower_point + Vector2(0.0, ARTWORK_EDGE_HEIGHT * scale_factor)
		)
	return polygon


func _set_artwork_landing_pulse(value: float) -> void:
	if is_instance_valid(_artwork):
		_artwork.set_instance_shader_parameter("landing_pulse", value)


func play_landing_confirmation(strength: float = 1.0) -> void:
	super.play_landing_confirmation(strength)
	if _artwork_landing_tween != null and _artwork_landing_tween.is_valid():
		_artwork_landing_tween.kill()
	_artwork_landing_tween = create_tween()
	_artwork_landing_tween.tween_method(
		_set_artwork_landing_pulse,
		0.0,
		strength,
		0.12
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_artwork_landing_tween.tween_method(
		_set_artwork_landing_pulse,
		strength,
		0.0,
		0.30
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_artwork_landing_tween.tween_callback(
		func() -> void:
			_artwork_landing_tween = null
	)


func reset_landing_feedback_visual() -> void:
	super.reset_landing_feedback_visual()
	if _artwork_landing_tween != null and _artwork_landing_tween.is_valid():
		_artwork_landing_tween.kill()
	_artwork_landing_tween = null
	_set_artwork_landing_pulse(0.0)
