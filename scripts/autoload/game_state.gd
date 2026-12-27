extends Node
## Central registry for active players and run state.
## Uses a peer_id dictionary from day 1 so co-op can plug in cleanly later.

signal player_registered(peer_id: int, player: Node3D)
signal player_unregistered(peer_id: int)
signal player_health_changed(peer_id: int, current: int, max_hp: int)
signal player_died(peer_id: int)
signal combat_event(message: String)

var players: Dictionary = {}
var current_level_index: int = 1


func register_player(peer_id: int, player: Node3D) -> void:
	players[peer_id] = player
	player_registered.emit(peer_id, player)


func unregister_player(peer_id: int) -> void:
	if players.has(peer_id):
		players.erase(peer_id)
		player_unregistered.emit(peer_id)


func get_all_players() -> Array:
	var alive_nodes: Array = []
	for peer_id in players.keys():
		var node = players[peer_id]
		if is_instance_valid(node):
			alive_nodes.append(node)
	return alive_nodes


func get_nearest_player(from_position: Vector3) -> Node3D:
	var nearest: Node3D = null
	var nearest_dist_sq: float = INF
	for player in get_all_players():
		var dist_sq: float = from_position.distance_squared_to(player.global_position)
		if dist_sq < nearest_dist_sq:
			nearest_dist_sq = dist_sq
			nearest = player
	return nearest


func report_player_health(peer_id: int, current: int, max_hp: int) -> void:
	player_health_changed.emit(peer_id, current, max_hp)


func report_player_died(peer_id: int) -> void:
	player_died.emit(peer_id)


func log_event(message: String) -> void:
	combat_event.emit(message)
