class_name HumanoidEnemies
extends RefCounted
## Re-skins the Brute (stone golem) and Cultist (bare cloak) as proper human
## figures: skulls with faces, necks, torsos, jointed limbs, hands, boots and
## gear, while reusing the existing animated nodes (legs, arms, staff).


static func _k(v: float) -> int:
	return int(round(v * 1000.0))


static func limb_mesh(r_top: float, r_bot: float, length: float) -> ArrayMesh:
	var half: float = length * 0.5
	return LowPolyMeshes.lathe(
		"hm_limb_%d_%d_%d" % [_k(r_top), _k(r_bot), _k(length)],
		[
			Vector3(r_bot, -half, 0.82),
			Vector3((r_top + r_bot) * 0.5 * 1.1, -half * 0.2, 0.97),
			Vector3(r_top, half, 1.04),
		],
		7
	)


static func blob_mesh(rx: float, ry: float, sides: int = 16) -> ArrayMesh:
	return LowPolyMeshes.sculpted_sphere(
		"hm_blob_s_%d_%d_%d" % [_k(rx), _k(ry), sides],
		rx, ry, rx * 0.96, 10, maxi(14, sides)
	)


static func block(key: String, size: Vector3, bevel: float = 0.03) -> ArrayMesh:
	return LowPolyMeshes.beveled_block("hm_" + key, size, bevel)


## Places a tapered limb between two points (thick end at a) as a child of parent.
static func place_limb(
	parent: Node3D, node_name: String, a: Vector3, b: Vector3,
	r_a: float, r_b: float, mat: Material
) -> MeshInstance3D:
	var length: float = a.distance_to(b)
	var mi: MeshInstance3D = LowPolyMeshes.add_detail(
		parent, node_name, limb_mesh(r_a, r_b, length), mat, (a + b) * 0.5
	)
	if mi:
		var dir: Vector3 = (a - b).normalized()
		mi.basis = Basis(Quaternion(Vector3.UP, dir))
	return mi


static func _mat(col: Color, metal: float = 0.0, rough: float = 0.8, emis: Color = Color(0, 0, 0, 0), e: float = 0.0) -> StandardMaterial3D:
	return LowPolyMeshes.make_mat(col, metal, rough, emis, e)


static func _hide(visual: Node3D, path: String) -> void:
	var n: Node3D = visual.get_node_or_null(path) as Node3D
	if n:
		n.visible = false


# --------------------------------------------------------------------------
# BRUTE: hulking human warrior
# --------------------------------------------------------------------------
static func humanize_brute(brute: Node3D, variant_id: String) -> void:
	var v: Node3D = brute.get_node_or_null("Visual") as Node3D
	if v == null:
		return

	var skin_col: Color = Color(0.74, 0.50, 0.38)
	var hair_col: Color = Color(0.14, 0.09, 0.07)
	var armor_col: Color = Color(0.30, 0.28, 0.31)
	var armor_metal: float = 0.62
	var cloth_col: Color = Color(0.36, 0.14, 0.10)
	var glow_col: Color = Color(1.0, 0.45, 0.10)
	if variant_id == "glacier":
		skin_col = Color(0.72, 0.80, 0.88)
		hair_col = Color(0.86, 0.92, 0.98)
		armor_col = Color(0.36, 0.52, 0.66)
		cloth_col = Color(0.20, 0.30, 0.42)
		glow_col = Color(0.55, 0.95, 1.0)
	elif variant_id == "stormforged":
		skin_col = Color(0.62, 0.60, 0.66)
		hair_col = Color(0.08, 0.08, 0.12)
		armor_col = Color(0.78, 0.52, 0.22)
		armor_metal = 0.8
		cloth_col = Color(0.14, 0.16, 0.26)
		glow_col = Color(0.66, 0.26, 1.0)

	var skin: StandardMaterial3D = _mat(skin_col, 0.0, 0.74)
	var skin_dark: StandardMaterial3D = _mat(skin_col.darkened(0.22), 0.0, 0.8)
	var hair: StandardMaterial3D = _mat(hair_col, 0.0, 0.92)
	var armor: StandardMaterial3D = _mat(armor_col, armor_metal, 0.4)
	var leather: StandardMaterial3D = _mat(Color(0.28, 0.17, 0.11), 0.04, 0.82)
	var cloth: StandardMaterial3D = _mat(cloth_col, 0.0, 0.9)
	var bone: StandardMaterial3D = _mat(Color(0.86, 0.82, 0.72), 0.05, 0.6)
	var glow: StandardMaterial3D = _mat(glow_col, 0.1, 0.3, glow_col, 2.8)

	# Torso: broad chest tapering to a waist
	var body: MeshInstance3D = v.get_node_or_null("BodyMesh") as MeshInstance3D
	if body:
		LowPolyMeshes.swap_mesh(
			body,
			LowPolyMeshes.lathe("hm_brute_torso", [
				Vector3(0.34, -0.56, 0.80),
				Vector3(0.40, -0.34, 0.90),
				Vector3(0.44, -0.05, 0.98),
				Vector3(0.50, 0.22, 1.06),
				Vector3(0.44, 0.44, 1.04),
				Vector3(0.20, 0.55, 1.0),
			], 9, 1.18, 0.78),
			skin
		)
		for c in body.get_children():
			if c is MeshInstance3D and c.name.begins_with("BackCrystal"):
				(c as Node3D).visible = false
		LowPolyMeshes.add_detail(body, "Neck", limb_mesh(0.13, 0.16, 0.24), skin, Vector3(0.0, 0.62, -0.03))
		for side in [-1.0, 1.0]:
			LowPolyMeshes.add_detail(
				body, "Pec_%d" % int(side),
				LowPolyMeshes.sculpted_sphere("brute_pec_sph", 0.21, 0.14, 0.12, 8, 14),
				skin, Vector3(side * 0.20, 0.24, -0.32), Vector3(-8.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				body, "Deltoid_%d" % int(side),
				LowPolyMeshes.sculpted_sphere("brute_delt_sph", 0.20, 0.19, 0.19, 8, 14),
				skin, Vector3(side * 0.56, 0.34, 0.0)
			)
		LowPolyMeshes.add_detail(
			body, "Abs",
			LowPolyMeshes.sculpted_sphere("brute_abs_sph", 0.20, 0.22, 0.08, 8, 14),
			skin_dark, Vector3(0.0, -0.10, -0.34)
		)
		LowPolyMeshes.add_detail(
			body, "Belt",
			LowPolyMeshes.lathe("hm_brute_belt", [Vector3(0.39, 0.07, 1.0), Vector3(0.39, -0.07, 0.9)], 10, 1.18, 0.8),
			leather, Vector3(0.0, -0.5, 0.0)
		)
		LowPolyMeshes.add_detail(body, "Buckle", block("brute_buckle", Vector3(0.16, 0.14, 0.05), 0.02), armor, Vector3(0.0, -0.5, -0.33))
		LowPolyMeshes.add_detail(
			body, "Kilt",
			LowPolyMeshes.lathe("hm_brute_kilt", [Vector3(0.38, 0.22, 1.0), Vector3(0.5, -0.22, 0.8)], 10, 1.18, 0.9, false, false),
			cloth, Vector3(0.0, -0.72, 0.0)
		)
		LowPolyMeshes.add_detail(body, "ChestStrap", block("brute_strap", Vector3(0.1, 0.95, 0.05), 0.015), leather, Vector3(0.0, 0.08, -0.38), Vector3(0.0, 0.0, 38.0))

	# Legs and boots
	for side in ["L", "R"]:
		var leg: MeshInstance3D = v.get_node_or_null("LegPivot%s/Leg%s" % [side, side]) as MeshInstance3D
		if leg:
			LowPolyMeshes.swap_mesh(leg, limb_mesh(0.19, 0.14, 0.64), skin)
			LowPolyMeshes.add_detail(leg, "Greave", block("brute_greave", Vector3(0.28, 0.30, 0.28), 0.04), armor, Vector3(0.0, -0.14, -0.02))
			LowPolyMeshes.add_detail(leg, "Knee", block("brute_knee", Vector3(0.26, 0.14, 0.12), 0.04), armor, Vector3(0.0, 0.1, -0.14))
		var foot: MeshInstance3D = v.get_node_or_null("LegPivot%s/Foot%s" % [side, side]) as MeshInstance3D
		if foot:
			LowPolyMeshes.swap_mesh(foot, block("brute_boot", Vector3(0.34, 0.20, 0.52), 0.05), leather)

		# Pauldrons
		var sh: MeshInstance3D = v.get_node_or_null("Shoulder%s" % side) as MeshInstance3D
		if sh:
			LowPolyMeshes.swap_mesh(sh, LowPolyMeshes.pauldron("hm_brute_pauldron", 0.62, 0.34, 0.62, 0.08), armor)
			sh.rotation_degrees = Vector3(0.0, 0.0 if side == "L" else 180.0, 18.0 if side == "L" else -18.0)

	# Head: smooth anatomical skull, face, beard and horned helm
	var head: MeshInstance3D = v.get_node_or_null("HeadMesh") as MeshInstance3D
	if head:
		LowPolyMeshes.swap_mesh(head, blob_mesh(0.25, 0.28, 18), skin)
		LowPolyMeshes.add_detail(head, "Nose", LowPolyMeshes.sculpted_sphere("brute_nose_sph", 0.042, 0.068, 0.058, 8, 12), skin, Vector3(0.0, -0.035, -0.25))
		LowPolyMeshes.add_detail(head, "Brow", LowPolyMeshes.sculpted_sphere("brute_brow_sph", 0.19, 0.038, 0.065, 8, 14), skin_dark, Vector3(0.0, 0.068, -0.205))
		LowPolyMeshes.add_detail(head, "Jaw", LowPolyMeshes.sculpted_sphere("brute_jaw_sph", 0.18, 0.11, 0.15, 8, 14), skin, Vector3(0.0, -0.17, -0.08))
		LowPolyMeshes.add_detail(head, "EarL", LowPolyMeshes.sculpted_sphere("brute_ear_sph", 0.03, 0.065, 0.042, 8, 12), skin, Vector3(-0.245, -0.015, 0.02))
		LowPolyMeshes.add_detail(head, "EarR", LowPolyMeshes.sculpted_sphere("brute_ear_sph", 0.03, 0.065, 0.042, 8, 12), skin, Vector3(0.245, -0.015, 0.02))
		LowPolyMeshes.add_detail(
			head, "Beard",
			LowPolyMeshes.lathe("hm_brute_beard", [Vector3(0.2, 0.1, 1.0), Vector3(0.16, -0.1, 0.9), Vector3(0.04, -0.3, 0.8)], 7, 1.0, 0.8, false, true),
			hair, Vector3(0.0, -0.26, -0.14)
		)
		LowPolyMeshes.add_detail(
			head, "Helm",
			LowPolyMeshes.lathe("hm_brute_helm", [
				Vector3(0.28, -0.02, 0.9), Vector3(0.27, 0.12, 1.0), Vector3(0.18, 0.23, 1.05), Vector3(0.0, 0.28, 1.08),
			], 9, 1.0, 1.0, true, false),
			armor, Vector3(0.0, 0.1, 0.0)
		)
		for hn in ["HornL", "HornR"]:
			var horn: MeshInstance3D = head.get_node_or_null(hn) as MeshInstance3D
			if horn:
				horn.set_surface_override_material(0, bone)
				horn.position = Vector3(-0.26 if hn == "HornL" else 0.26, 0.2, 0.0)

	var eyes: MeshInstance3D = v.get_node_or_null("EyeVisor") as MeshInstance3D
	if eyes:
		LowPolyMeshes.swap_mesh(eyes, block("brute_eyes", Vector3(0.32, 0.05, 0.05), 0.015), glow)
		eyes.position = Vector3(0.0, 2.0, -0.36)

	var core: MeshInstance3D = v.get_node_or_null("CoreMesh") as MeshInstance3D
	if core:
		LowPolyMeshes.swap_mesh(core, LowPolyMeshes.crystal("hm_brute_sigil", 0.1, 0.22, 5), glow)
		core.position = Vector3(0.0, 1.4, -0.41)
		core.rotation_degrees = Vector3.ZERO
		core.scale = Vector3(1.0, 1.0, 0.5)

	# Muscular arms, bracers and fists
	var arms: Node3D = v.get_node_or_null("ArmsPivot") as Node3D
	if arms:
		for prefix in ["Left", "Right"]:
			var arm: MeshInstance3D = arms.get_node_or_null("%sArmMesh" % prefix) as MeshInstance3D
			if arm:
				LowPolyMeshes.swap_mesh(arm, limb_mesh(0.17, 0.13, 0.86), skin)
				LowPolyMeshes.add_detail(arm, "Bracer", block("brute_bracer", Vector3(0.28, 0.28, 0.28), 0.04), leather, Vector3(0.0, -0.22, 0.0))
				LowPolyMeshes.add_detail(arm, "ArmBand", block("brute_armband", Vector3(0.32, 0.09, 0.32), 0.03), armor, Vector3(0.0, 0.22, 0.0))
			var fist: MeshInstance3D = arms.get_node_or_null("%sFistMesh" % prefix) as MeshInstance3D
			if fist:
				LowPolyMeshes.swap_mesh(fist, LowPolyMeshes.sculpted_sphere("brute_fist_sph", 0.16, 0.15, 0.17, 8, 14), skin)
			var knuckle: MeshInstance3D = arms.get_node_or_null("%sKnuckleMesh" % prefix) as MeshInstance3D
			if knuckle:
				LowPolyMeshes.swap_mesh(knuckle, block("brute_knuckle", Vector3(0.32, 0.07, 0.09), 0.02), armor)
				knuckle.position = Vector3(knuckle.position.x, -0.86, -0.37)


# --------------------------------------------------------------------------
# CULTIST: robed human with visible face, arms, legs and boots
# --------------------------------------------------------------------------
static func humanize_cultist(cultist: Node3D, variant_id: String) -> void:
	var v: Node3D = cultist.get_node_or_null("Visual") as Node3D
	if v == null:
		return

	var skin_col: Color = Color(0.80, 0.62, 0.50)
	if variant_id == "plague":
		skin_col = Color(0.62, 0.70, 0.54)
	elif variant_id == "storm":
		skin_col = Color(0.76, 0.72, 0.80)

	var cloth_col: Color = Color(0.30, 0.10, 0.12)
	var body: MeshInstance3D = v.get_node_or_null("BodyMesh") as MeshInstance3D
	if body:
		var bm: Material = body.get_surface_override_material(0)
		if bm is StandardMaterial3D:
			cloth_col = (bm as StandardMaterial3D).albedo_color

	var skin: StandardMaterial3D = _mat(skin_col, 0.0, 0.72)
	var skin_dark: StandardMaterial3D = _mat(skin_col.darkened(0.25), 0.0, 0.8)
	var sleeve: StandardMaterial3D = _mat(cloth_col.darkened(0.12), 0.0, 0.88)
	var trousers: StandardMaterial3D = _mat(cloth_col.darkened(0.45), 0.0, 0.9)
	var leather: StandardMaterial3D = _mat(Color(0.22, 0.14, 0.10), 0.05, 0.8)
	var gold: StandardMaterial3D = _mat(Color(0.88, 0.68, 0.26), 0.8, 0.3)
	var mouth_mat: StandardMaterial3D = _mat(Color(0.34, 0.10, 0.10), 0.0, 0.9)
	var glow_mat: StandardMaterial3D = null
	var orb: MeshInstance3D = v.get_node_or_null("StaffPivot/StaffOrbMesh") as MeshInstance3D
	if orb:
		var om: Material = orb.get_surface_override_material(0)
		if om is StandardMaterial3D:
			glow_mat = (om as StandardMaterial3D).duplicate()
	if glow_mat == null:
		glow_mat = _mat(Color(1.0, 0.3, 0.2), 0.1, 0.3, Color(1.0, 0.25, 0.15), 2.4)

	# Tailored knee-length robe instead of a floor-length cloak
	if body:
		LowPolyMeshes.swap_mesh(
			body,
			LowPolyMeshes.lathe("hm_cult_robe", [
				Vector3(0.40, -0.30, 0.78),
				Vector3(0.30, -0.05, 0.88),
				Vector3(0.24, 0.12, 0.96),
				Vector3(0.31, 0.38, 1.04),
				Vector3(0.15, 0.52, 1.06),
			], 9, 1.0, 0.92)
		)
		LowPolyMeshes.add_detail(
			body, "Belt",
			LowPolyMeshes.lathe("hm_cult_belt", [Vector3(0.262, 0.06, 1.0), Vector3(0.262, -0.06, 0.9)], 9, 1.0, 0.92),
			leather, Vector3(0.0, 0.1, 0.0)
		)
		LowPolyMeshes.add_detail(body, "Buckle", block("cult_buckle", Vector3(0.09, 0.09, 0.04), 0.015), gold, Vector3(0.0, 0.1, -0.245))

	var mantle: MeshInstance3D = v.get_node_or_null("MantleMesh") as MeshInstance3D
	if mantle:
		mantle.scale = Vector3(0.8, 1.0, 0.8)
	var sash: MeshInstance3D = v.get_node_or_null("SashMesh") as MeshInstance3D
	if sash:
		sash.position = Vector3(sash.position.x, sash.position.y, -0.285)

	# Head and face, tucked into a hood that now sits behind it
	LowPolyMeshes.add_detail(v, "Neck", limb_mesh(0.06, 0.07, 0.14), skin, Vector3(0.0, 1.34, -0.03))
	var head: MeshInstance3D = LowPolyMeshes.add_detail(v, "Head", blob_mesh(0.14, 0.17, 18), skin, Vector3(0.0, 1.5, -0.04))
	if head:
		LowPolyMeshes.add_detail(head, "Nose", LowPolyMeshes.sculpted_sphere("cult_nose_sph", 0.022, 0.038, 0.032, 8, 12), skin, Vector3(0.0, -0.02, -0.142), Vector3(14.0, 0.0, 0.0))
		LowPolyMeshes.add_detail(head, "BrowRidge", LowPolyMeshes.sculpted_sphere("cult_brow_sph", 0.115, 0.022, 0.036, 8, 14), skin_dark, Vector3(0.0, 0.056, -0.120))
		LowPolyMeshes.add_detail(head, "HeadJaw", LowPolyMeshes.sculpted_sphere("cult_jaw_sph", 0.098, 0.068, 0.095, 8, 14), skin, Vector3(0.0, -0.105, -0.052))
		LowPolyMeshes.add_detail(head, "Lip_U", LowPolyMeshes.sculpted_sphere("cult_lip_sph", 0.038, 0.009, 0.014, 6, 12), mouth_mat, Vector3(0.0, -0.084, -0.142))
		LowPolyMeshes.add_detail(head, "Cheek_L", LowPolyMeshes.sculpted_sphere("cult_cheek_sph", 0.048, 0.038, 0.038, 8, 12), skin, Vector3(-0.082, -0.032, -0.104))
		LowPolyMeshes.add_detail(head, "Cheek_R", LowPolyMeshes.sculpted_sphere("cult_cheek_sph", 0.048, 0.038, 0.038, 8, 12), skin, Vector3(0.082, -0.032, -0.104))
		LowPolyMeshes.add_detail(head, "Ear_L", LowPolyMeshes.sculpted_sphere("cult_ear_sph", 0.018, 0.038, 0.025, 8, 12), skin, Vector3(-0.138, -0.01, 0.0))
		LowPolyMeshes.add_detail(head, "Ear_R", LowPolyMeshes.sculpted_sphere("cult_ear_sph", 0.018, 0.038, 0.025, 8, 12), skin, Vector3(0.138, -0.01, 0.0))
	_hide(v, "FaceShadowMesh")
	for eye_name in ["EyeL", "EyeR"]:
		var eye: MeshInstance3D = v.get_node_or_null(eye_name) as MeshInstance3D
		if eye:
			eye.position = Vector3(-0.055 if eye_name == "EyeL" else 0.055, 1.525, -0.19)

	var hood: MeshInstance3D = v.get_node_or_null("HoodMesh") as MeshInstance3D
	if hood:
		hood.position = Vector3(0.0, 1.56, 0.12)
		hood.scale = Vector3(0.85, 0.95, 0.7)
		var beak: MeshInstance3D = hood.get_node_or_null("PlagueBeak") as MeshInstance3D
		if beak:
			beak.position = Vector3(0.0, -0.04, -0.46)
	var cowl: MeshInstance3D = v.get_node_or_null("CowlTipMesh") as MeshInstance3D
	if cowl:
		cowl.position = Vector3(0.0, 1.74, 0.26)

	# Legs with boots (picked up by the shared walk animation)
	for side in [-1.0, 1.0]:
		var pivot: Node3D = Node3D.new()
		pivot.name = "LegPivotL" if side < 0.0 else "LegPivotR"
		pivot.position = Vector3(side * 0.1, 0.45, 0.0)
		v.add_child(pivot)
		LowPolyMeshes.add_detail(pivot, "Leg", limb_mesh(0.08, 0.06, 0.4), trousers, Vector3(0.0, -0.2, 0.0))
		LowPolyMeshes.add_detail(pivot, "Boot", block("cult_boot", Vector3(0.14, 0.12, 0.26), 0.035), leather, Vector3(0.0, -0.4, -0.04))

	# Arms: sleeves, bare hands. Right hand grips the staff.
	var l_sh: Vector3 = Vector3(-0.34, 1.2, 0.0)
	var l_el: Vector3 = Vector3(-0.44, 0.98, 0.0)
	var l_hand: Vector3 = Vector3(-0.4, 0.82, -0.26)
	place_limb(v, "ArmUpperL", l_sh, l_el, 0.075, 0.065, sleeve)
	place_limb(v, "ArmLowerL", l_el, l_hand, 0.07, 0.085, sleeve)
	LowPolyMeshes.add_detail(v, "HandL", blob_mesh(0.055, 0.06), skin, l_hand + Vector3(0.0, -0.02, -0.02))
	if variant_id != "":
		LowPolyMeshes.add_detail(v, "RingL", block("cult_ring", Vector3(0.025, 0.025, 0.025), 0.006), glow_mat, l_hand + Vector3(0.0, 0.0, -0.06))

	var r_sh: Vector3 = Vector3(0.34, 1.2, 0.0)
	var r_el: Vector3 = Vector3(0.52, 1.02, -0.18)
	var r_hand: Vector3 = Vector3(0.46, 0.98, -0.47)
	place_limb(v, "ArmUpperR", r_sh, r_el, 0.075, 0.065, sleeve)
	place_limb(v, "ArmLowerR", r_el, r_hand, 0.07, 0.085, sleeve)
	var staff_pivot: Node3D = v.get_node_or_null("StaffPivot") as Node3D
	if staff_pivot:
		LowPolyMeshes.add_detail(staff_pivot, "HandR", blob_mesh(0.06, 0.065), skin, Vector3(0.0, 0.08, -0.25))
		LowPolyMeshes.add_detail(staff_pivot, "Fingers", block("cult_fingers", Vector3(0.1, 0.05, 0.1), 0.02), skin_dark, Vector3(0.0, 0.08, -0.25))

	# Ritual pendant on the chest
	LowPolyMeshes.add_detail(v, "Pendant", LowPolyMeshes.crystal("hm_cult_pendant", 0.045, 0.1, 4), glow_mat, Vector3(0.0, 1.1, -0.31))
