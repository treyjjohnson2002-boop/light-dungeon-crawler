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
	refresh_hero_look()
	GameState.visual_settings_changed.connect(_apply_brightness)


func _apply_brightness() -> void:
	GameState.apply_brightness_to_environment(_env, 1.12, 0.56)


func _build_environment() -> void:
	var world_env: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.035, 0.045, 0.082, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.24, 0.30, 0.44, 1.0)
	env.ambient_light_energy = 0.56
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.glow_enabled = true
	env.glow_intensity = 0.72
	env.glow_strength = 1.05
	env.glow_bloom = 0.28
	env.fog_enabled = true
	env.fog_light_color = Color(0.07, 0.09, 0.14, 1.0)
	env.fog_density = 0.022
	_env = env
	_apply_brightness()
	world_env.environment = env
	add_child(world_env)

	# Cool silver-blue moonlight rim light
	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.light_color = Color(0.68, 0.80, 1.0, 1.0)
	moon.light_energy = 0.65
	moon.shadow_enabled = true
	moon.shadow_blur = 1.8
	moon.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	add_child(moon)

	# Camera positioned so the Hero + Cave Mouth + Fire sit nicely on the left half of the screen
	_cam = Camera3D.new()
	_cam.current = true
	_cam.fov = 52.0
	add_child(_cam)
	_cam.position = _cam_base_pos
	_cam.look_at(_cam_look_at, Vector3.UP)


func _build_cave_terrain() -> void:
	var stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.32, 0.30, 0.28, 1.0)
	stone_mat.roughness = 0.88
	DungeonTextures.apply_wall_texture(stone_mat, 0.44, "cave")

	var dark_stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	dark_stone_mat.albedo_color = Color(0.18, 0.17, 0.19, 1.0)
	dark_stone_mat.roughness = 0.92
	DungeonTextures.apply_wall_texture(dark_stone_mat, 0.40, "cave")

	var ground_mat: StandardMaterial3D = StandardMaterial3D.new()
	ground_mat.albedo_color = Color(0.22, 0.25, 0.20, 1.0)
	ground_mat.roughness = 0.94
	DungeonTextures.apply_floor_texture(ground_mat, "cave")

	# Rocky mossy clearing floor
	var ground_box: BoxMesh = BoxMesh.new()
	ground_box.size = Vector3(26.0, 0.6, 20.0)
	ground_box.material = ground_mat
	var ground_mi: MeshInstance3D = MeshInstance3D.new()
	ground_mi.mesh = ground_box
	ground_mi.position = Vector3(0.0, -0.3, 1.5)
	add_child(ground_mi)

	# Worn flat flagstone approach path leading into the cave mouth
	var slab_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.30, 0.29, 0.27, 1.0), 0.04, 0.86)
	var slab_specs: Array = [
		{"pos": Vector3(-0.3, 0.04, -0.4), "sz": Vector3(1.8, 0.12, 1.2), "ry": 8.0},
		{"pos": Vector3(-0.6, 0.04, 1.1), "sz": Vector3(1.5, 0.10, 1.1), "ry": -12.0},
		{"pos": Vector3(0.7, 0.04, 1.7), "sz": Vector3(1.3, 0.10, 0.95), "ry": 18.0},
	]
	for i in range(slab_specs.size()):
		var sp: Dictionary = slab_specs[i]
		LowPolyMeshes.add_detail(
			self, "PathSlab_%d" % i,
			LowPolyMeshes.beveled_block("mc_slab_%d" % i, sp["sz"], 0.03, Vector2(0.88, 0.88), Vector2(1.04, 1.04)),
			slab_mat, sp["pos"], Vector3(0.0, float(sp["ry"]), 0.0)
		)

	# Massive sculpted rocky hillside & Cave Mouth archway centered at x = -0.35, z = -3.4
	var cave_root: Node3D = Node3D.new()
	cave_root.name = "CaveMouth"
	cave_root.position = Vector3(-0.35, 0.0, -3.4)
	add_child(cave_root)

	# Dark cave interior tunnel behind the arch
	var void_mat: StandardMaterial3D = StandardMaterial3D.new()
	void_mat.albedo_color = Color(0.02, 0.025, 0.04, 1.0)
	void_mat.roughness = 1.0
	var tunnel_back: BoxMesh = BoxMesh.new()
	tunnel_back.size = Vector3(5.6, 4.8, 4.5)
	tunnel_back.material = void_mat
	var tunnel_mi: MeshInstance3D = MeshInstance3D.new()
	tunnel_mi.mesh = tunnel_back
	tunnel_mi.position = Vector3(0.0, 2.2, -2.2)
	cave_root.add_child(tunnel_mi)

	# Left & Right rocky arch pillars + massive overhanging cliff crags
	var crag_specs: Array = [
		{"key": "mc_pillar_l", "pos": Vector3(-2.65, 2.0, 0.0), "sz": Vector3(2.4, 4.4, 3.0), "rot": Vector3(0.0, 12.0, -6.0), "mat": stone_mat},
		{"key": "mc_pillar_r", "pos": Vector3(2.65, 2.1, 0.1), "sz": Vector3(2.5, 4.6, 3.0), "rot": Vector3(0.0, -14.0, 7.0), "mat": stone_mat},
		{"key": "mc_brow_c", "pos": Vector3(0.0, 4.35, 0.25), "sz": Vector3(5.4, 1.75, 2.9), "rot": Vector3(6.0, 2.0, -2.0), "mat": stone_mat},
		{"key": "mc_cliff_l", "pos": Vector3(-5.2, 2.9, -0.7), "sz": Vector3(4.6, 6.2, 4.2), "rot": Vector3(-4.0, 20.0, -8.0), "mat": dark_stone_mat},
		{"key": "mc_cliff_r", "pos": Vector3(5.3, 3.0, -0.5), "sz": Vector3(4.8, 6.4, 4.2), "rot": Vector3(-3.0, -18.0, 9.0), "mat": dark_stone_mat},
		{"key": "mc_crown", "pos": Vector3(0.2, 5.75, -0.8), "sz": Vector3(8.6, 2.6, 4.4), "rot": Vector3(4.0, -5.0, 1.5), "mat": dark_stone_mat},
		{"key": "mc_shoulder_l", "pos": Vector3(-3.8, 0.9, 1.75), "sz": Vector3(2.2, 1.8, 2.0), "rot": Vector3(0.0, 28.0, 0.0), "mat": stone_mat},
		{"key": "mc_shoulder_r", "pos": Vector3(3.9, 1.0, 1.85), "sz": Vector3(2.4, 2.0, 2.1), "rot": Vector3(0.0, -24.0, 0.0), "mat": stone_mat},
	]
	for sp in crag_specs:
		var m: ArrayMesh = LowPolyMeshes.beveled_block(sp["key"], sp["sz"], 0.32, Vector2(0.76, 0.80), Vector2(1.08, 1.08))
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = m
		mi.set_surface_override_material(0, sp["mat"])
		mi.position = sp["pos"]
		mi.rotation_degrees = sp["rot"]
		cave_root.add_child(mi)

	# Hanging stalactite teeth across the cave mouth arch
	var stal_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.23, 0.25, 1.0), 0.05, 0.88)
	var stal_x: Array = [-1.45, -0.68, 0.18, 0.95, 1.55]
	var stal_h: Array = [0.95, 0.68, 1.05, 0.72, 0.88]
	for i in range(stal_x.size()):
		LowPolyMeshes.add_detail(
			cave_root, "Stalactite_%d" % i,
			LowPolyMeshes.crystal("mc_stal_%d" % i, 0.18, stal_h[i], 5),
			stal_mat, Vector3(stal_x[i], 3.45 - stal_h[i] * 0.35, 1.15), Vector3(180.0, float(i) * 32.0, 0.0)
		)

	# Eerie cyan-teal bioluminescent dungeon crystals peeking from inside the cave
	var crys_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.38, 0.88, 1.0, 1.0), 0.15, 0.22, Color(0.28, 0.82, 1.0, 1.0), 2.4
	)
	var crys_specs: Array = [
		{"pos": Vector3(-1.45, 0.42, -0.55), "rot": Vector3(10.0, 22.0, -18.0), "sc": Vector3.ONE * 1.1},
		{"pos": Vector3(-1.22, 0.28, -0.32), "rot": Vector3(-8.0, -15.0, -28.0), "sc": Vector3.ONE * 0.72},
		{"pos": Vector3(1.52, 0.45, -0.68), "rot": Vector3(12.0, -18.0, 20.0), "sc": Vector3.ONE * 1.05},
	]
	for i in range(crys_specs.size()):
		var cs: Dictionary = crys_specs[i]
		LowPolyMeshes.add_detail(
			cave_root, "CaveCrystal_%d" % i,
			LowPolyMeshes.crystal("mc_crys", 0.16, 0.76, 5),
			crys_mat, cs["pos"], cs["rot"], cs["sc"]
		)

	_cave_glow_light = OmniLight3D.new()
	_cave_glow_light.position = Vector3(0.0, 1.6, -0.8)
	_cave_glow_light.light_color = Color(0.32, 0.76, 1.0, 1.0)
	_cave_glow_light.light_energy = 2.4
	_cave_glow_light.omni_range = 8.5
	cave_root.add_child(_cave_glow_light)

	# Stylized dark pine trees flanking the outer cliff edges
	var trunk_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.16, 0.11, 1.0), 0.0, 0.90)
	var pine_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.11, 0.22, 0.16, 1.0), 0.0, 0.85)
	var tree_positions: Array = [Vector3(-5.0, 0.0, 0.2), Vector3(-6.2, 0.0, -2.0), Vector3(4.8, 0.0, -0.8)]
	for ti in range(tree_positions.size()):
		var t_root: Node3D = Node3D.new()
		t_root.position = tree_positions[ti]
		add_child(t_root)
		LowPolyMeshes.add_detail(
			t_root, "Trunk",
			LowPolyMeshes.lathe("mc_trunk", [Vector3(0.22, 0.0, 0.76), Vector3(0.14, 1.4, 0.96)], 6),
			trunk_mat, Vector3.ZERO
		)
		for tier in range(3):
			var r_cone: float = 1.25 - float(tier) * 0.28
			var y_cone: float = 1.35 + float(tier) * 0.92
			LowPolyMeshes.add_detail(
				t_root, "Foliage_%d" % tier,
				LowPolyMeshes.lathe("mc_pine_%d" % tier, [Vector3(r_cone, 0.0, 0.78), Vector3(0.0, 1.45, 1.08)], 6),
				pine_mat, Vector3(0.0, y_cone, 0.0), Vector3(0.0, float(tier) * 28.0, 0.0)
			)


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
	_fire_light.light_color = Color(1.0, 0.56, 0.20, 1.0)
	_fire_light.light_energy = 4.2
	_fire_light.omni_range = 12.0
	_fire_light.shadow_enabled = true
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

	# 3. Knight Greathelm looking down at the sword blade
	_hero_head = Node3D.new()
	_hero_head.position = Vector3(0.0, 0.62, -0.04)
	_hero_head.rotation_degrees = Vector3(-18.0, -8.0, 0.0)
	torso.add_child(_hero_head)
	LowPolyMeshes.add_detail(
		_hero_head, "Helm",
		LowPolyMeshes.lathe("mc_hero_helm", [
			Vector3(0.19, -0.24, 0.78),
			Vector3(0.25, -0.14, 0.90),
			Vector3(0.28, 0.04, 1.00),
			Vector3(0.26, 0.20, 1.06),
			Vector3(0.15, 0.28, 1.10),
			Vector3(0.0, 0.31, 1.12),
		], 8, 0.96, 1.06, false, true, 0.0, PI / 8.0),
		steel_mat, Vector3.ZERO
	)
	LowPolyMeshes.add_detail(
		_hero_head, "Crest",
		LowPolyMeshes.beveled_block("mc_hero_crest", Vector3(0.10, 0.24, 0.48), 0.03, Vector2(0.65, 1.08), Vector2(1.15, 0.82)),
		_crest_mat, Vector3(0.0, 0.28, 0.06)
	)
	LowPolyMeshes.add_detail(
		_hero_head, "VisorPlate",
		LowPolyMeshes.beveled_block("mc_visor_bg", Vector3(0.38, 0.13, 0.12), 0.02),
		dark_metal_mat, Vector3(0.0, 0.02, -0.22)
	)
	LowPolyMeshes.add_detail(
		_hero_head, "VisorGlow",
		LowPolyMeshes.beveled_block("mc_visor_glow", Vector3(0.30, 0.065, 0.14), 0.015),
		_visor_mat, Vector3(0.0, 0.02, -0.23)
	)

	# 4. Seated legs (thighs forward on boulder, shins angled down to boots planted on ground)
	for side_sign in [-1.0, 1.0]:
		var thigh: MeshInstance3D = LowPolyMeshes.add_detail(
			_hero_root, "Thigh_%s" % ("L" if side_sign < 0.0 else "R"),
			LowPolyMeshes.lathe("mc_hero_thigh", [Vector3(0.11, -0.22, 0.84), Vector3(0.125, 0.22, 1.02)], 6),
			leather_mat, Vector3(side_sign * 0.20, 0.08, -0.22), Vector3(84.0, side_sign * 14.0, 0.0)
		)
		LowPolyMeshes.add_detail(
			thigh, "Shin",
			LowPolyMeshes.lathe("mc_hero_shin", [Vector3(0.095, -0.24, 0.82), Vector3(0.105, 0.24, 1.02)], 6),
			steel_mat, Vector3(0.0, -0.26, 0.22), Vector3(-76.0, 0.0, 0.0)
		)
		LowPolyMeshes.add_detail(
			_hero_root, "Boot_%s" % ("L" if side_sign < 0.0 else "R"),
			LowPolyMeshes.beveled_block("mc_hero_boot", Vector3(0.19, 0.14, 0.32), 0.03),
			dark_metal_mat, Vector3(side_sign * 0.28, -0.52, -0.52), Vector3(0.0, side_sign * 14.0, 0.0)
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
		var flicker: float = sin(_time * 8.4) * 0.35 + sin(_time * 15.2) * 0.22
		_fire_light.light_energy = 4.2 + flicker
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
