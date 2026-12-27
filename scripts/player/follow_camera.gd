class_name FollowCamera
extends Camera3D
## Smooth isometric-style follow camera that tracks the midpoint of all active players.

@export var camera_offset: Vector3 = Vector3(0.0, 13.0, 10.5)
@export var follow_speed: float = 7.0
@export var coop_zoom_factor: float = 0.45
@export var max_extra_zoom: float = 8.0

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

	var zoom_dir: Vector3 = camera_offset.normalized()
	var desired_position: Vector3 = focus + camera_offset + zoom_dir * extra_zoom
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
	look_at(focus + Vector3(0.0, 0.6, 0.0), Vector3.UP)
