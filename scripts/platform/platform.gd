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

enum HazardAnchor {
	DECK_CENTER,
	DECK_LEFT,
	DECK_RIGHT,
	FRONT_EDGE,
	UNDERSIDE,
	LEFT_SIDE,
	RIGHT_SIDE,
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
const PLATFORM_BODY_COLOR := Color("#0B111B")

const BODY_VISUAL_EXTRA_DEPTH := 2.5
const DEPTH_LIP_COLOR := Color("#211137")
const FRONT_FASCIA_COLOR := Color("#583269")
const DECK_RIM_COLOR := Color("#B58BEA")
const DECK_SURFACE_COLOR := Color("#8B69CF")
const ENERGY_WELL_COLOR := Color("#28173E")
const TOP_DECK_HEIGHT := 7.0
const TOP_DECK_RIM_INSET := 2.0
const TOP_DECK_INSET := 4.5
const ENERGY_WELL_INSET := 13.0
const EDGE_HEIGHT := 3.2
const EDGE_INSET := 14.0
const CORNER_SEGMENTS := 5

# NORMAL platforms receive a restrained visual-only circular drift. Collision
# and the StaticBody2D transform remain fixed, so this is not a MOVING platform.
const NORMAL_DRIFT_RADIUS := 2.5
const NORMAL_DRIFT_SPEED_MIN := 1.57
const NORMAL_DRIFT_SPEED_MAX := 1.88

# A small visual-only give on normal-platform contact. The StaticBody2D and
# CollisionShape2D remain fixed; only the VisualMotion layer responds.
const NORMAL_LANDING_IMPACT_OFFSET := 5.0
const NORMAL_LANDING_IMPACT_SCALE := 0.94
const NORMAL_LANDING_REBOUND_OFFSET := -0.65
const NORMAL_LANDING_REBOUND_SCALE := 1.008
const NORMAL_LANDING_IMPACT_DOWN_DURATION := 0.075
const NORMAL_LANDING_IMPACT_RELEASE_DURATION := 0.15
const NORMAL_LANDING_IMPACT_SETTLE_DURATION := 0.13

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
var _drift_time: float = 0.0
var _drift_phase: float = 0.0
var _drift_speed: float = 1.7
var _impact_offset_y: float = 0.0
var _impact_response_tween: Tween = null

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _hover_glow: Polygon2D = $HoverGlow
@onready var _hover_shadow: Polygon2D = $HoverShadow
@onready var _visual_motion: Node2D = $VisualMotion
@onready var _depth_lip: Polygon2D = $VisualMotion/DepthLip
@onready var _visual: Polygon2D = $VisualMotion/Visual
@onready var _front_fascia: Polygon2D = $VisualMotion/FrontFascia
@onready var _top_deck_rim: Polygon2D = $VisualMotion/TopDeckRim
@onready var _top_deck: Polygon2D = $VisualMotion/TopDeck
@onready var _energy_well: Polygon2D = $VisualMotion/EnergyWell
@onready var _neon_edge: Polygon2D = $VisualMotion/NeonEdge
@onready var _hazard_mount: Node2D = $VisualMotion/HazardMount

func _ready() -> void:
	add_to_group("platforms")
	_collision_shape.one_way_collision = true
	_randomize_idle_drift_motion()

	_create_resonance_field()
	_apply_geometry()
	_schedule_idle_sheen()


func _randomize_idle_drift_motion() -> void:
	if _impact_response_tween != null and _impact_response_tween.is_valid():
		_impact_response_tween.kill()
	_impact_response_tween = null
	_impact_offset_y = 0.0
	_visual_motion.scale = Vector2.ONE

	_drift_phase = randf_range(0.0, TAU)
	_drift_speed = randf_range(
		NORMAL_DRIFT_SPEED_MIN,
		NORMAL_DRIFT_SPEED_MAX
	)
	_drift_time = 0.0
	_visual_motion.position = Vector2.ZERO
	_visual_motion.rotation = 0.0


func _update_idle_drift(delta: float) -> void:
	if platform_type != PlatformType.NORMAL or _broken or _is_breaking:
		_visual_motion.position = Vector2(0.0, _impact_offset_y)
		_visual_motion.rotation = 0.0
		return

	_drift_time += delta
	var phase: float = _drift_time * _drift_speed + _drift_phase
	var idle_drift := Vector2(cos(phase), sin(phase)) * NORMAL_DRIFT_RADIUS
	# Keep the landing response additive so it never fights the existing drift.
	_visual_motion.position = idle_drift + Vector2(0.0, _impact_offset_y)
	_visual_motion.rotation = 0.0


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
	var visual_bottom: float = hh + BODY_VISUAL_EXTRA_DEPTH

	# Keep the landing silhouette wide and readable, but pull the lower shell
	# closer to the deck so the platform feels like a sleek arcade pad.
	_set_soft_shadow_geometry(
		_hover_glow,
		hw * 1.08,
		7.5,
		visual_bottom + 4.5
	)
	_set_soft_shadow_geometry(
		_hover_shadow,
		hw * 0.94,
		4.5,
		visual_bottom + 3.0
	)

	_depth_lip.position = Vector2(0.0, 1.0)
	_set_chamfered_pad_geometry(
		_depth_lip,
		-hw - 0.5,
		-hh + 1.0,
		hw + 0.5,
		visual_bottom + 0.8,
		14.0,
		21.0,
		3.0
	)
	_depth_lip.color = DEPTH_LIP_COLOR

	_set_chamfered_pad_geometry(
		_visual,
		-hw,
		-hh,
		hw,
		visual_bottom,
		12.0,
		19.0,
		3.5
	)
	_visual.set_instance_shader_parameter(
		"platform_width",
		width * width_scale
	)
	_visual.set_instance_shader_parameter(
		"platform_height",
		height + BODY_VISUAL_EXTRA_DEPTH
	)
	_visual.color = PLATFORM_BODY_COLOR

	# The front face tapers toward the underside. Angled shoulders and lower
	# corner cuts replace the heavy rectangular block profile.
	var fascia_top: float = -hh + 8.0
	var fascia_bottom: float = visual_bottom - 0.8
	var fascia_top_inset: float = minf(5.0, hw * 0.10)
	var fascia_side_inset: float = minf(9.0, hw * 0.16)
	var fascia_bottom_inset: float = minf(22.0, hw * 0.28)
	var fascia_bevel_y: float = minf(2.4, (fascia_bottom - fascia_top) * 0.16)
	_front_fascia.polygon = PackedVector2Array([
		Vector2(-hw + fascia_top_inset, fascia_top),
		Vector2(hw - fascia_top_inset, fascia_top),
		Vector2(hw - fascia_side_inset, fascia_top + fascia_bevel_y),
		Vector2(hw - fascia_bottom_inset, fascia_bottom - fascia_bevel_y),
		Vector2(hw - fascia_bottom_inset - 3.0, fascia_bottom),
		Vector2(-hw + fascia_bottom_inset + 3.0, fascia_bottom),
		Vector2(-hw + fascia_bottom_inset, fascia_bottom - fascia_bevel_y),
		Vector2(-hw + fascia_side_inset, fascia_top + fascia_bevel_y)
	])
	_front_fascia.color = FRONT_FASCIA_COLOR

	# Shallow crown with clipped diagonal ends. Its central landing span stays
	# broad; only the outer shoulders are angled.
	var rim_inset: float = minf(TOP_DECK_RIM_INSET, hw * 0.20)
	var deck_inset: float = minf(TOP_DECK_INSET, hw * 0.24)
	var deck_top: float = -hh - 1.5
	var deck_bottom: float = deck_top + TOP_DECK_HEIGHT

	_set_chamfered_pad_geometry(
		_top_deck_rim,
		-hw + rim_inset,
		deck_top,
		hw - rim_inset,
		deck_bottom,
		9.0,
		12.0,
		2.2
	)
	_top_deck_rim.color = DECK_RIM_COLOR

	_set_chamfered_pad_geometry(
		_top_deck,
		-hw + deck_inset,
		deck_top + 0.8,
		hw - deck_inset,
		deck_bottom - 0.8,
		7.0,
		10.0,
		1.8
	)
	_top_deck.color = DECK_SURFACE_COLOR

	# Preserve the live charging seam and its bilateral charge animation.
	# The narrow inset follows the same diagonal end treatment as the crown.
	var well_inset: float = minf(ENERGY_WELL_INSET, hw * 0.40)
	var well_top: float = deck_bottom - 4.5
	var well_bottom: float = deck_bottom - 0.8
	var well_corner_cut: float = minf(6.0, hw * 0.08)
	_set_chamfered_pad_geometry(
		_energy_well,
		-hw + well_inset,
		well_top,
		hw - well_inset,
		well_bottom,
		well_corner_cut,
		well_corner_cut,
		1.15
	)
	_energy_well.color = ENERGY_WELL_COLOR

	var edge_inset: float = minf(EDGE_INSET, hw * 0.43)
	var edge_top: float = well_top + maxf(
		(well_bottom - well_top - EDGE_HEIGHT) * 0.5,
		0.0
	)
	var edge_corner_cut: float = minf(5.0, hw * 0.06)
	_set_chamfered_pad_geometry(
		_neon_edge,
		-hw + edge_inset,
		edge_top,
		hw - edge_inset,
		edge_top + EDGE_HEIGHT,
		edge_corner_cut,
		edge_corner_cut,
		0.95
	)
	_neon_edge.color = NEON_COLOR
	_neon_edge.set_instance_shader_parameter(
		"platform_width",
		width * width_scale
	)
	_neon_edge.set_instance_shader_parameter("platform_height", height)
	_neon_edge.set_instance_shader_parameter("edge_height", EDGE_HEIGHT)
	_neon_edge.set_instance_shader_parameter("edge_top", edge_top)
	_neon_edge.set_instance_shader_parameter("idle_sheen_progress", -1.0)

	if _resonance_field != null and is_instance_valid(_resonance_field):
		_resonance_field.call(
			"configure",
			int(platform_type),
			width * width_scale,
			height
		)

	if _hazard_mount != null and is_instance_valid(_hazard_mount):
		_hazard_mount.call("configure_platform", self, width * width_scale, height)


func _set_chamfered_pad_geometry(
	node: Polygon2D,
	left: float,
	top: float,
	right: float,
	bottom: float,
	top_cut_x: float,
	bottom_cut_x: float,
	vertical_bevel: float
) -> void:
	var safe_width: float = maxf(right - left, 1.0)
	var safe_height: float = maxf(bottom - top, 1.0)
	var horizontal_limit: float = safe_width * 0.32
	var top_cut: float = clampf(top_cut_x, 0.0, horizontal_limit)
	var bottom_cut: float = clampf(bottom_cut_x, 0.0, horizontal_limit)
	var bevel_y: float = clampf(vertical_bevel, 0.0, safe_height * 0.42)

	node.polygon = PackedVector2Array([
		Vector2(left + top_cut, top),
		Vector2(right - top_cut, top),
		Vector2(right, top + bevel_y),
		Vector2(right, bottom - bevel_y),
		Vector2(right - bottom_cut, bottom),
		Vector2(left + bottom_cut, bottom),
		Vector2(left, bottom - bevel_y),
		Vector2(left, top + bevel_y)
	])

	var polygon_uv := PackedVector2Array()
	for point in node.polygon:
		polygon_uv.append(Vector2(
			inverse_lerp(left, right, point.x),
			inverse_lerp(top, bottom, point.y)
		))
	node.uv = polygon_uv

func _set_rounded_rect_geometry(
	node: Polygon2D,
	left: float,
	top: float,
	right: float,
	bottom: float,
	radius: float
) -> void:
	node.polygon = _rounded_rect_polygon(left, top, right, bottom, radius)
	var polygon_uv := PackedVector2Array()
	for point in node.polygon:
		polygon_uv.append(Vector2(
			inverse_lerp(left, right, point.x),
			inverse_lerp(top, bottom, point.y)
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


func _rounded_rect_polygon(
	left: float,
	top: float,
	right: float,
	bottom: float,
	radius: float
) -> PackedVector2Array:
	var points := PackedVector2Array()
	var safe_radius: float = clampf(
		radius,
		0.0,
		minf((right - left) * 0.5, (bottom - top) * 0.5)
	)
	var centers: Array[Vector2] = [
		Vector2(right - safe_radius, top + safe_radius),
		Vector2(right - safe_radius, bottom - safe_radius),
		Vector2(left + safe_radius, bottom - safe_radius),
		Vector2(left + safe_radius, top + safe_radius)
	]
	var start_angles: Array[float] = [
		-PI * 0.5,
		0.0,
		PI * 0.5,
		PI
	]
	var end_angles: Array[float] = [
		0.0,
		PI * 0.5,
		PI,
		PI * 1.5
	]

	for corner_index in range(centers.size()):
		var center: Vector2 = centers[corner_index]
		for segment_index in range(CORNER_SEGMENTS + 1):
			var progress: float = float(segment_index) / float(CORNER_SEGMENTS)
			var angle: float = lerpf(
				start_angles[corner_index],
				end_angles[corner_index],
				progress
			)
			points.append(
				center + Vector2(cos(angle), sin(angle)) * safe_radius
			)

	return points

func _process(delta: float) -> void:
	_update_idle_drift(delta)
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

func mount_hazard(
	scene: PackedScene,
	anchor: HazardAnchor = HazardAnchor.DECK_CENTER,
	local_offset: Vector2 = Vector2.ZERO
) -> Node2D:
	if _hazard_mount == null or not is_instance_valid(_hazard_mount):
		return null
	return _hazard_mount.call("mount_hazard", scene, anchor, local_offset) as Node2D


func clear_mounted_hazards() -> void:
	if _hazard_mount != null and is_instance_valid(_hazard_mount):
		_hazard_mount.call("clear_mounted_hazards")


func spawn_as(
	type: PlatformType,
	new_position: Vector2,
	new_width_scale: float = 1.0
) -> void:
	clear_mounted_hazards()
	spawn_generation += 1
	platform_type = type
	width_scale = new_width_scale

	global_position = new_position
	_base_position = new_position
	_move_phase = randf_range(0.0, TAU)
	_randomize_idle_drift_motion()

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

	if platform_type == PlatformType.BREAKABLE:
		_start_breaking()
		return 1.0

	if platform_type == PlatformType.SPRING:
		return spring_multiplier

	return 1.0

func _set_impact_offset_y(value: float) -> void:
	_impact_offset_y = value


func _play_normal_landing_impact() -> void:
	# Keep the first pass exclusive to the accepted normal-platform baseline.
	if platform_type != PlatformType.NORMAL or _broken or _is_breaking:
		return

	if _impact_response_tween != null and _impact_response_tween.is_valid():
		_impact_response_tween.kill()

	_impact_response_tween = create_tween()
	_impact_response_tween.set_parallel(true)

	# Give downward, with a restrained vertical squash.
	_impact_response_tween.tween_method(
		Callable(self, "_set_impact_offset_y"),
		_impact_offset_y,
		NORMAL_LANDING_IMPACT_OFFSET,
		NORMAL_LANDING_IMPACT_DOWN_DURATION
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_impact_response_tween.tween_property(
		_visual_motion,
		"scale",
		Vector2(1.0, NORMAL_LANDING_IMPACT_SCALE),
		NORMAL_LANDING_IMPACT_DOWN_DURATION
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Release through a very small upward overshoot, then settle to neutral.
	_impact_response_tween.set_parallel(false)
	_impact_response_tween.tween_method(
		Callable(self, "_set_impact_offset_y"),
		NORMAL_LANDING_IMPACT_OFFSET,
		NORMAL_LANDING_REBOUND_OFFSET,
		NORMAL_LANDING_IMPACT_RELEASE_DURATION
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_impact_response_tween.parallel().tween_property(
		_visual_motion,
		"scale",
		Vector2(1.0, NORMAL_LANDING_REBOUND_SCALE),
		NORMAL_LANDING_IMPACT_RELEASE_DURATION
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_impact_response_tween.tween_method(
		Callable(self, "_set_impact_offset_y"),
		NORMAL_LANDING_REBOUND_OFFSET,
		0.0,
		NORMAL_LANDING_IMPACT_SETTLE_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_impact_response_tween.parallel().tween_property(
		_visual_motion,
		"scale",
		Vector2.ONE,
		NORMAL_LANDING_IMPACT_SETTLE_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	_impact_response_tween.tween_callback(
		func() -> void:
			_impact_offset_y = 0.0
			_visual_motion.scale = Vector2.ONE
			_impact_response_tween = null
	)


func play_landing_confirmation(strength: float = 1.0) -> void:
	if _landing_confirmation_tween != null and _landing_confirmation_tween.is_valid():
		_landing_confirmation_tween.kill()

	_play_normal_landing_impact()

	if _resonance_field != null and is_instance_valid(_resonance_field):
		_resonance_field.call(
			"play_landing_wave",
			_last_landing_world_x,
			strength
		)

	_neon_edge.set_instance_shader_parameter("activated", 1.0)
	_neon_edge.set_instance_shader_parameter("landing_confirm", 0.0)
	_visual.set_instance_shader_parameter(
		"landing_pulse",
		0.0
	)

	_landing_confirmation_tween = create_tween()
	_landing_confirmation_tween.set_parallel(true)

	# Platform body: keep the existing subtle physical pulse.
	_landing_confirmation_tween.tween_method(
		func(value: float) -> void:
			_visual.set_instance_shader_parameter(
				"landing_pulse",
				value
			),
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
			),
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
			),
		strength,
		0.0,
		0.28
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_landing_confirmation_tween.tween_method(
		func(value: float) -> void:
			_visual.set_instance_shader_parameter(
				"landing_pulse",
				value
			),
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
			_visual.set_instance_shader_parameter(
				"landing_pulse",
				0.0
			)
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

func _start_breaking() -> void:
	if _is_breaking or _broken:
		return

	_is_breaking = true
	if _hazard_mount != null and is_instance_valid(_hazard_mount):
		_hazard_mount.call("set_mounted_hazards_active", false)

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
