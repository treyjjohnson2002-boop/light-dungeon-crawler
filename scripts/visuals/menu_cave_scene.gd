class_name MenuCaveScene
extends Node3D
## Live 3D Main Menu diorama: Twilight rocky hillside in front of a glowing
## dungeon cave mouth with a crackling campfire and the Hero seated on a boulder
## rhythmically sharpening their broadsword with a whetstone and flying sparks!

var _cam: Camera3D
var _cam_base_pos: Vector3 = Vector3(0.65, 2.75, 8.20)
var _cam_look_at: Vector3 = Vector3(0.15, 1.48, -1.05)

var _fire_light: OmniLight3D
var _cave_glow_light: OmniLight3D
var _spark_light: OmniLight3D
var _spark_particles: CPUParticles3D

var _hero_root: Node3D
var _hero_torso: Node3D
var _hero_head: Node3D
var _hero_head_rig: Dictionary = {}
var _hero_cape: Node3D
var _left_upper_arm: Node3D
var _left_forearm: Node3D
var _left_hand: Node3D
var _right_upper_arm: Node3D
var _right_forearm: Node3D
var _right_hand: Node3D
var _sword_root: Node3D
var _whetstone_node: Node3D
var _sword_blade_mesh: MeshInstance3D

const ARM_UPPER_LEN: float = 0.37
const ARM_LOWER_LEN: float = 0.37

# Live cosmetic & armor materials updated whenever the player changes shop loadouts
var _tunic_mat: StandardMaterial3D
var _cape_mat: StandardMaterial3D
var _crest_mat: StandardMaterial3D
var _visor_mat: StandardMaterial3D
var _hero_aura_light: OmniLight3D
var _armor_plate_nodes: Array = []
var _armor_plate_mat: StandardMaterial3D
var _armor_trim_mat: StandardMaterial3D

var _env: Environment = null
var _time: float = 0.0
var _stroke_cycle: float = 0.0


func _ready() -> void:
	_build_environment()
	_build_cave_terrain()
	_build_campfire()
	_build_seated_hero()
	RealismPass.enhance_tree(_hero_root, 2.0, 0.56, "actor")
	refresh_hero_look()
	GameState.visual_settings_changed.connect(_apply_brightness)


func _apply_brightness() -> void:
	GameState.apply_brightness_to_environment(_env, 1.08, 0.82)


func _build_environment() -> void:
	var world_env: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = RealismPass.create_dda_sky()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.28, 0.38, 1.0)
	env.ambient_light_energy = 0.68
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.02
	env.glow_enabled = true
	env.glow_intensity = 0.32
	env.glow_strength = 0.68
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.15
	env.adjustment_enabled = true
	env.adjustment_brightness = 0.98
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.02
	env.fog_enabled = true
	env.fog_light_color = Color(0.20, 0.16, 0.26, 1.0)
	env.fog_density = 0.0065
	RealismPass.configure_pc_ultra_environment(env, "outdoor_twilight")
	_env = env
	_apply_brightness()
	world_env.environment = env
	add_child(world_env)

	# Dramatic dusk rim light casting long ruined-alley shadows
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.78, 0.58, 1.0)
	sun.light_energy = 0.76
	sun.shadow_enabled = not GameState.is_mobile_platform()
	sun.shadow_blur = 2.0
	sun.rotation_degrees = Vector3(-28.0, -36.0, 0.0)
	add_child(sun)

	# Camera framed down the ruined castle alley looking toward the four distant fortresses
	_cam = Camera3D.new()
	_cam.current = true
	_cam.fov = 54.0
	add_child(_cam)
	_cam.position = _cam_base_pos
	_cam.look_at(_cam_look_at, Vector3.UP)


func _build_cave_terrain() -> void:
	# Ruined medieval castle stone materials
	var castle_stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	castle_stone_mat.albedo_color = Color(0.48, 0.45, 0.48, 1.0)
	castle_stone_mat.roughness = 0.80
	DungeonTextures.apply_wall_texture(castle_stone_mat, 0.36, "fortress")

	var trim_stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	trim_stone_mat.albedo_color = Color(0.60, 0.56, 0.56, 1.0)
	trim_stone_mat.roughness = 0.72
	DungeonTextures.apply_wall_texture(trim_stone_mat, 0.42, "citadel")

	var rubble_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.36, 0.34, 0.38, 1.0), 0.04, 0.88)
	var scorch_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.18, 0.15, 0.18, 1.0), 0.05, 0.90)
	var banner_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.56, 0.14, 0.20, 1.0), 0.0, 0.82)
	var iron_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.22, 0.24, 0.28, 1.0), 0.72, 0.42)
	var torch_glow_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.68, 0.22, 1.0), 0.0, 0.2, Color(1.0, 0.54, 0.14, 1.0), 2.8
	)

	# Cracked cobblestone alley ground & distant ash valley floor
	var cobble_mat: StandardMaterial3D = StandardMaterial3D.new()
	cobble_mat.albedo_color = Color(0.46, 0.43, 0.46, 1.0)
	cobble_mat.roughness = 0.76
	DungeonTextures.apply_floor_texture(cobble_mat, "fortress")

	var ground_box: BoxMesh = BoxMesh.new()
	ground_box.size = Vector3(64.0, 0.6, 76.0)
	ground_box.material = cobble_mat
	var ground_mi: MeshInstance3D = MeshInstance3D.new()
	ground_mi.mesh = ground_box
	ground_mi.position = Vector3(0.0, -0.3, -14.0)
	add_child(ground_mi)

	# Organic cracked & tilted medieval stone pavers leading down the ruined castle alley
	var slab_specs: Array = [
		{"pos": Vector3(-0.2, 0.02, 2.2), "sz": Vector3(3.4, 0.16, 2.0), "rot": Vector3(0.8, -7.0, 1.8), "seed": 811},
		{"pos": Vector3(0.15, 0.02, 0.1), "sz": Vector3(3.8, 0.16, 2.2), "rot": Vector3(-0.6, 5.0, -1.4), "seed": 827},
		{"pos": Vector3(-0.3, 0.02, -2.4), "sz": Vector3(3.6, 0.16, 2.4), "rot": Vector3(-1.2, -4.0, 1.1), "seed": 853},
		{"pos": Vector3(0.05, 0.02, -5.2), "sz": Vector3(4.0, 0.16, 2.5), "rot": Vector3(0.9, 8.0, -1.5), "seed": 877},
	]
	for i in range(slab_specs.size()):
		var sp: Dictionary = slab_specs[i]
		LowPolyMeshes.add_detail(
			self, "AlleySlab_%d" % i,
			LowPolyMeshes.organic_rock("mc_aslab_org_%d" % i, sp["sz"], int(sp["seed"]), 0.16, 8, 14, true),
			trim_stone_mat, sp["pos"], sp["rot"]
		)

	# ── RUINED CASTLE ALLEY WALLS (Left & Right Flanking Masonry, Broken Archway & Rubble) ──
	var alley_root: Node3D = Node3D.new()
	alley_root.name = "RuinedCastleAlley"
	add_child(alley_root)

	var wall_specs: Array = [
		# Left ruined alley wall segments (staggered broken heights)
		{"key": "al_l1", "pos": Vector3(-4.6, 2.3, 3.2), "sz": Vector3(1.8, 4.6, 4.2), "rot": Vector3(0.0, 4.0, 0.0), "mat": castle_stone_mat},
		{"key": "al_l2", "pos": Vector3(-4.8, 3.1, -1.2), "sz": Vector3(1.9, 6.2, 4.6), "rot": Vector3(0.0, -2.0, 1.5), "mat": castle_stone_mat},
		{"key": "al_l3", "pos": Vector3(-4.7, 1.8, -5.8), "sz": Vector3(1.8, 3.6, 4.0), "rot": Vector3(0.0, 6.0, -2.0), "mat": scorch_mat},
		{"key": "al_l4", "pos": Vector3(-5.2, 2.6, -10.0), "sz": Vector3(2.2, 5.2, 3.6), "rot": Vector3(0.0, 10.0, 0.0), "mat": castle_stone_mat},
		# Right ruined alley wall segments
		{"key": "al_r1", "pos": Vector3(4.6, 2.6, 3.0), "sz": Vector3(1.8, 5.2, 4.2), "rot": Vector3(0.0, -5.0, 0.0), "mat": castle_stone_mat},
		{"key": "al_r2", "pos": Vector3(4.8, 2.0, -1.4), "sz": Vector3(1.9, 4.0, 4.4), "rot": Vector3(0.0, 3.0, -1.8), "mat": scorch_mat},
		{"key": "al_r3", "pos": Vector3(4.7, 3.2, -5.8), "sz": Vector3(1.8, 6.4, 4.2), "rot": Vector3(0.0, -4.0, 1.2), "mat": castle_stone_mat},
		{"key": "al_r4", "pos": Vector3(5.2, 1.9, -10.0), "sz": Vector3(2.2, 3.8, 3.6), "rot": Vector3(0.0, -10.0, 0.0), "mat": castle_stone_mat},
		# Broken stone archway pillars & half-collapsed lintel framing the distant fortresses
		{"key": "arch_l", "pos": Vector3(-3.3, 2.8, -7.2), "sz": Vector3(1.3, 5.6, 1.5), "rot": Vector3(0.0, 0.0, -3.0), "mat": trim_stone_mat},
		{"key": "arch_r", "pos": Vector3(3.3, 3.2, -7.2), "sz": Vector3(1.3, 6.4, 1.5), "rot": Vector3(0.0, 0.0, 2.0), "mat": trim_stone_mat},
		{"key": "arch_top_r", "pos": Vector3(1.5, 5.9, -7.2), "sz": Vector3(3.6, 1.05, 1.4), "rot": Vector3(0.0, 0.0, -9.0), "mat": trim_stone_mat},
	]
	for wsp in wall_specs:
		var wm: ArrayMesh = LowPolyMeshes.beveled_block(wsp["key"], wsp["sz"], 0.12, Vector2(0.95, 0.95), Vector2(1.03, 1.03))
		var wmi: MeshInstance3D = MeshInstance3D.new()
		wmi.mesh = wm
		wmi.set_surface_override_material(0, wsp["mat"])
		wmi.position = wsp["pos"]
		wmi.rotation_degrees = wsp["rot"]
		alley_root.add_child(wmi)

	# Alley wall buttresses, broken crenellations & tattered royal banners
	for side in [-1.0, 1.0]:
		for bz in [1.4, -3.4, -8.2]:
			LowPolyMeshes.add_detail(
				alley_root, "Buttress_%d_%d" % [int(side), int(bz)],
				LowPolyMeshes.beveled_block("mc_buttress", Vector3(0.75, 3.6, 0.85), 0.08),
				trim_stone_mat, Vector3(side * 3.85, 1.8, float(bz))
			)
		# Tattered crimson castle banner hanging from broken stone
		LowPolyMeshes.add_detail(
			alley_root, "TatteredBanner_%d" % int(side),
			LowPolyMeshes.beveled_block("mc_banner", Vector3(0.08, 2.1, 0.82), 0.02),
			banner_mat, Vector3(side * 3.65, 3.1, -1.2), Vector3(0.0, 0.0, side * 5.0)
		)
		# Wall-mounted wrought-iron alley torch sconce
		var tx: float = side * 3.68
		LowPolyMeshes.add_detail(
			alley_root, "TorchBracket_%d" % int(side),
			LowPolyMeshes.beveled_block("mc_tbrack", Vector3(0.32, 0.55, 0.16), 0.03),
			iron_mat, Vector3(tx, 2.55, 0.4)
		)
		LowPolyMeshes.add_detail(
			alley_root, "TorchFlame_%d" % int(side),
			LowPolyMeshes.crystal("mc_tflame", 0.14, 0.42, 6),
			torch_glow_mat, Vector3(side * 3.48, 2.95, 0.4)
		)

	# Fallen masonry rubble piles & toppled pillar chunks along the alley edges
	var rubble_specs: Array = [
		{"pos": Vector3(-3.2, 0.35, 2.4), "sz": Vector3(1.1, 0.65, 0.9), "rot": Vector3(12.0, 28.0, 18.0)},
		{"pos": Vector3(-3.4, 0.28, -2.8), "sz": Vector3(1.3, 0.55, 1.1), "rot": Vector3(-8.0, 44.0, -14.0)},
		{"pos": Vector3(-2.6, 0.25, -6.2), "sz": Vector3(1.4, 0.52, 0.85), "rot": Vector3(16.0, -22.0, 25.0)},
		{"pos": Vector3(3.1, 0.38, 1.6), "sz": Vector3(1.2, 0.72, 1.0), "rot": Vector3(-10.0, 36.0, -15.0)},
		{"pos": Vector3(3.3, 0.30, -3.6), "sz": Vector3(1.4, 0.60, 1.2), "rot": Vector3(8.0, -32.0, 12.0)},
		{"pos": Vector3(2.4, 0.24, -6.6), "sz": Vector3(1.1, 0.48, 0.9), "rot": Vector3(-14.0, 18.0, -20.0)},
	]
	for ri in range(rubble_specs.size()):
		var rsp: Dictionary = rubble_specs[ri]
		LowPolyMeshes.add_detail(
			alley_root, "Rubble_%d" % ri,
			LowPolyMeshes.beveled_block("mc_rub_%d" % ri, rsp["sz"], 0.08, Vector2(0.84, 0.86), Vector2(1.06, 1.04)),
			rubble_mat if (ri % 2 == 0) else castle_stone_mat, rsp["pos"], rsp["rot"]
		)

	# ── THE FOUR BOSS FORTRESSES TOWERING IN THE BACKGROUND BEYOND THE RUINED ALLEY ──
	var fort_root: Node3D = Node3D.new()
	fort_root.name = "DistantBossFortresses"
	add_child(fort_root)

	# 1. Far Left: Frostpeak Glacial Fortress (Cyan ice spires & beacon)
	var frost_stone: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.38, 0.54, 1.0), 0.15, 0.42)
	var frost_glow: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.46, 0.94, 1.0, 1.0), 0.1, 0.2, Color(0.40, 0.92, 1.0, 1.0), 2.8)
	var f_frost: Node3D = Node3D.new()
	f_frost.position = Vector3(-10.5, 0.0, -25.0)
	fort_root.add_child(f_frost)
	LowPolyMeshes.add_detail(f_frost, "Keep", LowPolyMeshes.beveled_block("f_fr_k", Vector3(4.6, 8.2, 4.2), 0.2), frost_stone, Vector3(0.0, 4.1, 0.0))
	LowPolyMeshes.add_detail(f_frost, "SpireC", LowPolyMeshes.crystal("f_fr_sc", 1.5, 7.6, 6), frost_stone, Vector3(0.0, 10.6, 0.0))
	LowPolyMeshes.add_detail(f_frost, "SpireL", LowPolyMeshes.crystal("f_fr_sl", 0.9, 5.2, 5), frost_glow, Vector3(-2.1, 7.4, 0.4), Vector3(0.0, 0.0, 12.0))
	LowPolyMeshes.add_detail(f_frost, "SpireR", LowPolyMeshes.crystal("f_fr_sr", 0.9, 5.0, 5), frost_glow, Vector3(2.1, 7.2, 0.4), Vector3(0.0, 0.0, -12.0))
	LowPolyMeshes.add_detail(f_frost, "Beacon", LowPolyMeshes.crystal("f_fr_b", 0.45, 2.6, 6), frost_glow, Vector3(0.0, 14.8, 0.0))

	# 2. Center-Left: Whispering Void Citadel (Obsidian gothic spire + floating violet Void Halo)
	var void_stone: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.18, 0.13, 0.28, 1.0), 0.22, 0.52)
	var void_glow: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.84, 0.36, 1.0, 1.0), 0.1, 0.2, Color(0.82, 0.32, 1.0, 1.0), 3.0)
	var f_void: Node3D = Node3D.new()
	f_void.position = Vector3(-3.2, 0.0, -28.0)
	fort_root.add_child(f_void)
	LowPolyMeshes.add_detail(f_void, "Base", LowPolyMeshes.beveled_block("f_vd_b", Vector3(5.2, 9.6, 4.8), 0.2), void_stone, Vector3(0.0, 4.8, 0.0))
	LowPolyMeshes.add_detail(f_void, "Tower", LowPolyMeshes.lathe("f_vd_t", [Vector3(2.1, 0.0, 1.0), Vector3(1.5, 6.8, 1.0), Vector3(0.3, 11.2, 1.0), Vector3(0.0, 12.6, 1.0)], 8), void_stone, Vector3(0.0, 8.2, 0.0))
	LowPolyMeshes.add_detail(f_void, "Win", LowPolyMeshes.beveled_block("f_vd_w", Vector3(0.8, 3.2, 0.4), 0.05), void_glow, Vector3(0.0, 7.6, 2.4))
	# Floating Void Halo ring above the citadel
	for hi in range(8):
		var ha: float = float(hi) * (TAU / 8.0)
		LowPolyMeshes.add_detail(f_void, "Halo_%d" % hi, LowPolyMeshes.beveled_block("f_vd_h", Vector3(0.95, 0.36, 0.36), 0.05), void_glow, Vector3(cos(ha) * 2.2, 17.4 + sin(ha) * 2.2, 0.0), Vector3(0.0, 0.0, rad_to_deg(ha) + 90.0))

	# 3. Center-Right: Obsidian Crucible Foundry (Volcanic basalt fortress + blazing magma chimney)
	var fire_stone: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.22, 0.16, 0.16, 1.0), 0.18, 0.65)
	var fire_glow: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.42, 0.12, 1.0), 0.0, 0.2, Color(1.0, 0.38, 0.08, 1.0), 3.2)
	var f_fire: Node3D = Node3D.new()
	f_fire.position = Vector3(3.8, 0.0, -27.0)
	fort_root.add_child(f_fire)
	LowPolyMeshes.add_detail(f_fire, "Bastion", LowPolyMeshes.beveled_block("f_fi_b", Vector3(5.8, 8.8, 4.6), 0.2), fire_stone, Vector3(0.0, 4.4, 0.0))
	LowPolyMeshes.add_detail(f_fire, "StackL", LowPolyMeshes.beveled_block("f_fi_sl", Vector3(1.5, 6.2, 1.5), 0.12), fire_stone, Vector3(-2.0, 10.6, 0.0))
	LowPolyMeshes.add_detail(f_fire, "StackR", LowPolyMeshes.beveled_block("f_fi_sr", Vector3(1.5, 6.8, 1.5), 0.12), fire_stone, Vector3(2.0, 10.9, 0.0))
	LowPolyMeshes.add_detail(f_fire, "LavaFall", LowPolyMeshes.beveled_block("f_fi_lv", Vector3(1.2, 7.2, 0.35), 0.05), fire_glow, Vector3(0.0, 4.8, 2.35))
	LowPolyMeshes.add_detail(f_fire, "FurnaceCrown", LowPolyMeshes.crystal("f_fi_cr", 1.1, 2.8, 6), fire_glow, Vector3(0.0, 10.4, 0.0))

	# 4. Far Right: Overgrown Briar Sanctum (Stepped temple ziggurat + glowing emerald briars)
	var briar_stone: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.20, 0.28, 0.22, 1.0), 0.05, 0.78)
	var briar_glow: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.32, 0.96, 0.44, 1.0), 0.05, 0.25, Color(0.28, 0.94, 0.42, 1.0), 2.6)
	var f_briar: Node3D = Node3D.new()
	f_briar.position = Vector3(11.0, 0.0, -24.5)
	fort_root.add_child(f_briar)
	LowPolyMeshes.add_detail(f_briar, "Tier1", LowPolyMeshes.beveled_block("f_br_1", Vector3(5.6, 4.2, 4.8), 0.18), briar_stone, Vector3(0.0, 2.1, 0.0))
	LowPolyMeshes.add_detail(f_briar, "Tier2", LowPolyMeshes.beveled_block("f_br_2", Vector3(4.0, 4.2, 3.6), 0.16), briar_stone, Vector3(0.0, 6.0, 0.0))
	LowPolyMeshes.add_detail(f_briar, "Crown", LowPolyMeshes.crystal("f_br_c", 1.35, 5.2, 6), briar_glow, Vector3(0.0, 10.4, 0.0))
	LowPolyMeshes.add_detail(f_briar, "Gate", LowPolyMeshes.beveled_block("f_br_g", Vector3(1.1, 2.8, 0.4), 0.05), briar_glow, Vector3(0.0, 3.4, 2.45))

	# Atmospheric distant fortress horizon light (keeps _cave_glow_light pulsing cleanly!)
	_cave_glow_light = OmniLight3D.new()
	_cave_glow_light.position = Vector3(0.0, 5.2, -16.0)
	_cave_glow_light.light_color = Color(0.86, 0.48, 1.0, 1.0)
	_cave_glow_light.light_energy = 2.4
	_cave_glow_light.omni_range = 24.0
	fort_root.add_child(_cave_glow_light)


func _build_campfire() -> void:
	var pit: Node3D = Node3D.new()
	pit.name = "Campfire"
	pit.position = Vector3(-1.85, 0.0, 1.25)
	add_child(pit)

	var ring_stone_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.32, 0.30, 0.29, 1.0), 0.05, 0.88)
	var log_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.14, 0.09, 1.0), 0.0, 0.92)
	var ember_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.36, 0.06, 1.0), 0.0, 0.4, Color(1.0, 0.38, 0.06, 1.0), 3.4
	)

	# Ring of 8 hearth stones
	for i in range(8):
		var ang: float = (TAU / 8.0) * float(i)
		LowPolyMeshes.add_detail(
			pit, "HearthStone_%d" % i,
			LowPolyMeshes.beveled_block("mc_hstone", Vector3(0.36, 0.24, 0.28), 0.06, Vector2(0.80, 0.82), Vector2(1.06, 1.06)),
			ring_stone_mat, Vector3(cos(ang) * 0.62, 0.10, sin(ang) * 0.62), Vector3(0.0, -rad_to_deg(ang), 0.0)
		)

	# Glowing coal bed & crossed firewood logs
	LowPolyMeshes.add_detail(
		pit, "EmberBed",
		LowPolyMeshes.lathe("mc_embers", [Vector3(0.46, 0.0, 0.85), Vector3(0.36, 0.14, 1.08), Vector3(0.0, 0.19, 1.12)], 7),
		ember_mat, Vector3(0.0, 0.02, 0.0)
	)
	for li in range(3):
		var ang: float = float(li) * 60.0 + 18.0
		LowPolyMeshes.add_detail(
			pit, "Log_%d" % li,
			LowPolyMeshes.lathe("mc_log", [Vector3(0.085, -0.46, 0.84), Vector3(0.085, 0.46, 1.02)], 6),
			log_mat, Vector3(0.0, 0.17, 0.0), Vector3(72.0, ang, 0.0)
		)

	# Stylized blazing fire + rising smoke wisps
	var fire_vfx: Node3D = ElementalVFX.attach_element_vfx(pit, "fire", 0.34, false, "MenuCampfireVFX")
	if fire_vfx:
		fire_vfx.position = Vector3(0.0, 0.28, 0.0)

	_fire_light = OmniLight3D.new()
	_fire_light.position = Vector3(0.0, 1.05, 0.0)
	_fire_light.light_color = Color(1.0, 0.62, 0.26, 1.0)
	_fire_light.light_energy = 2.0
	_fire_light.omni_range = 10.0
	_fire_light.shadow_enabled = false
	pit.add_child(_fire_light)


func _build_seated_hero() -> void:
	# Flat mossy boulder seat facing slightly toward the campfire & camera
	var seat_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.30, 0.31, 0.28, 1.0), 0.05, 0.86)
	LowPolyMeshes.add_detail(
		self, "HeroBoulderSeat",
		LowPolyMeshes.beveled_block("mc_seat_rock", Vector3(1.18, 0.62, 1.02), 0.14, Vector2(0.82, 0.84), Vector2(1.06, 1.06)),
		seat_mat, Vector3(0.18, 0.30, 0.45), Vector3(0.0, -24.0, 0.0)
	)

	_hero_root = Node3D.new()
	_hero_root.name = "SeatedHero"
	_hero_root.position = Vector3(0.16, 0.60, 0.52)
	_hero_root.rotation_degrees = Vector3(0.0, 152.0, 0.0) # Faces toward camera-left & campfire (-Z is hero forward!)
	add_child(_hero_root)

	_tunic_mat = LowPolyMeshes.make_mat(Color(0.20, 0.40, 0.72, 1.0), 0.08, 0.72)
	_cape_mat = LowPolyMeshes.make_mat(Color(0.62, 0.14, 0.18, 1.0), 0.05, 0.78)
	_crest_mat = LowPolyMeshes.make_mat(Color(0.75, 0.18, 0.22, 1.0), 0.15, 0.52)
	_visor_mat = LowPolyMeshes.make_mat(Color(1.0, 0.90, 0.50, 1.0), 0.0, 0.25, Color(1.0, 0.90, 0.50, 1.0), 2.2)
	_armor_plate_mat = LowPolyMeshes.make_mat(Color(0.64, 0.70, 0.80, 1.0), 0.72, 0.28)
	_armor_trim_mat = LowPolyMeshes.make_mat(Color(0.95, 0.78, 0.30, 1.0), 0.78, 0.26)
	var steel_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.60, 0.66, 0.76, 1.0), 0.74, 0.28)
	var dark_metal_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.18, 0.18, 0.22, 1.0), 0.50, 0.46)
	var leather_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.16, 0.11, 1.0), 0.08, 0.80)
	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.95, 0.78, 0.30, 1.0), 0.78, 0.26)

	# 1. Torso leaning slightly forward over the blade
	var torso: MeshInstance3D = LowPolyMeshes.add_detail(
		_hero_root, "Torso",
		LowPolyMeshes.lathe("mc_hero_torso", [
			Vector3(0.27, -0.34, 0.80),
			Vector3(0.23, -0.16, 0.88),
			Vector3(0.32, 0.12, 0.98),
			Vector3(0.36, 0.31, 1.06),
			Vector3(0.22, 0.38, 1.08),
		], 8, 1.08, 0.82, true, true, 0.0, PI / 8.0),
		_tunic_mat, Vector3(0.0, 0.42, 0.0), Vector3(-12.0, 0.0, 0.0)
	)
	_hero_torso = torso
	LowPolyMeshes.add_detail(
		torso, "Belt",
		LowPolyMeshes.lathe("mc_hero_belt", [Vector3(0.28, -0.06, 0.84), Vector3(0.30, 0.0, 1.0), Vector3(0.28, 0.06, 1.04)], 8, 1.08, 0.85),
		leather_mat, Vector3(0.0, -0.26, 0.0)
	)
	LowPolyMeshes.add_detail(
		torso, "Buckle",
		LowPolyMeshes.beveled_block("mc_hero_buckle", Vector3(0.17, 0.14, 0.08), 0.025),
		gold_mat, Vector3(0.0, -0.26, -0.25)
	)

	# Optional starter armor chest & pauldrons (shown when starter armor is equipped!)
	_armor_plate_nodes.clear()
	var chest_plate: MeshInstance3D = LowPolyMeshes.add_detail(
		torso, "ArmorChest",
		LowPolyMeshes.beveled_block("mc_armor_chest", Vector3(0.60, 0.46, 0.44), 0.07, Vector2(0.88, 0.90), Vector2(1.06, 1.04)),
		_armor_plate_mat, Vector3(0.0, 0.08, -0.02)
	)
	var pauldron_l: MeshInstance3D = LowPolyMeshes.add_detail(
		torso, "ArmorPauldronL",
		LowPolyMeshes.pauldron("mc_armor_pauldron", 0.27, 0.20, 0.32, 0.05),
		_armor_plate_mat, Vector3(-0.40, 0.25, 0.0), Vector3(0.0, 0.0, 16.0)
	)
	var pauldron_r: MeshInstance3D = LowPolyMeshes.add_detail(
		torso, "ArmorPauldronR",
		LowPolyMeshes.pauldron("mc_armor_pauldron", 0.27, 0.20, 0.32, 0.05),
		_armor_plate_mat, Vector3(0.40, 0.25, 0.0), Vector3(0.0, 180.0, -16.0)
	)
	var sigil: MeshInstance3D = LowPolyMeshes.add_detail(
		chest_plate, "ArmorSigil",
		LowPolyMeshes.crystal("mc_armor_sigil", 0.11, 0.22, 4),
		_armor_trim_mat, Vector3(0.0, 0.04, -0.22)
	)
	_armor_plate_nodes = [chest_plate, pauldron_l, pauldron_r, sigil]

	# 2. Flowing Cape draped over the boulder behind the hero
	_hero_cape = Node3D.new()
	_hero_cape.position = Vector3(0.0, 0.30, 0.24)
	_hero_cape.rotation_degrees = Vector3(-20.0, 0.0, 0.0)
	torso.add_child(_hero_cape)
	LowPolyMeshes.add_detail(
		_hero_cape, "CapeMesh",
		LowPolyMeshes.cape("mc_hero_cape", 0.52, 0.78, 0.92, 0.055, 0.10, 0.10),
		_cape_mat, Vector3(0.0, -0.44, 0.06)
	)

	# 3. Expressive Hero Head Rig (Neck bridge + Face + Eyes + Hair + Class Headgear)
	_hero_head = Node3D.new()
	_hero_head.position = Vector3(0.0, 0.58, -0.02)
	_hero_head.rotation_degrees = Vector3(-18.0, -8.0, 0.0)
	torso.add_child(_hero_head)
	_hero_head_rig = HeroLookBuilder.build_head_rig(_hero_head, "HeroHeadRig")

	# Pelvis & Shoulder Socket Balls so seated torso connects seamlessly into hips & arms
	LowPolyMeshes.add_detail(
		torso, "PelvisBridge",
		LowPolyMeshes.beveled_block("mc_hero_pelvis", Vector3(0.48, 0.18, 0.36), 0.05),
		leather_mat, Vector3(0.0, -0.34, 0.0)
	)
	var sh_ball_mesh: SphereMesh = SphereMesh.new()
	sh_ball_mesh.radius = 0.115
	sh_ball_mesh.height = 0.23
	sh_ball_mesh.radial_segments = 10
	sh_ball_mesh.rings = 6
	for sh_side in [-1.0, 1.0]:
		var sh_mi: MeshInstance3D = MeshInstance3D.new()
		sh_mi.name = "ShoulderBall_%s" % ("L" if sh_side < 0.0 else "R")
		sh_mi.mesh = sh_ball_mesh
		sh_mi.set_surface_override_material(0, steel_mat)
		sh_mi.position = Vector3(sh_side * 0.35, 0.22, -0.04)
		torso.add_child(sh_mi)

	# 4. Seated legs with connected hip, knee, and ankle joints + boots attached to shins
	var leg_joint_mesh: SphereMesh = SphereMesh.new()
	leg_joint_mesh.radius = 0.115
	leg_joint_mesh.height = 0.23
	leg_joint_mesh.radial_segments = 10
	leg_joint_mesh.rings = 6
	for side_sign in [-1.0, 1.0]:
		var side_tag: String = "L" if side_sign < 0.0 else "R"
		var hip_ball: MeshInstance3D = MeshInstance3D.new()
		hip_ball.name = "HipBall_%s" % side_tag
		hip_ball.mesh = leg_joint_mesh
		hip_ball.set_surface_override_material(0, leather_mat)
		hip_ball.position = Vector3(side_sign * 0.18, 0.08, -0.04)
		_hero_root.add_child(hip_ball)

		var thigh: MeshInstance3D = LowPolyMeshes.add_detail(
			_hero_root, "Thigh_%s" % side_tag,
			LowPolyMeshes.lathe("mc_hero_thigh", [Vector3(0.11, -0.24, 0.84), Vector3(0.125, 0.24, 1.02)], 6),
			leather_mat, Vector3(side_sign * 0.20, 0.08, -0.22), Vector3(84.0, side_sign * 14.0, 0.0)
		)
		var knee_ball: MeshInstance3D = MeshInstance3D.new()
		knee_ball.name = "KneeBall_%s" % side_tag
		knee_ball.mesh = leg_joint_mesh
		knee_ball.set_surface_override_material(0, steel_mat)
		knee_ball.position = Vector3(0.0, -0.23, 0.02)
		thigh.add_child(knee_ball)

		var shin: MeshInstance3D = LowPolyMeshes.add_detail(
			thigh, "Shin",
			LowPolyMeshes.lathe("mc_hero_shin", [Vector3(0.095, -0.25, 0.82), Vector3(0.108, 0.25, 1.02)], 6),
			steel_mat, Vector3(0.0, -0.25, 0.23), Vector3(-76.0, 0.0, 0.0)
		)
		LowPolyMeshes.add_detail(
			shin, "Boot_%s" % side_tag,
			LowPolyMeshes.beveled_block("mc_hero_boot", Vector3(0.19, 0.15, 0.32), 0.03),
			dark_metal_mat, Vector3(0.0, -0.27, -0.05), Vector3(-8.0, 0.0, 0.0)
		)

	# 5. Broadsword resting across the hero's lap/knees
	_sword_root = Node3D.new()
	_sword_root.name = "LapSword"
	_sword_root.position = Vector3(0.32, 0.22, -0.44)
	_sword_root.rotation_degrees = Vector3(12.0, 6.0, 74.0) # Blade lies horizontally across the lap pointing left!
	_hero_root.add_child(_sword_root)

	var blade_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.84, 0.89, 0.96, 1.0), 0.88, 0.18)
	LowPolyMeshes.add_detail(
		_sword_root, "Grip",
		LowPolyMeshes.lathe("mc_sw_grip", [Vector3(0.042, -0.18, 0.85), Vector3(0.042, 0.02, 1.02)], 6),
		leather_mat, Vector3.ZERO
	)
	LowPolyMeshes.add_detail(
		_sword_root, "Guard",
		LowPolyMeshes.beveled_block("mc_sw_guard", Vector3(0.36, 0.075, 0.10), 0.02),
		gold_mat, Vector3(0.0, 0.05, 0.0)
	)
	_sword_blade_mesh = LowPolyMeshes.add_detail(
		_sword_root, "Blade",
		LowPolyMeshes.sword_blade("mc_sw_blade", 1.12, 0.13, 0.042),
		blade_mat, Vector3(0.0, 0.62, 0.0), Vector3(90.0, 0.0, 0.0)
	)

	# 6. Articulated 2-bone Right & Left Arms (upper arm + elbow + forearm + gauntlet)
	# Driven by analytical IK in _update_arm_ik() so the right hand stays locked onto the
	# sword hilt and the left hand stays locked onto the whetstone throughout the stroke!
	var upper_arm_mesh: ArrayMesh = LowPolyMeshes.lathe(
		"mc_hero_upper_arm",
		[Vector3(0.095, 0.0, 1.02), Vector3(0.082, ARM_UPPER_LEN, 0.88)],
		6
	)
	var forearm_mesh: ArrayMesh = LowPolyMeshes.lathe(
		"mc_hero_forearm",
		[Vector3(0.082, 0.0, 0.96), Vector3(0.070, ARM_LOWER_LEN, 0.86)],
		6
	)
	var elbow_mesh: ArrayMesh = LowPolyMeshes.beveled_block("mc_hero_elbow", Vector3(0.15, 0.15, 0.15), 0.04)
	var gauntlet_mesh: ArrayMesh = LowPolyMeshes.beveled_block("mc_hero_gauntlet", Vector3(0.135, 0.125, 0.15), 0.03)

	_right_upper_arm = Node3D.new()
	_right_upper_arm.name = "RightUpperArm"
	_hero_root.add_child(_right_upper_arm)
	LowPolyMeshes.add_detail(_right_upper_arm, "Mesh", upper_arm_mesh, steel_mat, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0))

	_right_forearm = Node3D.new()
	_right_forearm.name = "RightForearm"
	_hero_root.add_child(_right_forearm)
	LowPolyMeshes.add_detail(_right_forearm, "Elbow", elbow_mesh, dark_metal_mat, Vector3.ZERO)
	LowPolyMeshes.add_detail(_right_forearm, "Mesh", forearm_mesh, steel_mat, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0))

	_right_hand = Node3D.new()
	_right_hand.name = "RightHand"
	_hero_root.add_child(_right_hand)
	LowPolyMeshes.add_detail(_right_hand, "Gauntlet", gauntlet_mesh, dark_metal_mat, Vector3.ZERO)

	_left_upper_arm = Node3D.new()
	_left_upper_arm.name = "LeftUpperArm"
	_hero_root.add_child(_left_upper_arm)
	LowPolyMeshes.add_detail(_left_upper_arm, "Mesh", upper_arm_mesh, steel_mat, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0))

	_left_forearm = Node3D.new()
	_left_forearm.name = "LeftForearm"
	_hero_root.add_child(_left_forearm)
	LowPolyMeshes.add_detail(_left_forearm, "Elbow", elbow_mesh, dark_metal_mat, Vector3.ZERO)
	LowPolyMeshes.add_detail(_left_forearm, "Mesh", forearm_mesh, steel_mat, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0))

	_left_hand = Node3D.new()
	_left_hand.name = "LeftHand"
	_hero_root.add_child(_left_hand)
	LowPolyMeshes.add_detail(_left_hand, "Gauntlet", gauntlet_mesh, dark_metal_mat, Vector3.ZERO)

	# Faceted Whetstone sliding directly along the sword blade edge
	_whetstone_node = Node3D.new()
	_whetstone_node.name = "Whetstone"
	_hero_root.add_child(_whetstone_node)
	var whet_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.34, 0.35, 0.39, 1.0), 0.12, 0.82)
	LowPolyMeshes.add_detail(
		_whetstone_node, "StoneMesh",
		LowPolyMeshes.beveled_block("mc_whetstone", Vector3(0.18, 0.065, 0.095), 0.015),
		whet_mat, Vector3.ZERO, Vector3(0.0, 0.0, 0.0)
	)

	# 7. Bright golden-white sharpening sparks emitter tracking the whetstone contact point!
	_spark_particles = CPUParticles3D.new()
	_spark_particles.name = "SharpenSparks"
	_spark_particles.amount = 22
	_spark_particles.lifetime = 0.36
	_spark_particles.explosiveness = 0.18
	_spark_particles.randomness = 0.45
	_spark_particles.emitting = false
	_spark_particles.direction = Vector3(-0.7, 0.85, -0.55)
	_spark_particles.spread = 36.0
	_spark_particles.initial_velocity_min = 1.6
	_spark_particles.initial_velocity_max = 3.4
	_spark_particles.gravity = Vector3(0.0, -6.5, 0.0)
	_spark_particles.scale_amount_min = 0.03
	_spark_particles.scale_amount_max = 0.065

	var spark_box: BoxMesh = BoxMesh.new()
	spark_box.size = Vector3(0.06, 0.06, 0.14)
	var spark_mat: StandardMaterial3D = StandardMaterial3D.new()
	spark_mat.albedo_color = Color(1.0, 0.94, 0.55, 1.0)
	spark_mat.emission_enabled = true
	spark_mat.emission = Color(1.0, 0.76, 0.22, 1.0)
	spark_mat.emission_energy_multiplier = 4.2
	spark_box.material = spark_mat
	_spark_particles.mesh = spark_box
	_whetstone_node.add_child(_spark_particles)

	_spark_light = OmniLight3D.new()
	_spark_light.light_color = Color(1.0, 0.82, 0.32, 1.0)
	_spark_light.light_energy = 0.0
	_spark_light.omni_range = 3.2
	_whetstone_node.add_child(_spark_light)

	# 8. Hero Aura Light matching cosmetics shop
	_hero_aura_light = OmniLight3D.new()
	_hero_aura_light.position = Vector3(0.0, 0.85, -0.35)
	_hero_aura_light.omni_range = 5.5
	_hero_root.add_child(_hero_aura_light)

	_update_arm_ik(0.0, true)


func _solve_two_bone_arm(
	upper_node: Node3D,
	forearm_node: Node3D,
	hand_node: Node3D,
	shoulder_pos: Vector3,
	target_pos: Vector3,
	pole_dir: Vector3,
	hand_basis: Basis
) -> void:
	if upper_node == null or forearm_node == null or hand_node == null:
		return
	var d_vec: Vector3 = target_pos - shoulder_pos
	var raw_dist: float = d_vec.length()
	if raw_dist < 0.001:
		return
	var dir: Vector3 = d_vec / raw_dist
	var max_reach: float = ARM_UPPER_LEN + ARM_LOWER_LEN - 0.004
	var dist: float = clampf(raw_dist, 0.08, max_reach)
	var clamped_target: Vector3 = shoulder_pos + dir * dist

	var cos_a: float = clampf(
		(ARM_UPPER_LEN * ARM_UPPER_LEN + dist * dist - ARM_LOWER_LEN * ARM_LOWER_LEN) / (2.0 * ARM_UPPER_LEN * dist),
		-1.0,
		1.0
	)
	var sin_a: float = sqrt(maxf(0.0, 1.0 - cos_a * cos_a))
	var bend_dir: Vector3 = pole_dir - dir * pole_dir.dot(dir)
	if bend_dir.length_squared() < 1e-5:
		bend_dir = Vector3.BACK.cross(dir)
		if bend_dir.length_squared() < 1e-5:
			bend_dir = Vector3.RIGHT
	bend_dir = bend_dir.normalized()

	var elbow_pos: Vector3 = shoulder_pos + dir * (ARM_UPPER_LEN * cos_a) + bend_dir * (ARM_UPPER_LEN * sin_a)

	var upper_dir: Vector3 = (elbow_pos - shoulder_pos).normalized()
	var upper_up: Vector3 = Vector3.UP if absf(upper_dir.dot(Vector3.UP)) < 0.96 else Vector3.BACK
	upper_node.position = shoulder_pos
	upper_node.basis = Basis.looking_at(upper_dir, upper_up)

	var lower_dir: Vector3 = (clamped_target - elbow_pos).normalized()
	var lower_up: Vector3 = Vector3.UP if absf(lower_dir.dot(Vector3.UP)) < 0.96 else Vector3.BACK
	forearm_node.position = elbow_pos
	forearm_node.basis = Basis.looking_at(lower_dir, lower_up)

	hand_node.position = clamped_target
	hand_node.basis = hand_basis


func _update_arm_ik(stroke_t: float, is_scraping: bool) -> void:
	if _hero_torso == null or _sword_root == null or _whetstone_node == null:
		return

	# Position whetstone directly along the sword blade's top cutting edge
	var blade_y: float = lerpf(0.28, 0.94, stroke_t)
	var lift: float = 0.0 if is_scraping else 0.055
	_whetstone_node.position = _sword_root.transform * Vector3(0.085 + lift, blade_y, -0.015)
	_whetstone_node.basis = _sword_root.basis * Basis.from_euler(Vector3(0.18, 0.08, -0.22))

	# Compute shoulder sockets in _hero_root local space
	var r_shoulder: Vector3 = _hero_torso.transform * Vector3(0.35, 0.22, -0.04)
	var l_shoulder: Vector3 = _hero_torso.transform * Vector3(-0.35, 0.22, -0.04)

	# Right hand grips the sword hilt; left hand grips the top/back of the whetstone
	var r_target: Vector3 = _sword_root.transform * Vector3(0.0, -0.08, 0.0)
	var l_target: Vector3 = _whetstone_node.transform * Vector3(0.045, 0.01, 0.025)

	_solve_two_bone_arm(
		_right_upper_arm, _right_forearm, _right_hand,
		r_shoulder, r_target, Vector3(0.62, -0.14, 0.77).normalized(),
		_sword_root.basis
	)
	_solve_two_bone_arm(
		_left_upper_arm, _left_forearm, _left_hand,
		l_shoulder, l_target, Vector3(-0.68, -0.08, 0.73).normalized(),
		_whetstone_node.basis
	)


func refresh_hero_look() -> void:
	var cape_cfg: Dictionary = GameState.get_cape_cosmetic()
	var aura_cfg: Dictionary = GameState.get_aura_cosmetic()
	var appearance: Dictionary = GameState.get_hero_appearance()

	if _tunic_mat:
		_tunic_mat.albedo_color = cape_cfg["tunic_color"]
	if _cape_mat:
		_cape_mat.albedo_color = cape_cfg["cape_color"]
	if _crest_mat:
		var c_col: Color = cape_cfg["crest_color"]
		_crest_mat.albedo_color = c_col
		_crest_mat.emission_enabled = str(cape_cfg["id"]) != "crimson_royal"
		_crest_mat.emission = c_col
		_crest_mat.emission_energy_multiplier = 0.95
	if _visor_mat:
		var v_col: Color = aura_cfg["visor_color"]
		_visor_mat.albedo_color = v_col
		_visor_mat.emission = v_col
		_visor_mat.emission_energy_multiplier = 2.4
	if _hero_aura_light:
		_hero_aura_light.light_color = aura_cfg["light_color"]
		_hero_aura_light.light_energy = float(aura_cfg["light_energy"]) * 1.1

	HeroLookBuilder.apply_look(_hero_head_rig, cape_cfg, aura_cfg, appearance)

	# Show armor plates if any starter armor is currently enabled
	var armor_def: Dictionary = {}
	for starter in GameState.get_active_starter_entries():
		var def: Dictionary = InventoryComponent.get_item_def(str(starter["item_id"]))
		if str(def.get("type", "")) == "armor":
			armor_def = def
	var has_armor: bool = not armor_def.is_empty()
	for node in _armor_plate_nodes:
		if is_instance_valid(node) and node is Node3D:
			(node as Node3D).visible = has_armor
	if has_armor:
		if _armor_plate_mat:
			_armor_plate_mat.albedo_color = armor_def.get("color", Color(0.66, 0.74, 0.84, 1.0))
		if _armor_trim_mat:
			var tc: Color = armor_def.get("trim_color", Color(1.0, 0.82, 0.25, 1.0))
			_armor_trim_mat.albedo_color = tc
			_armor_trim_mat.emission_enabled = true
			_armor_trim_mat.emission = tc
			_armor_trim_mat.emission_energy_multiplier = 1.0


func _process(delta: float) -> void:
	_time += delta

	# Gentle atmospheric camera drift
	if _cam:
		_cam.position = _cam_base_pos + Vector3(sin(_time * 0.32) * 0.18, sin(_time * 0.48) * 0.08, cos(_time * 0.26) * 0.12)
		_cam.look_at(_cam_look_at, Vector3.UP)

	# Warm crackling firelight & cave crystal breathing
	if _fire_light:
		var flicker: float = sin(_time * 8.4) * 0.22 + sin(_time * 15.2) * 0.14
		_fire_light.light_energy = 2.0 + flicker
	if _cave_glow_light:
		_cave_glow_light.light_energy = 2.2 + sin(_time * 1.8) * 0.35

	# Hero sword sharpening loop: 1.45s cycle (0.0..0.52 = brisk scrape down blade emitting sparks, 0.52..1.0 = smooth reset)
	_stroke_cycle = fmod(_stroke_cycle + delta * 0.68, 1.0)
	var is_scraping: bool = _stroke_cycle < 0.54
	var stroke_t: float = 0.0
	if is_scraping:
		var u: float = _stroke_cycle / 0.54
		stroke_t = u * u * (3.0 - 2.0 * u)
	else:
		var u: float = (_stroke_cycle - 0.54) / 0.46
		stroke_t = 1.0 - (u * u * (3.0 - 2.0 * u))

	# Move whetstone smoothly along the horizontal sword blade & solve 2-bone arm IK
	_update_arm_ik(stroke_t, is_scraping)
	if _hero_head:
		_hero_head.rotation_degrees = Vector3(
			-18.0 + sin(_time * 1.4) * 2.0,
			lerpf(-14.0, 12.0, stroke_t),
			sin(_time * 0.9) * 2.5
		)
	if _hero_cape:
		_hero_cape.rotation_degrees.x = -20.0 + sin(_time * 2.2) * 3.5

	# Sparks fly brightly during the middle of the forward scrape stroke!
	var spark_active: bool = is_scraping and _stroke_cycle > 0.08 and _stroke_cycle < 0.48
	if _spark_particles:
		_spark_particles.emitting = spark_active
	if _spark_light:
		_spark_light.light_energy = 2.6 + sin(_time * 42.0) * 0.8 if spark_active else lerpf(_spark_light.light_energy, 0.0, 14.0 * delta)
