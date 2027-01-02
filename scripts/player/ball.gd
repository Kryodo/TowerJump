extends CharacterBody2D
## Ball-Movement-Prototyp für TowerJump.
## - Fällt durch Gravitation
## - Springt automatisch beim Aufkommen auf einer Plattform (kein Jump-Button)
## - Horizontale Steuerung über Touch-Zonen (linke/rechte Bildschirmhälfte)
## - Screen-Wrap an den seitlichen Bildschirmrändern

@export var radius: float = 36.0            ## Radius für Kreis-Placeholder UND Kollisionsform (einzige Quelle)
@export var gravity: float = 1800.0         ## Fallbeschleunigung (px/s^2)
@export var jump_velocity: float = -1200.0  ## Vertikale Sprunggeschwindigkeit (negativ = nach oben)
@export_category("Horizontal Movement")
@export var max_horizontal_speed: float = 600.0
@export var horizontal_acceleration: float = 2200.0
@export var horizontal_deceleration: float = 1700.0

@export_category("Hazard Response")
@export_range(0.0, 0.6, 0.01) var hazard_hit_cooldown_seconds: float = 0.18
@export_range(1.0, 2.0, 0.05) var hazard_horizontal_speed_cap_multiplier: float = 1.65

@export_category("State Activation Jump Boost")
@export_range(1.0, 1.20, 0.01) var combo_activation_jump_multiplier: float = 1.04
@export_range(1.0, 1.20, 0.01) var streak_activation_jump_multiplier: float = 1.06
@export_range(0.0, 60.0, 1.0) var combo_activation_jump_boost_cooldown_seconds: float = 15.0
@export var landing_score_controller_path: NodePath = NodePath("../LandingScoreController")

## Aktuelle Steuerrichtung, binär: -1 = voll links, 0 = keine, 1 = voll rechts
var input_direction: float = 0.0

## Downward speed captured immediately before move_and_slide resolves contact.
var landing_impact_velocity_y: float = 0.0

## Aktive Touches während des Haltens: Touch-Index -> Seite (-1 links, 1 rechts).
## Wird in _input() über ScreenTouch/ScreenDrag gepflegt, damit Mehrfach-Touch
## (z.B. beide Bildschirmhälften gleichzeitig) korrekt erkannt wird.
var _touch_sides: Dictionary = {}

var _combo_was_active: bool = false
var _streak_was_active: bool = false
var _pending_activation_jump_multiplier: float = 1.0
var _pending_activation_boost_kind: int = 0
var _combo_jump_boost_cooldown_remaining: float = 0.0
var _respawn_in_progress: bool = false
var _hazard_hit_cooldown_remaining: float = 0.0

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _ball_visual: Sprite2D = $Visual
@onready var _rim_aura: Sprite2D = $RimAura
@onready var _respawn_materialization: Node = $RespawnMaterialization

var _ball_visual_rest_scale: Vector2 = Vector2.ONE
var _rim_aura_rest_scale: Vector2 = Vector2.ONE
var _motion_visual_scale: Vector2 = Vector2.ONE
var _bounce_deformation: Vector2 = Vector2.ONE
var _bounce_visual_tween: Tween = null

## Pflegt _touch_sides anhand von Touch-Press/-Release und -Drag-Events, damit
## auch ein über die Bildschirmmitte gezogener Finger die Seite aktualisiert.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_sides[event.index] = _touch_side(event.position.x)
		else:
			_touch_sides.erase(event.index)
	elif event is InputEventScreenDrag:
		if _touch_sides.has(event.index):
			_touch_sides[event.index] = _touch_side(event.position.x)

## Ordnet eine x-Koordinate der linken (-1) oder rechten (1) Bildschirmhälfte zu.
func _touch_side(x: float) -> int:
	return -1 if x < get_viewport_rect().size.x * 0.5 else 1

func _ready() -> void:
	# Kollisionsform zur Laufzeit aus `radius` generieren, damit es nur eine
	# Quelle für den Ball-Radius gibt (statt zusätzlich in der .tscn zu duplizieren).
	var shape := CircleShape2D.new()
	shape.radius = radius
	_collision_shape.shape = shape
	_ball_visual_rest_scale = _ball_visual.scale
	_rim_aura_rest_scale = _rim_aura.scale
	add_to_group("player_ball") # Ermöglicht Coin.gd die Erkennung des Balls per Duck-Typing-Gruppe

	var score_controller: Node = get_node_or_null(landing_score_controller_path)
	if score_controller != null and score_controller.has_signal("combo_state_changed"):
		var state_callback := Callable(self, "_on_combo_state_changed")
		if not score_controller.is_connected("combo_state_changed", state_callback):
			score_controller.connect("combo_state_changed", state_callback)
		if score_controller.has_method("get_combo_state"):
			var initial_state: Dictionary = score_controller.call("get_combo_state")
			_on_combo_state_changed(initial_state)


func _on_combo_state_changed(state: Dictionary) -> void:
	var combo_active: bool = bool(state.get("combo_active", false))
	var streak_active: bool = bool(state.get("streak_active", false))

	# State activation happens synchronously inside the platform's landing
	# callback, just before this frame assigns the bounce velocity. Queue one
	# boost for that bounce only; Streak replaces Combo rather than stacking.
	if streak_active and not _streak_was_active:
		# Streak is its own milestone reward and ignores the Combo boost cooldown.
		_pending_activation_jump_multiplier = streak_activation_jump_multiplier
		_pending_activation_boost_kind = 2
	elif combo_active and not _combo_was_active:
		# This cooldown is deliberately scoped to the placeholder Combo boost;
		# Combo state, scoring and the future FLOW system continue normally.
		if _combo_jump_boost_cooldown_remaining <= 0.0:
			_pending_activation_jump_multiplier = combo_activation_jump_multiplier
			_pending_activation_boost_kind = 1
			_combo_jump_boost_cooldown_remaining = maxf(
				combo_activation_jump_boost_cooldown_seconds,
				0.0
			)

	_combo_was_active = combo_active
	_streak_was_active = streak_active


func _consume_activation_jump_boost() -> float:
	var multiplier: float = _pending_activation_jump_multiplier
	var boost_kind: int = _pending_activation_boost_kind
	_pending_activation_jump_multiplier = 1.0
	_pending_activation_boost_kind = 0

	if boost_kind > 0:
		var trail_visual: Node = get_node_or_null("TrailVisual")
		if trail_visual != null and trail_visual.has_method("play_activation_jump_boost"):
			trail_visual.call("play_activation_jump_boost", boost_kind == 2)

	return multiplier


## Prototype entry point. Lives/checkpoints can later decide when this is called.
func respawn_at(world_position: Vector2, launch_multiplier: float = 0.82) -> void:
	_respawn_in_progress = true
	_hazard_hit_cooldown_remaining = 0.0
	_touch_sides.clear()
	input_direction = 0.0
	velocity = Vector2.ZERO
	global_position = world_position

	if _bounce_visual_tween != null and _bounce_visual_tween.is_valid():
		_bounce_visual_tween.kill()
	_motion_visual_scale = Vector2.ONE
	_bounce_deformation = Vector2.ONE
	_ball_visual.scale = _ball_visual_rest_scale
	_rim_aura.scale = _rim_aura_rest_scale
	_ball_visual.rotation = 0.0
	_rim_aura.rotation = 0.0

	await _respawn_materialization.call("play")

	_respawn_in_progress = false
	velocity = Vector2(0.0, jump_velocity * clampf(launch_multiplier, 0.5, 1.0))
	_play_bounce_squash()


## Controlled entry point for non-lethal environmental hazards.
## Hazards supply an impulse; the ball retains ownership of movement and clamping.
func apply_hazard_impulse(impulse: Vector2) -> bool:
	if _respawn_in_progress or _hazard_hit_cooldown_remaining > 0.0:
		return false

	_hazard_hit_cooldown_remaining = maxf(hazard_hit_cooldown_seconds, 0.0)
	velocity += impulse

	var horizontal_limit: float = maxf(
		max_horizontal_speed * maxf(hazard_horizontal_speed_cap_multiplier, 1.0),
		max_horizontal_speed
	)
	var vertical_limit: float = maxf(absf(jump_velocity) * 1.5, absf(impulse.y))
	velocity.x = clampf(velocity.x, -horizontal_limit, horizontal_limit)
	velocity.y = clampf(velocity.y, -vertical_limit, maxf(gravity, 1.0) * 1.25)
	return true


func _physics_process(delta: float) -> void:
	if _respawn_in_progress:
		velocity = Vector2.ZERO
		return

	_combo_jump_boost_cooldown_remaining = maxf(
		_combo_jump_boost_cooldown_remaining - delta,
		0.0
	)
	_hazard_hit_cooldown_remaining = maxf(
		_hazard_hit_cooldown_remaining - delta,
		0.0
	)
	input_direction = _read_input_direction()

	# --- Gravitation ---
	velocity.y += gravity * delta

	# --- Horizontal movement with momentum ---

	if abs(input_direction) > 0.01:
		var target_speed := input_direction * max_horizontal_speed

		# Accelerate toward the desired direction.
		velocity.x = move_toward(
			velocity.x,
			target_speed,
			horizontal_acceleration * delta
		)
	else:
		# No input: gradually lose horizontal momentum.
		velocity.x = move_toward(
			velocity.x,
			0.0,
			horizontal_deceleration * delta
		)

	landing_impact_velocity_y = velocity.y
	move_and_slide()

	# --- Auto-Bounce: beim Aufkommen automatisch abspringen ---
	if is_on_floor():
		velocity.y = jump_velocity * _landed_jump_multiplier()
		_play_bounce_squash()

	_screen_wrap()
	_update_motion_deformation(delta)


func _update_motion_deformation(delta: float) -> void:
	# The orb stretches subtly with vertical momentum. The deformation is
	# purely visual: CharacterBody2D and its circle collision never scale.
	var speed_reference: float = maxf(absf(jump_velocity), 1.0)
	var vertical_ratio: float = clampf(velocity.y / speed_reference, -1.0, 1.0)
	var vertical_stretch: float
	if vertical_ratio < 0.0:
		vertical_stretch = -vertical_ratio * 0.080
	else:
		vertical_stretch = vertical_ratio * 0.055
	var target_scale := Vector2(
		1.0 - vertical_stretch * 0.34,
		1.0 + vertical_stretch
	)
	var response: float = 1.0 - exp(-16.0 * delta)
	_motion_visual_scale = _motion_visual_scale.lerp(target_scale, response)

	_ball_visual.scale = (
		_ball_visual_rest_scale * _motion_visual_scale * _bounce_deformation
	)
	var aura_motion := Vector2(
		lerpf(1.0, _motion_visual_scale.x, 0.62),
		lerpf(1.0, _motion_visual_scale.y, 0.62)
	)
	var aura_bounce := Vector2(
		lerpf(1.0, _bounce_deformation.x, 0.58),
		lerpf(1.0, _bounce_deformation.y, 0.58)
	)
	_rim_aura.scale = _rim_aura_rest_scale * aura_motion * aura_bounce
	var horizontal_lean: float = clampf(velocity.x / maxf(max_horizontal_speed, 1.0), -1.0, 1.0) * 0.085
	_ball_visual.rotation = lerp_angle(_ball_visual.rotation, horizontal_lean, response)
	_rim_aura.rotation = lerp_angle(_rim_aura.rotation, horizontal_lean * 0.68, response)


func _play_bounce_squash() -> void:
	if _bounce_visual_tween != null and _bounce_visual_tween.is_valid():
		_bounce_visual_tween.kill()

	# A restrained impact compression rebounds into a small launch stretch,
	# then settles. This impulse layers on top of velocity deformation.
	_bounce_deformation = Vector2.ONE
	_bounce_visual_tween = create_tween()
	_bounce_visual_tween.tween_property(
		self,
		"_bounce_deformation",
		Vector2(1.10, 0.88),
		0.055
	).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_bounce_visual_tween.tween_property(
		self,
		"_bounce_deformation",
		Vector2(0.94, 1.08),
		0.13
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_bounce_visual_tween.tween_property(
		self,
		"_bounce_deformation",
		Vector2.ONE,
		0.22
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


## Ermittelt beim Aufkommen die Plattform unter dem Ball und liefert deren
## Sprunggeschwindigkeits-Multiplikator (>1 nur bei Spring-Plattformen, siehe
## platform.gd). Duck-Typing über has_method(), damit ball.gd nichts über
## Plattform-Varianten wissen muss - Seiteneffekte wie das Wegbrechen einer
## brüchigen Plattform passieren dabei innerhalb von Platform.on_ball_landed().
func _landed_jump_multiplier() -> float:
	var platform_multiplier: float = 1.0
	for i in get_slide_collision_count():
		var collider: Object = get_slide_collision(i).get_collider()

		if collider is Node and collider.has_method("on_ball_landed"):
			platform_multiplier = float(collider.call("on_ball_landed", global_position.x))
			break

	# Apply the milestone boost after platform-specific force (for example,
	# spring platforms), then consume it so no later jump inherits the bonus.
	return platform_multiplier * _consume_activation_jump_boost()

## Lässt den Ball auf der Gegenseite wieder auftauchen, wenn er den Bildschirm seitlich verlässt.
func _screen_wrap() -> void:
	var viewport_width: float = get_viewport_rect().size.x
	var left_bound: float = 0.0
	var right_bound: float = viewport_width

	var camera: Camera2D = get_viewport().get_camera_2d()
	if camera != null:
		var visible_half_width: float = viewport_width / maxf(camera.zoom.x, 0.001) * 0.5
		var camera_center_x: float = camera.get_screen_center_position().x
		left_bound = camera_center_x - visible_half_width
		right_bound = camera_center_x + visible_half_width

	if global_position.x < left_bound - radius:
		global_position.x = right_bound + radius
	elif global_position.x > right_bound + radius:
		global_position.x = left_bound - radius

## Liefert die Steuerrichtung (-1, 0 oder 1). Am PC gibt es keinen Touchscreen,
## daher wird dort ersatzweise über die Pfeiltasten (ui_left/ui_right) gesteuert.
func _read_input_direction() -> float:
	if should_use_touch_controls():
		return _read_touch_direction()
	return _read_keyboard_direction()

## Wertet _touch_sides aus: Touches auf nur einer Seite ergeben volle Auslenkung
## dorthin. Sind beide Seiten gleichzeitig berührt, heben sie sich zu 0 auf -
## dieselbe Kollisionsregel wie bei gleichzeitig gedrückten Pfeiltasten unten.
func _read_touch_direction() -> float:
	var has_left := false
	var has_right := false
	for side in _touch_sides.values():
		if side < 0:
			has_left = true
		else:
			has_right = true
	if has_left == has_right:
		return 0.0
	return -1.0 if has_left else 1.0

## Liefert bei gedrückter Pfeiltaste sofort volle Auslenkung. Bei gleichzeitig
## gedrückten ui_left/ui_right heben sich beide Richtungen zu 0 auf.
func _read_keyboard_direction() -> float:
	var dir: float = 0.0
	if Input.is_action_pressed("ui_left"):
		dir -= 1.0
	if Input.is_action_pressed("ui_right"):
		dir += 1.0
	return dir

## Entscheidet, ob die Touch-Zonen genutzt werden sollen (echtes mobiles Gerät)
## oder die Tastatur-Ersatzsteuerung (Editor/Desktop).
## OS.has_feature("editor") ist bei einem per F5 aus dem Editor gestarteten
## Spiel ebenfalls wahr, daher zusätzlich über OS.has_feature("mobile")
## gegenprüfen, damit ein Export mit fälschlich aktivem "editor"-Feature
## trotzdem korrekt die Touch-Steuerung nutzt.
static func should_use_touch_controls() -> bool:
	if OS.has_feature("editor"):
		return false
	return OS.has_feature("mobile")
