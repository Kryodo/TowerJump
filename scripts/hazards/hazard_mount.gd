extends Node2D
## Platform-local sockets for hazards. This node is a child of VisualMotion,
## so attached hazards inherit idle drift, landing response and platform travel
## without transforming the platform's StaticBody2D or CollisionShape2D.

enum Anchor {
	DECK_CENTER,
	DECK_LEFT,
	DECK_RIGHT,
	FRONT_EDGE,
	UNDERSIDE,
	LEFT_SIDE,
	RIGHT_SIDE,
}

const ANCHOR_NAMES := {
	Anchor.DECK_CENTER: "DeckCenter",
	Anchor.DECK_LEFT: "DeckLeft",
	Anchor.DECK_RIGHT: "DeckRight",
	Anchor.FRONT_EDGE: "FrontEdge",
	Anchor.UNDERSIDE: "Underside",
	Anchor.LEFT_SIDE: "LeftSide",
	Anchor.RIGHT_SIDE: "RightSide",
}

var _platform: Node2D
var _sockets: Dictionary = {}
var _mounted_hazards: Array[Node2D] = []


func _ready() -> void:
	for anchor_id in [
		Anchor.DECK_CENTER,
		Anchor.DECK_LEFT,
		Anchor.DECK_RIGHT,
		Anchor.FRONT_EDGE,
		Anchor.UNDERSIDE,
		Anchor.LEFT_SIDE,
		Anchor.RIGHT_SIDE,
	]:
		var socket := Node2D.new()
		socket.name = str(ANCHOR_NAMES[anchor_id])
		add_child(socket)
		_sockets[anchor_id] = socket


func configure_platform(platform: Node2D, platform_width: float, platform_height: float) -> void:
	_platform = platform
	var half_width: float = maxf(platform_width * 0.5, 0.0)
	var deck_y: float = -platform_height * 0.5 - 1.5
	var deck_inset: float = minf(24.0, half_width * 0.42)

	_set_anchor(Anchor.DECK_CENTER, Vector2(0.0, deck_y))
	_set_anchor(Anchor.DECK_LEFT, Vector2(-half_width + deck_inset, deck_y))
	_set_anchor(Anchor.DECK_RIGHT, Vector2(half_width - deck_inset, deck_y))
	_set_anchor(Anchor.FRONT_EDGE, Vector2(0.0, platform_height * 0.5 + 1.5))
	_set_anchor(Anchor.UNDERSIDE, Vector2(0.0, platform_height * 0.5 + 3.0))
	_set_anchor(Anchor.LEFT_SIDE, Vector2(-half_width, 0.0))
	_set_anchor(Anchor.RIGHT_SIDE, Vector2(half_width, 0.0))


func _set_anchor(anchor_id: int, local_position: Vector2) -> void:
	var socket: Node2D = _sockets.get(anchor_id) as Node2D
	if socket != null:
		socket.position = local_position


func get_anchor(anchor_id: int) -> Node2D:
	return _sockets.get(anchor_id) as Node2D


func mount_hazard(
	scene: PackedScene,
	anchor_id: int = Anchor.DECK_CENTER,
	local_offset: Vector2 = Vector2.ZERO
) -> Node2D:
	if scene == null or _platform == null or not is_instance_valid(_platform):
		return null
	var socket: Node2D = get_anchor(anchor_id)
	if socket == null:
		push_warning("HazardMount: invalid platform anchor %d." % anchor_id)
		return null

	var hazard: Node2D = scene.instantiate() as Node2D
	if hazard == null:
		push_warning("HazardMount: mounted hazard root must inherit Node2D.")
		return null
	if not hazard.has_method("can_mount_to") or not hazard.has_method("on_mounted"):
		push_warning("HazardMount: hazard scene must implement the TowerJumpHazard lifecycle.")
		hazard.queue_free()
		return null
	if not bool(hazard.call("can_mount_to", _platform)):
		push_warning("HazardMount: hazard is not compatible with this platform type.")
		hazard.queue_free()
		return null

	socket.add_child(hazard)
	hazard.position = local_offset
	hazard.call(
		"on_mounted",
		_platform,
		anchor_id,
		int(_platform.get("spawn_generation"))
	)
	_mounted_hazards.append(hazard)
	return hazard


func set_mounted_hazards_active(active: bool) -> void:
	for hazard in _mounted_hazards:
		if is_instance_valid(hazard) and hazard.has_method("set_hazard_active"):
			hazard.call("set_hazard_active", active)


func clear_mounted_hazards() -> void:
	for hazard in _mounted_hazards:
		if not is_instance_valid(hazard):
			continue
		if hazard.has_method("reset_for_recycle"):
			hazard.call("reset_for_recycle")
		hazard.queue_free()
	_mounted_hazards.clear()


func get_mounted_hazard_count() -> int:
	var count: int = 0
	for hazard in _mounted_hazards:
		if is_instance_valid(hazard) and not hazard.is_queued_for_deletion():
			count += 1
	return count
