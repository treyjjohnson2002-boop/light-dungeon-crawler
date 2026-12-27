class_name FollowCamera
extends Camera3D
## Smooth isometric-style follow camera that adapts its angle near arena walls
## and updates the wall/pillar see-through cutout patch every frame.

@export var camera_offset: Vector3 = Vector3(0.0, 9.6, 7.8)
@export var follow_speed: float = 7.5
@export var coop_zoom_factor: float = 0.45
@export var max_extra_zoom: float = 7.5
@export var south_wall_lift: float = 2.6
@export var south_wall_pull_in: float = 2.4
@export var side_wall_inward_shift: float = 1.6

var _shake_intensity: float = 0.0
var _shake_time_left: float = 0.0
var _shake_duration: float = 0.01
var _base_position: Vector3 = Vector3.ZERO
var _initialized: bool = false


func _ready() -> void:
	_base_position = global_position
	_initialized = true
	GameState.camera_shake_requested.connect(_on_camera_shake_requested)


func _on_camera_shake_requested(intensity: float, duration: float) -> void:
	if intensity >= _shake_intensity or _shake_time_left <= 0.0:
		_shake_intensity = intensity
		_shake_duration = maxf(0.05, duration)
		_shake_time_left = _shake_duration


func _process(delta: float) -> void:
	var active_players: Array = GameState.get_all_players()
	if active_players.is_empty():
		return

	var focus: Vector3 = Vector3.ZERO
	for player in active_players:
		focus += player.global_position
	focus /= float(active_players.size())

	var extra_zoom: float = 0.0
	if active_players.size() > 1:
		var max_spread: float = 0.0
		for player in active_players:
			max_spread = maxf(max_spread, focus.distance_to(player.global_position))
		extra_zoom = minf(max_extra_zoom, max_spread * coop_zoom_factor)

	# Adaptive framing near walls:
	# - Near South Wall (z > 5.5): lift slightly higher & pull Z closer so we look steeper over the wall
	# - Near West/East Walls (|x| > 7.5): shift camera slightly inward toward center for a clear view
	var south_t: float = clampf((focus.z - 5.5) / 6.0, 0.0, 1.0)
	var side_x_bias: float = 0.0
	if absf(focus.x) > 7.5:
		var side_t: float = clampf((absf(focus.x) - 7.5) / 4.5, 0.0, 1.0)
		side_x_bias = -signf(focus.x) * side_t * side_wall_inward_shift

	var adaptive_offset: Vector3 = camera_offset + Vector3(
		side_x_bias,
		south_t * south_wall_lift,
		-south_t * south_wall_pull_in
	)

	var zoom_dir: Vector3 = adaptive_offset.normalized()
	var desired_position: Vector3 = focus + adaptive_offset + zoom_dir * extra_zoom
	if not _initialized:
		_base_position = global_position
		_initialized = true
	_base_position = _base_position.lerp(desired_position, 1.0 - exp(-follow_speed * delta))

	var shake_offset: Vector3 = Vector3.ZERO
	if _shake_time_left > 0.0:
		_shake_time_left = maxf(0.0, _shake_time_left - delta)
		var falloff: float = _shake_time_left / _shake_duration
		var amp: float = _shake_intensity * falloff
		shake_offset = Vector3(
			randf_range(-amp, amp),
			randf_range(-amp * 0.6, amp * 0.6),
			randf_range(-amp, amp)
		)

	global_position = _base_position + shake_offset
	var look_target: Vector3 = focus + Vector3(0.0, 0.75, 0.0)
	look_at(look_target, Vector3.UP)

	# Open a smooth see-through patch in any wall or pillar between camera and player
	DungeonTextures.update_cutout_focus(global_position, focus + Vector3(0.0, 1.0, 0.0), true)
