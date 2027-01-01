extends Node2D
## Production-feasibility lab for TowerJump foreground art direction.
## Uses the real gameplay ball, platform and coin scenes on the existing dark
## navy/mote environment. Only temporary visual overlays and test hazard shapes
## are created here; production gameplay assets and shaders are not modified.

const PlatformScript = preload("res://scripts/platform/platform.gd")

const VIEW_SIZE := Vector2(720.0, 1280.0)
const PLATFORM_BASE_WIDTH := 220.0
const PLATFORM_HEIGHT := 30.0
const STYLE_CLASSIC_CARTOON := 0
const STYLE_GRAPHIC_CEL := 1

@export var ball_scene: PackedScene
@export var platform_scene: PackedScene
@export var coin_scene: PackedScene
@export var ball_mask_texture: Texture2D
@export var environment_zone_profile: Resource
@export var environment_theme_profile: Resource

var _camera: Camera2D
var _ball: CharacterBody2D
var _ball_outline: Sprite2D
var _rim_aura: Sprite2D
var _coin: Area2D
var _style_label: Label
var _style_index: int = STYLE_CLASSIC_CARTOON
var _platform_outlines: Array[Line2D] = []
var _spike_bodies: Array[Polygon2D] = []
var _spike_facets: Array[Polygon2D] = []
var _spike_edges: Array[Line2D] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 7319
	_create_dark_background()
	_create_camera()
	_create_existing_dark_environment()
	_spawn_platform_layout()
	_spawn_ball()
	_spawn_coin()
	_spawn_spike_cluster(Vector2(230.0, 425.0))
	_create_hud()
	_apply_style(STYLE_CLASSIC_CARTOON)


func _process(delta: float) -> void:
	# Use the production ball movement, but keep the test camera's behaviour
	# deliberately simple and predictable.
	if is_instance_valid(_ball) and is_instance_valid(_camera):
		var follow_threshold: float = _camera.global_position.y - 180.0
		if _ball.global_position.y < follow_threshold:
			var target_y: float = _ball.global_position.y + 180.0
			_camera.global_position.y = lerpf(
				_camera.global_position.y,
				target_y,
				clampf(delta * 4.0, 0.0, 1.0)
			)


func _unhandled_key_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return

	match key_event.keycode:
		KEY_1:
			_apply_style(STYLE_CLASSIC_CARTOON)
		KEY_2:
			_apply_style(STYLE_GRAPHIC_CEL)
		KEY_R:
			get_tree().reload_current_scene()


func _create_dark_background() -> void:
	var background_layer := CanvasLayer.new()
	background_layer.name = "DarkNavyBackground"
	background_layer.layer = -10
	add_child(background_layer)

	var background := ColorRect.new()
	background.name = "ExistingDarkNavy"
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color(0.007843138, 0.023529412, 0.050980393, 1.0)
	background_layer.add_child(background)


func _create_camera() -> void:
	_camera = Camera2D.new()
	_camera.name = "DirectionLabCamera"
	_camera.position = Vector2(360.0, 640.0)
	_camera.position_smoothing_enabled = false
	add_child(_camera)
	_camera.make_current()


func _create_existing_dark_environment() -> void:
	# Reuse the production environment compositor and its existing navy theme.
	# This keeps the architecture deliberately dark and atmospheric; only the
	# foreground asset treatment changes between A and C.
	var compositor_script: Script = preload(
		"res://scripts/environment/environment_preview_compositor.gd"
	)
	var compositor := compositor_script.new() as Node2D
	compositor.name = "EnvironmentPreviewCompositor"
	compositor.set("zone_profile", environment_zone_profile)
	compositor.set("world_seed", 7319)
	compositor.set("world_origin_height_px", 0.0)
	compositor.set("camera_run_origin_y", 640.0)
	compositor.set("camera_path", NodePath("../DirectionLabCamera"))
	compositor.set("theme_override", environment_theme_profile)
	compositor.set("reuse_game_ambient_emitters", false)
	compositor.set("ambient_particles_enabled", true)
	compositor.z_index = -50
	add_child(compositor)


func _spawn_platform_layout() -> void:
	# This is a fixed, readable climb sequence: same composition for both
	# styles, using the existing production platform scene and spawn method.
	var layout: Array[Dictionary] = [
		{"position": Vector2(360.0, 1100.0), "width": 330.0},
		{"position": Vector2(180.0, 880.0), "width": 210.0},
		{"position": Vector2(525.0, 660.0), "width": 220.0},
		{"position": Vector2(230.0, 440.0), "width": 200.0},
		{"position": Vector2(500.0, 220.0), "width": 230.0},
	]

	for specification in layout:
		var platform := platform_scene.instantiate() as Node2D
		if platform == null:
			push_error("Direction Lab: platform_scene did not instantiate as Node2D.")
			return

		platform.set("width", PLATFORM_BASE_WIDTH)
		platform.set("height", PLATFORM_HEIGHT)
		add_child(platform)

		var desired_width: float = float(specification["width"])
		var platform_position: Vector2 = specification["position"]
		platform.call(
			"spawn_as",
			PlatformScript.PlatformType.NORMAL,
			platform_position,
			desired_width / PLATFORM_BASE_WIDTH
		)
		_add_platform_outline(platform)


func _add_platform_outline(platform: Node2D) -> void:
	var visual := platform.get_node_or_null("Visual") as Polygon2D
	var visual_motion := platform.get_node_or_null("VisualMotion") as Node2D
	if visual == null or visual_motion == null or visual.polygon.is_empty():
		return

	var outline_points := PackedVector2Array()
	for point in visual.polygon:
		outline_points.append(visual.transform * point)

	var outline := Line2D.new()
	outline.name = "DirectionLabIllustratedOutline"
	outline.points = outline_points
	outline.closed = true
	outline.width = 3.2
	outline.default_color = Color("#26143B")
	outline.antialiased = true
	outline.z_index = 4
	visual_motion.add_child(outline)
	_platform_outlines.append(outline)


func _spawn_ball() -> void:
	_ball = ball_scene.instantiate() as CharacterBody2D
	if _ball == null:
		push_error("Direction Lab: ball_scene did not instantiate as CharacterBody2D.")
		return

	_ball.name = "PlayerBall"
	_ball.position = Vector2(360.0, 1050.0)
	add_child(_ball)

	_rim_aura = _ball.get_node_or_null("RimAura") as Sprite2D
	var visual := _ball.get_node_or_null("Visual") as Sprite2D
	if visual != null and ball_mask_texture != null:
		_ball_outline = Sprite2D.new()
		_ball_outline.name = "DirectionLabBallOutline"
		_ball_outline.texture = ball_mask_texture
		_ball_outline.centered = true
		_ball_outline.scale = Vector2(1.085, 1.085)
		_ball_outline.modulate = Color("#24132F")
		_ball_outline.show_behind_parent = true
		_ball_outline.z_index = -1
		visual.add_child(_ball_outline)


func _spawn_coin() -> void:
	_coin = coin_scene.instantiate() as Area2D
	if _coin == null:
		push_error("Direction Lab: coin_scene did not instantiate as Area2D.")
		return

	_coin.name = "GoldCollectible"
	_coin.set("radius", 17.0)
	_coin.set("coin_color", Color("#FFC83E"))
	_coin.set("coin_outline_color", Color("#75401F"))
	_coin.set("coin_shine_color", Color("#FFF3B8"))
	add_child(_coin)
	_coin.call("spawn_as", Vector2(500.0, 540.0))
	# The coin is a visual sample in this lab; do not invoke the global economy.
	_coin.monitoring = false


func _spawn_spike_cluster(base_position: Vector2) -> void:
	# A deliberately simple geometric hazard prototype. This tests style language
	# only; it is not wired into gameplay damage or collision.
	var cluster := Node2D.new()
	cluster.name = "StylizedSpikeObstacle"
	cluster.position = base_position
	add_child(cluster)

	for index in range(3):
		var center_x: float = float(index - 1) * 32.0
		var points := PackedVector2Array([
			Vector2(center_x - 17.0, 0.0),
			Vector2(center_x, -34.0),
			Vector2(center_x + 17.0, 0.0),
		])

		var body := Polygon2D.new()
		body.name = "SpikeBody_%d" % index
		body.polygon = points
		body.color = Color("#986DBF")
		cluster.add_child(body)
		_spike_bodies.append(body)

		var facet := Polygon2D.new()
		facet.name = "SpikeHighlight_%d" % index
		facet.polygon = PackedVector2Array([
			Vector2(center_x - 15.0, -1.0),
			Vector2(center_x, -32.0),
			Vector2(center_x + 3.0, -1.0),
		])
		facet.color = Color("#D9B9F4")
		cluster.add_child(facet)
		_spike_facets.append(facet)

		var edge := Line2D.new()
		edge.name = "SpikeContour_%d" % index
		edge.points = points
		edge.closed = true
		edge.width = 3.2
		edge.default_color = Color("#241331")
		edge.antialiased = true
		cluster.add_child(edge)
		_spike_edges.append(edge)


func _create_hud() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "DirectionLabHUD"
	canvas.layer = 10
	add_child(canvas)

	var title := Label.new()
	title.name = "Title"
	title.position = Vector2(20.0, 18.0)
	title.size = Vector2(680.0, 38.0)
	title.text = "TOWERJUMP  /  FOREGROUND STYLE LAB"
	title.add_theme_font_size_override("font_size", 23)
	title.add_theme_color_override("font_color", Color("#F0E9FF"))
	title.add_theme_color_override("font_outline_color", Color("#080818"))
	title.add_theme_constant_override("outline_size", 4)
	canvas.add_child(title)

	_style_label = Label.new()
	_style_label.name = "StyleAndControls"
	_style_label.position = Vector2(20.0, 58.0)
	_style_label.size = Vector2(680.0, 50.0)
	_style_label.add_theme_font_size_override("font_size", 16)
	_style_label.add_theme_color_override("font_color", Color("#C7D7F1"))
	_style_label.add_theme_color_override("font_outline_color", Color("#080818"))
	_style_label.add_theme_constant_override("outline_size", 3)
	canvas.add_child(_style_label)


func _apply_style(style_index: int) -> void:
	_style_index = clampi(style_index, STYLE_CLASSIC_CARTOON, STYLE_GRAPHIC_CEL)
	var classic_cartoon: bool = _style_index == STYLE_CLASSIC_CARTOON

	# Ball treatment: A uses a heavier ink contour and quieter halo. C keeps a
	# thinner cool outline and lets the existing neon rim remain visible.
	if is_instance_valid(_ball_outline):
		_ball_outline.visible = true
		_ball_outline.scale = Vector2.ONE * (1.085 if classic_cartoon else 1.045)
		_ball_outline.modulate = (
			Color("#24132F") if classic_cartoon else Color("#17234E")
		)
	if is_instance_valid(_rim_aura):
		_rim_aura.visible = true
		_rim_aura.modulate.a = 0.56 if classic_cartoon else 0.92

	# Platform A adds a clear illustrated contour to the real platform silhouette.
	# C relies on the production bevels, top deck and neon edge instead.
	for outline in _platform_outlines:
		outline.visible = classic_cartoon
		outline.width = 3.2 if classic_cartoon else 1.35
		outline.default_color = (
			Color("#26143B") if classic_cartoon else Color("#1C2A58")
		)

	# The collectible remains a real gameplay coin; only its illustrated palette
	# changes between the two treatments.
	if is_instance_valid(_coin):
		_coin.set("coin_color", Color("#FFC83E") if classic_cartoon else Color("#FFD447"))
		_coin.set("coin_outline_color", Color("#75401F") if classic_cartoon else Color("#59417E"))
		_coin.set("coin_shine_color", Color("#FFF3B8") if classic_cartoon else Color("#E6F7FF"))
		_coin.queue_redraw()

	# Hazard treatment: broad warm/lavender facets for A; cooler graphic facets
	# and a slimmer cyan contour for C.
	for body in _spike_bodies:
		body.color = Color("#986DBF") if classic_cartoon else Color("#294C9C")
	for facet in _spike_facets:
		facet.color = Color("#D9B9F4") if classic_cartoon else Color("#43D8ED")
	for edge in _spike_edges:
		edge.width = 3.2 if classic_cartoon else 1.55
		edge.default_color = Color("#241331") if classic_cartoon else Color("#17244E")

	if _style_label != null:
		var style_name := "A  CLASSIC ILLUSTRATED CARTOON" if classic_cartoon else "C  GRAPHIC CEL-SHADED ARCADE"
		_style_label.text = "%s     |     PRESS 1 / 2 TO SWITCH     |     R TO RESET" % style_name
