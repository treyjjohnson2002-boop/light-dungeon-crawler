class_name MenuTrophyHallScene
extends Node3D
## Live animated 3D Trophy Hall diorama shown behind the Main Menu's Trophy Tab.
## Displays 5 illuminated Boss Trophy pedestals (unlocked & ignited once slain),
## dynamically growing floor trophy piles for regular enemy & spawner kills,
## flickering golden braziers, drifting luminous embers, and smooth camera focus!

var _cam: Camera3D
var _default_cam_pos: Vector3 = Vector3(0.35, 3.05, 7.25)
var _default_cam_look: Vector3 = Vector3(-0.35, 1.50, -1.35)
var _target_cam_pos: Vector3 = Vector3(0.35, 3.05, 7.25)
var _target_cam_look: Vector3 = Vector3(-0.35, 1.50, -1.35)
var _current_look: Vector3 = Vector3(-0.35, 1.50, -1.35)

var _pedestals: Dictionary = {} # boss_id -> {"root", "trophy_pivot", "light", "label", "accent", "pos"}
var _braziers: Array = []
var _kill_piles_root: Node3D = null
var _env: Environment = null
var _focused_boss_id: String = ""
var _time: float = 0.0


func _ready() -> void:
	_build_environment()
	_build_hall_architecture()
	_build_braziers()
	_build_ambient_embers()
	_build_boss_pedestals()
	_kill_piles_root = Node3D.new()
	_kill_piles_root.name = "KillPilesRoot"
	add_child(_kill_piles_root)
	refresh_trophies()
	GameState.visual_settings_changed.connect(_apply_brightness)


func _apply_brightness() -> void:
	GameState.apply_brightness_to_environment(_env, 1.15, 0.58)


func _build_environment() -> void:
	var world_env: WorldEnvironment = WorldEnvironment.new()
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.032, 0.055, 1.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.27, 0.36, 1.0)
	env.ambient_light_energy = 0.58
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.78
	env.glow_strength = 1.08
	env.glow_bloom = 0.30
	env.fog_enabled = true
	env.fog_light_color = Color(0.08, 0.06, 0.11, 1.0)
	env.fog_density = 0.020
	_env = env
	_apply_brightness()
	world_env.environment = env
	add_child(world_env)

	var dir_light: DirectionalLight3D = DirectionalLight3D.new()
	dir_light.light_color = Color(1.0, 0.88, 0.72, 1.0)
	dir_light.light_energy = 0.52
	dir_light.rotation_degrees = Vector3(-44.0, -28.0, 0.0)
	add_child(dir_light)

	_cam = Camera3D.new()
	_cam.current = true
	_cam.fov = 46.0
	add_child(_cam)
	_cam.position = _default_cam_pos
	_cam.look_at(_default_cam_look, Vector3.UP)


func _build_hall_architecture() -> void:
	var floor_mat: StandardMaterial3D = StandardMaterial3D.new()
	floor_mat.albedo_color = Color(0.20, 0.18, 0.24, 1.0)
	floor_mat.roughness = 0.86
	DungeonTextures.apply_floor_texture(floor_mat, "citadel")

	var wall_mat: StandardMaterial3D = StandardMaterial3D.new()
	wall_mat.albedo_color = Color(0.22, 0.19, 0.26, 1.0)
	wall_mat.roughness = 0.88
	DungeonTextures.apply_wall_texture(wall_mat, 0.45, "citadel")

	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.88, 0.68, 0.24, 1.0), 0.72, 0.32)
	var carpet_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.42, 0.10, 0.16, 1.0), 0.04, 0.88)

	# Hall floor slab
	var floor_box: BoxMesh = BoxMesh.new()
	floor_box.size = Vector3(24.0, 0.6, 20.0)
	floor_box.material = floor_mat
	var floor_mi: MeshInstance3D = MeshInstance3D.new()
	floor_mi.mesh = floor_box
	floor_mi.position = Vector3(0.0, -0.3, -1.0)
	add_child(floor_mi)

	# Royal crimson Trophy Hall runner carpet with golden trim
	LowPolyMeshes.add_detail(self, "Carpet", LowPolyMeshes.beveled_block("th_carpet", Vector3(3.4, 0.05, 11.5), 0.01), carpet_mat, Vector3(-1.05, 0.025, -0.4))
	for sx in [-1.74, 1.74]:
		LowPolyMeshes.add_detail(self, "CarpetTrim_%s" % str(sx), LowPolyMeshes.beveled_block("th_ctrim", Vector3(0.14, 0.06, 11.6), 0.01), gold_mat, Vector3(-1.05 + sx, 0.03, -0.4))

	# Curved back apse walls + vaulted pillars framing the Trophy Hall on the left side of screen
	var back_wall: BoxMesh = BoxMesh.new()
	back_wall.size = Vector3(24.0, 8.0, 1.0)
	back_wall.material = wall_mat
	var bw_mi: MeshInstance3D = MeshInstance3D.new()
	bw_mi.mesh = back_wall
	bw_mi.position = Vector3(0.0, 4.0, -6.4)
	add_child(bw_mi)

	var left_wall: BoxMesh = BoxMesh.new()
	left_wall.size = Vector3(1.0, 8.0, 18.0)
	left_wall.material = wall_mat
	var lw_mi: MeshInstance3D = MeshInstance3D.new()
	lw_mi.mesh = left_wall
	lw_mi.position = Vector3(-7.4, 4.0, -0.5)
	add_child(lw_mi)

	# Sculpted gothic stone columns along the apse
	var col_mesh: ArrayMesh = LowPolyMeshes.lathe("th_column", [
		Vector3(0.58, 0.0, 0.78),
		Vector3(0.46, 0.45, 0.90),
		Vector3(0.40, 5.4, 1.00),
		Vector3(0.58, 5.9, 1.08),
	], 8)
	for c_pos in [
		Vector3(-5.8, 0.0, -5.4),
		Vector3(-3.2, 0.0, -5.6),
		Vector3(0.8, 0.0, -5.6),
		Vector3(4.6, 0.0, -5.4),
		Vector3(-6.4, 0.0, -1.6),
		Vector3(-6.4, 0.0, 2.2),
	]:
		LowPolyMeshes.add_detail(self, "HallCol_%s" % str(c_pos), col_mesh, wall_mat, c_pos)
		LowPolyMeshes.add_detail(self, "ColRing_%s" % str(c_pos), LowPolyMeshes.beveled_block("th_col_ring", Vector3(1.12, 0.22, 1.12), 0.04), gold_mat, c_pos + Vector3(0.0, 0.42, 0.0))

	# Raised rear dais for the Grand Final Boss pedestal (Azaroth)
	LowPolyMeshes.add_detail(
		self, "GrandDais",
		LowPolyMeshes.beveled_block("th_dais", Vector3(5.8, 0.42, 3.2), 0.08, Vector2(0.92, 0.92), Vector2(1.04, 1.04)),
		wall_mat, Vector3(-1.05, 0.21, -3.5)
	)
	LowPolyMeshes.add_detail(
		self, "GrandDaisTrim",
		LowPolyMeshes.beveled_block("th_dais_trim", Vector3(5.9, 0.08, 3.3), 0.02),
		gold_mat, Vector3(-1.05, 0.42, -3.5)
	)


func _build_braziers() -> void:
	var iron_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.18, 0.16, 0.22, 1.0), 0.72, 0.42)
	var positions: Array = [
		Vector3(-5.0, 0.0, -3.6),
		Vector3(2.8, 0.0, -3.6),
		Vector3(-5.3, 0.0, 1.4),
		Vector3(2.6, 0.0, 1.8),
	]
	for i in range(positions.size()):
		var pos: Vector3 = positions[i]
		var root: Node3D = Node3D.new()
		root.position = pos
		add_child(root)

		LowPolyMeshes.add_detail(
			root, "Stand",
			LowPolyMeshes.lathe("th_brazier_stand", [
				Vector3(0.32, 0.0, 0.8), Vector3(0.16, 1.35, 1.0), Vector3(0.46, 1.62, 1.08), Vector3(0.36, 1.72, 1.0)
			], 7),
			iron_mat, Vector3.ZERO
		)

		var f_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
			Color(1.0, 0.82, 0.42, 1.0), 0.0, 0.3,
			Color(1.0, 0.64, 0.18, 1.0), 3.4
		)
		var flame: MeshInstance3D = LowPolyMeshes.add_detail(
			root, "Flame",
			LowPolyMeshes.crystal("th_flame", 0.22, 0.62, 5),
			f_mat, Vector3(0.0, 1.98, 0.0)
		)

		var light: OmniLight3D = OmniLight3D.new()
		light.position = Vector3(0.0, 2.45, 0.0)
		light.light_color = Color(1.0, 0.72, 0.32, 1.0)
		light.light_energy = 2.4
		light.omni_range = 10.5
		root.add_child(light)
		_braziers.append({"light": light, "flame": flame, "phase": float(i) * 1.7})


func _build_ambient_embers() -> void:
	var embers: CPUParticles3D = CPUParticles3D.new()
	embers.name = "HallEmbers"
	embers.position = Vector3(-1.0, 0.6, -1.2)
	embers.amount = 48
	embers.lifetime = 4.6
	embers.preprocess = 2.0
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(5.2, 0.5, 4.4)
	embers.direction = Vector3(0.0, 1.0, 0.0)
	embers.spread = 24.0
	embers.gravity = Vector3(0.0, 0.14, 0.0)
	embers.initial_velocity_min = 0.25
	embers.initial_velocity_max = 0.72

	var e_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.80, 0.38, 0.75), 0.0, 0.3,
		Color(1.0, 0.66, 0.24, 1.0), 2.8, true
	)
	var mote: BoxMesh = BoxMesh.new()
	mote.size = Vector3(0.065, 0.065, 0.065)
	mote.material = e_mat
	embers.mesh = mote
	add_child(embers)


func _build_boss_pedestals() -> void:
	# Semicircle framed on the left half of the viewport so MainPanel on the right never blocks them
	var specs: Array = [
		{"id": "boss_cultist_god", "pos": Vector3(-1.05, 0.42, -3.55), "height": 1.48, "color": Color(0.84, 0.36, 1.0, 1.0)},
		{"id": "boss_spider", "pos": Vector3(-3.75, 0.0, -2.35), "height": 1.18, "color": Color(0.36, 0.98, 0.40, 1.0)},
		{"id": "boss_serpent", "pos": Vector3(1.55, 0.0, -2.35), "height": 1.18, "color": Color(0.24, 0.94, 0.78, 1.0)},
		{"id": "boss_skeleton", "pos": Vector3(-3.15, 0.0, 0.35), "height": 1.05, "color": Color(0.50, 0.88, 1.0, 1.0)},
		{"id": "boss_warden", "pos": Vector3(0.95, 0.0, 0.35), "height": 1.05, "color": Color(1.0, 0.46, 0.20, 1.0)},
	]

	var stone_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.20, 0.18, 0.24, 1.0), 0.14, 0.78)
	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.88, 0.70, 0.26, 1.0), 0.75, 0.30)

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
			LowPolyMeshes.beveled_block("th_plinth_%s" % bid, Vector3(1.25, p_h, 1.25), 0.08, Vector2(0.86, 0.86), Vector2(1.12, 1.12)),
			stone_mat, Vector3(0.0, p_h * 0.5, 0.0)
		)
		LowPolyMeshes.add_detail(
			root, "Cap",
			LowPolyMeshes.beveled_block("th_cap_%s" % bid, Vector3(1.36, 0.14, 1.36), 0.03),
			gold_mat, Vector3(0.0, p_h + 0.07, 0.0)
		)

		var trophy_pivot: Node3D = Node3D.new()
		trophy_pivot.name = "TrophyPivot"
		trophy_pivot.position = Vector3(0.0, p_h + 0.78, 0.0)
		root.add_child(trophy_pivot)

		var spot: OmniLight3D = OmniLight3D.new()
		spot.position = Vector3(0.0, p_h + 1.55, 0.45)
		spot.light_color = accent
		spot.light_energy = 0.4
		spot.omni_range = 4.6
		root.add_child(spot)

		var lbl: Label3D = Label3D.new()
		lbl.position = Vector3(0.0, p_h + 1.92, 0.0)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.font_size = 26
		lbl.outline_size = 6
		lbl.modulate = accent.lerp(Color.WHITE, 0.35)
		root.add_child(lbl)

		_pedestals[bid] = {
			"root": root,
			"trophy_pivot": trophy_pivot,
			"light": spot,
			"label": lbl,
			"accent": accent,
			"pos": p_pos,
			"base_y": p_h + 0.78,
		}


func refresh_trophies() -> void:
	for bid in _pedestals.keys():
		var info: Dictionary = _pedestals[bid]
		var pivot: Node3D = info["trophy_pivot"]
		var light: OmniLight3D = info["light"]
		var lbl: Label3D = info["label"]
		var accent: Color = info["accent"]

		for child in pivot.get_children():
			child.queue_free()

		var kills: int = GameState.get_kill_count(bid)
		var unlocked: bool = kills > 0
		var def: Dictionary = GameState.get_trophy_def(bid)
		var boss_name: String = str(def.get("name", bid))
		var trophy_name: String = str(def.get("trophy_name", "Trophy"))

		_build_boss_trophy_sculpture(pivot, bid, unlocked, accent)

		if unlocked:
			light.light_energy = 2.6 if bid != "boss_cultist_god" else 3.4
			light.light_color = accent
			lbl.text = "%s\n%s (x%d)" % [trophy_name, boss_name, kills]
			lbl.modulate = accent.lerp(Color.WHITE, 0.38)
		else:
			light.light_energy = 0.35
			light.light_color = Color(0.42, 0.44, 0.56, 1.0)
			lbl.text = "???\n%s (Unslain)" % boss_name
			lbl.modulate = Color(0.58, 0.60, 0.68, 0.78)

	_rebuild_kill_piles()


func focus_trophy(trophy_id: String = "") -> void:
	_focused_boss_id = trophy_id
	if trophy_id.is_empty() or not _pedestals.has(trophy_id):
		_target_cam_pos = _default_cam_pos
		_target_cam_look = _default_cam_look
		return
	var info: Dictionary = _pedestals[trophy_id]
	var p: Vector3 = info["pos"]
	var by: float = float(info["base_y"])
	# Offset slightly right so the focused pedestal centers cleanly in the wide-open left 68% vista
	_target_cam_look = Vector3(p.x + 0.42, p.y + by + 0.15, p.z)
	_target_cam_pos = Vector3(p.x + 0.72, p.y + by + 0.80, p.z + 3.55)


func _build_boss_trophy_sculpture(parent: Node3D, boss_id: String, unlocked: bool, accent: Color) -> void:
	var stone_locked: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.20, 0.21, 0.26, 1.0), 0.12, 0.88)
	var glow_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		accent.lightened(0.15), 0.10, 0.22, accent, 3.0
	) if unlocked else LowPolyMeshes.make_mat(Color(0.28, 0.30, 0.36, 1.0), 0.1, 0.8)
	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.94, 0.74, 0.26, 1.0), 0.78, 0.26) if unlocked else stone_locked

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
			var dark_iron: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.20, 0.16, 0.22, 1.0), 0.68, 0.34) if unlocked else stone_locked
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
			# Floating Astral Halo ring behind Azaroth's trophy mask
			var seg_m: ArrayMesh = LowPolyMeshes.beveled_block("tr_cg_hseg", Vector3(0.36, 0.09, 0.09), 0.02)
			for i in range(8):
				var a: float = (TAU / 8.0) * float(i)
				LowPolyMeshes.add_detail(parent, "Halo_%d" % i, seg_m, gold_mat, Vector3(cos(a) * 0.82, sin(a) * 0.82 + 0.12, -0.22), Vector3(0.0, 0.0, rad_to_deg(a) + 90.0))
				LowPolyMeshes.add_detail(parent, "HGem_%d" % i, LowPolyMeshes.crystal("tr_cg_hgem", 0.07, 0.22, 4), glow_mat, Vector3(cos(a) * 1.02, sin(a) * 1.02 + 0.12, -0.22), Vector3(0.0, 0.0, rad_to_deg(a) - 90.0))


func _rebuild_kill_piles() -> void:
	if _kill_piles_root == null:
		return
	for child in _kill_piles_root.get_children():
		child.queue_free()

	# Physically build growing piles on the floor corresponding to persistent enemy & spawner kills!
	var bone_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.84, 0.80, 0.70, 1.0), 0.08, 0.74)
	var fang_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.38, 0.96, 0.34, 1.0), 0.12, 0.30, Color(0.24, 0.88, 0.24, 1.0), 1.6)
	var mask_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.76, 0.22, 0.44, 1.0), 0.25, 0.50)
	var brute_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.42, 0.32, 0.28, 1.0), 0.52, 0.48)
	var shard_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.76, 0.34, 1.0, 1.0), 0.12, 0.24, Color(0.68, 0.24, 1.0, 1.0), 2.2)

	var pile_specs: Array = [
		{"id": "rusher", "center": Vector3(-4.2, 0.0, 2.1), "mesh": LowPolyMeshes.beveled_block("kp_skull", Vector3(0.28, 0.28, 0.30), 0.06), "mat": bone_mat, "step": 2},
		{"id": "spider", "center": Vector3(-2.3, 0.0, 2.55), "mesh": LowPolyMeshes.crystal("kp_fang", 0.12, 0.42, 4), "mat": fang_mat, "step": 2},
		{"id": "cultist", "center": Vector3(-0.3, 0.0, 2.65), "mesh": LowPolyMeshes.shield("kp_mask", 0.32, 0.38, 0.08), "mat": mask_mat, "step": 2},
		{"id": "brute", "center": Vector3(1.65, 0.0, 2.35), "mesh": LowPolyMeshes.beveled_block("kp_helm", Vector3(0.38, 0.34, 0.38), 0.07), "mat": brute_mat, "step": 1},
		{"id": "spawner", "center": Vector3(-1.05, 0.0, -1.25), "mesh": LowPolyMeshes.crystal("kp_shard", 0.14, 0.52, 5), "mat": shard_mat, "step": 1},
	]

	for ps in pile_specs:
		var kills: int = GameState.get_kill_count(str(ps["id"]))
		if kills <= 0:
			continue
		var count: int = clampi(1 + int(kills / int(ps["step"])), 1, 12)
		var base_c: Vector3 = ps["center"]
		for i in range(count):
			var layer: int = int(i / 5)
			var ang: float = float(i) * 1.32
			var rad: float = (0.14 + float(i % 5) * 0.14) * (0.65 if layer > 0 else 1.0)
			var pos: Vector3 = base_c + Vector3(cos(ang) * rad, 0.15 + float(layer) * 0.24, sin(ang) * rad)
			LowPolyMeshes.add_detail(
				_kill_piles_root, "Pile_%s_%d" % [str(ps["id"]), i],
				ps["mesh"], ps["mat"],
				pos, Vector3(float((i * 19) % 35) - 17.0, float((i * 57) % 360), float((i * 23) % 30) - 15.0)
			)


func _process(delta: float) -> void:
	_time += delta

	# Smooth camera interpolation + gentle ambient breathing drift
	if _cam:
		var drift: Vector3 = Vector3(sin(_time * 0.42) * 0.16, cos(_time * 0.36) * 0.07, 0.0)
		_cam.position = _cam.position.lerp(_target_cam_pos + drift, minf(1.0, 4.2 * delta))
		_current_look = _current_look.lerp(_target_cam_look, minf(1.0, 4.6 * delta))
		_cam.look_at(_current_look, Vector3.UP)

	# Flicker golden hall braziers
	for b in _braziers:
		var ph: float = _time * 6.2 + float(b["phase"])
		var flick: float = sin(ph) * 0.14 + sin(ph * 2.1) * 0.08
		var l: OmniLight3D = b["light"]
		var f: MeshInstance3D = b["flame"]
		if is_instance_valid(l):
			l.light_energy = 2.4 + flick * 0.9
		if is_instance_valid(f):
			f.scale = Vector3(1.0 + flick * 0.28, 1.0 + flick * 0.65, 1.0 + flick * 0.28)
			f.rotation.y += delta * 1.9

	# Gently rotate & levitate unlocked boss trophies
	var idx: int = 0
	for bid in _pedestals.keys():
		idx += 1
		var info: Dictionary = _pedestals[bid]
		var pivot: Node3D = info["trophy_pivot"]
		var base_y: float = float(info["base_y"])
		if not is_instance_valid(pivot):
			continue
		var unlocked: bool = GameState.get_kill_count(bid) > 0
		if unlocked:
			var speed: float = 1.35 if bid == _focused_boss_id else 0.72
			pivot.rotation.y += delta * speed
			pivot.position.y = base_y + sin(_time * 2.2 + float(idx)) * 0.10
		else:
			pivot.position.y = base_y
