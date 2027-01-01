extends Area2D
## Test-only collectible token for the looping art-direction slice.

signal collected

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D


func _ready() -> void:
	add_to_group("foreground_art_loop_coins")
	var circle := CircleShape2D.new()
	circle.radius = 23.0
	_collision_shape.shape = circle
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player_ball"):
		return

	set_deferred("monitoring", false)
	_collision_shape.set_deferred("disabled", true)
	collected.emit()

	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE * 1.28, 0.09) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "scale", Vector2.ZERO, 0.15)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.15)
	tween.tween_callback(queue_free)
