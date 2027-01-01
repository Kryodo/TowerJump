extends Area2D
## Reusable, stylized energy token. Gameplay pooling and collection remain
## independent from this lightweight drawn visual.

@export var radius: float = 14.0
@export var coin_color: Color = Color("#F6AD68")
@export var coin_outline_color: Color = Color("#3A1D58")
@export var coin_shine_color: Color = Color("#FFF0C4")

@export_group("Collection Effect")
@export var collect_pop_scale: float = 1.4
@export var collect_duration: float = 0.25

const TOKEN_SHADOW_COLOR := Color("#211137")
const TOKEN_FACE_SHADE := Color("#D87973")
const TOKEN_ICON_COLOR := Color("#70439A")

var _is_active: bool = false
var _is_collected: bool = false

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	var shape := CircleShape2D.new()
	shape.radius = radius
	_collision_shape.shape = shape
	body_entered.connect(_on_body_entered)
	deactivate()


func _draw() -> void:
	# A compact medallion silhouette gives the collectible a little depth.
	draw_colored_polygon(
		_token_polygon(radius + 0.6, Vector2(0.0, 2.0)),
		TOKEN_SHADOW_COLOR
	)
	draw_colored_polygon(_token_polygon(radius), coin_outline_color)
	draw_colored_polygon(_token_polygon(radius - 2.0), coin_color)

	# Two broad colour planes create a simple illustrated enamel face.
	var lower_plane := PackedVector2Array([
		Vector2(-radius * 0.62, radius * 0.04),
		Vector2(radius * 0.62, radius * 0.04),
		Vector2(radius * 0.46, radius * 0.58),
		Vector2(-radius * 0.46, radius * 0.58)
	])
	draw_colored_polygon(lower_plane, TOKEN_FACE_SHADE)

	var upper_highlight := PackedVector2Array([
		Vector2(-radius * 0.64, -radius * 0.40),
		Vector2(-radius * 0.16, -radius * 0.61),
		Vector2(radius * 0.12, -radius * 0.39),
		Vector2(-radius * 0.34, -radius * 0.18)
	])
	draw_colored_polygon(upper_highlight, coin_shine_color)

	# A single four-point mark makes the token recognizable without tiny detail.
	draw_colored_polygon(_sparkle_polygon(radius * 0.28, Vector2(0.0, 0.02)), TOKEN_ICON_COLOR)
	draw_arc(
		Vector2.ZERO,
		radius * 0.70,
		-2.55,
		0.28,
		20,
		coin_shine_color,
		1.2,
		true
	)


func _token_polygon(token_radius: float, offset: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	var polygon := PackedVector2Array()
	var safe_radius: float = maxf(token_radius, 1.0)
	for index in range(16):
		var angle: float = -PI * 0.5 + TAU * float(index) / 16.0
		var radius_factor: float = 1.0 if index % 2 == 0 else 0.975
		polygon.append(
			offset + Vector2(cos(angle), sin(angle)) * safe_radius * radius_factor
		)
	return polygon


func _sparkle_polygon(size: float, offset: Vector2 = Vector2.ZERO) -> PackedVector2Array:
	return PackedVector2Array([
		offset + Vector2(0.0, -size),
		offset + Vector2(size * 0.24, -size * 0.24),
		offset + Vector2(size, 0.0),
		offset + Vector2(size * 0.24, size * 0.24),
		offset + Vector2(0.0, size),
		offset + Vector2(-size * 0.24, size * 0.24),
		offset + Vector2(-size, 0.0),
		offset + Vector2(-size * 0.24, -size * 0.24)
	])


func is_active() -> bool:
	return _is_active


## Called by CoinSpawner when a pooled token is placed in the world.
func spawn_as(new_position: Vector2) -> void:
	global_position = new_position
	_is_active = true
	_is_collected = false
	scale = Vector2.ONE
	modulate = Color.WHITE
	visible = true
	monitoring = true
	_collision_shape.disabled = false
	queue_redraw()


## Parks the token without collision so the pool can reuse it later.
func deactivate() -> void:
	_is_active = false
	visible = false
	monitoring = false
	_collision_shape.disabled = true


func _on_body_entered(body: Node) -> void:
	if not _is_active or _is_collected or not body.is_in_group("player_ball"):
		return
	_collect()


## Change monitoring deferred because this is called during a physics query.
func _collect() -> void:
	_is_collected = true
	set_deferred("monitoring", false)
	_collision_shape.set_deferred("disabled", true)
	GameManager.add_coins(1)

	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE * collect_pop_scale, collect_duration * 0.35) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ZERO, collect_duration * 0.65)
	tween.parallel().tween_property(self, "modulate:a", 0.0, collect_duration * 0.65)
	tween.tween_callback(func() -> void: visible = false)
