extends Node2D
## World-level owner for airborne hazards, global events and their projectiles.
## Platform-mounted hazards are owned by each platform's HazardMount instead.

signal hazard_spawned(hazard: Node2D)
signal hazard_removed(hazard: Node2D)
signal projectile_spawned(projectile: Area2D)
signal projectile_removed(projectile: Area2D)

var _active_hazards: Array[Node2D] = []
var _active_projectiles: Array[Area2D] = []


func spawn_hazard(
	scene: PackedScene,
	world_position: Vector2,
	scope: int = 1
) -> Node2D:
	if scene == null:
		return null
	var hazard: Node2D = scene.instantiate() as Node2D
	if hazard == null:
		push_warning("HazardDirector: hazard root must inherit Node2D.")
		return null
	if not hazard.has_method("set_hazard_active") or not hazard.has_method("set_hazard_scope"):
		push_warning("HazardDirector: spawned hazard must implement the TowerJumpHazard lifecycle.")
		hazard.queue_free()
		return null

	add_child(hazard)
	hazard.global_position = world_position
	hazard.call("set_hazard_scope", scope)
	hazard.call("set_hazard_active", true)
	_active_hazards.append(hazard)
	hazard.tree_exited.connect(_on_hazard_tree_exited.bind(hazard))
	hazard_spawned.emit(hazard)
	return hazard


func spawn_projectile(
	scene: PackedScene,
	world_position: Vector2,
	direction: Vector2,
	shot_speed: float
) -> Area2D:
	if scene == null:
		return null
	var projectile: Area2D = scene.instantiate() as Area2D
	if projectile == null:
		push_warning("HazardDirector: projectile root must inherit Area2D.")
		return null
	if not projectile.has_method("launch"):
		push_warning("HazardDirector: projectile must implement launch(direction, speed).")
		projectile.queue_free()
		return null

	add_child(projectile)
	projectile.global_position = world_position
	projectile.call("launch", direction, shot_speed)
	_active_projectiles.append(projectile)
	projectile.tree_exited.connect(_on_projectile_tree_exited.bind(projectile))
	projectile_spawned.emit(projectile)
	return projectile


func despawn_hazard(hazard: Node2D) -> void:
	if hazard == null or not is_instance_valid(hazard):
		return
	if hazard.has_method("reset_for_recycle"):
		hazard.call("reset_for_recycle")
	hazard.queue_free()


func clear_all_hazards() -> void:
	for child in get_children():
		if child.has_method("reset_for_recycle"):
			child.call("reset_for_recycle")
		child.queue_free()
	_active_hazards.clear()
	_active_projectiles.clear()


func get_active_hazards() -> Array[Node2D]:
	return _active_hazards.duplicate()


func get_active_hazard_count() -> int:
	var count: int = 0
	for hazard in _active_hazards:
		if is_instance_valid(hazard) and not hazard.is_queued_for_deletion():
			count += 1
	return count


func _on_hazard_tree_exited(hazard: Node2D) -> void:
	_active_hazards.erase(hazard)
	hazard_removed.emit(hazard)


func _on_projectile_tree_exited(projectile: Area2D) -> void:
	_active_projectiles.erase(projectile)
	projectile_removed.emit(projectile)


func get_active_projectile_count() -> int:
	var count: int = 0
	for projectile in _active_projectiles:
		if is_instance_valid(projectile) and not projectile.is_queued_for_deletion():
			count += 1
	return count
