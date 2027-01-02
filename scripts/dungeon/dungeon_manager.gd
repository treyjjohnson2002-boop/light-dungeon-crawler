class_name DungeonManager
extends Node
## Drives 8-room progressive dungeon runs transitioning from Cave Entrance into an Ancient Fortress & Citadel:
## - Seamless preloaded rooms: Room N+1 is prebuilt directly beyond the North Gate with a lit stone hallway
##   so unlocking the gate lets the player walk directly into the next room without teleporting!
## - Expanded randomized theme-authentic layouts (branching caves, gated ruins, multi-room fortresses, grand Boss Keep)
## - Shifting pillar terrain, boss Phase 2 shifts, rebalanced loot drops, Wandering Merchant, and Victory Screen flow.

const RUSHER_SCENE: PackedScene = preload("res://scenes/enemies/rusher_enemy.tscn")
const CULTIST_SCENE: PackedScene = preload("res://scenes/enemies/cultist_enemy.tscn")
const BRUTE_SCENE: PackedScene = preload("res://scenes/enemies/brute_enemy.tscn")
const SPIDER_SCENE: PackedScene = preload("res://scenes/enemies/spider_enemy.tscn")
const SPIDER_NEST_SCENE: PackedScene = preload("res://scenes/enemies/spider_nest.tscn")
const CULTIST_SPAWNER_SCENE: PackedScene = preload("res://scenes/enemies/cultist_spawner.tscn")
const BOSS_SPIDER_SCENE: PackedScene = preload("res://scenes/enemies/boss_spider.tscn")
const BOSS_SERPENT_SCENE: PackedScene = preload("res://scenes/enemies/boss_serpent.tscn")
const BOSS_SKELETON_SCENE: PackedScene = preload("res://scenes/enemies/boss_skeleton.tscn")
const BOSS_SCENE: PackedScene = preload("res://scenes/enemies/boss_warden.tscn")
const BOSS_CULTIST_GOD_SCENE: PackedScene = preload("res://scenes/enemies/boss_cultist_god.tscn")
const HAZARD_ORB_SCENE: PackedScene = preload("res://scenes/enemies/hazard_orb.tscn")
const TRAINING_DUMMY_SCENE: PackedScene = preload("res://scenes/enemies/training_dummy.tscn")

# Boss-milestone difficulty scaling: steps up at every boss fight (5 boss rooms total),
# reaching +100% HP (2.0x), +35% damage, and +12% speed by the final boss (+20% HP / +7% DMG / +2.4% SPD per boss).
const BOSS_PROGRESS_HP_BONUS: float = 1.15
const BOSS_PROGRESS_DMG_BONUS: float = 0.72
const BOSS_PROGRESS_SPD_BONUS: float = 0.12

@export var arena_path: NodePath = NodePath("../Arena")
@export var world_env_path: NodePath = NodePath("../WorldEnvironment")
@export var enemy_container_path: NodePath = NodePath("../Enemies")
@export var loot_container_path: NodePath = NodePath("../Loot")
@export var heal_between_zones: int = 25

var _arena: Node3D
var _world_env: WorldEnvironment
var _enemy_container: Node3D
var _loot_container: Node3D

var _current_chunk: DungeonRoomChunk = null
var _preloaded_chunk: DungeonRoomChunk = null
var _retiring_chunks: Array = [] # Array of {"node": DungeonRoomChunk, "timer": float}

var _active_hazards: Array = []
var _active_enemies: Array = []
var _active_nests: Array = []
var _training_dummies: Array = []
var _sealed_rooms: Dictionary = {}
var _active_chest: RewardChest = null
var _active_merchant: DungeonMerchant = null
var _total_zone_enemies: int = 0

var _current_zone_index: int = 0
var _floor_loop: int = 1
var _zones_cleared_total: int = 0
var _last_newly_unlocked_tier: int = 0
var _room_cleared: bool = false
var _current_round: int = 1
var _total_rounds: int = 3
var _round1_base_count: int = 4
var _pending_round_timer: float = -1.0
var _bosses_killed_this_run: int = 0
var _pending_spawn_timer: float = -1.0
var _pending_zone_data: Dictionary = {}
var _zones: Array = []


func _ready() -> void:
	add_to_group("dungeon_manager")
	_arena = get_node_or_null(arena_path) as Node3D
	_world_env = get_node_or_null(world_env_path) as WorldEnvironment
	_enemy_container = get_node_or_null(enemy_container_path) as Node3D
	_loot_container = get_node_or_null(loot_container_path) as Node3D

	_clear_legacy_arena_nodes()
	_build_zone_definitions()

	if not GameState.carried_run_state.is_empty():
		_floor_loop = maxi(1, int(GameState.carried_run_state.get("floor_loop", 1)))
	GameState.current_run_loop = _floor_loop

	GameState.run_next_difficulty_chosen.connect(_on_next_difficulty_chosen)
	GameState.victory_menu_requested.connect(_on_victory_menu_requested)
	GameState.visual_settings_changed.connect(_apply_brightness)
	_apply_brightness()
	call_deferred("_start_fresh_run", 0)


func _process(delta: float) -> void:
	if _pending_spawn_timer > 0.0:
		_pending_spawn_timer -= delta
		if _pending_spawn_timer <= 0.0:
			_pending_spawn_timer = -1.0
			_spawn_zone_encounters(_pending_zone_data)

	if _pending_round_timer > 0.0:
		_pending_round_timer -= delta
		if _pending_round_timer <= 0.0:
			_pending_round_timer = -1.0
			_spawn_next_round_wave()

	if not _retiring_chunks.is_empty():
		var remaining: Array = []
		for entry in _retiring_chunks:
			var t: float = float(entry["timer"]) - delta
			var node: Node = entry["node"]
			if t <= 0.0:
				if is_instance_valid(node):
					node.queue_free()
			else:
				entry["timer"] = t
				remaining.append(entry)
		_retiring_chunks = remaining


func _clear_legacy_arena_nodes() -> void:
	if _arena == null:
		return
	for child in _arena.get_children():
		child.queue_free()


func _build_zone_definitions() -> void:
	if GameState.training_grounds_active:
		_zones = [
			{
				"name": "Proving Grounds — Weapon & Element Range",
				"theme": "fortress",
				"layout_style": "training_grounds",
				"base_size": Vector2(36.0, 36.0),
				"wall_height": 6.4,
				"floor_color": Color(0.32, 0.30, 0.27, 1.0),
				"wall_color": Color(0.38, 0.34, 0.30, 1.0),
				"torch_color": Color(1.0, 0.80, 0.48, 1.0),
				"torch_energy": 3.0,
				"fog_color": Color(0.14, 0.16, 0.20, 1.0),
				"pillar_color": Color(0.36, 0.32, 0.28, 1.0),
				"pillar_glow": Color(1.0, 0.82, 0.36, 1.0),
				"is_boss": false,
				"is_training_grounds": true,
				"pillars": [],
				"hazards": [],
				"enemies": [],
			}
		]
		return

	if GameState.selected_dungeon_id != "whispering_depths":
		var custom_zones: Array = DungeonCatalogZones.build_zones(GameState.selected_dungeon_id)
		if not custom_zones.is_empty():
			_zones = _enforce_three_rooms_per_boss_and_randomize(custom_zones)
			return

	# 13-room 5-Act progressive journey:
	# Act I (Caves) -> Broodmother Arachna
	# Act II (Sunken Ruins) -> Ophidius the Abyssal Serpent
	# Act III (Outer Fortress) -> Lord Marrow, Bone Colossus
	# Act IV (Inner Citadel) -> The Pillar Warden
	# Act V (Cultist Sanctum Finale) -> Azaroth, the Cultist God (with Shield Ritual Obelisk spawners!)
	_zones = [
		# --- ACT I: CAVES ---
		{
			"name": "Cave Entrance: Whispering Mouth",
			"theme": "cave",
			"base_size": Vector2(32.0, 44.0),
			"wall_height": 6.2,
			"floor_color": Color(0.24, 0.25, 0.21, 1.0),
			"wall_color": Color(0.32, 0.29, 0.25, 1.0),
			"torch_color": Color(1.0, 0.72, 0.38, 1.0),
			"torch_energy": 2.7,
			"fog_color": Color(0.10, 0.13, 0.15, 1.0),
			"pillar_color": Color(0.30, 0.28, 0.24, 1.0),
			"pillar_glow": Color(0.42, 0.88, 1.0, 1.0),
			"is_boss": false,
			"pillars": [],
			"hazards": [],
			"enemies": [
				{"type": "rusher", "variant": "base", "pos": Vector3(-5.5, 0.2, -5.8)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(5.5, 0.2, -5.8)},
				{"type": "rusher", "variant": "base", "pos": Vector3(0.0, 0.2, -4.0)},
				{"type": "spider", "variant": "venomfang", "pos": Vector3(-3.2, 0.2, -8.0)},
				{"type": "spider", "variant": "base", "pos": Vector3(3.2, 0.2, -8.0)},
				{"type": "cultist", "variant": "plague", "pos": Vector3(-4.0, 0.2, -10.2)},
				{"type": "cultist", "variant": "base", "pos": Vector3(4.0, 0.2, -10.2)},
			],
		},
		{
			"name": "Deep Cavern: Crystal Grotto",
			"theme": "cave",
			"base_size": Vector2(34.0, 46.0),
			"wall_height": 6.6,
			"floor_color": Color(0.18, 0.24, 0.23, 1.0),
			"wall_color": Color(0.24, 0.30, 0.29, 1.0),
			"torch_color": Color(0.46, 0.96, 0.72, 1.0),
			"torch_energy": 2.9,
			"fog_color": Color(0.07, 0.14, 0.14, 1.0),
			"pillar_color": Color(0.22, 0.30, 0.28, 1.0),
			"pillar_glow": Color(0.38, 0.96, 0.76, 1.0),
			"is_boss": false,
			"pillars": [],
			"hazards": [],
			"enemies": [
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(-9.2, 0.2, -4.8)},
				{"type": "rusher", "variant": "ashen", "pos": Vector3(9.2, 0.2, -4.8)},
				{"type": "rusher", "variant": "base", "pos": Vector3(0.0, 0.2, -3.2)},
				{"type": "spider", "variant": "venomfang", "pos": Vector3(-3.8, 0.2, -6.2)},
				{"type": "spider", "variant": "cinder", "pos": Vector3(3.8, 0.2, -6.2)},
				{"type": "spider_nest", "variant": "poison", "pos": Vector3(-6.4, 0.0, -9.8)},
				{"type": "spider_nest", "variant": "normal", "pos": Vector3(6.4, 0.0, -9.8)},
				{"type": "cultist", "variant": "plague", "pos": Vector3(-5.8, 0.2, -7.8)},
				{"type": "cultist", "variant": "storm", "pos": Vector3(5.8, 0.2, -7.8)},
				{"type": "brute", "variant": "base", "pos": Vector3(0.0, 0.2, -8.5)},
			],
		},
		{
			"name": "Brood Hollow: Arachna's Lair",
			"theme": "cave",
			"boss_theme": "spider",
			"boss_name": "Broodmother Arachna",
			"base_size": Vector2(38.0, 36.0),
			"wall_height": 7.6,
			"floor_color": Color(0.14, 0.20, 0.15, 1.0),
			"wall_color": Color(0.20, 0.26, 0.20, 1.0),
			"torch_color": Color(0.44, 1.0, 0.36, 1.0),
			"torch_energy": 3.2,
			"fog_color": Color(0.06, 0.13, 0.08, 1.0),
			"pillar_color": Color(0.20, 0.25, 0.19, 1.0),
			"pillar_glow": Color(0.36, 1.0, 0.28, 1.0),
			"phase2_torch": Color(0.55, 1.0, 0.20, 1.0),
			"phase2_glow": Color(0.44, 1.0, 0.18, 1.0),
			"is_boss": true,
			"pillars": [
				{"pos": Vector3(-10.5, 0.0, -5.5), "size": Vector3(2.0, 4.8, 2.0)},
				{"pos": Vector3(10.5, 0.0, -5.5), "size": Vector3(2.0, 4.8, 2.0)},
				{"pos": Vector3(-10.5, 0.0, 5.5), "size": Vector3(2.0, 4.8, 2.0)},
				{"pos": Vector3(10.5, 0.0, 5.5), "size": Vector3(2.0, 4.8, 2.0)},
			],
			"phase2_pillars": [
				{"pos": Vector3(-6.2, 0.0, -3.5), "size": Vector3(1.9, 5.0, 1.9)},
				{"pos": Vector3(6.2, 0.0, -3.5), "size": Vector3(1.9, 5.0, 1.9)},
				{"pos": Vector3(0.0, 0.0, 6.2), "size": Vector3(2.1, 4.8, 2.1)},
			],
			"hazards": [],
			"enemies": [
				{"type": "boss_spider", "pos": Vector3(0.0, 0.2, -7.4)},
				{"type": "spider", "variant": "venomfang", "pos": Vector3(-6.2, 0.2, -5.0)},
				{"type": "spider", "variant": "venomfang", "pos": Vector3(6.2, 0.2, -5.0)},
			],
		},
		# --- ACT II: SUNKEN RUINS ---
		{
			"name": "Sunken Ruins: Timber Causeway",
			"theme": "ruins",
			"base_size": Vector2(35.0, 36.0),
			"wall_height": 6.6,
			"floor_color": Color(0.25, 0.21, 0.18, 1.0),
			"wall_color": Color(0.33, 0.26, 0.22, 1.0),
			"torch_color": Color(1.0, 0.54, 0.22, 1.0),
			"torch_energy": 3.0,
			"fog_color": Color(0.14, 0.10, 0.08, 1.0),
			"pillar_color": Color(0.30, 0.24, 0.20, 1.0),
			"pillar_glow": Color(1.0, 0.56, 0.20, 1.0),
			"is_boss": false,
			"pillars": [],
			"hazards": [
				{"pos": Vector3(-5.0, 0.0, 1.5), "offset": Vector3(10.0, 0.0, 0.0), "speed": 1.65},
			],
			"enemies": [
				{"type": "rusher", "variant": "ashen", "pos": Vector3(-6.2, 0.2, -4.0)},
				{"type": "rusher", "variant": "base", "pos": Vector3(6.2, 0.2, -4.0)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(-3.0, 0.2, -2.5)},
				{"type": "rusher", "variant": "ashen", "pos": Vector3(3.0, 0.2, -2.5)},
				{"type": "cultist", "variant": "storm", "pos": Vector3(-5.2, 0.2, -10.0)},
				{"type": "cultist", "variant": "base", "pos": Vector3(5.2, 0.2, -10.0)},
				{"type": "cultist", "variant": "plague", "pos": Vector3(0.0, 0.2, -11.4)},
				{"type": "brute", "variant": "glacier", "pos": Vector3(-3.2, 0.2, -7.2)},
				{"type": "brute", "variant": "base", "pos": Vector3(3.2, 0.2, -7.2)},
			],
		},
		{
			"name": "Sunken Ruins: Fallen Gatehouse",
			"theme": "ruins",
			"base_size": Vector2(36.0, 37.0),
			"wall_height": 6.8,
			"floor_color": Color(0.25, 0.22, 0.18, 1.0),
			"wall_color": Color(0.34, 0.28, 0.23, 1.0),
			"torch_color": Color(1.0, 0.64, 0.22, 1.0),
			"torch_energy": 3.1,
			"fog_color": Color(0.15, 0.11, 0.08, 1.0),
			"pillar_color": Color(0.32, 0.26, 0.22, 1.0),
			"pillar_glow": Color(1.0, 0.68, 0.24, 1.0),
			"is_boss": false,
			"pillars": [],
			"hazards": [
				{"pos": Vector3(0.0, 0.0, -5.0), "offset": Vector3(0.0, 0.0, 10.0), "speed": 1.5},
			],
			"enemies": [
				{"type": "brute", "variant": "glacier", "pos": Vector3(-4.8, 0.2, -5.8)},
				{"type": "brute", "variant": "stormforged", "pos": Vector3(4.8, 0.2, -5.8)},
				{"type": "rusher", "variant": "ashen", "pos": Vector3(-7.6, 0.2, -3.2)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(7.6, 0.2, -3.2)},
				{"type": "spider", "variant": "cinder", "pos": Vector3(0.0, 0.2, -4.4)},
				{"type": "cultist", "variant": "plague", "pos": Vector3(-8.8, 0.2, -9.0)},
				{"type": "cultist", "variant": "storm", "pos": Vector3(8.8, 0.2, -9.0)},
				{"type": "cultist", "variant": "base", "pos": Vector3(0.0, 0.2, -11.6)},
				{"type": "spider_nest", "variant": "fire", "pos": Vector3(-5.0, 0.0, -10.2)},
				{"type": "spider_nest", "variant": "poison", "pos": Vector3(5.0, 0.0, -10.2)},
			],
		},
		{
			"name": "Sunken Sanctum: Serpent's Basin",
			"theme": "ruins",
			"boss_theme": "serpent",
			"boss_name": "Ophidius the Abyssal Serpent",
			"base_size": Vector2(40.0, 38.0),
			"wall_height": 7.8,
			"floor_color": Color(0.14, 0.24, 0.23, 1.0),
			"wall_color": Color(0.19, 0.30, 0.27, 1.0),
			"torch_color": Color(0.28, 0.96, 0.78, 1.0),
			"torch_energy": 3.3,
			"fog_color": Color(0.06, 0.14, 0.14, 1.0),
			"pillar_color": Color(0.17, 0.30, 0.27, 1.0),
			"pillar_glow": Color(0.24, 0.96, 0.76, 1.0),
			"phase2_torch": Color(0.22, 1.0, 0.90, 1.0),
			"phase2_glow": Color(0.22, 1.0, 0.88, 1.0),
			"is_boss": true,
			"pillars": [
				{"pos": Vector3(-11.2, 0.0, -6.0), "size": Vector3(2.1, 5.2, 2.1)},
				{"pos": Vector3(11.2, 0.0, -6.0), "size": Vector3(2.1, 5.2, 2.1)},
				{"pos": Vector3(-11.2, 0.0, 6.0), "size": Vector3(2.1, 5.2, 2.1)},
				{"pos": Vector3(11.2, 0.0, 6.0), "size": Vector3(2.1, 5.2, 2.1)},
			],
			"phase2_pillars": [
				{"pos": Vector3(-7.0, 0.0, -4.8), "size": Vector3(2.0, 5.4, 2.0)},
				{"pos": Vector3(7.0, 0.0, -4.8), "size": Vector3(2.0, 5.4, 2.0)},
				{"pos": Vector3(-7.0, 0.0, 4.8), "size": Vector3(2.0, 5.4, 2.0)},
				{"pos": Vector3(7.0, 0.0, 4.8), "size": Vector3(2.0, 5.4, 2.0)},
			],
			"hazards": [],
			"enemies": [
				{"type": "boss_serpent", "pos": Vector3(0.0, 0.2, -7.8)},
				{"type": "cultist", "variant": "plague", "pos": Vector3(-7.5, 0.2, -5.8)},
				{"type": "cultist", "variant": "plague", "pos": Vector3(7.5, 0.2, -5.8)},
			],
		},
		# --- ACT III: OUTER FORTRESS ---
		{
			"name": "Outer Fortress: Iron Bastion",
			"theme": "fortress",
			"base_size": Vector2(38.0, 38.0),
			"wall_height": 7.0,
			"floor_color": Color(0.18, 0.21, 0.27, 1.0),
			"wall_color": Color(0.24, 0.28, 0.35, 1.0),
			"torch_color": Color(0.52, 0.84, 1.0, 1.0),
			"torch_energy": 3.1,
			"fog_color": Color(0.08, 0.12, 0.18, 1.0),
			"pillar_color": Color(0.24, 0.28, 0.36, 1.0),
			"pillar_glow": Color(0.45, 0.88, 1.0, 1.0),
			"is_boss": false,
			"pillars": [],
			"hazards": [],
			"enemies": [
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(-7.5, 0.2, -2.0)},
				{"type": "rusher", "variant": "ashen", "pos": Vector3(7.5, 0.2, -2.0)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(-4.0, 0.2, -4.0)},
				{"type": "rusher", "variant": "base", "pos": Vector3(4.0, 0.2, -4.0)},
				{"type": "spider", "variant": "venomfang", "pos": Vector3(-2.5, 0.2, -6.2)},
				{"type": "spider", "variant": "cinder", "pos": Vector3(2.5, 0.2, -6.2)},
				{"type": "cultist", "variant": "storm", "pos": Vector3(-6.2, 0.2, -8.8)},
				{"type": "cultist", "variant": "plague", "pos": Vector3(6.2, 0.2, -8.8)},
				{"type": "brute", "variant": "glacier", "pos": Vector3(-3.0, 0.2, -1.2)},
				{"type": "brute", "variant": "stormforged", "pos": Vector3(3.0, 0.2, -1.2)},
				{"type": "spider_nest", "variant": "poison", "pos": Vector3(0.0, 0.0, -10.5)},
			],
		},
		{
			"name": "Outer Fortress: Hall of Banners",
			"theme": "fortress",
			"base_size": Vector2(39.0, 40.0),
			"wall_height": 7.2,
			"floor_color": Color(0.21, 0.18, 0.26, 1.0),
			"wall_color": Color(0.28, 0.24, 0.34, 1.0),
			"torch_color": Color(0.88, 0.56, 1.0, 1.0),
			"torch_energy": 3.2,
			"fog_color": Color(0.11, 0.09, 0.16, 1.0),
			"pillar_color": Color(0.25, 0.21, 0.32, 1.0),
			"pillar_glow": Color(0.84, 0.48, 1.0, 1.0),
			"is_boss": false,
			"pillars": [],
			"hazards": [
				{"pos": Vector3(-6.2, 0.0, 0.0), "offset": Vector3(12.4, 0.0, 0.0), "speed": 1.8},
				{"pos": Vector3(6.2, 0.0, 7.2), "offset": Vector3(-12.4, 0.0, 0.0), "speed": 1.8},
			],
			"enemies": [
				{"type": "spider_nest", "variant": "poison", "pos": Vector3(-8.2, 0.0, -9.2)},
				{"type": "spider_nest", "variant": "fire", "pos": Vector3(8.2, 0.0, -9.2)},
				{"type": "cultist_spawner", "pos": Vector3(0.0, 0.0, -11.0)},
				{"type": "rusher", "variant": "ashen", "pos": Vector3(-4.2, 0.2, -5.8)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(4.2, 0.2, -5.8)},
				{"type": "rusher", "variant": "ashen", "pos": Vector3(0.0, 0.2, -3.5)},
				{"type": "brute", "variant": "stormforged", "pos": Vector3(-6.4, 0.2, -2.5)},
				{"type": "brute", "variant": "glacier", "pos": Vector3(6.4, 0.2, -2.5)},
				{"type": "brute", "variant": "base", "pos": Vector3(0.0, 0.2, -7.2)},
				{"type": "cultist", "variant": "storm", "pos": Vector3(-3.2, 0.2, -11.4)},
				{"type": "cultist", "variant": "plague", "pos": Vector3(3.2, 0.2, -11.4)},
			],
		},
		{
			"name": "The Ossuary: Throne of Marrow",
			"theme": "fortress",
			"boss_theme": "skeleton",
			"boss_name": "Lord Marrow, Bone Colossus",
			"base_size": Vector2(40.0, 38.0),
			"wall_height": 8.0,
			"floor_color": Color(0.16, 0.20, 0.25, 1.0),
			"wall_color": Color(0.22, 0.26, 0.32, 1.0),
			"torch_color": Color(0.45, 0.88, 1.0, 1.0),
			"torch_energy": 3.4,
			"fog_color": Color(0.07, 0.12, 0.17, 1.0),
			"pillar_color": Color(0.26, 0.28, 0.34, 1.0),
			"pillar_glow": Color(0.42, 0.90, 1.0, 1.0),
			"phase2_torch": Color(0.36, 0.94, 1.0, 1.0),
			"phase2_glow": Color(0.46, 0.95, 1.0, 1.0),
			"is_boss": true,
			"pillars": [
				{"pos": Vector3(-11.0, 0.0, -6.4), "size": Vector3(2.2, 5.4, 2.2)},
				{"pos": Vector3(11.0, 0.0, -6.4), "size": Vector3(2.2, 5.4, 2.2)},
				{"pos": Vector3(-11.0, 0.0, 6.4), "size": Vector3(2.2, 5.4, 2.2)},
				{"pos": Vector3(11.0, 0.0, 6.4), "size": Vector3(2.2, 5.4, 2.2)},
			],
			"phase2_pillars": [
				{"pos": Vector3(-6.5, 0.0, -4.6), "size": Vector3(2.1, 5.6, 2.1)},
				{"pos": Vector3(6.5, 0.0, -4.6), "size": Vector3(2.1, 5.6, 2.1)},
				{"pos": Vector3(-6.5, 0.0, 5.2), "size": Vector3(2.1, 5.6, 2.1)},
				{"pos": Vector3(6.5, 0.0, 5.2), "size": Vector3(2.1, 5.6, 2.1)},
			],
			"hazards": [],
			"enemies": [
				{"type": "boss_skeleton", "pos": Vector3(0.0, 0.2, -7.8)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(-6.8, 0.2, -5.2)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(6.8, 0.2, -5.2)},
			],
		},
		# --- ACT IV: INNER CITADEL ---
		{
			"name": "Inner Citadel: Obsidian Antechamber",
			"theme": "citadel",
			"base_size": Vector2(40.0, 39.0),
			"wall_height": 7.6,
			"floor_color": Color(0.18, 0.16, 0.22, 1.0),
			"wall_color": Color(0.24, 0.19, 0.27, 1.0),
			"torch_color": Color(1.0, 0.42, 0.36, 1.0),
			"torch_energy": 3.3,
			"fog_color": Color(0.14, 0.08, 0.12, 1.0),
			"pillar_color": Color(0.21, 0.17, 0.25, 1.0),
			"pillar_glow": Color(1.0, 0.38, 0.42, 1.0),
			"is_boss": false,
			"pillars": [],
			"hazards": [],
			"enemies": [
				{"type": "brute", "variant": "stormforged", "pos": Vector3(-4.2, 0.2, -4.2)},
				{"type": "brute", "variant": "glacier", "pos": Vector3(4.2, 0.2, -4.2)},
				{"type": "brute", "variant": "stormforged", "pos": Vector3(0.0, 0.2, -1.6)},
				{"type": "rusher", "variant": "ashen", "pos": Vector3(-10.2, 0.2, -3.2)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(10.2, 0.2, -3.2)},
				{"type": "rusher", "variant": "ashen", "pos": Vector3(-6.4, 0.2, -1.2)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(6.4, 0.2, -1.2)},
				{"type": "cultist", "variant": "storm", "pos": Vector3(-9.6, 0.2, -8.6)},
				{"type": "cultist", "variant": "plague", "pos": Vector3(9.6, 0.2, -8.6)},
				{"type": "spider_nest", "variant": "fire", "pos": Vector3(-4.5, 0.0, -9.5)},
				{"type": "cultist_spawner", "pos": Vector3(4.5, 0.0, -9.5)},
			],
		},
		{
			"name": "Inner Citadel: The Warden's Keep",
			"theme": "citadel",
			"boss_theme": "warden",
			"boss_name": "The Pillar Warden",
			"base_size": Vector2(40.0, 38.0),
			"wall_height": 8.4,
			"floor_color": Color(0.16, 0.13, 0.17, 1.0),
			"wall_color": Color(0.22, 0.16, 0.22, 1.0),
			"torch_color": Color(1.0, 0.34, 0.18, 1.0),
			"torch_energy": 3.6,
			"fog_color": Color(0.15, 0.07, 0.08, 1.0),
			"pillar_color": Color(0.18, 0.15, 0.22, 1.0),
			"pillar_glow": Color(1.0, 0.38, 0.16, 1.0),
			"phase2_torch": Color(1.0, 0.18, 0.10, 1.0),
			"phase2_glow": Color(1.0, 0.25, 0.08, 1.0),
			"is_boss": true,
			"pillars": [
				{"pos": Vector3(-11.4, 0.0, -6.4), "size": Vector3(2.2, 5.4, 2.2)},
				{"pos": Vector3(11.4, 0.0, -6.4), "size": Vector3(2.2, 5.4, 2.2)},
				{"pos": Vector3(-11.4, 0.0, 6.4), "size": Vector3(2.2, 5.4, 2.2)},
				{"pos": Vector3(11.4, 0.0, 6.4), "size": Vector3(2.2, 5.4, 2.2)},
				{"pos": Vector3(-5.6, 0.0, -12.0), "size": Vector3(2.2, 5.8, 2.2)},
				{"pos": Vector3(5.6, 0.0, -12.0), "size": Vector3(2.2, 5.8, 2.2)},
			],
			"phase2_pillars": [
				{"pos": Vector3(-6.4, 0.0, -4.6), "size": Vector3(2.1, 5.6, 2.1)},
				{"pos": Vector3(6.4, 0.0, -4.6), "size": Vector3(2.1, 5.6, 2.1)},
				{"pos": Vector3(-6.4, 0.0, 5.2), "size": Vector3(2.1, 5.6, 2.1)},
				{"pos": Vector3(6.4, 0.0, 5.2), "size": Vector3(2.1, 5.6, 2.1)},
				{"pos": Vector3(0.0, 0.0, -10.8), "size": Vector3(2.8, 6.0, 2.0)},
			],
			"hazards": [],
			"enemies": [
				{"type": "boss_warden", "pos": Vector3(0.0, 0.2, -7.8)},
				{"type": "cultist", "variant": "storm", "pos": Vector3(-8.2, 0.2, -5.0)},
				{"type": "cultist", "variant": "plague", "pos": Vector3(8.2, 0.2, -5.0)},
			],
		},
		# --- ACT V: THE CULTIST SANCTUM (FINALE) ---
		{
			"name": "Cultist Sanctum: Hall of Whispers",
			"theme": "citadel",
			"base_size": Vector2(40.0, 40.0),
			"wall_height": 8.0,
			"floor_color": Color(0.16, 0.11, 0.22, 1.0),
			"wall_color": Color(0.22, 0.14, 0.30, 1.0),
			"torch_color": Color(0.88, 0.36, 1.0, 1.0),
			"torch_energy": 3.5,
			"fog_color": Color(0.11, 0.06, 0.16, 1.0),
			"pillar_color": Color(0.20, 0.13, 0.28, 1.0),
			"pillar_glow": Color(0.86, 0.34, 1.0, 1.0),
			"is_boss": false,
			"pillars": [],
			"hazards": [],
			"enemies": [
				{"type": "cultist_spawner", "pos": Vector3(-9.2, 0.0, -9.2)},
				{"type": "cultist_spawner", "pos": Vector3(9.2, 0.0, -9.2)},
				{"type": "cultist_spawner", "pos": Vector3(0.0, 0.0, -11.5)},
				{"type": "cultist", "variant": "storm", "pos": Vector3(-5.0, 0.2, -5.5)},
				{"type": "cultist", "variant": "plague", "pos": Vector3(5.0, 0.2, -5.5)},
				{"type": "cultist", "variant": "base", "pos": Vector3(0.0, 0.2, -7.2)},
				{"type": "brute", "variant": "stormforged", "pos": Vector3(-3.6, 0.2, -2.8)},
				{"type": "brute", "variant": "glacier", "pos": Vector3(3.6, 0.2, -2.8)},
				{"type": "rusher", "variant": "ashen", "pos": Vector3(-8.0, 0.2, -1.5)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(8.0, 0.2, -1.5)},
				{"type": "rusher", "variant": "ashen", "pos": Vector3(-4.0, 0.2, 0.5)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(4.0, 0.2, 0.5)},
			],
		},
		{
			"name": "The Void Altar: Throne of Azaroth",
			"theme": "citadel",
			"boss_theme": "cultist_god",
			"boss_name": "Azaroth, the Cultist God",
			"base_size": Vector2(42.0, 40.0),
			"wall_height": 8.8,
			"floor_color": Color(0.13, 0.08, 0.18, 1.0),
			"wall_color": Color(0.19, 0.11, 0.25, 1.0),
			"torch_color": Color(0.86, 0.28, 1.0, 1.0),
			"torch_energy": 3.8,
			"fog_color": Color(0.10, 0.04, 0.14, 1.0),
			"pillar_color": Color(0.16, 0.10, 0.23, 1.0),
			"pillar_glow": Color(0.88, 0.30, 1.0, 1.0),
			"phase2_torch": Color(1.0, 0.20, 0.62, 1.0),
			"phase2_glow": Color(1.0, 0.22, 0.72, 1.0),
			"is_boss": true,
			"pillars": [
				{"pos": Vector3(-12.5, 0.0, -8.2), "size": Vector3(2.2, 5.8, 2.2)},
				{"pos": Vector3(12.5, 0.0, -8.2), "size": Vector3(2.2, 5.8, 2.2)},
				{"pos": Vector3(-12.5, 0.0, 8.2), "size": Vector3(2.2, 5.8, 2.2)},
				{"pos": Vector3(12.5, 0.0, 8.2), "size": Vector3(2.2, 5.8, 2.2)},
			],
			"phase2_pillars": [
				{"pos": Vector3(-6.8, 0.0, -5.2), "size": Vector3(2.0, 6.0, 2.0)},
				{"pos": Vector3(6.8, 0.0, -5.2), "size": Vector3(2.0, 6.0, 2.0)},
				{"pos": Vector3(-6.8, 0.0, 5.2), "size": Vector3(2.0, 6.0, 2.0)},
				{"pos": Vector3(6.8, 0.0, 5.2), "size": Vector3(2.0, 6.0, 2.0)},
			],
			"hazards": [],
			"enemies": [
				{"type": "boss_cultist_god", "pos": Vector3(0.0, 0.2, -8.5)},
			],
		},
	]
	_zones = _enforce_three_rooms_per_boss_and_randomize(_zones)


## Enforces the rule: EVERY map has a Boss Room after every 3 non-boss rooms,
## and EVERY boss besides the map's designated Final Boss is randomized!
func _enforce_three_rooms_per_boss_and_randomize(raw_zones: Array) -> Array:
	var non_boss: Array = []
	var final_boss_zone: Dictionary = {}
	for z in raw_zones:
		if bool(z.get("is_boss", false)):
			final_boss_zone = (z as Dictionary).duplicate(true)
		else:
			non_boss.append((z as Dictionary).duplicate(true))

	if non_boss.is_empty() or final_boss_zone.is_empty():
		return raw_zones

	# Ensure non_boss count is a clean multiple of 3 (min 6 so every map has at least 1 randomized mid-boss + final boss)
	var target_non_boss: int = maxi(6, int(ceil(float(non_boss.size()) / 3.0)) * 3)
	if target_non_boss > 9:
		target_non_boss = 9
	while non_boss.size() < target_non_boss:
		var clone_z: Dictionary = (non_boss[non_boss.size() - 1] as Dictionary).duplicate(true)
		clone_z["name"] = str(clone_z["name"]) + " — Deep Wing"
		non_boss.append(clone_z)
	while non_boss.size() > target_non_boss:
		non_boss.pop_back()

	# Identify the map's designated final boss type so we never duplicate it as a mid-boss
	var final_boss_type: String = "boss_cultist_god"
	for e in final_boss_zone.get("enemies", []):
		var et: String = str(e.get("type", ""))
		if et.begins_with("boss_"):
			final_boss_type = et
			break

	# Build shuffled pool of randomized mid-bosses (includes the 2 new bosses!)
	var random_boss_pool: Array = [
		{"type": "boss_spider", "theme_key": "spider", "name": "Broodmother Arachna", "room": "Ambush Lair: Brood Hollow", "col": Color(0.36, 0.98, 0.42, 1.0)},
		{"type": "boss_serpent", "theme_key": "serpent", "name": "Ophidius the Abyssal Serpent", "room": "Sunken Basin: Serpent's Den", "col": Color(0.24, 0.94, 0.78, 1.0)},
		{"type": "boss_skeleton", "theme_key": "skeleton", "name": "Lord Marrow, Bone Colossus", "room": "Ossuary Throne: Hall of Marrow", "col": Color(0.52, 0.88, 1.0, 1.0)},
		{"type": "boss_warden", "theme_key": "warden", "name": "The Pillar Warden", "room": "Obsidian Keep: Warden's Bastion", "col": Color(1.0, 0.44, 0.18, 1.0)},
		{"type": "boss_frost_monarch", "theme_key": "frost_monarch", "name": "Glacius, the Frost Sovereign", "room": "Rime Sanctum: Frost Throne", "col": Color(0.46, 0.94, 1.0, 1.0)},
		{"type": "boss_forge_titan", "theme_key": "forge_titan", "name": "Ignis, the Forge Titan", "room": "Slag Arena: Crucible Heart", "col": Color(1.0, 0.46, 0.14, 1.0)},
		{"type": "boss_briar_archon", "theme_key": "briar_archon", "name": "Sylvaris, the Briar Archon", "room": "Briar Sanctum: Archon's Grove", "col": Color(0.34, 0.98, 0.48, 1.0)},
		{"type": "boss_void_reaper", "theme_key": "cultist_god", "name": "Malakor, the Void Reaper", "room": "Rift Chamber: Reaper's Abyss", "col": Color(0.76, 0.18, 1.0, 1.0)},
		{"type": "boss_storm_chimera", "theme_key": "warden", "name": "Voltaris, the Storm Colossus", "room": "Tempest Arena: Storm Foundry", "col": Color(0.68, 0.34, 1.0, 1.0)},
	]
	var filtered_pool: Array = []
	for b_info in random_boss_pool:
		if str(b_info["type"]) != final_boss_type:
			filtered_pool.append(b_info)
	filtered_pool.shuffle()

	var result: Array = []
	var boss_idx: int = 0
	var total_blocks: int = int(non_boss.size() / 3)
	for blk in range(total_blocks):
		for k in range(3):
			result.append(non_boss[blk * 3 + k])
		if blk == total_blocks - 1:
			final_boss_zone["is_final_boss"] = true
			final_boss_zone["boss_type"] = final_boss_type
			result.append(final_boss_zone)
		else:
			var picked: Dictionary = filtered_pool[boss_idx % filtered_pool.size()]
			boss_idx += 1
			var base_theme: String = str(non_boss[blk * 3 + 2].get("theme", "fortress"))
			var accent_c: Color = picked["col"]
			result.append({
				"name": str(picked["room"]),
				"theme": base_theme,
				"boss_theme": str(picked["theme_key"]),
				"boss_name": str(picked["name"]),
				"boss_type": str(picked["type"]),
				"is_final_boss": false,
				"base_size": Vector2(40.0, 38.0),
				"wall_height": 8.0,
				"floor_color": accent_c.darkened(0.76),
				"wall_color": accent_c.darkened(0.68),
				"torch_color": accent_c,
				"torch_energy": 3.4,
				"fog_color": accent_c.darkened(0.84),
				"pillar_color": accent_c.darkened(0.66),
				"pillar_glow": accent_c,
				"phase2_torch": accent_c.lightened(0.18),
				"phase2_glow": accent_c.lightened(0.22),
				"is_boss": true,
				"pillars": [
					{"pos": Vector3(-10.2, 0.0, -5.8), "size": Vector3(2.0, 5.2, 2.0)},
					{"pos": Vector3(10.2, 0.0, -5.8), "size": Vector3(2.0, 5.2, 2.0)},
					{"pos": Vector3(-10.2, 0.0, 5.8), "size": Vector3(2.0, 5.2, 2.0)},
					{"pos": Vector3(10.2, 0.0, 5.8), "size": Vector3(2.0, 5.2, 2.0)},
				],
				"phase2_pillars": [
					{"pos": Vector3(-6.2, 0.0, -3.8), "size": Vector3(2.0, 5.4, 2.0)},
					{"pos": Vector3(6.2, 0.0, -3.8), "size": Vector3(2.0, 5.4, 2.0)},
					{"pos": Vector3(0.0, 0.0, 6.2), "size": Vector3(2.1, 5.0, 2.1)},
				],
				"hazards": [],
				"enemies": [
					{"type": str(picked["type"]), "pos": Vector3(0.0, 0.2, -7.8)},
				],
			})
	return result


func _start_fresh_run(zone_idx: int) -> void:
	GameState.carried_run_state = {}
	_clear_all_chunks()
	_clear_projectiles()
	_clear_hazards()
	_clear_enemies_and_nests()
	_clear_extra_loot()

	var zone: Dictionary = _zones[zone_idx]
	var layout: Dictionary = DungeonLayoutBuilder.generate_layout(zone, zone_idx)

	var chunk: DungeonRoomChunk = DungeonRoomChunk.new()
	chunk.name = "RoomChunk_%d" % zone_idx
	_arena.add_child(chunk)
	chunk.position = Vector3.ZERO
	chunk.build_chunk(zone_idx, zone, layout, false, zone_idx < _zones.size() - 1, true)
	_current_chunk = chunk
	_connect_active_chunk_signals(_current_chunk)

	_activate_current_chunk(true)
	_reposition_players_to_chunk_entrance(_current_chunk)
	_preload_next_chunk(zone_idx + 1)


func _preload_next_chunk(next_idx: int) -> void:
	if _preloaded_chunk != null and is_instance_valid(_preloaded_chunk):
		_preloaded_chunk.queue_free()
		_preloaded_chunk = null
	if next_idx >= _zones.size() or _current_chunk == null or _arena == null:
		return

	var next_zone: Dictionary = _zones[next_idx]
	var next_layout: Dictionary = DungeonLayoutBuilder.generate_layout(next_zone, next_idx)
	var next_size: Vector2 = next_layout["room_size"]

	var curr_half_d: float = _current_chunk.room_size.y * 0.5
	var next_half_d: float = next_size.y * 0.5
	var next_z: float = _current_chunk.position.z - curr_half_d - DungeonRoomChunk.CONNECTOR_LEN - next_half_d

	var chunk: DungeonRoomChunk = DungeonRoomChunk.new()
	chunk.name = "RoomChunk_%d" % next_idx
	_arena.add_child(chunk)
	chunk.position = Vector3(0.0, 0.0, next_z)
	chunk.build_chunk(next_idx, next_zone, next_layout, true, next_idx < _zones.size() - 1, true)
	chunk.set_room_active(false)
	chunk.player_entered_chunk.connect(_on_player_entered_preloaded_chunk)
	_preloaded_chunk = chunk


func _connect_active_chunk_signals(chunk: DungeonRoomChunk) -> void:
	if chunk == null:
		return
	if not chunk.chamber_door_opened.is_connected(_on_chamber_door_opened):
		chunk.chamber_door_opened.connect(_on_chamber_door_opened)
	if not chunk.north_door_triggered.is_connected(_on_north_door_triggered):
		chunk.north_door_triggered.connect(_on_north_door_triggered)


func _activate_current_chunk(instant_spawn: bool) -> void:
	if _current_chunk == null:
		return
	_current_chunk.set_room_active(true)
	_current_zone_index = _current_chunk.zone_index
	var zone: Dictionary = _current_chunk.zone_data
	var layout: Dictionary = _current_chunk.layout_data
	var diff_info: Dictionary = GameState.get_difficulty_info()
	var zone_label: String = str(zone["name"])
	if _floor_loop > 1:
		zone_label = "%s (Run %d)" % [zone_label, _floor_loop]

	_active_enemies.clear()
	_active_nests.clear()
	_active_chest = null
	_active_merchant = null
	_room_cleared = false
	_pending_round_timer = -1.0
	_current_round = 1
	var is_training: bool = bool(zone.get("is_training_grounds", false))
	var is_boss_room: bool = bool(zone.get("is_boss", false))
	_total_rounds = 1 if is_training else (2 if is_boss_room else 3)
	_sealed_rooms = (layout.get("sub_rooms", {}) as Dictionary).duplicate(true)
	GameState.sealed_rooms_remaining = _sealed_rooms.size()

	var hall_enemies: Array = layout.get("hall_enemies", [])
	_round1_base_count = 0 if is_training else (maxi(3, mini(6, hall_enemies.size())) if not is_boss_room else 3)
	_total_zone_enemies = 0 if is_training else (_round1_base_count + _count_sealed_enemies())

	GameState.current_room_center = _current_chunk.global_position
	GameState.current_room_half_size = _current_chunk.room_size * 0.5
	GameState.current_room_height = _current_chunk.wall_height
	GameState.current_wall_rects = _current_chunk.get_world_wall_rects()

	_apply_environment_palette(zone)
	SoundManager.set_ambient_theme("trophy_hall" if is_training else str(zone.get("theme", "cave")), bool(zone.get("is_boss", false)))
	GameState.report_boss_health("", 0, 1, 1, false)
	GameState.report_zone_changed(_current_zone_index + 1, _zones.size(), zone_label, _total_zone_enemies)

	var layout_tag: String = str(layout.get("layout_name", ""))
	var door_tip: String = " Open side doors (E) to clear sealed rooms!" if not _sealed_rooms.is_empty() else " Explore branches and defeat all enemies!"
	var total_rooms: int = _zones.size()
	if instant_spawn:
		_spawn_zone_encounters(zone)
		if is_training:
			GameState.log_event("Welcome to the Proving Grounds! Press [T] to swap Weapons, Elements & Spell Rings freely.")
		else:
			GameState.log_event("Entered Room 1/%d [%s]: %s — %s.%s" % [total_rooms, str(diff_info["name"]), zone_label, layout_tag, door_tip])
	else:
		_pending_zone_data = zone
		_pending_spawn_timer = 0.35
		if bool(zone["is_boss"]):
			var boss_tag: String = "FINAL BOSS ROOM" if _current_zone_index >= total_rooms - 1 else "BOSS ROOM"
			GameState.log_event("%s (%d/%d): %s — The stone portcullis seals behind you!" % [boss_tag, _current_zone_index + 1, total_rooms, zone_label])
		else:
			GameState.log_event("Entered Room %d/%d: %s — %s.%s" % [_current_zone_index + 1, total_rooms, zone_label, layout_tag, door_tip])


func _sweep_remaining_gold_in_chunk(chunk: Node) -> void:
	if chunk == null or not is_instance_valid(chunk):
		return
	var players: Array = GameState.get_all_players()
	if players.is_empty():
		return
	var collector: Player = players[0] as Player
	if collector == null or not is_instance_valid(collector) or collector.inventory == null:
		return
	var swept_gold: int = 0
	for child in chunk.get_children():
		if child is LootDrop:
			var drop: LootDrop = child as LootDrop
			if str(drop.loot_data.get("kind", "")) == "gold":
				var gold_amt: int = int(drop.loot_data.get("amount", 0))
				if gold_amt > 0:
					swept_gold += gold_amt
					drop.queue_free()
	if swept_gold > 0:
		collector.inventory.add_gold(swept_gold)
		GameState.log_event("Auto-collected +%dg leftover gold from cleared room! (Treasury: %dg)" % [swept_gold, GameState.banked_gold])


func _on_player_entered_preloaded_chunk(chunk: DungeonRoomChunk) -> void:
	if chunk == null or chunk != _preloaded_chunk:
		return

	# Seal the stone portcullis behind the player seamlessly — no teleport!
	chunk.close_south_entry()
	GameState.heal_all_players(heal_between_zones)
	_clear_projectiles()
	_clear_hazards()

	# Auto-collect any remaining floor gold before retiring the previous room chunk
	if _current_chunk != null and is_instance_valid(_current_chunk):
		_sweep_remaining_gold_in_chunk(_current_chunk)
		_current_chunk.set_room_active(false)
		_retiring_chunks.append({"node": _current_chunk, "timer": 0.65})

	_current_chunk = chunk
	_preloaded_chunk = null
	_connect_active_chunk_signals(_current_chunk)
	_activate_current_chunk(false)
	_preload_next_chunk(_current_zone_index + 1)


func _apply_brightness() -> void:
	if _world_env and _world_env.environment:
		if not GameState.is_mobile_platform():
			RealismPass.configure_pc_ultra_environment(_world_env.environment, "dungeon")
		GameState.apply_brightness_to_environment(_world_env.environment, 1.12, 0.76)
	if GameState.is_mobile_platform():
		var dir_light: DirectionalLight3D = get_parent().get_node_or_null("DirectionalLight3D") as DirectionalLight3D
		if dir_light:
			var t: float = clampf((GameState.brightness_level - 0.6) / 1.0, 0.0, 1.0)
			dir_light.light_energy = 0.72 * lerpf(0.74, 1.36, t)


func _apply_environment_palette(zone: Dictionary) -> void:
	if _world_env and _world_env.environment:
		var raw_fog: Color = zone.get("fog_color", Color(0.10, 0.11, 0.13, 1.0))
		# Realistic atmospheric dungeon fog & neutral-slate ambient bounce lighting
		var fog_col: Color = Color.from_hsv(raw_fog.h, clampf(raw_fog.s * 0.65, 0.0, 0.48), clampf(raw_fog.v * 1.12 + 0.04, 0.08, 0.36), 1.0)
		_world_env.environment.fog_light_color = fog_col
		_world_env.environment.background_color = fog_col.darkened(0.48)
		var base_slate: Color = Color(0.36, 0.37, 0.41, 1.0)
		_world_env.environment.ambient_light_color = base_slate.lerp(fog_col.lightened(0.45), 0.32)
		if not GameState.is_mobile_platform():
			var torch_c: Color = zone.get("torch_color", Color(1.0, 0.72, 0.38, 1.0))
			_world_env.environment.volumetric_fog_albedo = Color(0.78, 0.80, 0.86, 1.0).lerp(torch_c, 0.18)
			_world_env.environment.volumetric_fog_emission = fog_col.darkened(0.55)
		_apply_brightness()


func _reposition_players_to_chunk_entrance(chunk: DungeonRoomChunk) -> void:
	if chunk == null:
		return
	var half_d: float = chunk.room_size.y * 0.5
	var spawn_z: float = chunk.global_position.z + maxf(2.0, half_d - 2.8)
	var players: Array = GameState.get_all_players()
	var count: int = players.size()
	for i in range(count):
		var player = players[i]
		if not is_instance_valid(player) or not (player is CharacterBody3D):
			continue
		var x_offset: float = (float(i) - float(count - 1) * 0.5) * 1.8
		player.global_position = Vector3(chunk.global_position.x + x_offset, 0.2, spawn_z)
		player.velocity = Vector3.ZERO


func _count_sealed_enemies() -> int:
	var total: int = 0
	for rid in _sealed_rooms.keys():
		var r_data: Dictionary = _sealed_rooms[rid]
		total += (r_data.get("enemies", []) as Array).size()
	return total


func _get_zone_difficulty_multipliers() -> Dictionary:
	var diff: Dictionary = GameState.get_difficulty_info()
	var loop_hp: float = 1.0 + float(_floor_loop - 1) * 0.35
	var loop_dmg: float = 1.0 + float(_floor_loop - 1) * 0.25
	var loop_spd: float = 1.0 + minf(0.35, float(_floor_loop - 1) * 0.06)

	var total_boss_rooms: int = 0
	var boss_tier: int = 0
	for i in range(_zones.size()):
		if bool(_zones[i].get("is_boss", false)):
			total_boss_rooms += 1
			if i <= _current_zone_index:
				boss_tier += 1
	var boss_progress: float = clampf(float(boss_tier) / float(maxi(1, total_boss_rooms)), 0.0, 1.0)
	var room_progress: float = clampf(float(_current_zone_index) / float(maxi(1, _zones.size() - 1)), 0.0, 1.0)
	var diff_tier: int = int(diff.get("tier", 1))
	var room_dmg_ramp: float = 1.0 + room_progress * (0.30 + float(diff_tier - 1) * 0.12)
	var tier_hp: float = 1.0 + boss_progress * BOSS_PROGRESS_HP_BONUS
	var tier_dmg: float = (1.0 + boss_progress * BOSS_PROGRESS_DMG_BONUS) * room_dmg_ramp
	var tier_spd: float = 1.0 + boss_progress * BOSS_PROGRESS_SPD_BONUS

	# Tuned 1.60x baseline enemy & boss HP for tougher, more deliberate dungeon fights
	return {
		"hp_mult": float(diff["hp_mult"]) * loop_hp * tier_hp * 1.60,
		"dmg_mult": float(diff["damage_mult"]) * loop_dmg * tier_dmg,
		"spd_mult": float(diff["speed_mult"]) * loop_spd * tier_spd,
	}


func _spawn_zone_encounters(zone: Dictionary) -> void:
	if _enemy_container == null or _current_chunk == null:
		return

	if bool(zone.get("is_training_grounds", false)):
		_room_cleared = true
		_spawn_training_grounds_dummies()
		GameState.round_changed.emit(1, 1, 0)
		return

	var mults: Dictionary = _get_zone_difficulty_multipliers()
	var spd_mult: float = float(mults["spd_mult"])
	var chunk_origin: Vector3 = _current_chunk.global_position
	var layout: Dictionary = _current_chunk.layout_data

	var hazards_list: Array = layout.get("hazards", zone.get("hazards", []))
	for h_spec in hazards_list:
		var orb = HAZARD_ORB_SCENE.instantiate()
		_enemy_container.add_child(orb)
		var local_start: Vector3 = _current_chunk.clamp_local_pos(h_spec["pos"], 2.4, 2.8)
		var local_end: Vector3 = _current_chunk.clamp_local_pos(local_start + (h_spec["offset"] as Vector3), 2.4, 2.8)
		orb.global_position = chunk_origin + local_start
		if orb is HazardOrb:
			orb.patrol_offset = local_end - local_start
			orb.patrol_speed = float(h_spec["speed"]) * spd_mult
		_active_hazards.append(orb)

	var initial_enemies: Array = layout.get("hall_enemies", zone.get("enemies", []))
	var is_boss_room: bool = bool(zone.get("is_boss", false))
	if is_boss_room:
		# Round 1/2 in Boss Room: Vanguard skirmish (3 enemies) -> Round 2/2: Boss + 4 Guards (strictly more!)
		var vanguard: Array = _generate_round_wave_specs(3, zone)
		_total_zone_enemies = vanguard.size()
		_spawn_enemy_specs(vanguard)
		GameState.round_changed.emit(_current_round, _total_rounds, vanguard.size())
		GameState.log_event("ROUND 1/%d — Boss Vanguard (%d foes)! Defeat them to summon the Boss!" % [_total_rounds, vanguard.size()])
	else:
		# Round 1/3 in Non-Boss Room: spawn base wave, then escalate enemy count every round!
		var wave1: Array = []
		var limit1: int = mini(initial_enemies.size(), _round1_base_count)
		for i in range(limit1):
			wave1.append(initial_enemies[i])
		while wave1.size() < _round1_base_count:
			wave1.append(_generate_round_wave_specs(1, zone)[0])
		_total_zone_enemies = wave1.size() + _count_sealed_enemies()
		_spawn_enemy_specs(wave1)
		GameState.round_changed.emit(_current_round, _total_rounds, wave1.size())
		GameState.log_event("ROUND 1/%d — %d enemies incoming!" % [_total_rounds, wave1.size()])
	_report_remaining_threats()


func _generate_round_wave_specs(count: int, zone: Dictionary) -> Array:
	var theme_id: String = str(zone.get("theme", "cave"))
	var pool: Array = []
	match theme_id:
		"glacier":
			pool = [
				{"type": "rusher", "variant": "frostbone"},
				{"type": "arcane_golem", "variant": "base"},
				{"type": "shadow_assassin", "variant": "base"},
				{"type": "cultist", "variant": "storm"},
				{"type": "brute", "variant": "glacier"},
				{"type": "void_wraith", "variant": "base"},
			]
		"volcano":
			pool = [
				{"type": "ember_hound", "variant": "base"},
				{"type": "goblin_sapper", "variant": "base"},
				{"type": "rusher", "variant": "ashen"},
				{"type": "spider", "variant": "cinder"},
				{"type": "brute", "variant": "stormforged"},
				{"type": "void_wraith", "variant": "base"},
			]
		"sanctum":
			pool = [
				{"type": "plague_alchemist", "variant": "base"},
				{"type": "spider", "variant": "venomfang"},
				{"type": "goblin_sapper", "variant": "base"},
				{"type": "shadow_assassin", "variant": "base"},
				{"type": "arcane_golem", "variant": "base"},
				{"type": "cultist", "variant": "plague"},
			]
		_:
			pool = [
				{"type": "rusher", "variant": "base"},
				{"type": "goblin_sapper", "variant": "base"},
				{"type": "ember_hound", "variant": "base"},
				{"type": "shadow_assassin", "variant": "base"},
				{"type": "plague_alchemist", "variant": "base"},
				{"type": "arcane_golem", "variant": "base"},
				{"type": "void_wraith", "variant": "base"},
				{"type": "cultist", "variant": "storm"},
				{"type": "spider", "variant": "venomfang"},
				{"type": "brute", "variant": "base"},
			]

	var half_w: float = (_current_chunk.room_size.x * 0.5 - 3.6) if _current_chunk else 10.0
	var half_d: float = (_current_chunk.room_size.y * 0.5 - 4.2) if _current_chunk else 10.0
	var out: Array = []
	for i in range(count):
		var pick: Dictionary = pool[randi() % pool.size()]
		var px: float = randf_range(-half_w * 0.72, half_w * 0.72)
		var pz: float = randf_range(-half_d * 0.78, half_d * 0.15)
		out.append({
			"type": str(pick["type"]),
			"variant": str(pick["variant"]),
			"pos": Vector3(px, 0.2, pz),
		})
	return out


func _spawn_next_round_wave() -> void:
	if _current_chunk == null or _room_cleared:
		return
	var zone: Dictionary = _current_chunk.zone_data
	var is_boss_room: bool = bool(zone.get("is_boss", false))
	_current_round += 1
	SoundManager.play_sfx("gate_slide", 0.78, 1.08, 0.04)

	if is_boss_room:
		# Round 2/2: Spawn the Boss + 4 escalating guards (5 total > 3 from Round 1)
		var boss_specs: Array = (zone.get("enemies", []) as Array).duplicate(true)
		var guards: Array = _generate_round_wave_specs(4, zone)
		boss_specs.append_array(guards)
		_total_zone_enemies = boss_specs.size()
		_spawn_enemy_specs(boss_specs)
		GameState.round_changed.emit(_current_round, _total_rounds, boss_specs.size())
		var b_name: String = str(zone.get("boss_name", "Dungeon Boss"))
		SoundManager.play_sfx("boss_roar", 0.96, 0.96, 0.04)
		GameState.log_event("ROUND %d/%d — %s ARRIVES WITH %d GUARDS!" % [_current_round, _total_rounds, b_name.to_upper(), guards.size()])
	else:
		# Each subsequent round increases enemy count by +2 (e.g. R1: 4, R2: 6, R3: 8)
		var wave_count: int = _round1_base_count + (_current_round - 1) * 2
		var wave_specs: Array = _generate_round_wave_specs(wave_count, zone)
		_total_zone_enemies = wave_specs.size() + _count_sealed_enemies()
		_spawn_enemy_specs(wave_specs)
		GameState.round_changed.emit(_current_round, _total_rounds, wave_specs.size())
		GameState.log_event("ROUND %d/%d — %d enemies surging into the room!" % [_current_round, _total_rounds, wave_specs.size()])
	_report_remaining_threats()


func _spawn_enemy_specs(specs: Array) -> void:
	if _enemy_container == null or _current_chunk == null:
		return
	var mults: Dictionary = _get_zone_difficulty_multipliers()
	var hp_mult: float = float(mults["hp_mult"])
	var dmg_mult: float = float(mults["dmg_mult"])
	var spd_mult: float = float(mults["spd_mult"])
	var chunk_origin: Vector3 = _current_chunk.global_position

	for e_spec in specs:
		var e_type: String = str(e_spec["type"])
		var e_variant: String = str(e_spec.get("variant", "normal" if e_type == "spider_nest" else "base"))
		var enemy = _instantiate_enemy_by_type(e_type)
		if enemy == null:
			continue
		if enemy is SpiderNest:
			enemy.nest_variant = e_variant
		elif enemy is EnemyBase:
			enemy.variant_id = e_variant
		_enemy_container.add_child(enemy)
		var local_pos: Vector3 = _current_chunk.clamp_local_pos(e_spec["pos"], 1.8, 2.0)
		enemy.global_position = chunk_origin + local_pos
		if enemy is SpiderNest:
			enemy.global_position.y = 0.0
			if not is_equal_approx(hp_mult, 1.0) or not is_equal_approx(dmg_mult, 1.0) or not is_equal_approx(spd_mult, 1.0):
				enemy.apply_difficulty_scale(hp_mult, dmg_mult, spd_mult)
			_register_spawner_node(enemy)
		elif enemy is CultistSpawner:
			enemy.global_position.y = 0.0
			if not is_equal_approx(hp_mult, 1.0) or not is_equal_approx(dmg_mult, 1.0) or not is_equal_approx(spd_mult, 1.0):
				enemy.apply_difficulty_scale(hp_mult, dmg_mult, spd_mult)
			_register_spawner_node(enemy)
		elif enemy is EnemyBase:
			if not is_equal_approx(hp_mult, 1.0) or not is_equal_approx(dmg_mult, 1.0) or not is_equal_approx(spd_mult, 1.0):
				enemy.apply_difficulty_scale(hp_mult, dmg_mult, spd_mult)
			enemy.enemy_died.connect(_on_enemy_died)
			_active_enemies.append(enemy)
		if enemy.has_signal("phase_changed"):
			enemy.phase_changed.connect(_on_boss_phase_changed)
		if enemy.has_signal("minion_spawned"):
			enemy.minion_spawned.connect(_on_summoned_minion_spawned)
		if enemy.has_signal("spawner_spawned"):
			enemy.spawner_spawned.connect(_on_boss_spawner_spawned)


func _register_spawner_node(spawner: Node) -> void:
	if spawner == null or not is_instance_valid(spawner):
		return
	if spawner is SpiderNest:
		var nest: SpiderNest = spawner as SpiderNest
		if not nest.spider_spawned.is_connected(_on_nest_spider_spawned):
			nest.spider_spawned.connect(_on_nest_spider_spawned)
		if not nest.nest_destroyed.is_connected(_on_nest_destroyed):
			nest.nest_destroyed.connect(_on_nest_destroyed)
		if not _active_nests.has(nest):
			_active_nests.append(nest)
	elif spawner is CultistSpawner:
		var obelisk: CultistSpawner = spawner as CultistSpawner
		if not obelisk.minion_spawned.is_connected(_on_summoned_minion_spawned):
			obelisk.minion_spawned.connect(_on_summoned_minion_spawned)
		if not obelisk.spawner_destroyed.is_connected(_on_cultist_spawner_destroyed):
			obelisk.spawner_destroyed.connect(_on_cultist_spawner_destroyed)
		if not _active_nests.has(obelisk):
			_active_nests.append(obelisk)


func _on_chamber_door_opened(room_id: String, _door: ChamberDoor) -> void:
	if not _sealed_rooms.has(room_id):
		return
	var room_data: Dictionary = _sealed_rooms[room_id]
	_sealed_rooms.erase(room_id)
	GameState.sealed_rooms_remaining = _sealed_rooms.size()

	var room_title: String = str(room_data.get("title", "Side Chamber"))
	var room_enemies: Array = room_data.get("enemies", [])
	_spawn_enemy_specs(room_enemies)
	_report_remaining_threats()

	GameState.log_event("Opened %s! %d enemy threat(s) awakened inside!" % [room_title, room_enemies.size()])
	if not _room_cleared and _get_remaining_threats() <= 0 and _sealed_rooms.is_empty():
		_room_cleared = true
		call_deferred("_on_room_cleared")


func _instantiate_enemy_by_type(enemy_type: String) -> Node:
	match enemy_type:
		"boss_frost_monarch":
			return BossFrostMonarch.new()
		"boss_forge_titan":
			return BossForgeTitan.new()
		"boss_briar_archon":
			return BossBriarArchon.new()
		"boss_void_reaper":
			return BossVoidReaper.new()
		"boss_storm_chimera":
			return BossStormChimera.new()
		"void_wraith":
			return VoidWraithEnemy.new()
		"goblin_sapper":
			return GoblinSapperEnemy.new()
		"arcane_golem":
			return ArcaneGolemEnemy.new()
		"shadow_assassin":
			return ShadowAssassinEnemy.new()
		"plague_alchemist":
			return PlagueAlchemistEnemy.new()
		"ember_hound":
			return EmberHoundEnemy.new()
		_:
			var scene: PackedScene = _scene_for_enemy_type(enemy_type)
			return scene.instantiate() if scene != null else null


func _scene_for_enemy_type(enemy_type: String) -> PackedScene:
	match enemy_type:
		"rusher":
			return RUSHER_SCENE
		"cultist":
			return CULTIST_SCENE
		"brute":
			return BRUTE_SCENE
		"spider":
			return SPIDER_SCENE
		"spider_nest":
			return SPIDER_NEST_SCENE
		"cultist_spawner":
			return CULTIST_SPAWNER_SCENE
		"boss_spider":
			return BOSS_SPIDER_SCENE
		"boss_serpent":
			return BOSS_SERPENT_SCENE
		"boss_skeleton":
			return BOSS_SKELETON_SCENE
		"boss_warden":
			return BOSS_SCENE
		"boss_cultist_god":
			return BOSS_CULTIST_GOD_SCENE
		_:
			return RUSHER_SCENE


func _get_remaining_threats() -> int:
	return _active_enemies.size() + _active_nests.size()


func _report_remaining_threats() -> void:
	var active_rem: int = _get_remaining_threats()
	var total_rem: int = active_rem + _count_sealed_enemies()
	_total_zone_enemies = maxi(_total_zone_enemies, total_rem)
	GameState.sealed_rooms_remaining = _sealed_rooms.size()
	GameState.report_enemies_remaining(active_rem, _total_zone_enemies)


func _on_nest_spider_spawned(spider: SpiderEnemy) -> void:
	_on_summoned_minion_spawned(spider)


func _on_summoned_minion_spawned(minion: EnemyBase) -> void:
	if minion == null or not is_instance_valid(minion):
		return
	if not minion.enemy_died.is_connected(_on_enemy_died):
		minion.enemy_died.connect(_on_enemy_died)
	if not _active_enemies.has(minion):
		_active_enemies.append(minion)
		_total_zone_enemies += 1
	_report_remaining_threats()


func _on_boss_spawner_spawned(spawner: Node) -> void:
	if spawner == null or not is_instance_valid(spawner):
		return
	_register_spawner_node(spawner)
	_total_zone_enemies += 1
	_report_remaining_threats()


func _on_nest_destroyed(nest: SpiderNest) -> void:
	if nest != null:
		SoundManager.play_sfx_at("hit_heavy", nest.global_position, 0.92, 0.88, 0.05)
		SoundManager.play_sfx_at("enemy_death", nest.global_position, 0.85, 0.82, 0.06)
	_spawn_nest_loot(nest)
	_active_nests.erase(nest)
	_check_post_defeat()


func _on_cultist_spawner_destroyed(spawner: CultistSpawner) -> void:
	if spawner != null:
		SoundManager.play_sfx_at("hit_lightning", spawner.global_position, 0.92, 0.86, 0.05)
		SoundManager.play_sfx_at("enemy_death", spawner.global_position, 0.88, 0.78, 0.06)
	_spawn_spawner_loot(spawner)
	_active_nests.erase(spawner)
	_check_post_defeat()


func _on_enemy_died(enemy: EnemyBase) -> void:
	if enemy != null and enemy.drops_loot:
		_spawn_enemy_loot(enemy)
	_active_enemies.erase(enemy)
	_check_post_defeat()


func _check_post_defeat() -> void:
	_report_remaining_threats()
	if _get_remaining_threats() <= 0:
		if _current_round < _total_rounds:
			if _pending_round_timer <= 0.0:
				_pending_round_timer = 1.15
				GameState.log_event("Round %d/%d cleared! Next wave incoming..." % [_current_round, _total_rounds])
			return
		if _sealed_rooms.is_empty():
			if not _room_cleared:
				_room_cleared = true
				call_deferred("_on_room_cleared")
		else:
			GameState.log_event("Area clear! Open the remaining %d sealed room door(s) with E!" % _sealed_rooms.size())


func _spawn_training_grounds_dummies() -> void:
	_training_dummies.clear()
	if _enemy_container == null or _current_chunk == null:
		return
	var origin: Vector3 = _current_chunk.global_position
	var specs: Array = [
		# 1. Center-North Heavy Armored Dummy (single-target combos, crits, armor mitigation)
		{"name": "Armored Boss Dummy", "pos": Vector3(0.0, 0.2, -5.2), "hp": 2500, "def": 14, "armored": true},
		# 2. West 4-Dummy Cluster (Void singularity pull + proximity DPS, Fire splash, Cleaves)
		{"name": "Cluster Dummy N", "pos": Vector3(-8.4, 0.2, -5.2), "hp": 1200, "def": 0, "armored": false},
		{"name": "Cluster Dummy W", "pos": Vector3(-11.0, 0.2, -2.6), "hp": 1200, "def": 0, "armored": false},
		{"name": "Cluster Dummy E", "pos": Vector3(-5.8, 0.2, -2.6), "hp": 1200, "def": 0, "armored": false},
		{"name": "Cluster Dummy S", "pos": Vector3(-8.4, 0.2, 0.0), "hp": 1200, "def": 0, "armored": false},
		# 3. East 3-Dummy Range & Chain Line (Lightning chain jumps, Bow drop, Void slow drift)
		{"name": "Range Dummy (Near)", "pos": Vector3(8.4, 0.2, 1.0), "hp": 1200, "def": 0, "armored": false},
		{"name": "Range Dummy (Mid)", "pos": Vector3(8.4, 0.2, -3.6), "hp": 1200, "def": 0, "armored": false},
		{"name": "Range Dummy (Far)", "pos": Vector3(8.4, 0.2, -8.2), "hp": 1200, "def": 0, "armored": false},
	]
	for spec in specs:
		var dummy: TrainingDummy = TRAINING_DUMMY_SCENE.instantiate() as TrainingDummy
		if dummy == null:
			continue
		_enemy_container.add_child(dummy)
		dummy.global_position = origin + (spec["pos"] as Vector3)
		dummy._spawn_position = dummy.global_position
		dummy.configure_dummy(str(spec["name"]), int(spec["hp"]), int(spec["def"]), bool(spec["armored"]))
		_training_dummies.append(dummy)

	# Visual bay banners & floor rings so each testing station is crystal clear
	var bays: Array = [
		{"pos": Vector3(0.0, 3.6, -5.2), "ring": Vector3(0.0, 0.05, -5.2), "rad": 2.4, "text": "ARMORED TARGET\nSingle-Target · Crits · Armor", "col": Color(1.0, 0.84, 0.42, 1.0)},
		{"pos": Vector3(-8.4, 3.8, -2.6), "ring": Vector3(-8.4, 0.05, -2.6), "rad": 4.2, "text": "AOE & VOID PULL CLUSTER\nPull Gravity · Proximity DPS · Splash", "col": Color(0.84, 0.46, 1.0, 1.0)},
		{"pos": Vector3(8.4, 3.8, -3.6), "ring": Vector3(8.4, 0.05, -3.6), "rad": 2.2, "text": "CHAIN & RANGE LINE\nLightning Arcs · Bow Drop · Projectile Speed", "col": Color(0.46, 0.92, 1.0, 1.0)},
	]
	for bay in bays:
		var lbl: Label3D = Label3D.new()
		lbl.text = str(bay["text"])
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 34
		lbl.outline_size = 8
		lbl.modulate = bay["col"]
		lbl.position = bay["pos"]
		_current_chunk.add_child(lbl)

		var ring_m: TorusMesh = TorusMesh.new()
		var r_val: float = float(bay["rad"])
		ring_m.inner_radius = maxf(0.2, r_val - 0.10)
		ring_m.outer_radius = r_val
		ring_m.rings = 28
		ring_m.ring_segments = 6
		var r_mat: StandardMaterial3D = StandardMaterial3D.new()
		r_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		r_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var bc: Color = bay["col"]
		r_mat.albedo_color = Color(bc.r, bc.g, bc.b, 0.42)
		var r_mi: MeshInstance3D = MeshInstance3D.new()
		r_mi.mesh = ring_m
		r_mi.material_override = r_mat
		r_mi.position = bay["ring"]
		_current_chunk.add_child(r_mi)


func reset_training_dummies() -> void:
	for d in _training_dummies:
		if is_instance_valid(d) and d.has_method("reset_dummy"):
			d.reset_dummy()
	GameState.log_event("All Training Dummies reset to full HP & original positions!")


func _get_room_loot_parent() -> Node:
	if _current_chunk != null and is_instance_valid(_current_chunk):
		return _current_chunk
	return _loot_container if _loot_container else get_tree().current_scene


func _spawn_enemy_loot(enemy: EnemyBase) -> void:
	if enemy == null or enemy.is_boss or not enemy.drops_loot:
		return
	var parent_node: Node = _get_room_loot_parent()
	if parent_node == null:
		return

	var diff: Dictionary = GameState.get_difficulty_info()
	var reward_mult: float = float(diff["reward_mult"])
	var gear_bonus: float = float(diff["gear_bonus"])
	var tier: int = int(diff["tier"])
	var pos: Vector3 = enemy.global_position + Vector3(0.0, 0.55, 0.0)

	# Generous gold & gear drop pools across all 6 slots & 6 weapon archetypes (including Adventurer!)
	var is_mid: bool = _current_zone_index >= 4
	var is_deep: bool = _current_zone_index >= 9
	var gold_min: int = 6
	var gold_max: int = 11
	var potion_chance: float = 0.14
	var gear_chance: float = minf(0.22, 0.10 + gear_bonus * 0.30)
	var gear_pool: Array = []

	if is_deep:
		gear_pool = [
			"knight_plate", "ember_cuirass",
			"elemental_ward_ring", "soulfire_locket", "berserker_armband", "marrow_sigil",
		]
		gear_pool.append_array(InventoryComponent.get_weapons_by_rarity("epic"))
		if tier >= 2 or randf() < 0.35:
			gear_pool.append_array(InventoryComponent.get_weapons_by_rarity("legendary"))
	elif is_mid:
		gear_pool = [
			"knight_plate", "cinder_mail", "glacier_plate",
			"ember_signet", "stormcoil_ring", "venomloop_ring", "serpent_torc",
			"hearthstone_amulet", "storm_cuffs", "venom_bangle", "guardian_charm",
		]
		gear_pool.append_array(InventoryComponent.get_weapons_by_rarity("rare"))
		if randf() < 0.35:
			gear_pool.append_array(InventoryComponent.get_weapons_by_rarity("epic"))
	else:
		gear_pool = [
			"crypt_brigandine",
			"apprentice_ring", "ember_signet", "fang_pendant", "iron_bracers",
			"venom_bangle", "grounded_talisman",
		]
		gear_pool.append_array(InventoryComponent.get_weapons_by_rarity("common"))
		if randf() < 0.32:
			gear_pool.append_array(InventoryComponent.get_weapons_by_rarity("rare"))

	if enemy is BruteEnemy:
		gold_min = 16
		gold_max = 24
		potion_chance = 0.26
		gear_chance = minf(0.40, 0.24 + gear_bonus * 0.40)
		gear_pool.append_array([
			"frostbone_battleaxe", "crimson_fang", "knight_plate", "ember_cuirass",
			"berserker_armband", "guardian_charm", "elemental_ward_ring",
		])
		if tier >= 3 or is_deep:
			gear_pool.append_array(["obsidian_reaver", "obsidian_waraxe", "prismatic_mantle", "celestial_manacles"])
	elif enemy is CultistEnemy:
		gold_min = 9
		gold_max = 15
		potion_chance = 0.16
		gear_chance = minf(0.26, 0.13 + gear_bonus * 0.32)
		gear_pool.append_array([
			"oak_spellstaff", "sparkwood_wand", "pyre_conduit_staff", "glacier_wand",
			"apprentice_ring", "ember_signet", "stormcoil_ring", "serpent_torc",
			"soulfire_locket", "grounded_talisman",
		])
		if is_deep:
			gear_pool.append_array(["voidlord_archstaff", "elder_rift_wand", "azaroth_void_band", "astral_pendant"])
	elif enemy is SpiderEnemy:
		gold_min = 5
		gold_max = 9
		potion_chance = 0.11
		gear_chance = minf(0.18, 0.08 + gear_bonus * 0.25)
		gear_pool.append_array(["shadow_dirk", "venomfang_daggers", "hunters_shortbow", "fang_pendant", "venom_bangle", "venomloop_ring"])

	match enemy.element_type:
		"fire":
			gear_pool.append_array(["cinder_mail", "hearthstone_amulet", "pyre_conduit_staff"])
			if is_mid or is_deep:
				gear_pool.append("ember_cuirass")
		"frost":
			gear_pool.append_array(["glacier_plate", "hearthstone_amulet", "frostbone_battleaxe", "glacier_wand"])
		"lightning":
			gear_pool.append_array(["storm_hauberk", "stormcoil_ring", "storm_cuffs", "grounded_talisman"])
			if is_mid or is_deep:
				gear_pool.append("elemental_ward_ring")
		"poison":
			gear_pool.append_array(["plague_carapace", "venomloop_ring", "serpentwood_longbow", "grounded_talisman"])
			if is_mid or is_deep:
				gear_pool.append("elemental_ward_ring")

	var gold_amt: int = maxi(1, int(round(randi_range(gold_min, gold_max) * reward_mult * _floor_loop)))
	var gold_drop: LootDrop = LootDrop.new()
	parent_node.add_child(gold_drop)
	gold_drop.global_position = pos
	gold_drop.configure_gold(gold_amt)

	if randf() <= potion_chance:
		var pot_drop: LootDrop = LootDrop.new()
		parent_node.add_child(pot_drop)
		pot_drop.global_position = pos
		pot_drop.configure_item("health_potion", 1)

	if randf() <= gear_chance and not gear_pool.is_empty():
		var item_id: String = gear_pool[randi() % gear_pool.size()]
		var gear_drop: LootDrop = LootDrop.new()
		parent_node.add_child(gear_drop)
		gear_drop.global_position = pos
		gear_drop.configure_item(item_id, 1)


func _spawn_nest_loot(nest: SpiderNest) -> void:
	if nest == null:
		return
	var parent_node: Node = _get_room_loot_parent()
	if parent_node == null:
		return

	var diff: Dictionary = GameState.get_difficulty_info()
	var reward_mult: float = float(diff["reward_mult"])
	var gear_bonus: float = float(diff["gear_bonus"])
	var pos: Vector3 = nest.global_position + Vector3(0.0, 0.65, 0.0)

	var gold_amt: int = maxi(1, int(round(randi_range(18, 26) * reward_mult * _floor_loop)))
	var gold_drop: LootDrop = LootDrop.new()
	parent_node.add_child(gold_drop)
	gold_drop.global_position = pos
	gold_drop.configure_gold(gold_amt)

	if randf() <= 0.28:
		var pot_drop: LootDrop = LootDrop.new()
		parent_node.add_child(pot_drop)
		pot_drop.global_position = pos
		pot_drop.configure_item("health_potion", 1)

	var gear_chance: float = minf(0.38, 0.22 + gear_bonus * 0.35)
	if randf() <= gear_chance:
		var pool: Array = (
			[
				"venomfang_daggers", "serpentwood_longbow", "frostbone_battleaxe",
				"pyre_conduit_staff", "glacier_wand", "knight_plate", "ember_signet",
				"venomloop_ring", "serpent_torc", "venom_bangle", "guardian_charm",
				"elemental_ward_ring", "arachna_charm",
			]
			if _current_zone_index >= 4
			else [
				"cleaver_hatchet", "shadow_dirk", "hunters_shortbow", "oak_spellstaff",
				"sparkwood_wand", "crypt_brigandine", "apprentice_ring", "ember_signet",
				"fang_pendant", "iron_bracers", "venom_bangle",
			]
		)
		if nest.nest_variant == "poison":
			pool.append_array(["plague_carapace", "venomloop_ring", "grounded_talisman"])
		elif nest.nest_variant == "fire":
			pool.append_array(["cinder_mail", "hearthstone_amulet", "pyre_conduit_staff"])
		var item_id: String = pool[randi() % pool.size()]
		var gear_drop: LootDrop = LootDrop.new()
		parent_node.add_child(gear_drop)
		gear_drop.global_position = pos
		gear_drop.configure_item(item_id, 1)


func _spawn_spawner_loot(spawner: CultistSpawner) -> void:
	if spawner == null:
		return
	var parent_node: Node = _get_room_loot_parent()
	if parent_node == null:
		return
	var diff: Dictionary = GameState.get_difficulty_info()
	var reward_mult: float = float(diff["reward_mult"])
	var gear_bonus: float = float(diff["gear_bonus"])
	var pos: Vector3 = spawner.global_position + Vector3(0.0, 0.75, 0.0)

	var gold_amt: int = maxi(1, int(round(randi_range(20, 30) * reward_mult * _floor_loop)))
	var gold_drop: LootDrop = LootDrop.new()
	parent_node.add_child(gold_drop)
	gold_drop.global_position = pos
	gold_drop.configure_gold(gold_amt)

	# Shield obelisks always drop a health potion to help sustain during Azaroth's fight!
	if spawner.is_boss_shield_pylon or randf() <= 0.32:
		var pot_drop: LootDrop = LootDrop.new()
		parent_node.add_child(pot_drop)
		pot_drop.global_position = pos
		pot_drop.configure_item("health_potion", 1)

	if randf() <= minf(0.42, 0.25 + gear_bonus * 0.35):
		var pool: Array = [
			"pyre_conduit_staff", "glacier_wand", "voidlord_archstaff", "elder_rift_wand",
			"stormcoil_ring", "elemental_ward_ring", "azaroth_void_band",
			"soulfire_locket", "astral_pendant", "storm_cuffs", "celestial_manacles",
		]
		var item_id: String = pool[randi() % pool.size()]
		var gear_drop: LootDrop = LootDrop.new()
		parent_node.add_child(gear_drop)
		gear_drop.global_position = pos
		gear_drop.configure_item(item_id, 1)


func _spawn_boss_reward_chest() -> void:
	if _current_chunk == null:
		return
	var parent_node: Node = _get_room_loot_parent()
	if parent_node == null:
		return
	_active_chest = RewardChest.new()
	parent_node.add_child(_active_chest)
	_active_chest.global_position = _current_chunk.global_position + Vector3(0.0, 0.0, -2.5)
	_active_chest.setup(_floor_loop, parent_node)


func _spawn_wandering_merchant() -> void:
	if _current_chunk == null or (_active_merchant != null and is_instance_valid(_active_merchant)):
		return
	var parent_node: Node = _get_room_loot_parent()
	if parent_node == null:
		return

	var half_w: float = _current_chunk.room_size.x * 0.5
	var half_d: float = _current_chunk.room_size.y * 0.5
	var origin: Vector3 = _current_chunk.global_position
	var local_candidates: Array = [
		Vector3(-3.4, 0.0, -half_d + 3.8),
		Vector3(3.4, 0.0, -half_d + 3.8),
		Vector3(-minf(5.2, half_w - 2.8), 0.0, -half_d + 4.2),
		Vector3(minf(5.2, half_w - 2.8), 0.0, -half_d + 4.2),
		Vector3(0.0, 0.0, -half_d + 5.2),
	]
	var chosen: Vector3 = origin + Vector3(0.0, 0.0, -half_d + 4.8)
	for lc in local_candidates:
		var cand: Vector3 = origin + (lc as Vector3)
		if _current_chunk.is_world_point_clear(cand, 1.55):
			chosen = cand
			break

	_active_merchant = DungeonMerchant.new()
	parent_node.add_child(_active_merchant)
	_active_merchant.global_position = chosen


func _on_boss_phase_changed(new_phase: int) -> void:
	if new_phase != 2 or _current_chunk == null:
		return
	SoundManager.play_sfx("boss_roar", 1.0, 0.94, 0.04)
	var zone: Dictionary = _zones[_current_zone_index]
	if not zone.has("phase2_pillars"):
		return
	SoundManager.play_sfx("gate_slide", 0.85, 0.78, 0.04)
	var p2_torch: Color = zone.get("phase2_torch", Color(1.0, 0.18, 0.1, 1.0))
	var p2_glow: Color = zone.get("phase2_glow", Color(1.0, 0.25, 0.08, 1.0))
	var p2_stone: Color = (zone.get("pillar_color", Color(0.24, 0.12, 0.14, 1.0)) as Color).lerp(p2_glow.darkened(0.65), 0.35)
	_current_chunk.shift_pillars(
		_current_chunk.clamp_pillar_specs(zone["phase2_pillars"]),
		p2_stone,
		p2_glow,
		false,
		0.65
	)
	_current_chunk.apply_theme_shift(p2_torch, 4.2, p2_glow)


func _on_room_cleared() -> void:
	if _current_chunk == null:
		return
	SoundManager.set_boss_ambience(false)
	SoundManager.play_sfx("room_clear", 0.88, 1.0, 0.02)
	_zones_cleared_total += 1
	_clear_hazards()

	var current_zone: Dictionary = _zones[_current_zone_index]
	var is_last_zone: bool = _current_zone_index >= _zones.size() - 1
	var was_boss_room: bool = bool(current_zone.get("is_boss", false))
	var total_rooms: int = _zones.size()
	if was_boss_room:
		_bosses_killed_this_run += 1
		var b_id: String = str(current_zone.get("boss_type", "boss_warden"))
		var b_nm: String = str(current_zone.get("boss_name", "Dungeon Boss"))
		var b_mats: Dictionary = GameState.grant_boss_kill_materials(b_id)
		if not b_mats.is_empty():
			GameState.log_event("Boss Spoils: +%s" % GameState.format_material_yield(b_mats))
		GameState.boss_cutscene_requested.emit(b_id, b_nm, _bosses_killed_this_run, is_last_zone, GameState.selected_dungeon_id)

	if is_last_zone:
		_last_newly_unlocked_tier = GameState.record_run_completed()
		GameState.runs_won_this_session += 1
		var diff: Dictionary = GameState.get_difficulty_info()
		var conquest_bounty: int = int(round(180.0 * float(diff["reward_mult"]) * float(_floor_loop)))
		for p_node in GameState.get_all_players():
			if p_node is Player and (p_node as Player).inventory:
				(p_node as Player).inventory.add_gold(conquest_bounty)
		_current_chunk.shift_pillars([], Color.WHITE, Color.GOLD, false)
		_current_chunk.apply_theme_shift(Color(1.0, 0.86, 0.42, 1.0), 3.6, Color(1.0, 0.86, 0.35, 1.0))
		_spawn_boss_reward_chest()
		_spawn_wandering_merchant()

		var portal_label: String = "Keep Going or Claim Victory"
		if _current_chunk.zone_door:
			_current_chunk.zone_door.unlock_door(portal_label, false, true)
		GameState.report_room_cleared(_current_zone_index + 1, str(current_zone["name"]), portal_label)
		GameState.report_victory(_zones_cleared_total)

		var unlocked_map_msg: String = ""
		if not GameState.last_unlocked_dungeon_id.is_empty():
			var next_map_name: String = str(GameState.get_dungeon_def(GameState.last_unlocked_dungeon_id).get("name", ""))
			unlocked_map_msg = "  NEW MAP UNLOCKED: %s!" % next_map_name
		if _last_newly_unlocked_tier > 0:
			var unlocked_name: String = str(GameState.get_difficulty_info(_last_newly_unlocked_tier)["name"])
			GameState.log_event("RUN %d COMPLETE (+%dg Bounty)! Unlocked %s!%s Open the chest or return to Main Menu!" % [_floor_loop, conquest_bounty, unlocked_name, unlocked_map_msg])
		else:
			GameState.log_event("RUN %d COMPLETE (+%dg Bounty)!%s Open the chest, keep going (Run %d), or claim Victory!" % [_floor_loop, conquest_bounty, unlocked_map_msg, _floor_loop + 1])
	else:
		var next_zone: Dictionary = _zones[_current_zone_index + 1]
		var next_name: String = str(next_zone["name"])
		var is_boss_next: bool = bool(next_zone["is_boss"])
		if was_boss_room:
			_current_chunk.shift_pillars([], Color.WHITE, Color.GOLD, false)
			_current_chunk.apply_theme_shift(Color(1.0, 0.86, 0.42, 1.0), 3.4, Color(1.0, 0.86, 0.35, 1.0))
			_spawn_boss_reward_chest()
			GameState.heal_all_players(45)
		_spawn_wandering_merchant()
		if _preloaded_chunk != null and is_instance_valid(_preloaded_chunk):
			_preloaded_chunk.set_room_active(true)
		if _current_chunk.zone_door:
			_current_chunk.zone_door.unlock_door(next_name, is_boss_next, false)
		GameState.report_room_cleared(_current_zone_index + 1, str(current_zone["name"]), next_name)
		if was_boss_room:
			var b_name: String = str(current_zone.get("boss_name", "Boss"))
			GameState.log_event("%s DEFEATED! Open the Boss Reward Chest, then enter %s!" % [b_name, next_name])
		else:
			GameState.log_event("Room %d/%d Cleared! The North Gate slides open — walk right through into %s!" % [_current_zone_index + 1, total_rooms, next_name])


func _on_north_door_triggered(chunk: DungeonRoomChunk) -> void:
	if chunk != _current_chunk:
		return
	var next_idx: int = _current_zone_index + 1
	if next_idx < _zones.size():
		return

	# Completed all 13 rooms — open the post-run overlay so the player can either:
	# (1) Keep Going into an escalated harder consecutive run, OR
	# (2) Claim Victory & Return to Main Menu (plays the 3D Cave & Fire Pit Victory Scene)!
	GameState.request_difficulty_select(_last_newly_unlocked_tier, true)


func _on_victory_menu_requested() -> void:
	_sweep_remaining_gold_in_chunk(_current_chunk)
	var diff_info: Dictionary = GameState.get_difficulty_info()
	var armor_id: String = ""
	var weapon_id: String = ""
	var extracted_count: int = 0
	var players: Array = GameState.get_all_players()
	if not players.is_empty() and players[0] is Player:
		var p: Player = players[0] as Player
		if p.inventory:
			armor_id = str(p.inventory.equipped_armor.get("id", ""))
			weapon_id = str(p.inventory.equipped_weapon.get("id", ""))
			extracted_count = GameState.extract_inventory_to_stash(p.inventory)
	GameState.carried_run_state = {}

	var d_def: Dictionary = GameState.get_selected_dungeon_def()
	GameState.last_victory_summary = {
		"dungeon_id": str(d_def.get("id", "whispering_depths")),
		"dungeon_name": str(d_def.get("name", "Whispering Depths")),
		"final_boss_name": str(_zones[_zones.size() - 1].get("boss_name", "Azaroth")) if not _zones.is_empty() else "Azaroth",
		"total_rooms": _zones.size(),
		"cleared_tier": int(diff_info["tier"]),
		"cleared_tier_name": str(diff_info["name"]),
		"newly_unlocked_tier": _last_newly_unlocked_tier,
		"newly_unlocked_dungeon_id": GameState.last_unlocked_dungeon_id,
		"zones_cleared": _zones_cleared_total,
		"floor_loop": _floor_loop,
		"runs_in_streak": maxi(1, GameState.runs_won_this_session),
		"armor_id": armor_id,
		"weapon_id": weapon_id,
		"extracted_count": extracted_count,
	}
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/victory_screen.tscn")


func _on_next_difficulty_chosen(_tier: int, _keep_gear: bool) -> void:
	GameState.carried_run_state = {}
	GameState.current_run_loop = 1
	GameState.runs_won_this_session = 0
	get_tree().paused = false
	get_tree().reload_current_scene()


func _clear_all_chunks() -> void:
	if _current_chunk != null and is_instance_valid(_current_chunk):
		_current_chunk.queue_free()
	_current_chunk = null
	if _preloaded_chunk != null and is_instance_valid(_preloaded_chunk):
		_preloaded_chunk.queue_free()
	_preloaded_chunk = null
	for entry in _retiring_chunks:
		var n: Node = entry["node"]
		if is_instance_valid(n):
			n.queue_free()
	_retiring_chunks.clear()
	GameState.current_wall_rects = []


func _clear_enemies_and_nests() -> void:
	_active_enemies.clear()
	_active_nests.clear()
	if _enemy_container:
		for child in _enemy_container.get_children():
			child.queue_free()


func _clear_hazards() -> void:
	for h in _active_hazards:
		if is_instance_valid(h):
			h.queue_free()
	_active_hazards.clear()


func _clear_extra_loot() -> void:
	_active_chest = null
	_active_merchant = null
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
