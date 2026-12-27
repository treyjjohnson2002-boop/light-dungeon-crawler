class_name FollowCamera
extends Camera3D
## Smooth isometric-style follow camera that tracks the midpoint of all active players.

@export var camera_offset: Vector3 = Vector3(0.0, 13.0, 10.5)
@export var follow_speed: float = 7.0
@export var coop_zoom_factor: float = 0.45
@export var max_extra_zoom: float = 8.0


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
	global_position = global_position.lerp(desired_position, 1.0 - exp(-follow_speed * delta))
	look_at(focus + Vector3(0.0, 0.6, 0.0), Vector3.UP)
