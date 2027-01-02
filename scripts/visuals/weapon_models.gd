class_name WeaponModels
extends RefCounted
## Builds distinct, bespoke low-poly 3D weapon models for every individual weapon
## in the game so Common starter gear, Rare upgrades, Epic runeblades, and
## Legendary relics each have unmistakable silhouettes, guards, runes, and flair.
##
## Local weapon frame (child of WeaponHandPivot):
##   -Z = length from grip toward tip
##   -Y = primary cutting edge (for dynamic slash-tangent alignment)
##   (0, 0, 0) = hand grip center


static func build_weapon(
	parent: Node3D,
	weapon_id: String,
	def: Dictionary,
	active_spell_color: Color
) -> Dictionary:
	var w_class: String = str(def.get("weapon_class", "sword"))
	var primary: Color = def.get("color", Color(0.82, 0.86, 0.92, 1.0))
	var trim: Color = def.get("trim_color", Color(0.95, 0.78, 0.30, 1.0))
	var rarity: String = str(def.get("rarity", "common"))

	var wood_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.36, 0.22, 0.13, 1.0), 0.06, 0.76)
	var dark_leather: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.18, 0.13, 0.12, 1.0), 0.08, 0.80)
	var dark_iron: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.25, 0.30, 1.0), 0.68, 0.38)
	var blade_emit: Color = trim if rarity in ["epic", "legendary"] else Color.BLACK
	var blade_emit_e: float = 1.20 if rarity == "legendary" else (0.68 if rarity == "epic" else 0.0)
	var primary_mat: StandardMaterial3D = LowPolyMeshes.make_mat(primary, 0.76, 0.24, blade_emit, blade_emit_e)
	var trim_emit_e: float = 1.15 if rarity in ["epic", "legendary"] else (0.55 if rarity == "rare" else 0.0)
	var trim_mat: StandardMaterial3D = LowPolyMeshes.make_mat(trim, 0.68, 0.28, trim if trim_emit_e > 0.0 else Color.BLACK, trim_emit_e)

	var out: Dictionary = {
		"blade_mat": null,
		"staff_orb_mat": null,
		"bow_arrow_mat": null,
		"tip_marker": null,
		"inner_marker": null,
		"weapon_muzzle": null,
		"bow_limb_top_pivot": null,
		"bow_limb_bot_pivot": null,
		"bow_string_upper": null,
		"bow_string_lower": null,
		"bow_arrow_node": null,
		"bow_nock_marker": null,
	}

	match w_class:
		"sword":
			_build_sword(parent, weapon_id, primary, trim, rarity, primary_mat, trim_mat, wood_mat, dark_leather, dark_iron, out)
		"axe":
			_build_axe(parent, weapon_id, primary, trim, rarity, primary_mat, trim_mat, wood_mat, dark_iron, out)
		"dagger":
			_build_dagger(parent, weapon_id, primary, trim, rarity, primary_mat, trim_mat, dark_leather, out)
		"bow":
			_build_bow(parent, weapon_id, def, primary, trim, rarity, trim_mat, blade_emit, blade_emit_e, out)
		"staff":
			_build_staff(parent, weapon_id, primary, trim, rarity, trim_mat, wood_mat, dark_iron, active_spell_color, out)
		"wand":
			_build_wand(parent, weapon_id, primary, trim, rarity, trim_mat, wood_mat, active_spell_color, out)

	# Attach signature elemental aura VFX onto any elemental weapon so its element is unmistakable
	var w_elem: String = str(def.get("weapon_element", ""))
	if w_elem in ["fire", "frost", "lightning", "poison", "void"]:
		var tip_anchor: Node3D = out.get("tip_marker", null) as Node3D
		var vfx_host: Node3D = tip_anchor if tip_anchor != null else parent
		ElementalVFX.attach_element_vfx(vfx_host, w_elem, 0.14, false, "WeaponElementVFX")

	return out


static func _add_markers(parent: Node3D, tip_pos: Vector3, inner_pos: Vector3, out: Dictionary) -> void:
	var tip_m: Marker3D = Marker3D.new()
	tip_m.name = "WeaponTipMarker"
	tip_m.position = tip_pos
	parent.add_child(tip_m)
	var inner_m: Marker3D = Marker3D.new()
	inner_m.name = "WeaponInnerMarker"
	inner_m.position = inner_pos
	parent.add_child(inner_m)
	out["tip_marker"] = tip_m
	out["inner_marker"] = inner_m


static func _build_sword(
	root: Node3D,
	weapon_id: String,
	primary: Color,
	trim: Color,
	_rarity: String,
	primary_mat: StandardMaterial3D,
	trim_mat: StandardMaterial3D,
	wood_mat: StandardMaterial3D,
	dark_leather: StandardMaterial3D,
	dark_iron: StandardMaterial3D,
	out: Dictionary
) -> void:
	out["blade_mat"] = primary_mat
	match weapon_id:
		"iron_shortsword":
			# Humble, compact starter iron shortsword: plain wood grip, flat iron bar guard, short stubby blade
			LowPolyMeshes.add_detail(
				root, "Grip",
				LowPolyMeshes.lathe("swd_iron_grip", [
					Vector3(0.042, -0.10, 0.85),
					Vector3(0.036, 0.0, 0.96),
					Vector3(0.042, 0.10, 1.00),
				], 6),
				wood_mat, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "Pommel",
				LowPolyMeshes.lathe("swd_iron_pommel", [
					Vector3(0.0, -0.05, 0.80),
					Vector3(0.056, 0.0, 1.0),
					Vector3(0.0, 0.05, 0.95),
				], 6),
				dark_iron, Vector3(0.0, 0.0, 0.13), Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "Crossguard",
				LowPolyMeshes.beveled_block("swd_iron_guard", Vector3(0.075, 0.28, 0.075), 0.015),
				dark_iron, Vector3(0.0, 0.0, -0.12)
			)
			LowPolyMeshes.add_detail(
				root, "Blade",
				LowPolyMeshes.sword_blade("swd_iron_blade", 0.74, 0.125, 0.044, 0.28, 0.0, 1.06),
				primary_mat, Vector3(0.0, 0.0, -0.50), Vector3(0.0, 0.0, 90.0)
			)
			_add_markers(root, Vector3(0.0, 0.0, -0.87), Vector3(0.0, 0.0, -0.22), out)

		"tempered_blade":
			# Sleek polished knight's longsword: long tapered fuller blade, angled wing crossguard, faceted pommel
			var fuller_mat: StandardMaterial3D = LowPolyMeshes.make_mat(primary.darkened(0.24), 0.82, 0.22)
			LowPolyMeshes.add_detail(
				root, "Grip",
				LowPolyMeshes.lathe("swd_temp_grip", [
					Vector3(0.044, -0.13, 0.86),
					Vector3(0.038, 0.0, 0.98),
					Vector3(0.048, 0.13, 1.04),
				], 6),
				dark_leather, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "Pommel",
				LowPolyMeshes.crystal("swd_temp_pommel", 0.072, 0.14, 6),
				trim_mat, Vector3(0.0, 0.0, 0.17), Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "Crossguard",
				LowPolyMeshes.beveled_block("swd_temp_guard", Vector3(0.088, 0.42, 0.095), 0.020, Vector2(0.92, 1.06), Vector2(1.04, 0.92)),
				trim_mat, Vector3(0.0, 0.0, -0.14)
			)
			LowPolyMeshes.add_detail(
				root, "QuillonTop",
				LowPolyMeshes.beveled_block("swd_temp_quil", Vector3(0.055, 0.11, 0.095), 0.015),
				trim_mat, Vector3(0.0, 0.21, -0.19), Vector3(26.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "QuillonBot",
				LowPolyMeshes.beveled_block("swd_temp_quil", Vector3(0.055, 0.11, 0.095), 0.015),
				trim_mat, Vector3(0.0, -0.21, -0.19), Vector3(-26.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "Blade",
				LowPolyMeshes.sword_blade("swd_temp_blade", 1.04, 0.148, 0.052, 0.22, 0.0, 1.14),
				primary_mat, Vector3(0.0, 0.0, -0.68), Vector3(0.0, 0.0, 90.0)
			)
			LowPolyMeshes.add_detail(
				root, "BladeFuller",
				LowPolyMeshes.beveled_block("swd_temp_fuller", Vector3(0.062, 0.044, 0.56), 0.010),
				fuller_mat, Vector3(0.0, 0.0, -0.50)
			)
			_add_markers(root, Vector3(0.0, 0.0, -1.20), Vector3(0.0, 0.0, -0.24), out)

		"crimson_fang":
			# Rare Swept Crimson Falchion / Dragon-Fang Sabre: curved serrated blade, horned gold guard, glowing ruby gem
			var ruby_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.22, 0.34, 1.0), 0.15, 0.16, Color(1.0, 0.18, 0.28, 1.0), 2.4)
			var spine_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.28, 0.07, 0.12, 1.0), 0.58, 0.32)
			LowPolyMeshes.add_detail(
				root, "Grip",
				LowPolyMeshes.lathe("swd_fang_grip", [
					Vector3(0.046, -0.13, 0.85),
					Vector3(0.040, 0.0, 0.98),
					Vector3(0.052, 0.13, 1.06),
				], 6),
				spine_mat, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "PommelClaw",
				LowPolyMeshes.curved_horn("swd_fang_pommel", 0.16, 0.052, 0.016, Vector3(0.0, 0.0, 0.06), 3, 5),
				trim_mat, Vector3(0.0, 0.0, 0.14), Vector3(95.0, 0.0, 0.0)
			)
			# Swept twin dragon-horn crossguard
			LowPolyMeshes.add_detail(
				root, "GuardCore",
				LowPolyMeshes.beveled_block("swd_fang_gcore", Vector3(0.11, 0.24, 0.12), 0.025),
				trim_mat, Vector3(0.0, 0.0, -0.14)
			)
			LowPolyMeshes.add_detail(
				root, "GuardHornU",
				LowPolyMeshes.curved_horn("swd_fang_horn", 0.24, 0.052, 0.015, Vector3(0.0, 0.0, -0.09), 3, 5),
				trim_mat, Vector3(0.0, 0.09, -0.15), Vector3(0.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "GuardHornD",
				LowPolyMeshes.curved_horn("swd_fang_horn", 0.24, 0.052, 0.015, Vector3(0.0, 0.0, -0.09), 3, 5),
				trim_mat, Vector3(0.0, -0.09, -0.15), Vector3(0.0, 0.0, 180.0)
			)
			LowPolyMeshes.add_detail(
				root, "RubyHeart",
				LowPolyMeshes.crystal("swd_fang_ruby", 0.068, 0.14, 5),
				ruby_mat, Vector3(0.0, 0.0, -0.16), Vector3(0.0, 0.0, 90.0)
			)
			# Curved crimson sabre blade (curve_x maps to +Y when rotated 90 deg around Z)
			LowPolyMeshes.add_detail(
				root, "Blade",
				LowPolyMeshes.sword_blade("swd_fang_blade", 1.12, 0.175, 0.056, 0.26, -0.14, 1.24),
				primary_mat, Vector3(0.0, 0.0, -0.72), Vector3(0.0, 0.0, 90.0)
			)
			# Jagged dorsal fang teeth along the upper spine
			for ti in range(3):
				var tz: float = -0.36 - float(ti) * 0.22
				var ty: float = 0.085 - float(ti) * 0.025
				LowPolyMeshes.add_detail(
					root, "SpineFang_%d" % ti,
					LowPolyMeshes.crystal("swd_fang_tooth", 0.036, 0.13, 4),
					trim_mat, Vector3(0.0, ty, tz), Vector3(-28.0, 0.0, 0.0)
				)
			_add_markers(root, Vector3(0.0, -0.14, -1.28), Vector3(0.0, 0.0, -0.25), out)

		_:
			# Epic Obsidian Reaver (and any future epic/legendary swords): Colossal broad runeblade greatsword!
			var obs_dark: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.14, 0.08, 0.22, 1.0), 0.72, 0.26, primary, 0.35)
			var rune_mat: StandardMaterial3D = LowPolyMeshes.make_mat(trim.lightened(0.20), 0.20, 0.16, trim, 2.8)
			LowPolyMeshes.add_detail(
				root, "Grip",
				LowPolyMeshes.lathe("swd_obs_grip", [
					Vector3(0.052, -0.17, 0.86),
					Vector3(0.044, 0.0, 0.98),
					Vector3(0.058, 0.16, 1.06),
				], 6),
				obs_dark, Vector3(0.0, 0.0, 0.02), Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "PommelCrown",
				LowPolyMeshes.crystal("swd_obs_pommel", 0.095, 0.20, 6),
				rune_mat, Vector3(0.0, 0.0, 0.23), Vector3(-90.0, 0.0, 0.0)
			)
			# Massive spiked bat-wing obsidian crossguard
			LowPolyMeshes.add_detail(
				root, "GuardHub",
				LowPolyMeshes.beveled_block("swd_obs_ghub", Vector3(0.14, 0.34, 0.15), 0.03),
				obs_dark, Vector3(0.0, 0.0, -0.17)
			)
			LowPolyMeshes.add_detail(
				root, "GuardWingU",
				LowPolyMeshes.curved_horn("swd_obs_wing", 0.32, 0.068, 0.018, Vector3(0.0, 0.0, -0.14), 3, 5),
				obs_dark, Vector3(0.0, 0.13, -0.17), Vector3(0.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "GuardWingD",
				LowPolyMeshes.curved_horn("swd_obs_wing", 0.32, 0.068, 0.018, Vector3(0.0, 0.0, -0.14), 3, 5),
				obs_dark, Vector3(0.0, -0.13, -0.17), Vector3(0.0, 0.0, 180.0)
			)
			LowPolyMeshes.add_detail(
				root, "GuardGem",
				LowPolyMeshes.crystal("swd_obs_gem", 0.082, 0.16, 4),
				rune_mat, Vector3(0.0, 0.0, -0.19), Vector3(0.0, 0.0, 90.0)
			)
			# Colossal broad greatsword blade + twin ricasso shoulder prongs
			LowPolyMeshes.add_detail(
				root, "Blade",
				LowPolyMeshes.sword_blade("swd_obs_blade", 1.26, 0.235, 0.072, 0.22, 0.0, 1.26),
				primary_mat, Vector3(0.0, 0.0, -0.82), Vector3(0.0, 0.0, 90.0)
			)
			LowPolyMeshes.add_detail(
				root, "RicassoFinU",
				LowPolyMeshes.crystal("swd_obs_fin", 0.052, 0.20, 4),
				obs_dark, Vector3(0.0, 0.14, -0.46), Vector3(-42.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "RicassoFinD",
				LowPolyMeshes.crystal("swd_obs_fin", 0.052, 0.20, 4),
				obs_dark, Vector3(0.0, -0.14, -0.46), Vector3(42.0, 0.0, 180.0)
			)
			# 3 glowing runic chevrons inlaid along the center of the blade
			for ri in range(3):
				var rz: float = -0.42 - float(ri) * 0.24
				LowPolyMeshes.add_detail(
					root, "BladeRune_%d" % ri,
					LowPolyMeshes.crystal("swd_obs_rune", 0.044, 0.13, 4),
					rune_mat, Vector3(0.0, 0.0, rz), Vector3(-90.0, 0.0, 0.0)
				)
			_add_markers(root, Vector3(0.0, 0.0, -1.46), Vector3(0.0, 0.0, -0.28), out)


static func _build_axe(
	root: Node3D,
	weapon_id: String,
	primary: Color,
	trim: Color,
	_rarity: String,
	primary_mat: StandardMaterial3D,
	trim_mat: StandardMaterial3D,
	wood_mat: StandardMaterial3D,
	dark_iron: StandardMaterial3D,
	out: Dictionary
) -> void:
	match weapon_id:
		"cleaver_hatchet":
			# Compact single-bit woodsman / iron cleaver hatchet
			LowPolyMeshes.add_detail(
				root, "AxeHaft",
				LowPolyMeshes.lathe("axe_hatchet_haft", [
					Vector3(0.040, -0.20, 0.88),
					Vector3(0.038, 0.24, 0.96),
					Vector3(0.048, 0.82, 1.04),
				], 6),
				wood_mat, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "AxeHead",
				LowPolyMeshes.beveled_block("axe_hatchet_head", Vector3(0.075, 0.34, 0.36), 0.018, Vector2(1.08, 0.76), Vector2(0.35, 1.15)),
				primary_mat, Vector3(0.0, -0.15, -0.68)
			)
			LowPolyMeshes.add_detail(
				root, "AxeCap",
				LowPolyMeshes.beveled_block("axe_hatchet_cap", Vector3(0.085, 0.12, 0.18), 0.015),
				dark_iron, Vector3(0.0, 0.04, -0.68)
			)
			_add_markers(root, Vector3(0.0, -0.34, -0.84), Vector3(0.0, -0.10, -0.52), out)

		"frostbone_battleaxe":
			# Rare Frostbone Battleaxe: pale bone-wrapped haft, glacial crystal blade, rear frost pick, jutting ice shards
			var bone_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.86, 0.84, 0.74, 1.0), 0.12, 0.62)
			var ice_glow: StandardMaterial3D = LowPolyMeshes.make_mat(primary.lightened(0.22), 0.20, 0.18, primary, 2.1)
			LowPolyMeshes.add_detail(
				root, "AxeHaft",
				LowPolyMeshes.lathe("axe_frost_haft", [
					Vector3(0.046, -0.28, 0.86),
					Vector3(0.042, 0.32, 0.96),
					Vector3(0.058, 1.12, 1.06),
				], 6),
				bone_mat, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "BoneCollar",
				LowPolyMeshes.beveled_block("axe_frost_collar", Vector3(0.14, 0.16, 0.22), 0.03),
				bone_mat, Vector3(0.0, 0.0, -0.86)
			)
			LowPolyMeshes.add_detail(
				root, "FrostBlade",
				LowPolyMeshes.beveled_block("axe_frost_blade", Vector3(0.088, 0.50, 0.54), 0.022, Vector2(1.15, 0.68), Vector2(0.28, 1.24)),
				primary_mat, Vector3(0.0, -0.24, -0.86)
			)
			LowPolyMeshes.add_detail(
				root, "FrostEdge",
				LowPolyMeshes.beveled_block("axe_frost_edge", Vector3(0.036, 0.09, 0.64), 0.012, Vector2(1.0, 0.95), Vector2(0.32, 1.08)),
				ice_glow, Vector3(0.0, -0.47, -0.86)
			)
			LowPolyMeshes.add_detail(
				root, "RearPick",
				LowPolyMeshes.curved_horn("axe_frost_pick", 0.30, 0.062, 0.014, Vector3(0.0, 0.0, -0.08), 3, 4),
				ice_glow, Vector3(0.0, 0.08, -0.86), Vector3(0.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "FrostSpikeTip",
				LowPolyMeshes.crystal("axe_frost_tip", 0.075, 0.32, 5),
				ice_glow, Vector3(0.0, 0.0, -1.24), Vector3(-90.0, 0.0, 0.0)
			)
			_add_markers(root, Vector3(0.0, -0.50, -1.04), Vector3(0.0, -0.15, -0.66), out)

		_:
			# Legendary Marrow's Waraxe: Colossal double-headed executioner's waraxe with twin molten-fire crescent blades!
			var obs_haft: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.16, 0.12, 0.14, 1.0), 0.55, 0.38)
			var magma_mat: StandardMaterial3D = LowPolyMeshes.make_mat(trim.lightened(0.15), 0.25, 0.18, primary, 2.8)
			LowPolyMeshes.add_detail(
				root, "AxeHaft",
				LowPolyMeshes.lathe("axe_war_haft", [
					Vector3(0.054, -0.34, 0.86),
					Vector3(0.048, 0.36, 0.96),
					Vector3(0.064, 1.24, 1.08),
				], 6),
				obs_haft, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "FurnaceHub",
				LowPolyMeshes.beveled_block("axe_war_hub", Vector3(0.16, 0.20, 0.30), 0.035),
				dark_iron, Vector3(0.0, 0.0, -0.94)
			)
			LowPolyMeshes.add_detail(
				root, "FurnaceCore",
				LowPolyMeshes.crystal("axe_war_core", 0.10, 0.20, 6),
				magma_mat, Vector3(0.0, 0.0, -0.94), Vector3(0.0, 0.0, 90.0)
			)
			# Twin massive opposing crescent blades (-Y primary and +Y mirrored)
			LowPolyMeshes.add_detail(
				root, "BladeMain",
				LowPolyMeshes.beveled_block("axe_war_blade", Vector3(0.095, 0.56, 0.64), 0.024, Vector2(1.18, 0.64), Vector2(0.26, 1.28)),
				primary_mat, Vector3(0.0, -0.28, -0.94)
			)
			LowPolyMeshes.add_detail(
				root, "EdgeMain",
				LowPolyMeshes.beveled_block("axe_war_edge", Vector3(0.040, 0.10, 0.76), 0.014, Vector2(1.0, 0.96), Vector2(0.30, 1.10)),
				magma_mat, Vector3(0.0, -0.54, -0.94)
			)
			LowPolyMeshes.add_detail(
				root, "BladeTwin",
				LowPolyMeshes.beveled_block("axe_war_blade", Vector3(0.095, 0.56, 0.64), 0.024, Vector2(1.18, 0.64), Vector2(0.26, 1.28)),
				primary_mat, Vector3(0.0, 0.28, -0.94), Vector3(0.0, 0.0, 180.0)
			)
			LowPolyMeshes.add_detail(
				root, "EdgeTwin",
				LowPolyMeshes.beveled_block("axe_war_edge", Vector3(0.040, 0.10, 0.76), 0.014, Vector2(1.0, 0.96), Vector2(0.30, 1.10)),
				magma_mat, Vector3(0.0, 0.54, -0.94), Vector3(0.0, 0.0, 180.0)
			)
			LowPolyMeshes.add_detail(
				root, "SpearFinial",
				LowPolyMeshes.crystal("axe_war_spear", 0.088, 0.36, 4),
				trim_mat, Vector3(0.0, 0.0, -1.36), Vector3(-90.0, 0.0, 0.0)
			)
			_add_markers(root, Vector3(0.0, -0.56, -1.16), Vector3(0.0, -0.18, -0.72), out)


static func _build_dagger(
	root: Node3D,
	weapon_id: String,
	primary: Color,
	trim: Color,
	_rarity: String,
	primary_mat: StandardMaterial3D,
	trim_mat: StandardMaterial3D,
	dark_leather: StandardMaterial3D,
	out: Dictionary
) -> void:
	match weapon_id:
		"shadow_dirk":
			# Simple compact straight stiletto dirk
			LowPolyMeshes.add_detail(
				root, "DaggerGrip",
				LowPolyMeshes.lathe("dag_shadow_grip", [
					Vector3(0.038, -0.10, 0.88),
					Vector3(0.032, 0.0, 0.96),
					Vector3(0.040, 0.10, 1.02),
				], 6),
				dark_leather, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "DaggerGuard",
				LowPolyMeshes.beveled_block("dag_shadow_guard", Vector3(0.056, 0.22, 0.062), 0.014),
				trim_mat, Vector3(0.0, 0.0, -0.11)
			)
			LowPolyMeshes.add_detail(
				root, "DaggerBlade",
				LowPolyMeshes.sword_blade("dag_shadow_blade", 0.58, 0.095, 0.038, 0.36, 0.0, 1.08),
				primary_mat, Vector3(0.0, 0.0, -0.40), Vector3(0.0, 0.0, 90.0)
			)
			_add_markers(root, Vector3(0.0, 0.0, -0.70), Vector3(0.0, 0.0, -0.26), out)

		"venomfang_daggers":
			# Rare Venomfang Dagger: curved serpent-fang kris with glowing green venom vein & horned fang guard
			var venom_glow: StandardMaterial3D = LowPolyMeshes.make_mat(primary.lightened(0.20), 0.12, 0.18, primary, 2.5)
			LowPolyMeshes.add_detail(
				root, "DaggerGrip",
				LowPolyMeshes.lathe("dag_ven_grip", [
					Vector3(0.042, -0.11, 0.86),
					Vector3(0.036, 0.0, 0.96),
					Vector3(0.044, 0.11, 1.04),
				], 6),
				trim_mat, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "FangGuardU",
				LowPolyMeshes.curved_horn("dag_ven_guard", 0.16, 0.038, 0.012, Vector3(0.0, 0.0, -0.07), 3, 4),
				trim_mat, Vector3(0.0, 0.05, -0.12), Vector3(0.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "FangGuardD",
				LowPolyMeshes.curved_horn("dag_ven_guard", 0.16, 0.038, 0.012, Vector3(0.0, 0.0, -0.07), 3, 4),
				trim_mat, Vector3(0.0, -0.05, -0.12), Vector3(0.0, 0.0, 180.0)
			)
			LowPolyMeshes.add_detail(
				root, "FangBlade",
				LowPolyMeshes.sword_blade("dag_ven_blade", 0.70, 0.128, 0.046, 0.34, -0.09, 1.18),
				primary_mat, Vector3(0.0, 0.0, -0.47), Vector3(0.0, 0.0, 90.0)
			)
			LowPolyMeshes.add_detail(
				root, "VenomVein",
				LowPolyMeshes.crystal("dag_ven_gem", 0.038, 0.24, 4),
				venom_glow, Vector3(0.0, -0.02, -0.34), Vector3(-90.0, 0.0, 0.0)
			)
			_add_markers(root, Vector3(0.0, -0.08, -0.82), Vector3(0.0, 0.0, -0.30), out)

		_:
			# Epic Voidglass Twinblades: twin parallel crystalline void-prongs flanking a glowing lightning shard!
			var spark_mat: StandardMaterial3D = LowPolyMeshes.make_mat(trim.lightened(0.22), 0.15, 0.14, trim, 2.8)
			LowPolyMeshes.add_detail(
				root, "DaggerGrip",
				LowPolyMeshes.lathe("dag_void_grip", [
					Vector3(0.044, -0.12, 0.88),
					Vector3(0.038, 0.0, 0.96),
					Vector3(0.048, 0.12, 1.04),
				], 6),
				dark_leather, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "VoidGuard",
				LowPolyMeshes.beveled_block("dag_void_guard", Vector3(0.085, 0.32, 0.09), 0.020),
				trim_mat, Vector3(0.0, 0.0, -0.13)
			)
			# Twin parallel crystal blades + glowing central energy prism
			LowPolyMeshes.add_detail(
				root, "VoidProngU",
				LowPolyMeshes.sword_blade("dag_void_prong", 0.72, 0.075, 0.038, 0.32, 0.0, 1.08),
				primary_mat, Vector3(0.0, 0.068, -0.49), Vector3(0.0, 0.0, 90.0)
			)
			LowPolyMeshes.add_detail(
				root, "VoidProngD",
				LowPolyMeshes.sword_blade("dag_void_prong", 0.72, 0.075, 0.038, 0.32, 0.0, 1.08),
				primary_mat, Vector3(0.0, -0.068, -0.49), Vector3(0.0, 0.0, 90.0)
			)
			LowPolyMeshes.add_detail(
				root, "VoidCore",
				LowPolyMeshes.crystal("dag_void_core", 0.048, 0.34, 4),
				spark_mat, Vector3(0.0, 0.0, -0.36), Vector3(-90.0, 0.0, 0.0)
			)
			_add_markers(root, Vector3(0.0, 0.0, -0.86), Vector3(0.0, 0.0, -0.30), out)


static func _build_bow(
	root: Node3D,
	weapon_id: String,
	def: Dictionary,
	primary: Color,
	trim: Color,
	rarity: String,
	trim_mat: StandardMaterial3D,
	blade_emit: Color,
	blade_emit_e: float,
	out: Dictionary
) -> void:
	var bow_wood: StandardMaterial3D = LowPolyMeshes.make_mat(primary, 0.22 if rarity != "common" else 0.10, 0.42 if rarity != "common" else 0.62, blade_emit, blade_emit_e * 0.65)
	var string_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.95, 0.96, 1.0, 1.0), 0.0, 0.35, Color(0.92, 0.96, 1.0, 1.0), 0.95 if rarity == "legendary" else 0.70)
	var w_elem_bow: String = str(def.get("weapon_element", ""))
	var arrow_glow_col: Color = ElementalVFX.get_element_color(w_elem_bow) if w_elem_bow in ["fire", "frost", "lightning", "poison"] else trim
	var arrow_mat: StandardMaterial3D = LowPolyMeshes.make_mat(arrow_glow_col.lightened(0.14), 0.35, 0.30, arrow_glow_col, 0.55 if rarity != "common" else 0.20)
	out["bow_arrow_mat"] = arrow_mat

	var limb_len: float = 0.48 if weapon_id == "hunters_shortbow" else (0.58 if weapon_id == "serpentwood_longbow" else 0.64)
	var riser_h: float = 0.30 if weapon_id == "hunters_shortbow" else 0.36

	LowPolyMeshes.add_detail(
		root, "BowRiser",
		LowPolyMeshes.beveled_block("bow_riser_" + weapon_id, Vector3(0.075, riser_h, 0.095), 0.018),
		trim_mat, Vector3.ZERO
	)
	if weapon_id == "astral_warbow":
		# Radiant celestial sight-crest wings on the Astral Warbow riser
		var star_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.65, 0.95, 1.0, 1.0), 0.20, 0.16, Color(0.45, 0.90, 1.0, 1.0), 2.5)
		LowPolyMeshes.add_detail(
			root, "AstralCrestU",
			LowPolyMeshes.curved_horn("bow_astral_crest", 0.22, 0.044, 0.012, Vector3(0.0, 0.0, -0.09), 3, 4),
			trim_mat, Vector3(0.0, 0.14, -0.05), Vector3(0.0, 0.0, 0.0)
		)
		LowPolyMeshes.add_detail(
			root, "AstralCrestD",
			LowPolyMeshes.curved_horn("bow_astral_crest", 0.22, 0.044, 0.012, Vector3(0.0, 0.0, -0.09), 3, 4),
			trim_mat, Vector3(0.0, -0.14, -0.05), Vector3(0.0, 0.0, 180.0)
		)
		LowPolyMeshes.add_detail(
			root, "AstralSightGem",
			LowPolyMeshes.crystal("bow_astral_gem", 0.052, 0.14, 4),
			star_mat, Vector3(0.0, 0.0, -0.10), Vector3(-90.0, 0.0, 0.0)
		)

	var top_piv: Node3D = Node3D.new()
	top_piv.name = "BowLimbTopPivot"
	top_piv.position = Vector3(0.0, riser_h * 0.48, 0.0)
	root.add_child(top_piv)
	LowPolyMeshes.add_detail(
		top_piv, "BowLimbTop",
		LowPolyMeshes.beveled_block("bow_limb_t_" + weapon_id, Vector3(0.058, limb_len, 0.072), 0.015, Vector2(0.58, 0.62), Vector2(1.0, 1.0)),
		bow_wood, Vector3(0.0, limb_len * 0.5, 0.0)
	)
	if weapon_id == "serpentwood_longbow":
		LowPolyMeshes.add_detail(
			top_piv, "SerpentTipU",
			LowPolyMeshes.curved_horn("bow_serp_tip", 0.18, 0.040, 0.012, Vector3(0.0, 0.0, 0.07), 3, 4),
			trim_mat, Vector3(0.0, limb_len * 0.94, 0.0), Vector3(0.0, 0.0, 0.0)
		)
	elif weapon_id == "astral_warbow":
		LowPolyMeshes.add_detail(
			top_piv, "AstralWingU",
			LowPolyMeshes.crystal("bow_astral_fin", 0.055, 0.26, 4),
			trim_mat, Vector3(0.0, limb_len * 0.72, -0.06), Vector3(-24.0, 0.0, 0.0)
		)

	var bot_piv: Node3D = Node3D.new()
	bot_piv.name = "BowLimbBotPivot"
	bot_piv.position = Vector3(0.0, -riser_h * 0.48, 0.0)
	root.add_child(bot_piv)
	LowPolyMeshes.add_detail(
		bot_piv, "BowLimbBot",
		LowPolyMeshes.beveled_block("bow_limb_b_" + weapon_id, Vector3(0.058, limb_len, 0.072), 0.015, Vector2(1.0, 1.0), Vector2(0.58, 0.62)),
		bow_wood, Vector3(0.0, -limb_len * 0.5, 0.0)
	)
	if weapon_id == "serpentwood_longbow":
		LowPolyMeshes.add_detail(
			bot_piv, "SerpentTipD",
			LowPolyMeshes.curved_horn("bow_serp_tip", 0.18, 0.040, 0.012, Vector3(0.0, 0.0, 0.07), 3, 4),
			trim_mat, Vector3(0.0, -limb_len * 0.94, 0.0), Vector3(0.0, 0.0, 180.0)
		)
	elif weapon_id == "astral_warbow":
		LowPolyMeshes.add_detail(
			bot_piv, "AstralWingD",
			LowPolyMeshes.crystal("bow_astral_fin", 0.055, 0.26, 4),
			trim_mat, Vector3(0.0, -limb_len * 0.72, -0.06), Vector3(24.0, 0.0, 180.0)
		)

	var str_u: MeshInstance3D = LowPolyMeshes.add_detail(
		root, "BowStringUpper",
		LowPolyMeshes.beveled_block("wpn_bow_string_seg", Vector3(0.022, 1.0, 0.022), 0.005),
		string_mat, Vector3(0.0, 0.32, 0.20)
	)
	var str_l: MeshInstance3D = LowPolyMeshes.add_detail(
		root, "BowStringLower",
		LowPolyMeshes.beveled_block("wpn_bow_string_seg", Vector3(0.022, 1.0, 0.022), 0.005),
		string_mat, Vector3(0.0, -0.32, 0.20)
	)
	var arrow_mi: MeshInstance3D = LowPolyMeshes.add_detail(
		root, "NockedArrow",
		LowPolyMeshes.lathe("wpn_bow_arrow_v2", [
			Vector3(0.0, -0.44, 1.15),
			Vector3(0.062, -0.29, 1.08),
			Vector3(0.022, -0.25, 0.96),
			Vector3(0.022, 0.30, 0.92),
			Vector3(0.064, 0.39, 1.04),
			Vector3(0.0, 0.44, 0.90),
		], 5, 1.0, 1.0, false, false),
		arrow_mat, Vector3(0.0, 0.02, -0.24), Vector3(90.0, 0.0, 0.0)
	)
	var muzzle: Marker3D = Marker3D.new()
	muzzle.name = "WeaponMuzzle"
	muzzle.position = Vector3(0.0, 0.02, -0.60)
	root.add_child(muzzle)
	var nock_m: Marker3D = Marker3D.new()
	nock_m.name = "BowNockMarker"
	nock_m.position = Vector3(0.0, 0.02, 0.22)
	root.add_child(nock_m)

	out["bow_limb_top_pivot"] = top_piv
	out["bow_limb_bot_pivot"] = bot_piv
	out["bow_string_upper"] = str_u
	out["bow_string_lower"] = str_l
	out["bow_arrow_node"] = arrow_mi
	out["bow_nock_marker"] = nock_m
	out["weapon_muzzle"] = muzzle
	out["bow_limb_base_y"] = riser_h * 0.48
	out["bow_limb_len"] = limb_len


static func _build_staff(
	root: Node3D,
	weapon_id: String,
	primary: Color,
	trim: Color,
	_rarity: String,
	trim_mat: StandardMaterial3D,
	wood_mat: StandardMaterial3D,
	dark_iron: StandardMaterial3D,
	spell_col: Color,
	out: Dictionary
) -> void:
	var orb_mat: StandardMaterial3D = LowPolyMeshes.make_mat(spell_col.lightened(0.20), 0.12, 0.18, spell_col, 2.7)
	out["staff_orb_mat"] = orb_mat

	match weapon_id:
		"oak_spellstaff":
			# Humble gnarled oak staff + small wooden fork + blue crystal
			LowPolyMeshes.add_detail(
				root, "StaffShaft",
				LowPolyMeshes.lathe("stf_oak_shaft", [
					Vector3(0.034, -0.54, 0.85),
					Vector3(0.040, 0.22, 0.96),
					Vector3(0.050, 0.96, 1.04),
				], 6),
				wood_mat, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "TwigU",
				LowPolyMeshes.curved_horn("stf_oak_twig", 0.22, 0.032, 0.014, Vector3(0.0, 0.0, 0.05), 2, 4),
				wood_mat, Vector3(0.0, 0.04, -0.96), Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "TwigD",
				LowPolyMeshes.curved_horn("stf_oak_twig", 0.22, 0.032, 0.014, Vector3(0.0, 0.0, 0.05), 2, 4),
				wood_mat, Vector3(0.0, -0.04, -0.96), Vector3(-90.0, 0.0, 180.0)
			)
			LowPolyMeshes.add_detail(
				root, "StaffOrb",
				LowPolyMeshes.crystal("stf_oak_orb", 0.12, 0.26, 5),
				orb_mat, Vector3(0.0, 0.0, -1.14)
			)

		"pyre_conduit_staff":
			# Rare Pyre Conduit Staff: forged iron shaft + 4-pronged golden brazier cage around roaring fireball orb!
			var ember_mat: StandardMaterial3D = LowPolyMeshes.make_mat(primary, 0.30, 0.22, primary, 2.2)
			LowPolyMeshes.add_detail(
				root, "StaffShaft",
				LowPolyMeshes.lathe("stf_pyre_shaft", [
					Vector3(0.038, -0.60, 0.86),
					Vector3(0.044, 0.22, 0.96),
					Vector3(0.060, 1.06, 1.06),
				], 6),
				dark_iron, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "BrazierCup",
				LowPolyMeshes.lathe("stf_pyre_cup", [
					Vector3(0.06, -0.06, 0.88),
					Vector3(0.15, 0.04, 1.04),
					Vector3(0.17, 0.10, 1.08),
				], 6),
				trim_mat, Vector3(0.0, 0.0, -1.04), Vector3(-90.0, 0.0, 0.0)
			)
			for ci in range(4):
				var ang: float = float(ci) * 90.0
				var rad: float = deg_to_rad(ang)
				LowPolyMeshes.add_detail(
					root, "CageProng_%d" % ci,
					LowPolyMeshes.curved_horn("stf_pyre_prong", 0.32, 0.036, 0.012, Vector3(0.0, 0.0, 0.08), 3, 4),
					trim_mat, Vector3(sin(rad) * 0.08, cos(rad) * 0.08, -1.08), Vector3(-90.0, 0.0, ang)
				)
			LowPolyMeshes.add_detail(
				root, "EmberRing",
				LowPolyMeshes.beveled_block("stf_pyre_ring", Vector3(0.22, 0.22, 0.06), 0.015),
				ember_mat, Vector3(0.0, 0.0, -1.04)
			)
			LowPolyMeshes.add_detail(
				root, "StaffOrb",
				LowPolyMeshes.crystal("stf_pyre_orb", 0.16, 0.34, 6),
				orb_mat, Vector3(0.0, 0.0, -1.28)
			)

		_:
			# Legendary Voidlord's Archstaff: towering obsidian rod, twin grand crescent horns, gilded halo & floating shards!
			var obs_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.16, 0.08, 0.26, 1.0), 0.68, 0.26, primary, 0.50)
			var gold_glow: StandardMaterial3D = LowPolyMeshes.make_mat(trim, 0.72, 0.20, trim, 1.9)
			LowPolyMeshes.add_detail(
				root, "StaffShaft",
				LowPolyMeshes.lathe("stf_void_shaft", [
					Vector3(0.040, -0.66, 0.86),
					Vector3(0.048, 0.24, 0.96),
					Vector3(0.066, 1.14, 1.08),
				], 6),
				obs_mat, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "CrownCollar",
				LowPolyMeshes.beveled_block("stf_void_collar", Vector3(0.20, 0.22, 0.16), 0.035),
				gold_glow, Vector3(0.0, 0.0, -1.10)
			)
			# Grand sweeping dual crescent horns
			LowPolyMeshes.add_detail(
				root, "VoidHornU",
				LowPolyMeshes.curved_horn("stf_void_horn", 0.44, 0.056, 0.016, Vector3(0.0, 0.0, 0.14), 4, 5),
				obs_mat, Vector3(0.0, 0.08, -1.14), Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "VoidHornD",
				LowPolyMeshes.curved_horn("stf_void_horn", 0.44, 0.056, 0.016, Vector3(0.0, 0.0, 0.14), 4, 5),
				obs_mat, Vector3(0.0, -0.08, -1.14), Vector3(-90.0, 0.0, 180.0)
			)
			# Golden halo ring framing the singularity orb
			var halo: TorusMesh = TorusMesh.new()
			halo.inner_radius = 0.20
			halo.outer_radius = 0.245
			halo.rings = 36
			halo.ring_segments = 16
			var halo_mi: MeshInstance3D = MeshInstance3D.new()
			halo_mi.name = "ArchHalo"
			halo_mi.mesh = halo
			halo_mi.set_surface_override_material(0, gold_glow)
			halo_mi.position = Vector3(0.0, 0.0, -1.36)
			halo_mi.rotation_degrees = Vector3(68.0, 0.0, 22.0)
			root.add_child(halo_mi)
			LowPolyMeshes.add_detail(
				root, "StaffOrb",
				LowPolyMeshes.crystal("stf_void_orb", 0.18, 0.38, 6),
				orb_mat, Vector3(0.0, 0.0, -1.36)
			)

	var muzzle: Marker3D = Marker3D.new()
	muzzle.name = "WeaponMuzzle"
	muzzle.position = Vector3(0.0, 0.0, -1.50 if weapon_id == "voidlord_archstaff" else -1.38)
	root.add_child(muzzle)
	out["weapon_muzzle"] = muzzle


static func _build_wand(
	root: Node3D,
	weapon_id: String,
	primary: Color,
	trim: Color,
	_rarity: String,
	trim_mat: StandardMaterial3D,
	wood_mat: StandardMaterial3D,
	spell_col: Color,
	out: Dictionary
) -> void:
	var orb_mat: StandardMaterial3D = LowPolyMeshes.make_mat(spell_col.lightened(0.20), 0.10, 0.16, spell_col, 2.8)
	var handle_wrap_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.22, 0.14, 0.09, 1.0), 0.05, 0.82)
	out["staff_orb_mat"] = orb_mat

	# Sculpted ergonomic wand grip + pommel cap sitting cleanly inside the right gauntlet fist
	LowPolyMeshes.add_detail(
		root, "WandGripWrap",
		LowPolyMeshes.lathe("wnd_grip_wrap", [
			Vector3(0.044, -0.10, 0.86),
			Vector3(0.048, 0.0, 1.00),
			Vector3(0.044, 0.10, 0.94),
		], 6),
		handle_wrap_mat, Vector3(0.0, 0.0, 0.0), Vector3(-90.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		root, "WandPommelCap",
		LowPolyMeshes.lathe("wnd_pommel_cap", [
			Vector3(0.0, -0.04, 0.86),
			Vector3(0.048, 0.0, 1.02),
			Vector3(0.036, 0.025, 1.06),
		], 6),
		trim_mat, Vector3(0.0, 0.0, 0.115), Vector3(-90.0, 0.0, 0.0)
	)

	match weapon_id:
		"sparkwood_wand":
			# Simple carved sparkwood wand + modest amber gem tip
			LowPolyMeshes.add_detail(
				root, "WandShaft",
				LowPolyMeshes.lathe("wnd_spark_shaft", [
					Vector3(0.032, -0.10, 0.90),
					Vector3(0.024, 0.24, 0.98),
					Vector3(0.016, 0.62, 1.06),
				], 6),
				wood_mat, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "WandTip",
				LowPolyMeshes.crystal("wnd_spark_tip", 0.068, 0.18, 5),
				orb_mat, Vector3(0.0, 0.0, -0.68), Vector3(-90.0, 0.0, 0.0)
			)

		"glacier_wand":
			# Rare Glacier Wand: frosted silver rod crowned with a 3-prong snowflake crystal cluster!
			var frost_shaft: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.74, 0.88, 0.98, 1.0), 0.56, 0.24)
			var ice_mat: StandardMaterial3D = LowPolyMeshes.make_mat(primary, 0.15, 0.14, primary, 2.1)
			LowPolyMeshes.add_detail(
				root, "WandShaft",
				LowPolyMeshes.lathe("wnd_glac_shaft", [
					Vector3(0.036, -0.12, 0.90),
					Vector3(0.028, 0.28, 0.98),
					Vector3(0.022, 0.70, 1.08),
				], 6),
				frost_shaft, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "FrostCollar",
				LowPolyMeshes.beveled_block("wnd_glac_col", Vector3(0.095, 0.095, 0.07), 0.018),
				ice_mat, Vector3(0.0, 0.0, -0.64)
			)
			LowPolyMeshes.add_detail(
				root, "WandTip",
				LowPolyMeshes.crystal("wnd_glac_tip", 0.088, 0.26, 6),
				orb_mat, Vector3(0.0, 0.0, -0.78), Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "FrostShardU",
				LowPolyMeshes.crystal("wnd_glac_side", 0.042, 0.18, 4),
				ice_mat, Vector3(0.0, 0.075, -0.70), Vector3(-52.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "FrostShardD",
				LowPolyMeshes.crystal("wnd_glac_side", 0.042, 0.18, 4),
				ice_mat, Vector3(0.0, -0.075, -0.70), Vector3(52.0, 0.0, 180.0)
			)

		_:
			# Epic Elder Rift Wand: ornate void-crystal scepter-wand with crescent prongs + floating rift shards!
			var rift_shaft: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.12, 0.36, 1.0), 0.65, 0.24, primary, 0.45)
			var cyan_shard: StandardMaterial3D = LowPolyMeshes.make_mat(trim.lightened(0.20), 0.16, 0.14, trim, 2.6)
			LowPolyMeshes.add_detail(
				root, "WandShaft",
				LowPolyMeshes.lathe("wnd_rift_shaft", [
					Vector3(0.038, -0.14, 0.88),
					Vector3(0.030, 0.30, 0.98),
					Vector3(0.034, 0.76, 1.08),
				], 6),
				rift_shaft, Vector3.ZERO, Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "RiftGuard",
				LowPolyMeshes.beveled_block("wnd_rift_guard", Vector3(0.11, 0.14, 0.08), 0.020),
				trim_mat, Vector3(0.0, 0.0, -0.14)
			)
			LowPolyMeshes.add_detail(
				root, "RiftHornU",
				LowPolyMeshes.curved_horn("wnd_rift_horn", 0.20, 0.032, 0.010, Vector3(0.0, 0.0, 0.06), 3, 4),
				trim_mat, Vector3(0.0, 0.04, -0.74), Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "RiftHornD",
				LowPolyMeshes.curved_horn("wnd_rift_horn", 0.20, 0.032, 0.010, Vector3(0.0, 0.0, 0.06), 3, 4),
				trim_mat, Vector3(0.0, -0.04, -0.74), Vector3(-90.0, 0.0, 180.0)
			)
			LowPolyMeshes.add_detail(
				root, "WandTip",
				LowPolyMeshes.crystal("wnd_rift_tip", 0.098, 0.28, 6),
				orb_mat, Vector3(0.0, 0.0, -0.88), Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "OrbitalShardL",
				LowPolyMeshes.crystal("wnd_rift_orb", 0.036, 0.13, 4),
				cyan_shard, Vector3(-0.11, 0.0, -0.84), Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "OrbitalShardR",
				LowPolyMeshes.crystal("wnd_rift_orb", 0.036, 0.13, 4),
				cyan_shard, Vector3(0.11, 0.0, -0.84), Vector3(-90.0, 0.0, 0.0)
			)

	var muzzle: Marker3D = Marker3D.new()
	muzzle.name = "WeaponMuzzle"
	muzzle.position = Vector3(0.0, 0.0, -0.98 if weapon_id == "elder_rift_wand" else -0.86)
	root.add_child(muzzle)
	out["weapon_muzzle"] = muzzle
