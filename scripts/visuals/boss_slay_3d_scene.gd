class_name BossSlay3DScene
extends Node3D
## High-detail 3D Boss-Slaying Cinematic Scene rendered inside CutsceneOverlay.
## Features the player's actual 3D Hero (HeroLookBuilder headgear/face + cape +
## WeaponModels equipped 3D weapon) slaying a detailed multi-part 3D Boss inside
## a PBR-textured torchlit dungeon arena across 5 multi-camera action shots!

const VIDEO_DURATION: float = 8.0

var t: float = 0.0
var playing: bool = true
var finished: bool = false
var _ambient_t: float = 0.0

var _boss_id: String = "boss_warden"
var _accent: Color = Color(0.48, 0.92, 1.0, 1.0)

var _cam: Camera3D
var _env: Environment
var _rim_light: OmniLight3D
var _impact_light: OmniLight3D
var _torch_lights: Array = []

# Articulated 3D Hero
var _hero_root: Node3D
var _hero_torso: Node3D
var _hero_cape: Node3D
var _hero_arm_r: Node3D
var _hero_arm_l: Node3D
var _hero_leg_l: Node3D
var _hero_leg_r: Node3D
var _hero_weapon_holder: Node3D

# Detailed 3D Boss + Attack Beam + Shatter Shards
var _boss_root: Node3D
var _boss_body: Node3D
var _boss_halo: Node3D
var _boss_beam: Node3D
var _boss_charge_orb: MeshInstance3D
var _slash_arc: Node3D
var _reclaimed_gem: Node3D
var _shatter_shards: Array = []
var _spark_burst: CPUParticles3D
var _sfx_flags: Array = [false, false, false, false]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_environment_and_arena()
	_build_vfx_and_shards()


func _make_pbr(tint: Color, set_id: String = "dungeon_stone", scale: float = 1.5, rough: float = 0.72) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = rough
	m.metallic = 0.72 if set_id in ["forged_steel", "aged_gold"] else 0.06
	RealismPass.apply_pbr_set(m, set_id, scale, 0.85, true)
	return m


func _build_environment_and_arena() -> void:
	var we: WorldEnvironment = WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.03, 0.025, 0.06, 1.0)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.32, 0.34, 0.44, 1.0)
	_env.ambient_light_energy = 0.78
	_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	_env.tonemap_exposure = 1.06
	_env.glow_enabled = true
	_env.glow_intensity = 0.42
	_env.glow_strength = 0.76
	_env.glow_bloom = 0.10
	_env.glow_hdr_threshold = 1.08
	_env.fog_enabled = true
	_env.fog_light_color = Color(0.08, 0.07, 0.14, 1.0)
	_env.fog_density = 0.018
	RealismPass.configure_pc_ultra_environment(_env, "cinematic")
	GameState.apply_brightness_to_environment(_env, 1.06, 0.78)
	we.environment = _env
	add_child(we)

	var key_light: DirectionalLight3D = DirectionalLight3D.new()
	key_light.light_color = Color(1.0, 0.90, 0.76, 1.0)
	key_light.light_energy = 0.92
	key_light.shadow_enabled = not GameState.is_mobile_platform()
	key_light.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	add_child(key_light)

	_rim_light = OmniLight3D.new()
	_rim_light.position = Vector3(2.8, 4.2, -3.5)
	_rim_light.light_color = _accent
	_rim_light.light_energy = 3.2
	_rim_light.omni_range = 18.0
	add_child(_rim_light)

	_impact_light = OmniLight3D.new()
	_impact_light.position = Vector3(1.8, 2.2, 0.0)
	_impact_light.light_color = Color(1.0, 0.94, 0.72, 1.0)
	_impact_light.light_energy = 0.0
	_impact_light.omni_range = 16.0
	add_child(_impact_light)

	_cam = Camera3D.new()
	_cam.current = true
	_cam.fov = 48.0
	add_child(_cam)

	# PBR Dungeon Stone Arena Floor + Back Wall + Flanking Columns & Torches
	var floor_mat: StandardMaterial3D = _make_pbr(Color(0.38, 0.37, 0.42, 1.0), "dungeon_stone", 0.95, 0.76)
	var wall_mat: StandardMaterial3D = _make_pbr(Color(0.30, 0.29, 0.36, 1.0), "dungeon_stone", 1.15, 0.80)
	var trim_mat: StandardMaterial3D = _make_pbr(Color(0.46, 0.44, 0.50, 1.0), "dungeon_stone", 1.30, 0.68)
	var torch_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.72, 0.24, 1.0), 0.0, 0.2, Color(1.0, 0.54, 0.14, 1.0), 3.4)

	var fmesh: BoxMesh = BoxMesh.new()
	fmesh.size = Vector3(26.0, 0.6, 20.0)
	fmesh.material = floor_mat
	var fmi: MeshInstance3D = MeshInstance3D.new()
	fmi.mesh = fmesh
	fmi.position = Vector3(0.0, -0.3, 0.0)
	add_child(fmi)

	# Back stone citadel wall
	LowPolyMeshes.add_detail(self, "BackWall", LowPolyMeshes.beveled_block("bs_bw", Vector3(26.0, 9.5, 1.4), 0.16), wall_mat, Vector3(0.0, 4.7, -6.4))

	# 6 Flanking architectural dungeon columns with wall torches
	for cx in [-6.5, -2.4, 2.4, 6.5]:
		LowPolyMeshes.add_detail(self, "Col_%d" % int(cx * 10), LowPolyMeshes.beveled_block("bs_col", Vector3(1.25, 8.8, 1.25), 0.10), trim_mat, Vector3(float(cx), 4.4, -5.3))
		LowPolyMeshes.add_detail(self, "ColBase_%d" % int(cx * 10), LowPolyMeshes.beveled_block("bs_cb", Vector3(1.65, 0.7, 1.65), 0.08), trim_mat, Vector3(float(cx), 0.35, -5.3))
		LowPolyMeshes.add_detail(self, "Torch_%d" % int(cx * 10), LowPolyMeshes.crystal("bs_tf", 0.16, 0.52, 6), torch_mat, Vector3(float(cx), 3.4, -4.55))
		var tl: OmniLight3D = OmniLight3D.new()
		tl.position = Vector3(float(cx), 3.6, -4.2)
		tl.light_color = Color(1.0, 0.64, 0.24, 1.0)
		tl.light_energy = 1.6
		tl.omni_range = 8.5
		add_child(tl)
		_torch_lights.append(tl)


func _build_vfx_and_shards() -> void:
	# Giant glowing 3D crescent finishing slash arc
	_slash_arc = Node3D.new()
	_slash_arc.position = Vector3(1.8, 2.0, 0.0)
	_slash_arc.visible = false
	add_child(_slash_arc)
	var slash_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.96, 0.82, 0.92), 0.0, 0.1, Color(1.0, 0.86, 0.42, 1.0), 4.8)
	slash_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for si in range(9):
		var a: float = lerpf(-1.15, 1.15, float(si) / 8.0)
		var seg_w: float = 0.28 * (1.0 - absf(a) * 0.45)
		LowPolyMeshes.add_detail(
			_slash_arc, "ArcSeg_%d" % si,
			LowPolyMeshes.beveled_block("bs_as_%d" % si, Vector3(seg_w, 0.68, 0.09), 0.02),
			slash_mat, Vector3(cos(a) * 2.1, sin(a) * 2.1, 0.0), Vector3(0.0, 0.0, rad_to_deg(a))
		)

	# 24 Flying 3D crystal/armor debris shards when boss explodes
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7731
	for i in range(24):
		var sh: MeshInstance3D = MeshInstance3D.new()
		sh.mesh = LowPolyMeshes.crystal("bs_sh_%d" % (i % 3), rng.randf_range(0.12, 0.28), rng.randf_range(0.35, 0.85), 5)
		sh.visible = false
		add_child(sh)
		_shatter_shards.append({
			"node": sh,
			"origin": Vector3(2.2 + rng.randf_range(-0.9, 0.9), rng.randf_range(1.0, 3.2), rng.randf_range(-0.8, 0.8)),
			"vel": Vector3(rng.randf_range(-5.5, 6.5), rng.randf_range(2.5, 8.2), rng.randf_range(-4.5, 4.5)),
			"spin": Vector3(rng.randf_range(-8.0, 8.0), rng.randf_range(-8.0, 8.0), rng.randf_range(-8.0, 8.0)),
		})

	# 3D Spark Explosion CPUParticles3D
	_spark_burst = CPUParticles3D.new()
	_spark_burst.process_mode = Node.PROCESS_MODE_ALWAYS
	_spark_burst.position = Vector3(2.0, 2.0, 0.0)
	_spark_burst.amount = 42
	_spark_burst.lifetime = 1.35
	_spark_burst.explosiveness = 0.85
	_spark_burst.one_shot = false
	_spark_burst.emitting = false
	_spark_burst.direction = Vector3(0.0, 1.0, 0.0)
	_spark_burst.spread = 180.0
	_spark_burst.gravity = Vector3(0.0, -7.5, 0.0)
	_spark_burst.initial_velocity_min = 3.5
	_spark_burst.initial_velocity_max = 9.0
	var sp_m: BoxMesh = BoxMesh.new()
	sp_m.size = Vector3(0.11, 0.11, 0.11)
	var sp_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.90, 0.45, 1.0), 0.0, 0.1, Color(1.0, 0.72, 0.24, 1.0), 4.0)
	_spark_burst.mesh = sp_m
	_spark_burst.material_override = sp_mat
	add_child(_spark_burst)

	# Floating Reclaimed Elemental Gem / Aether Shard for Victory Pose
	_reclaimed_gem = Node3D.new()
	_reclaimed_gem.visible = false
	add_child(_reclaimed_gem)


func configure(boss_id: String, accent_col: Color) -> void:
	_boss_id = boss_id
	_accent = accent_col
	if _rim_light:
		_rim_light.light_color = _accent
	_rebuild_hero()
	_rebuild_boss()
	_rebuild_reclaimed_gem()
	# Tint shatter shards to match boss accent + dark obsidian metal
	var sh_glow: StandardMaterial3D = LowPolyMeshes.make_mat(_accent.lerp(Color.WHITE, 0.25), 0.15, 0.2, _accent, 3.2)
	var sh_dark: StandardMaterial3D = _make_pbr(Color(0.16, 0.15, 0.22, 1.0), "forged_steel", 1.8, 0.42)
	for i in range(_shatter_shards.size()):
		(_shatter_shards[i]["node"] as MeshInstance3D).material_override = sh_glow if (i % 2 == 0) else sh_dark
	restart()


func _rebuild_hero() -> void:
	if _hero_root != null and is_instance_valid(_hero_root):
		_hero_root.queue_free()
	_hero_root = Node3D.new()
	_hero_root.name = "CutsceneHero"
	add_child(_hero_root)

	var cape_def: Dictionary = GameState.get_cape_cosmetic()
	var aura_def: Dictionary = GameState.get_aura_cosmetic()
	var cape_col: Color = cape_def.get("cape_color", Color(0.62, 0.14, 0.18, 1.0))
	var tunic_col: Color = cape_def.get("tunic_color", Color(0.20, 0.40, 0.72, 1.0))
	var crest_col: Color = cape_def.get("crest_color", Color(0.95, 0.80, 0.30, 1.0))

	var steel_mat: StandardMaterial3D = _make_pbr(Color(0.68, 0.74, 0.84, 1.0), "forged_steel", 2.0, 0.30)
	var gold_mat: StandardMaterial3D = _make_pbr(crest_col, "aged_gold", 2.0, 0.28)
	var tunic_mat: StandardMaterial3D = _make_pbr(tunic_col, "woven_cloth", 2.0, 0.75)
	var cape_mat: StandardMaterial3D = _make_pbr(cape_col, "woven_cloth", 2.0, 0.78)
	var boot_mat: StandardMaterial3D = _make_pbr(Color(0.24, 0.18, 0.15, 1.0), "worn_leather", 2.0, 0.76)

	# Articulated Legs
	_hero_leg_l = Node3D.new()
	_hero_leg_l.position = Vector3(-0.18, 0.78, 0.0)
	_hero_root.add_child(_hero_leg_l)
	LowPolyMeshes.add_detail(_hero_leg_l, "LegL", LowPolyMeshes.beveled_block("ch_leg", Vector3(0.22, 0.76, 0.24), 0.04), boot_mat, Vector3(0.0, -0.38, 0.0))

	_hero_leg_r = Node3D.new()
	_hero_leg_r.position = Vector3(0.18, 0.78, 0.0)
	_hero_root.add_child(_hero_leg_r)
	LowPolyMeshes.add_detail(_hero_leg_r, "LegR", LowPolyMeshes.beveled_block("ch_leg", Vector3(0.22, 0.76, 0.24), 0.04), boot_mat, Vector3(0.0, -0.38, 0.0))

	# Articulated Torso + Armored Chestplate + Pauldrons
	_hero_torso = Node3D.new()
	_hero_torso.position = Vector3(0.0, 0.80, 0.0)
	_hero_root.add_child(_hero_torso)
	LowPolyMeshes.add_detail(_hero_torso, "Torso", LowPolyMeshes.beveled_block("ch_tor", Vector3(0.60, 0.72, 0.38), 0.07), tunic_mat, Vector3(0.0, 0.38, 0.0))
	LowPolyMeshes.add_detail(_hero_torso, "ChestPlate", LowPolyMeshes.beveled_block("ch_cp", Vector3(0.64, 0.42, 0.42), 0.06), steel_mat, Vector3(0.0, 0.50, 0.0))
	LowPolyMeshes.add_detail(_hero_torso, "Belt", LowPolyMeshes.beveled_block("ch_belt", Vector3(0.62, 0.14, 0.41), 0.03), gold_mat, Vector3(0.0, 0.14, 0.0))
	for sx in [-1.0, 1.0]:
		LowPolyMeshes.add_detail(_hero_torso, "Pauldron_%d" % int(sx), LowPolyMeshes.sculpted_sphere("ch_pld", 0.22, 0.18, 0.22, 8, 12), steel_mat, Vector3(sx * 0.42, 0.68, 0.0))

	# Billowing Cape
	_hero_cape = Node3D.new()
	_hero_cape.position = Vector3(0.0, 0.70, 0.22)
	_hero_torso.add_child(_hero_cape)
	LowPolyMeshes.add_detail(_hero_cape, "CapeMesh", LowPolyMeshes.beveled_block("ch_cape", Vector3(0.66, 1.08, 0.06), 0.02, Vector2(0.82, 1.0), Vector2(1.24, 1.0)), cape_mat, Vector3(0.0, -0.54, 0.06), Vector3(12.0, 0.0, 0.0))

	# Expressive Hero Head Rig (actual player class headgear, face, eyes, hair!)
	var head_anchor: Node3D = Node3D.new()
	head_anchor.position = Vector3(0.0, 1.02, 0.0)
	_hero_torso.add_child(head_anchor)
	var head_rig: Dictionary = HeroLookBuilder.build_head_rig(head_anchor, "CutsceneHeadRig")
	HeroLookBuilder.apply_look(head_rig, cape_def, aura_def, GameState.get_hero_appearance())

	# Left & Right Articulated Arms + Actual Equipped 3D Weapon
	_hero_arm_l = Node3D.new()
	_hero_arm_l.position = Vector3(-0.42, 0.64, 0.0)
	_hero_torso.add_child(_hero_arm_l)
	LowPolyMeshes.add_detail(_hero_arm_l, "ArmL", LowPolyMeshes.beveled_block("ch_arm", Vector3(0.18, 0.60, 0.18), 0.04), steel_mat, Vector3(0.0, -0.28, 0.0))

	_hero_arm_r = Node3D.new()
	_hero_arm_r.position = Vector3(0.42, 0.64, 0.0)
	_hero_torso.add_child(_hero_arm_r)
	LowPolyMeshes.add_detail(_hero_arm_r, "ArmR", LowPolyMeshes.beveled_block("ch_arm", Vector3(0.18, 0.60, 0.18), 0.04), steel_mat, Vector3(0.0, -0.28, 0.0))

	_hero_weapon_holder = Node3D.new()
	_hero_weapon_holder.position = Vector3(0.0, -0.58, -0.10)
	_hero_arm_r.add_child(_hero_weapon_holder)

	# Resolve the player's actual equipped weapon def for WeaponModels
	var w_id: String = "tempered_blade"
	var w_def: Dictionary = InventoryComponent.get_item_def(w_id)
	var active_players: Array = GameState.get_all_players()
	if not active_players.is_empty():
		var p = active_players[0]
		if p != null and is_instance_valid(p) and p.get("inventory") is InventoryComponent:
			var inv: InventoryComponent = p.get("inventory") as InventoryComponent
			if not inv.equipped_weapon.is_empty():
				w_id = str(inv.equipped_weapon.get("id", w_id))
				w_def = inv.equipped_weapon
	else:
		var st_w: Dictionary = GameState.get_stash_loadout_def("weapon")
		if not st_w.is_empty():
			w_id = str(st_w.get("id", w_id))
			w_def = st_w
	WeaponModels.build_weapon(_hero_weapon_holder, w_id, w_def, _accent)
	RealismPass.enhance_tree(_hero_root, 1.85, 0.0, "", "hero")

	var h_aura: OmniLight3D = OmniLight3D.new()
	h_aura.position = Vector3(0.0, 1.3, 0.3)
	h_aura.light_color = aura_def.get("light_color", Color(0.84, 0.92, 1.0, 1.0))
	h_aura.light_energy = 1.4
	h_aura.omni_range = 5.5
	_hero_root.add_child(h_aura)


func _rebuild_boss() -> void:
	if _boss_root != null and is_instance_valid(_boss_root):
		_boss_root.queue_free()
	_boss_root = Node3D.new()
	_boss_root.name = "CutsceneBoss"
	add_child(_boss_root)

	_boss_body = Node3D.new()
	_boss_root.add_child(_boss_body)
	_boss_halo = null

	var arm_mat: StandardMaterial3D = _make_pbr(Color(0.18, 0.16, 0.24, 1.0).lerp(_accent, 0.22), "forged_steel", 1.4, 0.38)
	var stone_mat: StandardMaterial3D = _make_pbr(Color(0.26, 0.24, 0.30, 1.0).lerp(_accent, 0.16), "dungeon_stone", 1.2, 0.72)
	var bone_mat: StandardMaterial3D = _make_pbr(Color(0.86, 0.84, 0.76, 1.0), "dungeon_stone", 1.6, 0.65)
	var glow_mat: StandardMaterial3D = LowPolyMeshes.make_mat(_accent, 0.1, 0.16, _accent, 3.8)
	var eye_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.94, 0.56, 1.0), 0.0, 0.1, Color(1.0, 0.86, 0.32, 1.0), 4.2)

	match _boss_id:
		"boss_spider":
			# Detailed colossal 3D Broodmother spider with 8 jointed legs, mandibles & venom abdomen
			LowPolyMeshes.add_detail(_boss_body, "Abdomen", LowPolyMeshes.sculpted_sphere("bs_sp_ab", 1.25, 0.98, 1.45, 12, 18), arm_mat, Vector3(0.0, 1.45, 1.05))
			LowPolyMeshes.add_detail(_boss_body, "VenomSac", LowPolyMeshes.crystal("bs_sp_vs", 0.55, 1.15, 6), glow_mat, Vector3(0.0, 2.05, 1.15), Vector3(28.0, 0.0, 0.0))
			LowPolyMeshes.add_detail(_boss_body, "Thorax", LowPolyMeshes.sculpted_sphere("bs_sp_th", 0.82, 0.68, 0.92, 10, 16), arm_mat, Vector3(0.0, 1.12, -0.35))
			for ei in range(6):
				var ex: float = -0.38 + float(ei) * 0.15
				LowPolyMeshes.add_detail(_boss_body, "Eye_%d" % ei, LowPolyMeshes.sculpted_sphere("bs_sp_e", 0.07, 0.07, 0.07, 6, 8), glow_mat, Vector3(ex, 1.26 + float(ei % 2) * 0.10, -1.18))
			for side in [-1.0, 1.0]:
				for li in range(4):
					var lz: float = -0.55 + float(li) * 0.52
					LowPolyMeshes.add_detail(_boss_body, "LegU_%d_%d" % [int(side), li], LowPolyMeshes.beveled_block("bs_lu", Vector3(1.45, 0.18, 0.18), 0.03), arm_mat, Vector3(side * 1.15, 1.42, lz), Vector3(0.0, side * (float(li) - 1.5) * 14.0, side * 26.0))
					LowPolyMeshes.add_detail(_boss_body, "LegD_%d_%d" % [int(side), li], LowPolyMeshes.beveled_block("bs_ld", Vector3(0.18, 1.65, 0.18), 0.03), stone_mat, Vector3(side * 1.92, 0.78, lz), Vector3(0.0, 0.0, -side * 12.0))
		"boss_serpent":
			# Coiled 3D jade serpent with towering cobra hood & fangs
			for ci in range(3):
				var r: float = 1.35 - float(ci) * 0.22
				LowPolyMeshes.add_detail(_boss_body, "Coil_%d" % ci, LowPolyMeshes.lathe("bs_sr_%d" % ci, [Vector3(r, 0.0, 1.0), Vector3(r + 0.16, 0.34, 1.0), Vector3(r - 0.05, 0.58, 1.0)], 12), arm_mat, Vector3(0.0, float(ci) * 0.45, 0.2))
			LowPolyMeshes.add_detail(_boss_body, "Neck", LowPolyMeshes.lathe("bs_sr_n", [Vector3(0.55, 0.0, 1.0), Vector3(0.46, 1.6, 1.0), Vector3(0.62, 2.4, 1.0)], 10), arm_mat, Vector3(0.0, 1.05, -0.35), Vector3(-14.0, 0.0, 0.0))
			LowPolyMeshes.add_detail(_boss_body, "Hood", LowPolyMeshes.beveled_block("bs_sr_h", Vector3(1.85, 1.35, 0.30), 0.08, Vector2(0.7, 1.0), Vector2(0.55, 1.0)), glow_mat, Vector3(0.0, 3.05, -0.75))
			LowPolyMeshes.add_detail(_boss_body, "Head", LowPolyMeshes.sculpted_sphere("bs_sr_hd", 0.58, 0.44, 0.84, 10, 14), arm_mat, Vector3(0.0, 3.15, -1.15))
			for sx in [-1.0, 1.0]:
				LowPolyMeshes.add_detail(_boss_body, "Eye_%d" % int(sx), LowPolyMeshes.crystal("bs_sr_e", 0.09, 0.24, 4), eye_mat, Vector3(sx * 0.28, 3.24, -1.72), Vector3(0.0, 0.0, 90.0))
		"boss_skeleton":
			# Lord Marrow: towering horned bone colossus + glacial greataxe
			for sx in [-1.0, 1.0]:
				LowPolyMeshes.add_detail(_boss_body, "Leg_%d" % int(sx), LowPolyMeshes.beveled_block("bs_sk_l", Vector3(0.36, 1.45, 0.38), 0.05), bone_mat, Vector3(sx * 0.48, 0.72, 0.0))
				LowPolyMeshes.add_detail(_boss_body, "Horn_%d" % int(sx), LowPolyMeshes.crystal("bs_sk_h", 0.14, 0.95, 5), bone_mat, Vector3(sx * 0.44, 3.65, 0.0), Vector3(0.0, 0.0, -sx * 32.0))
				LowPolyMeshes.add_detail(_boss_body, "Pauld_%d" % int(sx), LowPolyMeshes.sculpted_sphere("bs_sk_p", 0.55, 0.48, 0.55, 8, 12), arm_mat, Vector3(sx * 1.15, 2.65, 0.0))
			LowPolyMeshes.add_detail(_boss_body, "Ribs", LowPolyMeshes.beveled_block("bs_sk_r", Vector3(1.45, 1.42, 0.88), 0.12), bone_mat, Vector3(0.0, 2.15, 0.0))
			LowPolyMeshes.add_detail(_boss_body, "Core", LowPolyMeshes.crystal("bs_sk_c", 0.36, 0.88, 6), glow_mat, Vector3(0.0, 2.18, -0.35))
			LowPolyMeshes.add_detail(_boss_body, "Skull", LowPolyMeshes.sculpted_sphere("bs_sk_s", 0.52, 0.58, 0.54, 10, 14), bone_mat, Vector3(0.0, 3.22, -0.08))
			LowPolyMeshes.add_detail(_boss_body, "EyeL", LowPolyMeshes.crystal("bs_sk_e", 0.09, 0.20, 4), glow_mat, Vector3(-0.18, 3.25, -0.56), Vector3(0.0, 0.0, 90.0))
			LowPolyMeshes.add_detail(_boss_body, "EyeR", LowPolyMeshes.crystal("bs_sk_e", 0.09, 0.20, 4), glow_mat, Vector3(0.18, 3.25, -0.56), Vector3(0.0, 0.0, 90.0))
			LowPolyMeshes.add_detail(_boss_body, "AxeHaft", LowPolyMeshes.beveled_block("bs_sk_ah", Vector3(0.14, 3.2, 0.14), 0.02), arm_mat, Vector3(-1.35, 2.0, -0.65), Vector3(16.0, 0.0, 8.0))
			LowPolyMeshes.add_detail(_boss_body, "AxeBlade", LowPolyMeshes.beveled_block("bs_sk_ab", Vector3(0.14, 1.25, 1.15), 0.05), glow_mat, Vector3(-1.35, 3.25, -1.05), Vector3(16.0, 0.0, 8.0))
		"boss_cultist_god", "boss_void_reaper":
			# Floating eldritch robe deity + spinning 3D Astral Void Halo
			LowPolyMeshes.add_detail(_boss_body, "Robes", LowPolyMeshes.lathe("bs_vd_r", [Vector3(1.15, 0.35, 1.0), Vector3(0.82, 1.8, 1.0), Vector3(1.05, 2.8, 1.0), Vector3(0.58, 3.15, 1.0)], 10), arm_mat, Vector3.ZERO)
			LowPolyMeshes.add_detail(_boss_body, "Hood", LowPolyMeshes.sculpted_sphere("bs_vd_hd", 0.56, 0.66, 0.60, 10, 14), arm_mat, Vector3(0.0, 3.55, -0.05))
			LowPolyMeshes.add_detail(_boss_body, "EyeL", LowPolyMeshes.crystal("bs_vd_e", 0.08, 0.22, 4), eye_mat, Vector3(-0.19, 3.56, -0.58), Vector3(0.0, 0.0, 90.0))
			LowPolyMeshes.add_detail(_boss_body, "EyeR", LowPolyMeshes.crystal("bs_vd_e", 0.08, 0.22, 4), eye_mat, Vector3(0.19, 3.56, -0.58), Vector3(0.0, 0.0, 90.0))
			LowPolyMeshes.add_detail(_boss_body, "Eye3", LowPolyMeshes.crystal("bs_vd_e", 0.07, 0.20, 4), glow_mat, Vector3(0.0, 3.78, -0.56), Vector3(0.0, 0.0, 90.0))
			_boss_halo = Node3D.new()
			_boss_halo.position = Vector3(0.0, 3.45, 0.45)
			_boss_body.add_child(_boss_halo)
			for hi in range(10):
				var ha: float = float(hi) * (TAU / 10.0)
				LowPolyMeshes.add_detail(_boss_halo, "HS_%d" % hi, LowPolyMeshes.beveled_block("bs_vd_hs", Vector3(0.56, 0.18, 0.18), 0.03), glow_mat, Vector3(cos(ha) * 1.65, sin(ha) * 1.65, 0.0), Vector3(0.0, 0.0, rad_to_deg(ha) + 90.0))
		_:
			# Heavy Armored Sovereign Colossus (Warden, Glacius, Ignis, Sylvaris, Voltaris)
			for sx in [-1.0, 1.0]:
				LowPolyMeshes.add_detail(_boss_body, "Leg_%d" % int(sx), LowPolyMeshes.beveled_block("bs_tn_l", Vector3(0.52, 1.48, 0.56), 0.06), arm_mat, Vector3(sx * 0.58, 0.74, 0.0))
				LowPolyMeshes.add_detail(_boss_body, "Pauld_%d" % int(sx), LowPolyMeshes.sculpted_sphere("bs_tn_p", 0.68, 0.58, 0.68, 10, 14), arm_mat, Vector3(sx * 1.38, 2.75, 0.0))
				LowPolyMeshes.add_detail(_boss_body, "Spike_%d" % int(sx), LowPolyMeshes.crystal("bs_tn_sp", 0.18, 0.95, 5), glow_mat, Vector3(sx * 1.55, 3.35, 0.0), Vector3(0.0, 0.0, -sx * 24.0))
				LowPolyMeshes.add_detail(_boss_body, "Horn_%d" % int(sx), LowPolyMeshes.crystal("bs_tn_h", 0.16, 1.05, 5), glow_mat, Vector3(sx * 0.44, 3.92, 0.0), Vector3(0.0, 0.0, -sx * 28.0))
			LowPolyMeshes.add_detail(_boss_body, "Cuirass", LowPolyMeshes.beveled_block("bs_tn_c", Vector3(1.85, 1.72, 1.12), 0.14), arm_mat, Vector3(0.0, 2.25, 0.0))
			LowPolyMeshes.add_detail(_boss_body, "FurnaceCore", LowPolyMeshes.crystal("bs_tn_fc", 0.44, 0.95, 6), glow_mat, Vector3(0.0, 2.28, -0.52))
			LowPolyMeshes.add_detail(_boss_body, "Greathelm", LowPolyMeshes.beveled_block("bs_tn_gh", Vector3(0.86, 0.92, 0.88), 0.10), arm_mat, Vector3(0.0, 3.45, -0.04))
			LowPolyMeshes.add_detail(_boss_body, "Visor", LowPolyMeshes.beveled_block("bs_tn_vs", Vector3(0.62, 0.16, 0.12), 0.02), eye_mat, Vector3(0.0, 3.46, -0.45))
			# Colossal Boss Weapon (Hammer / Greatsword)
			LowPolyMeshes.add_detail(_boss_body, "WeaponHaft", LowPolyMeshes.beveled_block("bs_tn_wh", Vector3(0.18, 3.3, 0.18), 0.03), stone_mat, Vector3(-1.52, 2.0, -0.62), Vector3(14.0, 0.0, 6.0))
			LowPolyMeshes.add_detail(_boss_body, "WeaponHead", LowPolyMeshes.beveled_block("bs_tn_hd", Vector3(0.92, 0.78, 1.38), 0.08), glow_mat, Vector3(-1.52, 3.45, -0.95), Vector3(14.0, 0.0, 6.0))

	# Boss attack charge orb & sweeping elemental beam
	var orb_m: SphereMesh = SphereMesh.new()
	orb_m.radius = 0.65
	orb_m.height = 1.3
	_boss_charge_orb = MeshInstance3D.new()
	_boss_charge_orb.mesh = orb_m
	_boss_charge_orb.material_override = glow_mat
	_boss_charge_orb.position = Vector3(0.0, 2.2, -1.35)
	_boss_charge_orb.visible = false
	_boss_root.add_child(_boss_charge_orb)

	_boss_beam = Node3D.new()
	_boss_beam.position = Vector3(0.0, 1.65, -4.4)
	_boss_beam.visible = false
	_boss_root.add_child(_boss_beam)
	var b_cyl: CylinderMesh = CylinderMesh.new()
	b_cyl.top_radius = 0.36
	b_cyl.bottom_radius = 0.56
	b_cyl.height = 7.6
	var bm_mat: StandardMaterial3D = LowPolyMeshes.make_mat(_accent.lerp(Color.WHITE, 0.35), 0.0, 0.1, _accent, 4.6)
	bm_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm_mat.albedo_color.a = 0.84
	var bmi: MeshInstance3D = MeshInstance3D.new()
	bmi.mesh = b_cyl
	bmi.material_override = bm_mat
	bmi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_boss_beam.add_child(bmi)
	RealismPass.enhance_tree(_boss_body, 1.85, 0.0, "", _boss_id)


func _rebuild_reclaimed_gem() -> void:
	for c in _reclaimed_gem.get_children():
		c.queue_free()
	var gmat: StandardMaterial3D = LowPolyMeshes.make_mat(_accent.lerp(Color.WHITE, 0.28), 0.1, 0.12, _accent, 3.8)
	LowPolyMeshes.add_detail(_reclaimed_gem, "Gem", LowPolyMeshes.crystal("bs_rg", 0.26, 0.68, 6), gmat, Vector3.ZERO)
	var gl: OmniLight3D = OmniLight3D.new()
	gl.light_color = _accent
	gl.light_energy = 2.4
	gl.omni_range = 6.0
	_reclaimed_gem.add_child(gl)


func restart() -> void:
	t = 0.0
	playing = true
	finished = false
	_sfx_flags = [false, false, false, false]
	if _spark_burst:
		_spark_burst.emitting = false
	_apply_choreography(0.0)


func get_shot_label() -> String:
	if t < 1.6:
		return "SHOT 1: FACE-OFF"
	if t < 3.0:
		return "SHOT 2: HERO ASSAULT"
	if t < 4.4:
		return "SHOT 3: KILLING BLOW"
	if t < 6.0:
		return "SHOT 4: BOSS SHATTERED"
	return "SHOT 5: TRIUMPH"


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_ambient_t += delta
	if playing and not finished:
		t += delta
		if t >= 0.22 and not _sfx_flags[0]:
			_sfx_flags[0] = true
			SoundManager.play_sfx("boss_roar", 0.56, 0.92, 0.02)
		if t >= 1.62 and not _sfx_flags[1]:
			_sfx_flags[1] = true
			SoundManager.play_sfx("jump_whoosh", 0.68, 1.05, 0.02)
		if t >= 3.12 and not _sfx_flags[2]:
			_sfx_flags[2] = true
			SoundManager.play_sfx("swing_heavy", 0.85, 1.02, 0.02)
			SoundManager.play_sfx("hit_heavy", 0.92, 0.94, 0.02)
		if t >= 4.50 and not _sfx_flags[3]:
			_sfx_flags[3] = true
			SoundManager.play_sfx("room_clear", 0.68, 1.04, 0.02)
		if t >= VIDEO_DURATION:
			t = VIDEO_DURATION
			finished = true
	_apply_choreography(t)


func _apply_choreography(ct: float) -> void:
	if _hero_root == null or _boss_root == null or _cam == null:
		return

	# Flicker dungeon arena wall torches
	for ti in range(_torch_lights.size()):
		(_torch_lights[ti] as OmniLight3D).light_energy = 1.45 + 0.35 * sin(_ambient_t * 7.4 + float(ti) * 1.9)
	if _boss_halo:
		_boss_halo.rotation.z = _ambient_t * 1.1

	# Default resets
	_boss_charge_orb.visible = false
	_boss_beam.visible = false
	_slash_arc.visible = false
	_reclaimed_gem.visible = false
	_impact_light.light_energy = 0.0
	_boss_root.visible = true
	_boss_root.scale = Vector3.ONE
	_boss_root.position = Vector3(2.4, 0.0, 0.0)
	_boss_root.rotation_degrees = Vector3(0.0, 90.0, 0.0) # faces -X (toward hero)
	_hero_root.rotation_degrees = Vector3(0.0, -90.0, 0.0) # faces +X (toward boss)
	_hero_torso.rotation_degrees = Vector3.ZERO
	_hero_cape.rotation_degrees = Vector3(12.0 + sin(_ambient_t * 6.0) * 5.0, 0.0, 0.0)
	_hero_leg_l.rotation_degrees = Vector3.ZERO
	_hero_leg_r.rotation_degrees = Vector3.ZERO
	_hero_arm_l.rotation_degrees = Vector3(-18.0, 0.0, 12.0)
	_hero_arm_r.rotation_degrees = Vector3(-28.0, 0.0, -10.0)

	var cam_pos: Vector3
	var cam_look: Vector3
	var shake: Vector3 = Vector3.ZERO

	if ct < 1.6:
		# Shot 1: Hero steps forward, Boss charges glowing orb (Over-the-shoulder sweep)
		var p: float = ct / 1.6
		_hero_root.position = Vector3(lerpf(-4.2, -3.0, ease(p, 0.5)), 0.0, 0.0)
		_hero_leg_l.rotation_degrees.x = sin(p * PI * 3.0) * 22.0
		_hero_leg_r.rotation_degrees.x = -sin(p * PI * 3.0) * 22.0
		_boss_charge_orb.visible = p > 0.45
		if _boss_charge_orb.visible:
			_boss_charge_orb.scale = Vector3.ONE * lerpf(0.2, 1.35, (p - 0.45) / 0.55)
		cam_pos = Vector3(lerpf(-5.8, -4.6, p), lerpf(2.3, 2.0, p), lerpf(3.4, 2.6, p))
		cam_look = Vector3(1.4, 2.1, 0.0)
	elif ct < 3.0:
		# Shot 2: Boss fires 3D beam; Hero leaps high over it with weapon raised!
		var p: float = (ct - 1.6) / 1.4
		var jump_y: float = sin(p * PI) * 2.85
		_hero_root.position = Vector3(lerpf(-3.0, 0.85, p), jump_y, 0.0)
		_hero_torso.rotation_degrees.x = -22.0 * sin(p * PI)
		_hero_arm_r.rotation_degrees = Vector3(-135.0, 0.0, -18.0) # Weapon raised high overhead!
		_hero_cape.rotation_degrees.x = 46.0 + sin(_ambient_t * 14.0) * 8.0
		_hero_leg_l.rotation_degrees.x = 32.0
		_hero_leg_r.rotation_degrees.x = -28.0
		_boss_beam.visible = true
		_boss_beam.scale = Vector3(1.0 + 0.25 * sin(_ambient_t * 28.0), 1.0 + 0.25 * sin(_ambient_t * 28.0), 1.0)
		cam_pos = Vector3(lerpf(-0.6, 0.4, p), 2.35, 6.2)
		cam_look = Vector3(lerpf(-0.4, 1.2, p), 2.0, 0.0)
	elif ct < 4.4:
		# Shot 3: Killing Blow! Hero slashes through the boss with giant 3D crescent cleave + flash + shake
		var p: float = (ct - 3.0) / 1.4
		var dash_p: float = ease(clampf(p / 0.24, 0.0, 1.0), 0.4)
		_hero_root.position = Vector3(lerpf(0.85, 4.4, dash_p), lerpf(1.4, 0.0, dash_p), 0.25)
		_hero_root.rotation_degrees.y = 90.0 if p > 0.24 else -90.0
		_hero_arm_r.rotation_degrees = Vector3(58.0, 0.0, -24.0) # Follow-through downward cleave
		_hero_torso.rotation_degrees.x = 24.0
		_boss_root.position = Vector3(2.4 - clampf((p - 0.14) * 1.4, 0.0, 0.55), 0.0, 0.0)
		_boss_root.rotation_degrees.z = -clampf((p - 0.14) * 28.0, 0.0, 14.0)
		_slash_arc.visible = (p >= 0.05 and p <= 0.78)
		if _slash_arc.visible:
			var sp: float = (p - 0.05) / 0.73
			_slash_arc.position = Vector3(2.2, 2.1, 0.55)
			_slash_arc.rotation_degrees = Vector3(0.0, 0.0, lerpf(32.0, -48.0, sp))
			_slash_arc.scale = Vector3.ONE * lerpf(0.7, 1.45, sp)
		if p >= 0.06 and p <= 0.36:
			_impact_light.light_energy = 12.0 * (1.0 - (p - 0.06) / 0.30)
		if p >= 0.08 and p <= 0.65:
			var mag: float = 0.28 * (1.0 - (p - 0.08) / 0.57)
			shake = Vector3(sin(_ambient_t * 68.0) * mag, cos(_ambient_t * 54.0) * mag, 0.0)
		cam_pos = Vector3(2.2, 2.25, lerpf(4.8, 5.6, p))
		cam_look = Vector3(2.3, 1.95, 0.0)
	elif ct < 6.0:
		# Shot 4: Boss shatters & collapses into 24 flying 3D shards + spark burst!
		var p: float = (ct - 4.4) / 1.6
		_hero_root.position = Vector3(lerpf(4.4, -0.6, ease(p, 0.5)), 0.0, 0.4)
		_hero_root.rotation_degrees.y = -45.0
		_hero_arm_r.rotation_degrees = Vector3(-110.0 * ease(p, 0.5), 0.0, -14.0)
		var b_sc: float = maxf(0.001, 1.0 - ease(clampf(p * 1.35, 0.0, 1.0), 1.6))
		_boss_root.visible = (b_sc > 0.02)
		_boss_root.position = Vector3(2.2, -p * 1.8, 0.0)
		_boss_root.scale = Vector3.ONE * b_sc
		_impact_light.light_energy = 7.0 * maxf(0.0, 1.0 - p * 1.8)
		_spark_burst.emitting = (p < 0.55)
		cam_pos = Vector3(0.6, 2.55, 6.4)
		cam_look = Vector3(1.2, 1.75, 0.0)
	else:
		# Shot 5: Triumphant Hero Victory Orbit holding reclaimed Elemental Gem!
		var p: float = clampf((ct - 6.0) / (VIDEO_DURATION - 6.0), 0.0, 1.0)
		_boss_root.visible = false
		_spark_burst.emitting = false
		_hero_root.position = Vector3(0.0, 0.0, 0.4)
		_hero_root.rotation_degrees.y = 180.0 # Faces +Z camera proudly!
		_hero_arm_r.rotation_degrees = Vector3(-148.0, 0.0, -16.0) # Weapon raised high!
		_hero_arm_l.rotation_degrees = Vector3(-35.0, 0.0, 22.0)
		_reclaimed_gem.visible = true
		_reclaimed_gem.position = Vector3(0.72, 1.85 + sin(_ambient_t * 3.4) * 0.14, 0.65)
		_reclaimed_gem.rotation.y = _ambient_t * 2.2
		var orbit_a: float = lerpf(-0.35, 0.25, p) + (sin(_ambient_t * 0.45) * 0.18 if finished else 0.0)
		cam_pos = Vector3(sin(orbit_a) * 4.4, 2.05, 0.4 + cos(orbit_a) * 4.4)
		cam_look = Vector3(0.0, 1.55, 0.4)

	# Update 3D boss shatter shards physics (active from 4.4s onward)
	var st: float = ct - 4.4
	for sh in _shatter_shards:
		var sn: MeshInstance3D = sh["node"] as MeshInstance3D
		if st <= 0.0 or st > 2.4:
			sn.visible = false
		else:
			sn.visible = true
			var orig: Vector3 = sh["origin"]
			var vel: Vector3 = sh["vel"]
			var pos: Vector3 = orig + vel * st + Vector3(0.0, -9.8 * 0.5 * st * st, 0.0)
			if pos.y < 0.15:
				pos.y = 0.15
			sn.position = pos
			sn.rotation = (sh["spin"] as Vector3) * st
			sn.scale = Vector3.ONE * clampf(1.0 - st / 2.4, 0.05, 1.0)

	_cam.position = cam_pos + shake
	_cam.look_at(cam_look, Vector3.UP)
