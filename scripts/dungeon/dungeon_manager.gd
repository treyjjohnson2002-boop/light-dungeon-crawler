class_name DungeonManager
extends Node
## Drives multi-zone dungeon progression:
## - Spawns zone enemy rosters and tracks room clear state
## - Opens the walk-through ZoneDoor once every enemy in the room is defeated
## - Morphs arena terrain (sinking old pillars & growing new pillars out of the ground)
##   on zone transitions and during the Boss Phase 2 shift.

const RUSHER_SCENE: PackedScene = preload("res://scenes/enemies/rusher_enemy.tscn")
const CULTIST_SCENE: PackedScene = preload("res://scenes/enemies/cultist_enemy.tscn")
const BRUTE_SCENE: PackedScene = preload("res://scenes/enemies/brute_enemy.tscn")
const BOSS_SCENE: PackedScene = preload("res://scenes/enemies/boss_warden.tscn")
const HAZARD_ORB_SCENE: PackedScene = preload("res://scenes/enemies/hazard_orb.tscn")

@export var arena_path: NodePath = NodePath("../Arena")
@export var door_path: NodePath = NodePath("../Arena/ZoneDoor")
@export var terrain_container_path: NodePath = NodePath("../DynamicTerrain")
@export var enemy_container_path: NodePath = NodePath("../Enemies")
@export var loot_container_path: NodePath = NodePath("../Loot")
@export var heal_between_zones: int = 25

var _arena: Node3D
var _zone_door: ZoneDoor
var _terrain_container: Node3D
var _enemy_container: Node3D
var _loot_container: Node3D

var _floor_mat: StandardMaterial3D
var _wall_mat: StandardMaterial3D
var _torches: Array = []

var _active_pillars: Array = []
var _active_hazards: Array = []
var _active_enemies: Array = []
var _active_chest: RewardChest = null
var _total_zone_enemies: int = 0

var _current_zone_index: int = 0
var _floor_loop: int = 1
var _zones_cleared_total: int = 0
var _pending_spawn_timer: float = -1.0
var _pending_zone_data: Dictionary = {}
var _zones: Array = []


func _ready() -> void:
	_arena = get_node_or_null(arena_path) as Node3D
	_zone_door = get_node_or_null(door_path) as ZoneDoor
	_terrain_container = get_node_or_null(terrain_container_path) as Node3D
	_enemy_container = get_node_or_null(enemy_container_path) as Node3D
	_loot_container = get_node_or_null(loot_container_path) as Node3D

	_cache_arena_visuals()
	_build_zone_definitions()

	if _zone_door:
		_zone_door.player_entered_door.connect(_on_player_entered_door)

	call_deferred("_start_zone", 0, true)


func _process(delta: float) -> void:
	if _pending_spawn_timer > 0.0:
		_pending_spawn_timer -= delta
		if _pending_spawn_timer <= 0.0:
			_pending_spawn_timer = -1.0
			_spawn_zone_encounters(_pending_zone_data)


func _cache_arena_visuals() -> void:
	if _arena == null:
		return
	var floor_mesh = _arena.get_node_or_null("Floor/MeshInstance3D")
	if floor_mesh is MeshInstance3D and floor_mesh.mesh and floor_mesh.mesh.surface_get_material(0) is StandardMaterial3D:
		_floor_mat = (floor_mesh.mesh.surface_get_material(0) as StandardMaterial3D).duplicate()
		DungeonTextures.apply_floor_texture(_floor_mat)
		floor_mesh.set_surface_override_material(0, _floor_mat)

	var wall_names: Array = ["WallNorthLeft", "WallNorthRight", "WallSouth", "WallWest", "WallEast"]
	for w_name in wall_names:
		var wall_mesh = _arena.get_node_or_null("%s/MeshInstance3D" % w_name)
		if wall_mesh is MeshInstance3D and wall_mesh.mesh and wall_mesh.mesh.surface_get_material(0) is StandardMaterial3D:
			if _wall_mat == null:
				_wall_mat = (wall_mesh.mesh.surface_get_material(0) as StandardMaterial3D).duplicate()
				DungeonTextures.apply_wall_texture(_wall_mat, 0.48)
			wall_mesh.set_surface_override_material(0, _wall_mat)

	for child in _arena.get_children():
		if child is OmniLight3D:
			_torches.append(child)


func _build_zone_definitions() -> void:
	_zones = [
		{
			"name": "Hall of Awakening",
			"floor_color": Color(0.22, 0.23, 0.27, 1.0),
			"wall_color": Color(0.30, 0.28, 0.33, 1.0),
			"torch_color": Color(1.0, 0.66, 0.32, 1.0),
			"torch_energy": 2.6,
			"pillar_color": Color(0.32, 0.30, 0.36, 1.0),
			"pillar_glow": Color(0.35, 0.82, 1.0, 1.0),
			"is_boss": false,
			"pillars": [
				{"pos": Vector3(-6.0, 0.0, -5.0), "size": Vector3(1.8, 3.4, 1.8)},
				{"pos": Vector3(6.0, 0.0, -5.0), "size": Vector3(1.8, 3.4, 1.8)},
				{"pos": Vector3(-6.0, 0.0, 5.0), "size": Vector3(1.8, 3.4, 1.8)},
				{"pos": Vector3(6.0, 0.0, 5.0), "size": Vector3(1.8, 3.4, 1.8)},
			],
			"hazards": [],
			"enemies": [
				{"type": "rusher", "pos": Vector3(-5.5, 0.2, -8.0)},
				{"type": "rusher", "pos": Vector3(5.5, 0.2, -8.0)},
				{"type": "cultist", "pos": Vector3(0.0, 0.2, -9.0)},
			],
		},
		{
			"name": "Sanctum of Embers",
			"floor_color": Color(0.24, 0.19, 0.19, 1.0),
			"wall_color": Color(0.32, 0.22, 0.22, 1.0),
			"torch_color": Color(1.0, 0.44, 0.18, 1.0),
			"torch_energy": 3.0,
			"pillar_color": Color(0.30, 0.21, 0.20, 1.0),
			"pillar_glow": Color(1.0, 0.42, 0.14, 1.0),
			"is_boss": false,
			"pillars": [
				{"pos": Vector3(-4.2, 0.0, 0.0), "size": Vector3(1.6, 3.2, 3.8)},
				{"pos": Vector3(4.2, 0.0, 0.0), "size": Vector3(1.6, 3.2, 3.8)},
				{"pos": Vector3(-8.5, 0.0, -6.5), "size": Vector3(2.0, 3.8, 2.0)},
				{"pos": Vector3(8.5, 0.0, -6.5), "size": Vector3(2.0, 3.8, 2.0)},
			],
			"hazards": [
				{"pos": Vector3(-5.0, 0.0, 4.2), "offset": Vector3(10.0, 0.0, 0.0), "speed": 1.65},
			],
			"enemies": [
				{"type": "rusher", "pos": Vector3(-8.5, 0.2, -2.0)},
				{"type": "rusher", "pos": Vector3(8.5, 0.2, -2.0)},
				{"type": "cultist", "pos": Vector3(-4.5, 0.2, -9.2)},
				{"type": "cultist", "pos": Vector3(4.5, 0.2, -9.2)},
				{"type": "brute", "pos": Vector3(0.0, 0.2, -6.0)},
			],
		},
		{
			"name": "Gauntlet of Stone",
			"floor_color": Color(0.16, 0.19, 0.26, 1.0),
			"wall_color": Color(0.22, 0.24, 0.34, 1.0),
			"torch_color": Color(0.42, 0.72, 1.0, 1.0),
			"torch_energy": 3.0,
			"pillar_color": Color(0.20, 0.22, 0.32, 1.0),
			"pillar_glow": Color(0.45, 0.85, 1.0, 1.0),
			"is_boss": false,
			"pillars": [
				{"pos": Vector3(0.0, 0.0, 0.5), "size": Vector3(2.4, 4.0, 2.4)},
				{"pos": Vector3(-7.0, 0.0, -4.5), "size": Vector3(1.8, 3.6, 1.8)},
				{"pos": Vector3(7.0, 0.0, -4.5), "size": Vector3(1.8, 3.6, 1.8)},
				{"pos": Vector3(-7.0, 0.0, 4.5), "size": Vector3(1.8, 3.6, 1.8)},
				{"pos": Vector3(7.0, 0.0, 4.5), "size": Vector3(1.8, 3.6, 1.8)},
			],
			"hazards": [],
			"enemies": [
				{"type": "brute", "pos": Vector3(-4.5, 0.2, -5.5)},
				{"type": "brute", "pos": Vector3(4.5, 0.2, -5.5)},
				{"type": "rusher", "pos": Vector3(-9.0, 0.2, 0.0)},
				{"type": "rusher", "pos": Vector3(9.0, 0.2, 0.0)},
				{"type": "cultist", "pos": Vector3(-3.0, 0.2, -9.8)},
				{"type": "cultist", "pos": Vector3(3.0, 0.2, -9.8)},
			],
		},
		{
			"name": "The Shifting Sanctum",
			"floor_color": Color(0.16, 0.13, 0.17, 1.0),
			"wall_color": Color(0.22, 0.16, 0.22, 1.0),
			"torch_color": Color(1.0, 0.30, 0.16, 1.0),
			"torch_energy": 3.4,
			"pillar_color": Color(0.18, 0.15, 0.22, 1.0),
			"pillar_glow": Color(1.0, 0.36, 0.14, 1.0),
			"is_boss": true,
			# Phase 1 boss arena: wide outer ring of 6 tall obsidian pillars
			"pillars": [
				{"pos": Vector3(-8.2, 0.0, -4.5), "size": Vector3(1.9, 4.4, 1.9)},
				{"pos": Vector3(8.2, 0.0, -4.5), "size": Vector3(1.9, 4.4, 1.9)},
				{"pos": Vector3(-8.2, 0.0, 4.5), "size": Vector3(1.9, 4.4, 1.9)},
				{"pos": Vector3(8.2, 0.0, 4.5), "size": Vector3(1.9, 4.4, 1.9)},
				{"pos": Vector3(-3.8, 0.0, -8.5), "size": Vector3(1.9, 4.8, 1.9)},
				{"pos": Vector3(3.8, 0.0, -8.5), "size": Vector3(1.9, 4.8, 1.9)},
			],
			# Phase 2 mid-fight terrain shift: inner cross of molten obelisks for nova cover!
			"phase2_pillars": [
				{"pos": Vector3(-4.6, 0.0, -3.2), "size": Vector3(1.8, 4.6, 1.8)},
				{"pos": Vector3(4.6, 0.0, -3.2), "size": Vector3(1.8, 4.6, 1.8)},
				{"pos": Vector3(-4.6, 0.0, 3.8), "size": Vector3(1.8, 4.6, 1.8)},
				{"pos": Vector3(4.6, 0.0, 3.8), "size": Vector3(1.8, 4.6, 1.8)},
				{"pos": Vector3(0.0, 0.0, -7.8), "size": Vector3(2.4, 5.0, 1.6)},
			],
			"hazards": [],
			"enemies": [
				{"type": "boss_warden", "pos": Vector3(0.0, 0.2, -5.8)},
			],
		},
	]


func _start_zone(zone_idx: int, instant_terrain: bool = false) -> void:
	_current_zone_index = zone_idx
	var zone: Dictionary = _zones[zone_idx]
	var zone_label: String = str(zone["name"])
	if _floor_loop > 1:
		zone_label = "%s (Floor %d)" % [zone_label, _floor_loop]

	_clear_projectiles()
	_clear_hazards()
	_clear_loot()
	_active_enemies.clear()
	_total_zone_enemies = (zone["enemies"] as Array).size()

	_apply_zone_palette(zone)
	_reposition_players_to_entrance()

	if _zone_door:
		var seal_text: String = "SEALED — Defeat The Pillar Warden" if bool(zone["is_boss"]) else "SEALED — Defeat all enemies"
		_zone_door.lock_door(seal_text)

	GameState.report_boss_health("", 0, 1, 1, false)
	GameState.report_zone_changed(zone_idx + 1, _zones.size(), zone_label, _total_zone_enemies)

	_shift_pillars(
		zone["pillars"],
		zone["pillar_color"],
		zone["pillar_glow"],
		instant_terrain
	)

	if instant_terrain:
		_spawn_zone_encounters(zone)
		GameState.log_event("Entered Zone 1: %s — Defeat all enemies to unlock the North Gate!" % zone_label)
	else:
		_pending_zone_data = zone
		_pending_spawn_timer = 0.65
		if bool(zone["is_boss"]):
			GameState.log_event("BOSS ARENA: %s — Pillars rise from the earth!" % zone_label)
		else:
			GameState.log_event("Entered Zone %d: %s — The chamber shifts!" % [zone_idx + 1, zone_label])


func _apply_zone_palette(zone: Dictionary) -> void:
	if _floor_mat:
		_floor_mat.albedo_color = (zone["floor_color"] as Color).lightened(0.18)
	if _wall_mat:
		_wall_mat.albedo_color = (zone["wall_color"] as Color).lightened(0.18)
	for torch in _torches:
		if is_instance_valid(torch) and torch is OmniLight3D:
			torch.light_color = zone["torch_color"]
			torch.light_energy = float(zone["torch_energy"])


func _reposition_players_to_entrance() -> void:
	var players: Array = GameState.get_all_players()
	var count: int = players.size()
	for i in range(count):
		var player = players[i]
		if not is_instance_valid(player) or not (player is CharacterBody3D):
			continue
		var x_offset: float = (float(i) - float(count - 1) * 0.5) * 1.8
		player.global_position = Vector3(x_offset, 0.2, 9.2)
		player.velocity = Vector3.ZERO


func _shift_pillars(layout: Array, stone_color: Color, glow_color: Color, instant: bool = false, warning_delay: float = 0.35) -> void:
	if _terrain_container == null:
		return

	# Sink existing pillars smoothly into the ground
	for old_pillar in _active_pillars:
		if is_instance_valid(old_pillar) and old_pillar is ShiftingPillar:
			if instant:
				old_pillar.queue_free()
			else:
				old_pillar.sink_into_ground(0.75)
	_active_pillars.clear()

	if not instant and not layout.is_empty():
		GameState.request_camera_shake(0.38, 0.75)

	# Grow new pillars out of the ground
	for spec in layout:
		var pillar: ShiftingPillar = ShiftingPillar.new()
		_terrain_container.add_child(pillar)
		pillar.global_position = spec["pos"]
		pillar.configure(spec["size"], stone_color, glow_color)
		if instant:
			pillar.snap_raised()
		else:
			pillar.rise_from_ground(warning_delay, 0.85)
		_active_pillars.append(pillar)


func _spawn_zone_encounters(zone: Dictionary) -> void:
	if _enemy_container == null:
		return

	var hp_mult: float = 1.0 + float(_floor_loop - 1) * 0.35
	var dmg_mult: float = 1.0 + float(_floor_loop - 1) * 0.25

	for h_spec in zone["hazards"]:
		var orb = HAZARD_ORB_SCENE.instantiate()
		_enemy_container.add_child(orb)
		orb.global_position = h_spec["pos"]
		if orb is HazardOrb:
			orb.patrol_offset = h_spec["offset"]
			orb.patrol_speed = float(h_spec["speed"])
		_active_hazards.append(orb)

	for e_spec in zone["enemies"]:
		var scene: PackedScene = _scene_for_enemy_type(str(e_spec["type"]))
		if scene == null:
			continue
		var enemy = scene.instantiate()
		_enemy_container.add_child(enemy)
		enemy.global_position = e_spec["pos"]
		if enemy is EnemyBase:
			if _floor_loop > 1:
				enemy.apply_difficulty_scale(hp_mult, dmg_mult)
			enemy.enemy_died.connect(_on_enemy_died)
			_active_enemies.append(enemy)
		if enemy is BossWarden:
			enemy.phase_changed.connect(_on_boss_phase_changed)

	GameState.report_enemies_remaining(_active_enemies.size(), _total_zone_enemies)


func _scene_for_enemy_type(enemy_type: String) -> PackedScene:
	match enemy_type:
		"rusher":
			return RUSHER_SCENE
		"cultist":
			return CULTIST_SCENE
		"brute":
			return BRUTE_SCENE
		"boss_warden":
			return BOSS_SCENE
		_:
			return RUSHER_SCENE


func _on_enemy_died(enemy: EnemyBase) -> void:
	_spawn_enemy_loot(enemy)
	_active_enemies.erase(enemy)
	var remaining: int = _active_enemies.size()
	GameState.report_enemies_remaining(remaining, _total_zone_enemies)

	if remaining <= 0:
		_on_room_cleared()


func _spawn_enemy_loot(enemy: EnemyBase) -> void:
	if enemy == null or enemy is BossWarden:
		# Boss loot comes dramatically from the Boss Reward Chest!
		return
	var parent_node: Node = _loot_container if _loot_container else get_tree().current_scene
	if parent_node == null:
		return

	var pos: Vector3 = enemy.global_position + Vector3(0.0, 0.55, 0.0)
	var gold_min: int = 8
	var gold_max: int = 16
	var potion_chance: float = 0.35
	var gear_chance: float = 0.22
	var gear_pool: Array = ["tempered_blade", "ember_signet", "fury_elixir"]

	if enemy is BruteEnemy:
		gold_min = 22
		gold_max = 36
		potion_chance = 0.65
		gear_chance = 0.50
		gear_pool = ["crimson_fang", "ember_signet", "guardian_charm", "fury_elixir"]
	elif enemy is CultistEnemy:
		gold_min = 12
		gold_max = 22
		potion_chance = 0.40
		gear_chance = 0.28
		gear_pool = ["ember_signet", "guardian_charm", "fury_elixir", "tempered_blade"]

	# Always drop gold coins
	var gold_drop: LootDrop = LootDrop.new()
	parent_node.add_child(gold_drop)
	gold_drop.global_position = pos
	gold_drop.configure_gold(randi_range(gold_min, gold_max) * _floor_loop)

	# Chance to drop a Health Potion
	if randf() <= potion_chance:
		var pot_drop: LootDrop = LootDrop.new()
		parent_node.add_child(pot_drop)
		pot_drop.global_position = pos
		pot_drop.configure_item("health_potion", 1)

	# Chance to drop weapon, relic, or Fury Elixir
	if randf() <= gear_chance and not gear_pool.is_empty():
		var item_id: String = gear_pool[randi() % gear_pool.size()]
		var gear_drop: LootDrop = LootDrop.new()
		parent_node.add_child(gear_drop)
		gear_drop.global_position = pos
		gear_drop.configure_item(item_id, 1)


func _spawn_boss_reward_chest() -> void:
	var parent_node: Node = _loot_container if _loot_container else get_tree().current_scene
	if parent_node == null:
		return
	_active_chest = RewardChest.new()
	parent_node.add_child(_active_chest)
	_active_chest.global_position = Vector3(0.0, 0.0, -2.5)
	_active_chest.setup(_floor_loop, parent_node)


func _on_boss_phase_changed(new_phase: int) -> void:
	if new_phase != 2:
		return
	var zone: Dictionary = _zones[_current_zone_index]
	if not zone.has("phase2_pillars"):
		return
	# Mid-fight terrain shift: sink outer pillars and erupt molten inner pillars!
	_shift_pillars(
		zone["phase2_pillars"],
		Color(0.24, 0.12, 0.14, 1.0),
		Color(1.0, 0.25, 0.08, 1.0),
		false,
		0.65
	)
	for torch in _torches:
		if is_instance_valid(torch) and torch is OmniLight3D:
			torch.light_color = Color(1.0, 0.18, 0.1, 1.0)
			torch.light_energy = 4.2


func _on_room_cleared() -> void:
	_zones_cleared_total += 1
	_clear_hazards()

	var current_zone: Dictionary = _zones[_current_zone_index]
	var is_last_zone: bool = _current_zone_index >= _zones.size() - 1

	if is_last_zone:
		# Victory! Sink boss pillars, light chamber in gold, and raise the Boss Reward Chest!
		_shift_pillars([], Color.WHITE, Color.GOLD, false)
		for torch in _torches:
			if is_instance_valid(torch) and torch is OmniLight3D:
				torch.light_color = Color(1.0, 0.86, 0.42, 1.0)
				torch.light_energy = 3.6
		_spawn_boss_reward_chest()
		var next_floor_label: String = "Floor %d (Endless)" % (_floor_loop + 1)
		if _zone_door:
			_zone_door.unlock_door(next_floor_label, false, true)
		GameState.report_room_cleared(_current_zone_index + 1, str(current_zone["name"]), next_floor_label)
		GameState.report_victory(_zones_cleared_total)
		GameState.log_event("VICTORY! Open the Boss Reward Chest, then walk through the golden gate for Floor %d!" % (_floor_loop + 1))
	else:
		var next_zone: Dictionary = _zones[_current_zone_index + 1]
		var next_name: String = str(next_zone["name"])
		var is_boss_next: bool = bool(next_zone["is_boss"])
		if _zone_door:
			_zone_door.unlock_door(next_name, is_boss_next, false)
		GameState.report_room_cleared(_current_zone_index + 1, str(current_zone["name"]), next_name)
		GameState.log_event("Room Cleared! Collect your loot, then walk through the open North Gate to %s." % next_name)


func _on_player_entered_door() -> void:
	GameState.heal_all_players(heal_between_zones)
	var next_idx: int = _current_zone_index + 1
	if next_idx >= _zones.size():
		_floor_loop += 1
		next_idx = 0
	_start_zone(next_idx, false)


func _clear_hazards() -> void:
	for h in _active_hazards:
		if is_instance_valid(h):
			h.queue_free()
	_active_hazards.clear()


func _clear_loot() -> void:
	if _active_chest and is_instance_valid(_active_chest):
		_active_chest.queue_free()
	_active_chest = null
	if _loot_container:
		for child in _loot_container.get_children():
			child.queue_free()


func _clear_projectiles() -> void:
	var scene_root = get_tree().current_scene
	if scene_root == null:
		return
	for child in scene_root.get_children():
		if child is Projectile:
			child.queue_free()
