extends Node2D
## Rebuilds the player orb from flowing pixel fragments after a failed climb.
## The effect is intentionally self-contained so lives/checkpoint logic can be
## connected later without changing the visual sequence.

const ENERGY_ATLAS: Texture2D = preload("res://assets/particles/energy_particle_atlas.png")
const SOFT_ENERGY_PARTICLE: Texture2D = preload("res://assets/particles/soft_energy_particle.png")
const FRAGMENT_COUNT: int = 84
const EFFECT_DURATION: float = 1.02

const FRAGMENT_COLORS: Array[Color] = [
	Color(0.18, 0.82, 1.34, 1.0),
	Color(0.34, 0.58, 1.42, 1.0),
	Color(0.72, 0.34, 1.34, 1.0),
	Color(1.18, 0.30, 1.02, 1.0),
	Color(0.88, 0.72, 1.42, 1.0),
	Color(0.46, 1.05, 1.18, 1.0)
]

@onready var _ball_visual: Sprite2D = get_parent().get_node("Visual") as Sprite2D
@onready var _rim_aura: Sprite2D = get_parent().get_node("RimAura") as Sprite2D
@onready var _trail_visual: CanvasItem = get_parent().get_node("TrailVisual") as CanvasItem

var _rng := RandomNumberGenerator.new()
var _additive_material: CanvasItemMaterial
var _square_texture: AtlasTexture
var _diamond_texture: AtlasTexture
var _shard_texture: AtlasTexture
var _playing: bool = false


func _ready() -> void:
	z_index = 4
	_rng.randomize()

	_additive_material = CanvasItemMaterial.new()
	_additive_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_square_texture = _make_atlas_texture(Rect2(64.0, 0.0, 16.0, 16.0))
	_diamond_texture = _make_atlas_texture(Rect2(16.0, 0.0, 16.0, 16.0))
	_shard_texture = _make_atlas_texture(Rect2(48.0, 0.0, 16.0, 16.0))


func _make_atlas_texture(region: Rect2) -> AtlasTexture:
	var atlas_texture := AtlasTexture.new()
	atlas_texture.atlas = ENERGY_ATLAS
	atlas_texture.region = region
	return atlas_texture


## Plays the complete reveal and returns only when the orb is ready for control.
func play() -> void:
	if _playing:
		return

	_playing = true
	var original_visual_modulate: Color = _ball_visual.modulate
	var original_aura_modulate: Color = _rim_aura.modulate
	var original_visual_scale: Vector2 = _ball_visual.scale
	var original_aura_scale: Vector2 = _rim_aura.scale
	var trail_was_visible: bool = _trail_visual.visible

	_trail_visual.visible = false
	_ball_visual.modulate = Color(
		original_visual_modulate.r,
		original_visual_modulate.g,
		original_visual_modulate.b,
		0.0
	)
	_rim_aura.modulate = Color(
		original_aura_modulate.r,
		original_aura_modulate.g,
		original_aura_modulate.b,
		0.0
	)
	_ball_visual.scale = original_visual_scale * 0.72
	_rim_aura.scale = original_aura_scale * 0.48

	_spawn_expanding_ring(
		38.0,
		Color(0.22, 0.86, 1.35, 1.0),
		0.12,
		0.78,
		0.20,
		2.10,
		2.7
	)
	_spawn_expanding_ring(
		25.0,
		Color(1.02, 0.38, 1.35, 1.0),
		0.27,
		0.62,
		0.16,
		1.85,
		2.0
	)
	_spawn_core_flash()
	_spawn_pixel_fragments()
	_reveal_orb(original_visual_modulate, original_visual_scale)
	_reveal_aura(original_aura_modulate, original_aura_scale)

	var finish_tween := create_tween()
	finish_tween.tween_interval(EFFECT_DURATION)
	await finish_tween.finished

	_ball_visual.modulate = original_visual_modulate
	_ball_visual.scale = original_visual_scale
	_rim_aura.modulate = original_aura_modulate
	_rim_aura.scale = original_aura_scale
	_trail_visual.visible = trail_was_visible
	_playing = false


func _spawn_core_flash() -> void:
	var glow := Sprite2D.new()
	glow.name = "MaterializationCoreFlash"
	glow.texture = SOFT_ENERGY_PARTICLE
	glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	glow.material = _additive_material
	glow.modulate = Color(0.30, 0.78, 1.35, 0.0)
	glow.scale = Vector2(0.48, 0.48)
	glow.z_index = 1
	add_child(glow)

	var glow_tween := create_tween()
	glow_tween.tween_interval(0.06)
	glow_tween.tween_property(
		glow,
		"modulate",
		Color(0.32, 0.82, 1.42, 0.62),
		0.14
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	glow_tween.parallel().tween_property(
		glow,
		"scale",
		Vector2(1.55, 1.55),
		0.14
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	glow_tween.tween_property(
		glow,
		"modulate",
		Color(0.32, 0.82, 1.42, 0.0),
		0.52
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	glow_tween.parallel().tween_property(
		glow,
		"scale",
		Vector2(2.65, 2.65),
		0.52
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	glow_tween.tween_callback(Callable(glow, "queue_free"))


func _spawn_expanding_ring(
	ring_radius: float,
	ring_color: Color,
	delay: float,
	duration: float,
	start_scale: float,
	end_scale: float,
	line_width: float
) -> void:
	var ring := Line2D.new()
	ring.name = "MaterializationWave"
	ring.width = line_width
	ring.antialiased = true
	ring.joint_mode = Line2D.LINE_JOINT_ROUND
	ring.begin_cap_mode = Line2D.LINE_CAP_ROUND
	ring.end_cap_mode = Line2D.LINE_CAP_ROUND
	ring.material = _additive_material

	var gradient := Gradient.new()
	gradient.set_color(0, ring_color)
	gradient.set_color(
		1,
		Color(ring_color.r * 0.52, ring_color.g * 0.52, ring_color.b * 0.52, 0.0)
	)
	ring.gradient = gradient

	for point_index in range(65):
		var angle: float = TAU * float(point_index) / 64.0
		ring.add_point(Vector2(cos(angle), sin(angle)) * ring_radius)
	ring.add_point(ring.get_point_position(0))
	ring.scale = Vector2.ONE * start_scale
	ring.modulate = Color(1.0, 1.0, 1.0, 0.86)
	ring.z_index = 2
	add_child(ring)

	var ring_tween := create_tween().set_parallel(true)
	ring_tween.tween_property(
		ring,
		"scale",
		Vector2.ONE * end_scale,
		duration
	).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	ring_tween.tween_property(
		ring,
		"modulate",
		Color(1.0, 1.0, 1.0, 0.0),
		duration
	).set_delay(delay).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	ring_tween.tween_callback(Callable(ring, "queue_free")).set_delay(delay + duration + 0.03)


func _spawn_pixel_fragments() -> void:
	for fragment_index in range(FRAGMENT_COUNT):
		var angle: float = (
			TAU * float(fragment_index) / float(FRAGMENT_COUNT)
			+ _rng.randf_range(-0.085, 0.085)
		)
		var radial := Vector2(cos(angle), sin(angle))
		var source_radius: float = _rng.randf_range(64.0, 126.0)
		var source_position: Vector2 = radial * source_radius

		var destination_angle: float = angle + _rng.randf_range(-0.52, 0.52)
		var destination_radius: float = sqrt(_rng.randf()) * _rng.randf_range(8.0, 24.0)
		var destination_position := Vector2(
			cos(destination_angle),
			sin(destination_angle)
		) * destination_radius

		var swirl_direction: float = -1.0 if fragment_index % 2 == 0 else 1.0
		var swirl_offset: float = _rng.randf_range(10.0, 27.0) * swirl_direction
		var tangent := Vector2(-radial.y, radial.x)
		var midpoint: Vector2 = source_position.lerp(destination_position, 0.48)
		midpoint += tangent * swirl_offset

		var fragment := Sprite2D.new()
		fragment.name = "MaterializationPixel"
		fragment.texture = _choose_fragment_texture()
		fragment.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fragment.material = _additive_material
		fragment.position = source_position
		fragment.z_index = 3

		var fragment_color: Color = FRAGMENT_COLORS[
			_rng.randi_range(0, FRAGMENT_COLORS.size() - 1)
		]
		var target_scale: float = _rng.randf_range(0.34, 0.76)
		fragment.scale = Vector2.ONE * target_scale * _rng.randf_range(0.22, 0.48)
		fragment.modulate = Color(
			fragment_color.r,
			fragment_color.g,
			fragment_color.b,
			0.0
		)
		add_child(fragment)

		var delay: float = _rng.randf_range(0.0, 0.15)
		var travel_time: float = _rng.randf_range(0.38, 0.59)
		var visible_color := Color(
			fragment_color.r,
			fragment_color.g,
			fragment_color.b,
			_rng.randf_range(0.78, 1.0)
		)
		var invisible_color := Color(
			fragment_color.r,
			fragment_color.g,
			fragment_color.b,
			0.0
		)

		var movement_tween := create_tween()
		movement_tween.tween_interval(delay)
		movement_tween.tween_property(
			fragment,
			"position",
			midpoint,
			travel_time * 0.44
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
		movement_tween.tween_property(
			fragment,
			"position",
			destination_position,
			travel_time * 0.56
		).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)

		var appearance_tween := create_tween()
		appearance_tween.tween_interval(delay)
		appearance_tween.tween_property(
			fragment,
			"modulate",
			visible_color,
			0.10
		).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		appearance_tween.tween_interval(travel_time * 0.70)
		appearance_tween.tween_property(
			fragment,
			"modulate",
			invisible_color,
			0.18
		).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		appearance_tween.tween_callback(Callable(fragment, "queue_free"))

		var scale_tween := create_tween()
		scale_tween.tween_interval(delay)
		scale_tween.tween_property(
			fragment,
			"scale",
			Vector2.ONE * target_scale,
			0.16
		).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _choose_fragment_texture() -> AtlasTexture:
	var roll: float = _rng.randf()
	if roll < 0.62:
		return _square_texture
	if roll < 0.84:
		return _diamond_texture
	return _shard_texture


func _reveal_orb(original_modulate: Color, original_scale: Vector2) -> void:
	var reveal_tween := create_tween()
	reveal_tween.tween_interval(0.52)
	reveal_tween.tween_property(
		_ball_visual,
		"modulate",
		original_modulate,
		0.19
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	reveal_tween.parallel().tween_property(
		_ball_visual,
		"scale",
		original_scale * 1.10,
		0.19
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	reveal_tween.tween_property(
		_ball_visual,
		"scale",
		original_scale,
		0.14
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _reveal_aura(original_modulate: Color, original_scale: Vector2) -> void:
	var aura_tween := create_tween()
	aura_tween.tween_interval(0.42)
	aura_tween.tween_property(
		_rim_aura,
		"modulate",
		original_modulate,
		0.23
	).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	aura_tween.parallel().tween_property(
		_rim_aura,
		"scale",
		original_scale * 1.16,
		0.23
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	aura_tween.tween_property(
		_rim_aura,
		"scale",
		original_scale,
		0.18
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
