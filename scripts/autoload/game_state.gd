extends Node
## Central registry for active players, difficulty tiers, persistent unlocks, and run signals.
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
signal difficulty_changed(tier: int, info: Dictionary)
signal difficulty_select_requested(newly_unlocked_tier: int, can_continue_gear: bool)
signal run_next_difficulty_chosen(tier: int, keep_gear: bool)

const PROGRESS_PATH: String = "user://dungeon_progress.json"

const DIFFICULTY_TIERS: Array = [
	{
		"tier": 1,
		"name": "Adventurer",
		"color": Color(0.62, 0.92, 1.0, 1.0),
		"hp_mult": 1.0,
		"damage_mult": 1.0,
		"speed_mult": 1.0,
		"reward_mult": 1.0,
		"gear_bonus": 0.0,
		"summary": "Standard dungeon challenge (1.0x Enemy HP & DMG)",
	},
	{
		"tier": 2,
		"name": "Veteran",
		"color": Color(0.45, 0.95, 0.55, 1.0),
		"hp_mult": 1.45,
		"damage_mult": 1.25,
		"speed_mult": 1.1,
		"reward_mult": 1.35,
		"gear_bonus": 0.12,
		"summary": "1.45x HP, 1.25x DMG, +10% Speed | +35% Gold/XP & better gear",
	},
	{
		"tier": 3,
		"name": "Nightmare",
		"color": Color(0.86, 0.48, 1.0, 1.0),
		"hp_mult": 2.0,
		"damage_mult": 1.55,
		"speed_mult": 1.18,
		"reward_mult": 1.75,
		"gear_bonus": 0.24,
		"summary": "2.0x HP, 1.55x DMG, +18% Speed | +75% Gold/XP & Epic drops",
	},
	{
		"tier": 4,
		"name": "Torment",
		"color": Color(1.0, 0.42, 0.22, 1.0),
		"hp_mult": 2.75,
		"damage_mult": 1.95,
		"speed_mult": 1.25,
		"reward_mult": 2.25,
		"gear_bonus": 0.35,
		"summary": "2.75x HP, 1.95x DMG, +25% Speed | 2.25x Gold/XP & max loot",
	},
]

var players: Dictionary = {}
var current_level_index: int = 1
var current_zone_name: String = ""
var current_difficulty_tier: int = 1
var highest_unlocked_difficulty: int = 1
var runs_completed: int = 0


func _ready() -> void:
	_load_progress()


func get_difficulty_info(tier: int = -1) -> Dictionary:
	var t: int = current_difficulty_tier if tier <= 0 else tier
	var idx: int = clampi(t - 1, 0, DIFFICULTY_TIERS.size() - 1)
	return DIFFICULTY_TIERS[idx]


func set_difficulty(tier: int) -> Dictionary:
	var clamped: int = clampi(tier, 1, highest_unlocked_difficulty)
	current_difficulty_tier = clamped
	var info: Dictionary = get_difficulty_info(clamped)
	_save_progress()
	difficulty_changed.emit(clamped, info)
	return info


func record_run_completed() -> int:
	runs_completed += 1
	var newly_unlocked: int = 0
	var next_tier: int = current_difficulty_tier + 1
	if next_tier <= DIFFICULTY_TIERS.size() and next_tier > highest_unlocked_difficulty:
		highest_unlocked_difficulty = next_tier
		newly_unlocked = next_tier
	_save_progress()
	return newly_unlocked


func request_difficulty_select(newly_unlocked_tier: int = 0, can_continue_gear: bool = true) -> void:
	difficulty_select_requested.emit(newly_unlocked_tier, can_continue_gear)


func choose_next_difficulty(tier: int, keep_gear: bool = true) -> void:
	set_difficulty(tier)
	run_next_difficulty_chosen.emit(current_difficulty_tier, keep_gear)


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
	var reward_mult: float = float(get_difficulty_info()["reward_mult"])
	var scaled: int = maxi(1, int(round(amount * reward_mult)))
	for player in get_all_players():
		if player.has_method("gain_xp"):
			player.gain_xp(scaled)


func heal_all_players(amount: int) -> void:
	if amount <= 0:
		return
	for player in get_alive_players():
		var hp = player.get_node_or_null("HealthComponent")
		if hp is HealthComponent:
			hp.heal(amount)


func log_event(message: String) -> void:
	combat_event.emit(message)


func _save_progress() -> void:
	var data: Dictionary = {
		"highest_unlocked_difficulty": highest_unlocked_difficulty,
		"current_difficulty_tier": current_difficulty_tier,
		"runs_completed": runs_completed,
	}
	var f: FileAccess = FileAccess.open(PROGRESS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()


func _load_progress() -> void:
	if not FileAccess.file_exists(PROGRESS_PATH):
		return
	var f: FileAccess = FileAccess.open(PROGRESS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		highest_unlocked_difficulty = clampi(int(parsed.get("highest_unlocked_difficulty", 1)), 1, DIFFICULTY_TIERS.size())
		current_difficulty_tier = clampi(int(parsed.get("current_difficulty_tier", 1)), 1, highest_unlocked_difficulty)
		runs_completed = maxi(0, int(parsed.get("runs_completed", 0)))
