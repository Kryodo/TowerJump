extends "res://scripts/hazards/hazard_base.gd"
## A fast descending comet strikes a clearly marked point in the climbing route.
## The marker is visible before the fall so the player can change their approach.

@export_range(2.6, 4.5, 0.05) var cycle_duration: float = 3.25
@export_range(0.6, 1.5, 0.05) var wait_before_warning: float = 1.05
@export_range(0.45, 0.9, 0.05) var warning_duration: float = 0.72
@export_range(0.25, 0.55, 0.01) var fall_duration: float = 0.38
@export_range(300.0, 520.0, 10.0) var fall_distance: float = 420.0
@export_range(1000.0, 2200.0, 10.0) var impact_horizontal_impulse: float = 980.0
@export_range(1600.0, 2300.0, 10.0) var impact_downward_impulse: float = 2050.0

@onready var _impact_area: Area2D = $ImpactArea

var _clock: float = 0.0
var _warning: bool = false
var _falling: bool = false
var _comet_y: float = -420.0
var _hit_this_fall: bool = false
var _last_cycle_index: int = -1


func _ready() -> void:
	_impact_area.body_entered.connect(_on_body_entered)
	_impact_area.monitoring = false
	queue_redraw()


func _on_hazard_activated() -> void:
	# Re-enter the fall phase cleanly after a director pause/resume.
	_falling = false
	_hit_this_fall = false
	_last_cycle_index = -1
	_impact_area.monitoring = false


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player_ball") as Node2D
	if player == null or global_position.distance_to(player.global_position) > 1050.0:
		_clock = 0.0
		_warning = false
		_falling = false
		_hit_this_fall = false
		_last_cycle_index = -1
		_impact_area.monitoring = false
		_comet_y = -fall_distance
		queue_redraw()
		return

	_clock += delta
	var cycle: float = maxf(cycle_duration, wait_before_warning + warning_duration + fall_duration + 0.1)
	var cycle_index: int = int(floor(_clock / cycle))
	if cycle_index != _last_cycle_index:
		_last_cycle_index = cycle_index
		_hit_this_fall = false

	var phase: float = fposmod(_clock, cycle)
	var fall_start: float = wait_before_warning + warning_duration
	var fall_end: float = fall_start + fall_duration
	_warning = phase >= wait_before_warning and phase < fall_start
	var next_falling: bool = phase >= fall_start and phase < fall_end

	if next_falling != _falling:
		_falling = next_falling
		_impact_area.monitoring = _falling and not _hit_this_fall

	if _falling:
		var progress: float = clampf((phase - fall_start) / maxf(fall_duration, 0.01), 0.0, 1.0)
		var eased_progress: float = 1.0 - pow(1.0 - progress, 2.0)
		_comet_y = lerpf(-fall_distance, 0.0, eased_progress)
	else:
		_comet_y = -fall_distance

	_impact_area.position = Vector2(0.0, _comet_y)
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if not _falling or _hit_this_fall or not body.has_method("apply_hazard_impulse"):
		return

	_hit_this_fall = true
	_impact_area.monitoring = false
	var side: float = 1.0 if body.global_position.x >= global_position.x else -1.0
	apply_impulse(body, Vector2(side * impact_horizontal_impulse, impact_downward_impulse))


func _draw() -> void:
	var pulse_frequency: float = 5.0
	if _warning:
		pulse_frequency = 17.0
	if _falling:
		pulse_frequency = 22.0
	var pulse: float = 0.5 + 0.5 * sin(_clock * pulse_frequency)
	var marker_color: Color = Color("#FF987A") if _warning or _falling else Color(0.54, 0.32, 0.58, 0.45)
	var marker_alpha: float = 0.10
	if _warning:
		marker_alpha = 0.34 + pulse * 0.24
	elif _falling:
		marker_alpha = 0.58 + pulse * 0.16

	# The target marker is rooted to the platform surface, with a vertical
	# dashed entry lane so its meaning is obvious before the comet appears.
	draw_circle(Vector2.ZERO, 61.0, Color(1.0, 0.28, 0.20, marker_alpha * 0.32))
	draw_arc(
		Vector2.ZERO,
		44.0 + pulse * (8.0 if _warning else 2.0),
		0.0,
		TAU,
		52,
		Color(marker_color.r, marker_color.g, marker_color.b, marker_alpha + 0.2),
		5.0 if _warning else 3.0,
		true
	)
	draw_arc(Vector2.ZERO, 25.0, 0.0, TAU, 40, Color(marker_color.r, marker_color.g, marker_color.b, marker_alpha + 0.12), 2.5, true)
	draw_line(Vector2(-13.0, -12.0), Vector2(13.0, 12.0), Color(marker_color.r, marker_color.g, marker_color.b, marker_alpha + 0.35), 4.0, true)
	draw_line(Vector2(13.0, -12.0), Vector2(-13.0, 12.0), Color(marker_color.r, marker_color.g, marker_color.b, marker_alpha + 0.35), 4.0, true)

	if _warning or _falling:
		for i in range(7):
			var y: float = -fall_distance + 48.0 + float(i) * 43.0
			draw_line(Vector2(0.0, y), Vector2(0.0, y + 22.0), Color("#FFB18A"), 4.0, true)
		# Downward chevrons reinforce the incoming direction.
		for i in range(2):
			var y: float = -fall_distance + 44.0 + float(i) * 24.0
			draw_line(Vector2(-13.0, y), Vector2(0.0, y + 13.0), Color("#FFD0A8"), 4.0, true)
			draw_line(Vector2(13.0, y), Vector2(0.0, y + 13.0), Color("#FFD0A8"), 4.0, true)

	if _falling:
		var comet_position := Vector2(0.0, _comet_y)
		draw_line(comet_position + Vector2(0.0, -88.0), comet_position + Vector2(0.0, -12.0), Color(1.0, 0.35, 0.18, 0.32), 34.0, true)
		draw_line(comet_position + Vector2(-8.0, -75.0), comet_position + Vector2(-2.0, -15.0), Color("#F078A4"), 12.0, true)
		draw_circle(comet_position, 31.0, Color("#9C3D54"))
		draw_circle(comet_position, 25.0, Color("#FF8E62"))
		draw_circle(comet_position + Vector2(0.0, 3.0), 17.0, Color("#FFD48C"))
		draw_circle(comet_position + Vector2(-7.0, -7.0), 7.0, Color("#FFFFFF"))
