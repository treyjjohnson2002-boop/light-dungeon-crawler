class_name MenuTrophyHallScene
extends Node3D
## Full walkable 3D Home Cabin & Outdoor Yard diorama shown behind the Main Menu's
## Trophy/Cabin Tab AND explored interactively in First-Person!
## Features:
## - Spacious 21x15m textured log-and-stone cabin with peaked shingled roof, exposed
##   timber rafters & knee-braces, framed curtained windows, river-stone chimney & mantle,
##   covered front porch, steps, carved sign, and hinged front door.
## - Built-in homey decor: woven area rugs, tapestries, potted herbs & ferns, entry coat
##   rack, welcome mat, hanging beam lanterns, firewood rack, fireplace kettle & painting.
## - North Grand Trophy Sanctuary (8 Boss pedestals + kill piles) & West Wall of Achievements.
## - Expandable East Armory & Study Wing (x: 10.5..18.0, z: -7.5..-0.1) with twin curtained windows.
## - Twilight pine clearing with stone paths, Oakhaven Outfitter shop stall (Garrick),
##   and Whispering Cave Dungeon Waygate.
## - Strict OmniLight3D budget (<= 8 total) for smooth GL Compatibility / mobile performance.

signal cabin_shop_requested
signal cabin_cosmetics_requested
signal cabin_dungeon_launch_requested
signal cabin_armory_requested
signal cabin_stash_requested
signal cabin_inspect_message(title: String, body: String, accent: Color)

const CABIN_FLOOR_Y: float = 0.30
const CABIN_HALF_W: float = 10.5
const CABIN_NORTH_Z: float = -8.5
const CABIN_SOUTH_Z: float = 6.5
const CABIN_CENTER_Z: float = -1.0
const CABIN_WALL_H: float = 5.0
const PORCH_FRONT_Z: float = 9.0
const STEPS_END_Z: float = 10.4
const SHOP_POS: Vector3 = Vector3(10.5, 0.0, 20.0)
const WAYGATE_POS: Vector3 = Vector3(-11.8, 0.0, 22.0)
const BARRIER_CENTER: Vector2 = Vector2(0.0, 2.0)
const BARRIER_RADIUS: float = 31.8

const PLAYER_EYE_HEIGHT: float = 1.62
const PLAYER_RADIUS: float = 0.42
const WALK_SPEED: float = 4.6
const SPRINT_SPEED: float = 7.4
const DASH_SPEED: float = 14.2
const DASH_DURATION: float = 0.18
const DASH_COOLDOWN: float = 0.48
const DASH_DOUBLE_TAP_MS: int = 320
const JUMP_VELOCITY: float = 5.4
const GRAVITY: float = 16.0

# Diorama camera (frames the North Trophy Hall interior)
var _cam: Camera3D
var _default_cam_pos: Vector3 = Vector3(2.2, 3.85, -9.2)
var _default_cam_look: Vector3 = Vector3(-1.3, 2.2, -16.8)
var _target_cam_pos: Vector3 = Vector3(2.2, 3.85, -9.2)
var _target_cam_look: Vector3 = Vector3(-1.3, 2.2, -16.8)
var _current_look: Vector3 = Vector3(-1.3, 2.2, -16.8)

# Scene node refs
var _env: Environment = null
var _pedestals: Dictionary = {} # boss_id -> info dict
var _kill_piles_root: Node3D = null
var _achievements_wall_root: Node3D = null
var _achievement_plaques_root: Node3D = null
var _achievement_gem_pivots: Array = []

var _dynamic_wing_root: Node3D = null
var _dynamic_vault_root: Node3D = null
var _base_stash_root: Node3D = null
var _dynamic_furniture_root: Node3D = null
var _dynamic_upgrades_root: Node3D = null
var _dynamic_wardrobe_root: Node3D = null
var _quest_board_root: Node3D = null

var _front_door_pivot: Node3D = null
var _front_door_open: bool = false
var _front_door_angle: float = 0.0
var _west_door_pivot: Node3D = null
var _west_door_open: bool = false
var _west_door_angle: float = 0.0
var _east_garden_door_pivot: Node3D = null
var _east_garden_door_open: bool = false
var _east_garden_door_angle: float = 0.0

# Controlled OmniLight3D budget (<= 8 total across scene + shop + waygate!)
var _central_ceiling_light: OmniLight3D = null
var _fireplace_light: OmniLight3D = null
var _dais_light: OmniLight3D = null
var _vault_light: OmniLight3D = null
var _armory_light: OmniLight3D = null
var _porch_light: OmniLight3D = null
var _shop_info: Dictionary = {}
var _waygate_info: Dictionary = {}
var _barrier_info: Dictionary = {}
var _camp_info: Dictionary = {}
var _waygate_open_amount: float = 0.0
var _waygate_was_open: bool = false
var _hearth_fire_vfx: Node3D = null

# Dynamic animated prop references from furniture & upgrades
var _furn_colliders: Array = []
var _furn_interactables: Array = []
var _wardrobe_colliders: Array = []
var _wardrobe_interactables: Array = []
var _quest_colliders: Array = []
var _quest_interactables: Array = []
var _stash_colliders: Array = []
var _stash_interactables: Array = []
var _vault_colliders: Array = []
var _vault_interactables: Array = []
var _vault_west_x: float = -16.5
var _armory_forge_colliders: Array = []
var _armory_forge_interactables: Array = []
var _shop_colliders: Array = []
var _waygate_colliders: Array = []
var _barrier_colliders: Array = []
var _camp_colliders: Array = []
var _camp_interactables: Array = []
var _static_colliders: Array = []
var _all_colliders: Array = []
var _all_interactables: Array = []

var _animated_flames: Array = []
var _animated_potions: Array = []
var _floating_candles: Array = []
var _magic_crystals: Array = []
var _chest_lid_pivot: Node3D = null
var _chest_open: bool = false
var _chest_lid_angle: float = 0.0
var _lute_pivot: Node3D = null
var _lute_strum_timer: float = 0.0
var _chandelier_pivot: Node3D = null
var _hearthstone_pivot: Node3D = null
var _hearth_stoke_timer: float = 0.0
var _emblem_outer_ring: Node3D = null
var _emblem_inner_ring: Node3D = null
var _emblem_core_gem: Node3D = null
var _emblem_rune_mat: StandardMaterial3D = null

# First-person explore state
var _explore_mode: bool = false
var _explore_paused_input: bool = false
var _fp_pos: Vector3 = Vector3(0.0, CABIN_FLOOR_Y, 4.2)
var _fp_vel_y: float = 0.0
var _fp_yaw: float = 0.0 # 0 faces -Z (North toward Trophy Sanctuary)
var _fp_pitch: float = -0.04
var _fp_head_bob: float = 0.0
var _step_accum: float = 0.0
var _step_alt: bool = false
var _last_shift_press_ms: int = -10000
var _dash_queued: bool = false
var _dash_timer: float = 0.0
var _dash_cooldown: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD
var _touch_move_vec: Vector2 = Vector2.ZERO
var _in_yard_ambience: bool = false
var _best_interactable: Dictionary = {}

var _focused_boss_id: String = ""
var _time: float = 0.0
var _pulse_pedestal_id: String = ""
var _pulse_timer: float = 0.0
var _is_refreshing: bool = false
var _refresh_queued: bool = false
var _last_cabin_sig: String = ""
var _last_trophy_sig: String = ""


func _clear_children(parent: Node) -> void:
	if parent == null:
		return
	var children: Array = parent.get_children()
	for child in children:
		parent.remove_child(child)
		child.queue_free()


func _ready() -> void:
	_build_environment()
	_build_exterior_yard()
	_build_cabin_architecture()
	_build_trophy_hall_wing()
	_build_fireplace()
	_build_homey_details()
	_build_magical_details()
	_build_ambient_embers()
	_build_boss_pedestals()
	_build_achievements_wall()

	_kill_piles_root = Node3D.new()
	_kill_piles_root.name = "KillPilesRoot"
	add_child(_kill_piles_root)

	_dynamic_wing_root = Node3D.new()
	_dynamic_wing_root.name = "DynamicWingRoot"
	add_child(_dynamic_wing_root)

	_dynamic_vault_root = Node3D.new()
	_dynamic_vault_root.name = "DynamicVaultRoot"
	add_child(_dynamic_vault_root)

	_base_stash_root = Node3D.new()
	_base_stash_root.name = "BaseStashRoot"
	add_child(_base_stash_root)
	var st_res: Dictionary = CabinFurnitureBuilder.build_base_stash_station(_base_stash_root, Vector3(5.8, CABIN_FLOOR_Y, -7.4))
	_stash_colliders = st_res.get("colliders", [])
	_stash_interactables = st_res.get("interactables", [])

	_dynamic_upgrades_root = Node3D.new()
	_dynamic_upgrades_root.name = "DynamicUpgradesRoot"
	add_child(_dynamic_upgrades_root)

	_dynamic_furniture_root = Node3D.new()
	_dynamic_furniture_root.name = "DynamicFurnitureRoot"
	add_child(_dynamic_furniture_root)

	_dynamic_wardrobe_root = Node3D.new()
	_dynamic_wardrobe_root.name = "DynamicWardrobeRoot"
	add_child(_dynamic_wardrobe_root)

	_quest_board_root = Node3D.new()
	_quest_board_root.name = "QuestBoardRoot"
	add_child(_quest_board_root)

	var qb: Dictionary = CabinFurnitureBuilder.build_quest_board(_quest_board_root, Vector3(2.8, CABIN_FLOOR_Y, 5.65))
	_quest_colliders = qb.get("colliders", [])
	_quest_interactables = qb.get("interactables", [])

	_shop_info = CabinFurnitureBuilder.build_outdoor_shop_stall(self, SHOP_POS, -150.0)
	_shop_colliders = _shop_info.get("colliders", [])

	_waygate_info = CabinFurnitureBuilder.build_outdoor_waygate(self, WAYGATE_POS)
	_waygate_colliders = _waygate_info.get("colliders", [])

	CabinCampBuilder.build_background_scenery(self)
	_barrier_info = CabinCampBuilder.build_magical_barrier(self, Vector3(BARRIER_CENTER.x, 0.0, BARRIER_CENTER.y), BARRIER_RADIUS)
	_barrier_colliders = _barrier_info.get("colliders", [])
	_camp_info = CabinCampBuilder.build_refugee_camp(self)
	_camp_colliders = _camp_info.get("colliders", [])
	_camp_interactables = _camp_info.get("interactables", [])

	refresh_trophies()
	refresh_cabin_visuals()

	GameState.visual_settings_changed.connect(_apply_brightness)
	GameState.camera_settings_changed.connect(_apply_camera_fov)
	GameState.cabin_progress_changed.connect(request_refresh_cabin_visuals)
	GameState.stash_changed.connect(request_refresh_cabin_visuals)
	GameState.meta_progress_changed.connect(request_refresh_cabin_visuals)


func _apply_brightness() -> void:
	GameState.apply_brightness_to_environment(_env, 1.15, 0.56)


func _apply_camera_fov() -> void:
	if _cam != null and _explore_mode:
		_cam.fov = clampf(GameState.camera_fov, 50.0, 130.0)


func _build_environment() -> void:
	var world_env: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = RealismPass.create_dda_sky()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.56, 0.46, 0.78, 1.0)
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.10
	env.glow_enabled = true
	env.glow_intensity = 0.48
	env.glow_strength = 0.94
	env.glow_bloom = 0.18
	env.adjustment_enabled = true
	env.adjustment_brightness = 0.94
	env.adjustment_contrast = 1.07
	env.adjustment_saturation = 1.18
	env.fog_enabled = true
	env.fog_light_color = Color(0.54, 0.44, 0.64, 1.0)
	env.fog_density = 0.0042
	RealismPass.configure_pc_ultra_environment(env, "cabin")
	_env = env
	_apply_brightness()
	world_env.environment = env
	add_child(world_env)

	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.light_color = Color(1.0, 0.90, 0.72, 1.0)
	moon.light_energy = 0.86
	moon.shadow_enabled = not GameState.is_mobile_platform()
	moon.shadow_blur = 1.8
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	moon.rotation_degrees = Vector3(-40.0, -34.0, 0.0)
	add_child(moon)

	_cam = Camera3D.new()
	_cam.current = true
	_cam.fov = 58.0
	_cam.near = 0.12
	_cam.far = 180.0
	add_child(_cam)
	_cam.position = _default_cam_pos
	_cam.look_at(_default_cam_look, Vector3.UP)


func _build_exterior_yard() -> void:
	var grass_mat: StandardMaterial3D = CabinTextures.make_textured_mat(
		"meadow_grass", Color(0.38, 0.66, 0.24, 1.0), 0.28, 0.0, 0.78, 0.45
	)

	var yard_box: BoxMesh = BoxMesh.new()
	yard_box.size = Vector3(190.0, 0.6, 170.0)
	yard_box.material = grass_mat
	var yard_mi: MeshInstance3D = MeshInstance3D.new()
	yard_mi.mesh = yard_box
	yard_mi.position = Vector3(0.0, -0.3, 2.0)
	add_child(yard_mi)

	# Organic irregular weathered flagstone stepping paths connecting all 3 cabin doors, Shop, Waygate & Refugee Camp
	var path_mat: StandardMaterial3D = CabinTextures.make_textured_mat(
		"mossy_stone", Color(0.46, 0.44, 0.42, 1.0), 0.72, 0.04, 0.86, 1.25
	)
	var path_stone_meshes: Array = [
		LowPolyMeshes.organic_rock("hc_v4_pstone_0", Vector3(1.65, 0.16, 1.25), 11, 0.18, 8, 14, true),
		LowPolyMeshes.organic_rock("hc_v4_pstone_1", Vector3(1.48, 0.15, 1.38), 29, 0.20, 8, 14, true),
		LowPolyMeshes.organic_rock("hc_v4_pstone_2", Vector3(1.72, 0.14, 1.15), 47, 0.19, 8, 14, true),
	]
	var rune_pebble_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.48, 0.92, 1.0, 1.0), 0.12, 0.22, Color(0.32, 0.82, 1.0, 1.0), 2.2
	)
	var rune_pebble_m: ArrayMesh = LowPolyMeshes.crystal("hc_v3_path_pebble", 0.08, 0.18, 5)
	var path_stones: Array = [
		# Front Porch down to central yard fork
		Vector3(0.0, 0.01, 11.2), Vector3(0.1, 0.01, 13.0), Vector3(0.0, 0.01, 14.8),
		# Fork SE toward Garrick's Shop & East Camp
		Vector3(2.0, 0.01, 15.8), Vector3(4.2, 0.01, 16.8), Vector3(6.4, 0.01, 17.8), Vector3(8.5, 0.01, 18.8),
		Vector3(12.8, 0.01, 15.2), Vector3(14.8, 0.01, 13.2),
		# Fork SW toward Ominous Dungeon Portal & South Patrol
		Vector3(-2.1, 0.01, 15.9), Vector3(-4.4, 0.01, 17.1), Vector3(-6.8, 0.01, 18.4), Vector3(-9.2, 0.01, 19.8),
		Vector3(0.0, 0.01, 18.2), Vector3(0.0, 0.01, 21.4), Vector3(0.0, 0.01, 24.6),
		# West Camp Side Door path out to Alden's Camp & Barrier Mage
		Vector3(-12.6, 0.01, 1.6), Vector3(-14.6, 0.01, 2.2), Vector3(-16.4, 0.01, 4.4),
		Vector3(-17.0, 0.01, 7.2), Vector3(-18.5, 0.01, 2.0), Vector3(-21.8, 0.01, 2.0),
		# Trophy Hall East Garden Door path out to Lyra's Cart & East Camp
		Vector3(11.6, 0.01, -12.0), Vector3(13.4, 0.01, -11.6), Vector3(14.2, 0.01, -8.5),
		Vector3(19.6, 0.01, -4.0), Vector3(19.4, 0.01, 1.5), Vector3(18.0, 0.01, 6.2),
	]
	for i in range(path_stones.size()):
		var ps_scl: float = 0.88 + float((i * 5) % 4) * 0.09
		var ps_rot: Vector3 = Vector3(float((i * 7) % 5) - 2.0, float((i * 47) % 180) - 90.0, float((i * 11) % 5) - 2.0)
		LowPolyMeshes.add_detail(
			self, "PathStone_%d" % i, path_stone_meshes[i % path_stone_meshes.size()], path_mat,
			path_stones[i] + Vector3(0.0, -0.02, 0.0), ps_rot,
			Vector3(ps_scl, 1.0, ps_scl)
		)
		if i % 3 == 0:
			var side: float = 1.0 if (i % 6 == 0) else -1.0
			LowPolyMeshes.add_detail(
				self, "PathRunePebble_%d" % i, rune_pebble_m, rune_pebble_mat,
				path_stones[i] + Vector3(side * 0.92, 0.08, 0.12)
			)

	# Spacious decorative trees & organic craggy boulders tucked cleanly near the outer edge of the expanded camp
	var trunk_mat: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.44, 0.28, 0.18, 1.0), 0.90, 0.0, 0.78, 0.55)
	var pine_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.48, 0.20, 1.0), 0.0, 0.74)
	var blossom_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.84, 0.46, 0.56, 1.0), 0.0, 0.68)
	var rock_mat: StandardMaterial3D = CabinTextures.make_textured_mat("mossy_stone", Color(0.56, 0.54, 0.52, 1.0), 0.55, 0.04, 0.86, 1.15)

	var trunk_m: ArrayMesh = LowPolyMeshes.lathe("hc_trunk", [Vector3(0.32, 0.0, 0.80), Vector3(0.20, 2.2, 0.98)], 8)
	var puff_main: SphereMesh = SphereMesh.new()
	puff_main.radius = 1.45
	puff_main.height = 2.45
	puff_main.radial_segments = 18
	puff_main.rings = 10
	var puff_side: SphereMesh = SphereMesh.new()
	puff_side.radius = 1.05
	puff_side.height = 1.85
	puff_side.radial_segments = 18
	puff_side.rings = 10
	var rock_variants: Array = [
		LowPolyMeshes.organic_rock("hc_boulder_org0", Vector3(2.2, 1.35, 1.85), 101, 0.28, 10, 16, true),
		LowPolyMeshes.organic_rock("hc_boulder_org1", Vector3(1.9, 1.55, 1.75), 137, 0.30, 10, 16, true),
		LowPolyMeshes.organic_rock("hc_boulder_org2", Vector3(2.4, 1.15, 2.05), 173, 0.26, 10, 16, true),
	]

	var tree_spots: Array = [
		Vector3(-25.5, 0.0, -14.5), Vector3(-26.5, 0.0, 18.5), Vector3(-16.0, 0.0, 28.5),
		Vector3(14.5, 0.0, 28.0), Vector3(26.5, 0.0, 15.5), Vector3(26.5, 0.0, -8.5),
		Vector3(14.5, 0.0, -24.5), Vector3(-14.5, 0.0, -24.5),
	]
	for ti in range(tree_spots.size()):
		var t_root: Node3D = Node3D.new()
		t_root.position = tree_spots[ti]
		var s: float = 0.92 + float((ti * 7) % 4) * 0.12
		t_root.scale = Vector3(s, s, s)
		t_root.rotation_degrees = Vector3(float((ti * 3) % 5) - 2.0, float(ti * 47), float((ti * 5) % 5) - 2.0)
		add_child(t_root)
		LowPolyMeshes.add_detail(t_root, "Trunk", trunk_m, trunk_mat, Vector3.ZERO)
		var fmat: StandardMaterial3D = blossom_mat if (ti % 2 == 0) else pine_mat
		var offsets: Array = [Vector3(0.0, 3.0, 0.0), Vector3(-0.9, 2.6, 0.4), Vector3(0.85, 2.7, -0.35), Vector3(0.0, 3.9, 0.1)]
		for oi in range(offsets.size()):
			var pmi: MeshInstance3D = MeshInstance3D.new()
			pmi.name = "F%d" % oi
			pmi.mesh = puff_main if oi == 0 else puff_side
			pmi.set_surface_override_material(0, fmat)
			pmi.position = offsets[oi]
			t_root.add_child(pmi)

	var r_spots: Array = [
		Vector3(-23.0, 0.45, 21.5),
		Vector3(24.5, 0.48, 22.0),
		Vector3(-24.5, 0.45, -18.5),
		Vector3(24.0, 0.46, -18.0),
		Vector3(-6.0, 0.44, -26.5),
		Vector3(6.8, 0.44, -26.2),
		Vector3(-19.5, 0.36, 13.5),
		Vector3(21.5, 0.38, 10.5),
	]
	for ri in range(r_spots.size()):
		var b_scl: float = 0.80 + float(ri % 3) * 0.24
		LowPolyMeshes.add_detail(
			self, "Boulder_%d" % ri, rock_variants[ri % rock_variants.size()], rock_mat,
			r_spots[ri], Vector3(float((ri * 13) % 14) - 7.0, float(ri * 53), float((ri * 9) % 12) - 6.0),
			Vector3(b_scl, b_scl * 0.92, b_scl * 1.06)
		)

	# Small cozy garden flower/herb tufts flanking the front porch steps
	var bloom_warm: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.68, 0.30, 1.0), 0.0, 0.48, Color(1.0, 0.56, 0.22, 1.0), 0.65
	)
	var tuft_m: ArrayMesh = LowPolyMeshes.crystal("hc_v2_tuft", 0.22, 0.40, 5)
	var bloom_m: ArrayMesh = LowPolyMeshes.crystal("hc_v2_bloom", 0.09, 0.18, 4)
	for gp in [Vector3(-2.4, 0.0, 9.8), Vector3(2.4, 0.0, 9.8), Vector3(-3.4, 0.0, 9.4), Vector3(3.4, 0.0, 9.4)]:
		LowPolyMeshes.add_detail(self, "GardenTuft_%s" % str(gp), tuft_m, pine_mat, gp + Vector3(0.0, 0.16, 0.0))
		LowPolyMeshes.add_detail(self, "GardenBloomA_%s" % str(gp), bloom_m, bloom_warm, gp + Vector3(-0.08, 0.30, 0.04))
		LowPolyMeshes.add_detail(self, "GardenBloomB_%s" % str(gp), bloom_m, bloom_warm, gp + Vector3(0.10, 0.26, -0.05))


func _build_cabin_architecture() -> void:
	var oak_floor_mat: StandardMaterial3D = CabinTextures.make_textured_mat("oak_planks", Color(0.42, 0.28, 0.17, 1.0), 0.50, 0.04, 0.78, 1.0)
	# Recessed dark medieval mortar-stone wall backing (clad below with BIG protruding 3D medieval stones!)
	var log_wall_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.24, 0.23, 0.24, 1.0), 0.58, 0.04, 0.92, 1.35)
	var trim_timber_mat: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.24, 0.15, 0.09, 1.0), 0.55, 0.04, 0.86, 1.1)
	# Weathered dark medieval slate stone roof tiles (replaces cartoon purple shingles!)
	var roof_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.24, 0.25, 0.29, 1.0), 0.54, 0.06, 0.74, 1.15)
	var stone_mat: StandardMaterial3D = CabinTextures.make_textured_mat("mossy_stone", Color(0.40, 0.38, 0.37, 1.0), 0.48, 0.04, 0.86, 1.35)
	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.92, 0.74, 0.28, 1.0), 1.4, 0.76, 0.32, 0.65)
	var carpet_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.50, 0.12, 0.17, 1.0), 1.4, 0.02, 0.90, 0.95)
	# Crystal-clear lightly tinted glass so players can see out across the yard, refugees & barrier!
	var glass_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.76, 0.90, 1.0, 0.14), 0.10, 0.08, Color(0.55, 0.76, 0.95, 1.0), 0.06, true
	)
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rune_cyan_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.52, 0.94, 1.0, 1.0), 0.16, 0.18, Color(0.36, 0.86, 1.0, 1.0), 2.8
	)
	var rune_amber_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.86, 0.44, 1.0), 0.16, 0.18, Color(1.0, 0.72, 0.24, 1.0), 2.8
	)
	var iron_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.18, 0.18, 0.23, 1.0), 1.6, 0.72, 0.42, 0.75)

	# 1. Reworked Medieval Stone-Bordered & Inlaid Oak/Walnut Parquet Cabin Floor (21x15m)
	var walnut_floor_mat: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.28, 0.18, 0.11, 1.0), 0.52, 0.04, 0.72, 1.05)
	var flagstone_floor_mat: StandardMaterial3D = CabinTextures.make_textured_mat("mossy_stone", Color(0.34, 0.33, 0.34, 1.0), 0.58, 0.05, 0.80, 1.25)
	var carpet_inner_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.34, 0.08, 0.12, 1.0), 1.6, 0.02, 0.90, 0.95)

	LowPolyMeshes.add_detail(
		self, "CabinFoundation",
		LowPolyMeshes.beveled_block("hc_v2_found", Vector3(21.4, 0.30, 15.4), 0.03),
		stone_mat, Vector3(0.0, 0.15, CABIN_CENTER_Z)
	)
	# Full stone flagstone sub-floor forming a 1.8m medieval stone perimeter apron against all 3D stone walls
	LowPolyMeshes.add_detail(
		self, "CabinFloor",
		LowPolyMeshes.beveled_block("hc_v4_stone_floor", Vector3(21.0, 0.06, 15.0), 0.01),
		flagstone_floor_mat, Vector3(0.0, CABIN_FLOOR_Y - 0.03, CABIN_CENTER_Z)
	)

	# Heavy dark-timber & iron floor border framing the recessed central parquet hall (x: -8.6..+8.6, z: -6.8..+4.8)
	LowPolyMeshes.add_detail(self, "FloorFrameN", LowPolyMeshes.beveled_block("hc_v4_ff_ns", Vector3(17.6, 0.032, 0.36), 0.008), trim_timber_mat, Vector3(0.0, CABIN_FLOOR_Y + 0.006, -6.85))
	LowPolyMeshes.add_detail(self, "FloorFrameS", LowPolyMeshes.beveled_block("hc_v4_ff_ns", Vector3(17.6, 0.032, 0.36), 0.008), trim_timber_mat, Vector3(0.0, CABIN_FLOOR_Y + 0.006, 4.85))
	LowPolyMeshes.add_detail(self, "FloorFrameW", LowPolyMeshes.beveled_block("hc_v4_ff_ew", Vector3(0.36, 0.032, 12.0), 0.008), trim_timber_mat, Vector3(-8.65, CABIN_FLOOR_Y + 0.006, -1.0))
	LowPolyMeshes.add_detail(self, "FloorFrameE", LowPolyMeshes.beveled_block("hc_v4_ff_ew", Vector3(0.36, 0.032, 12.0), 0.008), trim_timber_mat, Vector3(8.65, CABIN_FLOOR_Y + 0.006, -1.0))

	# 4 Contrasting Inlaid Oak & Walnut Parquet Floor Bays (West & East wings flanking the central aisle)
	var bay_specs: Array = [
		{"name": "FloorBay_NW", "pos": Vector3(-5.15, CABIN_FLOOR_Y + 0.002, -3.95), "sz": Vector3(6.6, 0.022, 5.4), "mat": oak_floor_mat},
		{"name": "FloorBay_SW", "pos": Vector3(-5.15, CABIN_FLOOR_Y + 0.002, 1.95), "sz": Vector3(6.6, 0.022, 5.4), "mat": walnut_floor_mat},
		{"name": "FloorBay_NE", "pos": Vector3(5.15, CABIN_FLOOR_Y + 0.002, -3.95), "sz": Vector3(6.6, 0.022, 5.4), "mat": walnut_floor_mat},
		{"name": "FloorBay_SE", "pos": Vector3(5.15, CABIN_FLOOR_Y + 0.002, 1.95), "sz": Vector3(6.6, 0.022, 5.4), "mat": oak_floor_mat},
		{"name": "FloorBay_CenterN", "pos": Vector3(0.0, CABIN_FLOOR_Y + 0.002, -4.90), "sz": Vector3(3.4, 0.022, 3.6), "mat": oak_floor_mat},
		{"name": "FloorBay_CenterS", "pos": Vector3(0.0, CABIN_FLOOR_Y + 0.002, 2.90), "sz": Vector3(3.4, 0.022, 3.6), "mat": oak_floor_mat},
	]
	for bsp in bay_specs:
		LowPolyMeshes.add_detail(
			self, str(bsp["name"]),
			LowPolyMeshes.beveled_block("hc_v4_" + str(bsp["name"]), bsp["sz"], 0.006),
			bsp["mat"], bsp["pos"]
		)

	# Cross-hall inlaid dark-oak divider beams & brass floor studs separating the parquet bays
	LowPolyMeshes.add_detail(self, "FloorDivW", LowPolyMeshes.beveled_block("hc_v4_fdiv_ew", Vector3(6.7, 0.028, 0.24), 0.006), trim_timber_mat, Vector3(-5.15, CABIN_FLOOR_Y + 0.006, -1.0))
	LowPolyMeshes.add_detail(self, "FloorDivE", LowPolyMeshes.beveled_block("hc_v4_fdiv_ew", Vector3(6.7, 0.028, 0.24), 0.006), trim_timber_mat, Vector3(5.15, CABIN_FLOOR_Y + 0.006, -1.0))
	for fx in [-1.82, 1.82]:
		LowPolyMeshes.add_detail(self, "FloorAisleRail_%s" % str(fx), LowPolyMeshes.beveled_block("hc_v4_frail", Vector3(0.22, 0.028, 11.6), 0.006), trim_timber_mat, Vector3(fx, CABIN_FLOOR_Y + 0.006, -1.0))
	var stud_m: ArrayMesh = LowPolyMeshes.lathe("hc_v4_fstud", [Vector3(0.07, 0.0, 0.9), Vector3(0.055, 0.022, 1.1)], 8)
	for sx in [-8.65, -1.82, 1.82, 8.65]:
		for sz in [-6.85, -1.0, 4.85]:
			LowPolyMeshes.add_detail(self, "FloorStud_%s_%s" % [str(sx), str(sz)], stud_m, gold_mat, Vector3(sx, CABIN_FLOOR_Y + 0.015, sz))

	# Raised rough-hewn stone hearth apron inlaid directly in front of the East Fireplace
	var hearth_slab_m: ArrayMesh = LowPolyMeshes.rough_hewn_stone("hc_v4_hslab", Vector3(1.15, 0.055, 0.95), 1411, 0.10)
	for hi in range(4):
		var hz: float = 0.85 + float(hi) * 0.90
		LowPolyMeshes.add_detail(
			self, "HearthFlagstone_%d" % hi, hearth_slab_m, stone_mat,
			Vector3(8.55 + (0.08 if hi % 2 == 0 else -0.06), CABIN_FLOOR_Y + 0.014, hz),
			Vector3(0.0, float((hi * 7) % 5) - 2.0, 0.0)
		)

	# Split Royal Tapestry Runner Carpet (South Entrance -> Center Emblem -> Trophy Hall Archway)
	# Cleanly frames the Center Emblem Sanctuary instead of cutting underneath it!
	var runner_segs: Array = [
		{"tag": "South", "z": 3.85, "len": 4.65},
		{"tag": "North", "z": -6.05, "len": 4.85},
	]
	for seg in runner_segs:
		var rtag: String = str(seg["tag"])
		var rz: float = float(seg["z"])
		var rlen: float = float(seg["len"])
		LowPolyMeshes.add_detail(self, "MainRunnerCarpet_%s" % rtag, LowPolyMeshes.beveled_block("hc_v4_carp_%s" % rtag, Vector3(2.90, 0.032, rlen), 0.008), carpet_mat, Vector3(0.0, CABIN_FLOOR_Y + 0.018, rz))
		LowPolyMeshes.add_detail(self, "MainRunnerInner_%s" % rtag, LowPolyMeshes.beveled_block("hc_v4_carpi_%s" % rtag, Vector3(2.12, 0.036, rlen - 0.16), 0.006), carpet_inner_mat, Vector3(0.0, CABIN_FLOOR_Y + 0.020, rz))
		for sx in [-1.42, 1.42]:
			LowPolyMeshes.add_detail(self, "CarpetTrim_%s_%s" % [rtag, str(sx)], LowPolyMeshes.beveled_block("hc_v4_ctrim_%s" % rtag, Vector3(0.11, 0.040, rlen + 0.04), 0.006), gold_mat, Vector3(sx, CABIN_FLOOR_Y + 0.022, rz))
		# Brass carpet retainer rods across each runner segment
		for rod_off in [-rlen * 0.44, 0.0, rlen * 0.44]:
			LowPolyMeshes.add_detail(self, "CarpetRod_%s_%d" % [rtag, int(round(rod_off * 10.0))], LowPolyMeshes.lathe("hc_v4_crod", [Vector3(0.032, -1.52, 0.9), Vector3(0.032, 1.52, 1.08)], 8), gold_mat, Vector3(0.0, CABIN_FLOOR_Y + 0.036, rz + rod_off), Vector3(0.0, 0.0, 90.0))

	# 2. North Wall (z = -8.5, height 5.0) with open 3.6m archway into dedicated North Trophy Hall (x: -1.8..+1.8)
	LowPolyMeshes.add_detail(
		self, "NorthWall_L",
		LowPolyMeshes.beveled_block("hc_v3_wn_side", Vector3(8.7, CABIN_WALL_H, 0.48), 0.03),
		log_wall_mat, Vector3(-6.15, CABIN_FLOOR_Y + CABIN_WALL_H * 0.5, CABIN_NORTH_Z)
	)
	LowPolyMeshes.add_detail(
		self, "NorthWall_R",
		LowPolyMeshes.beveled_block("hc_v3_wn_side", Vector3(8.7, CABIN_WALL_H, 0.48), 0.03),
		log_wall_mat, Vector3(6.15, CABIN_FLOOR_Y + CABIN_WALL_H * 0.5, CABIN_NORTH_Z)
	)
	LowPolyMeshes.add_detail(
		self, "NorthWall_DoorHdr",
		LowPolyMeshes.beveled_block("hc_v3_wn_hdr", Vector3(3.6, 1.80, 0.48), 0.02),
		log_wall_mat, Vector3(0.0, CABIN_FLOOR_Y + 4.10, CABIN_NORTH_Z)
	)
	for nx in [-1.8, 1.8]:
		LowPolyMeshes.add_detail(
			self, "TrophyArchJamb_%s" % str(nx),
			LowPolyMeshes.lathe("hc_v3_tajamb_col", [Vector3(0.16, 0.0, 0.84), Vector3(0.13, 2.75, 1.0), Vector3(0.19, 2.95, 1.06)], 8),
			trim_timber_mat, Vector3(nx, CABIN_FLOOR_Y, CABIN_NORTH_Z)
		)
	LowPolyMeshes.add_detail(
		self, "TrophyArchCurve",
		LowPolyMeshes.arch_ring("hc_v3_trophy_arch", 3.55, 0.72, 0.24, 0.62, 10, true),
		trim_timber_mat, Vector3(0.0, CABIN_FLOOR_Y + 2.68, CABIN_NORTH_Z)
	)
	LowPolyMeshes.add_detail(
		self, "TrophyArchGold",
		LowPolyMeshes.arch_ring("hc_v3_trophy_arch_g", 3.45, 0.68, 0.09, 0.68, 10, true),
		gold_mat, Vector3(0.0, CABIN_FLOOR_Y + 2.68, CABIN_NORTH_Z)
	)
	var th_key: MeshInstance3D = LowPolyMeshes.add_detail(
		self, "TrophyArchKeystone",
		LowPolyMeshes.crystal("hc_v3_arch_key", 0.16, 0.42, 6),
		rune_cyan_mat, Vector3(0.0, CABIN_FLOOR_Y + 3.62, CABIN_NORTH_Z + 0.34)
	)
	if th_key:
		_magic_crystals.append(th_key)
	var th_lbl: Label3D = Label3D.new()
	th_lbl.position = Vector3(0.0, CABIN_FLOOR_Y + 4.18, CABIN_NORTH_Z + 0.36)
	th_lbl.font_size = 28
	th_lbl.outline_size = 6
	th_lbl.text = "TROPHY HALL"
	th_lbl.modulate = Color(1.0, 0.90, 0.56, 1.0)
	add_child(th_lbl)

	# 3. West Wall (x = -10.5, height 5.0) with NEW NW Window (z: -7.4..-5.2), Vault Archway (z: -4.2..-1.4),
	#    NEW West Camp Side Door (z: 0.6..2.6) & SW Bedroom Window (z: 3.45..5.65)
	LowPolyMeshes.add_detail(self, "WestWall_NEdge", LowPolyMeshes.beveled_block("hc_v4_ww_ne", Vector3(0.48, CABIN_WALL_H, 1.1), 0.03), log_wall_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + CABIN_WALL_H * 0.5, -7.95))
	LowPolyMeshes.add_detail(self, "WestWall_NWinLow", LowPolyMeshes.beveled_block("hc_v4_ww_nwl", Vector3(0.48, 1.25, 2.2), 0.02), log_wall_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 0.625, -6.3))
	LowPolyMeshes.add_detail(self, "WestWall_NWinUp", LowPolyMeshes.beveled_block("hc_v4_ww_nwu", Vector3(0.48, 2.25, 2.2), 0.02), log_wall_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 3.875, -6.3))
	LowPolyMeshes.add_detail(self, "WestWall_NPost", LowPolyMeshes.beveled_block("hc_v4_ww_np", Vector3(0.48, CABIN_WALL_H, 1.0), 0.03), log_wall_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + CABIN_WALL_H * 0.5, -4.7))
	LowPolyMeshes.add_detail(self, "NWWinGlass", LowPolyMeshes.beveled_block("hc_v4_nw_gl", Vector3(0.06, 1.50, 2.20), 0.01), glass_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 2.0, -6.3))
	LowPolyMeshes.add_detail(self, "NWWinMullV", LowPolyMeshes.beveled_block("hc_v4_nw_mv", Vector3(0.16, 1.56, 0.10), 0.01), trim_timber_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 2.0, -6.3))
	LowPolyMeshes.add_detail(self, "NWWinMullH", LowPolyMeshes.beveled_block("hc_v4_nw_mh", Vector3(0.16, 0.10, 2.26), 0.01), trim_timber_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 2.0, -6.3))
	LowPolyMeshes.add_detail(self, "NWWinSill", LowPolyMeshes.beveled_block("hc_v4_nw_sl", Vector3(0.66, 0.12, 2.48), 0.02), trim_timber_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 1.24, -6.3))
	LowPolyMeshes.add_detail(self, "WestWall_VaultHdr", LowPolyMeshes.beveled_block("hc_v3_ww_vhdr", Vector3(0.48, 2.00, 2.8), 0.02), log_wall_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 4.00, -2.8))
	# Split WestWall_Mid around NEW West Camp Side Doorway (z: 0.6..2.6)
	LowPolyMeshes.add_detail(self, "WestWall_MidN", LowPolyMeshes.beveled_block("hc_v4_ww_mn", Vector3(0.48, CABIN_WALL_H, 2.0), 0.03), log_wall_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + CABIN_WALL_H * 0.5, -0.4))
	LowPolyMeshes.add_detail(self, "WestWall_DoorHdr", LowPolyMeshes.beveled_block("hc_v4_ww_dh", Vector3(0.48, 2.10, 2.0), 0.02), log_wall_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 3.95, 1.6))
	LowPolyMeshes.add_detail(self, "WestWall_MidS", LowPolyMeshes.beveled_block("hc_v4_ww_ms", Vector3(0.48, CABIN_WALL_H, 0.85), 0.03), log_wall_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + CABIN_WALL_H * 0.5, 3.025))
	# Curved frame, hinged carved door & exterior steps for West Camp Side Door (z: 0.6..2.6)
	for wdz in [0.6, 2.6]:
		LowPolyMeshes.add_detail(self, "WDoorJamb_%s" % str(wdz), LowPolyMeshes.lathe("hc_v4_wdj", [Vector3(0.13, 0.0, 0.85), Vector3(0.11, 2.70, 1.0), Vector3(0.16, 2.86, 1.06)], 8), trim_timber_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y, wdz))
	LowPolyMeshes.add_detail(self, "WDoorArch", LowPolyMeshes.arch_ring("hc_v4_wda", 2.0, 0.42, 0.16, 0.58, 8, true), trim_timber_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 2.70, 1.6), Vector3(0.0, 90.0, 0.0))
	var side_door_mat: StandardMaterial3D = CabinTextures.make_textured_mat("carved_door", Color(0.46, 0.28, 0.18, 1.0), 0.52, 0.06, 0.72, 1.15)
	_west_door_pivot = Node3D.new()
	_west_door_pivot.name = "WestSideDoorPivot"
	_west_door_pivot.position = Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y, 0.64)
	add_child(_west_door_pivot)
	LowPolyMeshes.add_detail(_west_door_pivot, "DoorSlab", LowPolyMeshes.beveled_block("hc_v4_wd_slab", Vector3(0.16, 2.82, 1.92), 0.03), side_door_mat, Vector3(0.0, 1.42, 0.96))
	LowPolyMeshes.add_detail(_west_door_pivot, "StrapHi", LowPolyMeshes.beveled_block("hc_v4_wd_st", Vector3(0.20, 0.10, 1.40), 0.015), iron_mat, Vector3(0.0, 2.18, 0.72))
	LowPolyMeshes.add_detail(_west_door_pivot, "StrapLo", LowPolyMeshes.beveled_block("hc_v4_wd_st", Vector3(0.20, 0.10, 1.40), 0.015), iron_mat, Vector3(0.0, 0.62, 0.72))
	LowPolyMeshes.add_detail(_west_door_pivot, "HandleOut", LowPolyMeshes.crystal("hc_dhandle", 0.09, 0.20, 6), gold_mat, Vector3(-0.14, 1.32, 1.66))
	LowPolyMeshes.add_detail(_west_door_pivot, "HandleIn", LowPolyMeshes.crystal("hc_dhandle", 0.09, 0.20, 6), gold_mat, Vector3(0.14, 1.32, 1.66))
	# Exterior oak steps descending from West Camp Side Door into the West Yard
	LowPolyMeshes.add_detail(self, "WStepTop", LowPolyMeshes.beveled_block("hc_v4_wst", Vector3(0.56, 0.22, 2.4), 0.02), oak_floor_mat, Vector3(-CABIN_HALF_W - 0.42, 0.19, 1.6))
	LowPolyMeshes.add_detail(self, "WStepMid", LowPolyMeshes.beveled_block("hc_v4_wsm", Vector3(0.56, 0.14, 2.5), 0.02), oak_floor_mat, Vector3(-CABIN_HALF_W - 0.92, 0.11, 1.6))
	LowPolyMeshes.add_detail(self, "WStepBot", LowPolyMeshes.beveled_block("hc_v4_wsb", Vector3(0.58, 0.08, 2.6), 0.02), oak_floor_mat, Vector3(-CABIN_HALF_W - 1.40, 0.04, 1.6))
	for vz in [-4.2, -1.4]:
		LowPolyMeshes.add_detail(
			self, "VaultArchJamb_%s" % str(vz),
			LowPolyMeshes.lathe("hc_v3_vajamb_col", [Vector3(0.16, 0.0, 0.84), Vector3(0.13, 2.55, 1.0), Vector3(0.19, 2.75, 1.06)], 8),
			iron_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y, vz)
		)
	LowPolyMeshes.add_detail(
		self, "VaultArchCurve",
		LowPolyMeshes.arch_ring("hc_v3_vault_arch", 2.76, 0.62, 0.22, 0.62, 10, true),
		iron_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 2.50, -2.8), Vector3(0.0, 90.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		self, "VaultArchGold",
		LowPolyMeshes.arch_ring("hc_v3_vault_arch_g", 2.66, 0.58, 0.09, 0.68, 10, true),
		gold_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 2.50, -2.8), Vector3(0.0, 90.0, 0.0)
	)
	var tv_key: MeshInstance3D = LowPolyMeshes.add_detail(
		self, "VaultArchKeystone",
		LowPolyMeshes.crystal("hc_v3_vault_key", 0.15, 0.38, 6),
		rune_amber_mat, Vector3(-CABIN_HALF_W + 0.34, CABIN_FLOOR_Y + 3.32, -2.8)
	)
	if tv_key:
		_magic_crystals.append(tv_key)
	var tv_lbl: Label3D = Label3D.new()
	tv_lbl.position = Vector3(-CABIN_HALF_W + 0.36, CABIN_FLOOR_Y + 3.84, -2.8)
	tv_lbl.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	tv_lbl.font_size = 24
	tv_lbl.outline_size = 6
	tv_lbl.text = "TREASURE VAULT"
	tv_lbl.modulate = Color(1.0, 0.88, 0.42, 1.0)
	add_child(tv_lbl)
	LowPolyMeshes.add_detail(
		self, "WestWall_South",
		LowPolyMeshes.beveled_block("hc_v2_ww_s", Vector3(0.48, CABIN_WALL_H, 0.85), 0.03),
		log_wall_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + CABIN_WALL_H * 0.5, 6.075)
	)
	LowPolyMeshes.add_detail(
		self, "WestWall_WinLow",
		LowPolyMeshes.beveled_block("hc_v2_ww_low", Vector3(0.48, 1.25, 2.2), 0.02),
		log_wall_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 0.625, 4.55)
	)
	LowPolyMeshes.add_detail(
		self, "WestWall_WinUp",
		LowPolyMeshes.beveled_block("hc_v2_ww_up", Vector3(0.48, 2.25, 2.2), 0.02),
		log_wall_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 3.875, 4.55)
	)
	LowPolyMeshes.add_detail(
		self, "WWinGlass",
		LowPolyMeshes.beveled_block("hc_v2_ww_glass", Vector3(0.08, 1.50, 2.20), 0.01),
		glass_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 2.0, 4.55)
	)
	LowPolyMeshes.add_detail(
		self, "WWinMullV",
		LowPolyMeshes.beveled_block("hc_v2_ww_mv", Vector3(0.16, 1.56, 0.10), 0.01),
		trim_timber_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 2.0, 4.55)
	)
	LowPolyMeshes.add_detail(
		self, "WWinMullH",
		LowPolyMeshes.beveled_block("hc_v2_ww_mh", Vector3(0.16, 0.10, 2.26), 0.01),
		trim_timber_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 2.0, 4.55)
	)
	LowPolyMeshes.add_detail(
		self, "WWinSill",
		LowPolyMeshes.beveled_block("hc_v2_ww_sill", Vector3(0.66, 0.12, 2.48), 0.02),
		trim_timber_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 1.24, 4.55)
	)
	LowPolyMeshes.add_detail(
		self, "WWinArch",
		LowPolyMeshes.arch_ring("hc_v3_ww_arch", 2.26, 0.36, 0.14, 0.62, 8, false),
		trim_timber_mat, Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 2.74, 4.55), Vector3(0.0, 90.0, 0.0)
	)

	# 4. South Wall (z = +6.5, height 5.0) with 2.6m Front Doorway (x: -1.3..+1.3) & 2 wide windows (x: ±5.6)
	LowPolyMeshes.add_detail(
		self, "SouthWallL_Lower",
		LowPolyMeshes.beveled_block("hc_v2_ws_low", Vector3(9.2, 1.25, 0.48), 0.02),
		log_wall_mat, Vector3(-5.9, CABIN_FLOOR_Y + 0.625, CABIN_SOUTH_Z)
	)
	LowPolyMeshes.add_detail(
		self, "SouthWallL_Upper",
		LowPolyMeshes.beveled_block("hc_v2_ws_up", Vector3(9.2, 2.20, 0.48), 0.02),
		log_wall_mat, Vector3(-5.9, CABIN_FLOOR_Y + 3.90, CABIN_SOUTH_Z)
	)
	LowPolyMeshes.add_detail(
		self, "SouthWallL_Outer",
		LowPolyMeshes.beveled_block("hc_v2_ws_out", Vector3(3.6, 1.55, 0.48), 0.02),
		log_wall_mat, Vector3(-8.7, CABIN_FLOOR_Y + 2.025, CABIN_SOUTH_Z)
	)
	LowPolyMeshes.add_detail(
		self, "SouthWallL_Inner",
		LowPolyMeshes.beveled_block("hc_v2_ws_in", Vector3(3.0, 1.55, 0.48), 0.02),
		log_wall_mat, Vector3(-2.8, CABIN_FLOOR_Y + 2.025, CABIN_SOUTH_Z)
	)
	LowPolyMeshes.add_detail(
		self, "SouthWallR_Lower",
		LowPolyMeshes.beveled_block("hc_v2_ws_low", Vector3(9.2, 1.25, 0.48), 0.02),
		log_wall_mat, Vector3(5.9, CABIN_FLOOR_Y + 0.625, CABIN_SOUTH_Z)
	)
	LowPolyMeshes.add_detail(
		self, "SouthWallR_Upper",
		LowPolyMeshes.beveled_block("hc_v2_ws_up", Vector3(9.2, 2.20, 0.48), 0.02),
		log_wall_mat, Vector3(5.9, CABIN_FLOOR_Y + 3.90, CABIN_SOUTH_Z)
	)
	LowPolyMeshes.add_detail(
		self, "SouthWallR_Inner",
		LowPolyMeshes.beveled_block("hc_v2_ws_in", Vector3(3.0, 1.55, 0.48), 0.02),
		log_wall_mat, Vector3(2.8, CABIN_FLOOR_Y + 2.025, CABIN_SOUTH_Z)
	)
	LowPolyMeshes.add_detail(
		self, "SouthWallR_Outer",
		LowPolyMeshes.beveled_block("hc_v2_ws_out", Vector3(3.6, 1.55, 0.48), 0.02),
		log_wall_mat, Vector3(8.7, CABIN_FLOOR_Y + 2.025, CABIN_SOUTH_Z)
	)
	LowPolyMeshes.add_detail(
		self, "DoorHeader",
		LowPolyMeshes.beveled_block("hc_v2_door_hdr", Vector3(2.8, 2.05, 0.50), 0.02),
		log_wall_mat, Vector3(0.0, CABIN_FLOOR_Y + 3.975, CABIN_SOUTH_Z)
	)
	for wx in [-5.6, 5.6]:
		var tag: String = "L" if wx < 0.0 else "R"
		LowPolyMeshes.add_detail(
			self, "SWinGlass_%s" % tag,
			LowPolyMeshes.beveled_block("hc_v2_sw_glass", Vector3(2.60, 1.55, 0.08), 0.01),
			glass_mat, Vector3(wx, CABIN_FLOOR_Y + 2.025, CABIN_SOUTH_Z)
		)
		LowPolyMeshes.add_detail(
			self, "SWinMullV_%s" % tag,
			LowPolyMeshes.beveled_block("hc_v2_sw_mv", Vector3(0.10, 1.60, 0.16), 0.01),
			trim_timber_mat, Vector3(wx, CABIN_FLOOR_Y + 2.025, CABIN_SOUTH_Z)
		)
		LowPolyMeshes.add_detail(
			self, "SWinMullH_%s" % tag,
			LowPolyMeshes.beveled_block("hc_v2_sw_mh", Vector3(2.66, 0.10, 0.16), 0.01),
			trim_timber_mat, Vector3(wx, CABIN_FLOOR_Y + 2.025, CABIN_SOUTH_Z)
		)
		LowPolyMeshes.add_detail(
			self, "SWinSill_%s" % tag,
			LowPolyMeshes.beveled_block("hc_v2_sw_sill", Vector3(2.88, 0.12, 0.66), 0.02),
			trim_timber_mat, Vector3(wx, CABIN_FLOOR_Y + 1.24, CABIN_SOUTH_Z)
		)
		LowPolyMeshes.add_detail(
			self, "SWinArch_%s" % tag,
			LowPolyMeshes.arch_ring("hc_v3_sw_arch", 2.66, 0.40, 0.15, 0.62, 8, false),
			trim_timber_mat, Vector3(wx, CABIN_FLOOR_Y + 2.78, CABIN_SOUTH_Z)
		)

	# Curved storybook front door frame & glowing keystone
	for dx in [-1.34, 1.34]:
		LowPolyMeshes.add_detail(
			self, "DoorJamb_%s" % str(dx),
			LowPolyMeshes.lathe("hc_v3_djamb_col", [Vector3(0.14, 0.0, 0.84), Vector3(0.12, 2.72, 1.0), Vector3(0.17, 2.90, 1.06)], 8),
			trim_timber_mat, Vector3(dx, CABIN_FLOOR_Y, CABIN_SOUTH_Z)
		)
	LowPolyMeshes.add_detail(
		self, "DoorArchCurve",
		LowPolyMeshes.arch_ring("hc_v3_door_arch", 2.64, 0.54, 0.20, 0.62, 10, true),
		trim_timber_mat, Vector3(0.0, CABIN_FLOOR_Y + 2.72, CABIN_SOUTH_Z)
	)
	LowPolyMeshes.add_detail(
		self, "DoorArchGold",
		LowPolyMeshes.arch_ring("hc_v3_door_arch_g", 2.54, 0.50, 0.07, 0.68, 10, true),
		gold_mat, Vector3(0.0, CABIN_FLOOR_Y + 2.72, CABIN_SOUTH_Z)
	)
	LowPolyMeshes.add_detail(
		self, "DoorKeystoneOut",
		LowPolyMeshes.crystal("hc_v3_dkey", 0.12, 0.30, 6),
		rune_cyan_mat, Vector3(0.0, CABIN_FLOOR_Y + 3.44, CABIN_SOUTH_Z + 0.34)
	)

	# 5. Hinged Enchanted Carved-Wood Front Cabin Door (swings outward left!)
	_front_door_pivot = Node3D.new()
	_front_door_pivot.name = "FrontDoorPivot"
	_front_door_pivot.position = Vector3(-1.24, CABIN_FLOOR_Y, CABIN_SOUTH_Z)
	add_child(_front_door_pivot)
	var front_door_mat: StandardMaterial3D = CabinTextures.make_textured_mat("carved_door", Color(0.46, 0.28, 0.18, 1.0), 0.52, 0.06, 0.72, 1.15)
	LowPolyMeshes.add_detail(
		_front_door_pivot, "DoorSlab",
		LowPolyMeshes.beveled_block("hc_v3_door_slab", Vector3(2.48, 2.86, 0.16), 0.035),
		front_door_mat,
		Vector3(1.24, 1.44, 0.0)
	)
	# Ornate forged-iron strap hinges with diamond tips
	for hy in [0.58, 2.24]:
		LowPolyMeshes.add_detail(
			_front_door_pivot, "Strap_%s" % str(hy),
			LowPolyMeshes.beveled_block("hc_v2_dstrap", Vector3(1.82, 0.12, 0.20), 0.015),
			iron_mat, Vector3(0.92, hy, 0.0)
		)
		LowPolyMeshes.add_detail(
			_front_door_pivot, "StrapTip_%s" % str(hy),
			LowPolyMeshes.crystal("hc_v3_dstrap_tip", 0.09, 0.22, 4),
			gold_mat, Vector3(1.84, hy, 0.0), Vector3(0.0, 0.0, 90.0), Vector3(1.0, 1.0, 0.5)
		)
	# Glowing enchanted moon-diamond peephole window on upper door
	for fz in [-0.10, 0.10]:
		var ftag: String = "In" if fz < 0.0 else "Out"
		LowPolyMeshes.add_detail(
			_front_door_pivot, "DoorMoonRim_%s" % ftag,
			LowPolyMeshes.lathe("hc_v3_dmoon_rim", [Vector3(0.28, -0.02, 0.90), Vector3(0.28, 0.02, 1.06)], 8),
			gold_mat, Vector3(1.24, 2.02, fz), Vector3(90.0, 0.0, 0.0)
		)
		LowPolyMeshes.add_detail(
			_front_door_pivot, "DoorMoonGlass_%s" % ftag,
			LowPolyMeshes.crystal("hc_v3_dmoon_g", 0.18, 0.36, 6),
			rune_cyan_mat, Vector3(1.24, 2.02, fz * 1.15), Vector3.ZERO, Vector3(1.0, 1.0, 0.30)
		)
	LowPolyMeshes.add_detail(
		_front_door_pivot, "HandleIn",
		LowPolyMeshes.crystal("hc_dhandle", 0.10, 0.22, 6),
		gold_mat, Vector3(2.14, 1.35, -0.14)
	)
	LowPolyMeshes.add_detail(
		_front_door_pivot, "HandleOut",
		LowPolyMeshes.crystal("hc_dhandle", 0.10, 0.22, 6),
		gold_mat, Vector3(2.14, 1.35, 0.14)
	)

	# 6. East Wall (x = +10.5) with 2.8m Armory Wing Archway (z: -5.2..-2.4) & NEW SE Panoramic Window (z: 4.55..6.05)
	LowPolyMeshes.add_detail(
		self, "EastWall_North",
		LowPolyMeshes.beveled_block("hc_v2_we_n", Vector3(0.48, CABIN_WALL_H, 3.3), 0.02),
		log_wall_mat, Vector3(CABIN_HALF_W, CABIN_FLOOR_Y + CABIN_WALL_H * 0.5, -6.85)
	)
	LowPolyMeshes.add_detail(
		self, "EastWall_DoorHdr",
		LowPolyMeshes.beveled_block("hc_v2_we_dhdr", Vector3(0.48, 2.05, 2.8), 0.02),
		log_wall_mat, Vector3(CABIN_HALF_W, CABIN_FLOOR_Y + 3.975, -3.8)
	)
	LowPolyMeshes.add_detail(
		self, "EastWall_SouthMain",
		LowPolyMeshes.beveled_block("hc_v4_we_sm", Vector3(0.48, CABIN_WALL_H, 6.95), 0.02),
		log_wall_mat, Vector3(CABIN_HALF_W, CABIN_FLOOR_Y + CABIN_WALL_H * 0.5, 1.075)
	)
	LowPolyMeshes.add_detail(self, "EastWall_SEWinLow", LowPolyMeshes.beveled_block("hc_v4_we_wl", Vector3(0.48, 1.25, 1.50), 0.02), log_wall_mat, Vector3(CABIN_HALF_W, CABIN_FLOOR_Y + 0.625, 5.30))
	LowPolyMeshes.add_detail(self, "EastWall_SEWinUp", LowPolyMeshes.beveled_block("hc_v4_we_wu", Vector3(0.48, 2.25, 1.50), 0.02), log_wall_mat, Vector3(CABIN_HALF_W, CABIN_FLOOR_Y + 3.875, 5.30))
	LowPolyMeshes.add_detail(self, "EastWall_SECorner", LowPolyMeshes.beveled_block("hc_v4_we_sc", Vector3(0.48, CABIN_WALL_H, 0.45), 0.02), log_wall_mat, Vector3(CABIN_HALF_W, CABIN_FLOOR_Y + CABIN_WALL_H * 0.5, 6.275))
	LowPolyMeshes.add_detail(self, "SEWinGlass", LowPolyMeshes.beveled_block("hc_v4_se_gl", Vector3(0.06, 1.50, 1.50), 0.01), glass_mat, Vector3(CABIN_HALF_W, CABIN_FLOOR_Y + 2.0, 5.30))
	LowPolyMeshes.add_detail(self, "SEWinMullV", LowPolyMeshes.beveled_block("hc_v4_se_mv", Vector3(0.16, 1.56, 0.10), 0.01), trim_timber_mat, Vector3(CABIN_HALF_W, CABIN_FLOOR_Y + 2.0, 5.30))
	LowPolyMeshes.add_detail(self, "SEWinMullH", LowPolyMeshes.beveled_block("hc_v4_se_mh", Vector3(0.16, 0.10, 1.56), 0.01), trim_timber_mat, Vector3(CABIN_HALF_W, CABIN_FLOOR_Y + 2.0, 5.30))
	LowPolyMeshes.add_detail(self, "SEWinSill", LowPolyMeshes.beveled_block("hc_v4_se_sl", Vector3(0.66, 0.12, 1.76), 0.02), trim_timber_mat, Vector3(CABIN_HALF_W, CABIN_FLOOR_Y + 1.24, 5.30))
	for az in [-5.2, -2.4]:
		LowPolyMeshes.add_detail(
			self, "ArmoryArchJamb_%s" % str(az),
			LowPolyMeshes.lathe("hc_v3_ajamb_col", [Vector3(0.15, 0.0, 0.84), Vector3(0.12, 2.55, 1.0), Vector3(0.18, 2.72, 1.06)], 8),
			trim_timber_mat, Vector3(CABIN_HALF_W, CABIN_FLOOR_Y, az)
		)
	LowPolyMeshes.add_detail(
		self, "ArmoryArchCurve",
		LowPolyMeshes.arch_ring("hc_v3_armory_arch", 2.76, 0.56, 0.20, 0.60, 10, true),
		trim_timber_mat, Vector3(CABIN_HALF_W, CABIN_FLOOR_Y + 2.52, -3.8), Vector3(0.0, 90.0, 0.0)
	)

	# Massive interlocking 3D medieval stone corner quoins + full 3D fieldstone wall cladding
	_build_medieval_stone_cabin_facade()

	# Interior baseboard moldings around the cabin floor perimeter (split cleanly around Trophy Hall & Treasure Vault archways)
	LowPolyMeshes.add_detail(self, "BaseboardNL", LowPolyMeshes.beveled_block("hc_v3_bb_nl", Vector3(8.4, 0.22, 0.14), 0.015), trim_timber_mat, Vector3(-6.1, CABIN_FLOOR_Y + 0.11, -8.22))
	LowPolyMeshes.add_detail(self, "BaseboardNR", LowPolyMeshes.beveled_block("hc_v3_bb_nr", Vector3(8.4, 0.22, 0.14), 0.015), trim_timber_mat, Vector3(6.1, CABIN_FLOOR_Y + 0.11, -8.22))
	LowPolyMeshes.add_detail(self, "BaseboardWN", LowPolyMeshes.beveled_block("hc_v3_bb_wn", Vector3(0.14, 0.22, 4.0), 0.015), trim_timber_mat, Vector3(-10.22, CABIN_FLOOR_Y + 0.11, -6.3))
	LowPolyMeshes.add_detail(self, "BaseboardWS", LowPolyMeshes.beveled_block("hc_v3_bb_ws", Vector3(0.14, 0.22, 7.6), 0.015), trim_timber_mat, Vector3(-10.22, CABIN_FLOOR_Y + 0.11, 2.5))
	LowPolyMeshes.add_detail(self, "BaseboardSL", LowPolyMeshes.beveled_block("hc_v2_bb_s", Vector3(8.8, 0.22, 0.14), 0.015), trim_timber_mat, Vector3(-5.8, CABIN_FLOOR_Y + 0.11, 6.22))
	LowPolyMeshes.add_detail(self, "BaseboardSR", LowPolyMeshes.beveled_block("hc_v2_bb_s", Vector3(8.8, 0.22, 0.14), 0.015), trim_timber_mat, Vector3(5.8, CABIN_FLOOR_Y + 0.11, 6.22))

	# 7. Peaked A-frame shingled gable roof & exposed interior timber rafters
	var roof_slab_m: ArrayMesh = LowPolyMeshes.beveled_block("hc_v2_roof_slab", Vector3(12.6, 0.30, 17.2), 0.04)
	LowPolyMeshes.add_detail(
		self, "RoofSlopeL", roof_slab_m, roof_mat,
		Vector3(-5.4, 6.55, CABIN_CENTER_Z), Vector3(0.0, 0.0, 18.5)
	)
	LowPolyMeshes.add_detail(
		self, "RoofSlopeR", roof_slab_m, roof_mat,
		Vector3(5.4, 6.55, CABIN_CENTER_Z), Vector3(0.0, 0.0, -18.5)
	)
	LowPolyMeshes.add_detail(
		self, "RidgeBeam",
		LowPolyMeshes.beveled_block("hc_v2_ridge", Vector3(0.48, 0.48, 16.8), 0.03),
		trim_timber_mat, Vector3(0.0, 7.98, CABIN_CENTER_Z)
	)
	# Storybook upturned ridge finials & enchanted wizard roof cupola/lantern spire!
	for rz_fin in [CABIN_NORTH_Z - 0.55, CABIN_SOUTH_Z + 0.55]:
		var fdir: float = 1.0 if rz_fin > 0.0 else -1.0
		LowPolyMeshes.add_detail(
			self, "RidgeFinial_%s" % ("S" if fdir > 0.0 else "N"),
			LowPolyMeshes.curved_horn("hc_v3_rfinial", 1.15, 0.16, 0.03, Vector3(0.0, 0.42, fdir * 0.55), 5, 6),
			gold_mat, Vector3(0.0, 7.95, rz_fin)
		)
	var cupola: Node3D = Node3D.new()
	cupola.name = "EnchantedRoofCupola"
	cupola.position = Vector3(0.0, 7.90, CABIN_CENTER_Z)
	add_child(cupola)
	LowPolyMeshes.add_detail(
		cupola, "CupolaBase",
		LowPolyMeshes.lathe("hc_v3_cup_base", [Vector3(1.18, 0.0, 0.84), Vector3(1.06, 0.55, 1.02)], 8),
		trim_timber_mat, Vector3.ZERO
	)
	LowPolyMeshes.add_detail(
		cupola, "CupolaLantern",
		LowPolyMeshes.lathe("hc_v3_cup_glow", [Vector3(0.86, 0.52, 0.94), Vector3(0.82, 1.48, 1.08)], 8),
		rune_amber_mat, Vector3.ZERO
	)
	for ci in range(8):
		var ca: float = (TAU / 8.0) * float(ci)
		LowPolyMeshes.add_detail(
			cupola, "CupolaMullion_%d" % ci,
			LowPolyMeshes.beveled_block("hc_v3_cup_mul", Vector3(0.11, 1.08, 0.11), 0.015),
			trim_timber_mat, Vector3(cos(ca) * 0.89, 1.02, sin(ca) * 0.89)
		)
	LowPolyMeshes.add_detail(
		cupola, "CupolaSpireRoof",
		LowPolyMeshes.lathe("hc_v3_cup_roof", [
			Vector3(1.36, 1.46, 0.82),
			Vector3(0.88, 2.25, 0.96),
			Vector3(0.32, 3.10, 1.04),
			Vector3(0.0, 3.85, 1.12),
		], 8),
		roof_mat, Vector3.ZERO
	)
	var spire_star: MeshInstance3D = LowPolyMeshes.add_detail(
		cupola, "CupolaStar",
		LowPolyMeshes.crystal("hc_v3_cup_star", 0.24, 0.68, 6),
		rune_cyan_mat, Vector3(0.0, 4.28, 0.0)
	)
	if spire_star:
		_magic_crystals.append(spire_star)
	var gable_m: ArrayMesh = LowPolyMeshes.beveled_block("hc_v2_gable_fill", Vector3(16.4, 2.75, 0.44), 0.02, Vector2(0.05, 1.0), Vector2(1.0, 1.0))
	LowPolyMeshes.add_detail(self, "GableN", gable_m, log_wall_mat, Vector3(0.0, 6.60, CABIN_NORTH_Z))
	LowPolyMeshes.add_detail(self, "GableS", gable_m, log_wall_mat, Vector3(0.0, 6.60, CABIN_SOUTH_Z))

	var tie_m: ArrayMesh = LowPolyMeshes.beveled_block("hc_v2_tie_beam", Vector3(20.6, 0.26, 0.26), 0.02)
	var brace_m: ArrayMesh = LowPolyMeshes.beveled_block("hc_v2_knee_brace", Vector3(1.45, 0.20, 0.20), 0.02)
	for rz in [-5.0, -1.5, 2.0, 5.0]:
		LowPolyMeshes.add_detail(self, "RafterTie_%s" % str(rz), tie_m, trim_timber_mat, Vector3(0.0, 5.32, rz))
		LowPolyMeshes.add_detail(self, "KneeL_%s" % str(rz), brace_m, trim_timber_mat, Vector3(-9.75, 4.82, rz), Vector3(0.0, 0.0, 42.0))
		LowPolyMeshes.add_detail(self, "KneeR_%s" % str(rz), brace_m, trim_timber_mat, Vector3(9.75, 4.82, rz), Vector3(0.0, 0.0, -42.0))

	# 8. (Grand Trophy Dais moved into dedicated North Trophy Hall Wing!)

	# 9. Expanded Covered Front Porch (13.8x2.6m, z: 6.5..9.1) + 3 oak steps (z: 9.0..10.4)
	LowPolyMeshes.add_detail(
		self, "PorchDeck",
		LowPolyMeshes.beveled_block("hc_v2_pdeck", Vector3(13.8, 0.30, 2.6), 0.025),
		oak_floor_mat, Vector3(0.0, 0.15, 7.8)
	)
	LowPolyMeshes.add_detail(
		self, "PorchRoof",
		LowPolyMeshes.beveled_block("hc_v2_proof", Vector3(14.2, 0.24, 3.2), 0.03),
		roof_mat, Vector3(0.0, 3.85, 8.05), Vector3(10.0, 0.0, 0.0)
	)
	# Turned octagonal timber porch columns with stone bases + curved storybook porch arches
	var pbase_m: ArrayMesh = LowPolyMeshes.lathe("hc_v3_pbase", [Vector3(0.26, 0.0, 0.82), Vector3(0.22, 0.32, 1.02)], 8)
	var ppost_m: ArrayMesh = LowPolyMeshes.lathe("hc_v3_ppost", [
		Vector3(0.18, 0.30, 0.84),
		Vector3(0.14, 1.10, 0.96),
		Vector3(0.16, 2.65, 1.00),
		Vector3(0.24, 3.25, 1.06),
		Vector3(0.26, 3.45, 1.08),
	], 8)
	for px in [-6.6, -2.05, 2.05, 6.6]:
		LowPolyMeshes.add_detail(self, "PorchBase_%s" % str(px), pbase_m, stone_mat, Vector3(px, CABIN_FLOOR_Y, 8.92))
		LowPolyMeshes.add_detail(self, "PorchPost_%s" % str(px), ppost_m, trim_timber_mat, Vector3(px, CABIN_FLOOR_Y, 8.92))
	# Graceful curved arches spanning the front porch bays
	LowPolyMeshes.add_detail(
		self, "PorchCenterArch",
		LowPolyMeshes.arch_ring("hc_v3_parch_c", 3.96, 0.56, 0.16, 0.24, 10, true),
		trim_timber_mat, Vector3(0.0, CABIN_FLOOR_Y + 2.86, 8.92)
	)
	for sax in [-4.32, 4.32]:
		LowPolyMeshes.add_detail(
			self, "PorchSideArch_%s" % str(sax),
			LowPolyMeshes.arch_ring("hc_v3_parch_s", 4.35, 0.44, 0.14, 0.22, 8, false),
			trim_timber_mat, Vector3(sax, CABIN_FLOOR_Y + 2.92, 8.92)
		)
	for rx in [-4.32, 4.32]:
		LowPolyMeshes.add_detail(
			self, "PorchRailTop_%s" % str(rx),
			LowPolyMeshes.beveled_block("hc_v2_prail_t", Vector3(4.55, 0.12, 0.14), 0.02),
			trim_timber_mat, Vector3(rx, CABIN_FLOOR_Y + 0.96, 8.92)
		)
		LowPolyMeshes.add_detail(
			self, "PorchRailMid_%s" % str(rx),
			LowPolyMeshes.beveled_block("hc_v2_prail_m", Vector3(4.55, 0.10, 0.10), 0.015),
			log_wall_mat, Vector3(rx, CABIN_FLOOR_Y + 0.48, 8.92)
		)
	# West & East porch side railings
	for sx in [-6.6, 6.6]:
		LowPolyMeshes.add_detail(
			self, "PorchSideRailTop_%s" % str(sx),
			LowPolyMeshes.beveled_block("hc_v2_psrail_t", Vector3(0.14, 0.12, 2.42), 0.02),
			trim_timber_mat, Vector3(sx, CABIN_FLOOR_Y + 0.96, 7.72)
		)
		LowPolyMeshes.add_detail(
			self, "PorchSideRailMid_%s" % str(sx),
			LowPolyMeshes.beveled_block("hc_v2_psrail_m", Vector3(0.10, 0.10, 2.42), 0.015),
			log_wall_mat, Vector3(sx, CABIN_FLOOR_Y + 0.48, 7.72)
		)

	# 3 wide oak steps descending from z = 9.0 to 10.4
	LowPolyMeshes.add_detail(self, "StepTop", LowPolyMeshes.beveled_block("hc_v2_step_t", Vector3(4.0, 0.20, 0.56), 0.02), oak_floor_mat, Vector3(0.0, 0.20, 9.25))
	LowPolyMeshes.add_detail(self, "StepMid", LowPolyMeshes.beveled_block("hc_v2_step_m", Vector3(4.1, 0.14, 0.58), 0.02), oak_floor_mat, Vector3(0.0, 0.12, 9.76))
	LowPolyMeshes.add_detail(self, "StepBot", LowPolyMeshes.beveled_block("hc_v2_step_b", Vector3(4.2, 0.10, 0.60), 0.02), oak_floor_mat, Vector3(0.0, 0.05, 10.26))

	# Carved "HOME CABIN" wooden sign above the arched porch entrance
	LowPolyMeshes.add_detail(
		self, "CabinSignBoard",
		LowPolyMeshes.beveled_block("hc_v2_sign_b", Vector3(3.10, 0.52, 0.12), 0.025),
		trim_timber_mat, Vector3(0.0, 4.30, 9.18)
	)
	LowPolyMeshes.add_detail(
		self, "CabinSignTrim",
		LowPolyMeshes.beveled_block("hc_v2_sign_t", Vector3(3.22, 0.60, 0.08), 0.02),
		gold_mat, Vector3(0.0, 4.30, 9.15)
	)
	var sign_lbl: Label3D = Label3D.new()
	sign_lbl.position = Vector3(0.0, 4.30, 9.28)
	sign_lbl.font_size = 34
	sign_lbl.outline_size = 7
	sign_lbl.text = "HOME CABIN"
	sign_lbl.modulate = Color(1.0, 0.90, 0.56, 1.0)
	add_child(sign_lbl)

	# 10. Controlled Lighting Budget (<= 8 OmniLight3D total across scene + shop + waygate!)
	_central_ceiling_light = OmniLight3D.new()
	_central_ceiling_light.position = Vector3(0.0, 5.4, 0.4)
	_central_ceiling_light.light_color = Color(1.0, 0.85, 0.60, 1.0)
	_central_ceiling_light.light_energy = 2.9
	_central_ceiling_light.omni_range = 21.0
	add_child(_central_ceiling_light)

	_dais_light = OmniLight3D.new()
	_dais_light.position = Vector3(0.0, 4.4, -14.2)
	_dais_light.light_color = Color(1.0, 0.86, 0.56, 1.0)
	_dais_light.light_energy = 2.9
	_dais_light.omni_range = 17.5
	add_child(_dais_light)

	_vault_light = OmniLight3D.new()
	_vault_light.position = Vector3(-13.5, 3.6, -2.8)
	_vault_light.light_color = Color(1.0, 0.84, 0.36, 1.0)
	_vault_light.light_energy = 2.6
	_vault_light.omni_range = 14.0
	add_child(_vault_light)

	_porch_light = OmniLight3D.new()
	_porch_light.position = Vector3(0.0, 3.25, 8.2)
	_porch_light.light_color = Color(1.0, 0.78, 0.42, 1.0)
	_porch_light.light_energy = 2.5
	_porch_light.omni_range = 11.5
	add_child(_porch_light)
	LowPolyMeshes.add_detail(
		self, "PorchLanternMesh",
		LowPolyMeshes.crystal("hc_porch_lan", 0.14, 0.30, 6),
		LowPolyMeshes.make_mat(Color(1.0, 0.86, 0.44, 1.0), 0.0, 0.2, Color(1.0, 0.72, 0.22, 1.0), 3.0),
		Vector3(0.0, 3.40, 8.2)
	)

	_armory_light = OmniLight3D.new()
	_armory_light.position = Vector3(14.0, 3.6, -4.4)
	_armory_light.light_color = Color(1.0, 0.54, 0.20, 1.0)
	_armory_light.light_energy = 0.0
	_armory_light.omni_range = 14.5
	_armory_light.visible = false
	add_child(_armory_light)

	# Static cabin shell + North Trophy Hall colliders (split cleanly around West Camp Side Door & East Garden Door!)
	_static_colliders = [
		Rect2(-10.8, -8.8, 9.0, 0.65),      # North wall left of Trophy Hall arch
		Rect2(1.8, -8.8, 9.0, 0.65),        # North wall right of Trophy Hall arch
		Rect2(-10.85, -8.7, 0.65, 4.5),     # West wall north of Vault arch
		Rect2(-10.85, -1.4, 0.65, 2.0),     # West wall between Vault arch & West Side Door
		Rect2(-10.85, 2.6, 0.65, 4.2),      # West wall south of West Side Door
		Rect2(-10.7, 6.25, 9.4, 0.55),      # South wall left
		Rect2(1.3, 6.25, 9.4, 0.55),        # South wall right
		Rect2(10.22, -8.7, 0.58, 3.5),      # East wall north of Forge arch
		Rect2(10.22, -2.4, 0.58, 9.1),      # East wall south of Forge arch
		# North Trophy Hall perimeter walls (X: -9.5..+9.5, Z: -19.5..-8.5) with East Garden Door gap (z: -13.0..-11.0)
		Rect2(-9.8, -19.8, 19.6, 0.65),     # Trophy Hall North wall
		Rect2(-9.85, -19.6, 0.65, 11.4),    # Trophy Hall West wall
		Rect2(9.20, -19.6, 0.65, 6.6),      # Trophy Hall East wall north of Garden Door
		Rect2(9.20, -11.0, 0.65, 2.7),      # Trophy Hall East wall south of Garden Door
		Rect2(-6.75, 8.75, 4.7, 0.38),      # Porch railing front left
		Rect2(2.05, 8.75, 4.7, 0.38),       # Porch railing front right
		Rect2(-6.78, 6.5, 0.36, 2.5),       # Porch railing west side
		Rect2(6.42, 6.5, 0.36, 2.5),        # Porch railing east side
		Rect2(9.25, 0.55, 1.25, 3.85),      # Fireplace breast + firewood basket
		Rect2(-2.46, 5.64, 0.62, 0.62),     # Entry coat rack
		Rect2(3.9, 6.99, 1.8, 0.72),        # Porch firewood rack
	]


func _build_medieval_stone_cabin_facade() -> void:
	## Clads the Main Cabin & North Trophy Hall with BIG protruding 3D rough-hewn
	## medieval stones, interlocking stone corner quoins, heavy window lintels, and
	## chunky fieldstone foundation boulders (skipping all doors & windows cleanly).
	var masonry_root: Node3D = Node3D.new()
	masonry_root.name = "MedievalStoneMasonry"
	add_child(masonry_root)

	var mats: Array = [
		CabinTextures.make_textured_mat("river_stone", Color(0.46, 0.44, 0.43, 1.0), 0.72, 0.04, 0.88, 1.35),
		CabinTextures.make_textured_mat("river_stone", Color(0.38, 0.37, 0.40, 1.0), 0.68, 0.05, 0.86, 1.30),
		CabinTextures.make_textured_mat("mossy_stone", Color(0.48, 0.46, 0.41, 1.0), 0.75, 0.03, 0.90, 1.40),
	]
	var quoin_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.52, 0.49, 0.46, 1.0), 0.66, 0.04, 0.84, 1.35)
	var base_rock_mat: StandardMaterial3D = CabinTextures.make_textured_mat("mossy_stone", Color(0.36, 0.37, 0.35, 1.0), 0.62, 0.03, 0.90, 1.40)

	# 5 cached BIG 3D hand-hewn medieval stone variants + 3 chunky foundation boulders
	var stone_meshes: Array = [
		LowPolyMeshes.rough_hewn_stone("med_stone_a", Vector3(1.18, 0.62, 0.74), 11, 0.14),
		LowPolyMeshes.rough_hewn_stone("med_stone_b", Vector3(0.96, 0.58, 0.78), 27, 0.15),
		LowPolyMeshes.rough_hewn_stone("med_stone_c", Vector3(1.36, 0.64, 0.72), 43, 0.13),
		LowPolyMeshes.rough_hewn_stone("med_stone_d", Vector3(0.84, 0.60, 0.80), 61, 0.16),
		LowPolyMeshes.organic_rock("med_stone_e", Vector3(1.12, 0.64, 0.78), 89, 0.18, 8, 14, false),
	]
	var quoin_long_m: ArrayMesh = LowPolyMeshes.rough_hewn_stone("med_quoin_l", Vector3(1.12, 0.62, 0.86), 131, 0.11)
	var quoin_short_m: ArrayMesh = LowPolyMeshes.rough_hewn_stone("med_quoin_s", Vector3(0.86, 0.62, 1.12), 149, 0.11)
	var found_rocks: Array = [
		LowPolyMeshes.organic_rock("med_frock_0", Vector3(1.45, 0.76, 1.05), 211, 0.24, 8, 14, true),
		LowPolyMeshes.organic_rock("med_frock_1", Vector3(1.22, 0.82, 1.12), 229, 0.26, 8, 14, true),
		LowPolyMeshes.organic_rock("med_frock_2", Vector3(1.58, 0.68, 0.98), 251, 0.22, 8, 14, true),
	]
	var lintel_m: ArrayMesh = LowPolyMeshes.rough_hewn_stone("med_lintel", Vector3(2.95, 0.36, 0.82), 307, 0.10)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 94217

	# 1. Massive interlocking 3D corner quoins on all 8 exterior corners (Main Cabin + Trophy Hall)
	var corners: Array = [
		{"pos": Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y, CABIN_SOUTH_Z), "h": CABIN_WALL_H},
		{"pos": Vector3(CABIN_HALF_W, CABIN_FLOOR_Y, CABIN_SOUTH_Z), "h": CABIN_WALL_H},
		{"pos": Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y, CABIN_NORTH_Z), "h": CABIN_WALL_H},
		{"pos": Vector3(CABIN_HALF_W, CABIN_FLOOR_Y, CABIN_NORTH_Z), "h": CABIN_WALL_H},
		{"pos": Vector3(-9.5, CABIN_FLOOR_Y, -19.5), "h": 5.4},
		{"pos": Vector3(9.5, CABIN_FLOOR_Y, -19.5), "h": 5.4},
	]
	for ci in range(corners.size()):
		var cinfo: Dictionary = corners[ci]
		var cpos: Vector3 = cinfo["pos"]
		var ch: float = float(cinfo["h"])
		var rows: int = int(ceil(ch / 0.60))
		for r in range(rows):
			var qy: float = cpos.y + 0.30 + float(r) * 0.60
			if qy > cpos.y + ch + 0.15:
				break
			var qmi: MeshInstance3D = MeshInstance3D.new()
			qmi.name = "Quoin_%d_%d" % [ci, r]
			qmi.mesh = quoin_long_m if (r % 2 == 0) else quoin_short_m
			qmi.set_surface_override_material(0, quoin_mat if (r % 3 != 0) else mats[0])
			qmi.position = Vector3(cpos.x, qy, cpos.z)
			qmi.rotation_degrees = Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(-2.4, 2.4), rng.randf_range(-1.6, 1.6))
			masonry_root.add_child(qmi)

	# 2. Staggered courses of BIG 3D protruding medieval stones across every Cabin & Trophy Hall wall
	#    Each cutout is [u_min, u_max, y_min, y_max] in wall local height above CABIN_FLOOR_Y.
	# Main Cabin South Wall (z = +6.5, x: -10.0..+10.0)
	_clad_stone_wall_span(
		masonry_root, rng, stone_meshes, mats, true, CABIN_SOUTH_Z, -9.8, 9.8, CABIN_WALL_H,
		[[-1.65, 1.65, -0.1, 3.45], [-7.15, -4.05, 1.05, 3.15], [4.05, 7.15, 1.05, 3.15]], 1
	)
	# Main Cabin North Wall (z = -8.5, x: -10.0..+10.0)
	_clad_stone_wall_span(
		masonry_root, rng, stone_meshes, mats, true, CABIN_NORTH_Z, -9.8, 9.8, CABIN_WALL_H,
		[[-2.20, 2.20, -0.1, 3.85]], 2
	)
	# Main Cabin West Wall (x = -10.5, z: -8.0..+6.0)
	_clad_stone_wall_span(
		masonry_root, rng, stone_meshes, mats, false, -CABIN_HALF_W, -7.8, 5.8, CABIN_WALL_H,
		[[-7.65, -4.95, 1.05, 3.05], [-4.45, -1.15, -0.1, 3.55], [0.35, 2.85, -0.1, 3.35], [3.25, 5.85, 1.05, 3.15]], 3
	)
	# Main Cabin East Wall (x = +10.5, z: -8.0..+6.0)
	_clad_stone_wall_span(
		masonry_root, rng, stone_meshes, mats, false, CABIN_HALF_W, -7.8, 5.8, CABIN_WALL_H,
		[[-5.45, -2.15, -0.1, 3.45], [0.35, 4.10, -0.1, 4.60], [4.35, 6.20, 1.05, 3.05]], 4
	)
	# North Trophy Hall North Wall (z = -19.5, x: -9.0..+9.0)
	_clad_stone_wall_span(
		masonry_root, rng, stone_meshes, mats, true, -19.5, -8.8, 8.8, 5.4,
		[[-8.65, -6.55, 1.15, 3.35], [6.55, 8.65, 1.15, 3.35]], 5
	)
	# North Trophy Hall West Wall (x = -9.5, z: -19.0..-9.0)
	_clad_stone_wall_span(
		masonry_root, rng, stone_meshes, mats, false, -9.5, -18.8, -9.1, 5.4,
		[], 6
	)
	# North Trophy Hall East Wall (x = +9.5, z: -19.0..-9.0)
	_clad_stone_wall_span(
		masonry_root, rng, stone_meshes, mats, false, 9.5, -18.8, -9.1, 5.4,
		[[-17.85, -15.15, 1.10, 3.35], [-13.25, -10.75, -0.1, 3.35]], 7
	)

	# 3. Heavy rough-hewn 3D stone lintels framing the main exterior windows
	for wx in [-5.6, 5.6]:
		var lmi: MeshInstance3D = MeshInstance3D.new()
		lmi.mesh = lintel_m
		lmi.set_surface_override_material(0, quoin_mat)
		lmi.position = Vector3(wx, CABIN_FLOOR_Y + 3.04, CABIN_SOUTH_Z)
		masonry_root.add_child(lmi)
	for wz in [-6.3, 4.55]:
		var lmi: MeshInstance3D = MeshInstance3D.new()
		lmi.mesh = lintel_m
		lmi.set_surface_override_material(0, quoin_mat)
		lmi.position = Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 2.98, wz)
		lmi.rotation_degrees = Vector3(0.0, 90.0, 0.0)
		lmi.scale = Vector3(0.86, 1.0, 1.0)
		masonry_root.add_child(lmi)

	# 4. Chunky protruding 3D fieldstone foundation boulders wrapping the exterior base
	var base_runs: Array = [
		{"along_x": true, "fixed": CABIN_SOUTH_Z + 0.35, "u0": -10.4, "u1": -6.9},
		{"along_x": true, "fixed": CABIN_SOUTH_Z + 0.35, "u0": 6.9, "u1": 10.4},
		{"along_x": false, "fixed": -CABIN_HALF_W - 0.32, "u0": -8.2, "u1": 0.1},
		{"along_x": false, "fixed": -CABIN_HALF_W - 0.32, "u0": 3.0, "u1": 6.4},
		{"along_x": false, "fixed": CABIN_HALF_W + 0.32, "u0": -2.0, "u1": 6.4},
		{"along_x": true, "fixed": -19.82, "u0": -9.4, "u1": 9.4},
		{"along_x": false, "fixed": -9.82, "u0": -19.2, "u1": -8.9},
		{"along_x": false, "fixed": 9.82, "u0": -19.2, "u1": -13.5},
	]
	for br in base_runs:
		var u: float = float(br["u0"])
		var u_end: float = float(br["u1"])
		var along_x: bool = bool(br["along_x"])
		var fixed_v: float = float(br["fixed"])
		while u < u_end:
			var step_u: float = rng.randf_range(1.15, 1.55)
			var u_mid: float = minf(u + step_u * 0.5, u_end)
			var fmi: MeshInstance3D = MeshInstance3D.new()
			fmi.mesh = found_rocks[rng.randi() % found_rocks.size()]
			fmi.set_surface_override_material(0, base_rock_mat if rng.randf() < 0.6 else mats[rng.randi() % mats.size()])
			fmi.position = Vector3(u_mid, rng.randf_range(0.18, 0.32), fixed_v) if along_x else Vector3(fixed_v, rng.randf_range(0.18, 0.32), u_mid)
			fmi.rotation_degrees = Vector3(rng.randf_range(-5.0, 5.0), (0.0 if along_x else 90.0) + rng.randf_range(-12.0, 12.0), rng.randf_range(-5.0, 5.0))
			fmi.scale = Vector3(rng.randf_range(0.85, 1.15), rng.randf_range(0.80, 1.12), rng.randf_range(0.82, 1.08))
			masonry_root.add_child(fmi)
			u += step_u


func _clad_stone_wall_span(
	parent: Node3D,
	rng: RandomNumberGenerator,
	stone_meshes: Array,
	mats: Array,
	along_x: bool,
	fixed_coord: float,
	u_start: float,
	u_end: float,
	wall_h: float,
	cutouts: Array,
	wall_id: int
) -> void:
	var row_h: float = 0.64
	var rows: int = int(floor(wall_h / row_h))
	for r in range(rows):
		var y_local: float = 0.34 + float(r) * row_h
		var u: float = u_start + (0.48 if (r % 2 == 1) else 0.0)
		while u < u_end - 0.35:
			var stone_w: float = rng.randf_range(1.02, 1.52)
			var u_mid: float = u + stone_w * 0.5
			if u_mid > u_end - 0.25:
				break
			var blocked: bool = false
			for cut in cutouts:
				if u_mid + stone_w * 0.44 > float(cut[0]) and u_mid - stone_w * 0.44 < float(cut[1]):
					if y_local + row_h * 0.46 > float(cut[2]) and y_local - row_h * 0.46 < float(cut[3]):
						blocked = true
						break
			if not blocked:
				var mi: MeshInstance3D = MeshInstance3D.new()
				mi.name = "Stone_%d_%d_%d" % [wall_id, r, int(round((u_mid + 40.0) * 10.0))]
				mi.mesh = stone_meshes[rng.randi() % stone_meshes.size()]
				mi.set_surface_override_material(0, mats[rng.randi() % mats.size()])
				var depth_jitter: float = rng.randf_range(-0.07, 0.07)
				if along_x:
					mi.position = Vector3(u_mid, CABIN_FLOOR_Y + y_local + rng.randf_range(-0.025, 0.025), fixed_coord + depth_jitter)
					mi.rotation_degrees = Vector3(rng.randf_range(-2.2, 2.2), rng.randf_range(-2.8, 2.8), rng.randf_range(-2.2, 2.2))
				else:
					mi.position = Vector3(fixed_coord + depth_jitter, CABIN_FLOOR_Y + y_local + rng.randf_range(-0.025, 0.025), u_mid)
					mi.rotation_degrees = Vector3(rng.randf_range(-2.2, 2.2), 90.0 + rng.randf_range(-2.8, 2.8), rng.randf_range(-2.2, 2.2))
				mi.scale = Vector3(
					clampf(stone_w / 1.15, 0.78, 1.32),
					rng.randf_range(0.92, 1.08),
					rng.randf_range(0.92, 1.12)
				)
				parent.add_child(mi)
			u += stone_w + rng.randf_range(0.02, 0.08)


func _build_trophy_hall_wing() -> void:
	## Dedicated North Trophy Hall Gallery (X: -9.5..+9.5, Z: -19.5..-8.5, h = 5.4)
	var th_root: Node3D = Node3D.new()
	th_root.name = "TrophyHallWing"
	add_child(th_root)

	var oak_floor_mat: StandardMaterial3D = CabinTextures.make_textured_mat("oak_planks", Color(0.42, 0.28, 0.17, 1.0), 0.50, 0.04, 0.78, 1.0)
	var log_wall_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.24, 0.23, 0.25, 1.0), 0.56, 0.04, 0.92, 1.35)
	var trim_timber_mat: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.24, 0.15, 0.09, 1.0), 0.55, 0.04, 0.86, 1.1)
	var roof_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.24, 0.25, 0.29, 1.0), 0.54, 0.06, 0.74, 1.15)
	var stone_mat: StandardMaterial3D = CabinTextures.make_textured_mat("mossy_stone", Color(0.40, 0.38, 0.37, 1.0), 0.48, 0.04, 0.86, 1.35)
	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.92, 0.74, 0.28, 1.0), 1.4, 0.76, 0.32, 0.65)
	var iron_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.20, 0.20, 0.25, 1.0), 1.6, 0.74, 0.40, 0.80)
	var carpet_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.50, 0.12, 0.17, 1.0), 1.4, 0.02, 0.90, 0.95)
	var flame_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.86, 0.42, 1.0), 0.0, 0.25, Color(1.0, 0.68, 0.20, 1.0), 3.0
	)

	var wing_h: float = 5.4
	var th_stone_floor: StandardMaterial3D = CabinTextures.make_textured_mat("mossy_stone", Color(0.32, 0.31, 0.34, 1.0), 0.58, 0.05, 0.80, 1.25)
	LowPolyMeshes.add_detail(th_root, "TH_Foundation", LowPolyMeshes.beveled_block("th_v3_found", Vector3(19.4, 0.30, 11.4), 0.03), stone_mat, Vector3(0.0, 0.15, -14.0))
	LowPolyMeshes.add_detail(th_root, "TH_Floor", LowPolyMeshes.beveled_block("th_v4_stone_floor", Vector3(19.0, 0.06, 11.0), 0.01), th_stone_floor, Vector3(0.0, CABIN_FLOOR_Y - 0.03, -14.0))
	LowPolyMeshes.add_detail(th_root, "TH_ParquetInset", LowPolyMeshes.beveled_block("th_v4_parquet", Vector3(15.6, 0.024, 7.8), 0.008), oak_floor_mat, Vector3(0.0, CABIN_FLOOR_Y + 0.002, -14.0))
	LowPolyMeshes.add_detail(th_root, "TH_Carpet", LowPolyMeshes.beveled_block("th_v3_carpet", Vector3(2.90, 0.034, 8.6), 0.01), carpet_mat, Vector3(0.0, CABIN_FLOOR_Y + 0.018, -12.6))
	for sx in [-1.42, 1.42]:
		LowPolyMeshes.add_detail(th_root, "TH_CTrim_%s" % str(sx), LowPolyMeshes.beveled_block("th_v3_ctrim", Vector3(0.11, 0.042, 8.68), 0.01), gold_mat, Vector3(sx, CABIN_FLOOR_Y + 0.022, -12.6))

	# Trophy Hall North Wall with TWO clear see-through panoramic windows flanking the Grand Dais (x = ±7.6)
	var th_glass_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.76, 0.90, 1.0, 0.14), 0.10, 0.08, Color(0.55, 0.76, 0.95, 1.0), 0.06, true
	)
	th_glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	LowPolyMeshes.add_detail(th_root, "TH_WallNCenter", LowPolyMeshes.beveled_block("th_v4_wnc", Vector3(13.6, wing_h, 0.48), 0.03), log_wall_mat, Vector3(0.0, CABIN_FLOOR_Y + wing_h * 0.5, -19.5))
	for nwx in [-7.6, 7.6]:
		var ntag: String = "L" if nwx < 0.0 else "R"
		var edge_x: float = -8.95 if nwx < 0.0 else 8.95
		LowPolyMeshes.add_detail(th_root, "TH_WNEdge_%s" % ntag, LowPolyMeshes.beveled_block("th_v4_wne", Vector3(1.1, wing_h, 0.48), 0.03), log_wall_mat, Vector3(edge_x, CABIN_FLOOR_Y + wing_h * 0.5, -19.5))
		LowPolyMeshes.add_detail(th_root, "TH_WNLow_%s" % ntag, LowPolyMeshes.beveled_block("th_v4_wnl", Vector3(1.6, 1.35, 0.48), 0.02), log_wall_mat, Vector3(nwx, CABIN_FLOOR_Y + 0.675, -19.5))
		LowPolyMeshes.add_detail(th_root, "TH_WNUp_%s" % ntag, LowPolyMeshes.beveled_block("th_v4_wnu", Vector3(1.6, 2.35, 0.48), 0.02), log_wall_mat, Vector3(nwx, CABIN_FLOOR_Y + 4.225, -19.5))
		LowPolyMeshes.add_detail(th_root, "TH_WNGlass_%s" % ntag, LowPolyMeshes.beveled_block("th_v4_wng", Vector3(1.6, 1.70, 0.06), 0.01), th_glass_mat, Vector3(nwx, CABIN_FLOOR_Y + 2.20, -19.5))
		LowPolyMeshes.add_detail(th_root, "TH_WNMullV_%s" % ntag, LowPolyMeshes.beveled_block("th_v4_wnmv", Vector3(0.10, 1.74, 0.16), 0.01), trim_timber_mat, Vector3(nwx, CABIN_FLOOR_Y + 2.20, -19.5))
		LowPolyMeshes.add_detail(th_root, "TH_WNSill_%s" % ntag, LowPolyMeshes.beveled_block("th_v4_wns", Vector3(1.86, 0.12, 0.64), 0.02), trim_timber_mat, Vector3(nwx, CABIN_FLOOR_Y + 1.34, -19.5))

	LowPolyMeshes.add_detail(th_root, "TH_WallW", LowPolyMeshes.beveled_block("th_v3_ww", Vector3(0.48, wing_h, 11.4), 0.03), log_wall_mat, Vector3(-9.5, CABIN_FLOOR_Y + wing_h * 0.5, -14.0))

	# Trophy Hall East Wall (x = +9.5) with NEW Panoramic Window (z: -17.6..-15.4) & NEW East Garden Door (z: -13.0..-11.0)!
	LowPolyMeshes.add_detail(th_root, "TH_WENorth", LowPolyMeshes.beveled_block("th_v4_wen", Vector3(0.48, wing_h, 1.9), 0.03), log_wall_mat, Vector3(9.5, CABIN_FLOOR_Y + wing_h * 0.5, -18.55))
	LowPolyMeshes.add_detail(th_root, "TH_WEWinLow", LowPolyMeshes.beveled_block("th_v4_wewl", Vector3(0.48, 1.30, 2.2), 0.02), log_wall_mat, Vector3(9.5, CABIN_FLOOR_Y + 0.65, -16.5))
	LowPolyMeshes.add_detail(th_root, "TH_WEWinUp", LowPolyMeshes.beveled_block("th_v4_wewu", Vector3(0.48, 2.35, 2.2), 0.02), log_wall_mat, Vector3(9.5, CABIN_FLOOR_Y + 4.225, -16.5))
	LowPolyMeshes.add_detail(th_root, "TH_WEGlass", LowPolyMeshes.beveled_block("th_v4_weg", Vector3(0.06, 1.75, 2.20), 0.01), th_glass_mat, Vector3(9.5, CABIN_FLOOR_Y + 2.175, -16.5))
	LowPolyMeshes.add_detail(th_root, "TH_WEMullV", LowPolyMeshes.beveled_block("th_v4_wemv", Vector3(0.16, 1.80, 0.10), 0.01), trim_timber_mat, Vector3(9.5, CABIN_FLOOR_Y + 2.175, -16.5))
	LowPolyMeshes.add_detail(th_root, "TH_WEMullH", LowPolyMeshes.beveled_block("th_v4_wemh", Vector3(0.16, 0.10, 2.26), 0.01), trim_timber_mat, Vector3(9.5, CABIN_FLOOR_Y + 2.175, -16.5))
	LowPolyMeshes.add_detail(th_root, "TH_WESill", LowPolyMeshes.beveled_block("th_v4_wes", Vector3(0.66, 0.12, 2.48), 0.02), trim_timber_mat, Vector3(9.5, CABIN_FLOOR_Y + 1.29, -16.5))
	LowPolyMeshes.add_detail(th_root, "TH_WEMid", LowPolyMeshes.beveled_block("th_v4_wem", Vector3(0.48, wing_h, 2.4), 0.03), log_wall_mat, Vector3(9.5, CABIN_FLOOR_Y + wing_h * 0.5, -14.2))
	LowPolyMeshes.add_detail(th_root, "TH_WEDoorHdr", LowPolyMeshes.beveled_block("th_v4_wedh", Vector3(0.48, 2.50, 2.0), 0.02), log_wall_mat, Vector3(9.5, CABIN_FLOOR_Y + 4.15, -12.0))
	LowPolyMeshes.add_detail(th_root, "TH_WESouth", LowPolyMeshes.beveled_block("th_v4_wes2", Vector3(0.48, wing_h, 2.5), 0.03), log_wall_mat, Vector3(9.5, CABIN_FLOOR_Y + wing_h * 0.5, -9.75))

	# NEW Door #3: Hinged Trophy Hall East Garden Door (x = +9.5, z: -13.0..-11.0) + Exterior Oak Steps
	for edz in [-13.0, -11.0]:
		LowPolyMeshes.add_detail(th_root, "EDoorJamb_%s" % str(edz), LowPolyMeshes.lathe("hc_v4_wdj", [Vector3(0.13, 0.0, 0.85), Vector3(0.11, 2.70, 1.0), Vector3(0.16, 2.86, 1.06)], 8), trim_timber_mat, Vector3(9.5, CABIN_FLOOR_Y, edz))
	LowPolyMeshes.add_detail(th_root, "EDoorArch", LowPolyMeshes.arch_ring("hc_v4_eda", 2.0, 0.42, 0.16, 0.58, 8, true), trim_timber_mat, Vector3(9.5, CABIN_FLOOR_Y + 2.70, -12.0), Vector3(0.0, 90.0, 0.0))
	var eg_door_mat: StandardMaterial3D = CabinTextures.make_textured_mat("carved_door", Color(0.46, 0.28, 0.18, 1.0), 0.52, 0.06, 0.72, 1.15)
	_east_garden_door_pivot = Node3D.new()
	_east_garden_door_pivot.name = "EastGardenDoorPivot"
	_east_garden_door_pivot.position = Vector3(9.5, CABIN_FLOOR_Y, -12.96)
	th_root.add_child(_east_garden_door_pivot)
	LowPolyMeshes.add_detail(_east_garden_door_pivot, "DoorSlab", LowPolyMeshes.beveled_block("hc_v4_wd_slab", Vector3(0.16, 2.82, 1.92), 0.03), eg_door_mat, Vector3(0.0, 1.42, 0.96))
	LowPolyMeshes.add_detail(_east_garden_door_pivot, "StrapHi", LowPolyMeshes.beveled_block("hc_v4_wd_st", Vector3(0.20, 0.10, 1.40), 0.015), iron_mat, Vector3(0.0, 2.18, 0.72))
	LowPolyMeshes.add_detail(_east_garden_door_pivot, "StrapLo", LowPolyMeshes.beveled_block("hc_v4_wd_st", Vector3(0.20, 0.10, 1.40), 0.015), iron_mat, Vector3(0.0, 0.62, 0.72))
	LowPolyMeshes.add_detail(_east_garden_door_pivot, "HandleOut", LowPolyMeshes.crystal("hc_dhandle", 0.09, 0.20, 6), gold_mat, Vector3(0.14, 1.32, 1.66))
	LowPolyMeshes.add_detail(_east_garden_door_pivot, "HandleIn", LowPolyMeshes.crystal("hc_dhandle", 0.09, 0.20, 6), gold_mat, Vector3(-0.14, 1.32, 1.66))
	LowPolyMeshes.add_detail(th_root, "EStepTop", LowPolyMeshes.beveled_block("hc_v4_est", Vector3(0.56, 0.22, 2.4), 0.02), oak_floor_mat, Vector3(9.92, 0.19, -12.0))
	LowPolyMeshes.add_detail(th_root, "EStepMid", LowPolyMeshes.beveled_block("hc_v4_esm", Vector3(0.56, 0.14, 2.5), 0.02), oak_floor_mat, Vector3(10.42, 0.11, -12.0))
	LowPolyMeshes.add_detail(th_root, "EStepBot", LowPolyMeshes.beveled_block("hc_v4_esb", Vector3(0.58, 0.08, 2.6), 0.02), oak_floor_mat, Vector3(10.90, 0.04, -12.0))

	# Peaked roof & exposed timber rafters
	var rslab_m: ArrayMesh = LowPolyMeshes.beveled_block("th_v3_roof_slab", Vector3(11.4, 0.30, 12.6), 0.04)
	LowPolyMeshes.add_detail(th_root, "TH_RoofL", rslab_m, roof_mat, Vector3(-4.9, 6.80, -14.0), Vector3(0.0, 0.0, 18.0))
	LowPolyMeshes.add_detail(th_root, "TH_RoofR", rslab_m, roof_mat, Vector3(4.9, 6.80, -14.0), Vector3(0.0, 0.0, -18.0))
	LowPolyMeshes.add_detail(th_root, "TH_GableN", LowPolyMeshes.beveled_block("th_v3_gable", Vector3(14.8, 2.55, 0.44), 0.02, Vector2(0.05, 1.0), Vector2(1.0, 1.0)), log_wall_mat, Vector3(0.0, 6.90, -19.5))
	var th_tie_m: ArrayMesh = LowPolyMeshes.beveled_block("th_v3_tie", Vector3(18.6, 0.24, 0.24), 0.02)
	for rz in [-16.4, -12.0]:
		LowPolyMeshes.add_detail(th_root, "TH_Tie_%s" % str(rz), th_tie_m, trim_timber_mat, Vector3(0.0, 5.65, rz))

	# Raised Grand Trophy Dais inside North Trophy Hall
	LowPolyMeshes.add_detail(
		th_root, "GrandDais",
		LowPolyMeshes.beveled_block("th_v3_dais", Vector3(12.4, 0.42, 2.8), 0.08, Vector2(0.95, 0.94), Vector2(1.04, 1.04)),
		stone_mat, Vector3(0.0, CABIN_FLOOR_Y + 0.21, -17.9)
	)
	LowPolyMeshes.add_detail(
		th_root, "GrandDaisTrim",
		LowPolyMeshes.beveled_block("th_v3_dais_trim", Vector3(12.54, 0.08, 2.92), 0.02),
		gold_mat, Vector3(0.0, CABIN_FLOOR_Y + 0.42, -17.9)
	)

	# Emissive gilded wall sconces framing Trophy Hall East Wall (0 extra OmniLights!)
	var sc_m: ArrayMesh = LowPolyMeshes.beveled_block("th_ach_sconce", Vector3(0.22, 0.44, 0.22), 0.04)
	var sf_m: ArrayMesh = LowPolyMeshes.crystal("th_ach_flame", 0.12, 0.34, 5)
	for sz in [-16.8, -14.0, -11.2]:
		LowPolyMeshes.add_detail(th_root, "TH_SconceE_%s" % str(sz), sc_m, iron_mat, Vector3(9.18, CABIN_FLOOR_Y + 3.0, sz))
		LowPolyMeshes.add_detail(th_root, "TH_SFlameE_%s" % str(sz), sf_m, flame_mat, Vector3(9.14, CABIN_FLOOR_Y + 3.38, sz))


func _build_fireplace() -> void:
	var fp_root: Node3D = Node3D.new()
	fp_root.name = "CabinFireplace"
	fp_root.position = Vector3(9.85, CABIN_FLOOR_Y, 2.2)
	add_child(fp_root)

	var stone_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.36, 0.34, 0.38, 1.0), 0.52, 0.06, 0.88, 1.40)
	var log_mat: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.28, 0.16, 0.09, 1.0), 1.0, 0.0, 0.92, 1.2)
	var mantle_mat: StandardMaterial3D = CabinTextures.make_textured_mat("oak_planks", Color(0.42, 0.25, 0.14, 1.0), 0.85, 0.04, 0.78, 1.0)
	var iron_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.20, 0.20, 0.24, 1.0), 1.6, 0.74, 0.42, 0.8)
	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.92, 0.74, 0.28, 1.0), 1.6, 0.78, 0.30, 0.65)
	var cream_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.90, 0.84, 0.74, 1.0), 2.0, 0.02, 0.90, 0.7)
	var ember_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.38, 0.08, 1.0), 0.0, 0.4, Color(1.0, 0.42, 0.08, 1.0), 3.4
	)
	var flame_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.86, 0.45, 1.0), 0.0, 0.25, Color(1.0, 0.66, 0.20, 1.0), 3.0
	)

	LowPolyMeshes.add_detail(
		fp_root, "HearthSlab",
		LowPolyMeshes.beveled_block("hc_fp_slab", Vector3(1.25, 0.18, 3.1), 0.03),
		stone_mat, Vector3(-0.22, 0.09, 0.0)
	)
	for sz in [-1.18, 1.18]:
		LowPolyMeshes.add_detail(
			fp_root, "Jamb_%s" % str(sz),
			LowPolyMeshes.beveled_block("hc_fp_jamb", Vector3(0.72, 1.95, 0.46), 0.05),
			stone_mat, Vector3(0.0, 1.02, sz)
		)
	LowPolyMeshes.add_detail(
		fp_root, "Lintel",
		LowPolyMeshes.beveled_block("hc_fp_lint", Vector3(0.76, 0.48, 2.84), 0.05),
		stone_mat, Vector3(0.0, 2.02, 0.0)
	)
	LowPolyMeshes.add_detail(
		fp_root, "HearthArch",
		LowPolyMeshes.arch_ring("hc_v3_fp_arch", 1.92, 0.48, 0.20, 0.74, 8, false),
		stone_mat, Vector3(-0.04, 1.38, 0.0), Vector3(0.0, 90.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		fp_root, "ChimneyFlue",
		LowPolyMeshes.beveled_block("hc_v3_fp_chim", Vector3(1.24, 6.8, 1.92), 0.10, Vector2(0.70, 0.72), Vector2(1.12, 1.12)),
		stone_mat, Vector3(0.72, 4.9, 0.0)
	)
	LowPolyMeshes.add_detail(
		fp_root, "ChimneyCrown",
		LowPolyMeshes.beveled_block("hc_v3_fp_crown", Vector3(1.16, 0.26, 1.66), 0.05),
		stone_mat, Vector3(0.72, 8.34, 0.0)
	)

	# Sturdy oak Mantle Shelf + candlesticks + ceramic pitcher + framed mountain painting
	LowPolyMeshes.add_detail(
		fp_root, "MantleShelf",
		LowPolyMeshes.beveled_block("hc_v2_fp_mantle", Vector3(0.92, 0.14, 3.24), 0.03),
		mantle_mat, Vector3(-0.16, 2.32, 0.0)
	)
	for cz in [-1.12, 1.12]:
		LowPolyMeshes.add_detail(
			fp_root, "MantleCandleBase_%s" % str(cz),
			LowPolyMeshes.lathe("hc_v2_mcbase", [Vector3(0.09, 0.0, 0.85), Vector3(0.045, 0.12, 1.02)], 6),
			gold_mat, Vector3(-0.24, 2.39, cz)
		)
		LowPolyMeshes.add_detail(
			fp_root, "MantleCandleWax_%s" % str(cz),
			LowPolyMeshes.lathe("hc_v2_mcwax", [Vector3(0.038, 0.0, 0.90), Vector3(0.034, 0.22, 1.02)], 6),
			cream_mat, Vector3(-0.24, 2.51, cz)
		)
		LowPolyMeshes.add_detail(
			fp_root, "MantleCandleFlame_%s" % str(cz),
			LowPolyMeshes.crystal("hc_v2_mcflame", 0.042, 0.12, 4),
			flame_mat, Vector3(-0.24, 2.78, cz)
		)
	LowPolyMeshes.add_detail(
		fp_root, "MantlePitcher",
		LowPolyMeshes.lathe("hc_v2_mpitch", [
			Vector3(0.09, 0.0, 0.84),
			Vector3(0.14, 0.14, 1.02),
			Vector3(0.07, 0.28, 1.06),
			Vector3(0.09, 0.34, 1.02),
		], 7),
		CabinTextures.make_textured_mat("parchment", Color(0.76, 0.42, 0.28, 1.0), 1.8, 0.06, 0.72, 0.75),
		Vector3(-0.24, 2.39, -0.58)
	)
	# Framed Mountain Painting mounted above the mantle
	LowPolyMeshes.add_detail(
		fp_root, "PaintingFrame",
		LowPolyMeshes.beveled_block("hc_v2_pframe", Vector3(0.10, 1.04, 1.56), 0.025),
		log_mat, Vector3(0.20, 3.25, 0.0)
	)
	LowPolyMeshes.add_detail(
		fp_root, "PaintingCanvas",
		LowPolyMeshes.beveled_block("hc_v2_pcanvas", Vector3(0.06, 0.86, 1.38), 0.01),
		CabinTextures.make_textured_mat("parchment", Color(0.32, 0.46, 0.66, 1.0), 1.4, 0.02, 0.88, 0.45),
		Vector3(0.17, 3.25, 0.0)
	)
	LowPolyMeshes.add_detail(
		fp_root, "PaintingPeakA",
		LowPolyMeshes.crystal("hc_v2_ppeak", 0.34, 0.56, 4),
		CabinTextures.make_textured_mat("river_stone", Color(0.28, 0.34, 0.40, 1.0), 1.2, 0.0, 0.90, 0.6),
		Vector3(0.13, 3.10, -0.22), Vector3(0.0, 0.0, 0.0), Vector3(0.25, 1.0, 1.1)
	)
	LowPolyMeshes.add_detail(
		fp_root, "PaintingPeakB",
		LowPolyMeshes.crystal("hc_v2_ppeak", 0.34, 0.56, 4),
		CabinTextures.make_textured_mat("river_stone", Color(0.22, 0.36, 0.28, 1.0), 1.2, 0.0, 0.90, 0.6),
		Vector3(0.13, 3.04, 0.26), Vector3(0.0, 0.0, 0.0), Vector3(0.25, 0.78, 1.0)
	)
	LowPolyMeshes.add_detail(
		fp_root, "PaintingMoon",
		LowPolyMeshes.crystal("hc_v2_pmoon", 0.09, 0.18, 6),
		LowPolyMeshes.make_mat(Color(1.0, 0.92, 0.66, 1.0), 0.0, 0.3, Color(1.0, 0.86, 0.50, 1.0), 0.9),
		Vector3(0.13, 3.46, 0.36)
	)

	# Glowing embers, firewood logs & hanging iron hearth kettle
	LowPolyMeshes.add_detail(
		fp_root, "EmberBed",
		LowPolyMeshes.lathe("hc_fp_embers", [Vector3(0.48, 0.0, 0.85), Vector3(0.32, 0.16, 1.08)], 7, 0.72, 1.35),
		ember_mat, Vector3(-0.18, 0.16, 0.0)
	)
	for li in range(3):
		LowPolyMeshes.add_detail(
			fp_root, "Log_%d" % li,
			LowPolyMeshes.lathe("hc_fp_log", [Vector3(0.09, -0.52, 0.82), Vector3(0.09, 0.52, 1.0)], 6),
			log_mat, Vector3(-0.18, 0.28, -0.18 + float(li) * 0.18), Vector3(72.0, float(li * 36), 0.0)
		)
	LowPolyMeshes.add_detail(
		fp_root, "KettleBar",
		LowPolyMeshes.beveled_block("hc_v2_kbar", Vector3(0.06, 0.06, 1.2), 0.01),
		iron_mat, Vector3(-0.18, 1.22, 0.0)
	)
	LowPolyMeshes.add_detail(
		fp_root, "HearthKettle",
		LowPolyMeshes.lathe("hc_v2_kettle", [Vector3(0.18, 0.0, 0.82), Vector3(0.24, 0.18, 1.0), Vector3(0.14, 0.34, 1.06)], 7),
		iron_mat, Vector3(-0.18, 0.82, -0.14)
	)

	# Firewood basket + iron poker stand tucked beside south jamb
	LowPolyMeshes.add_detail(
		fp_root, "FirewoodBasket",
		LowPolyMeshes.beveled_block("hc_v2_wbask", Vector3(0.62, 0.36, 0.68), 0.04),
		mantle_mat, Vector3(-0.22, 0.18, 1.85)
	)
	for wi in range(3):
		LowPolyMeshes.add_detail(
			fp_root, "BasketLog_%d" % wi,
			LowPolyMeshes.lathe("hc_fp_log", [Vector3(0.09, -0.52, 0.82), Vector3(0.09, 0.52, 1.0)], 6),
			log_mat, Vector3(-0.22 + (float(wi % 2) - 0.5) * 0.16, 0.42 + float(wi / 2) * 0.14, 1.85),
			Vector3(88.0, float(wi * 12) - 6.0, 0.0)
		)
	LowPolyMeshes.add_detail(
		fp_root, "PokerStandBase",
		LowPolyMeshes.lathe("hc_v2_pbase", [Vector3(0.16, 0.0, 0.85), Vector3(0.12, 0.06, 1.04)], 6),
		iron_mat, Vector3(-0.42, 0.0, -1.62)
	)
	LowPolyMeshes.add_detail(
		fp_root, "PokerRod",
		LowPolyMeshes.lathe("hc_v2_prod", [Vector3(0.024, 0.06, 0.86), Vector3(0.022, 0.88, 1.02)], 5),
		iron_mat, Vector3(-0.42, 0.0, -1.62)
	)

	_hearth_fire_vfx = ElementalVFX.attach_element_vfx(fp_root, "fire", 0.38, false, "CabinHearthFireVFX")
	if _hearth_fire_vfx:
		_hearth_fire_vfx.position = Vector3(-0.18, 0.38, 0.0)

	_fireplace_light = OmniLight3D.new()
	_fireplace_light.position = Vector3(-1.05, 1.55, 0.0)
	_fireplace_light.light_color = Color(1.0, 0.62, 0.24, 1.0)
	_fireplace_light.light_energy = 3.2
	_fireplace_light.omni_range = 15.0
	fp_root.add_child(_fireplace_light)

	# Exterior chimney smoke particles
	var smoke: CPUParticles3D = CPUParticles3D.new()
	smoke.name = "ChimneySmoke"
	smoke.position = Vector3(0.72, 8.5, 0.0)
	smoke.amount = 8 if GameState.is_mobile_platform() else 18
	smoke.lifetime = 3.8
	smoke.preprocess = 1.5
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.direction = Vector3(0.18, 1.0, 0.10)
	smoke.spread = 18.0
	smoke.gravity = Vector3(0.12, 0.32, 0.0)
	smoke.initial_velocity_min = 0.6
	smoke.initial_velocity_max = 1.15
	var s_mesh: BoxMesh = BoxMesh.new()
	s_mesh.size = Vector3(0.42, 0.42, 0.42)
	var s_mat: StandardMaterial3D = StandardMaterial3D.new()
	s_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s_mat.albedo_color = Color(0.58, 0.60, 0.66, 0.36)
	s_mesh.material = s_mat
	smoke.mesh = s_mesh
	fp_root.add_child(smoke)


func _build_homey_details() -> void:
	var homey_root: Node3D = Node3D.new()
	homey_root.name = "HomeyDetailsRoot"
	add_child(homey_root)

	var wood_dark: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.28, 0.17, 0.10, 1.0), 0.95, 0.04, 0.84, 1.0)
	var oak_mat: StandardMaterial3D = CabinTextures.make_textured_mat("oak_planks", Color(0.46, 0.29, 0.16, 1.0), 0.95, 0.04, 0.78, 0.95)
	var curtain_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.56, 0.16, 0.18, 1.0), 1.8, 0.02, 0.92, 0.95)
	var rug_green: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.17, 0.36, 0.25, 1.0), 1.6, 0.02, 0.92, 0.95)
	var rug_cream: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.86, 0.79, 0.66, 1.0), 1.8, 0.02, 0.92, 0.85)
	var mat_straw: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.62, 0.48, 0.28, 1.0), 2.4, 0.0, 0.96, 1.1)
	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.92, 0.74, 0.28, 1.0), 1.6, 0.78, 0.30, 0.65)
	var iron_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.20, 0.20, 0.25, 1.0), 1.6, 0.74, 0.40, 0.80)
	var pot_clay: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.64, 0.34, 0.22, 1.0), 1.8, 0.04, 0.82, 0.9)
	var leaf_mat: StandardMaterial3D = CabinTextures.make_textured_mat("pine_foliage", Color(0.20, 0.46, 0.24, 1.0), 1.6, 0.0, 0.84, 1.05)
	var amber_glow: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.84, 0.44, 1.0), 0.0, 0.22, Color(1.0, 0.70, 0.22, 1.0), 2.8
	)

	# 1. Curtains, rods & potted sill herbs on both South windows (x = ±5.6, z = 6.5)
	var curtain_s_m: ArrayMesh = LowPolyMeshes.beveled_block("hc_v2_curt_s", Vector3(0.56, 1.88, 0.14), 0.03)
	var rod_s_m: ArrayMesh = LowPolyMeshes.beveled_block("hc_v2_crod_s", Vector3(3.35, 0.08, 0.08), 0.015)
	var herb_pot_m: ArrayMesh = LowPolyMeshes.lathe("hc_v2_hpot", [Vector3(0.11, 0.0, 0.82), Vector3(0.15, 0.22, 1.04)], 7)
	var herb_leaf_m: ArrayMesh = LowPolyMeshes.crystal("hc_v2_hleaf", 0.16, 0.30, 5)
	for wx in [-5.6, 5.6]:
		var tag: String = "L" if wx < 0.0 else "R"
		LowPolyMeshes.add_detail(homey_root, "CurtainRodS_%s" % tag, rod_s_m, gold_mat, Vector3(wx, CABIN_FLOOR_Y + 2.94, 6.18))
		LowPolyMeshes.add_detail(homey_root, "CurtainSL_%s" % tag, curtain_s_m, curtain_mat, Vector3(wx - 1.32, CABIN_FLOOR_Y + 2.02, 6.16))
		LowPolyMeshes.add_detail(homey_root, "CurtainSR_%s" % tag, curtain_s_m, curtain_mat, Vector3(wx + 1.32, CABIN_FLOOR_Y + 2.02, 6.16))
		LowPolyMeshes.add_detail(homey_root, "SillPotS_%s" % tag, herb_pot_m, pot_clay, Vector3(wx + (0.65 if wx < 0.0 else -0.65), CABIN_FLOOR_Y + 1.30, 6.22))
		LowPolyMeshes.add_detail(homey_root, "SillHerbS_%s" % tag, herb_leaf_m, leaf_mat, Vector3(wx + (0.65 if wx < 0.0 else -0.65), CABIN_FLOOR_Y + 1.62, 6.22))

	# Curtains, rod & herb pot on SW Bedroom Window (x = -10.5, z = 4.55)
	LowPolyMeshes.add_detail(
		homey_root, "CurtainRodW",
		LowPolyMeshes.beveled_block("hc_v2_crod_w", Vector3(0.08, 0.08, 2.95), 0.015),
		gold_mat, Vector3(-10.18, CABIN_FLOOR_Y + 2.94, 4.55)
	)
	var curtain_w_m: ArrayMesh = LowPolyMeshes.beveled_block("hc_v2_curt_w", Vector3(0.14, 1.88, 0.50), 0.03)
	LowPolyMeshes.add_detail(homey_root, "CurtainWL", curtain_w_m, curtain_mat, Vector3(-10.16, CABIN_FLOOR_Y + 2.02, 3.40))
	LowPolyMeshes.add_detail(homey_root, "CurtainWR", curtain_w_m, curtain_mat, Vector3(-10.16, CABIN_FLOOR_Y + 2.02, 5.70))
	LowPolyMeshes.add_detail(homey_root, "SillPotW", herb_pot_m, pot_clay, Vector3(-10.22, CABIN_FLOOR_Y + 1.30, 4.55))
	LowPolyMeshes.add_detail(homey_root, "SillHerbW", herb_leaf_m, leaf_mat, Vector3(-10.22, CABIN_FLOOR_Y + 1.62, 4.55))

	# 2. Living-corner woven area rug (SW bedroom / wardrobe nook)
	LowPolyMeshes.add_detail(
		homey_root, "LivingRugBase",
		LowPolyMeshes.beveled_block("hc_v2_lrug_b", Vector3(3.8, 0.04, 3.6), 0.012),
		rug_green, Vector3(-6.8, CABIN_FLOOR_Y + 0.018, 3.8)
	)
	LowPolyMeshes.add_detail(
		homey_root, "LivingRugTrim",
		LowPolyMeshes.beveled_block("hc_v2_lrug_t", Vector3(3.32, 0.046, 3.12), 0.010),
		rug_cream, Vector3(-6.8, CABIN_FLOOR_Y + 0.022, 3.8)
	)
	LowPolyMeshes.add_detail(
		homey_root, "LivingRugInner",
		LowPolyMeshes.beveled_block("hc_v2_lrug_i", Vector3(2.96, 0.052, 2.76), 0.010),
		rug_green, Vector3(-6.8, CABIN_FLOOR_Y + 0.026, 3.8)
	)

	# 3. Woven welcome mat inside front door + entry coat rack with hanging scarf
	LowPolyMeshes.add_detail(
		homey_root, "WelcomeMat",
		LowPolyMeshes.beveled_block("hc_v2_wmat", Vector3(2.15, 0.036, 1.02), 0.01),
		mat_straw, Vector3(0.0, CABIN_FLOOR_Y + 0.02, 5.75)
	)
	var coat_root: Node3D = Node3D.new()
	coat_root.name = "EntryCoatRack"
	coat_root.position = Vector3(-2.15, CABIN_FLOOR_Y, 5.95)
	homey_root.add_child(coat_root)
	LowPolyMeshes.add_detail(coat_root, "CoatBase", LowPolyMeshes.lathe("hc_v2_crbase", [Vector3(0.32, 0.0, 0.82), Vector3(0.14, 0.12, 1.02)], 6), wood_dark, Vector3.ZERO)
	LowPolyMeshes.add_detail(coat_root, "CoatPole", LowPolyMeshes.lathe("hc_v2_crpole", [Vector3(0.05, 0.10, 0.86), Vector3(0.04, 1.92, 1.02)], 6), oak_mat, Vector3.ZERO)
	for pi in range(4):
		var pa: float = float(pi) * (PI * 0.5)
		LowPolyMeshes.add_detail(
			coat_root, "CoatPeg_%d" % pi,
			LowPolyMeshes.beveled_block("hc_v2_crpeg", Vector3(0.24, 0.05, 0.05), 0.01),
			gold_mat, Vector3(cos(pa) * 0.12, 1.76, sin(pa) * 0.12), Vector3(0.0, -rad_to_deg(pa), 26.0)
		)
	LowPolyMeshes.add_detail(
		coat_root, "HangingScarf",
		LowPolyMeshes.beveled_block("hc_v2_cscarf", Vector3(0.16, 0.62, 0.12), 0.03),
		curtain_mat, Vector3(0.16, 1.42, 0.04), Vector3(0.0, 12.0, -8.0)
	)

	# 4. Wall tapestries flanking the North Trophy Dais + quilted wall hanging on SE wall
	var tap_m: ArrayMesh = LowPolyMeshes.beveled_block("hc_v2_tap", Vector3(1.65, 2.35, 0.08), 0.02)
	var tap_rod_m: ArrayMesh = LowPolyMeshes.beveled_block("hc_v2_trod", Vector3(2.05, 0.09, 0.10), 0.015)
	for tx in [-7.8, 7.8]:
		var ttag: String = "L" if tx < 0.0 else "R"
		LowPolyMeshes.add_detail(homey_root, "TapestryRod_%s" % ttag, tap_rod_m, gold_mat, Vector3(tx, CABIN_FLOOR_Y + 4.02, -8.20))
		LowPolyMeshes.add_detail(homey_root, "Tapestry_%s" % ttag, tap_m, curtain_mat if tx < 0.0 else rug_green, Vector3(tx, CABIN_FLOOR_Y + 2.82, -8.22))
		LowPolyMeshes.add_detail(homey_root, "TapestryGold_%s" % ttag, LowPolyMeshes.beveled_block("hc_v2_tgold", Vector3(0.55, 0.55, 0.10), 0.012), gold_mat, Vector3(tx, CABIN_FLOOR_Y + 2.95, -8.21), Vector3(0.0, 0.0, 45.0))
	LowPolyMeshes.add_detail(homey_root, "QuiltHangingRod", LowPolyMeshes.beveled_block("hc_v2_qhrod", Vector3(1.45, 0.08, 0.08), 0.015), gold_mat, Vector3(8.7, CABIN_FLOOR_Y + 3.22, 6.20))
	LowPolyMeshes.add_detail(homey_root, "QuiltHanging", LowPolyMeshes.beveled_block("hc_v2_qh", Vector3(1.22, 1.38, 0.08), 0.02), rug_cream, Vector3(8.7, CABIN_FLOOR_Y + 2.50, 6.22))

	# 5. Four hanging iron-and-amber-glass beam lanterns (emissive only — 0 extra OmniLights!)
	var chain_m: ArrayMesh = LowPolyMeshes.lathe("hc_v2_lchain", [Vector3(0.025, 0.0, 0.85), Vector3(0.025, 0.78, 1.0)], 5)
	var lcap_m: ArrayMesh = LowPolyMeshes.lathe("hc_v2_lcap", [Vector3(0.22, 0.0, 0.84), Vector3(0.10, 0.16, 1.04)], 6)
	var lglass_m: ArrayMesh = LowPolyMeshes.crystal("hc_v2_lglass", 0.14, 0.30, 6)
	for lx in [-4.2, 4.2]:
		for lz in [-1.5, 2.0]:
			var lpos: Vector3 = Vector3(lx, 4.45, lz)
			LowPolyMeshes.add_detail(homey_root, "BeamRod_%s_%s" % [str(lx), str(lz)], chain_m, iron_mat, lpos + Vector3(0.0, 0.14, 0.0))
			LowPolyMeshes.add_detail(homey_root, "BeamCap_%s_%s" % [str(lx), str(lz)], lcap_m, iron_mat, lpos + Vector3(0.0, 0.08, 0.0))
			LowPolyMeshes.add_detail(homey_root, "BeamGlow_%s_%s" % [str(lx), str(lz)], lglass_m, amber_glow, lpos + Vector3(0.0, -0.10, 0.0))

	# 6. Corner potted ferns inside the cabin & flanking the front doorway
	var fern_pot_m: ArrayMesh = LowPolyMeshes.lathe("hc_v2_fpot", [Vector3(0.22, 0.0, 0.80), Vector3(0.30, 0.42, 1.02), Vector3(0.33, 0.50, 1.06)], 7)
	var fern_leaf_m: ArrayMesh = LowPolyMeshes.crystal("hc_v2_fleaf", 0.24, 0.68, 5)
	for fp in [
		Vector3(-9.55, CABIN_FLOOR_Y, -7.65),
		Vector3(9.55, CABIN_FLOOR_Y, -7.65),
		Vector3(-1.85, CABIN_FLOOR_Y, 6.0),
		Vector3(1.85, CABIN_FLOOR_Y, 6.0),
	]:
		var froot: Node3D = Node3D.new()
		froot.position = fp
		homey_root.add_child(froot)
		LowPolyMeshes.add_detail(froot, "Pot", fern_pot_m, pot_clay, Vector3.ZERO)
		for fi in range(4):
			var fa: float = float(fi) * (PI * 0.5)
			LowPolyMeshes.add_detail(
				froot, "Frond_%d" % fi, fern_leaf_m, leaf_mat,
				Vector3(cos(fa) * 0.14, 0.72, sin(fa) * 0.14),
				Vector3(sin(fa) * 26.0, -rad_to_deg(fa), cos(fa) * -26.0)
			)

	# 7. Porch stacked firewood rack on the East side of the covered porch
	var wrack: Node3D = Node3D.new()
	wrack.name = "PorchFirewoodRack"
	wrack.position = Vector3(4.8, CABIN_FLOOR_Y, 7.35)
	homey_root.add_child(wrack)
	for rx in [-0.82, 0.82]:
		LowPolyMeshes.add_detail(wrack, "RackPost_%s" % str(rx), LowPolyMeshes.beveled_block("hc_v2_frpost", Vector3(0.10, 0.96, 0.56), 0.02), wood_dark, Vector3(rx, 0.48, 0.0))
	LowPolyMeshes.add_detail(wrack, "RackFloor", LowPolyMeshes.beveled_block("hc_v2_frbase", Vector3(1.74, 0.08, 0.56), 0.015), oak_mat, Vector3(0.0, 0.08, 0.0))
	var f_log_m: ArrayMesh = LowPolyMeshes.lathe("hc_v2_flog", [Vector3(0.09, -0.26, 0.82), Vector3(0.09, 0.26, 1.0)], 6)
	for row in range(3):
		var count: int = 5 - (row % 2)
		for col in range(count):
			var lx: float = -0.56 + float(col) * 0.28 + (0.14 if row % 2 == 1 else 0.0)
			LowPolyMeshes.add_detail(
				wrack, "PLog_%d_%d" % [row, col], f_log_m, wood_dark if (row + col) % 2 == 0 else oak_mat,
				Vector3(lx, 0.20 + float(row) * 0.17, 0.0), Vector3(90.0, 0.0, 0.0)
			)


func _build_magical_details() -> void:
	## Enchanted storybook accents (0 extra OmniLight3D — emissive & particle magic only!):
	## - Inlaid Arcane Starlight Floor Medallion at cabin center
	## - Floating enchanted candles bobbing gently beneath rafters
	## - Climbing fairy-ivy vines softening porch columns & cabin corners
	## - Bioluminescent mushroom & twilight crystal clusters around foundation & garden
	## - Drifting outdoor twilight fireflies around the porch & clearing
	var magic_root: Node3D = Node3D.new()
	magic_root.name = "MagicalDetailsRoot"
	add_child(magic_root)

	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.94, 0.78, 0.30, 1.0), 1.6, 0.80, 0.26, 0.60)
	var wax_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.94, 0.89, 0.78, 1.0), 2.0, 0.0, 0.86, 0.50)
	var flame_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.90, 0.52, 1.0), 0.0, 0.20, Color(1.0, 0.74, 0.26, 1.0), 3.2
	)
	var rune_cyan: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.46, 0.94, 1.0, 0.92), 0.12, 0.18, Color(0.30, 0.84, 1.0, 1.0), 2.8, true
	)
	var rune_violet: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.84, 0.52, 1.0, 0.92), 0.12, 0.18, Color(0.74, 0.36, 1.0, 1.0), 2.6, true
	)
	var ivy_mat: StandardMaterial3D = CabinTextures.make_textured_mat("pine_foliage", Color(0.18, 0.44, 0.24, 1.0), 1.8, 0.0, 0.84, 1.0)
	var mush_stem_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.86, 0.82, 0.74, 1.0), 0.0, 0.78)
	var mush_cap_cyan: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.38, 0.92, 0.96, 1.0), 0.05, 0.30, Color(0.24, 0.80, 0.95, 1.0), 2.2
	)
	var mush_cap_violet: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.82, 0.46, 1.0, 1.0), 0.05, 0.30, Color(0.72, 0.32, 0.98, 1.0), 2.0
	)

	# 1. Grand Redesigned Center Emblem — "Sovereign's Starlight Compass & Runic Sanctum"
	#    Multi-layered octagonal obsidian & carved granite sanctuary ring, 8 rough-hewn keystone
	#    compass markers, dual counter-rotating forged-gold astrolabe rings, 8-pointed gilded
	#    heraldic starburst, hovering faceted starlight heart crystal & rising arcane motes!
	var med_root: Node3D = Node3D.new()
	med_root.name = "SovereignCenterEmblem"
	med_root.position = Vector3(0.0, CABIN_FLOOR_Y + 0.024, -1.0)
	magic_root.add_child(med_root)

	var obsidian_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.12, 0.13, 0.18, 1.0), 1.3, 0.24, 0.36, 0.90)
	var granite_mat: StandardMaterial3D = CabinTextures.make_textured_mat("mossy_stone", Color(0.38, 0.37, 0.39, 1.0), 1.1, 0.06, 0.80, 1.15)
	var rose_gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.96, 0.66, 0.34, 1.0), 1.8, 0.88, 0.22, 0.55)
	var rune_gold: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.88, 0.44, 0.96), 0.24, 0.16, Color(1.0, 0.76, 0.22, 1.0), 2.6, true
	)
	_emblem_rune_mat = rune_cyan

	# Stepped octagonal dark obsidian & carved granite plinth base (flush, walkable)
	LowPolyMeshes.add_detail(
		med_root, "SanctumBaseStone",
		LowPolyMeshes.lathe("hc_v4_em_base", [Vector3(2.38, -0.020, 0.84), Vector3(2.30, 0.014, 1.06)], 8),
		granite_mat, Vector3.ZERO
	)
	LowPolyMeshes.add_detail(
		med_root, "SanctumObsidianWell",
		LowPolyMeshes.lathe("hc_v4_em_well", [Vector3(2.08, -0.014, 0.86), Vector3(2.02, 0.020, 1.08)], 16),
		obsidian_mat, Vector3.ZERO
	)

	# 8 Sculpted 3D rough-hewn stone compass keystones around the outer octagonal border + glowing corner runes
	var keystone_m: ArrayMesh = LowPolyMeshes.rough_hewn_stone("hc_v4_em_keyst", Vector3(0.46, 0.068, 0.34), 1451, 0.12)
	var pip_gem_m: ArrayMesh = LowPolyMeshes.crystal("hc_v4_em_pip", 0.065, 0.12, 6)
	for ki in range(8):
		var ka: float = float(ki) * (TAU / 8.0)
		var is_cardinal: bool = (ki % 2 == 0)
		var k_pos: Vector3 = Vector3(sin(ka) * 2.24, 0.018, cos(ka) * 2.24)
		LowPolyMeshes.add_detail(
			med_root, "CompassKeystone_%d" % ki, keystone_m,
			granite_mat, k_pos, Vector3(0.0, rad_to_deg(ka), 0.0),
			Vector3(1.18 if is_cardinal else 0.88, 1.0, 1.0)
		)
		LowPolyMeshes.add_detail(
			med_root, "CompassPip_%d" % ki, pip_gem_m,
			rune_gold if is_cardinal else rune_cyan,
			Vector3(sin(ka) * 2.18, 0.056, cos(ka) * 2.18),
			Vector3(0.0, rad_to_deg(ka), 0.0),
			Vector3(1.1, 0.45, 1.1)
		)

	# Outer Rotating Forged-Gold Astrolabe Ring (16 gilded compass teeth + 8 glowing sapphire rune arcs)
	_emblem_outer_ring = Node3D.new()
	_emblem_outer_ring.name = "EmblemOuterAstrolabe"
	_emblem_outer_ring.position = Vector3(0.0, 0.024, 0.0)
	med_root.add_child(_emblem_outer_ring)

	var arc_gold_m: ArrayMesh = LowPolyMeshes.beveled_block("hc_v4_em_arcg", Vector3(0.76, 0.026, 0.14), 0.008)
	var arc_rune_m: ArrayMesh = LowPolyMeshes.beveled_block("hc_v4_em_arcr", Vector3(0.56, 0.022, 0.07), 0.006)
	var tooth_m: ArrayMesh = LowPolyMeshes.beveled_block("hc_v4_em_tooth", Vector3(0.11, 0.032, 0.18), 0.006)
	for ai in range(16):
		var aa: float = float(ai) * (TAU / 16.0)
		LowPolyMeshes.add_detail(
			_emblem_outer_ring, "OuterArc_%d" % ai, arc_gold_m, gold_mat,
			Vector3(sin(aa) * 1.88, 0.0, cos(aa) * 1.88), Vector3(0.0, rad_to_deg(aa), 0.0)
		)
		LowPolyMeshes.add_detail(
			_emblem_outer_ring, "OuterTooth_%d" % ai, tooth_m, rose_gold_mat,
			Vector3(sin(aa) * 1.98, 0.004, cos(aa) * 1.98), Vector3(0.0, rad_to_deg(aa), 0.0)
		)
		if ai % 2 == 0:
			LowPolyMeshes.add_detail(
				_emblem_outer_ring, "OuterRune_%d" % ai, arc_rune_m, rune_cyan,
				Vector3(sin(aa) * 1.72, 0.004, cos(aa) * 1.72), Vector3(0.0, rad_to_deg(aa), 0.0)
			)

	# Inner Counter-Rotating Filigree Rose-Gold & Violet Arcane Ring
	_emblem_inner_ring = Node3D.new()
	_emblem_inner_ring.name = "EmblemInnerFiligree"
	_emblem_inner_ring.position = Vector3(0.0, 0.028, 0.0)
	med_root.add_child(_emblem_inner_ring)

	var inner_seg_m: ArrayMesh = LowPolyMeshes.beveled_block("hc_v4_em_inseg", Vector3(0.62, 0.024, 0.09), 0.006)
	var inner_gem_m: ArrayMesh = LowPolyMeshes.crystal("hc_v4_em_ingem", 0.08, 0.16, 4)
	for ii in range(12):
		var ia: float = float(ii) * (TAU / 12.0)
		LowPolyMeshes.add_detail(
			_emblem_inner_ring, "InnerSeg_%d" % ii, inner_seg_m, rose_gold_mat,
			Vector3(sin(ia) * 1.24, 0.0, cos(ia) * 1.24), Vector3(0.0, rad_to_deg(ia), 0.0)
		)
		if ii % 3 == 0:
			LowPolyMeshes.add_detail(
				_emblem_inner_ring, "InnerShard_%d" % ii, inner_gem_m, rune_violet,
				Vector3(sin(ia) * 1.24, 0.018, cos(ia) * 1.24), Vector3(90.0, rad_to_deg(ia), 0.0), Vector3(1.0, 1.0, 0.4)
			)

	# Sculpted 8-Pointed Heraldic Starburst Crest (4 Forged-Gold Cardinal Spears + 4 Sapphire-Violet Diagonal Rays)
	var cardinal_blade_m: ArrayMesh = LowPolyMeshes.sword_blade("hc_v4_em_cblade", 1.56, 0.24, 0.048, 0.34, 0.0, 1.25)
	var diag_ray_m: ArrayMesh = LowPolyMeshes.sword_blade("hc_v4_em_dray", 1.18, 0.16, 0.038, 0.38, 0.0, 1.15)
	for ci in range(4):
		var ca: float = float(ci) * 90.0
		var rad: float = deg_to_rad(ca)
		LowPolyMeshes.add_detail(
			med_root, "HeraldicSpear_%d" % ci, cardinal_blade_m, gold_mat,
			Vector3(sin(rad) * 0.92, 0.034, cos(rad) * 0.92), Vector3(0.0, ca + 180.0, 0.0)
		)
		var da: float = ca + 45.0
		var drad: float = deg_to_rad(da)
		LowPolyMeshes.add_detail(
			med_root, "ArcaneRay_%d" % ci, diag_ray_m, rune_cyan if (ci % 2 == 0) else rune_violet,
			Vector3(sin(drad) * 0.72, 0.032, cos(drad) * 0.72), Vector3(0.0, da + 180.0, 0.0)
		)

	# Raised Sculpted Central Medallion Boss + Hovering Spinning Starlight Heart Crystal
	LowPolyMeshes.add_detail(
		med_root, "CenterBossRing",
		LowPolyMeshes.lathe("hc_v4_em_bossr", [Vector3(0.46, 0.0, 0.88), Vector3(0.38, 0.052, 1.10)], 12),
		gold_mat, Vector3(0.0, 0.022, 0.0)
	)
	LowPolyMeshes.add_detail(
		med_root, "CenterBossWell",
		LowPolyMeshes.lathe("hc_v4_em_bossw", [Vector3(0.30, 0.0, 0.90), Vector3(0.28, 0.058, 1.12)], 12),
		rune_gold, Vector3(0.0, 0.024, 0.0)
	)
	_emblem_core_gem = Node3D.new()
	_emblem_core_gem.name = "CenterStarlightHeart"
	_emblem_core_gem.position = Vector3(0.0, 0.22, 0.0)
	med_root.add_child(_emblem_core_gem)
	LowPolyMeshes.add_detail(_emblem_core_gem, "HeartCore", LowPolyMeshes.crystal("hc_v4_em_heart", 0.14, 0.34, 6), rune_cyan, Vector3.ZERO)
	LowPolyMeshes.add_detail(_emblem_core_gem, "HeartRing", LowPolyMeshes.lathe("hc_v4_em_hring", [Vector3(0.20, -0.015, 0.9), Vector3(0.20, 0.015, 1.1)], 12), gold_mat, Vector3.ZERO, Vector3(24.0, 0.0, 18.0))

	# Soft rising Starlight Motes drifting upward from the Sovereign Center Emblem
	var emblem_motes: CPUParticles3D = CPUParticles3D.new()
	emblem_motes.name = "EmblemStarlightMotes"
	emblem_motes.position = Vector3(0.0, 0.08, 0.0)
	emblem_motes.amount = 12 if GameState.is_mobile_platform() else 24
	emblem_motes.lifetime = 3.2
	emblem_motes.preprocess = 1.6
	emblem_motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	emblem_motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	emblem_motes.emission_ring_axis = Vector3(0.0, 1.0, 0.0)
	emblem_motes.emission_ring_radius = 1.75
	emblem_motes.emission_ring_inner_radius = 0.25
	emblem_motes.emission_ring_height = 0.08
	emblem_motes.direction = Vector3(0.0, 1.0, 0.0)
	emblem_motes.spread = 12.0
	emblem_motes.gravity = Vector3(0.0, 0.04, 0.0)
	emblem_motes.initial_velocity_min = 0.18
	emblem_motes.initial_velocity_max = 0.42
	emblem_motes.scale_amount_min = 0.65
	emblem_motes.scale_amount_max = 1.25
	var mote_mesh: SphereMesh = SphereMesh.new()
	mote_mesh.radius = 0.028
	mote_mesh.height = 0.056
	mote_mesh.radial_segments = 8
	mote_mesh.rings = 4
	var mote_mat: StandardMaterial3D = StandardMaterial3D.new()
	mote_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mote_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mote_mat.albedo_color = Color(1.0, 0.88, 0.46, 0.90)
	mote_mesh.material = mote_mat
	emblem_motes.mesh = mote_mesh
	med_root.add_child(emblem_motes)

	# 2. Floating Enchanted Candles gently bobbing under the cabin & Trophy Hall rafters
	var fc_wax_m: ArrayMesh = LowPolyMeshes.lathe("hc_v3_fc_wax", [Vector3(0.042, 0.0, 0.88), Vector3(0.036, 0.28, 1.04)], 6)
	var fc_flame_m: ArrayMesh = LowPolyMeshes.crystal("hc_v3_fc_flame", 0.048, 0.14, 5)
	var fc_halo_m: ArrayMesh = LowPolyMeshes.lathe("hc_v3_fc_halo", [Vector3(0.085, -0.01, 0.92), Vector3(0.085, 0.01, 1.08)], 8)
	var candle_spots: Array = [
		Vector3(-2.6, 4.15, 2.6), Vector3(2.6, 4.25, 2.4),
		Vector3(-5.2, 4.35, -0.8), Vector3(5.2, 4.10, -0.6),
		Vector3(-2.8, 4.30, -5.2), Vector3(2.8, 4.20, -5.0),
		Vector3(-3.4, 4.60, -11.4), Vector3(3.4, 4.55, -11.4),
		Vector3(-2.6, 4.70, -15.2), Vector3(2.6, 4.65, -15.2),
	]
	for ci in range(candle_spots.size()):
		var cp: Vector3 = candle_spots[ci]
		var c_piv: Node3D = Node3D.new()
		c_piv.name = "FloatingCandle_%d" % ci
		c_piv.position = cp
		magic_root.add_child(c_piv)
		LowPolyMeshes.add_detail(c_piv, "Wax", fc_wax_m, wax_mat, Vector3.ZERO)
		LowPolyMeshes.add_detail(c_piv, "Flame", fc_flame_m, flame_mat, Vector3(0.0, 0.34, 0.0))
		LowPolyMeshes.add_detail(c_piv, "Halo", fc_halo_m, gold_mat, Vector3(0.0, -0.02, 0.0))
		_floating_candles.append({"node": c_piv, "base_y": cp.y, "phase": float(ci) * 1.13})

	# 3. Enchanted Climbing Ivy & Fairy Blossoms winding up porch columns & cabin corners
	var vine_leaf_m: ArrayMesh = LowPolyMeshes.crystal("hc_v3_vleaf", 0.14, 0.28, 5)
	var bud_m: ArrayMesh = LowPolyMeshes.crystal("hc_v3_vbud", 0.065, 0.14, 4)
	for vx in [-6.6, -2.05, 2.05, 6.6]:
		for step in range(7):
			var t: float = float(step) / 6.0
			var ang: float = t * TAU * 1.25 + (0.0 if vx < 0.0 else PI)
			var vp: Vector3 = Vector3(vx + cos(ang) * 0.20, CABIN_FLOOR_Y + 0.50 + t * 2.65, 8.92 + sin(ang) * 0.20)
			LowPolyMeshes.add_detail(
				magic_root, "PorchVine_%s_%d" % [str(vx), step], vine_leaf_m, ivy_mat,
				vp, Vector3(18.0, -rad_to_deg(ang), 28.0)
			)
			if step % 2 == 1:
				LowPolyMeshes.add_detail(
					magic_root, "PorchBud_%s_%d" % [str(vx), step], bud_m,
					rune_cyan if (step == 3) else flame_mat,
					vp + Vector3(cos(ang) * 0.06, 0.06, sin(ang) * 0.06)
				)

	# 4. Bioluminescent Fairy Mushrooms & Twilight Crystal Clusters around foundation & yard
	var mstem_m: ArrayMesh = LowPolyMeshes.lathe("hc_v3_mstem", [Vector3(0.05, 0.0, 0.84), Vector3(0.035, 0.22, 1.02)], 6)
	var mcap_m: ArrayMesh = LowPolyMeshes.lathe("hc_v3_mcap", [Vector3(0.16, 0.18, 0.84), Vector3(0.14, 0.28, 1.02), Vector3(0.0, 0.34, 1.10)], 7)
	var mcrys_m: ArrayMesh = LowPolyMeshes.crystal("hc_v3_tcrys", 0.14, 0.52, 5)
	var mush_spots: Array = [
		Vector3(-3.0, 0.0, 9.6), Vector3(3.0, 0.0, 9.6),
		Vector3(-7.4, 0.0, 8.8), Vector3(7.4, 0.0, 8.8),
		Vector3(-11.2, 0.0, 5.2), Vector3(11.2, 0.0, 5.2),
		Vector3(-5.8, 0.0, 12.6), Vector3(5.6, 0.0, 12.8),
	]
	for mi in range(mush_spots.size()):
		var mp: Vector3 = mush_spots[mi]
		var cap_mat: StandardMaterial3D = mush_cap_cyan if (mi % 2 == 0) else mush_cap_violet
		for sub in range(3):
			var off: Vector3 = Vector3(cos(float(sub) * 2.1) * 0.22, 0.0, sin(float(sub) * 2.1) * 0.22)
			var scl: float = 0.72 + float(sub) * 0.24
			LowPolyMeshes.add_detail(magic_root, "MStem_%d_%d" % [mi, sub], mstem_m, mush_stem_mat, mp + off, Vector3.ZERO, Vector3.ONE * scl)
			LowPolyMeshes.add_detail(magic_root, "MCap_%d_%d" % [mi, sub], mcap_m, cap_mat, mp + off, Vector3.ZERO, Vector3.ONE * scl)
	for ci in range(4):
		var cp: Vector3 = [
			Vector3(-11.0, 0.24, 7.0),
			Vector3(11.0, 0.24, 7.0),
			Vector3(-4.2, 0.22, 10.2),
			Vector3(4.2, 0.22, 10.2),
		][ci]
		var cmat: StandardMaterial3D = rune_violet if (ci % 2 == 0) else rune_cyan
		LowPolyMeshes.add_detail(magic_root, "YardCrysA_%d" % ci, mcrys_m, cmat, cp, Vector3(8.0, float(ci * 35), -10.0))
		LowPolyMeshes.add_detail(magic_root, "YardCrysB_%d" % ci, mcrys_m, cmat, cp + Vector3(0.22, -0.06, 0.14), Vector3(-12.0, float(ci * 50), 16.0), Vector3.ONE * 0.68)

	# 5. Soft Outdoor Twilight Fairy-Wisp Fireflies around the porch & front garden
	var wisps: CPUParticles3D = CPUParticles3D.new()
	wisps.name = "CabinFairyWisps"
	wisps.position = Vector3(0.0, 1.8, 11.2)
	wisps.amount = 14 if GameState.is_mobile_platform() else 34
	wisps.lifetime = 5.2
	wisps.preprocess = 2.0
	wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wisps.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	wisps.emission_box_extents = Vector3(11.0, 1.8, 5.2)
	wisps.direction = Vector3(0.0, 1.0, 0.0)
	wisps.spread = 45.0
	wisps.gravity = Vector3(0.0, 0.04, 0.0)
	wisps.initial_velocity_min = 0.12
	wisps.initial_velocity_max = 0.34
	var w_mesh: ArrayMesh = LowPolyMeshes.crystal("hc_v3_wisp_mote", 0.045, 0.11, 4)
	var w_mat: StandardMaterial3D = StandardMaterial3D.new()
	w_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	w_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	w_mat.albedo_color = Color(0.52, 0.94, 1.0, 0.88)
	wisps.mesh = w_mesh
	wisps.material_override = w_mat
	magic_root.add_child(wisps)


func _build_ambient_embers() -> void:
	var embers: CPUParticles3D = CPUParticles3D.new()
	embers.name = "HallEmbers"
	embers.position = Vector3(0.0, 1.15, -2.0)
	embers.amount = 20 if GameState.is_mobile_platform() else 52
	embers.lifetime = 4.8
	embers.preprocess = 1.8
	embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(8.6, 0.8, 6.2)
	embers.direction = Vector3(0.0, 1.0, 0.0)
	embers.spread = 26.0
	embers.gravity = Vector3(0.0, 0.12, 0.0)
	embers.initial_velocity_min = 0.20
	embers.initial_velocity_max = 0.56

	var e_mat: StandardMaterial3D = StandardMaterial3D.new()
	e_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	e_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	e_mat.albedo_color = Color(1.0, 0.84, 0.44, 0.78)
	var mote: ArrayMesh = LowPolyMeshes.crystal("hc_v3_ember_mote", 0.036, 0.09, 4)
	embers.mesh = mote
	embers.material_override = e_mat
	add_child(embers)


func _build_boss_pedestals() -> void:
	var specs: Array = [
		# 4 Final Dungeon Sovereigns along the raised North Trophy Hall Dais
		{"id": "boss_frost_monarch", "pos": Vector3(-4.5, CABIN_FLOOR_Y + 0.42, -17.90), "height": 1.32, "color": Color(0.44, 0.92, 1.0, 1.0)},
		{"id": "boss_cultist_god", "pos": Vector3(-1.5, CABIN_FLOOR_Y + 0.42, -18.05), "height": 1.48, "color": Color(0.84, 0.36, 1.0, 1.0)},
		{"id": "boss_forge_titan", "pos": Vector3(1.5, CABIN_FLOOR_Y + 0.42, -18.05), "height": 1.44, "color": Color(1.0, 0.42, 0.14, 1.0)},
		{"id": "boss_briar_archon", "pos": Vector3(4.5, CABIN_FLOOR_Y + 0.42, -17.90), "height": 1.32, "color": Color(0.34, 0.96, 0.48, 1.0)},
		# 4 Act Bosses flanking the North Trophy Hall sides
		{"id": "boss_spider", "pos": Vector3(-6.8, CABIN_FLOOR_Y, -14.80), "height": 1.18, "color": Color(0.36, 0.98, 0.40, 1.0)},
		{"id": "boss_serpent", "pos": Vector3(6.8, CABIN_FLOOR_Y, -14.80), "height": 1.18, "color": Color(0.24, 0.94, 0.78, 1.0)},
		{"id": "boss_skeleton", "pos": Vector3(-7.0, CABIN_FLOOR_Y, -11.60), "height": 1.05, "color": Color(0.50, 0.88, 1.0, 1.0)},
		{"id": "boss_warden", "pos": Vector3(7.0, CABIN_FLOOR_Y, -11.60), "height": 1.05, "color": Color(1.0, 0.46, 0.20, 1.0)},
	]

	var stone_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.28, 0.26, 0.32, 1.0), 0.72, 0.12, 0.80, 1.25)
	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.90, 0.72, 0.26, 1.0), 1.6, 0.76, 0.30, 0.65)

	for sp in specs:
		var bid: String = str(sp["id"])
		var p_pos: Vector3 = sp["pos"]
		var p_h: float = float(sp["height"])
		var accent: Color = sp["color"]

		var root: Node3D = Node3D.new()
		root.name = "Pedestal_%s" % bid
		root.position = p_pos
		add_child(root)

		LowPolyMeshes.add_detail(
			root, "Plinth",
			LowPolyMeshes.beveled_block("th_plinth_%s" % bid, Vector3(1.22, p_h, 1.22), 0.08, Vector2(0.86, 0.86), Vector2(1.12, 1.12)),
			stone_mat, Vector3(0.0, p_h * 0.5, 0.0)
		)
		LowPolyMeshes.add_detail(
			root, "Cap",
			LowPolyMeshes.beveled_block("th_cap_%s" % bid, Vector3(1.34, 0.14, 1.34), 0.03),
			gold_mat, Vector3(0.0, p_h + 0.07, 0.0)
		)

		var trophy_pivot: Node3D = Node3D.new()
		trophy_pivot.name = "TrophyPivot"
		trophy_pivot.position = Vector3(0.0, p_h + 0.78, 0.0)
		root.add_child(trophy_pivot)

		var lbl: Label3D = Label3D.new()
		lbl.position = Vector3(0.0, p_h + 1.88, 0.0)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 24
		lbl.outline_size = 6
		lbl.modulate = accent.lerp(Color.WHITE, 0.35)
		root.add_child(lbl)

		_pedestals[bid] = {
			"root": root,
			"trophy_pivot": trophy_pivot,
			"label": lbl,
			"accent": accent,
			"pos": p_pos,
			"base_y": p_h + 0.78,
		}


func _build_achievements_wall() -> void:
	_achievements_wall_root = Node3D.new()
	_achievements_wall_root.name = "AchievementsWall"
	_achievements_wall_root.position = Vector3(-9.08, CABIN_FLOOR_Y, -14.0)
	_achievements_wall_root.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	add_child(_achievements_wall_root)

	var obsidian_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.10, 0.095, 0.15, 1.0), 0.75, 0.18, 0.74, 1.05)
	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.92, 0.72, 0.26, 1.0), 1.6, 0.80, 0.28, 0.65)
	var iron_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.20, 0.18, 0.24, 1.0), 1.6, 0.72, 0.42, 0.80)

	LowPolyMeshes.add_detail(
		_achievements_wall_root, "BackingSlab",
		LowPolyMeshes.beveled_block("th_ach_back", Vector3(6.8, 3.4, 0.20), 0.06),
		obsidian_mat, Vector3(0.0, 2.35, 0.0)
	)
	LowPolyMeshes.add_detail(_achievements_wall_root, "TrimTop", LowPolyMeshes.beveled_block("th_ach_th", Vector3(7.04, 0.14, 0.28), 0.03), gold_mat, Vector3(0.0, 4.08, 0.02))
	LowPolyMeshes.add_detail(_achievements_wall_root, "TrimBot", LowPolyMeshes.beveled_block("th_ach_th", Vector3(7.04, 0.14, 0.28), 0.03), gold_mat, Vector3(0.0, 0.62, 0.02))
	LowPolyMeshes.add_detail(_achievements_wall_root, "TrimL", LowPolyMeshes.beveled_block("th_ach_tv", Vector3(0.14, 3.56, 0.28), 0.03), gold_mat, Vector3(-3.44, 2.35, 0.02))
	LowPolyMeshes.add_detail(_achievements_wall_root, "TrimR", LowPolyMeshes.beveled_block("th_ach_tv", Vector3(0.14, 3.56, 0.28), 0.03), gold_mat, Vector3(3.44, 2.35, 0.02))

	var hdr: Label3D = Label3D.new()
	hdr.name = "WallHeader"
	hdr.position = Vector3(0.0, 4.38, 0.18)
	hdr.text = "WALL OF ACHIEVEMENTS"
	hdr.font_size = 34
	hdr.outline_size = 7
	hdr.modulate = Color(1.0, 0.90, 0.56, 1.0)
	_achievements_wall_root.add_child(hdr)

	var flame_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.82, 0.42, 1.0), 0.0, 0.3,
		Color(1.0, 0.64, 0.18, 1.0), 3.0
	)
	for sx in [-3.65, 3.65]:
		LowPolyMeshes.add_detail(
			_achievements_wall_root, "Sconce_%s" % str(sx),
			LowPolyMeshes.beveled_block("th_ach_sconce", Vector3(0.22, 0.44, 0.22), 0.04),
			iron_mat, Vector3(sx, 2.85, 0.26)
		)
		LowPolyMeshes.add_detail(
			_achievements_wall_root, "SconceFlame_%s" % str(sx),
			LowPolyMeshes.crystal("th_ach_flame", 0.12, 0.34, 5),
			flame_mat, Vector3(sx, 3.24, 0.30)
		)

	_achievement_plaques_root = Node3D.new()
	_achievement_plaques_root.name = "PlaquesContainer"
	_achievements_wall_root.add_child(_achievement_plaques_root)


func refresh_trophies(force: bool = false) -> void:
	var sig: String = "%s|%s" % [str(GameState.kill_counts), str(GameState.unlocked_achievements)]
	if not force and sig == _last_trophy_sig and not _last_trophy_sig.is_empty():
		return
	_last_trophy_sig = sig

	for bid in _pedestals.keys():
		var info: Dictionary = _pedestals[bid]
		var pivot: Node3D = info["trophy_pivot"]
		var lbl: Label3D = info["label"]
		var accent: Color = info["accent"]

		_clear_children(pivot)

		var kills: int = GameState.get_kill_count(bid)
		var unlocked: bool = kills > 0
		var def: Dictionary = GameState.get_trophy_def(bid)
		var boss_name: String = str(def.get("name", bid))
		var trophy_name: String = str(def.get("trophy_name", "Trophy"))

		_build_boss_trophy_sculpture(pivot, bid, unlocked, accent)

		if unlocked:
			lbl.text = "%s\n%s (x%d)" % [trophy_name, boss_name, kills]
			lbl.modulate = accent.lerp(Color.WHITE, 0.38)
		else:
			lbl.text = "???\n%s (Unslain)" % boss_name
			lbl.modulate = Color(0.58, 0.60, 0.68, 0.78)

	_rebuild_kill_piles()
	_rebuild_achievement_plaques()
	_rebuild_interactables()


func request_refresh_cabin_visuals() -> void:
	if _refresh_queued:
		return
	_refresh_queued = true
	call_deferred("_flush_cabin_visuals")


func _flush_cabin_visuals() -> void:
	_refresh_queued = false
	refresh_cabin_visuals()


func _compute_cabin_visual_sig() -> String:
	var gold_bucket: int = 0
	for thr in [50, 150, 350, 700, 1200, 2000]:
		if GameState.banked_gold >= thr:
			gold_bucket += 1
	return "%s|%s|%d|%s|%s" % [
		str(GameState.owned_cabin_upgrades),
		str(GameState.placed_cabin_furniture),
		gold_bucket,
		GameState.equipped_cape,
		GameState.equipped_aura,
	]


func refresh_cabin_visuals(force: bool = false) -> void:
	if _is_refreshing or _dynamic_wing_root == null:
		return
	var sig: String = _compute_cabin_visual_sig()
	if not force and sig == _last_cabin_sig and not _last_cabin_sig.is_empty():
		return
	_last_cabin_sig = sig
	_is_refreshing = true

	_animated_flames.clear()
	_animated_potions.clear()
	_furn_colliders.clear()
	_furn_interactables.clear()
	_wardrobe_colliders.clear()
	_wardrobe_interactables.clear()
	_chest_lid_pivot = null
	_lute_pivot = null
	_chandelier_pivot = null
	_hearthstone_pivot = null

	var has_wing: bool = GameState.has_cabin_upgrade("cabin_second_wing")
	var has_hearth: bool = GameState.has_cabin_upgrade("cabin_stone_hearth")
	var has_chandelier: bool = GameState.has_cabin_upgrade("cabin_chandelier")
	var has_timber: bool = GameState.has_cabin_upgrade("cabin_timber_loft")
	var has_lanterns: bool = GameState.has_cabin_upgrade("cabin_porch_lanterns")
	var has_blessing: bool = GameState.has_cabin_upgrade("cabin_rest_bonus")

	_rebuild_armory_wing(has_wing)
	_rebuild_treasure_vault()

	_clear_children(_dynamic_upgrades_root)
	var up_res: Dictionary = CabinFurnitureBuilder.build_cabin_upgrade_visuals(
		_dynamic_upgrades_root, has_hearth, has_chandelier, has_timber, has_lanterns, has_blessing
	)
	var up_anim: Dictionary = up_res.get("animated", {})
	_chandelier_pivot = up_anim.get("chandelier", null)
	_hearthstone_pivot = up_anim.get("hearthstone", null)

	if _central_ceiling_light:
		_central_ceiling_light.light_energy = 4.0 if has_chandelier else 2.9

	_clear_children(_dynamic_furniture_root)
	for entry in GameState.CABIN_FURNITURE:
		var fid: String = str(entry["id"])
		if not GameState.is_cabin_furniture_placed(fid):
			continue
		var res: Dictionary = CabinFurnitureBuilder.build_furniture_item(
			_dynamic_furniture_root, fid, has_wing, GameState.banked_gold
		)
		for col in res.get("colliders", []):
			_furn_colliders.append(col)
		for inter in res.get("interactables", []):
			_furn_interactables.append(inter)
		var anim: Dictionary = res.get("animated", {})
		for fl in anim.get("flames", []):
			_animated_flames.append(fl)
		for pt in anim.get("potions", []):
			_animated_potions.append(pt)
		if anim.has("chest_lid"):
			_chest_lid_pivot = anim["chest_lid"]
		if anim.has("lute"):
			_lute_pivot = anim["lute"]

	_clear_children(_dynamic_wardrobe_root)
	var wd: Dictionary = CabinFurnitureBuilder.build_wardrobe_stand(_dynamic_wardrobe_root, Vector3(-4.2, CABIN_FLOOR_Y, 5.45))
	_wardrobe_colliders = wd.get("colliders", [])
	_wardrobe_interactables = wd.get("interactables", [])

	_rebuild_colliders()
	_rebuild_interactables()
	if GameState.is_mobile_platform():
		_update_mobile_light_budget()
	_is_refreshing = false


func _rebuild_treasure_vault() -> void:
	if _dynamic_vault_root == null:
		return
	_clear_children(_dynamic_vault_root)
	var tier: int = GameState.get_treasure_vault_tier()
	var v_res: Dictionary = CabinFurnitureBuilder.build_treasure_vault_room(
		_dynamic_vault_root, tier, GameState.banked_gold
	)
	_vault_colliders = v_res.get("colliders", [])
	_vault_interactables = v_res.get("interactables", [])
	_vault_west_x = float(v_res.get("vault_west_x", -16.5))
	if _vault_light:
		var cx: float = -10.5 + (_vault_west_x + 10.5) * 0.5
		_vault_light.position = Vector3(cx, 3.6, -2.8)
		var raw_range: float = 14.0 + float(tier) * 3.8
		_vault_light.omni_range = minf(raw_range, 16.5) if GameState.is_mobile_platform() else raw_range
		_vault_light.light_energy = 2.6 + float(tier - 1) * 0.45


func _rebuild_armory_wing(unlocked: bool) -> void:
	_clear_children(_dynamic_wing_root)
	_armory_forge_colliders.clear()
	_armory_forge_interactables.clear()

	var log_wall_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.25, 0.24, 0.26, 1.0), 0.56, 0.04, 0.90, 1.35)
	var forge_floor_mat: StandardMaterial3D = CabinTextures.make_textured_mat("mossy_stone", Color(0.24, 0.23, 0.26, 1.0), 0.48, 0.08, 0.88, 1.40)
	var forge_wall_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.28, 0.26, 0.29, 1.0), 0.46, 0.06, 0.90, 1.45)
	var roof_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.22, 0.23, 0.27, 1.0), 0.52, 0.06, 0.78, 1.25)
	var stone_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.30, 0.28, 0.32, 1.0), 0.46, 0.08, 0.88, 1.35)
	var trim_timber_mat: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.20, 0.13, 0.09, 1.0), 0.55, 0.04, 0.88, 1.2)
	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.92, 0.74, 0.28, 1.0), 1.5, 0.78, 0.28, 0.65)
	var iron_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.20, 0.20, 0.25, 1.0), 1.6, 0.76, 0.40, 0.85)
	var glass_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.76, 0.90, 1.0, 0.14), 0.10, 0.08, Color(0.50, 0.72, 0.90, 1.0), 0.05, true
	)
	glass_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	if not unlocked:
		LowPolyMeshes.add_detail(
			_dynamic_wing_root, "ArmoryWallPlug",
			LowPolyMeshes.beveled_block("hc_v2_wing_plug", Vector3(0.44, 3.00, 2.78), 0.02),
			log_wall_mat, Vector3(CABIN_HALF_W, CABIN_FLOOR_Y + 1.50, -3.8)
		)
		LowPolyMeshes.add_detail(
			_dynamic_wing_root, "BlueprintBoard",
			LowPolyMeshes.beveled_block("hc_wing_bp", Vector3(0.10, 0.92, 1.38), 0.02),
			CabinTextures.make_textured_mat("parchment", Color(0.22, 0.44, 0.74, 1.0), 1.6, 0.04, 0.80, 0.70),
			Vector3(10.20, CABIN_FLOOR_Y + 1.65, -3.8)
		)
		var lbl: Label3D = Label3D.new()
		lbl.position = Vector3(10.10, CABIN_FLOOR_Y + 1.65, -3.8)
		lbl.rotation_degrees = Vector3(0.0, -90.0, 0.0)
		lbl.font_size = 20
		lbl.outline_size = 5
		lbl.text = "WEAPONS FORGE\nBuy Outside (220g)"
		lbl.modulate = Color(1.0, 0.76, 0.40, 1.0)
		_dynamic_wing_root.add_child(lbl)
		if _armory_light:
			_armory_light.visible = false
			_armory_light.light_energy = 0.0
		return

	# Authentic Blacksmith's Weapons Forge Wing (x: 10.5..18.0, z: -7.5..-0.1, h = 4.3)
	var wing_h: float = 4.3
	LowPolyMeshes.add_detail(
		_dynamic_wing_root, "WingFoundation",
		LowPolyMeshes.beveled_block("hc_v2_wing_found", Vector3(7.9, 0.30, 7.8), 0.03),
		stone_mat, Vector3(14.25, 0.15, -3.8)
	)
	LowPolyMeshes.add_detail(
		_dynamic_wing_root, "WingFloor",
		LowPolyMeshes.beveled_block("hc_v2_wing_floor", Vector3(7.5, 0.06, 7.4), 0.01),
		forge_floor_mat, Vector3(14.25, CABIN_FLOOR_Y - 0.02, -3.8)
	)
	LowPolyMeshes.add_detail(
		_dynamic_wing_root, "WingWallN_Low",
		LowPolyMeshes.beveled_block("hc_v3_fw_ns_low", Vector3(7.7, 2.2, 0.44), 0.02),
		forge_wall_mat, Vector3(14.25, CABIN_FLOOR_Y + 1.1, -7.5)
	)
	LowPolyMeshes.add_detail(
		_dynamic_wing_root, "WingWallN_Up",
		LowPolyMeshes.beveled_block("hc_v3_fw_ns_up", Vector3(7.7, 2.1, 0.44), 0.02),
		trim_timber_mat, Vector3(14.25, CABIN_FLOOR_Y + 3.25, -7.5)
	)
	LowPolyMeshes.add_detail(
		_dynamic_wing_root, "WingWallS_Low",
		LowPolyMeshes.beveled_block("hc_v3_fw_ns_low", Vector3(7.7, 2.2, 0.44), 0.02),
		forge_wall_mat, Vector3(14.25, CABIN_FLOOR_Y + 1.1, -0.1)
	)
	LowPolyMeshes.add_detail(
		_dynamic_wing_root, "WingWallS_Up",
		LowPolyMeshes.beveled_block("hc_v3_fw_ns_up", Vector3(7.7, 2.1, 0.44), 0.02),
		trim_timber_mat, Vector3(14.25, CABIN_FLOOR_Y + 3.25, -0.1)
	)
	# East wall (x = 18.0) with TWO iron-barred forge windows (NO curtains!) flanking the Weapon Rack
	LowPolyMeshes.add_detail(
		_dynamic_wing_root, "WingWallE_Low",
		LowPolyMeshes.beveled_block("hc_v2_wing_wel", Vector3(0.44, 1.30, 7.6), 0.02),
		forge_wall_mat, Vector3(18.0, CABIN_FLOOR_Y + 0.65, -3.8)
	)
	LowPolyMeshes.add_detail(
		_dynamic_wing_root, "WingWallE_Up",
		LowPolyMeshes.beveled_block("hc_v2_wing_weu", Vector3(0.44, 1.65, 7.6), 0.02),
		trim_timber_mat, Vector3(18.0, CABIN_FLOOR_Y + 3.475, -3.8)
	)
	LowPolyMeshes.add_detail(
		_dynamic_wing_root, "WingWallE_Center",
		LowPolyMeshes.beveled_block("hc_v2_wing_wec", Vector3(0.44, 1.35, 2.2), 0.02),
		forge_wall_mat, Vector3(18.0, CABIN_FLOOR_Y + 1.975, -3.8)
	)
	for oz in [-7.1, -0.5]:
		LowPolyMeshes.add_detail(
			_dynamic_wing_root, "WingWallE_Outer_%s" % str(oz),
			LowPolyMeshes.beveled_block("hc_v2_wing_weo", Vector3(0.44, 1.35, 0.8), 0.02),
			forge_wall_mat, Vector3(18.0, CABIN_FLOOR_Y + 1.975, oz)
		)
	var bar_m: ArrayMesh = LowPolyMeshes.beveled_block("hc_v3_fbar", Vector3(0.06, 1.36, 0.06), 0.01)
	for wz in [-5.8, -1.8]:
		var wtag: String = "N" if wz < -3.8 else "S"
		LowPolyMeshes.add_detail(
			_dynamic_wing_root, "WingWinGlass_%s" % wtag,
			LowPolyMeshes.beveled_block("hc_v2_wing_glass", Vector3(0.08, 1.35, 1.80), 0.01),
			glass_mat, Vector3(18.0, CABIN_FLOOR_Y + 1.975, wz)
		)
		LowPolyMeshes.add_detail(
			_dynamic_wing_root, "WingWinSill_%s" % wtag,
			LowPolyMeshes.beveled_block("hc_v2_wing_sill", Vector3(0.60, 0.12, 2.02), 0.02),
			stone_mat, Vector3(18.0, CABIN_FLOOR_Y + 1.29, wz)
		)
		for bi in range(4):
			LowPolyMeshes.add_detail(
				_dynamic_wing_root, "ForgeBar_%s_%d" % [wtag, bi], bar_m, iron_mat,
				Vector3(17.92, CABIN_FLOOR_Y + 1.975, wz - 0.60 + float(bi) * 0.40)
			)

	LowPolyMeshes.add_detail(
		_dynamic_wing_root, "WingRoof",
		LowPolyMeshes.beveled_block("hc_v2_wing_roof", Vector3(8.2, 0.28, 8.2), 0.03),
		roof_mat, Vector3(14.25, CABIN_FLOOR_Y + 4.44, -3.8), Vector3(0.0, 0.0, -7.0)
	)

	# Forged wall shield crest behind weapon rack & glowing coal bucket
	LowPolyMeshes.add_detail(
		_dynamic_wing_root, "ArmoryWallShield",
		LowPolyMeshes.shield("hc_v2_aw_shield", 0.92, 1.12, 0.14),
		iron_mat, Vector3(17.70, CABIN_FLOOR_Y + 2.72, -3.8), Vector3(0.0, -90.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		_dynamic_wing_root, "CoalBucket",
		LowPolyMeshes.lathe("hc_v2_cbuck", [Vector3(0.20, 0.0, 0.80), Vector3(0.26, 0.36, 1.04)], 7),
		iron_mat, Vector3(16.95, CABIN_FLOOR_Y, -6.65)
	)
	LowPolyMeshes.add_detail(
		_dynamic_wing_root, "CoalGlow",
		LowPolyMeshes.crystal("hc_v2_cglow", 0.16, 0.22, 5),
		LowPolyMeshes.make_mat(Color(1.0, 0.42, 0.12, 1.0), 0.0, 0.4, Color(1.0, 0.38, 0.08, 1.0), 2.4),
		Vector3(16.95, CABIN_FLOOR_Y + 0.34, -6.65)
	)

	var arch_lbl: Label3D = Label3D.new()
	arch_lbl.position = Vector3(CABIN_HALF_W - 0.36, CABIN_FLOOR_Y + 3.74, -3.8)
	arch_lbl.rotation_degrees = Vector3(0.0, -90.0, 0.0)
	arch_lbl.font_size = 24
	arch_lbl.outline_size = 5
	arch_lbl.text = "WEAPONS FORGE"
	arch_lbl.modulate = Color(1.0, 0.72, 0.34, 1.0)
	_dynamic_wing_root.add_child(arch_lbl)

	LowPolyMeshes.add_detail(
		_dynamic_wing_root, "WingArchTrim",
		LowPolyMeshes.arch_ring("hc_v3_wing_atrim", 2.66, 0.52, 0.08, 0.66, 10, true),
		gold_mat, Vector3(CABIN_HALF_W, CABIN_FLOOR_Y + 2.52, -3.8), Vector3(0.0, 90.0, 0.0)
	)

	var furn_res: Dictionary = CabinFurnitureBuilder.build_forge_furnace_and_benches(_dynamic_wing_root)
	var forge_res: Dictionary = CabinFurnitureBuilder.build_armory_forge(_dynamic_wing_root, Vector3(13.8, CABIN_FLOOR_Y, -3.8))
	_armory_forge_colliders = []
	for fc in furn_res.get("colliders", []):
		_armory_forge_colliders.append(fc)
	for ac in forge_res.get("colliders", []):
		_armory_forge_colliders.append(ac)
	_armory_forge_interactables = forge_res.get("interactables", [])
	if _armory_light:
		_armory_light.visible = true
		_armory_light.light_energy = 3.2


func _rebuild_colliders() -> void:
	_all_colliders.clear()
	for r in _static_colliders:
		_all_colliders.append(r)

	# Hinged doors block their doorways when closed
	if not _front_door_open:
		_all_colliders.append(Rect2(-1.3, 6.28, 2.6, 0.48))
	if not _west_door_open:
		_all_colliders.append(Rect2(-10.82, 0.6, 0.60, 2.0))
	if not _east_garden_door_open:
		_all_colliders.append(Rect2(9.22, -13.0, 0.56, 2.0))

	# East Armory Wing colliders
	if GameState.has_cabin_upgrade("cabin_second_wing"):
		_all_colliders.append(Rect2(10.5, -7.75, 7.7, 0.48))  # Wing North wall
		_all_colliders.append(Rect2(10.5, -0.32, 7.7, 0.48))  # Wing South wall
		_all_colliders.append(Rect2(17.78, -7.7, 0.55, 7.8))  # Wing East wall
	else:
		_all_colliders.append(Rect2(10.22, -5.25, 0.58, 2.9)) # Sealed doorway plug

	# Pedestals
	for bid in _pedestals.keys():
		var p: Vector3 = _pedestals[bid]["pos"]
		_all_colliders.append(Rect2(p.x - 0.72, p.z - 0.72, 1.44, 1.44))

	for arr in [_furn_colliders, _wardrobe_colliders, _quest_colliders, _stash_colliders, _vault_colliders, _armory_forge_colliders, _shop_colliders, _waygate_colliders, _barrier_colliders, _camp_colliders]:
		for r in arr:
			_all_colliders.append(r)


func _rebuild_interactables() -> void:
	_all_interactables.clear()

	_all_interactables.append({
		"id": "front_door",
		"pos": Vector3(0.0, CABIN_FLOOR_Y + 1.35, CABIN_SOUTH_Z),
		"radius": 2.9,
		"kind": "front_door",
		"title": "Cabin Front Door",
		"prompt": "Close Cabin Door" if _front_door_open else "Open Cabin Door",
	})

	_all_interactables.append({
		"id": "west_door",
		"pos": Vector3(-CABIN_HALF_W, CABIN_FLOOR_Y + 1.35, 1.6),
		"radius": 2.9,
		"kind": "west_door",
		"title": "West Camp Side Door",
		"prompt": "Close West Door" if _west_door_open else "Open West Door",
	})

	_all_interactables.append({
		"id": "east_garden_door",
		"pos": Vector3(9.5, CABIN_FLOOR_Y + 1.35, -12.0),
		"radius": 2.9,
		"kind": "east_garden_door",
		"title": "Trophy Hall East Door",
		"prompt": "Close East Door" if _east_garden_door_open else "Open East Door",
	})

	_all_interactables.append({
		"id": "fireplace",
		"pos": Vector3(9.25, CABIN_FLOOR_Y + 1.15, 2.2),
		"radius": 3.1,
		"kind": "fireplace",
		"title": "Cabin Hearth",
		"prompt": "Stoke the Fire",
	})

	_all_interactables.append({
		"id": "achievements_wall",
		"pos": Vector3(-8.5, CABIN_FLOOR_Y + 1.85, -14.0),
		"radius": 4.2,
		"kind": "achievements_wall",
		"title": "Wall of Achievements",
		"prompt": "Inspect Achievements",
	})

	if not GameState.has_cabin_upgrade("cabin_second_wing"):
		_all_interactables.append({
			"id": "wing_blueprint",
			"pos": Vector3(9.9, CABIN_FLOOR_Y + 1.6, -3.8),
			"radius": 3.0,
			"kind": "wing_blueprint",
			"title": "Weapons Forge Blueprint",
			"prompt": "Inspect Forge Plan",
		})

	for bid in _pedestals.keys():
		var info: Dictionary = _pedestals[bid]
		var p: Vector3 = info["pos"]
		var by: float = float(info["base_y"])
		var def: Dictionary = GameState.get_trophy_def(bid)
		_all_interactables.append({
			"id": "trophy_%s" % bid,
			"trophy_id": bid,
			"pos": Vector3(p.x, p.y + by, p.z),
			"radius": 3.1,
			"kind": "boss_trophy",
			"title": str(def.get("trophy_name", "Trophy")),
			"prompt": "Inspect %s" % str(def.get("name", "Boss Trophy")),
		})

	var pile_defs: Array = [
		{"id": "rusher", "pos": Vector3(-4.0, CABIN_FLOOR_Y + 0.4, -12.2)},
		{"id": "spider", "pos": Vector3(-2.0, CABIN_FLOOR_Y + 0.4, -12.2)},
		{"id": "cultist", "pos": Vector3(2.0, CABIN_FLOOR_Y + 0.4, -12.2)},
		{"id": "brute", "pos": Vector3(4.0, CABIN_FLOOR_Y + 0.4, -12.2)},
		{"id": "spawner", "pos": Vector3(0.0, CABIN_FLOOR_Y + 0.4, -14.6)},
	]
	for pd in pile_defs:
		var kid: String = str(pd["id"])
		if GameState.get_kill_count(kid) > 0:
			var def: Dictionary = GameState.get_trophy_def(kid)
			_all_interactables.append({
				"id": "pile_%s" % kid,
				"kill_id": kid,
				"pos": pd["pos"],
				"radius": 2.4,
				"kind": "kill_pile",
				"title": str(def.get("trophy_name", "Trophy Pile")),
				"prompt": "Inspect %s" % str(def.get("name", "Slain Foes")),
			})

	for arr in [_furn_interactables, _wardrobe_interactables, _quest_interactables, _stash_interactables, _vault_interactables, _armory_forge_interactables, _shop_info.get("interactables", []), _waygate_info.get("interactables", []), _camp_interactables]:
		for item in arr:
			_all_interactables.append(item)


func _rebuild_achievement_plaques() -> void:
	if _achievement_plaques_root == null:
		return
	_clear_children(_achievement_plaques_root)
	_achievement_gem_pivots.clear()

	var obsidian_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.12, 0.11, 0.18, 1.0), 1.4, 0.18, 0.74, 0.90)
	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.94, 0.76, 0.28, 1.0), 1.6, 0.80, 0.26, 0.65)
	var locked_iron_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.28, 0.29, 0.36, 1.0), 1.6, 0.45, 0.62, 0.75)
	var locked_stone_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.24, 0.25, 0.31, 1.0), 1.5, 0.12, 0.88, 1.0)

	var plaque_mesh: ArrayMesh = LowPolyMeshes.beveled_block("th_ach_plaque", Vector3(1.32, 1.16, 0.12), 0.04)
	var border_mesh: ArrayMesh = LowPolyMeshes.beveled_block("th_ach_pframe", Vector3(1.40, 1.24, 0.06), 0.03)
	var gem_mesh: ArrayMesh = LowPolyMeshes.crystal("th_ach_gem", 0.16, 0.34, 6)

	for i in range(GameState.ACHIEVEMENT_CATALOG.size()):
		var entry: Dictionary = GameState.ACHIEVEMENT_CATALOG[i]
		var aid: String = str(entry["id"])
		var title: String = str(entry["title"])
		var desc: String = str(entry["description"])
		var accent: Color = entry["color"]
		var unlocked: bool = GameState.is_achievement_unlocked(aid)

		var col: int = i % 4
		var row: int = int(i / 4)
		var p_pos: Vector3 = Vector3(-2.3 + float(col) * 1.53, 3.05 - float(row) * 1.40, 0.15)

		var p_root: Node3D = Node3D.new()
		p_root.name = "Plaque_%s" % aid
		p_root.position = p_pos
		_achievement_plaques_root.add_child(p_root)

		LowPolyMeshes.add_detail(p_root, "Frame", border_mesh, gold_mat if unlocked else locked_iron_mat, Vector3(0.0, 0.0, -0.02))
		LowPolyMeshes.add_detail(p_root, "Shield", plaque_mesh, obsidian_mat, Vector3.ZERO)

		var gem_pivot: Node3D = Node3D.new()
		gem_pivot.position = Vector3(0.0, 0.20, 0.16)
		p_root.add_child(gem_pivot)
		var gem_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
			accent.lightened(0.18), 0.20, 0.20, accent, 2.8
		) if unlocked else locked_stone_mat
		LowPolyMeshes.add_detail(gem_pivot, "Medallion", gem_mesh, gem_mat, Vector3.ZERO)
		if unlocked:
			_achievement_gem_pivots.append(gem_pivot)

		var lbl: Label3D = Label3D.new()
		lbl.position = Vector3(0.0, -0.20, 0.10)
		lbl.font_size = 20
		lbl.outline_size = 5
		lbl.width = 152.0
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if unlocked:
			lbl.text = "%s\n★ UNLOCKED" % title
			lbl.modulate = accent.lerp(Color.WHITE, 0.35)
		else:
			lbl.text = "%s\nLOCKED" % title
			lbl.modulate = Color(0.60, 0.62, 0.72, 0.85)
		p_root.add_child(lbl)

		var req_lbl: Label3D = Label3D.new()
		req_lbl.position = Vector3(0.0, -0.44, 0.10)
		req_lbl.font_size = 12
		req_lbl.outline_size = 4
		req_lbl.width = 160.0
		req_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		req_lbl.text = desc
		req_lbl.modulate = Color(0.84, 0.86, 0.94, 0.90) if unlocked else Color(0.50, 0.52, 0.60, 0.75)
		p_root.add_child(req_lbl)


func focus_achievements_wall() -> void:
	_focused_boss_id = "__achievements__"
	_target_cam_pos = Vector3(-2.0, CABIN_FLOOR_Y + 2.55, -14.0)
	_target_cam_look = Vector3(-9.08, CABIN_FLOOR_Y + 2.35, -14.0)


func focus_trophy(trophy_id: String = "") -> void:
	_focused_boss_id = trophy_id
	if trophy_id.is_empty() or not _pedestals.has(trophy_id):
		_target_cam_pos = _default_cam_pos
		_target_cam_look = _default_cam_look
		return
	var info: Dictionary = _pedestals[trophy_id]
	var p: Vector3 = info["pos"]
	var by: float = float(info["base_y"])
	_target_cam_look = Vector3(p.x + 0.35, p.y + by + 0.10, p.z)
	_target_cam_pos = Vector3(
		clampf(p.x + 0.95, -8.2, 8.2),
		clampf(p.y + by + 0.95, 1.8, 4.9),
		clampf(p.z + 4.2, -18.2, -9.2)
	)


func _build_boss_trophy_sculpture(parent: Node3D, boss_id: String, unlocked: bool, accent: Color) -> void:
	var stone_locked: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.22, 0.23, 0.28, 1.0), 1.4, 0.12, 0.88, 1.1)
	var glow_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		accent.lightened(0.15), 0.10, 0.22, accent, 3.2
	) if unlocked else LowPolyMeshes.make_mat(Color(0.28, 0.30, 0.36, 1.0), 0.1, 0.8)
	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.94, 0.74, 0.26, 1.0), 1.6, 0.78, 0.26, 0.65) if unlocked else stone_locked

	match boss_id:
		"boss_spider":
			var chitin: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.12, 0.20, 0.14, 1.0), 0.28, 0.38) if unlocked else stone_locked
			LowPolyMeshes.add_detail(parent, "Head", LowPolyMeshes.beveled_block("tr_sp_head", Vector3(0.76, 0.52, 0.84), 0.12), chitin, Vector3.ZERO)
			for i in range(6):
				var ex: float = (-0.24 + float(i % 3) * 0.24) * (1.0 if i < 3 else 0.7)
				var ey: float = 0.10 if i < 3 else -0.04
				LowPolyMeshes.add_detail(parent, "Eye_%d" % i, LowPolyMeshes.crystal("tr_sp_eye", 0.06, 0.12, 4), glow_mat, Vector3(ex, ey, 0.42))
			LowPolyMeshes.add_detail(parent, "FangL", LowPolyMeshes.curved_horn("tr_sp_fl", 0.56, 0.08, 0.015, Vector3(0.14, -0.1, 0.08), 4, 5), glow_mat, Vector3(-0.24, -0.16, 0.38), Vector3(110.0, 0.0, 0.0))
			LowPolyMeshes.add_detail(parent, "FangR", LowPolyMeshes.curved_horn("tr_sp_fr", 0.56, 0.08, 0.015, Vector3(-0.14, -0.1, 0.08), 4, 5), glow_mat, Vector3(0.24, -0.16, 0.38), Vector3(110.0, 0.0, 0.0))
			LowPolyMeshes.add_detail(parent, "CrownL", LowPolyMeshes.curved_horn("tr_sp_cl", 0.52, 0.07, 0.018, Vector3(-0.18, 0.16, -0.10), 4, 5), gold_mat, Vector3(-0.22, 0.24, 0.05), Vector3(18.0, 0.0, 20.0))
			LowPolyMeshes.add_detail(parent, "CrownR", LowPolyMeshes.curved_horn("tr_sp_cr", 0.52, 0.07, 0.018, Vector3(0.18, 0.16, -0.10), 4, 5), gold_mat, Vector3(0.22, 0.24, 0.05), Vector3(18.0, 0.0, -20.0))

		"boss_serpent":
			var jade: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.08, 0.36, 0.30, 1.0), 0.30, 0.36) if unlocked else stone_locked
			LowPolyMeshes.add_detail(parent, "Hood", LowPolyMeshes.shield("tr_serp_hood", 1.18, 0.96, 0.16), jade, Vector3(0.0, -0.08, -0.12))
			LowPolyMeshes.add_detail(parent, "Head", LowPolyMeshes.beveled_block("tr_serp_head", Vector3(0.56, 0.38, 0.88), 0.10), jade, Vector3(0.0, 0.08, 0.20))
			LowPolyMeshes.add_detail(parent, "Crest", LowPolyMeshes.crystal("tr_serp_gem", 0.12, 0.34, 5), glow_mat, Vector3(0.0, 0.34, 0.16), Vector3(20.0, 0.0, 0.0))
			LowPolyMeshes.add_detail(parent, "EyeL", LowPolyMeshes.crystal("tr_serp_eye", 0.07, 0.16, 4), gold_mat, Vector3(-0.22, 0.14, 0.58))
			LowPolyMeshes.add_detail(parent, "EyeR", LowPolyMeshes.crystal("tr_serp_eye", 0.07, 0.16, 4), gold_mat, Vector3(0.22, 0.14, 0.58))
			LowPolyMeshes.add_detail(parent, "HornL", LowPolyMeshes.curved_horn("tr_serp_hl", 0.62, 0.08, 0.018, Vector3(-0.18, 0.14, -0.22), 4, 5), gold_mat, Vector3(-0.24, 0.24, 0.06))
			LowPolyMeshes.add_detail(parent, "HornR", LowPolyMeshes.curved_horn("tr_serp_hr", 0.62, 0.08, 0.018, Vector3(0.18, 0.14, -0.22), 4, 5), gold_mat, Vector3(0.24, 0.24, 0.06))

		"boss_skeleton":
			var bone: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.88, 0.84, 0.74, 1.0), 0.08, 0.68) if unlocked else stone_locked
			LowPolyMeshes.add_detail(parent, "Skull", LowPolyMeshes.beveled_block("tr_sk_skull", Vector3(0.68, 0.72, 0.72), 0.14, Vector2(0.9, 0.92), Vector2(0.75, 0.78)), bone, Vector3(0.0, 0.10, 0.0))
			LowPolyMeshes.add_detail(parent, "Jaw", LowPolyMeshes.beveled_block("tr_sk_jaw", Vector3(0.44, 0.24, 0.48), 0.05), bone, Vector3(0.0, -0.26, 0.10))
			LowPolyMeshes.add_detail(parent, "EyeL", LowPolyMeshes.crystal("tr_sk_eye", 0.09, 0.18, 4), glow_mat, Vector3(-0.16, 0.12, 0.36))
			LowPolyMeshes.add_detail(parent, "EyeR", LowPolyMeshes.crystal("tr_sk_eye", 0.09, 0.18, 4), glow_mat, Vector3(0.16, 0.12, 0.36))
			LowPolyMeshes.add_detail(parent, "HornL", LowPolyMeshes.curved_horn("tr_sk_hl", 0.68, 0.10, 0.02, Vector3(-0.26, 0.20, 0.0), 4, 5), bone, Vector3(-0.30, 0.34, 0.0), Vector3(0.0, 0.0, 26.0))
			LowPolyMeshes.add_detail(parent, "HornR", LowPolyMeshes.curved_horn("tr_sk_hr", 0.68, 0.10, 0.02, Vector3(0.26, 0.20, 0.0), 4, 5), bone, Vector3(0.30, 0.34, 0.0), Vector3(0.0, 0.0, -26.0))

		"boss_warden":
			var dark_iron: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.22, 0.18, 0.24, 1.0), 1.6, 0.68, 0.34, 0.8) if unlocked else stone_locked
			LowPolyMeshes.add_detail(parent, "Helm", LowPolyMeshes.beveled_block("tr_wd_helm", Vector3(0.68, 0.76, 0.70), 0.12), dark_iron, Vector3(0.0, 0.06, 0.0))
			LowPolyMeshes.add_detail(parent, "Visor", LowPolyMeshes.beveled_block("tr_wd_visor", Vector3(0.54, 0.14, 0.12), 0.02), glow_mat, Vector3(0.0, 0.08, 0.34))
			LowPolyMeshes.add_detail(parent, "Crest", LowPolyMeshes.beveled_block("tr_wd_crest", Vector3(0.14, 0.36, 0.66), 0.03), gold_mat, Vector3(0.0, 0.52, 0.0))
			LowPolyMeshes.add_detail(parent, "HornL", LowPolyMeshes.curved_horn("tr_wd_hl", 0.64, 0.09, 0.02, Vector3(-0.22, 0.24, 0.10), 4, 5), gold_mat, Vector3(-0.32, 0.28, 0.0))
			LowPolyMeshes.add_detail(parent, "HornR", LowPolyMeshes.curved_horn("tr_wd_hr", 0.64, 0.09, 0.02, Vector3(0.22, 0.24, 0.10), 4, 5), gold_mat, Vector3(0.32, 0.28, 0.0))

		"boss_cultist_god":
			var void_obs: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.16, 0.07, 0.22, 1.0), 0.32, 0.42) if unlocked else stone_locked
			LowPolyMeshes.add_detail(parent, "Mask", LowPolyMeshes.shield("tr_cg_mask", 0.66, 0.84, 0.16), gold_mat, Vector3(0.0, 0.06, 0.08))
			LowPolyMeshes.add_detail(parent, "CoreHead", LowPolyMeshes.beveled_block("tr_cg_head", Vector3(0.58, 0.72, 0.56), 0.12), void_obs, Vector3(0.0, 0.08, -0.08))
			LowPolyMeshes.add_detail(parent, "Eye1", LowPolyMeshes.crystal("tr_cg_eye", 0.07, 0.16, 4), glow_mat, Vector3(-0.14, 0.10, 0.20))
			LowPolyMeshes.add_detail(parent, "Eye2", LowPolyMeshes.crystal("tr_cg_eye", 0.07, 0.16, 4), glow_mat, Vector3(0.14, 0.10, 0.20))
			LowPolyMeshes.add_detail(parent, "Eye3", LowPolyMeshes.crystal("tr_cg_eye3", 0.09, 0.22, 5), glow_mat, Vector3(0.0, 0.28, 0.20))
			var seg_m: ArrayMesh = LowPolyMeshes.beveled_block("tr_cg_hseg", Vector3(0.36, 0.09, 0.09), 0.02)
			for i in range(8):
				var a: float = (TAU / 8.0) * float(i)
				LowPolyMeshes.add_detail(parent, "Halo_%d" % i, seg_m, gold_mat, Vector3(cos(a) * 0.82, sin(a) * 0.82 + 0.12, -0.22), Vector3(0.0, 0.0, rad_to_deg(a) + 90.0))
				LowPolyMeshes.add_detail(parent, "HGem_%d" % i, LowPolyMeshes.crystal("tr_cg_hgem", 0.07, 0.22, 4), glow_mat, Vector3(cos(a) * 1.02, sin(a) * 1.02 + 0.12, -0.22), Vector3(0.0, 0.0, rad_to_deg(a) - 90.0))

		"boss_frost_monarch":
			var ice_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.62, 0.90, 1.0, 1.0), 0.24, 0.18) if unlocked else stone_locked
			LowPolyMeshes.add_detail(parent, "CrownCore", LowPolyMeshes.crystal("tr_fm_core", 0.30, 0.72, 6), glow_mat, Vector3(0.0, 0.10, 0.0))
			for sx in [-1.0, 1.0]:
				LowPolyMeshes.add_detail(parent, "Horn_%s" % str(sx), LowPolyMeshes.curved_horn("tr_fm_horn", 0.64, 0.08, 0.018, Vector3(sx * 0.22, 0.22, 0.04), 4, 5), ice_mat, Vector3(sx * 0.26, 0.12, 0.0))
			LowPolyMeshes.add_detail(parent, "Ring", LowPolyMeshes.lathe("tr_fm_ring", [Vector3(0.46, -0.05, 0.92), Vector3(0.46, 0.05, 1.08)], 8), gold_mat, Vector3(0.0, -0.22, 0.0))

		"boss_forge_titan":
			var basalt: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.18, 0.16, 0.18, 1.0), 1.4, 0.50, 0.52, 1.0) if unlocked else stone_locked
			LowPolyMeshes.add_detail(parent, "Helm", LowPolyMeshes.beveled_block("tr_ft_helm", Vector3(0.72, 0.72, 0.68), 0.10), basalt, Vector3(0.0, 0.08, 0.0))
			LowPolyMeshes.add_detail(parent, "Visor", LowPolyMeshes.beveled_block("tr_ft_visor", Vector3(0.54, 0.16, 0.12), 0.02), glow_mat, Vector3(0.0, 0.10, 0.34))
			for sx in [-1.0, 1.0]:
				LowPolyMeshes.add_detail(parent, "Horn_%s" % str(sx), LowPolyMeshes.curved_horn("tr_ft_horn", 0.66, 0.10, 0.02, Vector3(sx * 0.22, 0.24, 0.08), 4, 5), glow_mat, Vector3(sx * 0.32, 0.26, 0.0))

		"boss_briar_archon":
			var bark: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.30, 0.22, 0.13, 1.0), 1.4, 0.06, 0.86, 1.2) if unlocked else stone_locked
			LowPolyMeshes.add_detail(parent, "Mask", LowPolyMeshes.shield("tr_ba_mask", 0.68, 0.82, 0.16), bark, Vector3(0.0, 0.06, 0.06))
			LowPolyMeshes.add_detail(parent, "Bloom", LowPolyMeshes.crystal("tr_ba_bloom", 0.16, 0.36, 6), glow_mat, Vector3(0.0, 0.32, 0.14))
			for sx in [-1.0, 1.0]:
				LowPolyMeshes.add_detail(parent, "Antler_%s" % str(sx), LowPolyMeshes.curved_horn("tr_ba_ant", 0.82, 0.08, 0.02, Vector3(sx * 0.36, 0.26, -0.06), 4, 5), bark, Vector3(sx * 0.24, 0.22, 0.0))
				LowPolyMeshes.add_detail(parent, "Spore_%s" % str(sx), LowPolyMeshes.crystal("tr_ba_sp", 0.10, 0.22, 5), glow_mat, Vector3(sx * 0.56, 0.78, -0.04))


func _rebuild_kill_piles() -> void:
	if _kill_piles_root == null:
		return
	_clear_children(_kill_piles_root)

	var bone_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.84, 0.80, 0.70, 1.0), 0.08, 0.74)
	var fang_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.38, 0.96, 0.34, 1.0), 0.12, 0.30, Color(0.24, 0.88, 0.24, 1.0), 1.6)
	var mask_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.76, 0.22, 0.44, 1.0), 0.25, 0.50)
	var brute_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.44, 0.34, 0.30, 1.0), 1.6, 0.52, 0.48, 0.85)
	var shard_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.76, 0.34, 1.0, 1.0), 0.12, 0.24, Color(0.68, 0.24, 1.0, 1.0), 2.2)

	var pile_specs: Array = [
		{"id": "rusher", "center": Vector3(-4.0, CABIN_FLOOR_Y, -12.2), "mesh": LowPolyMeshes.beveled_block("kp_skull", Vector3(0.28, 0.28, 0.30), 0.06), "mat": bone_mat, "step": 2},
		{"id": "spider", "center": Vector3(-2.0, CABIN_FLOOR_Y, -12.2), "mesh": LowPolyMeshes.crystal("kp_fang", 0.12, 0.42, 4), "mat": fang_mat, "step": 2},
		{"id": "cultist", "center": Vector3(2.0, CABIN_FLOOR_Y, -12.2), "mesh": LowPolyMeshes.shield("kp_mask", 0.32, 0.38, 0.08), "mat": mask_mat, "step": 2},
		{"id": "brute", "center": Vector3(4.0, CABIN_FLOOR_Y, -12.2), "mesh": LowPolyMeshes.beveled_block("kp_helm", Vector3(0.38, 0.34, 0.38), 0.07), "mat": brute_mat, "step": 1},
		{"id": "spawner", "center": Vector3(0.0, CABIN_FLOOR_Y, -14.6), "mesh": LowPolyMeshes.crystal("kp_shard", 0.14, 0.52, 5), "mat": shard_mat, "step": 1},
	]

	for ps in pile_specs:
		var kills: int = GameState.get_kill_count(str(ps["id"]))
		if kills <= 0:
			continue
		var count: int = clampi(1 + int(kills / int(ps["step"])), 1, 10)
		var base_c: Vector3 = ps["center"]
		for i in range(count):
			var layer: int = int(i / 5)
			var ang: float = float(i) * 1.32
			var rad: float = (0.14 + float(i % 5) * 0.12) * (0.65 if layer > 0 else 1.0)
			var pos: Vector3 = base_c + Vector3(cos(ang) * rad, 0.15 + float(layer) * 0.24, sin(ang) * rad)
			LowPolyMeshes.add_detail(
				_kill_piles_root, "Pile_%s_%d" % [str(ps["id"]), i],
				ps["mesh"], ps["mat"],
				pos, Vector3(float((i * 19) % 35) - 17.0, float((i * 57) % 360), float((i * 23) % 30) - 15.0)
			)


# ---------------------------------------------------------------------------
# FIRST-PERSON EXPLORE API
# ---------------------------------------------------------------------------

func set_explore_mode(enabled: bool) -> void:
	_explore_mode = enabled
	_explore_paused_input = false
	_touch_move_vec = Vector2.ZERO
	if enabled:
		_fp_pos = Vector3(0.0, CABIN_FLOOR_Y, 4.2)
		_fp_vel_y = 0.0
		_fp_yaw = 0.0
		_fp_pitch = -0.03
		_fp_head_bob = 0.0
		_in_yard_ambience = false
		SoundManager.set_ambient_theme("cabin_interior", false)
		refresh_cabin_visuals()
		_apply_camera_fov()
	else:
		_best_interactable = {}
		if _cam:
			_cam.fov = 58.0


func set_explore_input_paused(paused: bool) -> void:
	_explore_paused_input = paused
	if paused:
		_touch_move_vec = Vector2.ZERO
		_dash_queued = false
		_dash_timer = 0.0


func _input(event: InputEvent) -> void:
	if not _explore_mode or _explore_paused_input or get_tree().paused:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_SHIFT or ke.physical_keycode == KEY_SHIFT):
			var now_ms: int = Time.get_ticks_msec()
			if now_ms - _last_shift_press_ms <= DASH_DOUBLE_TAP_MS:
				_dash_queued = true
				_last_shift_press_ms = -10000
			else:
				_last_shift_press_ms = now_ms


func set_touch_move_vector(vec: Vector2) -> void:
	_touch_move_vec = vec


func handle_explore_mouse_motion(relative: Vector2) -> void:
	if not _explore_mode or _explore_paused_input:
		return
	var sens: float = 0.0026 * GameState.camera_mouse_sensitivity
	_fp_yaw -= relative.x * sens
	_fp_pitch = clampf(_fp_pitch - relative.y * sens, deg_to_rad(-65.0), deg_to_rad(68.0))


func handle_explore_touch_look(delta_px: Vector2) -> void:
	if not _explore_mode or _explore_paused_input:
		return
	var sens: float = 0.0038 * GameState.camera_touch_sensitivity
	_fp_yaw -= clampf(delta_px.x * sens, -0.18, 0.18)
	_fp_pitch = clampf(_fp_pitch - clampf(delta_px.y * sens, -0.18, 0.18), deg_to_rad(-65.0), deg_to_rad(68.0))


func trigger_explore_jump() -> void:
	if not _explore_mode or _explore_paused_input:
		return
	var gy: float = _get_ground_height(_fp_pos.x, _fp_pos.z)
	if _fp_pos.y <= gy + 0.05:
		_fp_vel_y = JUMP_VELOCITY
		SoundManager.play_sfx("jump_whoosh", 0.68, 1.0, 0.06)


func _get_ground_height(x: float, z: float) -> float:
	# Main cabin + covered front porch
	if z >= -8.6 and z <= PORCH_FRONT_Z and x >= -10.6 and x <= 10.6:
		return CABIN_FLOOR_Y
	# North Trophy Hall Wing
	if z >= -19.6 and z <= -8.4 and x >= -9.6 and x <= 9.6:
		return CABIN_FLOOR_Y
	# Expanding West Treasure Vault Wing
	if x >= _vault_west_x - 0.1 and x <= -10.3 and z >= -6.3 and z <= 0.7:
		return CABIN_FLOOR_Y
	# East Blacksmith Weapons Forge Wing
	if GameState.has_cabin_upgrade("cabin_second_wing") and x >= 10.3 and x <= 18.2 and z >= -7.6 and z <= 0.0:
		return CABIN_FLOOR_Y
	# Front porch steps smooth ramp (z: 9.0 -> 10.4)
	if absf(x) <= 2.1 and z > PORCH_FRONT_Z and z < STEPS_END_Z:
		var t: float = (z - PORCH_FRONT_Z) / (STEPS_END_Z - PORCH_FRONT_Z)
		return lerpf(CABIN_FLOOR_Y, 0.0, t)
	# West Camp Side Door oak steps ramp (x: -10.5 -> -12.0, z: 0.4..2.8)
	if z >= 0.4 and z <= 2.8 and x < -10.5 and x > -12.0:
		var wt: float = (-10.5 - x) / 1.5
		return lerpf(CABIN_FLOOR_Y, 0.0, wt)
	# Trophy Hall East Garden Door oak steps ramp (x: 9.5 -> 11.0, z: -13.2..-10.8)
	if z >= -13.2 and z <= -10.8 and x > 9.5 and x < 11.0:
		var et: float = (x - 9.5) / 1.5
		return lerpf(CABIN_FLOOR_Y, 0.0, et)
	return 0.0


func _solve_collisions(pos: Vector2) -> Vector2:
	var p: Vector2 = pos
	# Spacious circular Magical Barrier boundary (>2x expanded walkable sanctuary yard!)
	var offset: Vector2 = p - BARRIER_CENTER
	var max_r: float = BARRIER_RADIUS - 1.15
	if offset.length() > max_r:
		p = BARRIER_CENTER + offset.normalized() * max_r

	for _pass in range(3):
		for rect_v in _all_colliders:
			var r: Rect2 = rect_v
			var closest_x: float = clampf(p.x, r.position.x, r.position.x + r.size.x)
			var closest_y: float = clampf(p.y, r.position.y, r.position.y + r.size.y)
			var dx: float = p.x - closest_x
			var dy: float = p.y - closest_y
			var d_sq: float = dx * dx + dy * dy
			if d_sq < PLAYER_RADIUS * PLAYER_RADIUS:
				if d_sq > 0.00001:
					var d: float = sqrt(d_sq)
					var push: float = PLAYER_RADIUS - d
					p.x += (dx / d) * push
					p.y += (dy / d) * push
				else:
					var dl: float = absf(p.x - r.position.x)
					var dr: float = absf((r.position.x + r.size.x) - p.x)
					var dt: float = absf(p.y - r.position.y)
					var db: float = absf((r.position.y + r.size.y) - p.y)
					var m: float = minf(minf(dl, dr), minf(dt, db))
					if m == dl:
						p.x = r.position.x - PLAYER_RADIUS
					elif m == dr:
						p.x = r.position.x + r.size.x + PLAYER_RADIUS
					elif m == dt:
						p.y = r.position.y - PLAYER_RADIUS
					else:
						p.y = r.position.y + r.size.y + PLAYER_RADIUS
	return p


func _find_best_interactable() -> Dictionary:
	if _cam == null:
		return {}
	var eye_pos: Vector3 = _cam.global_position
	var look_fwd: Vector3 = -_cam.global_transform.basis.z
	var best: Dictionary = {}
	var best_score: float = -INF

	for item in _all_interactables:
		var ipos: Vector3 = item["pos"]
		var rad: float = float(item.get("radius", 2.8))
		var to_item: Vector3 = ipos - eye_pos
		var dist: float = to_item.length()
		if dist > rad:
			continue
		var dir: Vector3 = to_item / maxf(0.001, dist)
		var dot_val: float = look_fwd.dot(dir)
		if dot_val < 0.35 and dist > 1.8:
			continue
		var score: float = dot_val * 2.4 - (dist / rad)
		if score > best_score:
			best_score = score
			best = item
	return best


func _is_inside_cabin_footprint(pos: Vector3) -> bool:
	if pos.z >= -8.5 and pos.z <= 6.5 and pos.x >= -10.5 and pos.x <= 10.5:
		return true
	if pos.z >= -19.5 and pos.z <= -8.5 and pos.x >= -9.5 and pos.x <= 9.5:
		return true
	if pos.x >= _vault_west_x and pos.x <= -10.5 and pos.z >= -6.3 and pos.z <= 0.7:
		return true
	if GameState.has_cabin_upgrade("cabin_second_wing") and pos.x >= 10.5 and pos.x <= 18.0 and pos.z >= -7.5 and pos.z <= -0.1:
		return true
	return false


func get_zone_label() -> String:
	if not _is_inside_cabin_footprint(_fp_pos):
		if _fp_pos.z >= 6.45 and _fp_pos.z <= 9.05 and absf(_fp_pos.x) <= 6.8:
			return "Cabin Front Porch"
		if _fp_pos.distance_to(SHOP_POS) < 6.0:
			return "Oakhaven Outfitter"
		if _fp_pos.distance_to(WAYGATE_POS) < 7.8:
			return "Ominous Dungeon Portal"
		if _fp_pos.x < -12.0:
			return "West Refugee Camp"
		if _fp_pos.x > 12.0:
			return "East Refugee Camp"
		if _fp_pos.z < -18.5:
			return "North Sanctuary Grounds"
		return "Sanctuary Camp Yard"
	if _fp_pos.z < -8.5:
		return "Trophy Hall"
	if _fp_pos.x < -10.5:
		return "Treasure Vault (Tier %d)" % GameState.get_treasure_vault_tier()
	if _fp_pos.x > 10.5:
		return "Weapons Forge"
	if _fp_pos.x > 4.2:
		return "Hearth & Stash Corner"
	if _fp_pos.x < -4.2:
		return "Study & Living Corner"
	return "Home Cabin Hall"


func get_explore_hud_state() -> Dictionary:
	return {
		"zone_name": get_zone_label(),
		"gold": GameState.banked_gold,
		"prompt": str(_best_interactable.get("prompt", "")),
		"prompt_title": str(_best_interactable.get("title", "")),
		"has_target": not _best_interactable.is_empty(),
	}


func trigger_explore_interact() -> void:
	if not _explore_mode or _explore_paused_input or _best_interactable.is_empty():
		return
	var kind: String = str(_best_interactable.get("kind", ""))
	match kind:
		"front_door":
			_front_door_open = not _front_door_open
			SoundManager.play_sfx("door_open", 0.72, 1.0 if _front_door_open else 0.88, 0.03)
			_rebuild_colliders()
			_rebuild_interactables()
		"west_door":
			_west_door_open = not _west_door_open
			SoundManager.play_sfx("door_open", 0.72, 1.04 if _west_door_open else 0.86, 0.03)
			_rebuild_colliders()
			_rebuild_interactables()
		"east_garden_door":
			_east_garden_door_open = not _east_garden_door_open
			SoundManager.play_sfx("door_open", 0.72, 1.04 if _east_garden_door_open else 0.86, 0.03)
			_rebuild_colliders()
			_rebuild_interactables()
		"refugee_talk":
			SoundManager.play_sfx("ui_click", 0.66, 1.06, 0.04)
			cabin_inspect_message.emit(
				str(_best_interactable.get("title", "Refugee")),
				str(_best_interactable.get("body", "Glad to have shelter inside the barrier.")),
				Color(0.55, 0.94, 1.0, 1.0)
			)
		"cabin_shop":
			SoundManager.play_sfx("ui_click", 0.68, 1.05, 0.03)
			cabin_shop_requested.emit()
		"cosmetics":
			SoundManager.play_sfx("ui_click", 0.68, 1.06, 0.03)
			cabin_cosmetics_requested.emit()
		"dungeon_launch", "quest_board":
			SoundManager.play_sfx("ui_click", 0.70, 1.0, 0.03)
			cabin_dungeon_launch_requested.emit()
		"armory_forge":
			SoundManager.play_sfx("ui_click", 0.72, 1.08, 0.03)
			cabin_armory_requested.emit()
		"base_stash":
			SoundManager.play_sfx("chest_open", 0.72, 1.04, 0.03)
			cabin_stash_requested.emit()
		"vault_ledger":
			SoundManager.play_sfx("ui_click", 0.66, 1.06, 0.03)
			var vt: int = GameState.get_treasure_vault_tier()
			var nxt_msg: String = "Maximum Royal Treasury built! Your gold hoard towers over the realm."
			if vt == 1:
				nxt_msg = "Visit Garrick outside to build Expanded Treasure Vault (Tier II — 200g)!"
			elif vt == 2:
				nxt_msg = "Visit Garrick outside to build Royal Sovereign Treasury (Tier III — 450g)!"
			cabin_inspect_message.emit(
				"Treasure Vault (Tier %d/3) — %dg Banked" % [vt, GameState.banked_gold],
				nxt_msg,
				Color(1.0, 0.88, 0.36, 1.0)
			)
		"wing_blueprint":
			SoundManager.play_sfx("ui_click", 0.62, 1.0, 0.03)
			cabin_inspect_message.emit(
				"East Weapons Forge Blueprint",
				"Visit Garrick at Oakhaven Outfitter right outside your front porch to build the Blacksmith's Weapons Forge (220g) — break down gear into Ingots & Essence and forge new weapons!",
				Color(1.0, 0.74, 0.36, 1.0)
			)
		"fireplace":
			_hearth_stoke_timer = 5.0
			SoundManager.play_sfx("cast_fire", 0.55, 0.94, 0.05)
			var msg: String = "You stoke the embers and a warm golden glow fills the cabin."
			if GameState.has_cabin_upgrade("cabin_rest_bonus"):
				msg += " The Arcane Hearthstone hums: +10 Max HP & +10 Max Mana active on fresh runs!"
			cabin_inspect_message.emit("Cabin Hearth", msg, Color(1.0, 0.74, 0.34, 1.0))
		"achievements_wall":
			SoundManager.play_sfx("ui_click", 0.66, 1.08, 0.03)
			var next_goal: String = "Every achievement unlocked — true legend!"
			for a in GameState.ACHIEVEMENT_CATALOG:
				if not GameState.is_achievement_unlocked(str(a["id"])):
					next_goal = "Next: %s — %s" % [str(a["title"]), str(a["description"])]
					break
			cabin_inspect_message.emit(
				"Wall of Achievements (%d/%d)" % [GameState.get_unlocked_achievement_count(), GameState.get_total_achievement_count()],
				next_goal,
				Color(1.0, 0.88, 0.42, 1.0)
			)
		"boss_trophy":
			var tid: String = str(_best_interactable.get("trophy_id", ""))
			var def: Dictionary = GameState.get_trophy_def(tid)
			var kills: int = GameState.get_kill_count(tid)
			_pulse_pedestal_id = tid
			_pulse_timer = 0.85
			SoundManager.play_sfx("pickup_item" if kills > 0 else "ui_click", 0.72, 1.04, 0.03)
			if kills > 0:
				cabin_inspect_message.emit(
					"%s (Slain x%d)" % [str(def.get("trophy_name", "Trophy")), kills],
					"%s — %s" % [str(def.get("name", "")), str(def.get("description", ""))],
					(def.get("color", Color.GOLD) as Color).lerp(Color.WHITE, 0.25)
				)
			else:
				cabin_inspect_message.emit(
					"Unslain Boss Pedestal",
					"%s (%s). Defeat this boss in the dungeon to claim its trophy!" % [str(def.get("name", "")), str(def.get("act", ""))],
					Color(0.76, 0.80, 0.90, 1.0)
				)
		"kill_pile":
			var kid: String = str(_best_interactable.get("kill_id", ""))
			var def: Dictionary = GameState.get_trophy_def(kid)
			var kills: int = GameState.get_kill_count(kid)
			SoundManager.play_sfx("ui_click", 0.62, 1.04, 0.03)
			cabin_inspect_message.emit(
				"%s — %d Slain" % [str(def.get("trophy_name", "Pile")), kills],
				str(def.get("description", "")),
				(def.get("color", Color.WHITE) as Color).lerp(Color.WHITE, 0.22)
			)
		"furn_treasure_chest":
			_chest_open = not _chest_open
			SoundManager.play_sfx("chest_open", 0.72, 1.0 if _chest_open else 0.85, 0.04)
			cabin_inspect_message.emit(
				"Treasury Display Chest",
				"Your cabin hoard holds %dg banked gold. Spend it at Oakhaven Outfitter or the Starter Shop!" % GameState.banked_gold,
				Color(1.0, 0.88, 0.38, 1.0)
			)
		"furn_bard_lute":
			_lute_strum_timer = 1.2
			SoundManager.play_sfx("spell_cycle", 0.70, 1.18, 0.08)
			cabin_inspect_message.emit("Bard's Lute", "A warm tavern chord echoes gently off the timber rafters.", Color(0.96, 0.80, 0.44, 1.0))
		"furn_bookshelf":
			SoundManager.play_sfx("ui_click", 0.64, 0.96, 0.04)
			var quotes: Array = [
				"\"Broodmother Arachna weaves venom webs where cave torches turn green.\"",
				"\"Ophidius coils around the sunken basin — watch for his lunging fangs.\"",
				"\"Azaroth draws strength from his Void Obelisks. Shatter them first!\"",
				"\"Every run through the 13 rooms grows richer on Veteran, Nightmare & Torment.\"",
			]
			cabin_inspect_message.emit("Dungeon Lore Tome", str(quotes[randi() % quotes.size()]), Color(0.60, 0.90, 1.0, 1.0))
		"furn_cozy_bed":
			SoundManager.play_sfx("ui_click", 0.56, 0.92, 0.04)
			cabin_inspect_message.emit("Adventurer's Bunk", "A soft red-gold quilt awaits your return after conquering the depths.", Color(1.0, 0.78, 0.68, 1.0))
		"furn_oak_table":
			SoundManager.play_sfx("potion_drink", 0.55, 1.08, 0.05)
			cabin_inspect_message.emit("Oak Feast Table", "You raise a mug of spiced cider to all %d foes vanquished so far!" % GameState.get_total_kills(), Color(1.0, 0.86, 0.48, 1.0))
		"furn_armchair":
			SoundManager.play_sfx("ui_click", 0.52, 0.90, 0.03)
			cabin_inspect_message.emit("Fireside Leather Armchair", "Broken in just right. Nothing beats the crackle of pine logs after a boss fight.", Color(0.98, 0.78, 0.52, 1.0))
		"furn_weapon_rack":
			SoundManager.play_sfx("swing_sword", 0.48, 1.05, 0.04)
			cabin_inspect_message.emit("Hero's Weapon Rack", "Oiled steel, keen battleaxe, and charged staff — ready for your next descent.", Color(0.84, 0.90, 1.0, 1.0))
		"furn_alchemy_table":
			SoundManager.play_sfx("potion_drink", 0.58, 1.22, 0.06)
			cabin_inspect_message.emit("Alchemist's Brewing Bench", "Ruby, frost-blue, and emerald tonics bubble softly in their glass flasks.", Color(0.56, 1.0, 0.66, 1.0))
		"furn_porch_bench":
			SoundManager.play_sfx("ui_click", 0.52, 0.96, 0.03)
			cabin_inspect_message.emit("Porch Bench", "Cool pine-scented air drifts past Garrick's Outfitter lantern across the clearing.", Color(0.76, 0.94, 0.76, 1.0))


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_time += dt

	var target_door_ang: float = deg_to_rad(-98.0) if _front_door_open else 0.0
	_front_door_angle = lerp_angle(_front_door_angle, target_door_ang, minf(1.0, dt * 6.5))
	if _front_door_pivot:
		_front_door_pivot.rotation.y = _front_door_angle

	var target_w_ang: float = deg_to_rad(-98.0) if _west_door_open else 0.0
	_west_door_angle = lerp_angle(_west_door_angle, target_w_ang, minf(1.0, dt * 6.5))
	if _west_door_pivot:
		_west_door_pivot.rotation.y = _west_door_angle

	var target_eg_ang: float = deg_to_rad(98.0) if _east_garden_door_open else 0.0
	_east_garden_door_angle = lerp_angle(_east_garden_door_angle, target_eg_ang, minf(1.0, dt * 6.5))
	if _east_garden_door_pivot:
		_east_garden_door_pivot.rotation.y = _east_garden_door_angle

	# Animate Magical Barrier & all 6 Refugee NPC workers in the expanded camp
	CabinCampBuilder.animate_camp(_barrier_info, _camp_info, _time, dt)

	# Proximity-Activated Ominous Dungeon Portal (lights up & opens swirling center vortex when close, closes when away!)
	_update_ominous_waygate_portal(dt)

	if _chest_lid_pivot:
		var target_lid: float = deg_to_rad(-76.0) if _chest_open else 0.0
		_chest_lid_angle = lerp_angle(_chest_lid_angle, target_lid, minf(1.0, dt * 6.2))
		_chest_lid_pivot.rotation.x = _chest_lid_angle

	if _lute_strum_timer > 0.0:
		_lute_strum_timer = maxf(0.0, _lute_strum_timer - dt)
		if _lute_pivot:
			_lute_pivot.rotation.z = sin(_time * 28.0) * 0.14 * (_lute_strum_timer / 1.2)
	elif _lute_pivot:
		_lute_pivot.rotation.z = lerpf(_lute_pivot.rotation.z, 0.0, dt * 8.0)

	for fl in _animated_flames:
		if is_instance_valid(fl) and fl is Node3D:
			var f: Node3D = fl as Node3D
			var flick: float = sin(_time * 8.4 + f.position.x * 5.0) * 0.18
			f.scale = Vector3(1.0 + flick * 0.35, 1.0 + flick * 0.9, 1.0 + flick * 0.35)
	for pi in range(_animated_potions.size()):
		var pt = _animated_potions[pi]
		if is_instance_valid(pt) and pt is Node3D:
			(pt as Node3D).rotation.y += dt * (0.9 + float(pi) * 0.25)

	for fc in _floating_candles:
		var c_node = fc.get("node", null)
		if is_instance_valid(c_node) and c_node is Node3D:
			var ph: float = float(fc.get("phase", 0.0))
			var by: float = float(fc.get("base_y", 4.2))
			(c_node as Node3D).position.y = by + sin(_time * 1.45 + ph) * 0.11
			(c_node as Node3D).rotation.y += dt * 0.35

	for mc in _magic_crystals:
		if is_instance_valid(mc) and mc is Node3D:
			(mc as Node3D).rotation.y += dt * 0.95

	if _chandelier_pivot and is_instance_valid(_chandelier_pivot):
		_chandelier_pivot.rotation.y += dt * 0.16
	if _hearthstone_pivot and is_instance_valid(_hearthstone_pivot):
		_hearthstone_pivot.rotation.y += dt * 1.15
		_hearthstone_pivot.position.y = CABIN_FLOOR_Y + 2.86 + sin(_time * 2.1) * 0.08
	if _emblem_outer_ring and is_instance_valid(_emblem_outer_ring):
		_emblem_outer_ring.rotation.y += dt * 0.14
	if _emblem_inner_ring and is_instance_valid(_emblem_inner_ring):
		_emblem_inner_ring.rotation.y -= dt * 0.26
	if _emblem_core_gem and is_instance_valid(_emblem_core_gem):
		_emblem_core_gem.rotation.y += dt * 0.85
		_emblem_core_gem.position.y = 0.22 + sin(_time * 2.2) * 0.045
	if _emblem_rune_mat:
		_emblem_rune_mat.emission_energy_multiplier = 2.15 + sin(_time * 2.0) * 0.55

	if _hearth_stoke_timer > 0.0:
		_hearth_stoke_timer = maxf(0.0, _hearth_stoke_timer - dt)
	if _fireplace_light:
		var has_grand: bool = GameState.has_cabin_upgrade("cabin_stone_hearth")
		var base_e: float = 4.2 if has_grand else 3.2
		if _hearth_stoke_timer > 0.0:
			base_e += 1.8 * (_hearth_stoke_timer / 5.0)
		_fireplace_light.light_energy = base_e + sin(_time * 7.2) * 0.28 + sin(_time * 13.4) * 0.14
	if _armory_light and _armory_light.visible:
		_armory_light.light_energy = 3.2 + sin(_time * 9.4) * 0.35 + sin(_time * 16.2) * 0.18

	var npc_pivot: Node3D = _shop_info.get("npc_pivot", null)
	var shop_lan: Node3D = _shop_info.get("lantern_pivot", null)
	if shop_lan and is_instance_valid(shop_lan):
		shop_lan.rotation.z = sin(_time * 2.1) * 0.12
	if npc_pivot and is_instance_valid(npc_pivot):
		var target_pos: Vector3 = _fp_pos if _explore_mode else Vector3(0.0, 0.3, 6.0)
		var local_to: Vector3 = npc_pivot.get_parent().to_local(target_pos) - npc_pivot.position
		if local_to.length() > 0.4 and local_to.length() < 12.0:
			var yaw: float = atan2(local_to.x, local_to.z)
			npc_pivot.rotation.y = lerp_angle(npc_pivot.rotation.y, yaw, dt * 4.2)

	if _pulse_timer > 0.0:
		_pulse_timer = maxf(0.0, _pulse_timer - dt)
	var idx: int = 0
	for bid in _pedestals.keys():
		idx += 1
		var info: Dictionary = _pedestals[bid]
		var pivot: Node3D = info["trophy_pivot"]
		var base_y: float = float(info["base_y"])
		if not is_instance_valid(pivot):
			continue
		if GameState.get_kill_count(bid) > 0:
			var spd: float = 1.35 if bid == _focused_boss_id else 0.72
			if bid == _pulse_pedestal_id and _pulse_timer > 0.0:
				spd = 4.2
			pivot.rotation.y += dt * spd
			pivot.position.y = base_y + sin(_time * 2.2 + float(idx)) * 0.10
		else:
			pivot.position.y = base_y

	for gp in _achievement_gem_pivots:
		if is_instance_valid(gp) and gp is Node3D:
			(gp as Node3D).rotation.y += dt * 1.15

	if _explore_mode:
		_update_explore_movement(dt)
	elif _cam:
		var drift: Vector3 = Vector3(sin(_time * 0.40) * 0.14, cos(_time * 0.34) * 0.06, 0.0)
		_cam.position = _cam.position.lerp(_target_cam_pos + drift, minf(1.0, 4.2 * dt))
		_current_look = _current_look.lerp(_target_cam_look, minf(1.0, 4.6 * dt))
		_cam.look_at(_current_look, Vector3.UP)

	if GameState.is_mobile_platform():
		_update_mobile_light_budget()


func _update_mobile_light_budget() -> void:
	# Keep at most 4 OmniLight3D nodes active simultaneously on mobile/iOS WebGL2
	# so unlocking the East Weapons Forge Wing & Tier 3 Vault never overflows
	# GL Compatibility / Metal ANGLE per-surface light budgets.
	if _cam == null or not is_instance_valid(_cam):
		return
	var ref_pos: Vector3 = _cam.global_position
	var has_wing: bool = GameState.has_cabin_upgrade("cabin_second_wing")
	var shop_light: OmniLight3D = _shop_info.get("lantern_light", null) as OmniLight3D
	var wg_light: OmniLight3D = _waygate_info.get("light", null) as OmniLight3D
	var candidates: Array = []
	for l in [_central_ceiling_light, _fireplace_light, _dais_light, _vault_light, _armory_light, _porch_light, shop_light, wg_light]:
		if l == null or not is_instance_valid(l):
			continue
		if l == _armory_light and not has_wing:
			l.visible = false
			continue
		candidates.append({"light": l, "dist_sq": ref_pos.distance_squared_to(l.global_position)})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["dist_sq"]) < float(b["dist_sq"])
	)
	for i in range(candidates.size()):
		var l_node: OmniLight3D = candidates[i]["light"] as OmniLight3D
		l_node.visible = (i < 4)


func _update_explore_movement(dt: float) -> void:
	if _cam == null:
		return

	var input_vec: Vector2 = Vector2.ZERO
	if not _explore_paused_input:
		if Input.is_action_pressed("move_forward") or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			input_vec.y -= 1.0
		if Input.is_action_pressed("move_back") or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			input_vec.y += 1.0
		if Input.is_action_pressed("move_left") or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			input_vec.x -= 1.0
		if Input.is_action_pressed("move_right") or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			input_vec.x += 1.0
		if _touch_move_vec.length_squared() > 0.01:
			input_vec = _touch_move_vec
		if input_vec.length_squared() > 1.0:
			input_vec = input_vec.normalized()

	var is_sprinting: bool = Input.is_key_pressed(KEY_SHIFT) and not _explore_paused_input
	var spd: float = SPRINT_SPEED if is_sprinting else WALK_SPEED
	var fwd: Vector3 = Vector3(-sin(_fp_yaw), 0.0, -cos(_fp_yaw))
	var right: Vector3 = Vector3(cos(_fp_yaw), 0.0, -sin(_fp_yaw))
	var wish_dir: Vector3 = right * input_vec.x + fwd * (-input_vec.y)

	if _dash_cooldown > 0.0:
		_dash_cooldown = maxf(0.0, _dash_cooldown - dt)
	if _dash_queued:
		_dash_queued = false
		if _dash_timer <= 0.0 and _dash_cooldown <= 0.0 and not _explore_paused_input:
			_dash_dir = wish_dir.normalized() if wish_dir.length_squared() > 0.001 else fwd
			_dash_timer = DASH_DURATION
			_dash_cooldown = DASH_COOLDOWN
			SoundManager.play_sfx("dash_whoosh", 0.68, 1.05, 0.06)

	var move_step: Vector3 = wish_dir * spd * dt
	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - dt)
		move_step = _dash_dir * DASH_SPEED * dt

	var next_xz: Vector2 = Vector2(_fp_pos.x + move_step.x, _fp_pos.z + move_step.z)
	var solved_xz: Vector2 = _solve_collisions(next_xz)
	var moved_dist: float = Vector2(solved_xz.x - _fp_pos.x, solved_xz.y - _fp_pos.z).length()
	_fp_pos.x = solved_xz.x
	_fp_pos.z = solved_xz.y

	var ground_y: float = _get_ground_height(_fp_pos.x, _fp_pos.z)
	if _fp_pos.y > ground_y or _fp_vel_y > 0.0:
		_fp_vel_y -= GRAVITY * dt
		_fp_pos.y += _fp_vel_y * dt
		if _fp_pos.y <= ground_y:
			var impact_vy: float = absf(_fp_vel_y)
			_fp_pos.y = ground_y
			_fp_vel_y = 0.0
			if impact_vy > 2.2:
				SoundManager.play_landing(_get_explore_surface(), clampf(impact_vy / 7.5, 0.65, 1.18))
	else:
		_fp_pos.y = lerpf(_fp_pos.y, ground_y, minf(1.0, dt * 16.0))

	if moved_dist > 0.005 and absf(_fp_pos.y - ground_y) < 0.08 and _dash_timer <= 0.0:
		_fp_head_bob += dt * (11.5 if is_sprinting else 8.4)
		_step_accum += moved_dist
		var step_stride: float = 1.42 if is_sprinting else 1.55
		if _step_accum >= step_stride:
			_step_accum = 0.0
			_step_alt = not _step_alt
			SoundManager.play_footstep(_get_explore_surface(), _step_alt, is_sprinting)
	else:
		_fp_head_bob = lerpf(_fp_head_bob, 0.0, minf(1.0, dt * 8.0))

	var bob_y: float = sin(_fp_head_bob) * 0.042 if (moved_dist > 0.005 and _dash_timer <= 0.0) else 0.0
	_cam.position = Vector3(_fp_pos.x, _fp_pos.y + PLAYER_EYE_HEIGHT + bob_y, _fp_pos.z)
	_cam.rotation = Vector3(_fp_pitch, _fp_yaw, 0.0)
	var base_fov: float = clampf(GameState.camera_fov, 50.0, 130.0)
	var fov_kick: float = 8.0 if _dash_timer > 0.0 else (4.5 if (is_sprinting and moved_dist > 0.005) else 0.0)
	_cam.fov = lerpf(_cam.fov, clampf(base_fov + fov_kick, 50.0, 136.0), minf(1.0, dt * 10.0))

	var now_yard: bool = not _is_inside_cabin_footprint(_fp_pos)
	if now_yard != _in_yard_ambience:
		_in_yard_ambience = now_yard
		SoundManager.set_ambient_theme("cabin_yard" if now_yard else "cabin_interior", false)


func _get_explore_surface() -> String:
	if _is_inside_cabin_footprint(_fp_pos):
		return "wood"
	if _fp_pos.z >= 6.45 and _fp_pos.z <= 9.05 and absf(_fp_pos.x) <= 6.8:
		return "wood"
	if absf(_fp_pos.x) <= 2.1 and _fp_pos.z > PORCH_FRONT_Z and _fp_pos.z < STEPS_END_Z:
		return "wood"
	if _fp_pos.z >= 0.4 and _fp_pos.z <= 2.8 and _fp_pos.x < -10.5 and _fp_pos.x > -12.0:
		return "wood"
	if Vector2(_fp_pos.x - WAYGATE_POS.x, _fp_pos.z - WAYGATE_POS.z).length() <= 4.4:
		return "stone"
	if absf(_fp_pos.x) <= 2.2 and _fp_pos.z >= STEPS_END_Z and _fp_pos.z <= WAYGATE_POS.z + 2.0:
		return "stone"
	return "grass"


func _update_ominous_waygate_portal(dt: float) -> void:
	if _waygate_info.is_empty():
		return
	var wg_pos: Vector3 = _waygate_info.get("pos", WAYGATE_POS)
	var dist: float = _fp_pos.distance_to(wg_pos) if _explore_mode else 99.0
	var want_open: bool = _waygate_was_open
	if not _waygate_was_open and dist < 8.4:
		want_open = true
	elif _waygate_was_open and dist > 9.8:
		want_open = false

	if want_open != _waygate_was_open:
		_waygate_was_open = want_open
		if want_open:
			SoundManager.play_sfx("cast_void", 0.72, 0.78, 0.02)
		else:
			SoundManager.play_sfx("gate_slide", 0.45, 0.72, 0.02)

	var target_open: float = 1.0 if want_open else 0.0
	_waygate_open_amount = move_toward(_waygate_open_amount, target_open, dt * (1.35 if want_open else 1.05))
	var eo: float = ease(_waygate_open_amount, 0.55)

	var vortex_root: Node3D = _waygate_info.get("vortex_root", null) as Node3D
	if vortex_root and is_instance_valid(vortex_root):
		vortex_root.visible = (_waygate_open_amount > 0.015)
		var sc: float = maxf(0.001, eo)
		vortex_root.scale = Vector3(sc, sc, sc)

	var outer_ring: Node3D = _waygate_info.get("outer_ring", null) as Node3D
	if outer_ring and is_instance_valid(outer_ring):
		outer_ring.rotation.z += dt * (1.6 + eo * 1.4)
	var inner_ring: Node3D = _waygate_info.get("inner_ring", null) as Node3D
	if inner_ring and is_instance_valid(inner_ring):
		inner_ring.rotation.z -= dt * (2.2 + eo * 1.8)
	var core_node: Node3D = _waygate_info.get("core_node", null) as Node3D
	if core_node and is_instance_valid(core_node):
		var pulse: float = 1.0 + sin(_time * 4.5) * 0.09
		core_node.scale = Vector3(0.92 * pulse, 1.0 * pulse, 0.22)

	var parts: CPUParticles3D = _waygate_info.get("particles", null) as CPUParticles3D
	if parts and is_instance_valid(parts):
		parts.emitting = (_waygate_open_amount > 0.25)

	var rmat: StandardMaterial3D = _waygate_info.get("rune_mat", null) as StandardMaterial3D
	if rmat:
		rmat.albedo_color = Color(0.32, 0.36, 0.52, 1.0).lerp(Color(0.96, 0.22, 0.88, 1.0), eo)
		rmat.emission = Color(0.24, 0.20, 0.44, 1.0).lerp(Color(0.95, 0.16, 0.48, 1.0), eo)
		rmat.emission_energy_multiplier = lerpf(0.35, 4.6, eo) + sin(_time * 5.2) * 0.35 * eo

	var wg_light: OmniLight3D = _waygate_info.get("light", null) as OmniLight3D
	if wg_light and is_instance_valid(wg_light):
		wg_light.light_color = Color(0.45, 0.36, 0.72, 1.0).lerp(Color(0.96, 0.20, 0.58, 1.0), eo)
		wg_light.light_energy = lerpf(0.45, 4.8, eo) + sin(_time * 6.0) * 0.40 * eo

	var lbl: Label3D = _waygate_info.get("label", null) as Label3D
	if lbl and is_instance_valid(lbl):
		if _waygate_open_amount > 0.35:
			lbl.text = "OMINOUS DUNGEON PORTAL\n[E] Step Into the Darkness"
			lbl.modulate = Color(1.0, 0.42, 0.78, 1.0)
		else:
			lbl.text = "ANCIENT DUNGEON ARCH"
			lbl.modulate = Color(0.68, 0.72, 0.88, 0.78)

	_best_interactable = _find_best_interactable() if not _explore_paused_input else {}
