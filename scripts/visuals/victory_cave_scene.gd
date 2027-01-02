class_name VictoryCaveScene
extends Node3D
## Live 3D Victory Screen diorama:
## Twilight cave mouth with a roaring stone fire pit where the victorious Hero
## drags an overflowing gilded Treasure Chest out of the cave mouth by rope,
## sets it down beside the fire pit, opens the treasure hoard, and raises their blade!

var _cam: Camera3D
var _cam_base_pos: Vector3 = Vector3(1.55, 2.55, 6.85)
var _cam_look_at: Vector3 = Vector3(1.05, 1.15, 0.35)

var _fire_light: OmniLight3D
var _cave_light: OmniLight3D
var _chest_glow_light: OmniLight3D

var _hero_root: Node3D
var _torso_pivot: Node3D
var _head_pivot: Node3D
var _cape_pivot: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _sword_on_back: Node3D
var _sword_in_hand: Node3D

var _chest_root: Node3D
var _chest_lid_pivot: Node3D
var _chest_sparkles: CPUParticles3D
var _drag_dust: CPUParticles3D
var _rope_l: MeshInstance3D
var _rope_r: MeshInstance3D

var _env: Environment = null
var _time: float = 0.0
var _walk_phase: float = 0.0


func _ready() -> void:
	_build_environment()
	_build_cave_and_clearing()
	_build_fire_pit()
	_build_hero()
	RealismPass.enhance_tree(_hero_root, 1.85, 0.0, "", "hero")
	_build_treasure_chest()
	RealismPass.enhance_prop(_chest_root)
	_update_choreography(0.0)
	GameState.visual_settings_changed.connect(_apply_brightness)


func _apply_brightness() -> void:
	GameState.apply_brightness_to_environment(_env, 1.08, 0.80)


func _build_environment() -> void:
	var world_env: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = RealismPass.create_dda_sky()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.38, 0.44, 1.0)
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.02
	env.glow_enabled = true
	env.glow_intensity = 0.28
	env.glow_strength = 0.64
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.25
	env.adjustment_enabled = true
	env.adjustment_brightness = 0.98
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 0.96
	env.fog_enabled = true
	env.fog_light_color = Color(0.34, 0.33, 0.36, 1.0)
	env.fog_density = 0.009
	RealismPass.configure_pc_ultra_environment(env, "outdoor_twilight")
	_env = env
	_apply_brightness()
	world_env.environment = env
	add_child(world_env)

	var moon: DirectionalLight3D = DirectionalLight3D.new()
	moon.light_color = Color(1.0, 0.90, 0.72, 1.0)
	moon.light_energy = 0.90
	moon.shadow_enabled = not GameState.is_mobile_platform()
	moon.shadow_blur = 2.0
	moon.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
	add_child(moon)

	_cam = Camera3D.new()
	_cam.current = true
	_cam.fov = 46.0
	add_child(_cam)
	_cam.position = _cam_base_pos
	_cam.look_at(_cam_look_at, Vector3.UP)


func _build_cave_and_clearing() -> void:
	var stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.88, 0.78, 0.64, 1.0)
	stone_mat.roughness = 0.68
	DungeonTextures.apply_wall_texture(stone_mat, 0.38, "fortress")

	var dark_stone_mat: StandardMaterial3D = StandardMaterial3D.new()
	dark_stone_mat.albedo_color = Color(0.74, 0.64, 0.56, 1.0)
	dark_stone_mat.roughness = 0.72
	DungeonTextures.apply_wall_texture(dark_stone_mat, 0.36, "cave")

	var ground_mat: StandardMaterial3D = CabinTextures.make_textured_mat(
		"meadow_grass", Color(0.40, 0.66, 0.24, 1.0), 0.32, 0.0, 0.78, 0.45
	)

	var ground_box: BoxMesh = BoxMesh.new()
	ground_box.size = Vector3(28.0, 0.6, 24.0)
	ground_box.material = ground_mat
	var ground_mi: MeshInstance3D = MeshInstance3D.new()
	ground_mi.mesh = ground_box
	ground_mi.position = Vector3(0.0, -0.3, 1.5)
	add_child(ground_mi)

	# Cave Mouth centered behind the clearing at x = -0.35, z = -3.8
	var cave_root: Node3D = Node3D.new()
	cave_root.name = "VictoryCaveMouth"
	cave_root.position = Vector3(-0.35, 0.0, -3.8)
	add_child(cave_root)

	var void_mat: StandardMaterial3D = StandardMaterial3D.new()
	void_mat.albedo_color = Color(0.02, 0.02, 0.04, 1.0)
	void_mat.roughness = 1.0
	var tunnel_box: BoxMesh = BoxMesh.new()
	tunnel_box.size = Vector3(6.0, 5.0, 5.0)
	tunnel_box.material = void_mat
	var tunnel_mi: MeshInstance3D = MeshInstance3D.new()
	tunnel_mi.mesh = tunnel_box
	tunnel_mi.position = Vector3(0.0, 2.3, -2.5)
	cave_root.add_child(tunnel_mi)

	var crags: Array = [
		{"key": "vc_pil_l", "pos": Vector3(-3.05, 2.0, 0.1), "sz": Vector3(3.4, 5.2, 3.8), "rot": Vector3(4.0, 18.0, -9.0), "mat": stone_mat, "seed": 701},
		{"key": "vc_pil_r", "pos": Vector3(3.05, 2.1, 0.15), "sz": Vector3(3.5, 5.4, 3.8), "rot": Vector3(-3.0, -16.0, 8.0), "mat": stone_mat, "seed": 719},
		{"key": "vc_brow", "pos": Vector3(0.0, 4.65, 0.25), "sz": Vector3(6.8, 2.35, 3.6), "rot": Vector3(7.0, 4.0, -3.0), "mat": stone_mat, "seed": 733},
		{"key": "vc_cliff_l", "pos": Vector3(-5.9, 2.9, -0.7), "sz": Vector3(5.8, 7.2, 5.2), "rot": Vector3(-5.0, 26.0, -10.0), "mat": dark_stone_mat, "seed": 751},
		{"key": "vc_cliff_r", "pos": Vector3(5.9, 3.0, -0.6), "sz": Vector3(6.0, 7.4, 5.2), "rot": Vector3(-4.0, -24.0, 11.0), "mat": dark_stone_mat, "seed": 769},
		{"key": "vc_crown", "pos": Vector3(0.1, 6.2, -0.8), "sz": Vector3(10.6, 3.6, 5.4), "rot": Vector3(5.0, -6.0, 2.5), "mat": dark_stone_mat, "seed": 787},
	]
	for sp in crags:
		var m: ArrayMesh = LowPolyMeshes.organic_rock(sp["key"], sp["sz"], int(sp["seed"]), 0.28, 12, 18, true)
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = m
		mi.set_surface_override_material(0, sp["mat"])
		mi.position = sp["pos"]
		mi.rotation_degrees = sp["rot"]
		cave_root.add_child(mi)

	# Stalactites framing the cave entrance
	var stal_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.25, 0.23, 0.26, 1.0), 0.05, 0.88)
	var stal_x: Array = [-1.6, -0.75, 0.15, 0.95, 1.65]
	var stal_h: Array = [0.95, 0.65, 1.05, 0.72, 0.88]
	for i in range(stal_x.size()):
		LowPolyMeshes.add_detail(
			cave_root, "VStal_%d" % i,
			LowPolyMeshes.crystal("vc_stal_%d" % i, 0.18, stal_h[i], 5),
			stal_mat, Vector3(stal_x[i], 3.55 - stal_h[i] * 0.34, 1.15), Vector3(180.0, float(i) * 35.0, 0.0)
		)

	# Soft sunset-gold + crystal gleam from the conquered cave
	_cave_light = OmniLight3D.new()
	_cave_light.position = Vector3(0.0, 1.8, -0.8)
	_cave_light.light_color = Color(0.45, 0.78, 1.0, 1.0)
	_cave_light.light_energy = 1.9
	_cave_light.omni_range = 8.5
	cave_root.add_child(_cave_light)

	# Pine trees framing the rocky clearing
	var trunk_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.16, 0.11, 1.0), 0.0, 0.90)
	var pine_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.11, 0.23, 0.16, 1.0), 0.0, 0.85)
	for ti in range(3):
		var pos_list: Array = [Vector3(-5.2, 0.0, 0.6), Vector3(-6.4, 0.0, -1.8), Vector3(5.2, 0.0, -0.5)]
		var tr: Node3D = Node3D.new()
		tr.position = pos_list[ti]
		add_child(tr)
		LowPolyMeshes.add_detail(
			tr, "Trunk",
			LowPolyMeshes.lathe("vc_trunk", [Vector3(0.22, 0.0, 0.76), Vector3(0.14, 1.4, 0.96)], 6),
			trunk_mat, Vector3.ZERO
		)
		for tier in range(3):
			var rc: float = 1.28 - float(tier) * 0.28
			LowPolyMeshes.add_detail(
				tr, "Leaf_%d" % tier,
				LowPolyMeshes.lathe("vc_pine_%d" % tier, [Vector3(rc, 0.0, 0.78), Vector3(0.0, 1.48, 1.08)], 6),
				pine_mat, Vector3(0.0, 1.35 + float(tier) * 0.94, 0.0), Vector3(0.0, float(tier) * 26.0, 0.0)
			)


func _build_fire_pit() -> void:
	var pit: Node3D = Node3D.new()
	pit.name = "VictoryFirePit"
	pit.position = Vector3(-1.95, 0.0, 1.85)
	add_child(pit)

	var ring_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.34, 0.31, 0.29, 1.0), 0.06, 0.86)
	var log_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.14, 0.09, 1.0), 0.0, 0.92)
	var ember_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.42, 0.08, 1.0), 0.0, 0.35, Color(1.0, 0.42, 0.06, 1.0), 3.8
	)

	# Wide hearth ring of 10 beveled stones
	for i in range(10):
		var ang: float = (TAU / 10.0) * float(i)
		LowPolyMeshes.add_detail(
			pit, "PitStone_%d" % i,
			LowPolyMeshes.beveled_block("vc_pstone", Vector3(0.42, 0.28, 0.32), 0.07, Vector2(0.80, 0.84), Vector2(1.06, 1.06)),
			ring_mat, Vector3(cos(ang) * 0.82, 0.13, sin(ang) * 0.82), Vector3(0.0, -rad_to_deg(ang), 0.0)
		)

	LowPolyMeshes.add_detail(
		pit, "EmberMound",
		LowPolyMeshes.lathe("vc_embers", [Vector3(0.62, 0.0, 0.85), Vector3(0.48, 0.18, 1.08), Vector3(0.0, 0.24, 1.14)], 8),
		ember_mat, Vector3(0.0, 0.02, 0.0)
	)
	for li in range(4):
		var ang: float = float(li) * 45.0 + 12.0
		LowPolyMeshes.add_detail(
			pit, "PitLog_%d" % li,
			LowPolyMeshes.lathe("vc_log", [Vector3(0.095, -0.58, 0.84), Vector3(0.095, 0.58, 1.02)], 6),
			log_mat, Vector3(0.0, 0.22, 0.0), Vector3(70.0, ang, 0.0)
		)

	# Roaring fire pit flames + rising smoke
	var fire_vfx: Node3D = ElementalVFX.attach_element_vfx(pit, "fire", 0.44, false, "VictoryFireVFX")
	if fire_vfx:
		fire_vfx.position = Vector3(0.0, 0.36, 0.0)

	_fire_light = OmniLight3D.new()
	_fire_light.position = Vector3(0.0, 1.25, 0.0)
	_fire_light.light_color = Color(1.0, 0.58, 0.20, 1.0)
	_fire_light.light_energy = 5.0
	_fire_light.omni_range = 14.0
	_fire_light.shadow_enabled = true
	pit.add_child(_fire_light)


func _build_hero() -> void:
	var cape_cfg: Dictionary = GameState.get_cape_cosmetic()
	var aura_cfg: Dictionary = GameState.get_aura_cosmetic()
	var summary: Dictionary = GameState.last_victory_summary
	var armor_id: String = str(summary.get("armor_id", ""))
	var armor_def: Dictionary = InventoryComponent.get_item_def(armor_id) if not armor_id.is_empty() else {}

	var tunic_mat: StandardMaterial3D = LowPolyMeshes.make_mat(cape_cfg["tunic_color"], 0.08, 0.72)
	var cape_mat: StandardMaterial3D = LowPolyMeshes.make_mat(cape_cfg["cape_color"], 0.05, 0.78)
	var crest_col: Color = cape_cfg["crest_color"]
	var crest_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		crest_col, 0.15, 0.50,
		crest_col if str(cape_cfg["id"]) != "crimson_royal" else Color.BLACK,
		0.95 if str(cape_cfg["id"]) != "crimson_royal" else 0.0
	)
	var visor_col: Color = aura_cfg["visor_color"]
	var visor_mat: StandardMaterial3D = LowPolyMeshes.make_mat(visor_col, 0.0, 0.25, visor_col, 2.4)
	var steel_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.62, 0.68, 0.78, 1.0), 0.74, 0.28)
	var dark_metal_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.18, 0.18, 0.22, 1.0), 0.52, 0.44)
	var leather_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.16, 0.11, 1.0), 0.08, 0.80)
	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.96, 0.80, 0.30, 1.0), 0.80, 0.24)

	_hero_root = Node3D.new()
	_hero_root.name = "VictoryHero"
	add_child(_hero_root)

	# Standing legs
	_leg_l = Node3D.new()
	_leg_l.position = Vector3(-0.16, 0.68, 0.0)
	_hero_root.add_child(_leg_l)
	LowPolyMeshes.add_detail(
		_leg_l, "LegMeshL",
		LowPolyMeshes.lathe("vc_hero_leg", [Vector3(0.095, -0.32, 0.82), Vector3(0.118, 0.22, 1.04)], 6),
		leather_mat, Vector3(0.0, -0.30, 0.0)
	)
	LowPolyMeshes.add_detail(
		_leg_l, "BootL",
		LowPolyMeshes.beveled_block("vc_hero_boot", Vector3(0.19, 0.14, 0.32), 0.03),
		dark_metal_mat, Vector3(0.0, -0.60, -0.04)
	)

	_leg_r = Node3D.new()
	_leg_r.position = Vector3(0.16, 0.68, 0.0)
	_hero_root.add_child(_leg_r)
	LowPolyMeshes.add_detail(
		_leg_r, "LegMeshR",
		LowPolyMeshes.lathe("vc_hero_leg", [Vector3(0.095, -0.32, 0.82), Vector3(0.118, 0.22, 1.04)], 6),
		leather_mat, Vector3(0.0, -0.30, 0.0)
	)
	LowPolyMeshes.add_detail(
		_leg_r, "BootR",
		LowPolyMeshes.beveled_block("vc_hero_boot", Vector3(0.19, 0.14, 0.32), 0.03),
		dark_metal_mat, Vector3(0.0, -0.60, -0.04)
	)

	# Torso pivot at hips so hero leans naturally forward while pulling the heavy chest!
	_torso_pivot = Node3D.new()
	_torso_pivot.position = Vector3(0.0, 0.72, 0.0)
	_hero_root.add_child(_torso_pivot)

	var torso: MeshInstance3D = LowPolyMeshes.add_detail(
		_torso_pivot, "Torso",
		LowPolyMeshes.lathe("vc_hero_torso", [
			Vector3(0.27, -0.34, 0.80),
			Vector3(0.23, -0.16, 0.88),
			Vector3(0.32, 0.12, 0.98),
			Vector3(0.36, 0.31, 1.06),
			Vector3(0.22, 0.38, 1.08),
		], 8, 1.08, 0.82, true, true, 0.0, PI / 8.0),
		tunic_mat, Vector3(0.0, 0.34, 0.0)
	)
	LowPolyMeshes.add_detail(
		torso, "Belt",
		LowPolyMeshes.lathe("vc_hero_belt", [Vector3(0.28, -0.06, 0.84), Vector3(0.30, 0.0, 1.0), Vector3(0.28, 0.06, 1.04)], 8, 1.08, 0.85),
		leather_mat, Vector3(0.0, -0.26, 0.0)
	)
	LowPolyMeshes.add_detail(
		torso, "Buckle",
		LowPolyMeshes.beveled_block("vc_hero_buckle", Vector3(0.17, 0.14, 0.08), 0.025),
		gold_mat, Vector3(0.0, -0.26, -0.25)
	)

	# Equipped armor plates from the completed run!
	if not armor_def.is_empty():
		var plate_mat: StandardMaterial3D = LowPolyMeshes.make_mat(armor_def.get("color", Color(0.66, 0.74, 0.84, 1.0)), 0.72, 0.28)
		var tc: Color = armor_def.get("trim_color", Color(1.0, 0.82, 0.25, 1.0))
		var trim_mat: StandardMaterial3D = LowPolyMeshes.make_mat(tc, 0.78, 0.26, tc, 1.1)
		var cp: MeshInstance3D = LowPolyMeshes.add_detail(
			torso, "ArmorChest",
			LowPolyMeshes.beveled_block("vc_armor_chest", Vector3(0.60, 0.46, 0.44), 0.07, Vector2(0.88, 0.90), Vector2(1.06, 1.04)),
			plate_mat, Vector3(0.0, 0.08, -0.02)
		)
		LowPolyMeshes.add_detail(
			torso, "ArmorPauldronL",
			LowPolyMeshes.pauldron("vc_armor_pauldron", 0.27, 0.20, 0.32, 0.05),
			plate_mat, Vector3(-0.40, 0.25, 0.0), Vector3(0.0, 0.0, 16.0)
		)
		LowPolyMeshes.add_detail(
			torso, "ArmorPauldronR",
			LowPolyMeshes.pauldron("vc_armor_pauldron", 0.27, 0.20, 0.32, 0.05),
			plate_mat, Vector3(0.40, 0.25, 0.0), Vector3(0.0, 180.0, -16.0)
		)
		LowPolyMeshes.add_detail(
			cp, "ArmorSigil",
			LowPolyMeshes.crystal("vc_armor_sigil", 0.11, 0.22, 4),
			trim_mat, Vector3(0.0, 0.04, -0.22)
		)

	# Cape
	_cape_pivot = Node3D.new()
	_cape_pivot.position = Vector3(0.0, 0.30, 0.24)
	torso.add_child(_cape_pivot)
	LowPolyMeshes.add_detail(
		_cape_pivot, "CapeMesh",
		LowPolyMeshes.cape("vc_hero_cape", 0.52, 0.78, 0.94, 0.055, 0.10, 0.10),
		cape_mat, Vector3(0.0, -0.44, 0.06)
	)

	# Expressive Hero Head Rig (Neck + Face + Eyes + Hair + Class Headgear)
	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0.0, 0.58, -0.02)
	torso.add_child(_head_pivot)
	var v_head_rig: Dictionary = HeroLookBuilder.build_head_rig(_head_pivot, "HeroHeadRig")
	HeroLookBuilder.apply_look(v_head_rig, cape_cfg, aura_cfg, GameState.get_hero_appearance())

	# Pelvis bridge & connected shoulder/hand joints
	LowPolyMeshes.add_detail(
		torso, "PelvisBridge",
		LowPolyMeshes.beveled_block("vc_hero_pelvis", Vector3(0.48, 0.18, 0.34), 0.05),
		leather_mat, Vector3(0.0, -0.34, 0.0)
	)
	var v_sh_ball: SphereMesh = SphereMesh.new()
	v_sh_ball.radius = 0.115
	v_sh_ball.height = 0.23
	v_sh_ball.radial_segments = 10
	v_sh_ball.rings = 6

	# Arms
	_arm_l = Node3D.new()
	_arm_l.position = Vector3(-0.35, 0.22, 0.0)
	torso.add_child(_arm_l)
	var sh_l_mi: MeshInstance3D = MeshInstance3D.new()
	sh_l_mi.mesh = v_sh_ball
	sh_l_mi.set_surface_override_material(0, steel_mat)
	_arm_l.add_child(sh_l_mi)
	LowPolyMeshes.add_detail(
		_arm_l, "ArmL",
		LowPolyMeshes.lathe("vc_hero_arm", [Vector3(0.082, -0.28, 0.84), Vector3(0.102, 0.24, 1.02)], 6),
		steel_mat, Vector3(0.0, -0.22, 0.0)
	)
	LowPolyMeshes.add_detail(
		_arm_l, "HandL",
		LowPolyMeshes.beveled_block("vc_hero_hand", Vector3(0.12, 0.12, 0.12), 0.028),
		dark_metal_mat, Vector3(0.0, -0.49, 0.0)
	)

	_arm_r = Node3D.new()
	_arm_r.position = Vector3(0.35, 0.22, 0.0)
	torso.add_child(_arm_r)
	var sh_r_mi: MeshInstance3D = MeshInstance3D.new()
	sh_r_mi.mesh = v_sh_ball
	sh_r_mi.set_surface_override_material(0, steel_mat)
	_arm_r.add_child(sh_r_mi)
	LowPolyMeshes.add_detail(
		_arm_r, "ArmR",
		LowPolyMeshes.lathe("vc_hero_arm", [Vector3(0.082, -0.28, 0.84), Vector3(0.102, 0.24, 1.02)], 6),
		steel_mat, Vector3(0.0, -0.22, 0.0)
	)
	LowPolyMeshes.add_detail(
		_arm_r, "HandR",
		LowPolyMeshes.beveled_block("vc_hero_hand", Vector3(0.12, 0.12, 0.12), 0.028),
		dark_metal_mat, Vector3(0.0, -0.49, 0.0)
	)

	# Broadsword slung across the back while dragging, then raised in right hand during celebration!
	_sword_on_back = _make_sword_node("BackSword", leather_mat, gold_mat)
	_sword_on_back.position = Vector3(-0.12, 0.05, 0.30)
	_sword_on_back.rotation_degrees = Vector3(0.0, 0.0, -34.0)
	torso.add_child(_sword_on_back)

	_sword_in_hand = _make_sword_node("VictorySword", leather_mat, gold_mat)
	_sword_in_hand.position = Vector3(0.0, -0.46, -0.10)
	_sword_in_hand.rotation_degrees = Vector3(-86.0, 0.0, 0.0)
	_sword_in_hand.visible = false
	_arm_r.add_child(_sword_in_hand)

	var aura_light: OmniLight3D = OmniLight3D.new()
	aura_light.position = Vector3(0.0, 1.35, -0.25)
	aura_light.light_color = aura_cfg["light_color"]
	aura_light.light_energy = float(aura_cfg["light_energy"]) * 1.05
	aura_light.omni_range = 5.5
	_hero_root.add_child(aura_light)


func _make_sword_node(node_name: String, leather_mat: StandardMaterial3D, gold_mat: StandardMaterial3D) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = node_name
	var blade_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.86, 0.90, 0.98, 1.0), 0.90, 0.16)
	LowPolyMeshes.add_detail(
		root, "Grip",
		LowPolyMeshes.lathe("vc_sw_grip", [Vector3(0.04, -0.18, 0.85), Vector3(0.04, 0.02, 1.02)], 6),
		leather_mat, Vector3.ZERO
	)
	LowPolyMeshes.add_detail(
		root, "Guard",
		LowPolyMeshes.beveled_block("vc_sw_guard", Vector3(0.36, 0.075, 0.10), 0.02),
		gold_mat, Vector3(0.0, 0.05, 0.0)
	)
	LowPolyMeshes.add_detail(
		root, "Blade",
		LowPolyMeshes.sword_blade("vc_sw_blade", 1.12, 0.13, 0.042),
		blade_mat, Vector3(0.0, 0.62, 0.0), Vector3(90.0, 0.0, 0.0)
	)
	return root


func _build_treasure_chest() -> void:
	_chest_root = Node3D.new()
	_chest_root.name = "GildedTreasureChest"
	add_child(_chest_root)

	var wood_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.34, 0.19, 0.10, 1.0), 0.08, 0.72)
	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.80, 0.24, 1.0), 0.85, 0.22, Color(0.95, 0.68, 0.12, 1.0), 0.45)
	var coin_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.88, 0.28, 1.0), 0.88, 0.18, Color(1.0, 0.78, 0.18, 1.0), 1.65)
	var ruby_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.20, 0.30, 1.0), 0.12, 0.18, Color(1.0, 0.16, 0.26, 1.0), 2.4)
	var rope_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.56, 0.43, 0.26, 1.0), 0.0, 0.90)

	# Heavy wooden chest base with gilded metal corner straps
	LowPolyMeshes.add_detail(
		_chest_root, "ChestBase",
		LowPolyMeshes.beveled_block("vc_chest_base", Vector3(1.18, 0.56, 0.78), 0.05, Vector2(0.95, 0.95), Vector2(1.02, 1.02)),
		wood_mat, Vector3(0.0, 0.28, 0.0)
	)
	for sx in [-0.46, 0.0, 0.46]:
		LowPolyMeshes.add_detail(
			_chest_root, "Strap_%d" % int(sx * 10.0),
			LowPolyMeshes.beveled_block("vc_chest_strap", Vector3(0.11, 0.59, 0.83), 0.015),
			gold_mat, Vector3(sx, 0.29, 0.0)
		)

	# Overflowing mound of gleaming gold coins & jewels peeking out!
	LowPolyMeshes.add_detail(
		_chest_root, "GoldMound",
		LowPolyMeshes.lathe("vc_gold_mound", [
			Vector3(0.46, 0.0, 0.88),
			Vector3(0.38, 0.16, 1.06),
			Vector3(0.18, 0.26, 1.12),
			Vector3(0.0, 0.30, 1.14),
		], 8, 1.15, 0.74),
		coin_mat, Vector3(0.0, 0.50, 0.0)
	)
	LowPolyMeshes.add_detail(
		_chest_root, "RubyGem",
		LowPolyMeshes.crystal("vc_gem_ruby", 0.09, 0.22, 5),
		ruby_mat, Vector3(-0.18, 0.68, 0.06), Vector3(12.0, 20.0, -18.0)
	)
	LowPolyMeshes.add_detail(
		_chest_root, "SapphireGem",
		LowPolyMeshes.crystal("vc_gem_sapph", 0.08, 0.20, 5),
		LowPolyMeshes.make_mat(Color(0.28, 0.76, 1.0, 1.0), 0.12, 0.18, Color(0.25, 0.72, 1.0, 1.0), 2.4),
		Vector3(0.20, 0.67, -0.05), Vector3(-14.0, 10.0, 22.0)
	)

	# Hinged vaulted chest lid (opens slightly during celebration!)
	_chest_lid_pivot = Node3D.new()
	_chest_lid_pivot.position = Vector3(0.0, 0.56, -0.37)
	_chest_root.add_child(_chest_lid_pivot)
	LowPolyMeshes.add_detail(
		_chest_lid_pivot, "ChestLid",
		LowPolyMeshes.beveled_block("vc_chest_lid", Vector3(1.22, 0.30, 0.80), 0.09, Vector2(0.84, 0.86), Vector2(1.0, 1.0)),
		wood_mat, Vector3(0.0, 0.14, 0.37)
	)
	LowPolyMeshes.add_detail(
		_chest_lid_pivot, "LidLock",
		LowPolyMeshes.beveled_block("vc_chest_lock", Vector3(0.18, 0.18, 0.08), 0.02),
		gold_mat, Vector3(0.0, 0.04, 0.78)
	)

	# Warm golden treasure glow + sparkling gold particles
	_chest_glow_light = OmniLight3D.new()
	_chest_glow_light.position = Vector3(0.0, 0.88, 0.05)
	_chest_glow_light.light_color = Color(1.0, 0.84, 0.28, 1.0)
	_chest_glow_light.light_energy = 1.4
	_chest_glow_light.omni_range = 6.5
	_chest_root.add_child(_chest_glow_light)

	_chest_sparkles = CPUParticles3D.new()
	_chest_sparkles.position = Vector3(0.0, 0.66, 0.0)
	_chest_sparkles.amount = 18
	_chest_sparkles.lifetime = 1.2
	_chest_sparkles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_chest_sparkles.emission_box_extents = Vector3(0.48, 0.12, 0.30)
	_chest_sparkles.direction = Vector3(0.0, 1.0, 0.0)
	_chest_sparkles.spread = 28.0
	_chest_sparkles.initial_velocity_min = 0.55
	_chest_sparkles.initial_velocity_max = 1.25
	_chest_sparkles.gravity = Vector3(0.0, -0.35, 0.0)
	var sp_mesh: BoxMesh = BoxMesh.new()
	sp_mesh.size = Vector3(0.055, 0.055, 0.055)
	sp_mesh.material = coin_mat
	_chest_sparkles.mesh = sp_mesh
	_chest_root.add_child(_chest_sparkles)

	# Scrape dust puff particles emitted while the chest is dragged across the rocky ground
	_drag_dust = CPUParticles3D.new()
	_drag_dust.position = Vector3(0.0, 0.08, -0.25)
	_drag_dust.amount = 14
	_drag_dust.lifetime = 0.55
	_drag_dust.direction = Vector3(0.0, 0.6, -1.0)
	_drag_dust.spread = 42.0
	_drag_dust.initial_velocity_min = 0.45
	_drag_dust.initial_velocity_max = 1.05
	_drag_dust.gravity = Vector3(0.0, -0.4, 0.0)
	var dust_box: BoxMesh = BoxMesh.new()
	dust_box.size = Vector3(0.11, 0.11, 0.11)
	var dust_mat: StandardMaterial3D = StandardMaterial3D.new()
	dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust_mat.albedo_color = Color(0.55, 0.50, 0.44, 0.45)
	dust_box.material = dust_mat
	_drag_dust.mesh = dust_box
	_chest_root.add_child(_drag_dust)

	# Twin braided drag ropes connecting the hero's hands to the chest's front corners!
	var rope_box: BoxMesh = BoxMesh.new()
	rope_box.size = Vector3(0.045, 0.045, 1.38)
	rope_box.material = rope_mat
	_rope_l = MeshInstance3D.new()
	_rope_l.mesh = rope_box
	add_child(_rope_l)
	_rope_r = MeshInstance3D.new()
	_rope_r.mesh = rope_box
	add_child(_rope_r)


func _process(delta: float) -> void:
	_time += delta
	_update_choreography(delta)

	if _fire_light:
		var flk: float = sin(_time * 8.6) * 0.42 + sin(_time * 16.4) * 0.25
		_fire_light.light_energy = 5.0 + flk
	if _cave_light:
		_cave_light.light_energy = 1.85 + sin(_time * 1.7) * 0.3
	if _cam:
		_cam.position = _cam_base_pos + Vector3(sin(_time * 0.28) * 0.20, sin(_time * 0.42) * 0.09, cos(_time * 0.22) * 0.14)
		_cam.look_at(_cam_look_at, Vector3.UP)


func _update_choreography(delta: float) -> void:
	var haul_dur: float = 4.6
	var turn_dur: float = 1.1

	if _time < haul_dur:
		# Phase 1: Straining forward, dragging the heavy gilded treasure chest out of the cave mouth!
		var u: float = clampf(_time / haul_dur, 0.0, 1.0)
		var smooth_u: float = u * u * (3.0 - 2.0 * u)
		var hero_pos: Vector3 = Vector3(lerpf(-0.35, 0.35, smooth_u), 0.0, lerpf(-2.45, 1.55, smooth_u))
		var chest_pos: Vector3 = Vector3(lerpf(-0.35, -0.02, smooth_u), 0.0, lerpf(-3.85, 0.22, smooth_u))

		_walk_phase += delta * 5.8
		var stride: float = sin(_walk_phase)
		var step_bob: float = absf(stride) * 0.055

		_hero_root.position = hero_pos + Vector3(0.0, step_bob, 0.0)
		# Hero walks toward +Z (out of cave) — in our model -Z is forward, so yaw = PI faces +Z!
		_hero_root.rotation_degrees = Vector3(0.0, 168.0, 0.0)
		_torso_pivot.rotation_degrees = Vector3(-26.0 + absf(stride) * 4.0, stride * 5.0, 0.0)
		_head_pivot.rotation_degrees = Vector3(14.0, 0.0, 0.0)
		_leg_l.rotation_degrees = Vector3(stride * 32.0, 0.0, 0.0)
		_leg_r.rotation_degrees = Vector3(-stride * 32.0, 0.0, 0.0)
		# Arms reach back behind hips pulling the taut ropes!
		_arm_l.rotation_degrees = Vector3(36.0 + stride * 6.0, 0.0, 10.0)
		_arm_r.rotation_degrees = Vector3(36.0 - stride * 6.0, 0.0, -10.0)
		_cape_pivot.rotation_degrees = Vector3(-28.0 - absf(stride) * 6.0, 0.0, 0.0)
		_sword_on_back.visible = true
		_sword_in_hand.visible = false

		# Heavy chest drags & rocks side-to-side behind the hero
		_chest_root.position = chest_pos + Vector3(0.0, absf(stride) * 0.02, 0.0)
		_chest_root.rotation_degrees = Vector3(0.0, -12.0 + stride * 4.0, stride * 3.8)
		_chest_lid_pivot.rotation_degrees = Vector3(-8.0, 0.0, 0.0)
		_chest_glow_light.light_energy = 1.2 + absf(stride) * 0.3
		_drag_dust.emitting = true

		# Position taut drag ropes from hero's hands to chest's front corners
		_rope_l.visible = true
		_rope_r.visible = true
		_align_rope(_rope_l, hero_pos + Vector3(-0.34, 0.78, -0.22), chest_pos + Vector3(-0.44, 0.42, 0.36))
		_align_rope(_rope_r, hero_pos + Vector3(0.34, 0.78, -0.22), chest_pos + Vector3(0.44, 0.42, 0.36))

	elif _time < haul_dur + turn_dur:
		# Phase 2: Set the chest down beside the fire pit, drop the ropes, and turn triumphantly!
		var t: float = clampf((_time - haul_dur) / turn_dur, 0.0, 1.0)
		var st: float = t * t * (3.0 - 2.0 * t)
		var hero_pos: Vector3 = Vector3(0.35 + st * 0.25, 0.0, 1.55 - st * 0.15)
		var chest_pos: Vector3 = Vector3(-0.02, 0.0, 0.22)

		_hero_root.position = hero_pos
		_hero_root.rotation_degrees = Vector3(0.0, lerpf(168.0, 146.0, st), 0.0)
		_torso_pivot.rotation_degrees = Vector3(lerpf(-26.0, 0.0, st), 0.0, 0.0)
		_head_pivot.rotation_degrees = Vector3(lerpf(14.0, -4.0, st), lerpf(0.0, 8.0, st), 0.0)
		_leg_l.rotation_degrees = _leg_l.rotation_degrees.lerp(Vector3.ZERO, 10.0 * delta)
		_leg_r.rotation_degrees = _leg_r.rotation_degrees.lerp(Vector3.ZERO, 10.0 * delta)
		_arm_l.rotation_degrees = Vector3(lerpf(36.0, -8.0, st), 0.0, lerpf(10.0, 14.0, st))
		_arm_r.rotation_degrees = Vector3(lerpf(36.0, -148.0, st), 0.0, lerpf(-10.0, -16.0, st))
		_cape_pivot.rotation_degrees = Vector3(lerpf(-28.0, -16.0, st), 0.0, 0.0)

		var draw_sword: bool = st > 0.42
		_sword_on_back.visible = not draw_sword
		_sword_in_hand.visible = draw_sword

		_chest_root.position = chest_pos
		_chest_root.rotation_degrees = Vector3(0.0, -12.0, 0.0)
		_chest_lid_pivot.rotation_degrees = Vector3(lerpf(-8.0, -42.0, st), 0.0, 0.0)
		_chest_glow_light.light_energy = lerpf(1.3, 3.2, st)
		_drag_dust.emitting = false
		_rope_l.visible = false
		_rope_r.visible = false

	else:
		# Phase 3: Triumphant Hero raising their sword beside the roaring fire pit & open chest!
		var idle_t: float = _time - (haul_dur + turn_dur)
		_hero_root.position = Vector3(0.60, 0.0, 1.40)
		_hero_root.rotation_degrees = Vector3(0.0, 146.0 + sin(idle_t * 0.7) * 3.0, 0.0)
		_torso_pivot.rotation_degrees = Vector3(sin(idle_t * 1.6) * 2.0, 0.0, 0.0)
		_head_pivot.rotation_degrees = Vector3(-4.0 + sin(idle_t * 1.1) * 2.5, 8.0 + sin(idle_t * 0.8) * 6.0, 0.0)
		_leg_l.rotation_degrees = Vector3.ZERO
		_leg_r.rotation_degrees = Vector3.ZERO
		_arm_l.rotation_degrees = Vector3(-8.0, 0.0, 14.0 + sin(idle_t * 1.6) * 2.5)
		_arm_r.rotation_degrees = Vector3(-148.0 + sin(idle_t * 2.2) * 5.0, 0.0, -16.0)
		_cape_pivot.rotation_degrees = Vector3(-16.0 + sin(idle_t * 2.4) * 4.5, 0.0, 0.0)
		_sword_on_back.visible = false
		_sword_in_hand.visible = true

		_chest_root.position = Vector3(-0.02, 0.0, 0.22)
		_chest_root.rotation_degrees = Vector3(0.0, -12.0, 0.0)
		_chest_lid_pivot.rotation_degrees = Vector3(-42.0, 0.0, 0.0)
		_chest_glow_light.light_energy = 3.2 + sin(idle_t * 3.5) * 0.45
		_drag_dust.emitting = false
		_rope_l.visible = false
		_rope_r.visible = false


func _align_rope(rope_mesh: MeshInstance3D, start_p: Vector3, end_p: Vector3) -> void:
	if rope_mesh == null:
		return
	var mid: Vector3 = (start_p + end_p) * 0.5
	var dist: float = maxf(0.1, start_p.distance_to(end_p))
	rope_mesh.position = mid
	rope_mesh.look_at(end_p, Vector3.UP)
	rope_mesh.scale = Vector3(1.0, 1.0, dist / 1.38)
