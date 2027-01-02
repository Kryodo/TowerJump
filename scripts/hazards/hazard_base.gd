extends Node2D
## Shared lifecycle and interaction contract for TowerJump hazards.
## Platform-mounted hazards, airborne threats and global events all use this
## base so mounting, activation and hit reporting follow one consistent API.

signal hazard_triggered(hazard: Node2D, target: Node2D, impulse: Vector2)

enum Scope {
	PLATFORM,
	AIRBORNE,
	GLOBAL,
}

@export var hazard_id: StringName = &"generic"
@export var hazard_scope: Scope = Scope.AIRBORNE
## Empty means compatible with every platform type. Otherwise use PlatformType enum values.
@export var allowed_platform_types: Array[int] = []

var _hazard_active: bool = true
var _mounted_platform: Node2D
var _mount_anchor: int = -1
var _mount_generation: int = -1


func _enter_tree() -> void:
	add_to_group("hazards")


func can_mount_to(platform: Node2D) -> bool:
	if platform == null or not is_instance_valid(platform):
		return false
	if allowed_platform_types.is_empty():
		return true
	return allowed_platform_types.has(int(platform.get("platform_type")))


func on_mounted(platform: Node2D, anchor: int, generation: int) -> void:
	_mounted_platform = platform
	_mount_anchor = anchor
	_mount_generation = generation
	hazard_scope = Scope.PLATFORM
	_on_mounted(platform, anchor, generation)


func on_unmounted() -> void:
	if _mounted_platform == null:
		return
	_on_unmounted(_mounted_platform, _mount_anchor, _mount_generation)
	_mounted_platform = null
	_mount_anchor = -1
	_mount_generation = -1
	hazard_scope = Scope.AIRBORNE


func set_hazard_scope(scope: int) -> void:
	hazard_scope = clampi(scope, int(Scope.PLATFORM), int(Scope.GLOBAL))


func set_hazard_active(active: bool) -> void:
	if _hazard_active == active:
		return
	_hazard_active = active
	if active:
		visible = true
		set_process(true)
		set_physics_process(true)
		_set_descendant_areas_monitoring(self, true)
		_on_hazard_activated()
	else:
		_on_hazard_deactivated()
		set_process(false)
		set_physics_process(false)
		_set_descendant_areas_monitoring(self, false)


func is_hazard_active() -> bool:
	return _hazard_active


func apply_impulse(target: Node2D, impulse: Vector2) -> bool:
	if not _hazard_active or target == null or not target.has_method("apply_hazard_impulse"):
		return false
	var applied: bool = bool(target.call("apply_hazard_impulse", impulse))
	if applied:
		hazard_triggered.emit(self, target, impulse)
	return applied


func reset_for_recycle() -> void:
	set_hazard_active(false)
	on_unmounted()


func _set_descendant_areas_monitoring(node: Node, enabled: bool) -> void:
	for child in node.get_children():
		if child is Area2D:
			(child as Area2D).monitoring = enabled
		_set_descendant_areas_monitoring(child, enabled)


## Lifecycle hooks for concrete hazards. Override only when a hazard needs
## additional setup/cleanup beyond the shared activation and mount contract.
func _on_mounted(_platform: Node2D, _anchor: int, _generation: int) -> void:
	pass


func _on_unmounted(_platform: Node2D, _anchor: int, _generation: int) -> void:
	pass


func _on_hazard_activated() -> void:
	pass


func _on_hazard_deactivated() -> void:
	pass
