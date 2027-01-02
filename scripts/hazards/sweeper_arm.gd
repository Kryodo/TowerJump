extends Node2D
## A platform-mounted sweeper. The arm is a single rounded silhouette with a
## moving Area2D hitbox, animated in the same frame as the drawn arm.

@export_range(70.0, 170.0, 5.0) var arm_length: float = 148.0
@export_range(20.0, 75.0, 1.0) var max_angle_degrees: float = 54.0
@export_range(0.5, 2.5, 0.05) var oscillation_speed: float = 1.25
@export_range(100.0, 900.0, 10.0) var impulse_strength: float = 520.0

@onready var _pivot: Node2D = $ArmPivot
@onready var _hit_area: Area2D = $ArmPivot/HitArea

var _clock: float = 0.0
var _angle: float = 0.0


func _ready() -> void:
	_hit_area.body_entered.connect(_on_body_entered)
	_hit_area.position = Vector2(arm_length * 0.5, 0.0)
	var shape_node: CollisionShape2D = $ArmPivot/HitArea/CollisionShape2D
	var shape := RectangleShape2D.new()
	shape.size = Vector2(arm_length + 16.0, 31.0)
	shape_node.shape = shape
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	_angle = sin(_clock * oscillation_speed) * deg_to_rad(max_angle_degrees)
	_pivot.rotation = _angle
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if not body.has_method("apply_hazard_impulse"):
		return

	# Tangential impulse follows the arm's current sweep direction.
	var angular_velocity: float = (
		cos(_clock * oscillation_speed)
		* oscillation_speed
		* deg_to_rad(max_angle_degrees)
	)
	var sweep_sign: float = signf(angular_velocity)
	if absf(sweep_sign) < 0.1:
		sweep_sign = 1.0
	var tangent: Vector2 = Vector2(-sin(_angle), cos(_angle)) * sweep_sign
	var side: float = signf(body.global_position.x - global_position.x)
	var impulse: Vector2 = tangent * impulse_strength + Vector2(side * 90.0, -170.0)
	body.call("apply_hazard_impulse", impulse)


func _draw() -> void:
	# Rounded, layered arm with a luminous accent and a coral end bumper.
	draw_set_transform(Vector2.ZERO, _angle, Vector2.ONE)
	draw_line(Vector2(4, 0), Vector2(arm_length - 5.0, 0), Color("#17122D"), 39.0, true)
	draw_line(Vector2(5, 0), Vector2(arm_length - 8.0, 0), Color("#7255B5"), 29.0, true)
	draw_line(Vector2(12, -5), Vector2(arm_length - 24.0, -5), Color("#B69AEF"), 5.0, true)
	draw_line(Vector2(14, 6), Vector2(arm_length - 22.0, 6), Color("#2B285F"), 4.0, true)
	draw_circle(Vector2(arm_length - 5.0, 0), 25.0, Color("#24153F"))
	draw_circle(Vector2(arm_length - 5.0, 0), 20.0, Color("#F078A4"))
	draw_circle(Vector2(arm_length - 10.0, -5.0), 7.0, Color("#FFD0C2"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Sculpted anchor puck.
	draw_circle(Vector2(0, 7), 36.0, Color("#120F25"))
	draw_circle(Vector2.ZERO, 32.0, Color("#2A1B4D"))
	draw_arc(Vector2.ZERO, 31.0, 0.0, TAU, 48, Color("#58DDF2"), 4.0, true)
	draw_circle(Vector2.ZERO, 21.0, Color("#624BA1"))
	draw_circle(Vector2(0, -2), 12.0, Color("#9D8BE8"))
	draw_circle(Vector2(-4, -7), 4.0, Color("#FFFFFF"))
