extends Area2D
## A slow, readable energy bolt fired by the airborne sentry.

@export_range(220.0, 700.0, 10.0) var speed: float = 470.0
@export_range(100.0, 900.0, 10.0) var knockback_strength: float = 560.0
@export_range(1.0, 5.0, 0.1) var lifetime: float = 3.0

var _direction: Vector2 = Vector2.RIGHT
var _remaining_life: float = 3.0


func _ready() -> void:
	_remaining_life = lifetime
	body_entered.connect(_on_body_entered)


func launch(direction: Vector2) -> void:
	_direction = direction.normalized()
	if _direction.length_squared() < 0.01:
		_direction = Vector2.RIGHT
	rotation = _direction.angle()


func _physics_process(delta: float) -> void:
	global_position += _direction * speed * delta
	_remaining_life -= delta
	if _remaining_life <= 0.0:
		queue_free()
		return
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if body.has_method("apply_hazard_impulse"):
		var impulse: Vector2 = _direction * knockback_strength + Vector2(0.0, -120.0)
		body.call("apply_hazard_impulse", impulse)
	queue_free()


func _draw() -> void:
	# A bright rounded bolt with a tapered, coloured tail.
	draw_line(Vector2(-34, 0), Vector2(-8, 0), Color(0.20, 0.75, 0.95, 0.24), 17.0, true)
	draw_line(Vector2(-28, 0), Vector2(-7, 0), Color("#F078A4"), 7.0, true)
	draw_circle(Vector2.ZERO, 15.0, Color("#1C2449"))
	draw_circle(Vector2.ZERO, 11.5, Color("#5DE6F4"))
	draw_circle(Vector2(-3.5, -4.5), 4.0, Color("#FFFFFF"))
	draw_arc(Vector2.ZERO, 15.0, 0.0, TAU, 32, Color("#B4FFFF"), 2.5, true)
