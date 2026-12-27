extends Node
## Central registry for active players and run state.
## Uses a peer_id dictionary from day 1 so co-op can plug in cleanly later.

signal player_registered(peer_id: int, player: Node3D)
signal player_unregistered(peer_id: int)
signal player_health_changed(peer_id: int, current: int, max_hp: int)
signal player_died(peer_id: int)
signal player_xp_changed(peer_id: int, current_xp: int, xp_to_next: int, level: int)
signal player_leveled_up(peer_id: int, new_level: int)
signal player_element_changed(peer_id: int, element_id: String, label: String, color: Color)
signal combat_event(message: String)
signal zone_changed(zone_index: int, total_zones: int, zone_name: String, enemies_remaining: int)
signal enemies_remaining_changed(remaining: int, total: int)
signal room_cleared(zone_index: int, zone_name: String, next_zone_name: String)
signal boss_health_changed(boss_name: String, current: int, max_hp: int, phase: int, is_visible: bool)
signal camera_shake_requested(intensity: float, duration: float)
signal victory_reached(zones_cleared: int)
signal player_inventory_changed(peer_id: int, snapshot: Dictionary)

var players: Dictionary = {}
var current_level_index: int = 1
var current_zone_name: String = ""


func register_player(peer_id: int, player: Node3D) -> void:
	players[peer_id] = player
	player_registered.emit(peer_id, player)


func unregister_player(peer_id: int) -> void:
	if players.has(peer_id):
		players.erase(peer_id)
		player_unregistered.emit(peer_id)


func get_all_players() -> Array:
	var valid_nodes: Array = []
	for peer_id in players.keys():
		var node = players[peer_id]
		if is_instance_valid(node):
			valid_nodes.append(node)
	return valid_nodes


func get_alive_players() -> Array:
	var alive_nodes: Array = []
	for player in get_all_players():
		var hp = player.get_node_or_null("HealthComponent")
		if hp is HealthComponent and hp.is_dead:
			continue
		alive_nodes.append(player)
	return alive_nodes


func get_nearest_player(from_position: Vector3) -> Node3D:
	var candidates: Array = get_alive_players()
	if candidates.is_empty():
		return null
	var nearest: Node3D = null
	var nearest_dist_sq: float = INF
	for player in candidates:
		var dist_sq: float = from_position.distance_squared_to(player.global_position)
		if dist_sq < nearest_dist_sq:
			nearest_dist_sq = dist_sq
			nearest = player
	return nearest


func report_player_health(peer_id: int, current: int, max_hp: int) -> void:
	player_health_changed.emit(peer_id, current, max_hp)


func report_player_died(peer_id: int) -> void:
	player_died.emit(peer_id)


func report_player_xp(peer_id: int, current_xp: int, xp_to_next: int, level: int) -> void:
	player_xp_changed.emit(peer_id, current_xp, xp_to_next, level)


func report_player_leveled_up(peer_id: int, new_level: int) -> void:
	player_leveled_up.emit(peer_id, new_level)


func report_player_element(peer_id: int, element_id: String, label: String, color: Color) -> void:
	player_element_changed.emit(peer_id, element_id, label, color)


func report_zone_changed(zone_index: int, total_zones: int, zone_name: String, enemies_remaining: int) -> void:
	current_level_index = zone_index
	current_zone_name = zone_name
	zone_changed.emit(zone_index, total_zones, zone_name, enemies_remaining)


func report_enemies_remaining(remaining: int, total: int) -> void:
	enemies_remaining_changed.emit(remaining, total)


func report_room_cleared(zone_index: int, zone_name: String, next_zone_name: String) -> void:
	room_cleared.emit(zone_index, zone_name, next_zone_name)


func report_boss_health(boss_name: String, current: int, max_hp: int, phase: int = 1, is_visible: bool = true) -> void:
	boss_health_changed.emit(boss_name, current, max_hp, phase, is_visible)


func request_camera_shake(intensity: float = 0.35, duration: float = 0.25) -> void:
	camera_shake_requested.emit(intensity, duration)


func report_victory(zones_cleared: int) -> void:
	victory_reached.emit(zones_cleared)


func report_player_inventory(peer_id: int, snapshot: Dictionary) -> void:
	player_inventory_changed.emit(peer_id, snapshot)


func grant_xp(amount: int) -> void:
	for player in get_all_players():
		if player.has_method("gain_xp"):
			player.gain_xp(amount)


func heal_all_players(amount: int) -> void:
	if amount <= 0:
		return
	for player in get_alive_players():
		var hp = player.get_node_or_null("HealthComponent")
		if hp is HealthComponent:
			hp.heal(amount)


func log_event(message: String) -> void:
	combat_event.emit(message)
