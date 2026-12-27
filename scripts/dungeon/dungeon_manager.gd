class_name DungeonManager
extends Node
## Drives 8-room progressive dungeon runs transitioning from Cave Entrance into an Ancient Fortress & Citadel:
## - Dynamic variable room dimensions (smaller cozy caves, wide grottos, elongated fortress halls, colossal boss keep)
## - Progressive architectural themes (cave -> ruins -> fortress -> citadel) with vaulted ceiling art & randomized terrain depth
## - Shifting pillar terrain, boss Phase 2 shifts, rebalanced loot drops, and Boss Reward Chest.

const RUSHER_SCENE: PackedScene = preload("res://scenes/enemies/rusher_enemy.tscn")
const CULTIST_SCENE: PackedScene = preload("res://scenes/enemies/cultist_enemy.tscn")
const BRUTE_SCENE: PackedScene = preload("res://scenes/enemies/brute_enemy.tscn")
const SPIDER_SCENE: PackedScene = preload("res://scenes/enemies/spider_enemy.tscn")
const SPIDER_NEST_SCENE: PackedScene = preload("res://scenes/enemies/spider_nest.tscn")
const BOSS_SCENE: PackedScene = preload("res://scenes/enemies/boss_warden.tscn")
const HAZARD_ORB_SCENE: PackedScene = preload("res://scenes/enemies/hazard_orb.tscn")

@export var arena_path: NodePath = NodePath("../Arena")
@export var door_path: NodePath = NodePath("../Arena/ZoneDoor")
@export var atmosphere_path: NodePath = NodePath("../Arena/DungeonAtmosphere")
@export var world_env_path: NodePath = NodePath("../WorldEnvironment")
@export var terrain_container_path: NodePath = NodePath("../DynamicTerrain")
@export var enemy_container_path: NodePath = NodePath("../Enemies")
@export var loot_container_path: NodePath = NodePath("../Loot")
@export var heal_between_zones: int = 25

var _arena: Node3D
var _zone_door: ZoneDoor
var _atmosphere: DungeonAtmosphere
var _world_env: WorldEnvironment
var _terrain_container: Node3D
var _enemy_container: Node3D
var _loot_container: Node3D

var _floor_mat: StandardMaterial3D
var _wall_mat: ShaderMaterial
var _wall_north_header: StaticBody3D

var _active_pillars: Array = []
var _active_hazards: Array = []
var _active_enemies: Array = []
var _active_nests: Array = []
var _active_chest: RewardChest = null
var _active_merchant: DungeonMerchant = null
var _total_zone_enemies: int = 0

var _current_zone_index: int = 0
var _current_room_size: Vector2 = Vector2(24.0, 24.0)
var _current_wall_height: float = 5.6
var _current_theme_id: String = "cave"
var _floor_loop: int = 1
var _zones_cleared_total: int = 0
var _last_newly_unlocked_tier: int = 0
var _pending_spawn_timer: float = -1.0
var _pending_zone_data: Dictionary = {}
var _zones: Array = []


func _ready() -> void:
	_arena = get_node_or_null(arena_path) as Node3D
	_zone_door = get_node_or_null(door_path) as ZoneDoor
	_atmosphere = get_node_or_null(atmosphere_path) as DungeonAtmosphere
	_world_env = get_node_or_null(world_env_path) as WorldEnvironment
	_terrain_container = get_node_or_null(terrain_container_path) as Node3D
	_enemy_container = get_node_or_null(enemy_container_path) as Node3D
	_loot_container = get_node_or_null(loot_container_path) as Node3D

	_cache_arena_visuals()
	_build_zone_definitions()

	if _zone_door:
		_zone_door.player_entered_door.connect(_on_player_entered_door)
	GameState.run_next_difficulty_chosen.connect(_on_next_difficulty_chosen)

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

	var floor_body: StaticBody3D = _arena.get_node_or_null("Floor") as StaticBody3D
	if floor_body:
		var floor_mesh: MeshInstance3D = floor_body.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if floor_mesh and floor_mesh.mesh is BoxMesh:
			floor_mesh.mesh = (floor_mesh.mesh as BoxMesh).duplicate()
			_floor_mat = StandardMaterial3D.new()
			_floor_mat.roughness = 0.9
			DungeonTextures.apply_floor_texture(_floor_mat, "cave")
			floor_mesh.set_surface_override_material(0, _floor_mat)
		var floor_col: CollisionShape3D = floor_body.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if floor_col and floor_col.shape is BoxShape3D:
			floor_col.shape = (floor_col.shape as BoxShape3D).duplicate()

	_wall_mat = DungeonTextures.create_cutout_wall_material(Color(0.36, 0.34, 0.4, 1.0), 0.48, 0.0, "cave")
	var wall_names: Array = ["WallNorthLeft", "WallNorthRight", "WallSouth", "WallWest", "WallEast"]
	for w_name in wall_names:
		var wall_body: StaticBody3D = _arena.get_node_or_null(w_name) as StaticBody3D
		if wall_body == null:
			continue
		var wall_mesh: MeshInstance3D = wall_body.get_node_or_null("MeshInstance3D") as MeshInstance3D
		if wall_mesh and wall_mesh.mesh is BoxMesh:
			# Ensure every wall owns a unique BoxMesh so dynamic room resizing never bleeds across walls
			wall_mesh.mesh = (wall_mesh.mesh as BoxMesh).duplicate()
			wall_mesh.set_surface_override_material(0, _wall_mat)
		var wall_col: CollisionShape3D = wall_body.get_node_or_null("CollisionShape3D") as CollisionShape3D
		if wall_col and wall_col.shape is BoxShape3D:
			wall_col.shape = (wall_col.shape as BoxShape3D).duplicate()

	# Header wall block filling the space above the 3.2-tall North Gate up to the room ceiling
	_wall_north_header = StaticBody3D.new()
	_wall_north_header.name = "WallNorthHeader"
	_wall_north_header.collision_layer = 1
	_wall_north_header.collision_mask = 0
	var header_mesh: MeshInstance3D = MeshInstance3D.new()
	header_mesh.name = "MeshInstance3D"
	var h_box: BoxMesh = BoxMesh.new()
	h_box.size = Vector3(4.8, 2.4, 1.0)
	header_mesh.mesh = h_box
	header_mesh.set_surface_override_material(0, _wall_mat)
	_wall_north_header.add_child(header_mesh)
	var header_col: CollisionShape3D = CollisionShape3D.new()
	header_col.name = "CollisionShape3D"
	var h_shape: BoxShape3D = BoxShape3D.new()
	h_shape.size = Vector3(4.8, 2.4, 1.0)
	header_col.shape = h_shape
	_wall_north_header.add_child(header_col)
	_arena.add_child(_wall_north_header)


func _build_zone_definitions() -> void:
	# 8-room progressive journey: Cave Entrance -> Crystal Grotto -> Sunken Ruins -> Outer Fortress -> Inner Citadel Boss
	# Room sizes intentionally vary between compact arenas, wide grottos, long fortress halls, and a grand boss keep.
	_zones = [
		{
			"name": "Cave Entrance: Whispering Mouth",
			"theme": "cave",
			"base_size": Vector2(20.0, 21.0),
			"size_jitter": 1.2,
			"wall_height": 5.4,
			"floor_color": Color(0.24, 0.25, 0.21, 1.0),
			"wall_color": Color(0.32, 0.29, 0.25, 1.0),
			"torch_color": Color(1.0, 0.72, 0.38, 1.0),
			"torch_energy": 2.6,
			"fog_color": Color(0.10, 0.13, 0.15, 1.0),
			"pillar_color": Color(0.30, 0.28, 0.24, 1.0),
			"pillar_glow": Color(0.42, 0.88, 1.0, 1.0),
			"is_boss": false,
			"pillars": [
				{"pos": Vector3(-4.6, 0.0, -3.6), "size": Vector3(1.6, 3.6, 1.6)},
				{"pos": Vector3(4.6, 0.0, -3.6), "size": Vector3(1.6, 3.6, 1.6)},
				{"pos": Vector3(-4.6, 0.0, 3.8), "size": Vector3(1.5, 3.2, 1.5)},
				{"pos": Vector3(4.6, 0.0, 3.8), "size": Vector3(1.5, 3.2, 1.5)},
			],
			"hazards": [],
			"enemies": [
				{"type": "rusher", "pos": Vector3(-4.5, 0.2, -6.2)},
				{"type": "rusher", "pos": Vector3(4.5, 0.2, -6.2)},
				{"type": "spider", "pos": Vector3(-2.0, 0.2, -4.4)},
				{"type": "cultist", "pos": Vector3(0.0, 0.2, -7.2)},
			],
		},
		{
			"name": "Deep Cavern: Crystal Grotto",
			"theme": "cave",
			"base_size": Vector2(28.0, 22.0),
			"size_jitter": 1.6,
			"wall_height": 5.8,
			"floor_color": Color(0.18, 0.24, 0.23, 1.0),
			"wall_color": Color(0.24, 0.30, 0.29, 1.0),
			"torch_color": Color(0.46, 0.96, 0.72, 1.0),
			"torch_energy": 2.8,
			"fog_color": Color(0.07, 0.14, 0.14, 1.0),
			"pillar_color": Color(0.22, 0.30, 0.28, 1.0),
			"pillar_glow": Color(0.38, 0.96, 0.76, 1.0),
			"is_boss": false,
			"pillars": [
				{"pos": Vector3(-6.4, 0.0, -1.2), "size": Vector3(1.7, 3.8, 3.8)},
				{"pos": Vector3(6.4, 0.0, -1.2), "size": Vector3(1.7, 3.8, 3.8)},
				{"pos": Vector3(0.0, 0.0, -5.2), "size": Vector3(2.2, 4.0, 1.6)},
			],
			"hazards": [],
			"enemies": [
				{"type": "rusher", "pos": Vector3(-9.2, 0.2, -4.8)},
				{"type": "rusher", "pos": Vector3(9.2, 0.2, -4.8)},
				{"type": "spider_nest", "pos": Vector3(0.0, 0.0, -8.2)},
				{"type": "cultist", "pos": Vector3(-6.2, 0.2, -7.8)},
				{"type": "cultist", "pos": Vector3(6.2, 0.2, -7.8)},
			],
		},
		{
			"name": "Sunken Ruins: Timber Causeway",
			"theme": "ruins",
			"base_size": Vector2(20.0, 28.0),
			"size_jitter": 1.4,
			"wall_height": 5.8,
			"floor_color": Color(0.25, 0.21, 0.18, 1.0),
			"wall_color": Color(0.33, 0.26, 0.22, 1.0),
			"torch_color": Color(1.0, 0.54, 0.22, 1.0),
			"torch_energy": 2.9,
			"fog_color": Color(0.14, 0.10, 0.08, 1.0),
			"pillar_color": Color(0.30, 0.24, 0.20, 1.0),
			"pillar_glow": Color(1.0, 0.56, 0.20, 1.0),
			"is_boss": false,
			"pillars": [
				{"pos": Vector3(-4.0, 0.0, -3.0), "size": Vector3(1.6, 3.8, 3.2)},
				{"pos": Vector3(4.0, 0.0, -3.0), "size": Vector3(1.6, 3.8, 3.2)},
				{"pos": Vector3(-4.4, 0.0, 4.8), "size": Vector3(1.6, 3.6, 1.8)},
				{"pos": Vector3(4.4, 0.0, 4.8), "size": Vector3(1.6, 3.6, 1.8)},
			],
			"hazards": [
				{"pos": Vector3(-4.5, 0.0, 1.5), "offset": Vector3(9.0, 0.0, 0.0), "speed": 1.65},
			],
			"enemies": [
				{"type": "rusher", "pos": Vector3(-5.8, 0.2, -4.5)},
				{"type": "rusher", "pos": Vector3(5.8, 0.2, -4.5)},
				{"type": "cultist", "pos": Vector3(-3.8, 0.2, -10.0)},
				{"type": "cultist", "pos": Vector3(3.8, 0.2, -10.0)},
				{"type": "brute", "pos": Vector3(0.0, 0.2, -7.2)},
			],
		},
		{
			"name": "Sunken Ruins: Fallen Gatehouse",
			"theme": "ruins",
			"base_size": Vector2(28.0, 26.0),
			"size_jitter": 1.6,
			"wall_height": 6.2,
			"floor_color": Color(0.25, 0.22, 0.18, 1.0),
			"wall_color": Color(0.34, 0.28, 0.23, 1.0),
			"torch_color": Color(1.0, 0.64, 0.22, 1.0),
			"torch_energy": 3.0,
			"fog_color": Color(0.15, 0.11, 0.08, 1.0),
			"pillar_color": Color(0.32, 0.26, 0.22, 1.0),
			"pillar_glow": Color(1.0, 0.68, 0.24, 1.0),
			"is_boss": false,
			"pillars": [
				{"pos": Vector3(0.0, 0.0, 0.5), "size": Vector3(2.4, 4.2, 2.4)},
				{"pos": Vector3(-7.6, 0.0, -5.5), "size": Vector3(1.8, 3.8, 1.8)},
				{"pos": Vector3(7.6, 0.0, -5.5), "size": Vector3(1.8, 3.8, 1.8)},
				{"pos": Vector3(-7.6, 0.0, 5.2), "size": Vector3(1.8, 3.8, 1.8)},
				{"pos": Vector3(7.6, 0.0, 5.2), "size": Vector3(1.8, 3.8, 1.8)},
			],
			"hazards": [
				{"pos": Vector3(0.0, 0.0, -4.4), "offset": Vector3(0.0, 0.0, 8.8), "speed": 1.5},
			],
			"enemies": [
				{"type": "brute", "pos": Vector3(-4.6, 0.2, -5.8)},
				{"type": "brute", "pos": Vector3(4.6, 0.2, -5.8)},
				{"type": "cultist", "pos": Vector3(-8.8, 0.2, -9.0)},
				{"type": "cultist", "pos": Vector3(8.8, 0.2, -9.0)},
				{"type": "spider_nest", "pos": Vector3(0.0, 0.0, -8.8)},
			],
		},
		{
			"name": "Outer Fortress: Iron Bastion",
			"theme": "fortress",
			"base_size": Vector2(22.0, 22.0),
			"size_jitter": 1.4,
			"wall_height": 6.4,
			"floor_color": Color(0.18, 0.21, 0.27, 1.0),
			"wall_color": Color(0.24, 0.28, 0.35, 1.0),
			"torch_color": Color(0.52, 0.84, 1.0, 1.0),
			"torch_energy": 3.0,
			"fog_color": Color(0.08, 0.12, 0.18, 1.0),
			"pillar_color": Color(0.24, 0.28, 0.36, 1.0),
			"pillar_glow": Color(0.45, 0.88, 1.0, 1.0),
			"is_boss": false,
			"pillars": [
				{"pos": Vector3(-5.0, 0.0, -4.8), "size": Vector3(2.2, 4.0, 1.6)},
				{"pos": Vector3(5.0, 0.0, -4.8), "size": Vector3(2.2, 4.0, 1.6)},
				{"pos": Vector3(-3.2, 0.0, 2.4), "size": Vector3(1.6, 4.0, 1.6)},
				{"pos": Vector3(3.2, 0.0, 2.4), "size": Vector3(1.6, 4.0, 1.6)},
			],
			"hazards": [],
			"enemies": [
				{"type": "rusher", "pos": Vector3(-7.0, 0.2, -2.0)},
				{"type": "rusher", "pos": Vector3(7.0, 0.2, -2.0)},
				{"type": "spider", "pos": Vector3(-2.5, 0.2, -5.8)},
				{"type": "spider", "pos": Vector3(2.5, 0.2, -5.8)},
				{"type": "cultist", "pos": Vector3(-5.8, 0.2, -7.8)},
				{"type": "cultist", "pos": Vector3(5.8, 0.2, -7.8)},
				{"type": "brute", "pos": Vector3(0.0, 0.2, -0.8)},
			],
		},
		{
			"name": "Outer Fortress: Hall of Banners",
			"theme": "fortress",
			"base_size": Vector2(24.0, 30.0),
			"size_jitter": 1.5,
			"wall_height": 6.8,
			"floor_color": Color(0.21, 0.18, 0.26, 1.0),
			"wall_color": Color(0.28, 0.24, 0.34, 1.0),
			"torch_color": Color(0.88, 0.56, 1.0, 1.0),
			"torch_energy": 3.1,
			"fog_color": Color(0.11, 0.09, 0.16, 1.0),
			"pillar_color": Color(0.25, 0.21, 0.32, 1.0),
			"pillar_glow": Color(0.84, 0.48, 1.0, 1.0),
			"is_boss": false,
			"pillars": [
				{"pos": Vector3(-4.2, 0.0, -5.2), "size": Vector3(1.6, 4.2, 3.8)},
				{"pos": Vector3(4.2, 0.0, -5.2), "size": Vector3(1.6, 4.2, 3.8)},
				{"pos": Vector3(-7.4, 0.0, 3.2), "size": Vector3(1.8, 4.0, 2.8)},
				{"pos": Vector3(7.4, 0.0, 3.2), "size": Vector3(1.8, 4.0, 2.8)},
			],
			"hazards": [
				{"pos": Vector3(-6.8, 0.0, 0.0), "offset": Vector3(13.6, 0.0, 0.0), "speed": 1.8},
				{"pos": Vector3(6.8, 0.0, 6.2), "offset": Vector3(-13.6, 0.0, 0.0), "speed": 1.8},
			],
			"enemies": [
				{"type": "spider_nest", "pos": Vector3(-7.8, 0.0, -9.2)},
				{"type": "spider_nest", "pos": Vector3(7.8, 0.0, -9.2)},
				{"type": "rusher", "pos": Vector3(0.0, 0.2, -6.2)},
				{"type": "brute", "pos": Vector3(-6.2, 0.2, -2.5)},
				{"type": "brute", "pos": Vector3(6.2, 0.2, -2.5)},
				{"type": "cultist", "pos": Vector3(-2.6, 0.2, -11.4)},
				{"type": "cultist", "pos": Vector3(2.6, 0.2, -11.4)},
			],
		},
		{
			"name": "Inner Citadel: Obsidian Antechamber",
			"theme": "citadel",
			"base_size": Vector2(30.0, 24.0),
			"size_jitter": 1.5,
			"wall_height": 7.0,
			"floor_color": Color(0.18, 0.16, 0.22, 1.0),
			"wall_color": Color(0.24, 0.19, 0.27, 1.0),
			"torch_color": Color(1.0, 0.42, 0.36, 1.0),
			"torch_energy": 3.2,
			"fog_color": Color(0.14, 0.08, 0.12, 1.0),
			"pillar_color": Color(0.21, 0.17, 0.25, 1.0),
			"pillar_glow": Color(1.0, 0.38, 0.42, 1.0),
			"is_boss": false,
			"pillars": [
				{"pos": Vector3(-6.6, 0.0, -6.2), "size": Vector3(1.9, 4.6, 1.9)},
				{"pos": Vector3(6.6, 0.0, -6.2), "size": Vector3(1.9, 4.6, 1.9)},
				{"pos": Vector3(-6.6, 0.0, 0.0), "size": Vector3(1.9, 4.6, 1.9)},
				{"pos": Vector3(6.6, 0.0, 0.0), "size": Vector3(1.9, 4.6, 1.9)},
				{"pos": Vector3(-6.6, 0.0, 5.6), "size": Vector3(1.9, 4.6, 1.9)},
				{"pos": Vector3(6.6, 0.0, 5.6), "size": Vector3(1.9, 4.6, 1.9)},
			],
			"hazards": [],
			"enemies": [
				{"type": "brute", "pos": Vector3(-3.2, 0.2, -4.2)},
				{"type": "brute", "pos": Vector3(3.2, 0.2, -4.2)},
				{"type": "rusher", "pos": Vector3(-10.2, 0.2, -3.2)},
				{"type": "rusher", "pos": Vector3(10.2, 0.2, -3.2)},
				{"type": "cultist", "pos": Vector3(-9.6, 0.2, -8.6)},
				{"type": "cultist", "pos": Vector3(9.6, 0.2, -8.6)},
				{"type": "spider_nest", "pos": Vector3(0.0, 0.0, -8.8)},
			],
		},
		{
			"name": "Inner Citadel: The Warden's Keep",
			"theme": "citadel",
			"base_size": Vector2(32.0, 30.0),
			"size_jitter": 0.0,
			"wall_height": 7.8,
			"floor_color": Color(0.16, 0.13, 0.17, 1.0),
			"wall_color": Color(0.22, 0.16, 0.22, 1.0),
			"torch_color": Color(1.0, 0.34, 0.18, 1.0),
			"torch_energy": 3.5,
			"fog_color": Color(0.15, 0.07, 0.08, 1.0),
			"pillar_color": Color(0.18, 0.15, 0.22, 1.0),
			"pillar_glow": Color(1.0, 0.38, 0.16, 1.0),
			"is_boss": true,
			# Phase 1 boss arena: wide outer ring of 6 tall obsidian pillars
			"pillars": [
				{"pos": Vector3(-9.2, 0.0, -5.2), "size": Vector3(2.0, 5.0, 2.0)},
				{"pos": Vector3(9.2, 0.0, -5.2), "size": Vector3(2.0, 5.0, 2.0)},
				{"pos": Vector3(-9.2, 0.0, 5.2), "size": Vector3(2.0, 5.0, 2.0)},
				{"pos": Vector3(9.2, 0.0, 5.2), "size": Vector3(2.0, 5.0, 2.0)},
				{"pos": Vector3(-4.4, 0.0, -9.8), "size": Vector3(2.0, 5.4, 2.0)},
				{"pos": Vector3(4.4, 0.0, -9.8), "size": Vector3(2.0, 5.4, 2.0)},
			],
			# Phase 2 mid-fight terrain shift: inner cross of molten obelisks for nova cover
			"phase2_pillars": [
				{"pos": Vector3(-5.0, 0.0, -3.6), "size": Vector3(1.9, 5.2, 1.9)},
				{"pos": Vector3(5.0, 0.0, -3.6), "size": Vector3(1.9, 5.2, 1.9)},
				{"pos": Vector3(-5.0, 0.0, 4.2), "size": Vector3(1.9, 5.2, 1.9)},
				{"pos": Vector3(5.0, 0.0, 4.2), "size": Vector3(1.9, 5.2, 1.9)},
				{"pos": Vector3(0.0, 0.0, -8.8), "size": Vector3(2.6, 5.6, 1.8)},
			],
			"hazards": [],
			"enemies": [
				{"type": "boss_warden", "pos": Vector3(0.0, 0.2, -6.5)},
			],
		},
	]


func _start_zone(zone_idx: int, instant_terrain: bool = false) -> void:
	_current_zone_index = zone_idx
	var zone: Dictionary = _zones[zone_idx]
	var diff_info: Dictionary = GameState.get_difficulty_info()
	var zone_label: String = str(zone["name"])
	if _floor_loop > 1:
		zone_label = "%s (Run %d)" % [zone_label, _floor_loop]

	_clear_projectiles()
	_clear_hazards()
	_clear_loot()
	_active_enemies.clear()
	_active_nests.clear()
	_total_zone_enemies = (zone["enemies"] as Array).size()

	# Compute randomized room size variation (non-boss rooms subtly shift dimensions each run)
	var base_size: Vector2 = zone.get("base_size", Vector2(24.0, 24.0))
	var jitter: float = float(zone.get("size_jitter", 0.0))
	var room_w: float = base_size.x + (randf_range(-jitter, jitter) if jitter > 0.0 else 0.0)
	var room_d: float = base_size.y + (randf_range(-jitter, jitter) if jitter > 0.0 else 0.0)
	_current_room_size = Vector2(clampf(room_w, 18.0, 34.0), clampf(room_d, 19.0, 32.0))
	_current_wall_height = float(zone.get("wall_height", 5.8))
	_current_theme_id = str(zone.get("theme", "fortress"))

	GameState.current_room_half_size = _current_room_size * 0.5
	GameState.current_room_height = _current_wall_height

	_resize_arena_geometry(_current_room_size, _current_wall_height, _current_theme_id)
	_apply_zone_palette(zone)
	_reposition_players_to_entrance()

	var clamped_pillars: Array = _clamp_pillar_specs(zone["pillars"])
	var avoid_pts: Array = _gather_avoid_points(zone, clamped_pillars)
	if _atmosphere:
		_atmosphere.rebuild_for_room(
			_current_room_size,
			_current_wall_height,
			_current_theme_id,
			zone["wall_color"],
			zone["torch_color"],
			float(zone["torch_energy"]),
			zone["pillar_glow"],
			avoid_pts,
			bool(zone["is_boss"]),
			zone_idx == 0
		)

	if _zone_door:
		var seal_text: String = "SEALED — Defeat The Pillar Warden" if bool(zone["is_boss"]) else "SEALED — Defeat all enemies"
		_zone_door.set_theme(_current_theme_id, zone["wall_color"])
		_zone_door.lock_door(seal_text)

	GameState.report_boss_health("", 0, 1, 1, false)
	GameState.report_zone_changed(zone_idx + 1, _zones.size(), zone_label, _total_zone_enemies)

	_shift_pillars(
		clamped_pillars,
		zone["pillar_color"],
		zone["pillar_glow"],
		instant_terrain
	)

	if instant_terrain:
		_spawn_zone_encounters(zone)
		GameState.log_event("Entered Room 1/8 [%s]: %s — Defeat all enemies to unlock the North Gate!" % [str(diff_info["name"]), zone_label])
	else:
		_pending_zone_data = zone
		_pending_spawn_timer = 0.65
		if bool(zone["is_boss"]):
			GameState.log_event("FINAL ROOM (8/8): %s — Pillars rise from the keep floor!" % zone_label)
		else:
			GameState.log_event("Entered Room %d/8: %s — The chamber shifts!" % [zone_idx + 1, zone_label])


func _resize_arena_geometry(room_size: Vector2, wall_height: float, theme_id: String) -> void:
	if _arena == null:
		return
	var half_w: float = room_size.x * 0.5
	var half_d: float = room_size.y * 0.5
	var door_half: float = 2.2
	var wall_thick: float = 1.0
	var door_h: float = 3.2

	# Floor slab
	_set_box_body(_arena.get_node_or_null("Floor") as StaticBody3D, Vector3(0.0, -0.25, 0.0), Vector3(room_size.x + 1.2, 0.5, room_size.y + 1.2))

	# West, East, South walls
	_set_box_body(_arena.get_node_or_null("WallWest") as StaticBody3D, Vector3(-half_w, wall_height * 0.5, 0.0), Vector3(wall_thick, wall_height, room_size.y + 1.0))
	_set_box_body(_arena.get_node_or_null("WallEast") as StaticBody3D, Vector3(half_w, wall_height * 0.5, 0.0), Vector3(wall_thick, wall_height, room_size.y + 1.0))
	_set_box_body(_arena.get_node_or_null("WallSouth") as StaticBody3D, Vector3(0.0, wall_height * 0.5, half_d), Vector3(room_size.x + 1.6, wall_height, wall_thick))

	# North wall left & right segments flanking the 4.4-wide ZoneDoor opening
	var north_seg_w: float = maxf(1.2, half_w - door_half + 0.5)
	var north_seg_x: float = door_half + north_seg_w * 0.5
	_set_box_body(_arena.get_node_or_null("WallNorthLeft") as StaticBody3D, Vector3(-north_seg_x, wall_height * 0.5, -half_d), Vector3(north_seg_w, wall_height, wall_thick))
	_set_box_body(_arena.get_node_or_null("WallNorthRight") as StaticBody3D, Vector3(north_seg_x, wall_height * 0.5, -half_d), Vector3(north_seg_w, wall_height, wall_thick))

	# North wall header above the doorway up to the ceiling
	var header_h: float = maxf(0.4, wall_height - door_h)
	_set_box_body(_wall_north_header, Vector3(0.0, door_h + header_h * 0.5, -half_d), Vector3(door_half * 2.0 + 0.4, header_h, wall_thick))

	# Reposition North Gate flush with the resized north wall
	if _zone_door:
		_zone_door.position = Vector3(0.0, 0.0, -half_d)

	# Swap procedural floor & wall textures to match the current progression theme
	if _floor_mat:
		DungeonTextures.apply_floor_texture(_floor_mat, theme_id)


func _set_box_body(body: StaticBody3D, pos: Vector3, size: Vector3) -> void:
	if body == null:
		return
	body.position = pos
	var m: MeshInstance3D = body.get_node_or_null("MeshInstance3D") as MeshInstance3D
	if m and m.mesh is BoxMesh:
		(m.mesh as BoxMesh).size = size
	var c: CollisionShape3D = body.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if c and c.shape is BoxShape3D:
		(c.shape as BoxShape3D).size = size


func _apply_zone_palette(zone: Dictionary) -> void:
	var theme_id: String = str(zone.get("theme", "fortress"))
	if _floor_mat:
		_floor_mat.albedo_color = (zone["floor_color"] as Color).lightened(0.20)
	if _wall_mat:
		DungeonTextures.apply_cutout_wall_theme(
			_wall_mat,
			(zone["wall_color"] as Color).lightened(0.20),
			theme_id,
			0.44 if theme_id == "cave" else 0.48,
			0.08 if theme_id == "citadel" else 0.0
		)
	if _world_env and _world_env.environment:
		var fog_col: Color = zone.get("fog_color", Color(0.1, 0.1, 0.16, 1.0))
		_world_env.environment.fog_light_color = fog_col
		_world_env.environment.background_color = fog_col.darkened(0.55)


func _reposition_players_to_entrance() -> void:
	var half_d: float = _current_room_size.y * 0.5
	var spawn_z: float = maxf(2.0, half_d - 2.6)
	var players: Array = GameState.get_all_players()
	var count: int = players.size()
	for i in range(count):
		var player = players[i]
		if not is_instance_valid(player) or not (player is CharacterBody3D):
			continue
		var x_offset: float = (float(i) - float(count - 1) * 0.5) * 1.8
		player.global_position = Vector3(x_offset, 0.2, spawn_z)
		player.velocity = Vector3.ZERO


func _clamp_pos_inside_room(raw_pos: Vector3, margin_x: float = 2.4, margin_z: float = 2.6) -> Vector3:
	var max_x: float = maxf(2.0, _current_room_size.x * 0.5 - margin_x)
	var max_z: float = maxf(2.0, _current_room_size.y * 0.5 - margin_z)
	return Vector3(
		clampf(raw_pos.x, -max_x, max_x),
		raw_pos.y,
		clampf(raw_pos.z, -max_z, max_z)
	)


func _clamp_pillar_specs(raw_pillars: Array) -> Array:
	var out: Array = []
	for spec in raw_pillars:
		var sz: Vector3 = spec["size"]
		var p: Vector3 = _clamp_pos_inside_room(spec["pos"], sz.x * 0.5 + 2.2, sz.z * 0.5 + 2.8)
		out.append({"pos": p, "size": sz})
	return out


func _gather_avoid_points(zone: Dictionary, clamped_pillars: Array) -> Array:
	var half_d: float = _current_room_size.y * 0.5
	var pts: Array = [
		Vector3(0.0, 0.0, half_d - 2.6), # Player entrance spawn
		Vector3(0.0, 0.0, -half_d + 2.2), # North Gate area
		Vector3(0.0, 0.0, -2.5), # Boss chest / center focus
	]
	for spec in clamped_pillars:
		pts.append(spec["pos"])
	for e_spec in zone["enemies"]:
		pts.append(_clamp_pos_inside_room(e_spec["pos"], 2.2, 2.5))
	for h_spec in zone["hazards"]:
		pts.append(_clamp_pos_inside_room(h_spec["pos"], 2.2, 2.5))
	return pts


func _shift_pillars(layout: Array, stone_color: Color, glow_color: Color, instant: bool = false, warning_delay: float = 0.35) -> void:
	if _terrain_container == null:
		return

	for old_pillar in _active_pillars:
		if is_instance_valid(old_pillar) and old_pillar is ShiftingPillar:
			if instant:
				old_pillar.queue_free()
			else:
				old_pillar.sink_into_ground(0.75)
	_active_pillars.clear()

	if not instant and not layout.is_empty():
		GameState.request_camera_shake(0.38, 0.75)

	for spec in layout:
		var pillar: ShiftingPillar = ShiftingPillar.new()
		_terrain_container.add_child(pillar)
		pillar.global_position = spec["pos"]
		pillar.configure(spec["size"], stone_color, glow_color, _current_theme_id)
		if instant:
			pillar.snap_raised()
		else:
			pillar.rise_from_ground(warning_delay, 0.85)
		_active_pillars.append(pillar)


func _spawn_zone_encounters(zone: Dictionary) -> void:
	if _enemy_container == null:
		return

	var diff: Dictionary = GameState.get_difficulty_info()
	var loop_hp: float = 1.0 + float(_floor_loop - 1) * 0.25
	var loop_dmg: float = 1.0 + float(_floor_loop - 1) * 0.18
	var hp_mult: float = float(diff["hp_mult"]) * loop_hp
	var dmg_mult: float = float(diff["damage_mult"]) * loop_dmg
	var spd_mult: float = float(diff["speed_mult"])

	for h_spec in zone["hazards"]:
		var orb = HAZARD_ORB_SCENE.instantiate()
		_enemy_container.add_child(orb)
		var start_p: Vector3 = _clamp_pos_inside_room(h_spec["pos"], 2.4, 2.8)
		var raw_end: Vector3 = start_p + (h_spec["offset"] as Vector3)
		var clamped_end: Vector3 = _clamp_pos_inside_room(raw_end, 2.4, 2.8)
		orb.global_position = start_p
		if orb is HazardOrb:
			orb.patrol_offset = clamped_end - start_p
			orb.patrol_speed = float(h_spec["speed"]) * spd_mult
		_active_hazards.append(orb)

	for e_spec in zone["enemies"]:
		var e_type: String = str(e_spec["type"])
		var scene: PackedScene = _scene_for_enemy_type(e_type)
		if scene == null:
			continue
		var enemy = scene.instantiate()
		_enemy_container.add_child(enemy)
		enemy.global_position = _clamp_pos_inside_room(e_spec["pos"], 2.2, 2.5)
		if enemy is SpiderNest:
			enemy.global_position.y = 0.0
			if not is_equal_approx(hp_mult, 1.0) or not is_equal_approx(dmg_mult, 1.0) or not is_equal_approx(spd_mult, 1.0):
				enemy.apply_difficulty_scale(hp_mult, dmg_mult, spd_mult)
			enemy.spider_spawned.connect(_on_nest_spider_spawned)
			enemy.nest_destroyed.connect(_on_nest_destroyed)
			_active_nests.append(enemy)
		elif enemy is EnemyBase:
			if not is_equal_approx(hp_mult, 1.0) or not is_equal_approx(dmg_mult, 1.0) or not is_equal_approx(spd_mult, 1.0):
				enemy.apply_difficulty_scale(hp_mult, dmg_mult, spd_mult)
			enemy.enemy_died.connect(_on_enemy_died)
			_active_enemies.append(enemy)
		if enemy is BossWarden:
			enemy.phase_changed.connect(_on_boss_phase_changed)

	_report_remaining_threats()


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
		"boss_warden":
			return BOSS_SCENE
		_:
			return RUSHER_SCENE


func _get_remaining_threats() -> int:
	return _active_enemies.size() + _active_nests.size()


func _report_remaining_threats() -> void:
	var rem: int = _get_remaining_threats()
	_total_zone_enemies = maxi(_total_zone_enemies, rem)
	GameState.report_enemies_remaining(rem, _total_zone_enemies)


func _on_nest_spider_spawned(spider: SpiderEnemy) -> void:
	if spider == null or not is_instance_valid(spider):
		return
	spider.enemy_died.connect(_on_enemy_died)
	_active_enemies.append(spider)
	_total_zone_enemies += 1
	_report_remaining_threats()


func _on_nest_destroyed(nest: SpiderNest) -> void:
	_spawn_nest_loot(nest)
	_active_nests.erase(nest)
	_report_remaining_threats()
	if _get_remaining_threats() <= 0:
		_on_room_cleared()


func _on_enemy_died(enemy: EnemyBase) -> void:
	if enemy != null and enemy.drops_loot:
		_spawn_enemy_loot(enemy)
	_active_enemies.erase(enemy)
	_report_remaining_threats()

	if _get_remaining_threats() <= 0:
		_on_room_cleared()


func _spawn_enemy_loot(enemy: EnemyBase) -> void:
	if enemy == null or enemy is BossWarden or not enemy.drops_loot:
		return
	var parent_node: Node = _loot_container if _loot_container else get_tree().current_scene
	if parent_node == null:
		return

	var diff: Dictionary = GameState.get_difficulty_info()
	var reward_mult: float = float(diff["reward_mult"])
	var gear_bonus: float = float(diff["gear_bonus"])
	var tier: int = int(diff["tier"])
	var pos: Vector3 = enemy.global_position + Vector3(0.0, 0.55, 0.0)

	# Rebalanced gold drops so full shop completion takes several runs
	var gold_min: int = 5
	var gold_max: int = 10
	var potion_chance: float = 0.34
	var gear_chance: float = 0.25 + gear_bonus
	var gear_pool: Array = ["crypt_brigandine", "tempered_blade", "ember_signet", "fury_elixir"]

	if enemy is BruteEnemy:
		gold_min = 16
		gold_max = 26
		potion_chance = 0.65
		gear_chance = minf(0.85, 0.55 + gear_bonus)
		gear_pool = ["knight_plate", "ember_cuirass", "crimson_fang", "guardian_charm", "fury_elixir"]
		if tier >= 3:
			gear_pool.append("obsidian_reaver")
	elif enemy is CultistEnemy:
		gold_min = 8
		gold_max = 15
		potion_chance = 0.40
		gear_chance = minf(0.75, 0.32 + gear_bonus)
		gear_pool = ["crypt_brigandine", "knight_plate", "ember_signet", "guardian_charm", "fury_elixir"]
	elif enemy is SpiderEnemy:
		gold_min = 4
		gold_max = 8
		potion_chance = 0.24
		gear_chance = minf(0.60, 0.18 + gear_bonus)
		gear_pool = ["crypt_brigandine", "tempered_blade", "ember_signet", "fury_elixir"]
	elif _current_zone_index >= 3:
		gear_pool.append("knight_plate")

	# Always drop gold coins scaled by difficulty
	var gold_amt: int = maxi(1, int(round(randi_range(gold_min, gold_max) * reward_mult * _floor_loop)))
	var gold_drop: LootDrop = LootDrop.new()
	parent_node.add_child(gold_drop)
	gold_drop.global_position = pos
	gold_drop.configure_gold(gold_amt)

	# Chance to drop a Health Potion
	if randf() <= potion_chance:
		var pot_drop: LootDrop = LootDrop.new()
		parent_node.add_child(pot_drop)
		pot_drop.global_position = pos
		pot_drop.configure_item("health_potion", 1)

	# Chance to drop armor, weapon, relic, or Fury Elixir
	if randf() <= gear_chance and not gear_pool.is_empty():
		var item_id: String = gear_pool[randi() % gear_pool.size()]
		var gear_drop: LootDrop = LootDrop.new()
		parent_node.add_child(gear_drop)
		gear_drop.global_position = pos
		gear_drop.configure_item(item_id, 1)


func _spawn_nest_loot(nest: SpiderNest) -> void:
	if nest == null:
		return
	var parent_node: Node = _loot_container if _loot_container else get_tree().current_scene
	if parent_node == null:
		return

	var diff: Dictionary = GameState.get_difficulty_info()
	var reward_mult: float = float(diff["reward_mult"])
	var gear_bonus: float = float(diff["gear_bonus"])
	var pos: Vector3 = nest.global_position + Vector3(0.0, 0.65, 0.0)

	var gold_amt: int = maxi(1, int(round(randi_range(14, 22) * reward_mult * _floor_loop)))
	var gold_drop: LootDrop = LootDrop.new()
	parent_node.add_child(gold_drop)
	gold_drop.global_position = pos
	gold_drop.configure_gold(gold_amt)

	if randf() <= 0.55:
		var pot_drop: LootDrop = LootDrop.new()
		parent_node.add_child(pot_drop)
		pot_drop.global_position = pos
		pot_drop.configure_item("health_potion", 1)

	var gear_chance: float = minf(0.82, 0.48 + gear_bonus)
	if randf() <= gear_chance:
		var pool: Array = ["crypt_brigandine", "knight_plate", "crimson_fang", "ember_signet", "guardian_charm", "fury_elixir"]
		var item_id: String = pool[randi() % pool.size()]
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


func _spawn_wandering_merchant() -> void:
	if _active_merchant and is_instance_valid(_active_merchant):
		return
	var parent_node: Node = _loot_container if _loot_container else get_tree().current_scene
	if parent_node == null:
		return

	var half_w: float = _current_room_size.x * 0.5
	var half_d: float = _current_room_size.y * 0.5
	var candidates: Array = [
		Vector3(-minf(4.8, half_w - 2.6), 0.0, -half_d + 3.4),
		Vector3(minf(4.8, half_w - 2.6), 0.0, -half_d + 3.4),
		Vector3(-minf(4.2, half_w - 2.6), 0.0, -half_d + 5.6),
		Vector3(minf(4.2, half_w - 2.6), 0.0, -half_d + 5.6),
	]
	var chosen: Vector3 = candidates[0]
	for cand in candidates:
		var clear: bool = true
		for p in _active_pillars:
			if is_instance_valid(p) and p is Node3D:
				var p_pos: Vector3 = (p as Node3D).global_position
				if Vector2(cand.x - p_pos.x, cand.z - p_pos.z).length() < 2.8:
					clear = false
					break
		if clear:
			chosen = cand
			break

	_active_merchant = DungeonMerchant.new()
	parent_node.add_child(_active_merchant)
	_active_merchant.global_position = chosen


func _on_boss_phase_changed(new_phase: int) -> void:
	if new_phase != 2:
		return
	var zone: Dictionary = _zones[_current_zone_index]
	if not zone.has("phase2_pillars"):
		return
	_shift_pillars(
		_clamp_pillar_specs(zone["phase2_pillars"]),
		Color(0.24, 0.12, 0.14, 1.0),
		Color(1.0, 0.25, 0.08, 1.0),
		false,
		0.65
	)
	if _atmosphere:
		_atmosphere.set_theme(Color(1.0, 0.18, 0.1, 1.0), 4.2, Color(1.0, 0.25, 0.08, 1.0))


func _on_room_cleared() -> void:
	_zones_cleared_total += 1
	_clear_hazards()

	var current_zone: Dictionary = _zones[_current_zone_index]
	var is_last_zone: bool = _current_zone_index >= _zones.size() - 1

	if is_last_zone:
		_last_newly_unlocked_tier = GameState.record_run_completed()
		_shift_pillars([], Color.WHITE, Color.GOLD, false)
		if _atmosphere:
			_atmosphere.set_theme(Color(1.0, 0.86, 0.42, 1.0), 3.6, Color(1.0, 0.86, 0.35, 1.0))
		_spawn_boss_reward_chest()
		_spawn_wandering_merchant()

		var portal_label: String = "Choose Next Difficulty"
		if _zone_door:
			_zone_door.unlock_door(portal_label, false, true)
		GameState.report_room_cleared(_current_zone_index + 1, str(current_zone["name"]), portal_label)
		GameState.report_victory(_zones_cleared_total)

		if _last_newly_unlocked_tier > 0:
			var unlocked_name: String = str(GameState.get_difficulty_info(_last_newly_unlocked_tier)["name"])
			GameState.log_event("RUN COMPLETE! Unlocked %s! Open the Chest, sell spare gear to the Merchant, then enter the golden gate!" % unlocked_name)
		else:
			GameState.log_event("RUN COMPLETE! Open the Boss Chest, sell spare gear to the Merchant, then walk through the golden gate!")
	else:
		var next_zone: Dictionary = _zones[_current_zone_index + 1]
		var next_name: String = str(next_zone["name"])
		var is_boss_next: bool = bool(next_zone["is_boss"])
		_spawn_wandering_merchant()
		if _zone_door:
			_zone_door.unlock_door(next_name, is_boss_next, false)
		GameState.report_room_cleared(_current_zone_index + 1, str(current_zone["name"]), next_name)
		GameState.log_event("Room %d/8 Cleared! Sell extra gear to the Merchant (E) or walk through the North Gate to %s." % [_current_zone_index + 1, next_name])


func _on_player_entered_door() -> void:
	var next_idx: int = _current_zone_index + 1
	if next_idx >= _zones.size():
		# Completed all 8 rooms — open the Difficulty Selection overlay!
		GameState.request_difficulty_select(_last_newly_unlocked_tier, true)
		return
	GameState.heal_all_players(heal_between_zones)
	_start_zone(next_idx, false)


func _on_next_difficulty_chosen(_tier: int, keep_gear: bool) -> void:
	if not keep_gear:
		get_tree().paused = false
		get_tree().reload_current_scene()
		return
	_floor_loop += 1
	_last_newly_unlocked_tier = 0
	GameState.heal_all_players(999)
	_start_zone(0, false)


func _clear_hazards() -> void:
	for h in _active_hazards:
		if is_instance_valid(h):
			h.queue_free()
	_active_hazards.clear()


func _clear_loot() -> void:
	if _active_chest and is_instance_valid(_active_chest):
		_active_chest.queue_free()
	_active_chest = null
	if _active_merchant and is_instance_valid(_active_merchant):
		_active_merchant.queue_free()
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
