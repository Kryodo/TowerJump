extends "res://scripts/hazards/hazard_base.gd"
## A flexible energy tendril rooted into the platform edge.
## It lashes rapidly across the approach space instead of slowly sweeping.

@export_range(135.0, 220.0, 5.0) var lash_length: float = 180.0
@export_range(2.5, 7.0, 0.1) var oscillation_speed: float = 4.8
@export_range(35.0, 75.0, 1.0) var sweep_angle_degrees: float = 58.0
@export_range(400.0, 950.0, 10.0) var tangent_impulse: float = 650.0
@export_range(650.0, 1200.0, 10.0) var downward_impulse: float = 920.0

@onready var _pivot: Node2D = $ArmPivot
@onready var _hit_area: Area2D = $ArmPivot/HitArea
@onready var _hit_shape: CollisionShape2D = $ArmPivot/HitArea/CollisionShape2D

var _clock: float = 0.0
var _angle: float = 0.0
var _angular_velocity: float = 0.0


func _ready() -> void:
	_hit_area.body_entered.connect(_on_body_entered)
	_hit_area.position = Vector2(lash_length * 0.5, 0.0)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(lash_length + 12.0, 38.0)
	_hit_shape.shape = shape
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	var angle_range: float = deg_to_rad(sweep_angle_degrees)
	_angle = deg_to_rad(-18.0) + sin(_clock * oscillation_speed) * angle_range
	_angular_velocity = cos(_clock * oscillation_speed) * oscillation_speed * angle_range
	_pivot.rotation = _angle
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if not body.has_method("apply_hazard_impulse"):
		return

	var sweep_sign: float = signf(_angular_velocity)
	if absf(sweep_sign) < 0.1:
		sweep_sign = 1.0
	var tangent := Vector2(-sin(_angle), cos(_angle)) * sweep_sign
	var side: float = signf(body.global_position.x - global_position.x)
	if absf(side) < 0.1:
		side = 1.0

	var impulse := tangent * tangent_impulse
	impulse.x += side * 390.0
	impulse.y = maxf(impulse.y + downward_impulse, downward_impulse * 0.78)
	apply_impulse(body, impulse)


func _draw() -> void:
	# A broad, soft anchor grows directly out of the platform lip.
	draw_circle(Vector2(0.0, 9.0), 34.0, Color("#17122D"))
	draw_circle(Vector2.ZERO, 29.0, Color("#39265F"))
	draw_arc(Vector2.ZERO, 28.0, 0.0, TAU, 48, Color("#58DDF2"), 4.0, true)
	draw_circle(Vector2(0.0, -2.0), 18.0, Color("#7056B3"))
	draw_circle(Vector2(-5.0, -7.0), 5.0, Color("#FFFFFF"))

	# The lash has a dimensional ribbon body, a moving cyan filament and a
	# soft coral tip. No rigid arm or industrial joints.
	draw_set_transform(Vector2.ZERO, _angle, Vector2.ONE)
	draw_line(Vector2(10.0, 0.0), Vector2(lash_length - 8.0, 0.0), Color("#211638"), 42.0, true)
	draw_line(Vector2(13.0, -1.0), Vector2(lash_length - 13.0, -1.0), Color("#7456B9"), 31.0, true)
	draw_line(Vector2(18.0, -8.0), Vector2(lash_length - 25.0, -8.0), Color("#B99BEF"), 6.0, true)
	draw_line(Vector2(18.0, 8.0), Vector2(lash_length - 23.0, 8.0), Color("#33245F"), 5.0, true)

	var filament := PackedVector2Array()
	for i in range(12):
		var t: float = float(i) / 11.0
		var x: float = lerpf(19.0, lash_length - 27.0, t)
		var y: float = sin(_clock * 8.0 - t * 5.5) * (3.0 + t * 4.0)
		filament.append(Vector2(x, y - 2.0))
	draw_polyline(filament, Color("#78F0F6"), 4.0, true)

	var tip := Vector2(lash_length - 7.0, 0.0)
	draw_circle(tip, 24.0, Color("#2A1948"))
	draw_circle(tip, 18.0, Color("#F078A4"))
	draw_circle(tip + Vector2(-5.0, -6.0), 6.0, Color("#FFE1D6"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
