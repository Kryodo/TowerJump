extends Area2D
## Quick, clearly visible plasma dart. It travels on a locked intercept line;
## the player can evade it during the wisp's brief aim telegraph.

@export_range(500.0, 1200.0, 10.0) var speed: float = 900.0
@export_range(550.0, 1100.0, 10.0) var knockback_strength: float = 850.0
@export_range(500.0, 1100.0, 10.0) var downward_bonus: float = 760.0
@export_range(0.6, 3.0, 0.1) var lifetime: float = 2.0

var _direction: Vector2 = Vector2.RIGHT
var _remaining_life: float = 2.0
var _clock: float = 0.0


func _ready() -> void:
	_remaining_life = lifetime
	body_entered.connect(_on_body_entered)


func launch(direction: Vector2) -> void:
	_direction = direction.normalized()
	if _direction.length_squared() < 0.01:
		_direction = Vector2.RIGHT
	rotation = _direction.angle()


func _physics_process(delta: float) -> void:
	_clock += delta
	global_position += _direction * speed * delta
	_remaining_life -= delta
	if _remaining_life <= 0.0:
		queue_free()
		return
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	# Platforms and other world bodies are transparent to this projectile.
	# Only the player receives the hit and consumes the shot.
	if not body.has_method("apply_hazard_impulse"):
		return

	var horizontal: float = _direction.x * knockback_strength
	var vertical: float = maxf(
		_direction.y * knockback_strength + downward_bonus,
		downward_bonus * 0.8
	)
	body.call("apply_hazard_impulse", Vector2(horizontal, vertical))
	queue_free()


func _draw() -> void:
	var pulse: float = 0.75 + 0.25 * sin(_clock * 22.0)
	draw_line(Vector2(-49.0, 0.0), Vector2(-12.0, 0.0), Color(0.22, 0.83, 1.0, 0.18), 25.0, true)
	draw_line(Vector2(-38.0, 0.0), Vector2(-10.0, 0.0), Color("#F078A4"), 9.0, true)
	draw_colored_polygon(
		PackedVector2Array([
			Vector2(-13.0, -10.0), Vector2(9.0, -8.0),
			Vector2(20.0, 0.0), Vector2(9.0, 8.0),
			Vector2(-13.0, 10.0), Vector2(-4.0, 0.0)
		]),
		Color("#3C2A67")
	)
	draw_circle(Vector2.ZERO, 10.5, Color("#5DE6F4"))
	draw_circle(Vector2(3.0, -3.0), 4.0 * pulse, Color("#FFFFFF"))
	draw_arc(Vector2.ZERO, 14.0, -0.8, 0.8, 20, Color("#C7FFFF"), 2.5, true)
