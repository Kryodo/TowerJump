extends Node2D
## Isolated visual study. The production ball scene is instanced unchanged;
## gameplay motion is paused only so its orb and authored trail can be inspected.

@onready var _ball: CharacterBody2D = $Ball


func _ready() -> void:
	_ball.velocity = Vector2.ZERO
	_ball.set_physics_process(false)

	var collision_shape := _ball.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision_shape != null:
		collision_shape.disabled = true

	var trail_visual := _ball.get_node_or_null("TrailVisual")
	if trail_visual == null:
		return

	var head: Vector2 = _ball.global_position
	var authored_trail: Array[Vector2] = [
		head,
		head + Vector2(-2.0, 28.0),
		head + Vector2(3.0, 56.0),
		head + Vector2(17.0, 84.0),
		head + Vector2(39.0, 111.0),
		head + Vector2(54.0, 140.0),
		head + Vector2(52.0, 169.0),
		head + Vector2(31.0, 198.0),
	]
	trail_visual.set("_points", authored_trail)
	trail_visual.call("_update_trail_lines")
