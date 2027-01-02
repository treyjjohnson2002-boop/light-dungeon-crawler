class_name TitleIntro3DScene
extends Node3D
## High-detail 3D Title Screen Intro Cinematic (non-looping!):
##   Act I  (0.0s–2.8s): The intact medieval Castle of Elderguard at twilight.
##   Act II (2.8s–7.8s): Four 3D Boss Sovereigns descend and shatter the castle
##                       with elemental siege beams, explosions, fire & falling masonry.
##   Act III(7.8s–13.5s): Four towering architectural 3D Boss Fortresses erupt
##                        out of the earth behind the smoldering ruins.
##   Hold   (>=13.5s):   Remains permanently on the dramatic final panorama of
##                       the ruined castle & raised fortresses (never loops).

const INTRO_DURATION: float = 13.5

var t: float = 0.0
var finished: bool = false
var _ambient_t: float = 0.0

var _cam: Camera3D
var _env: Environment
var _sky_mat: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _explosion_light: OmniLight3D
var _fort_glow_light: OmniLight3D

# Destructible castle pieces
var _castle_root: Node3D
var _keep_upper: Node3D
var _tower_fl: Node3D
var _tower_fr: Node3D
var _tower_bl: Node3D
var _tower_br: Node3D
var _front_wall: Node3D
var _castle_window_mats: Array = []
var _debris_chunks: Array = []
var _fire_plumes: Array = []

# Siege bosses & elemental beams
var _bosses_root: Node3D
var _boss_nodes: Array = []
var _beam_nodes: Array = []
var _impact_orb: MeshInstance3D

# The 4 rising Boss Fortresses
var _fort_nodes: Array = []
var _fort_base_y: Array = []
var _void_halo_outer: Node3D
var _void_halo_inner: Node3D
var _ember_particles: CPUParticles3D
var _sfx_fired: Array = [false, false, false, false]


func _ready() -> void:
	_build_environment()
	_build_valley_terrain()
	_build_elderguard_castle()
	_build_siege_bosses_and_beams()
	_build_four_fortresses()
	_build_particles_and_debris()
	_apply_frame(0.0)
	GameState.visual_settings_changed.connect(_apply_brightness)


func _apply_brightness() -> void:
	GameState.apply_brightness_to_environment(_env, 1.06, 0.78)


func restart_intro() -> void:
	t = 0.0
	finished = false
	_sfx_fired = [false, false, false, false]
	_apply_frame(0.0)


func get_caption() -> String:
	if t < 2.8:
		return "ACT I  —  THE CASTLE OF ELDERGUARD"
	if t < 7.8:
		return "ACT II  —  THE FOUR SOVEREIGNS SHATTER THE CITADEL"
	if t < INTRO_DURATION:
		return "ACT III  —  THE ELEMENTAL FORTRESSES RISE"
	return "ELDERGUARD HAS FALLEN  —  FOUR FORTRESSES COMMAND THE REALM"


func _make_pbr_stone(tint: Color, set_id: String = "dungeon_stone", scale: float = 1.4, rough: float = 0.78) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = 0.08 if set_id == "dungeon_stone" else 0.65
	if not RealismPass.apply_pbr_set(m, set_id, scale, 0.90, true):
		DungeonTextures.apply_wall_texture(m, 0.36, "fortress")
	return m


func _build_environment() -> void:
	var we: WorldEnvironment = WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_SKY
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = Color(0.11, 0.14, 0.28, 1.0)
	_sky_mat.sky_horizon_color = Color(0.56, 0.42, 0.36, 1.0)
	_sky_mat.sky_curve = 0.24
	_sky_mat.ground_bottom_color = Color(0.06, 0.06, 0.09, 1.0)
	_sky_mat.ground_horizon_color = Color(0.24, 0.19, 0.20, 1.0)
	_sky_mat.ground_curve = 0.16
	var sky: Sky = Sky.new()
	sky.sky_material = _sky_mat
	_env.sky = sky
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.32, 0.33, 0.44, 1.0)
	_env.ambient_light_energy = 0.72
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure = 1.04
	_env.glow_enabled = true
	_env.glow_intensity = 0.38
	_env.glow_strength = 0.72
	_env.glow_bloom = 0.09
	_env.glow_hdr_threshold = 1.12
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.24, 0.18, 0.26, 1.0)
	_env.fog_density = 0.0055
	RealismPass.configure_pc_ultra_environment(_env, "outdoor_twilight")
	_apply_brightness()
	we.environment = _env
	add_child(we)

	_sun = DirectionalLight3D.new()
	_sun.light_color = Color(1.0, 0.86, 0.66, 1.0)
	_sun.light_energy = 1.05
	_sun.shadow_enabled = not GameState.is_mobile_platform()
	_sun.shadow_blur = 2.0
	_sun.rotation_degrees = Vector3(-32.0, -34.0, 0.0)
	add_child(_sun)

	_explosion_light = OmniLight3D.new()
	_explosion_light.position = Vector3(0.0, 6.0, -4.5)
	_explosion_light.light_color = Color(1.0, 0.56, 0.22, 1.0)
	_explosion_light.light_energy = 0.0
	_explosion_light.omni_range = 32.0
	add_child(_explosion_light)

	_fort_glow_light = OmniLight3D.new()
	_fort_glow_light.position = Vector3(0.0, 10.0, -22.0)
	_fort_glow_light.light_color = Color(0.84, 0.46, 1.0, 1.0)
	_fort_glow_light.light_energy = 0.0
	_fort_glow_light.omni_range = 42.0
	add_child(_fort_glow_light)

	_cam = Camera3D.new()
	_cam.current = true
	_cam.fov = 52.0
	_cam.far = 140.0
	add_child(_cam)


func _build_valley_terrain() -> void:
	var ground_mat: StandardMaterial3D = _make_pbr_stone(Color(0.32, 0.31, 0.35, 1.0), "dungeon_stone", 0.55, 0.88)
	var rock_mat: StandardMaterial3D = _make_pbr_stone(Color(0.24, 0.22, 0.28, 1.0), "dungeon_stone", 0.75, 0.90)
	var road_mat: StandardMaterial3D = _make_pbr_stone(Color(0.56, 0.52, 0.50, 1.0), "dungeon_stone", 1.1, 0.76)

	var floor_mesh: BoxMesh = BoxMesh.new()
	floor_mesh.size = Vector3(110.0, 1.2, 96.0)
	floor_mesh.material = ground_mat
	var floor_mi: MeshInstance3D = MeshInstance3D.new()
	floor_mi.mesh = floor_mesh
	floor_mi.position = Vector3(0.0, -0.6, -16.0)
	add_child(floor_mi)

	# Weathered irregular medieval stone causeway slabs leading up to the Castle Gatehouse
	for si in range(7):
		var z_p: float = 11.5 - float(si) * 2.1
		LowPolyMeshes.add_detail(
			self, "RoadSlab_%d" % si,
			LowPolyMeshes.rough_hewn_stone("ti_road_rh_%d" % (si % 3), Vector3(4.3, 0.26, 2.0), 1103 + (si % 3) * 19, 0.12),
			road_mat, Vector3(float((si % 3) - 1) * 0.10, 0.06, z_p), Vector3(0.0, float((si % 3) - 1) * 2.5, 0.0)
		)
	# Organic craggy valley cliff formations framing the left, right & distant ridge
	var crag_specs: Array = [
		{"p": Vector3(-13.5, 2.0, 2.0), "s": Vector3(8.0, 6.2, 9.5), "r": Vector3(4.0, 22.0, -9.0), "seed": 1151},
		{"p": Vector3(13.8, 2.3, 1.5), "s": Vector3(8.4, 6.8, 9.8), "r": Vector3(-3.0, -25.0, 8.0), "seed": 1171},
		{"p": Vector3(-20.0, 4.0, -14.0), "s": Vector3(12.2, 10.8, 14.0), "r": Vector3(5.0, 18.0, -7.0), "seed": 1193},
		{"p": Vector3(20.5, 4.2, -14.0), "s": Vector3(12.6, 11.2, 14.2), "r": Vector3(-4.0, -20.0, 7.0), "seed": 1213},
		{"p": Vector3(0.0, 2.2, -39.0), "s": Vector3(64.0, 8.6, 13.0), "r": Vector3(3.0, 2.0, -1.5), "seed": 1237},
	]
	for ci in range(crag_specs.size()):
		var cs: Dictionary = crag_specs[ci]
		LowPolyMeshes.add_detail(
			self, "ValleyCrag_%d" % ci,
			LowPolyMeshes.organic_rock("ti_crag_org_%d" % ci, cs["s"], int(cs["seed"]), 0.30, 12, 18, true),
			rock_mat, cs["p"], cs["r"]
		)


func _build_elderguard_castle() -> void:
	_castle_root = Node3D.new()
	_castle_root.name = "ElderguardCastle"
	_castle_root.position = Vector3(0.0, 0.0, -4.5)
	add_child(_castle_root)

	var stone_mat: StandardMaterial3D = _make_pbr_stone(Color(0.74, 0.69, 0.64, 1.0), "dungeon_stone", 1.25, 0.72)
	var trim_mat: StandardMaterial3D = _make_pbr_stone(Color(0.84, 0.79, 0.72, 1.0), "dungeon_stone", 1.4, 0.66)
	var roof_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.32, 0.22, 0.42, 1.0), 0.14, 0.48)
	var gold_mat: StandardMaterial3D = _make_pbr_stone(Color(0.96, 0.78, 0.30, 1.0), "aged_gold", 1.8, 0.30)
	var iron_mat: StandardMaterial3D = _make_pbr_stone(Color(0.24, 0.25, 0.30, 1.0), "forged_steel", 1.6, 0.42)
	var banner_mat: StandardMaterial3D = _make_pbr_stone(Color(0.68, 0.14, 0.18, 1.0), "woven_cloth", 1.8, 0.80)
	var win_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.88, 0.48, 1.0), 0.0, 0.2, Color(1.0, 0.76, 0.28, 1.0), 2.2
	)
	_castle_window_mats.append(win_mat)

	# Elevated stone plinth base (stays standing as castle foundation even after ruins!)
	LowPolyMeshes.add_detail(
		_castle_root, "CastlePlinth",
		LowPolyMeshes.beveled_block("ti_plinth", Vector3(13.8, 1.2, 10.6), 0.18, Vector2(0.94, 0.94), Vector2(1.04, 1.04)),
		trim_mat, Vector3(0.0, 0.6, 0.0)
	)

	# Front curtain wall & arched gatehouse (cracks & sinks partway)
	_front_wall = Node3D.new()
	_front_wall.position = Vector3(0.0, 1.2, 3.8)
	_castle_root.add_child(_front_wall)
	LowPolyMeshes.add_detail(_front_wall, "GatePierL", LowPolyMeshes.beveled_block("ti_gp", Vector3(2.2, 4.2, 1.8), 0.10), stone_mat, Vector3(-2.3, 2.1, 0.0))
	LowPolyMeshes.add_detail(_front_wall, "GatePierR", LowPolyMeshes.beveled_block("ti_gp", Vector3(2.2, 4.2, 1.8), 0.10), stone_mat, Vector3(2.3, 2.1, 0.0))
	LowPolyMeshes.add_detail(_front_wall, "GateLintel", LowPolyMeshes.beveled_block("ti_gl", Vector3(6.8, 1.35, 2.0), 0.10), trim_mat, Vector3(0.0, 4.6, 0.0))
	LowPolyMeshes.add_detail(_front_wall, "WallWingL", LowPolyMeshes.beveled_block("ti_ww", Vector3(3.4, 3.4, 1.4), 0.10), stone_mat, Vector3(-4.4, 1.7, -0.1))
	LowPolyMeshes.add_detail(_front_wall, "WallWingR", LowPolyMeshes.beveled_block("ti_ww", Vector3(3.4, 3.4, 1.4), 0.10), stone_mat, Vector3(4.4, 1.7, -0.1))
	# Portcullis iron grill bars
	for bi in range(-2, 3):
		LowPolyMeshes.add_detail(_front_wall, "PortBar_%d" % bi, LowPolyMeshes.beveled_block("ti_pb", Vector3(0.11, 3.4, 0.11), 0.01), iron_mat, Vector3(float(bi) * 0.48, 1.75, 0.35))
	# Battlement merlons
	for mi in range(-5, 6):
		LowPolyMeshes.add_detail(_front_wall, "Merlon_%d" % mi, LowPolyMeshes.beveled_block("ti_mer", Vector3(0.66, 0.56, 0.48), 0.04), trim_mat, Vector3(float(mi) * 1.05, 5.55 if absi(mi) <= 2 else 3.68, 0.65))
	# Royal crimson banners hanging beside the gate
	for sx in [-1.0, 1.0]:
		LowPolyMeshes.add_detail(_front_wall, "Banner_%d" % int(sx), LowPolyMeshes.beveled_block("ti_ban", Vector3(0.76, 2.2, 0.08), 0.02), banner_mat, Vector3(sx * 2.35, 2.75, 0.96))

	# 4 Cylindrical Corner Watchtowers with conical slate roofs & glowing windows
	_tower_fl = _make_castle_tower("TowerFL", Vector3(-5.8, 1.2, 3.6), 5.8, 1.35, stone_mat, trim_mat, roof_mat, gold_mat, win_mat)
	_tower_fr = _make_castle_tower("TowerFR", Vector3(5.8, 1.2, 3.6), 5.8, 1.35, stone_mat, trim_mat, roof_mat, gold_mat, win_mat)
	_tower_bl = _make_castle_tower("TowerBL", Vector3(-5.4, 1.2, -3.4), 6.8, 1.45, stone_mat, trim_mat, roof_mat, gold_mat, win_mat)
	_tower_br = _make_castle_tower("TowerBR", Vector3(5.4, 1.2, -3.4), 6.8, 1.45, stone_mat, trim_mat, roof_mat, gold_mat, win_mat)

	# Lower Grand Keep base (survives partially as smoking ruin)
	LowPolyMeshes.add_detail(
		_castle_root, "KeepBase",
		LowPolyMeshes.beveled_block("ti_kb", Vector3(6.6, 3.8, 5.6), 0.14),
		stone_mat, Vector3(0.0, 3.1, -0.4)
	)

	# Upper Grand Keep + Royal Spire (splits & collapses under Azaroth's Void Beam!)
	_keep_upper = Node3D.new()
	_keep_upper.position = Vector3(0.0, 5.0, -0.4)
	_castle_root.add_child(_keep_upper)
	LowPolyMeshes.add_detail(_keep_upper, "KeepMid", LowPolyMeshes.beveled_block("ti_km", Vector3(5.6, 4.4, 4.8), 0.14), trim_mat, Vector3(0.0, 2.2, 0.0))
	LowPolyMeshes.add_detail(_keep_upper, "KeepRoof", LowPolyMeshes.lathe("ti_kr", [Vector3(3.4, 0.0, 0.9), Vector3(2.3, 1.8, 1.0), Vector3(0.8, 3.8, 1.05), Vector3(0.0, 4.8, 1.1)], 8), roof_mat, Vector3(0.0, 4.35, 0.0))
	LowPolyMeshes.add_detail(_keep_upper, "KeepFinial", LowPolyMeshes.crystal("ti_kf", 0.24, 1.35, 6), gold_mat, Vector3(0.0, 9.4, 0.0))
	# Glowing cathedral arched windows on keep
	for wx in [-1.5, 0.0, 1.5]:
		LowPolyMeshes.add_detail(_keep_upper, "KeepWin_%d" % int(wx * 10), LowPolyMeshes.beveled_block("ti_kw", Vector3(0.58, 1.55, 0.16), 0.03), win_mat, Vector3(float(wx), 2.35, 2.42))
	# Flanking keep spirelets
	for sx in [-1.0, 1.0]:
		LowPolyMeshes.add_detail(_keep_upper, "Spirelet_%d" % int(sx), LowPolyMeshes.lathe("ti_sp", [Vector3(0.82, 0.0, 1.0), Vector3(0.76, 3.6, 1.0)], 8), stone_mat, Vector3(sx * 2.75, 1.2, 2.0))
		LowPolyMeshes.add_detail(_keep_upper, "SpireCap_%d" % int(sx), LowPolyMeshes.lathe("ti_sc", [Vector3(1.05, 0.0, 1.0), Vector3(0.0, 2.4, 1.0)], 8), roof_mat, Vector3(sx * 2.75, 4.75, 2.0))


func _make_castle_tower(
	tname: String,
	pos: Vector3,
	height: float,
	radius: float,
	stone_mat: StandardMaterial3D,
	trim_mat: StandardMaterial3D,
	roof_mat: StandardMaterial3D,
	gold_mat: StandardMaterial3D,
	win_mat: StandardMaterial3D
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = tname
	root.position = pos
	_castle_root.add_child(root)
	LowPolyMeshes.add_detail(
		root, "Shaft",
		LowPolyMeshes.lathe("ti_tw_%s" % tname, [
			Vector3(radius * 1.12, 0.0, 0.90),
			Vector3(radius, height * 0.86, 1.0),
			Vector3(radius * 1.18, height * 0.92, 1.05),
			Vector3(radius * 1.18, height, 1.05),
		], 12),
		stone_mat, Vector3.ZERO
	)
	LowPolyMeshes.add_detail(
		root, "CrownBand",
		LowPolyMeshes.lathe("ti_tc_%s" % tname, [Vector3(radius * 1.22, 0.0, 1.0), Vector3(radius * 1.22, 0.36, 1.0)], 12),
		trim_mat, Vector3(0.0, height - 0.35, 0.0)
	)
	LowPolyMeshes.add_detail(
		root, "Roof",
		LowPolyMeshes.lathe("ti_tr_%s" % tname, [
			Vector3(radius * 1.42, 0.0, 0.9),
			Vector3(radius * 0.85, 1.6, 1.0),
			Vector3(0.0, 3.6, 1.05),
		], 12),
		roof_mat, Vector3(0.0, height, 0.0)
	)
	LowPolyMeshes.add_detail(root, "Finial", LowPolyMeshes.crystal("ti_tf", 0.16, 0.9, 6), gold_mat, Vector3(0.0, height + 3.8, 0.0))
	LowPolyMeshes.add_detail(root, "Window", LowPolyMeshes.beveled_block("ti_tw_w", Vector3(0.46, 1.05, 0.16), 0.03), win_mat, Vector3(0.0, height * 0.62, radius * 0.98))
	return root


func _build_siege_bosses_and_beams() -> void:
	_bosses_root = Node3D.new()
	_bosses_root.name = "SiegeBosses"
	add_child(_bosses_root)

	var boss_specs: Array = [
		{"name": "Azaroth", "pos": Vector3(0.0, 14.2, -2.2), "target": Vector3(0.0, 5.4, -4.8), "col": Color(0.84, 0.34, 1.0, 1.0), "kind": "void"},
		{"name": "Glacius", "pos": Vector3(-11.5, 9.6, -1.5), "target": Vector3(-5.8, 4.8, -0.9), "col": Color(0.40, 0.92, 1.0, 1.0), "kind": "frost"},
		{"name": "Ignis", "pos": Vector3(11.5, 9.2, -1.5), "target": Vector3(5.8, 4.8, -0.9), "col": Color(1.0, 0.42, 0.12, 1.0), "kind": "fire"},
		{"name": "Sylvaris", "pos": Vector3(-7.8, 5.2, 4.2), "target": Vector3(-2.6, 3.2, -0.7), "col": Color(0.32, 0.98, 0.44, 1.0), "kind": "briar"},
	]
	for spec in boss_specs:
		var col: Color = spec["col"]
		var b_node: Node3D = Node3D.new()
		b_node.name = str(spec["name"])
		b_node.position = spec["pos"]
		_bosses_root.add_child(b_node)

		var dark_arm: StandardMaterial3D = _make_pbr_stone(Color(0.14, 0.13, 0.19, 1.0).lerp(col, 0.20), "forged_steel", 1.4, 0.38)
		var glow_mat: StandardMaterial3D = LowPolyMeshes.make_mat(col, 0.1, 0.18, col, 3.6)

		# Sculpted towering 3D boss figure (robes/armor torso, pauldrons, horned head, glowing eyes & weapon/halo)
		LowPolyMeshes.add_detail(b_node, "Torso", LowPolyMeshes.lathe("ti_bt_" + str(spec["name"]), [Vector3(0.45, -1.8, 1.0), Vector3(1.15, 0.0, 1.0), Vector3(1.35, 1.4, 1.0), Vector3(0.85, 2.0, 1.0)], 8), dark_arm, Vector3.ZERO)
		LowPolyMeshes.add_detail(b_node, "Head", LowPolyMeshes.sculpted_sphere("ti_bh", 0.58, 0.66, 0.58, 10, 14), dark_arm, Vector3(0.0, 2.45, 0.0))
		LowPolyMeshes.add_detail(b_node, "EyeL", LowPolyMeshes.crystal("ti_be", 0.10, 0.22, 4), glow_mat, Vector3(-0.22, 2.48, -0.52), Vector3(0.0, 0.0, 90.0))
		LowPolyMeshes.add_detail(b_node, "EyeR", LowPolyMeshes.crystal("ti_be", 0.10, 0.22, 4), glow_mat, Vector3(0.22, 2.48, -0.52), Vector3(0.0, 0.0, 90.0))
		for sx in [-1.0, 1.0]:
			LowPolyMeshes.add_detail(b_node, "Pauldron_%d" % int(sx), LowPolyMeshes.sculpted_sphere("ti_bp", 0.62, 0.52, 0.62, 8, 12), dark_arm, Vector3(sx * 1.45, 1.45, 0.0))
			LowPolyMeshes.add_detail(b_node, "Horn_%d" % int(sx), LowPolyMeshes.crystal("ti_bhr", 0.16, 1.15, 5), glow_mat, Vector3(sx * 0.48, 3.15, 0.0), Vector3(0.0, 0.0, -sx * 24.0))
		# Halo ring behind Azaroth / elemental core in front of others
		if str(spec["kind"]) == "void":
			for hi in range(10):
				var ha: float = float(hi) * (TAU / 10.0)
				LowPolyMeshes.add_detail(b_node, "HaloSeg_%d" % hi, LowPolyMeshes.beveled_block("ti_hs", Vector3(0.65, 0.22, 0.22), 0.03), glow_mat, Vector3(cos(ha) * 2.1, 2.1 + sin(ha) * 2.1, 0.55), Vector3(0.0, 0.0, rad_to_deg(ha) + 90.0))
		else:
			LowPolyMeshes.add_detail(b_node, "Core", LowPolyMeshes.crystal("ti_bc", 0.48, 1.25, 6), glow_mat, Vector3(0.0, 0.9, -1.25))

		var b_light: OmniLight3D = OmniLight3D.new()
		b_light.light_color = col
		b_light.light_energy = 3.2
		b_light.omni_range = 14.0
		b_node.add_child(b_light)
		var b_dir: Vector3 = ((spec["target"] as Vector3) - (spec["pos"] as Vector3)).normalized()
		var b_up: Vector3 = Vector3.FORWARD if absf(b_dir.dot(Vector3.UP)) > 0.94 else Vector3.UP
		b_node.look_at(spec["target"], b_up)
		_boss_nodes.append({"node": b_node, "base_pos": spec["pos"], "target": spec["target"]})

		# 3D Siege Energy Beam connecting boss to castle target
		var start_p: Vector3 = spec["pos"]
		var end_p: Vector3 = spec["target"]
		var beam_len: float = start_p.distance_to(end_p)
		var beam_holder: Node3D = Node3D.new()
		beam_holder.position = (start_p + end_p) * 0.5
		_bosses_root.add_child(beam_holder)
		beam_holder.look_at(end_p, b_up)
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.26
		cyl.bottom_radius = 0.44
		cyl.height = beam_len
		var beam_mat: StandardMaterial3D = LowPolyMeshes.make_mat(col.lerp(Color.WHITE, 0.45), 0.0, 0.1, col, 4.8)
		beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam_mat.albedo_color.a = 0.88
		var bmi: MeshInstance3D = MeshInstance3D.new()
		bmi.mesh = cyl
		bmi.material_override = beam_mat
		bmi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		beam_holder.add_child(bmi)
		beam_holder.visible = false
		_beam_nodes.append(beam_holder)

	# Central blinding explosion sphere during castle shatter
	var imp_mesh: SphereMesh = SphereMesh.new()
	imp_mesh.radius = 2.6
	imp_mesh.height = 5.2
	var imp_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.72, 0.34, 0.75), 0.0, 0.1, Color(1.0, 0.55, 0.16, 1.0), 4.5)
	imp_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_impact_orb = MeshInstance3D.new()
	_impact_orb.mesh = imp_mesh
	_impact_orb.material_override = imp_mat
	_impact_orb.position = Vector3(0.0, 5.2, -4.5)
	_impact_orb.visible = false
	add_child(_impact_orb)


func _build_four_fortresses() -> void:
	var fort_root: Node3D = Node3D.new()
	fort_root.name = "FourBossFortresses"
	add_child(fort_root)

	# 1. Far Left: Frostpeak Glacial Spire
	var frost_s: StandardMaterial3D = _make_pbr_stone(Color(0.32, 0.50, 0.68, 1.0), "dungeon_stone", 0.9, 0.48)
	var frost_g: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.44, 0.94, 1.0, 1.0), 0.1, 0.18, Color(0.40, 0.92, 1.0, 1.0), 3.4)
	var f1: Node3D = Node3D.new()
	f1.position = Vector3(-14.5, -24.0, -24.5)
	fort_root.add_child(f1)
	LowPolyMeshes.add_detail(f1, "Base", LowPolyMeshes.beveled_block("tf1_b", Vector3(7.4, 9.6, 6.2), 0.25), frost_s, Vector3(0.0, 4.8, 0.0))
	LowPolyMeshes.add_detail(f1, "Keep", LowPolyMeshes.beveled_block("tf1_k", Vector3(4.6, 7.6, 4.4), 0.2), frost_s, Vector3(0.0, 11.4, 0.0))
	LowPolyMeshes.add_detail(f1, "SpireC", LowPolyMeshes.crystal("tf1_sc", 1.9, 10.5, 6), frost_s, Vector3(0.0, 18.2, 0.0))
	LowPolyMeshes.add_detail(f1, "SpireL", LowPolyMeshes.crystal("tf1_sl", 1.2, 7.4, 5), frost_g, Vector3(-3.0, 11.2, 0.8), Vector3(0.0, 0.0, 14.0))
	LowPolyMeshes.add_detail(f1, "SpireR", LowPolyMeshes.crystal("tf1_sr", 1.2, 7.0, 5), frost_g, Vector3(3.0, 11.0, 0.8), Vector3(0.0, 0.0, -14.0))
	LowPolyMeshes.add_detail(f1, "Win", LowPolyMeshes.beveled_block("tf1_w", Vector3(1.1, 3.8, 0.3), 0.04), frost_g, Vector3(0.0, 11.2, 2.25))
	_add_sky_beacon(f1, Vector3(0.0, 22.0, 0.0), Color(0.44, 0.94, 1.0, 0.24))
	_fort_nodes.append(f1)
	_fort_base_y.append(0.0)

	# 2. Center-Left: Whispering Void Citadel
	var void_s: StandardMaterial3D = _make_pbr_stone(Color(0.20, 0.14, 0.30, 1.0), "dungeon_stone", 0.9, 0.62)
	var void_g: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.86, 0.34, 1.0, 1.0), 0.1, 0.16, Color(0.84, 0.32, 1.0, 1.0), 3.6)
	var f2: Node3D = Node3D.new()
	f2.position = Vector3(-5.0, -28.0, -28.5)
	fort_root.add_child(f2)
	LowPolyMeshes.add_detail(f2, "Base", LowPolyMeshes.beveled_block("tf2_b", Vector3(7.8, 11.4, 6.8), 0.25), void_s, Vector3(0.0, 5.7, 0.0))
	LowPolyMeshes.add_detail(f2, "Spire", LowPolyMeshes.lathe("tf2_sp", [Vector3(2.9, 0.0, 1.0), Vector3(2.1, 8.6, 1.0), Vector3(0.55, 14.5, 1.0), Vector3(0.0, 16.5, 1.0)], 8), void_s, Vector3(0.0, 10.2, 0.0))
	for sx in [-1.0, 1.0]:
		LowPolyMeshes.add_detail(f2, "Buttress_%d" % int(sx), LowPolyMeshes.beveled_block("tf2_bt", Vector3(1.6, 12.2, 2.2), 0.12), void_s, Vector3(sx * 3.8, 6.1, 1.2), Vector3(0.0, 0.0, sx * 8.0))
	LowPolyMeshes.add_detail(f2, "Lancet", LowPolyMeshes.beveled_block("tf2_ln", Vector3(1.0, 5.2, 0.3), 0.04), void_g, Vector3(0.0, 10.8, 3.4))
	_void_halo_outer = Node3D.new()
	_void_halo_outer.position = Vector3(0.0, 22.8, 0.0)
	f2.add_child(_void_halo_outer)
	for hi in range(10):
		var ha: float = float(hi) * (TAU / 10.0)
		LowPolyMeshes.add_detail(_void_halo_outer, "HO_%d" % hi, LowPolyMeshes.beveled_block("tf2_ho", Vector3(1.4, 0.44, 0.44), 0.06), void_g, Vector3(cos(ha) * 3.3, sin(ha) * 3.3, 0.0), Vector3(0.0, 0.0, rad_to_deg(ha) + 90.0))
	_void_halo_inner = Node3D.new()
	_void_halo_inner.position = Vector3(0.0, 22.8, 0.0)
	f2.add_child(_void_halo_inner)
	for hi in range(6):
		var ha: float = float(hi) * (TAU / 6.0)
		LowPolyMeshes.add_detail(_void_halo_inner, "HI_%d" % hi, LowPolyMeshes.beveled_block("tf2_hi", Vector3(0.9, 0.30, 0.30), 0.04), void_g, Vector3(cos(ha) * 1.9, sin(ha) * 1.9, 0.0), Vector3(0.0, 0.0, rad_to_deg(ha) + 90.0))
	_add_sky_beacon(f2, Vector3(0.0, 24.0, 0.0), Color(0.84, 0.34, 1.0, 0.24))
	_fort_nodes.append(f2)
	_fort_base_y.append(0.0)

	# 3. Center-Right: Obsidian Crucible Volcanic Foundry
	var fire_s: StandardMaterial3D = _make_pbr_stone(Color(0.24, 0.17, 0.16, 1.0), "dungeon_stone", 0.9, 0.72)
	var fire_g: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.42, 0.12, 1.0), 0.05, 0.2, Color(1.0, 0.38, 0.08, 1.0), 3.8)
	var f3: Node3D = Node3D.new()
	f3.position = Vector3(5.2, -26.0, -27.5)
	fort_root.add_child(f3)
	LowPolyMeshes.add_detail(f3, "Bastion", LowPolyMeshes.beveled_block("tf3_b", Vector3(8.6, 11.2, 6.4), 0.24), fire_s, Vector3(0.0, 5.6, 0.0))
	LowPolyMeshes.add_detail(f3, "Upper", LowPolyMeshes.beveled_block("tf3_u", Vector3(6.2, 5.8, 5.0), 0.20), fire_s, Vector3(0.0, 13.5, 0.0))
	for sx in [-1.0, 1.0]:
		LowPolyMeshes.add_detail(f3, "Stack_%d" % int(sx), LowPolyMeshes.beveled_block("tf3_st", Vector3(2.0, 9.2, 2.0), 0.14), fire_s, Vector3(sx * 3.1, 15.6, 0.0))
		LowPolyMeshes.add_detail(f3, "StackGlow_%d" % int(sx), LowPolyMeshes.crystal("tf3_sg", 0.8, 2.0, 6), fire_g, Vector3(sx * 3.1, 20.4, 0.0))
	LowPolyMeshes.add_detail(f3, "LavaFall", LowPolyMeshes.beveled_block("tf3_lv", Vector3(1.8, 11.0, 0.38), 0.05), fire_g, Vector3(0.0, 6.4, 3.25))
	LowPolyMeshes.add_detail(f3, "Crown", LowPolyMeshes.crystal("tf3_cr", 1.5, 4.2, 6), fire_g, Vector3(0.0, 17.8, 0.0))
	_add_sky_beacon(f3, Vector3(0.0, 21.0, 0.0), Color(1.0, 0.42, 0.12, 0.24))
	_fort_nodes.append(f3)
	_fort_base_y.append(0.0)

	# 4. Far Right: Overgrown Briar Sanctum
	var briar_s: StandardMaterial3D = _make_pbr_stone(Color(0.24, 0.34, 0.25, 1.0), "dungeon_stone", 0.9, 0.78)
	var briar_g: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.32, 0.98, 0.44, 1.0), 0.05, 0.22, Color(0.28, 0.96, 0.42, 1.0), 3.2)
	var f4: Node3D = Node3D.new()
	f4.position = Vector3(14.8, -23.0, -24.0)
	fort_root.add_child(f4)
	LowPolyMeshes.add_detail(f4, "Tier1", LowPolyMeshes.beveled_block("tf4_1", Vector3(8.2, 5.4, 6.8), 0.22), briar_s, Vector3(0.0, 2.7, 0.0))
	LowPolyMeshes.add_detail(f4, "Tier2", LowPolyMeshes.beveled_block("tf4_2", Vector3(5.8, 5.4, 5.0), 0.18), briar_s, Vector3(0.0, 7.8, 0.0))
	LowPolyMeshes.add_detail(f4, "Tier3", LowPolyMeshes.beveled_block("tf4_3", Vector3(3.8, 4.4, 3.6), 0.16), briar_s, Vector3(0.0, 12.2, 0.0))
	LowPolyMeshes.add_detail(f4, "Crown", LowPolyMeshes.crystal("tf4_c", 1.8, 7.2, 6), briar_g, Vector3(0.0, 16.8, 0.0))
	for sx in [-1.0, 1.0]:
		LowPolyMeshes.add_detail(f4, "Thorn_%d" % int(sx), LowPolyMeshes.crystal("tf4_th", 0.85, 6.2, 5), briar_g, Vector3(sx * 3.2, 9.2, 1.4), Vector3(0.0, 0.0, -sx * 24.0))
	LowPolyMeshes.add_detail(f4, "Gate", LowPolyMeshes.beveled_block("tf4_g", Vector3(1.4, 3.6, 0.4), 0.05), briar_g, Vector3(0.0, 4.2, 3.45))
	_add_sky_beacon(f4, Vector3(0.0, 20.0, 0.0), Color(0.32, 0.98, 0.44, 0.22))
	_fort_nodes.append(f4)
	_fort_base_y.append(0.0)


func _add_sky_beacon(parent: Node3D, pos: Vector3, col: Color) -> void:
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 1.6
	cyl.bottom_radius = 0.45
	cyl.height = 38.0
	var bmat: StandardMaterial3D = StandardMaterial3D.new()
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bmat.albedo_color = col
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.mesh = cyl
	mi.material_override = bmat
	mi.position = pos + Vector3(0.0, 18.0, 0.0)
	parent.add_child(mi)


func _build_particles_and_debris() -> void:
	# 24 tumbling 3D stone masonry chunks ejected during castle collapse
	var deb_mat: StandardMaterial3D = _make_pbr_stone(Color(0.42, 0.39, 0.42, 1.0), "dungeon_stone", 1.2, 0.85)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 4041
	for i in range(24):
		var mi: MeshInstance3D = MeshInstance3D.new()
		var sz: float = rng.randf_range(0.35, 0.85)
		mi.mesh = LowPolyMeshes.beveled_block("ti_deb_%d" % (i % 4), Vector3(sz, sz * 0.78, sz * 0.9), 0.06)
		mi.material_override = deb_mat
		mi.visible = false
		add_child(mi)
		_debris_chunks.append({
			"node": mi,
			"origin": Vector3(rng.randf_range(-5.5, 5.5), rng.randf_range(3.5, 8.5), -4.5 + rng.randf_range(-2.5, 3.5)),
			"vel": Vector3(rng.randf_range(-7.5, 7.5), rng.randf_range(4.5, 11.5), rng.randf_range(-4.0, 8.5)),
			"spin": Vector3(rng.randf_range(-5.0, 5.0), rng.randf_range(-5.0, 5.0), rng.randf_range(-5.0, 5.0)),
			"delay": rng.randf_range(0.0, 1.8),
		})

	# 5 smoldering 3D fire & smoke plumes inside the ruined castle
	var plume_positions: Array = [
		Vector3(0.0, 3.4, -4.5),
		Vector3(-5.2, 2.8, -1.2),
		Vector3(5.2, 2.8, -1.2),
		Vector3(-3.0, 2.4, -3.5),
		Vector3(3.2, 2.4, -3.5),
	]
	for p in plume_positions:
		var cp: CPUParticles3D = CPUParticles3D.new()
		cp.position = p
		cp.amount = 22
		cp.lifetime = 2.4
		cp.emitting = false
		cp.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		cp.emission_sphere_radius = 1.2
		cp.direction = Vector3(0.0, 1.0, 0.0)
		cp.spread = 22.0
		cp.gravity = Vector3(0.0, 0.4, 0.0)
		cp.initial_velocity_min = 1.4
		cp.initial_velocity_max = 3.2
		cp.scale_amount_min = 0.55
		cp.scale_amount_max = 1.45
		var sm: SphereMesh = SphereMesh.new()
		sm.radius = 0.45
		sm.height = 0.9
		sm.radial_segments = 8
		sm.rings = 6
		var fmat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.48, 0.14, 0.78), 0.0, 0.6, Color(1.0, 0.36, 0.08, 1.0), 2.4)
		fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		cp.mesh = sm
		cp.material_override = fmat
		add_child(cp)
		_fire_plumes.append(cp)

	# Ambient rising embers across the valley
	_ember_particles = CPUParticles3D.new()
	_ember_particles.position = Vector3(0.0, 0.5, -2.0)
	_ember_particles.amount = 48
	_ember_particles.lifetime = 5.5
	_ember_particles.emitting = true
	_ember_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_ember_particles.emission_box_extents = Vector3(16.0, 1.0, 12.0)
	_ember_particles.direction = Vector3(0.15, 1.0, 0.1)
	_ember_particles.spread = 28.0
	_ember_particles.gravity = Vector3(0.0, 0.2, 0.0)
	_ember_particles.initial_velocity_min = 0.8
	_ember_particles.initial_velocity_max = 2.0
	var em: BoxMesh = BoxMesh.new()
	em.size = Vector3(0.10, 0.10, 0.10)
	var emat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.68, 0.24, 1.0), 0.0, 0.2, Color(1.0, 0.54, 0.14, 1.0), 3.2)
	_ember_particles.mesh = em
	_ember_particles.material_override = emat
	add_child(_ember_particles)


func _process(delta: float) -> void:
	_ambient_t += delta
	if not finished:
		t += delta
		if t >= INTRO_DURATION:
			t = INTRO_DURATION
			finished = true
	_apply_frame(t)


func _apply_frame(ct: float) -> void:
	var storm_p: float = clampf((ct - 1.5) / 2.8, 0.0, 1.0)
	var ruin_p: float = clampf((ct - 3.6) / 4.0, 0.0, 1.0)
	var rise_p: float = clampf((ct - 7.8) / 5.4, 0.0, 1.0)
	var ease_ruin: float = ease(ruin_p, 1.35)
	var ease_rise: float = ease(rise_p, 0.45)

	# Cinematic one-shot SFX cues
	if ct >= 2.9 and not _sfx_fired[0]:
		_sfx_fired[0] = true
		SoundManager.play_sfx("boss_roar", 0.45, 0.84, 0.02)
	if ct >= 4.0 and not _sfx_fired[1]:
		_sfx_fired[1] = true
		SoundManager.play_sfx("boss_slam", 0.55, 0.88, 0.02)
	if ct >= 6.0 and not _sfx_fired[2]:
		_sfx_fired[2] = true
		SoundManager.play_sfx("hit_fire", 0.50, 0.86, 0.02)
	if ct >= 8.0 and not _sfx_fired[3]:
		_sfx_fired[3] = true
		SoundManager.play_sfx("gate_slide", 0.52, 0.72, 0.02)

	# 1. Dynamic sky & sun shift from twilight to apocalyptic dusk
	if _sky_mat:
		_sky_mat.sky_top_color = Color(0.11, 0.14, 0.28, 1.0).lerp(Color(0.06, 0.03, 0.12, 1.0), storm_p)
		_sky_mat.sky_horizon_color = Color(0.56, 0.42, 0.36, 1.0).lerp(Color(0.42, 0.16, 0.18, 1.0), storm_p)
		_sky_mat.ground_horizon_color = Color(0.24, 0.19, 0.20, 1.0).lerp(Color(0.18, 0.08, 0.12, 1.0), storm_p)
	if _sun:
		_sun.light_color = Color(1.0, 0.86, 0.66, 1.0).lerp(Color(0.95, 0.52, 0.38, 1.0), storm_p)
		_sun.light_energy = lerpf(1.05, 0.72, storm_p)

	# 2. Castle collapse animation (towers tilt/sink, upper keep splits & crashes)
	if _keep_upper:
		_keep_upper.position = Vector3(ease_ruin * 0.6, lerpf(5.0, -3.2, ease_ruin), -0.4 - ease_ruin * 0.8)
		_keep_upper.rotation_degrees = Vector3(ease_ruin * 24.0, ease_ruin * 14.0, -ease_ruin * 18.0)
	if _tower_fl:
		_tower_fl.position = Vector3(-5.8, lerpf(1.2, -3.8, ease_ruin), 3.6)
		_tower_fl.rotation_degrees = Vector3(ease_ruin * 14.0, 0.0, ease_ruin * 22.0)
	if _tower_fr:
		_tower_fr.position = Vector3(5.8, lerpf(1.2, -4.4, ease_ruin), 3.6)
		_tower_fr.rotation_degrees = Vector3(-ease_ruin * 12.0, 0.0, -ease_ruin * 26.0)
	if _tower_bl:
		_tower_bl.position = Vector3(-5.4, lerpf(1.2, -3.4, ease_ruin), -3.4)
		_tower_bl.rotation_degrees = Vector3(-ease_ruin * 16.0, 0.0, ease_ruin * 18.0)
	if _tower_br:
		_tower_br.position = Vector3(5.4, lerpf(1.2, -3.8, ease_ruin), -3.4)
		_tower_br.rotation_degrees = Vector3(ease_ruin * 10.0, 0.0, -ease_ruin * 20.0)
	if _front_wall:
		_front_wall.position = Vector3(0.0, lerpf(1.2, -1.6, ease_ruin), 3.8)
		_front_wall.rotation_degrees = Vector3(ease_ruin * 9.0, 0.0, ease_ruin * 3.0)
	for wm in _castle_window_mats:
		var m: StandardMaterial3D = wm as StandardMaterial3D
		m.emission = Color(1.0, 0.76, 0.28, 1.0).lerp(Color(1.0, 0.28, 0.06, 1.0), ruin_p)
		m.emission_energy_multiplier = lerpf(2.2, 0.9, ruin_p)

	# 3. Siege bosses appear during Act II and dissolve cleanly as Fortresses rise
	var boss_vis: bool = (ct >= 2.6 and ct <= 9.2)
	_bosses_root.visible = boss_vis
	if boss_vis:
		var b_in: float = clampf((ct - 2.6) / 1.0, 0.0, 1.0)
		var b_out: float = clampf((9.2 - ct) / 1.1, 0.0, 1.0)
		var b_sc: float = maxf(0.01, minf(b_in, b_out))
		for bi in range(_boss_nodes.size()):
			var bdict: Dictionary = _boss_nodes[bi]
			var bn: Node3D = bdict["node"] as Node3D
			var bp: Vector3 = bdict["base_pos"]
			bn.position = bp + Vector3(0.0, (1.0 - b_in) * 6.0 + sin(_ambient_t * 2.8 + float(bi)) * 0.45, 0.0)
			bn.scale = Vector3.ONE * b_sc
		var firing: bool = (ct >= 3.5 and ct <= 7.6)
		for bm in _beam_nodes:
			var bn: Node3D = bm as Node3D
			bn.visible = firing
			if firing:
				var pulse_s: float = 0.85 + 0.35 * sin(_ambient_t * 26.0)
				bn.scale = Vector3(pulse_s, pulse_s, 1.0)
		_impact_orb.visible = firing
		if firing:
			var io_s: float = 0.75 + 0.45 * sin(_ambient_t * 18.0) + ruin_p * 0.65
			_impact_orb.scale = Vector3.ONE * io_s
	else:
		_impact_orb.visible = false

	# Dynamic explosion / smoldering fire light
	if ct >= 3.5 and ct <= 7.8:
		_explosion_light.light_energy = 5.5 + 3.5 * sin(_ambient_t * 22.0)
	elif ct > 7.8:
		_explosion_light.light_energy = 2.4 + 0.6 * sin(_ambient_t * 6.8)
	else:
		_explosion_light.light_energy = 0.0

	# Fire plumes ignite at 3.8s and stay burning gently on the ruined castle!
	var plumes_on: bool = (ct >= 3.8)
	for cp in _fire_plumes:
		(cp as CPUParticles3D).emitting = plumes_on

	# Tumbling 3D stone debris chunks during destruction
	for d in _debris_chunks:
		var dn: MeshInstance3D = d["node"] as MeshInstance3D
		var dt: float = ct - (3.8 + float(d["delay"]))
		if dt <= 0.0:
			dn.visible = false
		else:
			dn.visible = true
			var sim_t: float = minf(dt, 2.8)
			var orig: Vector3 = d["origin"]
			var vel: Vector3 = d["vel"]
			var pos: Vector3 = orig + vel * sim_t + Vector3(0.0, -9.8 * 0.5 * sim_t * sim_t, 0.0)
			if pos.y < 0.35:
				pos.y = 0.35
			dn.position = pos
			var spin: Vector3 = d["spin"]
			dn.rotation = spin * minf(dt, 1.8)

	# 4. Rise of the Four Boss Fortresses (staggered slightly for epic scale, then HELD forever!)
	for fi in range(_fort_nodes.size()):
		var fn: Node3D = _fort_nodes[fi] as Node3D
		var f_start_y: float = -24.0 - float(fi % 2) * 3.0
		var local_p: float = clampf((ct - (7.8 + float(fi) * 0.35)) / 4.2, 0.0, 1.0)
		var local_e: float = ease(local_p, 0.42)
		fn.position.y = lerpf(f_start_y, float(_fort_base_y[fi]), local_e)
	_fort_glow_light.light_energy = ease_rise * 4.2 * (0.9 + 0.1 * sin(_ambient_t * 2.4))

	if _void_halo_outer:
		_void_halo_outer.rotation.z = _ambient_t * 0.45
	if _void_halo_inner:
		_void_halo_inner.rotation.z = -_ambient_t * 0.72

	# 5. Cinematic Camera3D choreography + shake + calm breathing hold at the end
	var shake: Vector3 = Vector3.ZERO
	if ct >= 3.6 and ct <= 7.8:
		var smag: float = 0.38 * sin(clampf((ct - 3.6) / 4.2, 0.0, 1.0) * PI)
		shake = Vector3(sin(_ambient_t * 44.0) * smag, cos(_ambient_t * 38.0) * smag, 0.0)
	elif ct >= 7.8 and ct < INTRO_DURATION:
		var smag2: float = 0.22 * sin(clampf((ct - 7.8) / 5.2, 0.0, 1.0) * PI)
		shake = Vector3(cos(_ambient_t * 32.0) * smag2, sin(_ambient_t * 28.0) * smag2, 0.0)

	var cam_pos: Vector3
	var cam_look: Vector3
	if ct < 2.8:
		var p: float = ease(ct / 2.8, 0.6)
		cam_pos = Vector3(lerpf(-2.4, 0.0, p), lerpf(5.8, 4.6, p), lerpf(16.2, 12.2, p))
		cam_look = Vector3(0.0, lerpf(4.2, 5.0, p), -4.5)
	elif ct < 7.8:
		var p: float = (ct - 2.8) / 5.0
		cam_pos = Vector3(sin(p * PI) * 3.8, lerpf(4.6, 5.2, p), lerpf(12.2, 14.5, p))
		cam_look = Vector3(0.0, lerpf(5.0, 4.4, p), -4.5)
	else:
		var p: float = ease(clampf((ct - 7.8) / (INTRO_DURATION - 7.8), 0.0, 1.0), 0.5)
		var sway_x: float = sin(_ambient_t * 0.28) * 0.65 if finished else 0.0
		var sway_y: float = cos(_ambient_t * 0.22) * 0.18 if finished else 0.0
		cam_pos = Vector3(sway_x, lerpf(5.2, 6.4, p) + sway_y, lerpf(14.5, 18.8, p))
		cam_look = Vector3(0.0, lerpf(4.4, 7.6, p), lerpf(-4.5, -18.0, p))

	_cam.position = cam_pos + shake
	_cam.look_at(cam_look, Vector3.UP)
