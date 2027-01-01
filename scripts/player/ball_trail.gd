extends Node2D

## Visual energy trail for the player ball.
## The trail is layered: a soft outer aura, a turbulent inner stream, staggered
## plasma filaments with a small terminal fork, and landing-triggered aura fragments.
## This script only controls visuals; ball movement and collision remain in ball.gd.

@export_category("Trail History")
@export var max_points: int = 27
@export var min_distance: float = 2.0
@export var max_segment_distance: float = 120.0
@export_range(0.0, 40.0, 1.0) var trail_head_offset: float = 28.0

const TRAIL_CURVE_SUBDIVISIONS: int = 3
const ATTACHMENT_WIDTH_CURVE_RESAMPLES: int = 48
const ORB_RIM_CENTER_RADIUS_RATIO: float = 0.93
const SURFACE_BURST_PIECE_COUNT: int = 4
const SURFACE_BURST_SPACING: float = 0.055

@export_category("Visual Palette")
@export_enum("Electric Blue", "Rich Violet") var visual_palette: int = 0

@export_category("Comet Shedding")
@export var shedding_enabled: bool = true

@export_category("Energy Release")
@export_range(1, 20, 1) var full_release_every_landings: int = 5
@export_range(0.0, 1.0, 0.01) var full_release_filament_chance: float = 0.72

@onready var _energy_line: Line2D = $EnergyLine
@onready var _trail_aura: Line2D = $TrailAura
@onready var _unified_shape: MeshInstance2D = get_node_or_null("UnifiedCometShape") as MeshInstance2D
@onready var _unified_contour: Line2D = get_node_or_null("UnifiedCometContour") as Line2D
@onready var _ball_visual: Sprite2D = get_parent().get_node("Visual") as Sprite2D
@onready var _rim_aura: Sprite2D = get_parent().get_node_or_null("RimAura") as Sprite2D

var _points: Array[Vector2] = []
var _particle_emitters: Array[GPUParticles2D] = []
var _previous_ball_position: Vector2 = Vector2.ZERO
var _trail_time: float = 0.0
var _last_emission_direction: Vector2 = Vector2.DOWN
var _ball_surface_radius: float = 29.9
var _ball_visual_rest_scale: Vector2 = Vector2.ONE
var _trail_aura_authored_width_curve: Curve
var _trail_aura_attachment_width_curve: Curve
var _surface_burst_remaining: int = 0
var _surface_burst_clock: float = 0.0
var _shed_sequence: int = 0
var _detached_shed_fragments: Array[Dictionary] = []
var _landing_surface_streaks: Array[Dictionary] = []
var _surface_fragment_material: ShaderMaterial
var _landing_impact_material: CanvasItemMaterial
var _visual_rng := RandomNumberGenerator.new()
var _energy_filaments: Array[Dictionary] = []
var _pulse_active: bool = false
var _pulse_progress: float = -1.0
var _activation_boost_pulse_active: bool = false
var _activation_boost_pulse_progress: float = -1.0
var _activation_boost_pulse_strength: float = 0.0
var _activation_boost_pulse_speed: float = 2.45
var _pulse_filament_progress: float = 0.48
var _pulse_filament_enabled: bool = false
var _pulse_filament_spawned: bool = false
var _confirmed_landing_count: int = 0
var _landing_release_pending: bool = false
var _landing_release_after_reverse: bool = false

var _landing_approach_platform: Node2D = null
var _landing_anticipation_target: float = 0.0
var _landing_anticipation: float = 0.0
var _landing_confirmation_elapsed: float = -1.0
var _landing_confirmation_strength: float = 0.0
var _landing_trail_kick_elapsed: float = -1.0
var _landing_trail_kick_strength: float = 0.0
var _landing_trail_kick_progress: float = 0.0
var _landing_rim_elapsed: float = -1.0
var _landing_rim_strength: float = 0.0

# Full-ribbon releases are landing-driven; the inward discharge remains the regular landing response.
const ENERGY_PULSE_SPEED: float = 0.62
const ENERGY_PULSE_END: float = 0.94
const ENERGY_FILAMENT_MAX_ACTIVE: int = 8
const LANDING_TRAIL_KICK_DURATION: float = 0.32
const LANDING_CONFIRMATION_DURATION: float = 0.26
const LANDING_RIM_CONFIRMATION_DURATION: float = 0.38
const LANDING_ANTICIPATION_RESPONSE: float = 10.0

# Persistent Combo tint follows the same Good / Epic / Perfect palette as the
# orb indicators, while the rest of the comet retains its current zone palette.
const COMBO_GOOD_TINT := Vector3(0.24, 1.02, 1.42)
const COMBO_EPIC_TINT := Vector3(2.0, 0.20, 2.35)
const COMBO_PERFECT_TINT := Vector3(1.08, 1.80, 2.25)
const COMBO_BLEND_IN_RATE: float = 3.8
const COMBO_BLEND_OUT_RATE: float = 2.8

# Persistent COMBO accents live just outside the ribbon silhouette. They are
# separate from the stronger, landing-triggered full-release filaments.
const COMBO_FILAMENT_MAX_ACTIVE: int = 3
const COMBO_FILAMENT_INTERVAL_MIN: float = 0.20
const COMBO_FILAMENT_INTERVAL_MAX: float = 0.34
const COMBO_FILAMENT_LIFETIME_MIN: float = 0.32
const COMBO_FILAMENT_LIFETIME_MAX: float = 0.62

var _latest_trail_path: Array[Vector2] = []
var _latest_trail_distances: Array[float] = []
var _latest_trail_tangents: Array[Vector2] = []
var _latest_trail_normals: Array[Vector2] = []
var _latest_trail_half_widths: Array[float] = []
var _latest_trail_total_distance: float = 0.0
var _landing_burst_path: Array[Vector2] = []
var _landing_burst_distances: Array[float] = []
var _landing_burst_tangents: Array[Vector2] = []
var _landing_burst_normals: Array[Vector2] = []
var _landing_burst_half_widths: Array[float] = []
var _landing_burst_total_distance: float = 0.0
var _landing_burst_snapshot_valid: bool = false

var _combo_energy_current: float = 0.0
var _combo_energy_target: float = 0.0
var _combo_tint: Vector3 = COMBO_GOOD_TINT
var _combo_filaments: Array[Dictionary] = []
var _combo_filament_spawn_clock: float = 0.0
var _combo_filament_next_spawn: float = 0.22

func _ready() -> void:
	z_index = -1
	_previous_ball_position = global_position
	_visual_rng.randomize()
	_combo_filament_next_spawn = _visual_rng.randf_range(COMBO_FILAMENT_INTERVAL_MIN, COMBO_FILAMENT_INTERVAL_MAX)
	_ball_surface_radius = _measure_ball_surface_radius()
	_ball_visual_rest_scale = _ball_visual.scale if _ball_visual != null else Vector2.ONE
	_initialize_attachment_width_curve()
	if _unified_shape != null:
		_unified_shape.mesh = ArrayMesh.new()

	for node_name in ["TrailParticles"]:
		var emitter := get_node_or_null(node_name) as GPUParticles2D
		if emitter != null:
			_particle_emitters.append(emitter)

	_apply_visual_palette()
	_initialize_surface_fragment_material()
	_initialize_landing_impact_material()
	call_deferred("_connect_landing_feedback")
	_update_trail_lines()
	_update_rim_breath()


func _initialize_attachment_width_curve() -> void:
	if _trail_aura == null or _trail_aura.width_curve == null:
		return

	# Keep the authored profile untouched. The clipped Line2D path begins partway
	# along the original trail, so its display curve must begin at that same
	# original progress instead of restarting at the narrowest neck value.
	_trail_aura_authored_width_curve = _trail_aura.width_curve.duplicate() as Curve
	_trail_aura_attachment_width_curve = Curve.new()
	_trail_aura_attachment_width_curve.bake_resolution = 256
	for index in range(ATTACHMENT_WIDTH_CURVE_RESAMPLES + 1):
		var progress: float = float(index) / float(ATTACHMENT_WIDTH_CURVE_RESAMPLES)
		var width_factor: float = _trail_aura_authored_width_curve.sample_baked(progress)
		_trail_aura_attachment_width_curve.add_point(
			Vector2(progress, width_factor),
			0.0,
			0.0,
			Curve.TANGENT_LINEAR,
			Curve.TANGENT_LINEAR
		)


func _update_attachment_width_curve(start_progress: float) -> void:
	if (
		_trail_aura_authored_width_curve == null
		or _trail_aura_attachment_width_curve == null
		or _trail_aura == null
	):
		return

	if start_progress <= 0.0001:
		if _trail_aura.width_curve != _trail_aura_authored_width_curve:
			_trail_aura.width_curve = _trail_aura_authored_width_curve
		return

	for index in range(ATTACHMENT_WIDTH_CURVE_RESAMPLES + 1):
		var curve_progress: float = float(index) / float(ATTACHMENT_WIDTH_CURVE_RESAMPLES)
		var source_progress: float = lerpf(start_progress, 1.0, curve_progress)
		_trail_aura_attachment_width_curve.set_point_value(
			index,
			_trail_aura_authored_width_curve.sample_baked(source_progress)
		)
	if _trail_aura.width_curve != _trail_aura_attachment_width_curve:
		_trail_aura.width_curve = _trail_aura_attachment_width_curve


func _initialize_surface_fragment_material() -> void:
	# Larger surface fragments reuse the comet shader with boosted alpha.
	var body_material := _unified_shape.material as ShaderMaterial
	if body_material != null:
		_surface_fragment_material = body_material.duplicate() as ShaderMaterial
		_surface_fragment_material.set_shader_parameter("fragment_alpha_boost", 2.25)




func _initialize_landing_impact_material() -> void:
	# Landing sparks use a brief additive accent separate from the larger
	# translucent fragments shed by the comet trail.
	var landing_material := CanvasItemMaterial.new()
	landing_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_landing_impact_material = landing_material

func _measure_ball_surface_radius() -> float:
	if _ball_visual == null or _ball_visual.texture == null:
		return 29.9

	var texture_image: Image = _ball_visual.texture.get_image()
	if texture_image == null or texture_image.is_empty():
		var texture_size: Vector2 = _ball_visual.texture.get_size()
		var scale_x: float = absf(_ball_visual.global_scale.x)
		var scale_y: float = absf(_ball_visual.global_scale.y)
		return minf(texture_size.x * scale_x, texture_size.y * scale_y) * 0.5

	var image_size: Vector2i = texture_image.get_size()
	var image_center := Vector2(
		(float(image_size.x) - 1.0) * 0.5,
		(float(image_size.y) - 1.0) * 0.5
	)
	var max_radius: float = minf(image_size.x, image_size.y) * 0.5
	var step_size: float = 0.25
	var sample_count: int = int(ceil(max_radius / step_size))
	var angle_count: int = 256
	var radius_sum: float = 0.0
	var measured_rays: int = 0

	# Measure the mask's 50% alpha boundary once. This sets the contour root
	# against the real sprite edge without wrapping a separate hood around it.
	for angle_index in range(angle_count):
		var angle: float = TAU * float(angle_index) / float(angle_count)
		var direction := Vector2(cos(angle), sin(angle))
		var previous_radius: float = 0.0
		var previous_alpha: float = _sample_image_alpha_bilinear(texture_image, image_center)
		var crossing_radius: float = max_radius
		var found_edge: bool = false

		for sample_index in range(1, sample_count + 1):
			var current_radius: float = minf(float(sample_index) * step_size, max_radius)
			var sample_position: Vector2 = image_center + direction * current_radius
			var current_alpha: float = _sample_image_alpha_bilinear(texture_image, sample_position)
			if current_alpha < 0.5:
				var alpha_span: float = previous_alpha - current_alpha
				var crossing_t: float = 0.0
				if alpha_span > 0.001:
					crossing_t = clampf((previous_alpha - 0.5) / alpha_span, 0.0, 1.0)
				crossing_radius = lerp(previous_radius, current_radius, crossing_t)
				found_edge = true
				break
			previous_radius = current_radius
			previous_alpha = current_alpha

		if found_edge:
			radius_sum += crossing_radius
			measured_rays += 1

	if measured_rays == 0:
		var fallback_size: Vector2 = _ball_visual.texture.get_size()
		var fallback_scale_x: float = absf(_ball_visual.global_scale.x)
		var fallback_scale_y: float = absf(_ball_visual.global_scale.y)
		return minf(fallback_size.x * fallback_scale_x, fallback_size.y * fallback_scale_y) * 0.5

	var texture_radius: float = radius_sum / float(measured_rays)
	var world_scale: float = (
		absf(_ball_visual.global_scale.x) + absf(_ball_visual.global_scale.y)
	) * 0.5
	return texture_radius * world_scale


func _sample_image_alpha_bilinear(texture_image: Image, image_position: Vector2) -> float:
	var max_x: float = float(texture_image.get_width() - 1)
	var max_y: float = float(texture_image.get_height() - 1)
	var x: float = clampf(image_position.x, 0.0, max_x)
	var y: float = clampf(image_position.y, 0.0, max_y)
	var x0: int = int(floor(x))
	var y0: int = int(floor(y))
	var x1: int = mini(x0 + 1, texture_image.get_width() - 1)
	var y1: int = mini(y0 + 1, texture_image.get_height() - 1)
	var tx: float = x - float(x0)
	var ty: float = y - float(y0)
	var top_alpha: float = lerp(
		texture_image.get_pixel(x0, y0).a,
		texture_image.get_pixel(x1, y0).a,
		tx
	)
	var bottom_alpha: float = lerp(
		texture_image.get_pixel(x0, y1).a,
		texture_image.get_pixel(x1, y1).a,
		tx
	)
	return lerp(top_alpha, bottom_alpha, ty)


func _get_exposed_flank_points(
	edge_points: Array[Vector2],
	ball_center: Vector2,
	contour_radius: float
) -> Array[Vector2]:
	var exposed_points: Array[Vector2] = []
	if edge_points.size() < 2:
		return exposed_points

	var radius_squared: float = contour_radius * contour_radius
	var first_offset: Vector2 = edge_points[0] - ball_center
	if first_offset.length_squared() >= radius_squared:
		# Defensive fallback if a future trail profile begins outside the orb.
		exposed_points.append(edge_points[0])
		for point_index in range(1, edge_points.size()):
			exposed_points.append(edge_points[point_index])
		return exposed_points

	# Hide the contour while its real trail edge lies inside the orb. Its first
	# visible point is the exact segment/circle intersection with the rim ridge.
	for point_index in range(1, edge_points.size()):
		var segment_start: Vector2 = edge_points[point_index - 1]
		var segment_end: Vector2 = edge_points[point_index]
		var start_offset: Vector2 = segment_start - ball_center
		var end_offset: Vector2 = segment_end - ball_center
		var start_inside: bool = start_offset.length_squared() < radius_squared
		var end_inside: bool = end_offset.length_squared() < radius_squared

		if start_inside and not end_inside:
			exposed_points.append(
				_segment_circle_exit_intersection(
					segment_start, segment_end, ball_center, contour_radius
				)
			)
			for remaining_index in range(point_index, edge_points.size()):
				exposed_points.append(edge_points[remaining_index])
			return exposed_points

	return exposed_points


func _segment_circle_exit_intersection(
	segment_start: Vector2,
	segment_end: Vector2,
	circle_center: Vector2,
	circle_radius: float
) -> Vector2:
	var segment: Vector2 = segment_end - segment_start
	var offset: Vector2 = segment_start - circle_center
	var a: float = segment.length_squared()
	if a < 0.0001:
		return segment_start

	var b: float = 2.0 * offset.dot(segment)
	var c_value: float = offset.length_squared() - circle_radius * circle_radius
	var discriminant: float = maxf(b * b - 4.0 * a * c_value, 0.0)
	var t: float = (-b + sqrt(discriminant)) / (2.0 * a)
	return segment_start + segment * clampf(t, 0.0, 1.0)


func _process(delta: float) -> void:
	var ball := get_parent() as CharacterBody2D
	if ball == null:
		return

	_trail_time += delta
	_update_combo_energy(delta)
	if not shedding_enabled:
		_surface_burst_remaining = 0
		_surface_burst_clock = 0.0
	var current_world_position: Vector2 = ball.global_position
	var movement: Vector2 = current_world_position - _previous_ball_position
	var distance_from_trail: float = movement.length()

	if _points.is_empty() or distance_from_trail > max_segment_distance:
		# Do not draw a ribbon across teleports, screen-wrap jumps, or other
		# large discontinuities in the sampled trajectory.
		_points.clear()
		_points.append(current_world_position)
	elif _points[0].distance_to(current_world_position) >= min_distance:
		_points.push_front(current_world_position)
		while _points.size() > max_points:
			_points.pop_back()

	_update_trail_lines(delta)
	_update_energy_pulse(delta)
	_update_activation_boost_pulse(delta)
	_update_landing_response(delta)
	_update_detached_shed_fragments(delta)
	_update_landing_surface_streaks(delta)
	_update_energy_filaments(delta)
	_update_combo_filaments(delta)
	_update_rim_breath()
	_update_particle_emitters(current_world_position, movement, distance_from_trail)
	_previous_ball_position = current_world_position


func _update_combo_energy(delta: float) -> void:
	# Smoothly transition the whole comet into/out of its persistent Combo state.
	# The shaders supply the moving currents; this value only controls their state.
	var blend_rate: float = (
		COMBO_BLEND_IN_RATE
		if _combo_energy_target > _combo_energy_current
		else COMBO_BLEND_OUT_RATE
	)
	_combo_energy_current = move_toward(
		_combo_energy_current,
		_combo_energy_target,
		delta * blend_rate
	)

	_apply_combo_state_to_material(_unified_shape)
	_apply_combo_state_to_material(_energy_line)
	_apply_combo_state_to_material(_trail_aura)
	_apply_combo_state_to_material(_rim_aura)
	_apply_combo_state_to_material(_ball_visual)


func _apply_combo_state_to_material(item: CanvasItem) -> void:
	if item == null or not is_instance_valid(item):
		return
	var shader_material := item.material as ShaderMaterial
	if shader_material == null:
		return
	shader_material.set_shader_parameter("combo_energy", _combo_energy_current)
	shader_material.set_shader_parameter("combo_tint", _combo_tint)


func _on_combo_state_changed(state: Dictionary) -> void:
	var combo_active: bool = bool(state.get("combo_active", false))
	_combo_energy_target = 1.0 if combo_active else 0.0

	match str(state.get("quality", "GOOD")):
		"EPIC":
			_combo_tint = COMBO_EPIC_TINT
		"PERFECT":
			_combo_tint = COMBO_PERFECT_TINT
		_:
			_combo_tint = COMBO_GOOD_TINT


func _update_rim_breath() -> void:
	# Keep the orb rim, its outer halo, and the trail response visually linked.
	var breathing: float = 0.5 + 0.5 * sin(_trail_time * 1.35)
	var rim_breath: float = lerp(0.72, 1.0, breathing)
	rim_breath += _landing_anticipation * 0.12
	rim_breath += _landing_confirmation_strength * 0.10
	rim_breath += _landing_rim_strength * 0.20
	if _pulse_active:
		var pulse_origin_flash: float = 1.0 - smoothstep(0.0, 0.18, _pulse_progress)
		rim_breath += pulse_origin_flash * 0.18
	rim_breath = clampf(rim_breath, 0.0, 1.35)
	var orb_material := _ball_visual.material as ShaderMaterial
	if orb_material != null:
		orb_material.set_shader_parameter("rim_breath", rim_breath)
	if _rim_aura != null:
		var rim_aura_material := _rim_aura.material as ShaderMaterial
		if rim_aura_material != null:
			rim_aura_material.set_shader_parameter("rim_breath", rim_breath)
	if _unified_contour != null:
		var contour_modulate := Color(rim_breath, rim_breath, rim_breath, 1.0)
		if _combo_energy_current > 0.001:
			var contour_tint: Vector3 = _combo_tint.normalized()
			var quality_tint := Color(contour_tint.x, contour_tint.y, contour_tint.z, 1.0)
			contour_modulate = contour_modulate.lerp(
				quality_tint,
				_combo_energy_current * 0.16
			)
		_unified_contour.modulate = contour_modulate


func _get_ball_head_radius_along(direction: Vector2) -> float:
	if _ball_visual == null:
		return _ball_surface_radius
	var rest_x: float = maxf(absf(_ball_visual_rest_scale.x), 0.001)
	var rest_y: float = maxf(absf(_ball_visual_rest_scale.y), 0.001)
	var scale_ratio := Vector2(
		absf(_ball_visual.scale.x) / rest_x,
		absf(_ball_visual.scale.y) / rest_y
	)
	var scaled_direction := Vector2(
		direction.x * scale_ratio.x,
		direction.y * scale_ratio.y
	)
	return _ball_surface_radius * scaled_direction.length()


func _get_ribbon_attachment_path(source_path: Array[Vector2]) -> Array[Vector2]:
	var attached_path: Array[Vector2] = []
	if source_path.size() < 2:
		return attached_path

	var tangent: Vector2 = source_path[1] - source_path[0]
	if tangent.length_squared() < 0.001:
		return attached_path
	tangent = tangent.normalized()

	# Use the orb's live horizontal/vertical squash-stretch, not a fixed circle.
	# Starting a little inside the current silhouette lets the orb conceal the
	# zero-width ribbon root, producing a clean, attached emergence.
	var clip_distance: float = _get_ball_head_radius_along(tangent) * 0.90
	var traversed: float = 0.0
	for point_index in range(1, source_path.size()):
		var segment_start: Vector2 = source_path[point_index - 1]
		var segment_end: Vector2 = source_path[point_index]
		var segment_length: float = segment_start.distance_to(segment_end)
		if segment_length < 0.001:
			continue
		if traversed + segment_length >= clip_distance:
			var segment_t: float = clampf(
				(clip_distance - traversed) / segment_length,
				0.0,
				1.0
			)
			attached_path.append(segment_start.lerp(segment_end, segment_t))
			for remaining_index in range(point_index + 1, source_path.size()):
				attached_path.append(source_path[remaining_index])
			return attached_path
		traversed += segment_length

	return attached_path


func _get_ribbon_attachment_start_progress(source_path: Array[Vector2]) -> float:
	if source_path.size() < 2:
		return 0.0

	var tangent: Vector2 = source_path[1] - source_path[0]
	if tangent.length_squared() < 0.001:
		return 0.0
	tangent = tangent.normalized()

	var total_distance: float = 0.0
	for point_index in range(1, source_path.size()):
		total_distance += source_path[point_index - 1].distance_to(source_path[point_index])
	if total_distance < 0.001:
		return 0.0

	var clip_distance: float = _get_ball_head_radius_along(tangent) * 0.90
	return clampf(clip_distance / total_distance, 0.0, 1.0)


func _update_trail_lines(delta: float = 0.0) -> void:
	if _points.size() < 2:
		_latest_trail_path.clear()
		_latest_trail_distances.clear()
		_latest_trail_tangents.clear()
		_latest_trail_normals.clear()
		_latest_trail_half_widths.clear()
		_latest_trail_total_distance = 0.0
		_energy_line.clear_points()
		_trail_aura.clear_points()
		_clear_unified_comet_mesh()
		if _unified_contour != null:
			_unified_contour.clear_points()
		return

	_rebuild_trail_lines()
	_update_unified_comet_shape(delta)


func _rebuild_trail_lines() -> void:
	_energy_line.clear_points()
	_trail_aura.clear_points()
	if _points.size() < 2:
		return

	# Resample the recorded motion into a continuous Catmull-Rom curve before
	# drawing either ribbon layer. This removes the angular joints between samples.
	var energy_points: Array[Vector2] = _get_smoothed_trail_points(true)
	var source_aura_points: Array[Vector2] = _get_smoothed_trail_points(false)
	var attachment_start_progress: float = _get_ribbon_attachment_start_progress(source_aura_points)
	var aura_points: Array[Vector2] = _get_ribbon_attachment_path(source_aura_points)
	_update_attachment_width_curve(attachment_start_progress)
	for point in energy_points:
		_energy_line.add_point(_energy_line.to_local(point))
	for point in aura_points:
		_trail_aura.add_point(_trail_aura.to_local(point))

	var energy_material := _energy_line.material as ShaderMaterial
	if energy_material != null:
		energy_material.set_shader_parameter("trail_progress_start", 0.0)
		energy_material.set_shader_parameter("trail_progress_scale", 1.0)


func _get_smoothed_trail_points(apply_head_offset: bool) -> Array[Vector2]:
	var smoothed: Array[Vector2] = []
	if _points.size() < 2:
		return smoothed

	if _points.size() == 2:
		smoothed = _points.duplicate()
	else:
		for segment_index in range(_points.size() - 1):
			var p0: Vector2 = _points[maxi(segment_index - 1, 0)]
			var p1: Vector2 = _points[segment_index]
			var p2: Vector2 = _points[segment_index + 1]
			var p3: Vector2 = _points[mini(segment_index + 2, _points.size() - 1)]
			for step_index in range(TRAIL_CURVE_SUBDIVISIONS):
				var t: float = float(step_index) / float(TRAIL_CURVE_SUBDIVISIONS)
				var t2: float = t * t
				var t3: float = t2 * t
				var point: Vector2 = 0.5 * (
					2.0 * p1
					+ (-p0 + p2) * t
					+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
					+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
				)
				smoothed.append(point)
		smoothed.append(_points[_points.size() - 1])

	# A low-amplitude lateral current gives the tail a little elastic life;
	# it is sampled on the smooth curve, not on the coarse history points.
	var animated: Array[Vector2] = []
	for index in range(smoothed.size()):
		var point: Vector2 = smoothed[index]
		var tangent: Vector2
		if index < smoothed.size() - 1:
			tangent = point - smoothed[index + 1]
		else:
			tangent = smoothed[index - 1] - point
		if tangent.length_squared() < 0.001:
			animated.append(point)
			continue
		tangent = tangent.normalized()
		var perpendicular := Vector2(-tangent.y, tangent.x)
		var progress: float = float(index) / float(smoothed.size() - 1)
		var envelope: float = smoothstep(0.015, 0.30, progress)
		var wave: float = sin(_trail_time * 2.0 - progress * 7.2)
		var secondary_wave: float = sin(_trail_time * 1.18 + progress * 5.1 + 0.8)
		var drift: float = (wave * 0.68 + secondary_wave * 0.32) * (0.7 + 2.6 * progress) * envelope
		var head_offset: float = trail_head_offset if index == 0 and apply_head_offset else 0.0
		animated.append(point - tangent * head_offset + perpendicular * drift)
	return animated


func _update_unified_comet_shape(delta: float = 0.0) -> void:
	if _unified_shape == null or _points.size() < 2:
		return

	# Keep the live ribbon geometry, but build it as explicit triangles rather
	# than asking Polygon2D to re-triangulate a moving, potentially self-crossing
	# concave polygon every frame.
	var source_path: Array[Vector2] = _get_smoothed_trail_points(false)
	var path: Array[Vector2] = _get_ribbon_attachment_path(source_path)
	if path.size() < 2:
		_latest_trail_path.clear()
		_latest_trail_distances.clear()
		_latest_trail_tangents.clear()
		_latest_trail_normals.clear()
		_latest_trail_half_widths.clear()
		_latest_trail_total_distance = 0.0
		_clear_unified_comet_mesh()
		if _unified_contour != null:
			_unified_contour.clear_points()
		return

	var cumulative_distances: Array[float] = [0.0]
	var total_distance: float = 0.0
	for i in range(1, path.size()):
		total_distance += path[i - 1].distance_to(path[i])
		cumulative_distances.append(total_distance)

	if total_distance < 0.01:
		_clear_unified_comet_mesh()
		if _unified_contour != null:
			_unified_contour.clear_points()
		return

	var tangents: Array[Vector2] = []
	var normals: Array[Vector2] = []
	var half_widths: Array[float] = []
	for i in range(path.size()):
		var tangent: Vector2
		if i == 0:
			tangent = path[1] - path[0]
		elif i == path.size() - 1:
			tangent = path[i] - path[i - 1]
		else:
			tangent = path[i + 1] - path[i - 1]

		if tangent.length_squared() < 0.001:
			tangent = Vector2.DOWN
		else:
			tangent = tangent.normalized()

		var normal := Vector2(-tangent.y, tangent.x)
		tangents.append(tangent)
		normals.append(normal)

		var progress: float = cumulative_distances[i] / total_distance
		# Sample the exact same clipped/re-mapped profile used by TrailAura.
		# Keeping two independent progress mappings caused visible width drift.
		var width_factor: float = 1.0
		if _trail_aura_attachment_width_curve != null:
			width_factor = _trail_aura_attachment_width_curve.sample_baked(progress)
		elif _trail_aura.width_curve != null:
			width_factor = _trail_aura.width_curve.sample_baked(progress)
		# The authored width curve already narrows the ribbon at its head.
		# Do not apply a second taper here: it creates a long triangular neck.
		var line_half_width: float = _trail_aura.width * width_factor * 0.5
		half_widths.append(line_half_width)

	var upper_edge_points: Array[Vector2] = []
	var lower_edge_points: Array[Vector2] = []
	for i in range(path.size()):
		# Keep the original clean, consistent ribbon width. Organic movement is
		# already supplied by the trail path, plasma flow and travelling pulses.
		var base_half_width: float = half_widths[i]
		upper_edge_points.append(path[i] + normals[i] * base_half_width)
		lower_edge_points.append(path[i] - normals[i] * base_half_width)

	_latest_trail_path = path.duplicate()
	_latest_trail_distances = cumulative_distances.duplicate()
	_latest_trail_tangents = tangents.duplicate()
	_latest_trail_normals = normals.duplicate()
	_latest_trail_half_widths = half_widths.duplicate()
	_latest_trail_total_distance = total_distance

	var mesh_vertices: Array[Vector2] = []
	var mesh_uvs: Array[Vector2] = []

	# Preserve the authored narrow-neck to broad-shoulder profile. The orb
	# conceals the clipped root; the shoulders emerge beyond its silhouette.
	var previous_left: Vector2 = path[0] + normals[0] * half_widths[0]
	var previous_right: Vector2 = path[0] - normals[0] * half_widths[0]
	var previous_progress: float = 0.0
	for i in range(1, path.size()):
		var progress: float = cumulative_distances[i] / total_distance
		var current_left: Vector2 = path[i] + normals[i] * half_widths[i]
		var current_right: Vector2 = path[i] - normals[i] * half_widths[i]
		var previous_left_uv := Vector2(previous_progress, 0.0)
		var previous_right_uv := Vector2(previous_progress, 1.0)
		var current_left_uv := Vector2(progress, 0.0)
		var current_right_uv := Vector2(progress, 1.0)

		_append_comet_mesh_triangle(
			mesh_vertices, mesh_uvs,
			previous_left, previous_right, current_right,
			previous_left_uv, previous_right_uv, current_right_uv
		)
		_append_comet_mesh_triangle(
			mesh_vertices, mesh_uvs,
			previous_left, current_right, current_left,
			previous_left_uv, current_right_uv, current_left_uv
		)

		previous_left = current_left
		previous_right = current_right
		previous_progress = progress

	var surface_arrays: Array = []
	surface_arrays.resize(Mesh.ARRAY_MAX)
	surface_arrays[Mesh.ARRAY_VERTEX] = PackedVector2Array(mesh_vertices)
	surface_arrays[Mesh.ARRAY_TEX_UV] = PackedVector2Array(mesh_uvs)

	var unified_mesh := _unified_shape.mesh as ArrayMesh
	if unified_mesh == null:
		unified_mesh = ArrayMesh.new()
		_unified_shape.mesh = unified_mesh
	unified_mesh.clear_surfaces()
	if mesh_vertices.size() >= 3:
		unified_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface_arrays)

	# Keep the existing trail contour and its precise orb intersections intact.
	if _unified_contour != null:
		var contour_radius: float = _ball_surface_radius * ORB_RIM_CENTER_RADIUS_RATIO
		# The trail path is already clipped forward from the orb centre. Keep
		# contour intersection tests centred on the actual orb, not that offset root.
		var ball_center: Vector2 = (
			_ball_visual.global_position
			if _ball_visual != null
			else get_parent().global_position
		)
		var exposed_upper: Array[Vector2] = _get_exposed_flank_points(
			upper_edge_points, ball_center, contour_radius
		)
		var exposed_lower: Array[Vector2] = _get_exposed_flank_points(
			lower_edge_points, ball_center, contour_radius
		)
		var contour_points := PackedVector2Array()
		if exposed_upper.size() >= 2 and exposed_lower.size() >= 2:
			for point in exposed_upper:
				contour_points.append(_unified_shape.to_local(point))
			for point_index in range(exposed_lower.size() - 2, -1, -1):
				contour_points.append(
					_unified_shape.to_local(exposed_lower[point_index])
				)
		_unified_contour.points = contour_points

	# Landing fragment effects still use the freshly rebuilt trail cross-sections.
	_process_shed_burst(delta)


func _append_comet_mesh_triangle(
	vertices: Array[Vector2],
	uvs: Array[Vector2],
	point_a: Vector2,
	point_b: Vector2,
	point_c: Vector2,
	uv_a: Vector2,
	uv_b: Vector2,
	uv_c: Vector2
) -> void:
	vertices.append(_unified_shape.to_local(point_a))
	vertices.append(_unified_shape.to_local(point_b))
	vertices.append(_unified_shape.to_local(point_c))
	uvs.append(uv_a)
	uvs.append(uv_b)
	uvs.append(uv_c)


func _clear_unified_comet_mesh() -> void:
	if _unified_shape == null:
		return
	var unified_mesh := _unified_shape.mesh as ArrayMesh
	if unified_mesh != null:
		unified_mesh.clear_surfaces()


func _connect_landing_feedback() -> void:
	var scene_root := get_tree().current_scene
	if scene_root == null:
		return

	# The main game scene owns this coordinator. Test rooms without it continue
	# to render the trail without raising any landing-triggered feedback.
	var controller := scene_root.get_node_or_null("LandingFeedbackController")
	if controller != null:
		var approach_callback := Callable(self, "_on_landing_approach_updated")
		if (
			controller.has_signal("landing_approach_updated")
			and not controller.is_connected("landing_approach_updated", approach_callback)
		):
			controller.connect("landing_approach_updated", approach_callback)

		var target_callback := Callable(self, "_on_landing_target_changed")
		if (
			controller.has_signal("landing_target_changed")
			and not controller.is_connected("landing_target_changed", target_callback)
		):
			controller.connect("landing_target_changed", target_callback)

		var landing_callback := Callable(self, "_on_landing_confirmed")
		if (
			controller.has_signal("landing_confirmed")
			and not controller.is_connected("landing_confirmed", landing_callback)
		):
			controller.connect("landing_confirmed", landing_callback)

	# Scoring events drive the momentary full-ribbon release, while combo-state
	# events drive the persistent comet energy independently of landing pulses.
	var score_controller := scene_root.get_node_or_null("LandingScoreController")
	if score_controller != null:
		if score_controller.has_signal("landing_scored"):
			var score_callback := Callable(self, "_on_landing_scored_for_full_release")
			if not score_controller.is_connected("landing_scored", score_callback):
				score_controller.connect("landing_scored", score_callback)

		var combo_state_callback := Callable(self, "_on_combo_state_changed")
		if (
			score_controller.has_signal("combo_state_changed")
			and not score_controller.is_connected("combo_state_changed", combo_state_callback)
		):
			score_controller.connect("combo_state_changed", combo_state_callback)
		if score_controller.has_method("get_combo_state"):
			var initial_combo_state: Dictionary = score_controller.call("get_combo_state")
			_on_combo_state_changed(initial_combo_state)


func _on_landing_target_changed(_previous_target: Node2D, new_target: Node2D) -> void:
	_landing_approach_platform = new_target
	_landing_anticipation_target = 0.0


func _on_landing_approach_updated(
	platform: Node2D,
	progress: float,
	_target_x: float,
	_time_to_land: float,
	_edge_factor: float
) -> void:
	if platform == null or not is_instance_valid(platform):
		return
	if _landing_approach_platform != null and platform != _landing_approach_platform:
		return
	_landing_approach_platform = platform
	_landing_anticipation_target = clampf(progress, 0.0, 1.0)


func _start_landing_response() -> void:
	# Core and rim confirmation remain available on every physical landing.
	# The inward trail flash is sequenced independently from the full-ribbon release.
	_landing_approach_platform = null
	_landing_anticipation_target = 0.0
	_landing_confirmation_elapsed = 0.0
	_landing_confirmation_strength = 0.0
	_landing_rim_elapsed = 0.0
	_landing_rim_strength = 0.0


func _start_landing_reverse_flash(release_after_reverse: bool) -> void:
	_landing_trail_kick_elapsed = 0.0
	_landing_trail_kick_strength = 0.0
	_landing_trail_kick_progress = 1.0
	_landing_release_after_reverse = release_after_reverse

func _update_landing_response(delta: float) -> void:
	var response: float = 1.0 - exp(-LANDING_ANTICIPATION_RESPONSE * delta)
	_landing_anticipation = lerpf(
		_landing_anticipation,
		_landing_anticipation_target,
		response
	)

	# The orb's core flash remains crisp; the outer rim has a shorter, colored afterglow.
	if _landing_confirmation_elapsed >= 0.0:
		_landing_confirmation_elapsed += delta
		var attack: float = smoothstep(0.0, 0.035, _landing_confirmation_elapsed)
		var release: float = 1.0 - smoothstep(0.045, 0.22, _landing_confirmation_elapsed)
		_landing_confirmation_strength = attack * release
		if _landing_confirmation_elapsed >= LANDING_CONFIRMATION_DURATION:
			_landing_confirmation_elapsed = -1.0
			_landing_confirmation_strength = 0.0
	else:
		_landing_confirmation_strength = 0.0

	if _landing_rim_elapsed >= 0.0:
		_landing_rim_elapsed += delta
		var rim_attack: float = smoothstep(0.0, 0.045, _landing_rim_elapsed)
		var rim_release: float = 1.0 - smoothstep(0.07, LANDING_RIM_CONFIRMATION_DURATION, _landing_rim_elapsed)
		_landing_rim_strength = rim_attack * rim_release
		if _landing_rim_elapsed >= LANDING_RIM_CONFIRMATION_DURATION:
			_landing_rim_elapsed = -1.0
			_landing_rim_strength = 0.0
	else:
		_landing_rim_strength = 0.0

	# The inward flash runs tail-to-orb. A due full-ribbon release launches only
	# after this flash finishes, preserving a clear gap between the two effects.
	if _landing_trail_kick_elapsed >= 0.0:
		_landing_trail_kick_elapsed += delta
		var kick_attack: float = smoothstep(0.0, 0.018, _landing_trail_kick_elapsed)
		var kick_release: float = 1.0 - smoothstep(0.18, LANDING_TRAIL_KICK_DURATION, _landing_trail_kick_elapsed)
		_landing_trail_kick_strength = kick_attack * kick_release
		_landing_trail_kick_progress = 1.0 - clampf(
			_landing_trail_kick_elapsed / LANDING_TRAIL_KICK_DURATION,
			0.0,
			1.0
		)
		if _landing_trail_kick_elapsed >= LANDING_TRAIL_KICK_DURATION:
			var launch_release_after_reverse: bool = _landing_release_after_reverse
			_landing_release_after_reverse = false
			_landing_trail_kick_elapsed = -1.0
			_landing_trail_kick_strength = 0.0
			_landing_trail_kick_progress = 0.0
			if launch_release_after_reverse and not _start_energy_pulse():
				# Keep the release queued if the trail isn't long enough this frame.
				_landing_release_pending = true
	else:
		_landing_trail_kick_strength = 0.0
		_landing_trail_kick_progress = 0.0

	var orb_material := _ball_visual.material as ShaderMaterial
	if orb_material != null:
		orb_material.set_shader_parameter("landing_anticipation", _landing_anticipation)
		orb_material.set_shader_parameter("landing_confirmation", _landing_confirmation_strength)

	if _rim_aura != null:
		var rim_aura_material := _rim_aura.material as ShaderMaterial
		if rim_aura_material != null:
			rim_aura_material.set_shader_parameter("landing_anticipation", _landing_anticipation)
			rim_aura_material.set_shader_parameter("landing_confirmation", _landing_rim_strength)

	# Drive the landing current through the continuous ribbon itself, not a narrow
	# separate streak. The old EnergyLine stays hidden as a retained compatibility layer.
	var comet_material := _unified_shape.material as ShaderMaterial
	if comet_material != null:
		comet_material.set_shader_parameter("landing_kick_strength", _landing_trail_kick_strength)
		comet_material.set_shader_parameter("landing_kick_progress", _landing_trail_kick_progress)

	var energy_material := _energy_line.material as ShaderMaterial
	if energy_material != null:
		energy_material.set_shader_parameter("landing_kick_strength", _landing_trail_kick_strength)
		energy_material.set_shader_parameter("landing_kick_progress", _landing_trail_kick_progress)

func _on_landing_confirmed(event: LandingEvent) -> void:
	if event == null:
		return

	var ball := get_parent() as CharacterBody2D
	if ball == null or event.ball != ball:
		return

	_start_landing_response()
	_spawn_landing_impact(event)

	if _pulse_active:
		# While the full-ribbon release is travelling outward, suppress the
		# inward flash. Any queued release waits for a later eligible landing.
		_landing_trail_kick_elapsed = -1.0
		_landing_trail_kick_strength = 0.0
		_landing_trail_kick_progress = 0.0
		_landing_release_after_reverse = false
	elif _landing_trail_kick_elapsed >= 0.0:
		# Do not restart a reverse flash already in motion; attach a due release
		# to its completion instead.
		if _landing_release_pending:
			_landing_release_after_reverse = true
			_landing_release_pending = false
	else:
		var release_after_reverse: bool = _landing_release_pending
		_start_landing_reverse_flash(release_after_reverse)
		if release_after_reverse:
			_landing_release_pending = false

	if not shedding_enabled:
		return

	# Freeze the just-rendered trail shape before the ball's bounce changes it.
	if _latest_trail_path.size() < 6 or _latest_trail_total_distance < 55.0:
		_surface_burst_remaining = 0
		_landing_burst_snapshot_valid = false
		return
	_landing_burst_path = _latest_trail_path.duplicate()
	_landing_burst_distances = _latest_trail_distances.duplicate()
	_landing_burst_tangents = _latest_trail_tangents.duplicate()
	_landing_burst_normals = _latest_trail_normals.duplicate()
	_landing_burst_half_widths = _latest_trail_half_widths.duplicate()
	_landing_burst_total_distance = _latest_trail_total_distance
	_landing_burst_snapshot_valid = true

	# The larger surface fragments use frozen geometry, not the changing live trail.
	_surface_burst_remaining = SURFACE_BURST_PIECE_COUNT
	_surface_burst_clock = 0.0



func _on_landing_scored_for_full_release(result: Dictionary) -> void:
	if not bool(result.get("scoring_eligible", true)):
		return

	_confirmed_landing_count += 1
	var release_interval: int = maxi(full_release_every_landings, 1)
	if _confirmed_landing_count % release_interval != 0:
		return

	# This callback can run before or after the physical-contact listener. Queue
	# the release if a reverse flash has not started yet; otherwise attach it to
	# the current reverse flash. Never interrupt an outward pulse already running.
	if _pulse_active:
		_landing_release_pending = true
	elif _landing_trail_kick_elapsed >= 0.0:
		_landing_release_after_reverse = true
		_landing_release_pending = false
	else:
		_landing_release_pending = true


func _process_shed_burst(delta: float) -> void:
	# Only the larger surface fragments remain in the landing burst.
	if not shedding_enabled or not _landing_burst_snapshot_valid:
		return

	if _surface_burst_remaining > 0:
		_surface_burst_clock = maxf(_surface_burst_clock - delta, 0.0)
		if _surface_burst_clock <= 0.0:
			var surface_index: int = SURFACE_BURST_PIECE_COUNT - _surface_burst_remaining
			var previous_surface_count: int = _detached_shed_fragments.size()
			_spawn_surface_fragment(
				_landing_burst_path, _landing_burst_distances, _landing_burst_total_distance,
				_landing_burst_tangents, _landing_burst_normals, _landing_burst_half_widths,
				surface_index
			)
			if _detached_shed_fragments.size() == previous_surface_count:
				_surface_burst_remaining = 0
			else:
				_surface_burst_remaining -= 1
				_surface_burst_clock = SURFACE_BURST_SPACING if _surface_burst_remaining > 0 else 0.0


func _spawn_surface_fragment(
	path: Array[Vector2],
	cumulative_distances: Array[float],
	total_distance: float,
	tangents: Array[Vector2],
	normals: Array[Vector2],
	half_widths: Array[float],
	burst_index: int
) -> void:
	if (
		not shedding_enabled
		or path.size() < 6
		or total_distance < 70.0
		or _detached_shed_fragments.size() >= 36
		or _surface_fragment_material == null
	):
		return

	var sequence_value: float = float(_shed_sequence)
	var anchor_progress: float
	match burst_index:
		0:
			anchor_progress = 0.34
		1:
			anchor_progress = 0.45
		2:
			anchor_progress = 0.57
		_:
			anchor_progress = 0.68
	var progress: float = clampf(
		anchor_progress + sin(sequence_value * 8.13 + 1.7) * 0.024,
		0.30,
		0.73
	)
	var center_distance: float = total_distance * progress
	var fragment_length: float = lerpf(
		22.0, 32.0, absf(sin(sequence_value * 5.31 + 1.2))
	)
	var start_distance: float = maxf(center_distance - fragment_length * 0.5, 0.5)
	var end_distance: float = minf(center_distance + fragment_length * 0.5, total_distance * 0.91)
	if end_distance - start_distance < 12.0:
		return

	var fragment_distances: Array[float] = [start_distance]
	for point_index in range(1, path.size() - 1):
		var sample_distance: float = cumulative_distances[point_index]
		if sample_distance > start_distance + 0.1 and sample_distance < end_distance - 0.1:
			fragment_distances.append(sample_distance)
	fragment_distances.append(end_distance)

	var width_scale: float = lerpf(0.62, 0.78, absf(sin(sequence_value * 4.73 + 0.6)))
	var side: float = -1.0 if burst_index % 2 == 0 else 1.0
	var outer_edge := PackedVector2Array()
	var inner_edge := PackedVector2Array()
	var outer_uvs := PackedVector2Array()
	var inner_uvs := PackedVector2Array()
	for sample_index in range(fragment_distances.size()):
		var sample_distance: float = fragment_distances[sample_index]
		var section: Dictionary = _sample_trail_cross_section(
			sample_distance, path, cumulative_distances, tangents, normals, half_widths
		)
		var center: Vector2 = section["position"]
		var tangent: Vector2 = section["tangent"]
		var normal: Vector2 = section["normal"]
		var half_width: float = float(section["half_width"]) * width_scale
		var start_skew: float = 3.8 if sample_index == 0 else 0.0
		var end_skew: float = -2.8 if sample_index == fragment_distances.size() - 1 else 0.0
		var distance_skew: float = start_skew + end_skew
		outer_edge.append(center + normal * side * half_width * 0.94 + tangent * distance_skew)
		inner_edge.append(center + normal * side * half_width * 0.16 - tangent * distance_skew * 0.65)
		var outer_across: float = 0.0 if side > 0.0 else 1.0
		var inner_across: float = 0.43 if side > 0.0 else 0.57
		outer_uvs.append(Vector2(sample_distance / total_distance, outer_across))
		inner_uvs.append(Vector2(sample_distance / total_distance, inner_across))

	var global_vertices: Array[Vector2] = []
	var fragment_uvs := PackedVector2Array()
	var centroid_global := Vector2.ZERO
	for vertex_index in range(outer_edge.size()):
		global_vertices.append(outer_edge[vertex_index])
		fragment_uvs.append(outer_uvs[vertex_index])
		centroid_global += outer_edge[vertex_index]
	for vertex_index in range(inner_edge.size() - 1, -1, -1):
		global_vertices.append(inner_edge[vertex_index])
		fragment_uvs.append(inner_uvs[vertex_index])
		centroid_global += inner_edge[vertex_index]
	if global_vertices.size() < 6:
		return
	centroid_global /= float(global_vertices.size())

	var fragment_polygon := PackedVector2Array()
	for vertex in global_vertices:
		fragment_polygon.append(vertex - centroid_global)

	var shard := Polygon2D.new()
	shard.name = "DetachedCometSurfaceFragment"
	shard.z_as_relative = false
	shard.z_index = -2
	shard.polygon = fragment_polygon
	shard.uv = fragment_uvs
	shard.material = _surface_fragment_material
	shard.modulate = Color(1.08, 1.12, 1.24, 1.0)

	var world_root: Node2D = get_tree().current_scene as Node2D
	if world_root == null:
		world_root = get_parent() as Node2D
	if world_root == null:
		shard.queue_free()
		return
	world_root.add_child(shard)
	shard.global_position = centroid_global
	shard.global_rotation = 0.0

	var source_index: int = _nearest_trail_sample_index(center_distance, cumulative_distances)
	var outward_speed: float = lerpf(
		48.0, 78.0, absf(sin(sequence_value * 17.13 + 2.7))
	)
	var tangential_drift: float = sin(sequence_value * 7.73 + 2.1) * 8.0
	var lifetime: float = lerpf(
		0.78, 1.08, absf(sin(sequence_value * 3.91 + 0.8))
	)
	var angular_velocity: float = sin(sequence_value * 8.31 + 0.9) * 1.7
	var velocity: Vector2 = normals[source_index] * side * outward_speed + tangents[source_index] * tangential_drift
	_detached_shed_fragments.append({
		"node": shard,
		"velocity": velocity,
		"age": 0.0,
		"lifetime": lifetime,
		"angular_velocity": angular_velocity,
		"base_alpha": 1.0,
		"fade_start_fraction": 0.56
	})
	_shed_sequence += 1


func _spawn_landing_impact(event: LandingEvent) -> void:
	if (
		event.platform == null
		or not is_instance_valid(event.platform)
		or _landing_impact_material == null
	):
		return

	var height_value: Variant = event.platform.get("height")
	var platform_height: float = float(height_value) if height_value != null else 20.0
	var contact_position := Vector2(
		event.landing_world_x,
		event.platform.global_position.y - platform_height * 0.5
	)

	_spawn_landing_contact_snap(contact_position, get_tree().current_scene as Node2D)
	_spawn_landing_surface_streaks(event, contact_position)


func _spawn_landing_contact_snap(
	contact_position: Vector2,
	world_root: Node2D
) -> void:
	if world_root == null or _detached_shed_fragments.size() >= 36:
		return

	# A smooth, flattened energy ripple replaces the old star-shaped impact cut.
	var ripple := Line2D.new()
	ripple.name = "LandingEnergyRipple"
	ripple.z_as_relative = false
	ripple.z_index = 1
	ripple.width = 3.6
	ripple.closed = true
	ripple.joint_mode = Line2D.LINE_JOINT_ROUND
	ripple.begin_cap_mode = Line2D.LINE_CAP_ROUND
	ripple.end_cap_mode = Line2D.LINE_CAP_ROUND
	ripple.antialiased = true
	ripple.material = _landing_impact_material
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.54, 1.22, 1.72, 0.76))
	gradient.add_point(0.5, Color(1.05, 1.72, 1.98, 0.96))
	gradient.set_color(1, Color(0.54, 1.22, 1.72, 0.76))
	ripple.gradient = gradient
	for point_index in range(32):
		var angle: float = TAU * float(point_index) / 32.0
		ripple.add_point(Vector2(cos(angle) * 28.0, sin(angle) * 7.0))
	world_root.add_child(ripple)
	ripple.global_position = contact_position
	_detached_shed_fragments.append({
		"node": ripple,
		"velocity": Vector2.ZERO,
		"age": 0.0,
		"lifetime": 0.34,
		"angular_velocity": 0.0,
		"base_alpha": 0.82,
		"fade_start_fraction": 0.12,
		"scale_from": 0.58,
		"scale_to": 1.42,
		"scale_in_fraction": 0.56
	})


func _spawn_landing_surface_streaks(
	event: LandingEvent,
	contact_position: Vector2
) -> void:
	var platform := event.platform
	if platform == null or not is_instance_valid(platform):
		return
	if _landing_surface_streaks.size() >= 12:
		return

	var width_value: Variant = platform.get("width")
	var width_scale_value: Variant = platform.get("width_scale")
	var height_value: Variant = platform.get("height")
	if width_value == null or height_value == null:
		return
	var platform_width: float = float(width_value)
	var width_scale: float = float(width_scale_value) if width_scale_value != null else 1.0
	var half_width: float = platform_width * width_scale * 0.5
	var local_contact: Vector2 = platform.to_local(contact_position)
	var edge_margin: float = 5.0
	var available_left: float = maxf(local_contact.x + half_width - edge_margin, 0.0)
	var available_right: float = maxf(half_width - local_contact.x - edge_margin, 0.0)
	# Lift the streak just above the platform's top edge so it reads clearly
	# instead of blending into the cyan rim.
	var local_top_y: float = -float(height_value) * 0.5 - 1.25
	var streak_specs: Array[Dictionary] = [
		{"direction": -1.0, "distance": minf(available_left, 48.0)},
		{"direction": 1.0, "distance": minf(available_right, 48.0)}
	]

	for spec in streak_specs:
		var travel_distance: float = float(spec["distance"])
		if travel_distance < 6.0:
			continue

		# Taper the ends so this reads as a filament, not a rectangular bar.
		var width_curve := Curve.new()
		width_curve.add_point(Vector2(0.0, 0.04))
		width_curve.add_point(Vector2(0.16, 0.92))
		width_curve.add_point(Vector2(0.62, 0.64))
		width_curve.add_point(Vector2(1.0, 0.02))

		var streak := Line2D.new()
		streak.name = "LandingSurfaceEnergyStreak"
		streak.z_as_relative = true
		streak.z_index = 5
		streak.width = 5.2
		streak.width_curve = width_curve
		streak.antialiased = true
		streak.joint_mode = Line2D.LINE_JOINT_ROUND
		streak.begin_cap_mode = Line2D.LINE_CAP_ROUND
		streak.end_cap_mode = Line2D.LINE_CAP_ROUND
		streak.material = _landing_impact_material

		var gradient := Gradient.new()
		gradient.set_color(0, Color(1.05, 1.72, 1.98, 0.98))
		gradient.set_color(1, Color(0.04, 0.82, 1.44, 0.32))
		streak.gradient = gradient
		for point_index in range(5):
			streak.add_point(Vector2.ZERO)
		platform.add_child(streak)
		streak.position = Vector2(local_contact.x, local_top_y)

		# A narrower travelling highlight gives the surface current a clear
		# direction without adding a large second burst.
		var pulse := Line2D.new()
		pulse.name = "LandingSurfaceEnergyPulse"
		pulse.z_as_relative = true
		pulse.z_index = 6
		pulse.width = 2.0
		pulse.width_curve = width_curve.duplicate() as Curve
		pulse.antialiased = true
		pulse.joint_mode = Line2D.LINE_JOINT_ROUND
		pulse.begin_cap_mode = Line2D.LINE_CAP_ROUND
		pulse.end_cap_mode = Line2D.LINE_CAP_ROUND
		pulse.material = _landing_impact_material
		var pulse_gradient := Gradient.new()
		pulse_gradient.set_color(0, Color(1.18, 1.92, 2.05, 0.98))
		pulse_gradient.set_color(1, Color(0.10, 1.05, 1.58, 0.04))
		pulse.gradient = pulse_gradient
		pulse.add_point(Vector2.ZERO)
		pulse.add_point(Vector2.ZERO)
		platform.add_child(pulse)
		pulse.position = Vector2(local_contact.x, local_top_y)

		_landing_surface_streaks.append({
			"line": streak,
			"pulse": pulse,
			"age": 0.0,
			"lifetime": 0.38,
			"grow_duration": 0.15,
			"travel_distance": travel_distance,
			"direction": float(spec["direction"]),
			"base_width": 5.2,
			"phase": _visual_rng.randf_range(0.0, TAU),
		})


func _update_landing_surface_streaks(delta: float) -> void:
	for index in range(_landing_surface_streaks.size() - 1, -1, -1):
		var streak_data: Dictionary = _landing_surface_streaks[index]
		var streak := streak_data.get("line") as Line2D
		var pulse := streak_data.get("pulse") as Line2D
		if not is_instance_valid(streak):
			if is_instance_valid(pulse):
				pulse.queue_free()
			_landing_surface_streaks.remove_at(index)
			continue

		var age: float = float(streak_data["age"]) + delta
		var lifetime: float = float(streak_data["lifetime"])
		var grow_duration: float = float(streak_data["grow_duration"])
		var growth: float = smoothstep(
			0.0, maxf(grow_duration, 0.001), minf(age, grow_duration)
		)
		var travel_distance: float = float(streak_data["travel_distance"])
		var direction: float = float(streak_data["direction"])
		var phase: float = float(streak_data["phase"])

		# Animate a restrained wave through the line so it feels like live
		# energy crawling over the platform instead of a rigid shape appearing.
		for point_index in range(streak.get_point_count()):
			var along: float = float(point_index) / float(maxi(streak.get_point_count() - 1, 1))
			var wave: float = (
				sin(_trail_time * 10.0 + phase + along * TAU * 1.35)
				* 1.5
				* sin(PI * along)
			)
			var point_position := Vector2(
				direction * travel_distance * growth * along,
				-4.0 * growth * along + wave * growth
			)
			streak.set_point_position(point_index, point_position)

		var progress: float = clampf(age / maxf(lifetime, 0.001), 0.0, 1.0)
		var attack: float = smoothstep(0.0, 0.045, age)
		var fade: float = 1.0 - smoothstep(lifetime * 0.58, lifetime, age)
		streak.modulate = Color(1.0, 1.0, 1.0, attack * fade)
		var subtle_breath: float = 1.0 + sin(age * 23.0 + phase) * 0.045
		streak.width = float(streak_data["base_width"]) * subtle_breath * lerpf(
			1.0, 0.72, smoothstep(0.0, 1.0, progress)
		)

		if is_instance_valid(pulse):
			var pulse_head: float = clampf(age / 0.235, 0.0, 1.0)
			var pulse_tail: float = maxf(pulse_head - 0.30, 0.0)
			var pulse_points: int = 2
			for pulse_index in range(pulse_points):
				var pulse_along: float = pulse_tail if pulse_index == 0 else pulse_head
				var pulse_wave: float = (
					sin(_trail_time * 10.0 + phase + pulse_along * TAU * 1.35)
					* 1.5
					* sin(PI * pulse_along)
				)
				pulse.set_point_position(
					pulse_index,
					Vector2(
						direction * travel_distance * growth * pulse_along,
						-4.0 * growth * pulse_along + pulse_wave * growth
					)
				)
			var pulse_attack: float = smoothstep(0.01, 0.045, age)
			var pulse_fade: float = 1.0 - smoothstep(0.20, 0.30, age)
			pulse.modulate = Color(1.0, 1.0, 1.0, pulse_attack * pulse_fade)

		streak_data["age"] = age
		if age >= lifetime:
			streak.queue_free()
			if is_instance_valid(pulse):
				pulse.queue_free()
			_landing_surface_streaks.remove_at(index)
		else:
			_landing_surface_streaks[index] = streak_data


func _update_detached_shed_fragments(delta: float) -> void:
	for fragment_index in range(_detached_shed_fragments.size() - 1, -1, -1):
		var fragment: Dictionary = _detached_shed_fragments[fragment_index]
		var shard := fragment.get("node") as Node2D
		if not is_instance_valid(shard):
			_detached_shed_fragments.remove_at(fragment_index)
			continue

		var age: float = float(fragment["age"]) + delta
		var lifetime: float = float(fragment["lifetime"])
		var velocity: Vector2 = fragment["velocity"]
		velocity *= maxf(0.0, 1.0 - delta * 0.8)
		shard.global_position += velocity * delta
		shard.rotation += float(fragment["angular_velocity"]) * delta
		var scale_from_value: Variant = fragment.get("scale_from")
		var scale_to_value: Variant = fragment.get("scale_to")
		if scale_from_value != null and scale_to_value != null:
			var scale_in_fraction: float = clampf(
				float(fragment.get("scale_in_fraction", 1.0)), 0.01, 1.0
			)
			var scale_progress: float = clampf(
				age / maxf(lifetime * scale_in_fraction, 0.001), 0.0, 1.0
			)
			var scale_value: float = lerpf(
				float(scale_from_value), float(scale_to_value), smoothstep(0.0, 1.0, scale_progress)
			)
			shard.scale = Vector2.ONE * scale_value

		var fade_start: float = lifetime * float(fragment.get("fade_start_fraction", 0.18))
		var fade: float = 1.0 - smoothstep(fade_start, lifetime, age)
		var fragment_canvas := shard as CanvasItem
		if fragment_canvas != null:
			var tint: Color = fragment_canvas.modulate
			tint.a = float(fragment["base_alpha"]) * fade
			fragment_canvas.modulate = tint

		fragment["age"] = age
		fragment["velocity"] = velocity
		if age >= lifetime:
			shard.queue_free()
			_detached_shed_fragments.remove_at(fragment_index)
		else:
			_detached_shed_fragments[fragment_index] = fragment


func _sample_trail_cross_section(
	target_distance: float,
	path: Array[Vector2],
	cumulative_distances: Array[float],
	tangents: Array[Vector2],
	normals: Array[Vector2],
	half_widths: Array[float]
) -> Dictionary:
	var right_index: int = 1
	while right_index < cumulative_distances.size() - 1 and cumulative_distances[right_index] < target_distance:
		right_index += 1
	var left_index: int = maxi(right_index - 1, 0)
	var span: float = maxf(
		cumulative_distances[right_index] - cumulative_distances[left_index],
		0.001
	)
	var blend: float = clampf(
		(target_distance - cumulative_distances[left_index]) / span,
		0.0,
		1.0
	)
	var center: Vector2 = path[left_index].lerp(path[right_index], blend)
	var tangent: Vector2 = tangents[left_index].lerp(tangents[right_index], blend).normalized()
	var normal: Vector2 = normals[left_index].lerp(normals[right_index], blend).normalized()
	var half_width: float = lerpf(half_widths[left_index], half_widths[right_index], blend)
	return {
		"position": center,
		"tangent": tangent,
		"normal": normal,
		"half_width": half_width
	}


func _nearest_trail_sample_index(
	target_distance: float,
	cumulative_distances: Array[float]
) -> int:
	var closest_index: int = 0
	var closest_error: float = INF
	for i in range(cumulative_distances.size()):
		var error: float = absf(cumulative_distances[i] - target_distance)
		if error < closest_error:
			closest_error = error
			closest_index = i
	return closest_index


func _update_particle_emitters(
	current_world_position: Vector2,
	movement: Vector2,
	distance_from_trail: float
) -> void:
	var valid_movement: bool = (
		distance_from_trail > 0.01
		and distance_from_trail <= max_segment_distance
	)
	if valid_movement:
		_last_emission_direction = -movement.normalized()

	# Drive the orb and its rear halo from the same direction and motion
	# sample used to position the real ribbon particles.
	var local_direction: Vector2 = _ball_visual.to_local(
		_ball_visual.global_position + _last_emission_direction
	).normalized()
	var emission_strength: float = (
		clampf(distance_from_trail / 6.0, 0.0, 1.0)
		if valid_movement
		else 0.0
	)

	var orb_material := _ball_visual.material as ShaderMaterial
	if orb_material != null:
		orb_material.set_shader_parameter("trail_direction", local_direction)
		orb_material.set_shader_parameter("trail_emission_strength", emission_strength)

	var rim_material := _rim_aura.material as ShaderMaterial
	if rim_material != null:
		rim_material.set_shader_parameter("trail_direction", local_direction)
		rim_material.set_shader_parameter("trail_emission_strength", emission_strength)

	# Spawn geometric fragments from the back of the orb, not its centre, so
	# they appear to break away from the comet tail rather than through the ball.
	var emission_position: Vector2 = (
		current_world_position + _last_emission_direction * trail_head_offset
	)
	for emitter in _particle_emitters:
		emitter.global_position = emission_position
		var particle_material := emitter.process_material as ParticleProcessMaterial
		if particle_material != null:
			particle_material.direction = Vector3(
				_last_emission_direction.x,
				_last_emission_direction.y,
				0.0
			)



func play_activation_jump_boost(is_streak: bool) -> void:
	# This is separate from the scheduled full-release pulse and landing flash.
	# It is a short, directional ribbon surge: Streak is brighter and a little faster.
	_activation_boost_pulse_active = true
	_activation_boost_pulse_progress = 0.0
	_activation_boost_pulse_strength = 0.72 if is_streak else 0.54
	_activation_boost_pulse_speed = 2.85 if is_streak else 2.45


func _update_activation_boost_pulse(delta: float) -> void:
	if _activation_boost_pulse_active:
		_activation_boost_pulse_progress = minf(
			_activation_boost_pulse_progress + delta * _activation_boost_pulse_speed,
			1.0
		)
		if _activation_boost_pulse_progress >= 1.0:
			_activation_boost_pulse_active = false
			_activation_boost_pulse_progress = -1.0
			_activation_boost_pulse_strength = 0.0

	var progress_for_shader: float = (
		_activation_boost_pulse_progress
		if _activation_boost_pulse_active
		else -1.0
	)
	var strength_for_shader: float = (
		_activation_boost_pulse_strength
		if _activation_boost_pulse_active
		else 0.0
	)
	var materials: Array[ShaderMaterial] = [
		_unified_shape.material as ShaderMaterial,
		_energy_line.material as ShaderMaterial,
		_trail_aura.material as ShaderMaterial
	]
	for shader_material in materials:
		if shader_material != null:
			shader_material.set_shader_parameter("jump_boost_progress", progress_for_shader)
			shader_material.set_shader_parameter("jump_boost_strength", strength_for_shader)


func _update_energy_pulse(delta: float) -> void:
	# A scheduled full-ribbon pulse travels from the orb toward the tail.
	# This function only advances a pulse after a landing sequence has launched it.
	if _pulse_active:
		if (
			_latest_trail_path.size() < 6
			or _latest_trail_total_distance < 70.0
		):
			# If the trail briefly becomes invalid mid-pulse, retry only after a
			# future eligible landing rather than launching into an empty ribbon.
			_pulse_active = false
			_pulse_progress = -1.0
			_landing_release_pending = true
		else:
			var previous_progress: float = _pulse_progress
			_pulse_progress = minf(_pulse_progress + delta * ENERGY_PULSE_SPEED, 1.0)

			if (
				_pulse_filament_enabled
				and not _pulse_filament_spawned
				and previous_progress < _pulse_filament_progress
				and _pulse_progress >= _pulse_filament_progress
			):
				_spawn_pulse_filament(_pulse_filament_progress)
				_pulse_filament_spawned = true

			if _pulse_progress >= ENERGY_PULSE_END:
				_pulse_active = false
				_pulse_progress = -1.0

	var progress_for_shader: float = _pulse_progress if _pulse_active else -1.0
	var strength_for_shader: float = 1.0 if _pulse_active else 0.0
	var materials: Array[ShaderMaterial] = [
		_unified_shape.material as ShaderMaterial,
		_energy_line.material as ShaderMaterial,
		_trail_aura.material as ShaderMaterial
	]
	for shader_material in materials:
		if shader_material != null:
			shader_material.set_shader_parameter("pulse_progress", progress_for_shader)
			shader_material.set_shader_parameter("pulse_strength", strength_for_shader)


func _start_energy_pulse() -> bool:
	if (
		_pulse_active
		or _latest_trail_path.size() < 6
		or _latest_trail_total_distance < 70.0
	):
		return false

	_pulse_active = true
	_pulse_progress = 0.0
	_pulse_filament_progress = _visual_rng.randf_range(0.34, 0.67)
	# The release has a configurable chance to spawn its outward filament.
	_pulse_filament_enabled = _visual_rng.randf() < clampf(full_release_filament_chance, 0.0, 1.0)
	_pulse_filament_spawned = false
	return true


func _spawn_pulse_filament(progress: float) -> void:
	if (
		_latest_trail_path.size() < 6
		or _latest_trail_total_distance < 90.0
		or _energy_filaments.size() >= ENERGY_FILAMENT_MAX_ACTIVE
	):
		return

	var section: Dictionary = _sample_trail_cross_section(
		_latest_trail_total_distance * progress,
		_latest_trail_path,
		_latest_trail_distances,
		_latest_trail_tangents,
		_latest_trail_normals,
		_latest_trail_half_widths
	)
	var center: Vector2 = section["position"]
	var tangent: Vector2 = section["tangent"]
	var normal: Vector2 = section["normal"]
	var half_width: float = float(section["half_width"])
	var side: float = -1.0 if _visual_rng.randf() < 0.5 else 1.0
	var outward: Vector2 = normal * side
	var anchor: Vector2 = center + outward * half_width * 0.86
	var length: float = _visual_rng.randf_range(24.0, 40.0)

	var offsets := PackedVector2Array()
	offsets.append(Vector2.ZERO)
	offsets.append(outward * length * 0.22 + tangent * _visual_rng.randf_range(-3.0, 3.0))
	offsets.append(outward * length * 0.46 + tangent * _visual_rng.randf_range(-7.0, 7.0))
	offsets.append(outward * length * 0.73 + tangent * _visual_rng.randf_range(-5.0, 8.0))
	offsets.append(outward * length + tangent * _visual_rng.randf_range(-7.0, 7.0))

	var lifetime: float = _visual_rng.randf_range(0.20, 0.31)
	_spawn_energy_filament_line(
		anchor,
		offsets,
		_visual_rng.randf_range(2.0, 2.8),
		lifetime
	)

	# A minority of events split near the outer half into a shorter secondary arc.
	if _visual_rng.randf() < 0.32 and _energy_filaments.size() < ENERGY_FILAMENT_MAX_ACTIVE:
		var branch_origin: Vector2 = anchor + offsets[2]
		var branch_direction: Vector2 = (outward + tangent * _visual_rng.randf_range(-0.48, 0.48)).normalized()
		var branch_length: float = length * _visual_rng.randf_range(0.42, 0.62)
		var branch_offsets := PackedVector2Array()
		branch_offsets.append(Vector2.ZERO)
		branch_offsets.append(branch_direction * branch_length * 0.36 + tangent * _visual_rng.randf_range(-3.0, 3.0))
		branch_offsets.append(branch_direction * branch_length * 0.72 + tangent * _visual_rng.randf_range(-4.0, 4.0))
		branch_offsets.append(branch_direction * branch_length)
		_spawn_energy_filament_line(
			branch_origin,
			branch_offsets,
			_visual_rng.randf_range(1.1, 1.6),
			lifetime * 0.88
		)


func _spawn_energy_filament_line(
	origin: Vector2,
	point_offsets: PackedVector2Array,
	line_width: float,
	lifetime: float
) -> void:
	var world_root: Node2D = get_tree().current_scene as Node2D
	if world_root == null:
		world_root = get_parent() as Node2D
	if world_root == null or point_offsets.size() < 2:
		return

	var filament := Line2D.new()
	filament.name = "CometPulseFilament"
	filament.z_as_relative = false
	filament.z_index = -1
	filament.width = line_width
	filament.joint_mode = Line2D.LINE_JOINT_ROUND
	filament.begin_cap_mode = Line2D.LINE_CAP_ROUND
	filament.end_cap_mode = Line2D.LINE_CAP_ROUND
	filament.antialiased = true

	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	filament.material = additive
	filament.gradient = _make_filament_gradient()
	world_root.add_child(filament)
	filament.global_position = origin
	for point_offset in point_offsets:
		filament.add_point(point_offset)

	_energy_filaments.append({
		"line": filament,
		"age": 0.0,
		"lifetime": lifetime,
		"base_width": line_width
	})


func _make_filament_gradient() -> Gradient:
	var gradient := Gradient.new()
	if visual_palette == 1:
		gradient.set_color(0, Color(1.20, 0.82, 1.65, 0.92))
		gradient.set_color(1, Color(0.58, 0.14, 1.25, 0.0))
	else:
		gradient.set_color(0, Color(0.62, 1.20, 1.70, 0.92))
		gradient.set_color(1, Color(0.10, 0.42, 1.25, 0.0))
	return gradient


func _update_energy_filaments(delta: float) -> void:
	for index in range(_energy_filaments.size() - 1, -1, -1):
		var filament_data: Dictionary = _energy_filaments[index]
		var line := filament_data.get("line") as Line2D
		if not is_instance_valid(line):
			_energy_filaments.remove_at(index)
			continue

		var age: float = float(filament_data["age"]) + delta
		var lifetime: float = float(filament_data["lifetime"])
		var t: float = clampf(age / maxf(lifetime, 0.001), 0.0, 1.0)
		var attack: float = smoothstep(0.0, 0.10, t)
		var fade: float = 1.0 - smoothstep(0.22, 1.0, t)
		var modulate_color: Color = line.modulate
		modulate_color.a = attack * fade
		line.modulate = modulate_color
		line.width = float(filament_data["base_width"]) * lerpf(1.0, 0.42, t)

		filament_data["age"] = age
		if age >= lifetime:
			line.queue_free()
			_energy_filaments.remove_at(index)
		else:
			_energy_filaments[index] = filament_data


 
func _update_combo_filaments(delta: float) -> void:
	# These small exterior accents remain attached to the moving ribbon. Unlike
	# full-release filaments, they are sparse, thin, tapered, and allowed to flicker.
	var combo_ready: bool = (
		_combo_energy_target > 0.5
		and _combo_energy_current > 0.18
		and _latest_trail_path.size() >= 4
		and _latest_trail_total_distance >= 48.0
	)

	if combo_ready:
		_combo_filament_spawn_clock += delta
		if (
			_combo_filament_spawn_clock >= _combo_filament_next_spawn
			and _combo_filaments.size() < COMBO_FILAMENT_MAX_ACTIVE
		):
			_combo_filament_spawn_clock = 0.0
			_combo_filament_next_spawn = _visual_rng.randf_range(
				COMBO_FILAMENT_INTERVAL_MIN,
				COMBO_FILAMENT_INTERVAL_MAX
			)
			_spawn_combo_filament()
	else:
		_combo_filament_spawn_clock = 0.0

	for index in range(_combo_filaments.size() - 1, -1, -1):
		var filament_data: Dictionary = _combo_filaments[index]
		var line := filament_data.get("line") as Line2D
		if not is_instance_valid(line):
			_combo_filaments.remove_at(index)
			continue

		var age: float = float(filament_data["age"]) + delta
		var lifetime: float = float(filament_data["lifetime"])
		var progress: float = clampf(age / maxf(lifetime, 0.001), 0.0, 1.0)
		var attack: float = smoothstep(0.0, 0.035, age)
		var fade: float = 1.0 - smoothstep(0.58, 1.0, progress)
		var flicker_phase: float = float(filament_data["phase"])
		var flicker_wave: float = 0.5 + 0.5 * sin(_trail_time * 12.0 + flicker_phase)
		var flicker: float = 0.24 + 0.76 * pow(flicker_wave, 3.5)
		var opacity: float = (
			attack
			* fade
			* flicker
			* float(filament_data["base_alpha"])
			* _combo_energy_current
		)
		line.modulate = Color(1.0, 1.0, 1.0, opacity)
		line.width = float(filament_data["base_width"]) * (0.88 + flicker * 0.16)

		# Sample several points along the local trail so each filament runs
		# longitudinally beside the comet and naturally follows its curves.
		if (
			_latest_trail_path.size() >= 4
			and _latest_trail_total_distance >= 1.0
		):
			var center_distance: float = (
				_latest_trail_total_distance * float(filament_data["progress"])
			)
			var center_section: Dictionary = _sample_trail_cross_section(
				center_distance,
				_latest_trail_path,
				_latest_trail_distances,
				_latest_trail_tangents,
				_latest_trail_normals,
				_latest_trail_half_widths
			)
			var side: float = float(filament_data["side"])
			var center_normal: Vector2 = center_section["normal"] * side
			var center_half_width: float = float(center_section["half_width"])
			var lateral_gap: float = float(filament_data["lateral_gap"])
			var anchor: Vector2 = (
				center_section["position"]
				+ center_normal * (center_half_width + lateral_gap)
			)
			var length: float = float(filament_data["length"])
			var flare: float = float(filament_data["flare"])
			var wave_amplitude: float = float(filament_data["wave_amplitude"])
			var phase: float = float(filament_data["phase"])
			line.global_position = anchor

			for point_index in range(line.get_point_count()):
				var along: float = (
					float(point_index) / float(maxi(line.get_point_count() - 1, 1))
				)
				var sample_distance: float = clampf(
					center_distance + (along - 0.5) * length,
					0.0,
					_latest_trail_total_distance
				)
				var section: Dictionary = _sample_trail_cross_section(
					sample_distance,
					_latest_trail_path,
					_latest_trail_distances,
					_latest_trail_tangents,
					_latest_trail_normals,
					_latest_trail_half_widths
				)
				var outward: Vector2 = section["normal"] * side
				var half_width: float = float(section["half_width"])
				var outward_flare: float = flare * sin(PI * along)
				var live_wave: float = (
					sin(_trail_time * 7.6 + phase + along * 3.2)
					* wave_amplitude
					* sin(PI * along)
				)
				var world_point: Vector2 = (
					section["position"]
					+ outward * (
						half_width
						+ lateral_gap
						+ outward_flare
						+ live_wave
					)
				)
				line.set_point_position(point_index, world_point - anchor)

		filament_data["age"] = age
		if age >= lifetime or _combo_energy_current < 0.015:
			line.queue_free()
			_combo_filaments.remove_at(index)
		else:
			_combo_filaments[index] = filament_data


func _spawn_combo_filament() -> void:
	if (
		_combo_filaments.size() >= COMBO_FILAMENT_MAX_ACTIVE
		or _latest_trail_path.size() < 4
		or _latest_trail_total_distance < 48.0
	):
		return

	var length: float = _visual_rng.randf_range(18.0, 33.0)
	# Keep the whole streak on the visible trail, so it can extend both ways
	# along the local flow without being clipped at the orb head or tail.
	var edge_margin: float = clampf(
		length * 0.58 / _latest_trail_total_distance,
		0.16,
		0.42
	)
	var progress: float = _visual_rng.randf_range(edge_margin, 1.0 - edge_margin)
	var section: Dictionary = _sample_trail_cross_section(
		_latest_trail_total_distance * progress,
		_latest_trail_path,
		_latest_trail_distances,
		_latest_trail_tangents,
		_latest_trail_normals,
		_latest_trail_half_widths
	)
	var side: float = -1.0 if _visual_rng.randf() < 0.5 else 1.0
	var outward: Vector2 = section["normal"] * side
	var lateral_gap: float = _visual_rng.randf_range(4.5, 7.0)
	var anchor: Vector2 = section["position"] + outward * (
		float(section["half_width"]) + lateral_gap
	)
	var line_width: float = _visual_rng.randf_range(1.0, 1.65)
	var lifetime: float = _visual_rng.randf_range(
		COMBO_FILAMENT_LIFETIME_MIN,
		COMBO_FILAMENT_LIFETIME_MAX
	)
	var phase: float = _visual_rng.randf_range(0.0, TAU)

	var world_root: Node2D = get_tree().current_scene as Node2D
	if world_root == null:
		world_root = get_parent() as Node2D
	if world_root == null:
		return

	var filament := Line2D.new()
	filament.name = "PersistentComboFilament"
	filament.z_as_relative = false
	filament.z_index = -1
	filament.width = line_width
	filament.joint_mode = Line2D.LINE_JOINT_ROUND
	filament.begin_cap_mode = Line2D.LINE_CAP_ROUND
	filament.end_cap_mode = Line2D.LINE_CAP_ROUND
	filament.antialiased = true

	var taper := Curve.new()
	taper.add_point(Vector2(0.0, 0.10))
	taper.add_point(Vector2(0.16, 0.82))
	taper.add_point(Vector2(0.43, 1.0))
	taper.add_point(Vector2(0.76, 0.48))
	taper.add_point(Vector2(1.0, 0.015))
	filament.width_curve = taper

	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	filament.material = additive

	var gradient := Gradient.new()
	var tint := Color(_combo_tint.x, _combo_tint.y, _combo_tint.z, 0.94)
	var tail_tint := Color(
		_combo_tint.x * 0.48,
		_combo_tint.y * 0.48,
		_combo_tint.z * 0.48,
		0.0
	)
	gradient.set_color(0, tint)
	gradient.set_color(1, tail_tint)
	filament.gradient = gradient
	for point_index in range(5):
		filament.add_point(Vector2.ZERO)

	world_root.add_child(filament)
	filament.global_position = anchor

	_combo_filaments.append({
		"line": filament,
		"age": 0.0,
		"lifetime": lifetime,
		"base_width": line_width,
		"base_alpha": _visual_rng.randf_range(0.58, 0.82),
		"progress": progress,
		"side": side,
		"length": length,
		"lateral_gap": lateral_gap,
		"flare": _visual_rng.randf_range(1.2, 4.8),
		"wave_amplitude": _visual_rng.randf_range(0.8, 1.9),
		"phase": phase,
	})


func _apply_visual_palette() -> void:
	var energy_head: Color
	var energy_tail: Color
	var aura_head: Color
	var aura_tail: Color
	var soft_particle_tint: Color
	var diamond_tint: Color
	var square_tint: Color
	var shard_tint: Color
	var contour_color: Color

	if visual_palette == 1:
		# The trail now shares the orb's indigo-violet energy, with a luminous
		# rose-lavender head and restrained cyan reflections through the volume.
		energy_head = Color(1.02, 0.50, 1.48, 1.0)
		energy_tail = Color(0.12, 0.022, 0.38, 1.0)
		aura_head = Color(0.58, 0.22, 1.02, 0.94)
		aura_tail = Color(0.045, 0.012, 0.20, 0.0)
		soft_particle_tint = Color(0.48, 0.54, 1.08, 0.70)
		diamond_tint = Color(0.34, 0.94, 1.38, 0.92)
		square_tint = Color(1.02, 0.38, 1.02, 0.88)
		shard_tint = Color(1.02, 0.70, 1.38, 0.94)
		contour_color = Color(1.65, 0.82, 3.15, 0.92)
	else:
		energy_head = Color(0.72, 0.94, 1.0, 1.0)
		energy_tail = Color(0.035, 0.16, 0.82, 1.0)
		aura_head = Color(0.12, 0.58, 1.0, 1.0)
		aura_tail = Color(0.008, 0.035, 0.25, 1.0)
		soft_particle_tint = Color(0.18, 0.48, 0.82, 0.72)
		diamond_tint = Color(0.40, 0.78, 1.25, 1.0)
		square_tint = Color(0.12, 0.42, 1.18, 0.96)
		shard_tint = Color(0.62, 0.90, 1.30, 1.0)
		contour_color = Color(0.20, 2.4, 5.8, 1.0)

	# The orb's trailing emission uses the exact luminous hue of the comet head,
	# so the connection reads as one continuous energy source.
	var orb_emission_color := Vector3(1.16, 0.42, 1.48) if visual_palette == 1 else Vector3(0.30, 1.00, 1.60)

	# Duplicate materials locally so palette changes don't mutate shared resources.
	var orb_material := _ball_visual.material as ShaderMaterial
	if orb_material != null:
		orb_material = orb_material.duplicate() as ShaderMaterial
		orb_material.set_shader_parameter("palette_mode", visual_palette)
		orb_material.set_shader_parameter("trail_emission_color", orb_emission_color)
		orb_material.set_shader_parameter("trail_direction", Vector2(0.0, 1.0))
		orb_material.set_shader_parameter("trail_emission_strength", 0.0)
		_ball_visual.material = orb_material

	if _rim_aura != null:
		var rim_aura_material := _rim_aura.material as ShaderMaterial
		if rim_aura_material != null:
			rim_aura_material = rim_aura_material.duplicate() as ShaderMaterial
			rim_aura_material.set_shader_parameter("palette_mode", visual_palette)
			rim_aura_material.set_shader_parameter("trail_emission_color", orb_emission_color)
			rim_aura_material.set_shader_parameter("trail_direction", Vector2(0.0, 1.0))
			rim_aura_material.set_shader_parameter("trail_emission_strength", 0.0)
			_rim_aura.material = rim_aura_material

	if _unified_shape != null:
		var unified_material := _unified_shape.material as ShaderMaterial
		if unified_material != null:
			unified_material = unified_material.duplicate() as ShaderMaterial
			unified_material.set_shader_parameter("palette_mode", visual_palette)
			_unified_shape.material = unified_material

	var energy_material := _energy_line.material as ShaderMaterial
	if energy_material != null:
		energy_material = energy_material.duplicate() as ShaderMaterial
		energy_material.set_shader_parameter("palette_mode", visual_palette)
		_energy_line.material = energy_material

	var aura_material := _trail_aura.material as ShaderMaterial
	if aura_material != null:
		aura_material = aura_material.duplicate() as ShaderMaterial
		aura_material.set_shader_parameter("palette_mode", visual_palette)
		_trail_aura.material = aura_material

	_set_line_gradient(_energy_line, energy_head, energy_tail)
	_set_line_gradient(_trail_aura, aura_head, aura_tail)

	# All filaments share the contour hue; each strand's own gradient retains
	# its lower opacity so the lines feel grown from the same outer energy.
	if _unified_contour != null:
		# Same hue on both flanks; the gradient's alpha profile fades toward
		# the tip symmetrically instead of making one side darker than the other.
		_set_line_gradient(_unified_contour, contour_color, contour_color)

	# Give each fragment type a distinct but coordinated tint. The atlas
	# itself is neutral white, so these colors remain clear in both palettes.
	var soft_emitter := get_node_or_null("TrailParticles") as GPUParticles2D
	var diamond_emitter := get_node_or_null("TrailDiamonds") as GPUParticles2D
	var square_emitter := get_node_or_null("TrailSquares") as GPUParticles2D
	var shard_emitter := get_node_or_null("TrailShards") as GPUParticles2D

	if soft_emitter != null:
		soft_emitter.modulate = soft_particle_tint
	if diamond_emitter != null:
		diamond_emitter.modulate = diamond_tint
	if square_emitter != null:
		square_emitter.modulate = square_tint
	if shard_emitter != null:
		shard_emitter.modulate = shard_tint


func _set_line_gradient(
	line: Line2D,
	head_color: Color,
	tail_color: Color
) -> void:
	if line.gradient == null:
		return

	var gradient := line.gradient.duplicate() as Gradient
	for index in range(gradient.get_point_count()):
		var original: Color = gradient.get_color(index)
		var t: float = gradient.get_offset(index)
		var color: Color = head_color.lerp(tail_color, t)
		color.a = original.a
		gradient.set_color(index, color)

	line.gradient = gradient
