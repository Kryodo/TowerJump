extends StaticBody2D
## Wiederverwendbare Plattform (StaticBody2D mit One-Way-Collision) in vier
## Varianten (siehe PlatformType). Wird vom PlatformSpawner gepoolt: Instanzen
## werden nie gelöscht, sondern per spawn_as() an eine neue Stelle "teleportiert"
## und dabei komplett neu konfiguriert (Typ, Position, Zustand).

enum PlatformType {
	NORMAL,
	MOVING,
	BREAKABLE,
	SPRING,
}

@export var width: float = 220.0
@export var height: float = 20.0

var width_scale: float = 1.0

@export_group("Beweglich")
@export var move_radius: float = 90.0
@export var move_speed: float = 1.6
@export var view_safe_margin: float = 40.0

@export_group("Brüchig")
@export var breakable_warning_duration: float = 0.3
@export var breakable_flicker_color: Color = Color(1.0, 0.35, 0.25, 1.0)
@export var breakable_wobble_amplitude: float = 5.0

@export_group("Spring")
@export var spring_multiplier: float = 1.75

const NEON_COLOR := Color(0.0, 0.65, 0.90, 1.0)

# The shard stays shallow: landing remains the dominant horizontal read,
# while a few angled planes give the underside physical depth.
# A compact 2.5D shard: keep the vertical sidewall shallow and let the
# broad top plane, bevel and neon edge do most of the visual work.
# Master platform proportions: a soft trapezoid with a broad enamel face
# and a compact underside. Collision dimensions stay independent.
const BODY_VISUAL_EXTRA_DEPTH := 10.0
const BODY_TOP_OVERHANG := 1.0
const HOVER_GLOW_EXTRA_WIDTH := 1.08
const TOP_BEVEL_DEPTH := 8.0
const TOP_FACE_DEPTH := 15.0
const NEON_BLOOM_DEPTH := 9.5
const NEON_EDGE_DEPTH := 4.4
const SILHOUETTE_SEGMENTS_PER_EDGE := 3

const IDLE_SHEEN_CHANCE := 0.38
const IDLE_SHEEN_MIN_SPAWN_GAP := 2
const IDLE_SHEEN_MAX_SPAWN_GAP := 5
const IDLE_SHEEN_DELAY_MIN := 0.35
const IDLE_SHEEN_DELAY_MAX := 1.20
const IDLE_SHEEN_DURATION_MIN := 0.36
const IDLE_SHEEN_DURATION_MAX := 0.50

static var _sheen_spawn_sequence: int = 0
static var _last_sheen_spawn_sequence: int = -1000

const LandingApproachStateScript := preload(
	"res://scripts/landing/landing_approach_state.gd"
)
const PlatformResonanceFieldScript := preload(
	"res://scripts/platform/platform_resonance_field.gd"
)

# Physical landing is surfaced as an event so the centralized landing system
# can fan the same event out to future ball/effect/score/combo/camera/audio layers.
signal landing_occurred(landing_world_x: float)

var platform_type: PlatformType = PlatformType.NORMAL
## Increments every time this pooled node is assigned a new platform spawn.
var spawn_generation: int = 0

var _base_position: Vector2 = Vector2.ZERO
var _move_phase: float = 0.0
var _is_breaking: bool = false
var _broken: bool = false

# Platform-local visual state is kept in a dedicated helper. The controller
# owns targeting/prediction; the platform only exposes a visual adapter.
var _landing_approach: LandingApproachState = LandingApproachState.new()
var _landing_confirmation_tween: Tween = null
var _resonance_field: Node2D = null
var _last_landing_world_x: float = 0.0
var _idle_sheen_delay: float = -1.0
var _idle_sheen_tween: Tween = null
var _shape_variation_seed: float = 0.0

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _hover_glow: Polygon2D = $HoverGlow
@onready var _hover_shadow: Polygon2D = $HoverShadow
@onready var _visual: Polygon2D = $Visual
@onready var _side_facet_left: Polygon2D = $SideFacetLeft
@onready var _side_facet_center: Polygon2D = $SideFacetCenter
@onready var _side_facet_right: Polygon2D = $SideFacetRight
@onready var _bevel_highlight: Polygon2D = $BevelHighlight
@onready var _top_face: Polygon2D = $TopFace
@onready var _neon_bloom: Polygon2D = $NeonBloom
@onready var _neon_edge: Polygon2D = $NeonEdge

func _ready() -> void:
	add_to_group("platforms")
	_collision_shape.one_way_collision = true

	_create_resonance_field()
	_apply_geometry()
	_schedule_idle_sheen()


func _create_resonance_field() -> void:
	if _resonance_field != null and is_instance_valid(_resonance_field):
		return

	_resonance_field = Node2D.new()
	_resonance_field.name = "ResonanceField"
	_resonance_field.set_script(PlatformResonanceFieldScript)
	add_child(_resonance_field)
	# Draw the field before the body and neon edge so its energy stays outside
	# and beneath the platform instead of obscuring its established silhouette.
	move_child(_resonance_field, 0)

func _apply_geometry() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width * width_scale, height)
	_collision_shape.shape = shape

	var hw: float = half_width()
	var hh: float = height * 0.5
	var visual_top: float = -hh - BODY_TOP_OVERHANG
	var visual_bottom: float = hh + BODY_VISUAL_EXTRA_DEPTH
	var visual_height: float = visual_bottom - visual_top

	# A compact hover shadow grounds the platform without drawing a hard
	# outline around it.
	_set_soft_shadow_geometry(
		_hover_glow,
		hw * HOVER_GLOW_EXTRA_WIDTH,
		7.0,
		visual_bottom + 4.0
	)
	_set_soft_shadow_geometry(
		_hover_shadow,
		hw * 0.82,
		4.0,
		visual_bottom + 2.5
	)

	# Outer body: soft trapezoid, slightly convex across the landing edge,
	# rounded shoulders and a shallow tapered underside.
	var silhouette := _build_floating_silhouette(hw, visual_top, visual_bottom)
	_set_polygon_with_bounds(_visual, silhouette, -hw, visual_top, hw, visual_bottom)
	_visual.color = Color.WHITE
	_visual.set_instance_shader_parameter("platform_height", visual_height)

	# The lower body uses three broad, connected-looking color planes.
	# Their angles are subtle; they describe volume rather than attached parts.
	_set_relative_polygon(
		_side_facet_left,
		PackedVector2Array([
			Vector2(-0.94, 0.61),
			Vector2(-0.56, 0.64),
			Vector2(-0.31, 0.84),
			Vector2(-0.66, 0.96),
			Vector2(-0.91, 0.80)
		]),
		hw,
		visual_top,
		visual_bottom
	)
	_side_facet_left.color = Color("#704B98")

	_set_relative_polygon(
		_side_facet_center,
		PackedVector2Array([
			Vector2(-0.56, 0.64),
			Vector2(-0.08, 0.65),
			Vector2(0.20, 0.91),
			Vector2(-0.31, 0.84)
		]),
		hw,
		visual_top,
		visual_bottom
	)
	_side_facet_center.color = Color("#463064")

	_set_relative_polygon(
		_side_facet_right,
		PackedVector2Array([
			Vector2(-0.08, 0.65),
			Vector2(0.91, 0.57),
			Vector2(0.96, 0.75),
			Vector2(0.66, 0.94),
			Vector2(0.20, 0.91)
		]),
		hw,
		visual_top,
		visual_bottom
	)
	_side_facet_right.color = Color("#5A3A7C")

	# The upper bevel is a softly lit transition into the top face, not a
	# separate frame. It remains visible around the inset enamel surface.
	var profile_min_y: float = visual_top + visual_height * 0.025
	var profile_max_y: float = visual_top + visual_height * 0.125
	var bevel_top_offset: float = 0.4
	var bevel_polygon := _build_upper_band(
		hw,
		visual_top,
		visual_bottom,
		bevel_top_offset,
		TOP_BEVEL_DEPTH
	)
	_set_polygon_with_bounds(
		_bevel_highlight,
		bevel_polygon,
		-hw,
		profile_min_y + bevel_top_offset,
		hw,
		profile_max_y + bevel_top_offset + TOP_BEVEL_DEPTH
	)
	_bevel_highlight.color = Color.WHITE

	# Broad, inset top face. The 15-unit face depth gives the highlight enough
	# area to read at normal mobile scale, while the sides remain compact.
	var top_face_offset: float = 5.2
	var top_face_polygon := _build_top_face(
		hw,
		visual_top,
		visual_bottom,
		top_face_offset,
		TOP_FACE_DEPTH
	)
	_set_polygon_with_bounds(
		_top_face,
		top_face_polygon,
		-hw,
		profile_min_y + top_face_offset,
		hw,
		profile_max_y + top_face_offset + TOP_FACE_DEPTH
	)
	_top_face.color = Color.WHITE
	_top_face.set_instance_shader_parameter("landing_pulse", 0.0)

	# A diffuse violet/cyan reflection sits behind the crisp neon core.
	var bloom_top_offset: float = -1.8
	var bloom_polygon := _build_upper_band(
		hw,
		visual_top,
		visual_bottom,
		bloom_top_offset,
		NEON_BLOOM_DEPTH
	)
	_set_polygon_with_bounds(
		_neon_bloom,
		bloom_polygon,
		-hw,
		profile_min_y + bloom_top_offset,
		hw,
		profile_max_y + NEON_BLOOM_DEPTH
	)
	_neon_bloom.color = Color.WHITE

	# Signature neon edge: thin, continuous, and visually seated in the bevel.
	var neon_top_offset: float = 1.4
	var neon_polygon := _build_upper_band(
		hw,
		visual_top,
		visual_bottom,
		neon_top_offset,
		neon_top_offset + NEON_EDGE_DEPTH
	)
	_neon_edge.polygon = neon_polygon
	_set_polygon_with_bounds(
		_neon_edge,
		neon_polygon,
		-hw,
		profile_min_y + neon_top_offset,
		hw,
		profile_max_y + neon_top_offset + NEON_EDGE_DEPTH
	)
	_neon_edge.set_instance_shader_parameter("platform_width", width * width_scale)
	_neon_edge.set_instance_shader_parameter("platform_height", height)
	_neon_edge.set_instance_shader_parameter("edge_height", NEON_EDGE_DEPTH)
	_neon_edge.set_instance_shader_parameter(
		"edge_top",
		visual_top + visual_height * 0.035 + neon_top_offset
	)
	_neon_edge.set_instance_shader_parameter("idle_sheen_progress", -1.0)
	_sync_neon_bloom_feedback()

	if _resonance_field != null and is_instance_valid(_resonance_field):
		_resonance_field.call(
			"configure",
			int(platform_type),
			width * width_scale,
			height
		)


func _sync_neon_bloom_feedback(
	charge: float = 0.0,
	activated: float = 0.0,
	landing_confirm: float = 0.0
) -> void:
	# Keep the edge bloom and the enamel's reflected edge light synchronized.
	if is_instance_valid(_neon_bloom):
		_neon_bloom.set_instance_shader_parameter("approach_charge", charge)
		_neon_bloom.set_instance_shader_parameter("activated", activated)
		_neon_bloom.set_instance_shader_parameter("landing_confirm", landing_confirm)
	if is_instance_valid(_top_face):
		_top_face.set_instance_shader_parameter("approach_charge", charge)
		_top_face.set_instance_shader_parameter("activated", activated)
		_top_face.set_instance_shader_parameter("landing_confirm", landing_confirm)


func _get_platform_upper_profile() -> Array[Vector2]:
	# A gentle convex arc with softened ends. It is intentionally more
	# regular than the underside so the landing edge reads cleanly.
	return [
		Vector2(-0.92, 0.105),
		Vector2(-0.85, 0.050),
		Vector2(-0.62, 0.028),
		Vector2(-0.30, 0.040),
		Vector2(0.04, 0.022),
		Vector2(0.38, 0.038),
		Vector2(0.68, 0.028),
		Vector2(0.86, 0.052),
		Vector2(0.93, 0.108)
	]


func _build_floating_silhouette(
	half_width: float,
	top: float,
	bottom: float
) -> PackedVector2Array:
	# Rounded trapezoid: broad upper shoulders, a controlled slight convexity
	# across the landing edge and a narrower lower contour.
	var anchors: Array[Vector2] = [
		Vector2(-0.97, 0.27),
		Vector2(-0.94, 0.12),
		Vector2(-0.86, 0.045),
		Vector2(-0.67, 0.025),
		Vector2(-0.36, 0.035),
		Vector2(-0.04, 0.020),
		Vector2(0.30, 0.035),
		Vector2(0.64, 0.025),
		Vector2(0.85, 0.050),
		Vector2(0.95, 0.13),
		Vector2(0.99, 0.29),
		Vector2(0.96, 0.56),
		Vector2(0.83, 0.77),
		Vector2(0.60, 0.90),
		Vector2(0.28, 0.96),
		Vector2(-0.08, 0.91),
		Vector2(-0.43, 0.95),
		Vector2(-0.72, 0.84),
		Vector2(-0.91, 0.65)
	]

	var points := PackedVector2Array()
	for anchor_index in range(anchors.size()):
		var previous_point: Vector2 = anchors[(anchor_index - 1 + anchors.size()) % anchors.size()]
		var current_point: Vector2 = anchors[anchor_index]
		var next_point: Vector2 = anchors[(anchor_index + 1) % anchors.size()]
		var following_point: Vector2 = anchors[(anchor_index + 2) % anchors.size()]

		for segment_index in range(SILHOUETTE_SEGMENTS_PER_EDGE):
			var t: float = float(segment_index) / float(SILHOUETTE_SEGMENTS_PER_EDGE)
			var t_squared: float = t * t
			var t_cubed: float = t_squared * t
			var sample: Vector2 = (
				current_point * 2.0
				+ (-previous_point + next_point) * t
				+ (
					previous_point * 2.0
					- current_point * 5.0
					+ next_point * 4.0
					- following_point
				) * t_squared
				+ (
					-previous_point
					+ current_point * 3.0
					- next_point * 3.0
					+ following_point
				) * t_cubed
			) * 0.5
			sample.x = clampf(sample.x, -0.995, 0.995)
			sample.y = clampf(sample.y, 0.015, 0.985)
			if anchor_index >= 10:
				sample.x += sin(float(anchor_index) * 2.31 + _shape_variation_seed) * 0.004
				sample.y += sin(float(anchor_index) * 1.73 + _shape_variation_seed) * 0.006
			points.append(Vector2(
				sample.x * half_width,
				lerpf(top, bottom, sample.y)
			))
	return points


func _build_top_face(
	half_width: float,
	top: float,
	bottom: float,
	top_offset: float,
	face_depth: float
) -> PackedVector2Array:
	var profile := _get_platform_upper_profile()
	var polygon := PackedVector2Array()

	# The upper edge follows the outer contour but sits slightly inset from it.
	for upper_point in profile:
		var top_inset_x: float = signf(upper_point.x) * 6.0
		polygon.append(Vector2(
			upper_point.x * half_width - top_inset_x,
			lerpf(top, bottom, upper_point.y) + top_offset
		))

	# The far edge tapers inward gently, producing a soft trapezoidal enamel face.
	for index in range(profile.size() - 1, -1, -1):
		var lower_point: Vector2 = profile[index]
		var lower_x: float = lower_point.x * 0.88
		var lower_inset_x: float = signf(lower_point.x) * 3.0
		polygon.append(Vector2(
			lower_x * half_width - lower_inset_x,
			lerpf(top, bottom, lower_point.y) + top_offset + face_depth
		))
	return polygon


func _set_relative_polygon(
	node: Polygon2D,
	relative_points: PackedVector2Array,
	half_width: float,
	top: float,
	bottom: float
) -> void:
	var polygon := PackedVector2Array()
	for local_point in relative_points:
		polygon.append(Vector2(
			local_point.x * half_width,
			lerpf(top, bottom, local_point.y)
		))
	var uv := PackedVector2Array()
	for uv_point in relative_points:
		uv.append(Vector2((uv_point.x + 1.0) * 0.5, uv_point.y))
	node.polygon = polygon
	node.uv = uv


func _build_upper_band(
	half_width: float,
	top: float,
	bottom: float,
	top_offset: float,
	bottom_offset: float
) -> PackedVector2Array:
	var profile := _get_platform_upper_profile()
	var polygon := PackedVector2Array()
	for upper_point in profile:
		polygon.append(Vector2(
			upper_point.x * half_width,
			lerpf(top, bottom, upper_point.y) + top_offset
		))
	for index in range(profile.size() - 1, -1, -1):
		var lower_point: Vector2 = profile[index]
		polygon.append(Vector2(
			lower_point.x * half_width,
			lerpf(top, bottom, lower_point.y) + bottom_offset
		))
	return polygon


func _set_polygon_with_bounds(
	node: Polygon2D,
	polygon: PackedVector2Array,
	left: float,
	top: float,
	right: float,
	bottom: float
) -> void:
	node.polygon = polygon
	var polygon_uv := PackedVector2Array()
	for point in polygon:
		polygon_uv.append(Vector2(
			clampf(inverse_lerp(left, right, point.x), 0.0, 1.0),
			clampf(inverse_lerp(top, bottom, point.y), 0.0, 1.0)
		))
	node.uv = polygon_uv


func _set_soft_shadow_geometry(
	shadow: Polygon2D,
	half_width: float,
	half_height: float,
	center_y: float
) -> void:
	shadow.position = Vector2(0.0, center_y)
	shadow.polygon = PackedVector2Array([
		Vector2(-half_width, -half_height),
		Vector2(half_width, -half_height),
		Vector2(half_width, half_height),
		Vector2(-half_width, half_height)
	])
	shadow.uv = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(1.0, 0.0),
		Vector2(1.0, 1.0),
		Vector2(0.0, 1.0)
	])


func _process(delta: float) -> void:
	if _idle_sheen_delay < 0.0:
		return
	# Pooled platform nodes can exist off-screen before they enter the viewport.
	# Pause the one-shot timer until the platform is actually visible.
	if not _is_platform_on_screen():
		return
	_idle_sheen_delay -= delta
	if _idle_sheen_delay > 0.0:
		return

	if _is_idle_sheen_allowed():
		_idle_sheen_delay = -1.0
		_play_idle_sheen()
	elif _can_wait_for_idle_sheen():
		# Keep the selected flash pending through the approach window. Once the
		# platform becomes activated/landed, it is cancelled instead of lost or
		# allowed to fire over gameplay feedback.
		_idle_sheen_delay = 0.18
	else:
		_idle_sheen_delay = -1.0


func _can_wait_for_idle_sheen() -> bool:
	if not visible or _broken or _is_breaking:
		return false
	var active: float = float(_neon_edge.get_instance_shader_parameter("activated"))
	var confirm: float = float(_neon_edge.get_instance_shader_parameter("landing_confirm"))
	return active <= 0.001 and confirm <= 0.001


func _is_platform_on_screen() -> bool:
	if not is_inside_tree() or not visible:
		return false
	var canvas_transform: Transform2D = get_viewport().get_canvas_transform()
	var screen_center: Vector2 = canvas_transform * global_position
	var screen_scale_x: float = canvas_transform.x.length()
	var screen_scale_y: float = canvas_transform.y.length()
	var half_screen_width: float = half_width() * screen_scale_x
	var half_screen_height: float = height * screen_scale_y * 0.5
	var screen_rect := Rect2(
		Vector2(screen_center.x - half_screen_width, screen_center.y - half_screen_height),
		Vector2(half_screen_width * 2.0, half_screen_height * 2.0)
	)
	return screen_rect.intersects(get_viewport().get_visible_rect())


func _schedule_idle_sheen() -> void:
	if _idle_sheen_tween != null and _idle_sheen_tween.is_valid():
		_idle_sheen_tween.kill()
	_idle_sheen_tween = null
	_idle_sheen_delay = -1.0
	_neon_edge.set_instance_shader_parameter("idle_sheen_progress", -1.0)

	_sheen_spawn_sequence += 1
	var spawn_gap: int = _sheen_spawn_sequence - _last_sheen_spawn_sequence
	if spawn_gap < IDLE_SHEEN_MIN_SPAWN_GAP:
		return
	# Randomize the gap, but guarantee another event by the maximum gap.
	if spawn_gap < IDLE_SHEEN_MAX_SPAWN_GAP and randf() > IDLE_SHEEN_CHANCE:
		return

	_last_sheen_spawn_sequence = _sheen_spawn_sequence
	_idle_sheen_delay = randf_range(IDLE_SHEEN_DELAY_MIN, IDLE_SHEEN_DELAY_MAX)


func _is_idle_sheen_allowed() -> bool:
	if not visible or _broken or _is_breaking:
		return false
	if _landing_approach.progress > 0.0001:
		return false
	var charge: float = float(_neon_edge.get_instance_shader_parameter("approach_charge"))
	var active: float = float(_neon_edge.get_instance_shader_parameter("activated"))
	var confirm: float = float(_neon_edge.get_instance_shader_parameter("landing_confirm"))
	return charge <= 0.001 and active <= 0.001 and confirm <= 0.001


func _set_idle_sheen_progress(value: float) -> void:
	if is_instance_valid(_neon_edge):
		_neon_edge.set_instance_shader_parameter("idle_sheen_progress", value)


func _play_idle_sheen() -> void:
	_neon_edge.set_instance_shader_parameter("idle_sheen_progress", 0.0)
	_idle_sheen_tween = create_tween()
	var sheen_duration: float = randf_range(
		IDLE_SHEEN_DURATION_MIN,
		IDLE_SHEEN_DURATION_MAX
	)
	_idle_sheen_tween.tween_method(
		_set_idle_sheen_progress,
		0.0,
		1.0,
		sheen_duration
	).set_trans(Tween.TRANS_LINEAR)
	_idle_sheen_tween.tween_callback(
		func() -> void:
			if is_instance_valid(_neon_edge):
				_neon_edge.set_instance_shader_parameter("idle_sheen_progress", -1.0)
			_idle_sheen_tween = null
	)


func _physics_process(delta: float) -> void:
	if platform_type != PlatformType.MOVING or _is_breaking or _broken:
		return

	_move_phase += move_speed * delta
	var safe_move_radius: float = move_radius
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera != null:
		var viewport_width: float = get_viewport_rect().size.x
		var visible_world_width: float = viewport_width / maxf(camera.zoom.x, 0.001)
		var camera_center_x: float = camera.get_screen_center_position().x
		var safe_left: float = (
			camera_center_x - visible_world_width * 0.5
			+ half_width() + maxf(view_safe_margin, 0.0)
		)
		var safe_right: float = (
			camera_center_x + visible_world_width * 0.5
			- half_width() - maxf(view_safe_margin, 0.0)
		)
		var available_left: float = _base_position.x - safe_left
		var available_right: float = safe_right - _base_position.x
		safe_move_radius = minf(
			move_radius,
			maxf(minf(available_left, available_right), 0.0)
		)

	position.x = _base_position.x + sin(_move_phase) * safe_move_radius

func half_width() -> float:
	return width * width_scale * 0.5

func spawn_as(
	type: PlatformType,
	new_position: Vector2,
	new_width_scale: float = 1.0
) -> void:
	spawn_generation += 1
	platform_type = type
	width_scale = new_width_scale

	global_position = new_position
	_base_position = new_position
	_move_phase = randf_range(0.0, TAU)
	_shape_variation_seed = randf_range(-PI, PI)

	_is_breaking = false
	_broken = false
	_landing_approach.reset()
	reset_landing_feedback_visual()

	modulate = Color.WHITE

	_collision_shape.disabled = false
	visible = true

	_apply_geometry()
	_schedule_idle_sheen()

func on_ball_landed(landing_world_x: float) -> float:
	# Preserve the physical contact point for the visual response that follows
	# landing confirmation; this does not alter scoring or jump physics.
	_last_landing_world_x = landing_world_x

	# Surface the physical landing. LandingFeedbackController turns this into
	# one LandingEvent that all future reaction layers can consume.
	landing_occurred.emit(landing_world_x)

	_landing_approach.complete()
	_neon_edge.set_instance_shader_parameter("approach_charge", 1.0)
	_neon_edge.set_instance_shader_parameter("activated", 1.0)
	_sync_neon_bloom_feedback(1.0, 1.0, 0.0)

	if platform_type == PlatformType.BREAKABLE:
		_start_breaking()
		return 1.0

	if platform_type == PlatformType.SPRING:
		return spring_multiplier

	return 1.0

func play_landing_confirmation(strength: float = 1.0) -> void:
	if _landing_confirmation_tween != null and _landing_confirmation_tween.is_valid():
		_landing_confirmation_tween.kill()

	if _resonance_field != null and is_instance_valid(_resonance_field):
		_resonance_field.call(
			"play_landing_wave",
			_last_landing_world_x,
			strength
		)

	_neon_edge.set_instance_shader_parameter("activated", 1.0)
	_neon_edge.set_instance_shader_parameter("landing_confirm", 0.0)
	_sync_neon_bloom_feedback(1.0, 1.0, 0.0)
	_visual.set_instance_shader_parameter(
		"landing_pulse",
		0.0
	)
	_top_face.set_instance_shader_parameter("landing_pulse", 0.0)

	_landing_confirmation_tween = create_tween()
	_landing_confirmation_tween.set_parallel(true)

	# Platform body: keep the existing subtle physical pulse.
	_landing_confirmation_tween.tween_method(
		func(value: float) -> void:
			_visual.set_instance_shader_parameter(
				"landing_pulse",
				value
			)
			_top_face.set_instance_shader_parameter("landing_pulse", value),
		0.0,
		strength,
		0.12
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# NeonEdge: rapid white completion flash.
	_landing_confirmation_tween.tween_method(
		func(value: float) -> void:
			_neon_edge.set_instance_shader_parameter(
				"landing_confirm",
				value
			)
			_sync_neon_bloom_feedback(1.0, 1.0, value),
		0.0,
		strength,
		0.045
	).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)

	_landing_confirmation_tween.set_parallel(false)

	# Smoothly settle back into the activated HDR cyan rather than snapping.
	_landing_confirmation_tween.tween_method(
		func(value: float) -> void:
			_neon_edge.set_instance_shader_parameter(
				"landing_confirm",
				value
			)
			_sync_neon_bloom_feedback(1.0, 1.0, value),
		strength,
		0.0,
		0.28
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_landing_confirmation_tween.tween_method(
		func(value: float) -> void:
			_visual.set_instance_shader_parameter(
				"landing_pulse",
				value
			)
			_top_face.set_instance_shader_parameter("landing_pulse", value),
		strength,
		0.0,
		0.30
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_landing_confirmation_tween.tween_callback(
		func() -> void:
			_neon_edge.set_instance_shader_parameter(
				"landing_confirm",
				0.0
			)
			_sync_neon_bloom_feedback(1.0, 1.0, 0.0)
			_visual.set_instance_shader_parameter(
				"landing_pulse",
				0.0
			)
			_top_face.set_instance_shader_parameter("landing_pulse", 0.0)
			_landing_confirmation_tween = null
	)

func set_landing_approach_feedback(
	time_to_land: float,
	predicted_x: float,
	edge_factor: float,
	delta: float
) -> void:
	var visible_world_width: float = get_viewport_rect().size.x
	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera != null:
		visible_world_width /= maxf(camera.zoom.x, 0.001)

	_landing_approach.update_forward(
		delta,
		time_to_land,
		width * width_scale,
		predicted_x,
		edge_factor,
		global_position.x,
		visible_world_width
	)
	_neon_edge.set_instance_shader_parameter(
		"approach_charge",
		_landing_approach.charge()
	)
	_neon_edge.set_instance_shader_parameter(
		"approach_target_x",
		_landing_approach.target_x
	)
	_sync_neon_bloom_feedback(_landing_approach.charge(), 0.0, 0.0)
	_update_resonance_approach_feedback()

func retract_landing_approach_feedback(delta: float) -> void:
	_landing_approach.update_retract(
		delta,
		width * width_scale
	)
	_neon_edge.set_instance_shader_parameter(
		"approach_charge",
		_landing_approach.charge()
	)
	_neon_edge.set_instance_shader_parameter(
		"approach_target_x",
		_landing_approach.target_x
	)
	_sync_neon_bloom_feedback(_landing_approach.charge(), 0.0, 0.0)
	_update_resonance_approach_feedback()

func complete_landing_approach_feedback() -> void:
	_landing_approach.complete()
	_neon_edge.set_instance_shader_parameter(
		"approach_charge",
		1.0
	)
	_neon_edge.set_instance_shader_parameter(
		"approach_target_x",
		_landing_approach.target_x
	)
	_neon_edge.set_instance_shader_parameter(
		"activated",
		1.0
	)
	_sync_neon_bloom_feedback(1.0, 1.0, 0.0)
	_update_resonance_approach_feedback()

func _update_resonance_approach_feedback() -> void:
	if _resonance_field == null or not is_instance_valid(_resonance_field):
		return
	_resonance_field.call(
		"set_approach_feedback",
		_landing_approach.charge(),
		_landing_approach.target_x
	)

func is_landing_approach_feedback_empty() -> bool:
	return _landing_approach.progress <= 0.0001

func get_landing_approach_progress() -> float:
	return _landing_approach.progress

func get_landing_approach_target_x() -> float:
	return _landing_approach.target_x

func reset_landing_feedback_visual() -> void:
	_landing_approach.reset()
	_last_landing_world_x = global_position.x
	if _resonance_field != null and is_instance_valid(_resonance_field):
		_resonance_field.call("reset_feedback")
	_neon_edge.set_instance_shader_parameter("idle_sheen_progress", -1.0)
	_neon_edge.set_instance_shader_parameter("approach_charge", 0.0)
	_neon_edge.set_instance_shader_parameter("approach_target_x", 0.5)
	_neon_edge.set_instance_shader_parameter("activated", 0.0)
	_neon_edge.set_instance_shader_parameter("landing_confirm", 0.0)
	_sync_neon_bloom_feedback(0.0, 0.0, 0.0)

func _start_breaking() -> void:
	if _is_breaking or _broken:
		return

	_is_breaking = true

	var tween := create_tween()

	tween.tween_property(
		self,
		"modulate",
		breakable_flicker_color,
		breakable_warning_duration
	)

	tween.parallel().tween_method(
		_apply_wobble,
		0.0,
		1.0,
		breakable_warning_duration
	)

	tween.tween_callback(_break)

func _apply_wobble(t: float) -> void:
	position.x = _base_position.x + sin(t * TAU * 6.0) * breakable_wobble_amplitude * (1.0 - t)

func _break() -> void:
	_is_breaking = false
	_broken = true
	position.x = _base_position.x
	_collision_shape.disabled = true
	visible = false
