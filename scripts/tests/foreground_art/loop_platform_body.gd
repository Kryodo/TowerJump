extends StaticBody2D
## Test-only one-way platform body carrying the illustrated platform artwork.

@export_range(180.0, 520.0, 1.0) var platform_width: float = 260.0

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _artwork: Node2D = $Artwork


func _ready() -> void:
	_apply_geometry()


func configure(world_position: Vector2, new_width: float) -> void:
	global_position = world_position
	platform_width = clampf(new_width, 180.0, 520.0)
	_apply_geometry()


func _apply_geometry() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(platform_width - 18.0, 12.0)
	_collision_shape.shape = shape
	# The top of the one-way collider aligns with the top deck surface (y = -12).
	_collision_shape.position = Vector2(0.0, -6.0)
	_collision_shape.one_way_collision = true
	_artwork.set("platform_width", platform_width)


func on_ball_landed(_landing_world_x: float) -> float:
	# Match the production ball's landing callback contract. The slice uses
	# normal bounce strength and does not modify production scoring systems.
	return 1.0
