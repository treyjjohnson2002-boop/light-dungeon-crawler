class_name HeroLookBuilder
extends RefCounted
## Builds and live-updates the hero's expressive face, eyes, hair, and class headgear
## (Knight Helm, Wizard Hat, Ranger Hood, Royal Crown, or Open Face) across the
## in-game Player, Main Menu Campfire Hero, and Victory Hero.


static func build_head_rig(parent: Node3D, node_name: String = "HeroHeadRig") -> Dictionary:
	var rig: Node3D = Node3D.new()
	rig.name = node_name
	parent.add_child(rig)

	# Shared live-updatable materials (calibrated for PC Forward+ SSS skin & wet corneal eyes)
	var skin_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.92, 0.75, 0.63, 1.0), 0.0, 0.52)
	var lip_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.74, 0.48, 0.43, 1.0), 0.0, 0.40)
	var hair_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.32, 0.19, 0.11, 1.0), 0.02, 0.58)
	var sclera_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.93, 0.91, 0.89, 1.0), 0.0, 0.10)
	var iris_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.58, 0.78, 1.0), 0.04, 0.08, Color(0.18, 0.46, 0.66, 1.0), 0.22)
	var pupil_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.02, 0.02, 0.03, 1.0), 0.0, 0.05)
	var glint_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 1.0, 1.0, 1.0), 0.0, 0.02, Color(1.0, 1.0, 1.0, 1.0), 0.85)
	var helm_steel_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.58, 0.65, 0.76, 1.0), 0.82, 0.26)
	var helm_dark_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.06, 0.07, 0.09, 1.0), 0.22, 0.55)
	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.94, 0.78, 0.28, 1.0), 0.86, 0.24)
	var accent_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.62, 0.14, 0.18, 1.0), 0.04, 0.72)
	var hat_fabric_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.22, 0.30, 0.64, 1.0), 0.04, 0.78)
	var gem_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.45, 0.88, 1.0, 1.0), 0.12, 0.12, Color(0.45, 0.88, 1.0, 1.0), 1.65)

	# 1. Neck bridge (prevents any gap between torso collar and head!)
	LowPolyMeshes.add_detail(
		rig, "HeroNeck",
		LowPolyMeshes.lathe("hero_neck_bridge", [
			Vector3(0.145, -0.14, 0.88),
			Vector3(0.125, 0.0, 0.98),
			Vector3(0.130, 0.12, 1.02),
		], 10),
		skin_mat, Vector3(0.0, -0.22, 0.0)
	)

	# 2. Sculpted realistic anatomical head: cranium, brow ridge, cheekbones, jaw, chin, nose, lips & ears
	var face_root: Node3D = Node3D.new()
	face_root.name = "FaceRoot"
	rig.add_child(face_root)

	LowPolyMeshes.add_detail(
		face_root, "HeadCranium",
		LowPolyMeshes.sculpted_sphere("hero_face_cranium", 0.226, 0.256, 0.240, 14, 24),
		skin_mat, Vector3(0.0, 0.026, 0.008)
	)
	LowPolyMeshes.add_detail(
		face_root, "HeadJaw",
		LowPolyMeshes.sculpted_sphere("hero_face_jaw", 0.158, 0.132, 0.172, 12, 20),
		skin_mat, Vector3(0.0, -0.106, -0.052)
	)
	LowPolyMeshes.add_detail(
		face_root, "Chin",
		LowPolyMeshes.sculpted_sphere("hero_face_chin", 0.058, 0.044, 0.054, 10, 16),
		skin_mat, Vector3(0.0, -0.172, -0.168)
	)
	LowPolyMeshes.add_detail(
		face_root, "BrowRidge",
		LowPolyMeshes.sculpted_sphere("hero_face_browridge", 0.164, 0.028, 0.044, 10, 18),
		skin_mat, Vector3(0.0, 0.072, -0.202), Vector3(8.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		face_root, "Nose",
		LowPolyMeshes.sculpted_sphere("hero_nose_bridge", 0.021, 0.044, 0.032, 10, 14),
		skin_mat, Vector3(0.0, -0.012, -0.232), Vector3(18.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		face_root, "NoseTip",
		LowPolyMeshes.sculpted_sphere("hero_nose_tip", 0.022, 0.018, 0.022, 10, 14),
		skin_mat, Vector3(0.0, -0.042, -0.246)
	)
	LowPolyMeshes.add_detail(
		face_root, "Lip_U",
		LowPolyMeshes.sculpted_sphere("hero_lip_u", 0.052, 0.011, 0.016, 8, 14),
		lip_mat, Vector3(0.0, -0.098, -0.214), Vector3(-6.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		face_root, "Lip_L",
		LowPolyMeshes.sculpted_sphere("hero_lip_l", 0.046, 0.012, 0.017, 8, 14),
		lip_mat, Vector3(0.0, -0.114, -0.212), Vector3(8.0, 0.0, 0.0)
	)
	for side_s in [-1.0, 1.0]:
		var tag: String = "L" if side_s < 0.0 else "R"
		LowPolyMeshes.add_detail(
			face_root, "Cheek_%s" % tag,
			LowPolyMeshes.sculpted_sphere("hero_cheek_smooth", 0.072, 0.058, 0.056, 10, 16),
			skin_mat, Vector3(side_s * 0.118, -0.036, -0.168)
		)
		LowPolyMeshes.add_detail(
			face_root, "Ear_%s" % tag,
			LowPolyMeshes.sculpted_sphere("hero_ear_smooth", 0.024, 0.052, 0.034, 10, 14),
			skin_mat, Vector3(side_s * 0.222, 0.005, 0.014), Vector3(0.0, side_s * 16.0, 0.0)
		)

	# 3. Realistic Anatomical 3D Eyes (wrapped by sculpted eyelids + wet corneal sclera/iris/pupil)
	var eyes_root: Node3D = Node3D.new()
	eyes_root.name = "EyesRoot"
	rig.add_child(eyes_root)

	for side_s in [-1.0, 1.0]:
		var tag: String = "L" if side_s < 0.0 else "R"
		var ex: float = side_s * 0.082
		var eye_socket: Node3D = Node3D.new()
		eye_socket.name = "Eye_%s" % tag
		eye_socket.position = Vector3(ex, 0.028, -0.210)
		eye_socket.rotation_degrees = Vector3(0.0, -side_s * 14.0, 0.0)
		eyes_root.add_child(eye_socket)

		LowPolyMeshes.add_detail(
			eye_socket, "Sclera",
			LowPolyMeshes.sculpted_sphere("hero_eye_sclera_sph", 0.036, 0.028, 0.026, 12, 18),
			sclera_mat, Vector3.ZERO
		)
		LowPolyMeshes.add_detail(
			eye_socket, "Iris",
			LowPolyMeshes.sculpted_sphere("hero_eye_iris_sph", 0.021, 0.021, 0.016, 12, 18),
			iris_mat, Vector3(0.0, -0.001, -0.015)
		)
		LowPolyMeshes.add_detail(
			eye_socket, "Pupil",
			LowPolyMeshes.sculpted_sphere("hero_eye_pupil_sph", 0.011, 0.011, 0.010, 10, 16),
			pupil_mat, Vector3(0.0, -0.001, -0.023)
		)
		LowPolyMeshes.add_detail(
			eye_socket, "Glint",
			LowPolyMeshes.sculpted_sphere("hero_eye_glint_sph", 0.0045, 0.0045, 0.0045, 8, 12),
			glint_mat, Vector3(side_s * 0.007, 0.007, -0.028)
		)
		LowPolyMeshes.add_detail(
			eye_socket, "Eyelid_U",
			LowPolyMeshes.sculpted_sphere("hero_eyelid_u", 0.042, 0.014, 0.024, 10, 16),
			skin_mat, Vector3(0.0, 0.022, -0.006), Vector3(12.0, 0.0, -side_s * 5.0)
		)
		LowPolyMeshes.add_detail(
			eye_socket, "Eyelid_L",
			LowPolyMeshes.sculpted_sphere("hero_eyelid_l", 0.039, 0.010, 0.022, 10, 16),
			skin_mat, Vector3(0.0, -0.022, -0.005), Vector3(-8.0, 0.0, side_s * 4.0)
		)
		LowPolyMeshes.add_detail(
			eye_socket, "Brow",
			LowPolyMeshes.sculpted_sphere("hero_eye_brow_sph", 0.050, 0.011, 0.015, 10, 16),
			hair_mat, Vector3(0.0, 0.042, -0.009), Vector3(0.0, 0.0, -side_s * 9.0)
		)

	# 4. Hair Styles (toggled cleanly by appearance selection)
	var hair_nodes: Dictionary = {}

	# 4a. Spiky heroic hair
	var hair_spiky: Node3D = Node3D.new()
	hair_spiky.name = "Hair_spiky"
	rig.add_child(hair_spiky)
	LowPolyMeshes.add_detail(
		hair_spiky, "Cap",
		LowPolyMeshes.lathe("hero_hair_cap", [
			Vector3(0.252, -0.02, 0.96),
			Vector3(0.256, 0.12, 1.04),
			Vector3(0.18, 0.24, 1.08),
			Vector3(0.0, 0.285, 1.10),
		], 10, 0.97, 1.04),
		hair_mat, Vector3(0.0, 0.02, 0.015)
	)
	var spike_specs: Array = [
		{"p": Vector3(0.0, 0.25, -0.08), "r": Vector3(-28.0, 0.0, 0.0), "s": Vector3(1.0, 1.15, 1.0)},
		{"p": Vector3(-0.13, 0.22, -0.06), "r": Vector3(-22.0, 18.0, 24.0), "s": Vector3(0.85, 1.0, 0.85)},
		{"p": Vector3(0.13, 0.22, -0.06), "r": Vector3(-22.0, -18.0, -24.0), "s": Vector3(0.85, 1.0, 0.85)},
		{"p": Vector3(0.0, 0.22, 0.12), "r": Vector3(32.0, 0.0, 0.0), "s": Vector3(1.1, 1.1, 1.0)},
		{"p": Vector3(-0.16, 0.14, 0.10), "r": Vector3(24.0, -18.0, 32.0), "s": Vector3(0.9, 0.95, 0.9)},
		{"p": Vector3(0.16, 0.14, 0.10), "r": Vector3(24.0, 18.0, -32.0), "s": Vector3(0.9, 0.95, 0.9)},
		{"p": Vector3(-0.07, 0.15, -0.21), "r": Vector3(-68.0, 12.0, 14.0), "s": Vector3(0.65, 0.72, 0.65)},
		{"p": Vector3(0.08, 0.14, -0.21), "r": Vector3(-72.0, -14.0, -18.0), "s": Vector3(0.60, 0.68, 0.60)},
	]
	for i in range(spike_specs.size()):
		var sp: Dictionary = spike_specs[i]
		LowPolyMeshes.add_detail(
			hair_spiky, "Spike_%d" % i,
			LowPolyMeshes.crystal("hero_hair_spike", 0.072, 0.20, 5),
			hair_mat, sp["p"], sp["r"], sp["s"]
		)
	hair_nodes["spiky"] = hair_spiky

	# 4b. Flowing long hair
	var hair_long: Node3D = Node3D.new()
	hair_long.name = "Hair_long"
	rig.add_child(hair_long)
	LowPolyMeshes.add_detail(
		hair_long, "Crown",
		LowPolyMeshes.lathe("hero_hair_long_cap", [
			Vector3(0.256, -0.02, 0.96),
			Vector3(0.262, 0.13, 1.04),
			Vector3(0.18, 0.25, 1.08),
			Vector3(0.0, 0.29, 1.10),
		], 10, 0.98, 1.05),
		hair_mat, Vector3(0.0, 0.02, 0.015)
	)
	LowPolyMeshes.add_detail(
		hair_long, "BackLocks",
		LowPolyMeshes.beveled_block("hero_hair_back", Vector3(0.42, 0.44, 0.14), 0.035, Vector2(0.88, 0.9), Vector2(1.08, 1.0)),
		hair_mat, Vector3(0.0, -0.14, 0.18), Vector3(12.0, 0.0, 0.0)
	)
	for side_s in [-1.0, 1.0]:
		LowPolyMeshes.add_detail(
			hair_long, "SideLock_%s" % ("L" if side_s < 0.0 else "R"),
			LowPolyMeshes.beveled_block("hero_hair_side", Vector3(0.09, 0.34, 0.12), 0.022, Vector2(0.85, 0.9), Vector2(0.70, 0.85)),
			hair_mat, Vector3(side_s * 0.22, -0.08, -0.06), Vector3(0.0, 0.0, side_s * 6.0)
		)
	hair_nodes["long"] = hair_long

	# 4c. Battle ponytail
	var hair_pony: Node3D = Node3D.new()
	hair_pony.name = "Hair_ponytail"
	rig.add_child(hair_pony)
	LowPolyMeshes.add_detail(
		hair_pony, "Crown",
		LowPolyMeshes.lathe("hero_hair_pony_cap", [
			Vector3(0.252, -0.01, 0.96),
			Vector3(0.258, 0.12, 1.04),
			Vector3(0.18, 0.24, 1.08),
			Vector3(0.0, 0.285, 1.10),
		], 10, 0.97, 1.04),
		hair_mat, Vector3(0.0, 0.02, 0.015)
	)
	LowPolyMeshes.add_detail(
		hair_pony, "Tie",
		LowPolyMeshes.lathe("hero_hair_tie", [Vector3(0.068, -0.025, 0.95), Vector3(0.068, 0.025, 1.05)], 8),
		gold_mat, Vector3(0.0, 0.06, 0.26), Vector3(68.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		hair_pony, "Tail",
		LowPolyMeshes.lathe("hero_hair_tail", [
			Vector3(0.055, 0.18, 1.0),
			Vector3(0.095, 0.04, 1.04),
			Vector3(0.072, -0.16, 0.96),
			Vector3(0.02, -0.32, 0.88),
		], 7),
		hair_mat, Vector3(0.0, -0.08, 0.34), Vector3(24.0, 0.0, 0.0)
	)
	hair_nodes["ponytail"] = hair_pony

	# 4d. Short crop
	var hair_short: Node3D = Node3D.new()
	hair_short.name = "Hair_short"
	rig.add_child(hair_short)
	LowPolyMeshes.add_detail(
		hair_short, "Crop",
		LowPolyMeshes.lathe("hero_hair_crop", [
			Vector3(0.252, -0.02, 0.96),
			Vector3(0.260, 0.12, 1.04),
			Vector3(0.19, 0.24, 1.08),
			Vector3(0.0, 0.285, 1.10),
		], 10, 0.98, 1.04),
		hair_mat, Vector3(0.0, 0.025, 0.01)
	)
	LowPolyMeshes.add_detail(
		hair_short, "Fringe",
		LowPolyMeshes.beveled_block("hero_hair_fringe", Vector3(0.32, 0.07, 0.10), 0.02),
		hair_mat, Vector3(0.0, 0.145, -0.20), Vector3(-14.0, 0.0, 0.0)
	)
	hair_nodes["short"] = hair_short

	# 5. Headgear Styles
	var headgear_nodes: Dictionary = {}

	# 5a. Knight Helm (sculpted greathelm with open eye slit so both eyes shine through!)
	var hg_helm: Node3D = Node3D.new()
	hg_helm.name = "Headgear_knight_helm"
	rig.add_child(hg_helm)
	LowPolyMeshes.add_detail(
		hg_helm, "HelmDome",
		LowPolyMeshes.lathe("hero_hg_helm", [
			Vector3(0.20, -0.23, 0.80),
			Vector3(0.26, -0.13, 0.92),
			Vector3(0.288, 0.05, 1.00),
			Vector3(0.27, 0.20, 1.06),
			Vector3(0.16, 0.29, 1.10),
			Vector3(0.0, 0.32, 1.12),
		], 8, 0.96, 1.06, false, true, 0.0, PI / 8.0),
		helm_steel_mat, Vector3.ZERO
	)
	LowPolyMeshes.add_detail(
		hg_helm, "HelmBrow",
		LowPolyMeshes.beveled_block("hero_hg_brow", Vector3(0.43, 0.075, 0.16), 0.022, Vector2(0.9, 0.9), Vector2(1.06, 1.05)),
		gold_mat, Vector3(0.0, 0.105, -0.225), Vector3(10.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		hg_helm, "HelmVisorBacking",
		LowPolyMeshes.beveled_block("hero_hg_visor_bg", Vector3(0.36, 0.11, 0.08), 0.015),
		helm_dark_mat, Vector3(0.0, 0.025, -0.205)
	)
	LowPolyMeshes.add_detail(
		hg_helm, "HelmNoseGuard",
		LowPolyMeshes.beveled_block("hero_hg_nasal", Vector3(0.042, 0.14, 0.065), 0.010),
		gold_mat, Vector3(0.0, 0.005, -0.265)
	)
	LowPolyMeshes.add_detail(
		hg_helm, "HelmChinGuard",
		LowPolyMeshes.beveled_block("hero_hg_chin", Vector3(0.32, 0.14, 0.15), 0.028, Vector2(1.04, 1.0), Vector2(0.70, 0.82)),
		helm_steel_mat, Vector3(0.0, -0.125, -0.21), Vector3(-12.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		hg_helm, "HelmCrest",
		LowPolyMeshes.beveled_block("hero_hg_crest", Vector3(0.10, 0.24, 0.48), 0.03, Vector2(0.65, 1.08), Vector2(1.15, 0.82)),
		accent_mat, Vector3(0.0, 0.29, 0.05), Vector3(-10.0, 0.0, 0.0)
	)
	headgear_nodes["knight_helm"] = hg_helm

	# 5b. Arcane Wizard Hat (wide brim + gold rune band + bent pointed tip)
	var hg_wiz: Node3D = Node3D.new()
	hg_wiz.name = "Headgear_wizard_hat"
	rig.add_child(hg_wiz)
	LowPolyMeshes.add_detail(
		hg_wiz, "HatBrim",
		LowPolyMeshes.lathe("hero_wiz_brim", [
			Vector3(0.50, -0.02, 0.88),
			Vector3(0.46, 0.025, 1.02),
			Vector3(0.24, 0.06, 1.06),
		], 12, 1.04, 1.02),
		hat_fabric_mat, Vector3(0.0, 0.16, 0.02), Vector3(8.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		hg_wiz, "HatBand",
		LowPolyMeshes.lathe("hero_wiz_band", [
			Vector3(0.255, 0.0, 0.96),
			Vector3(0.235, 0.08, 1.05),
		], 10),
		gold_mat, Vector3(0.0, 0.19, 0.02), Vector3(8.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		hg_wiz, "HatBuckleGem",
		LowPolyMeshes.crystal("hero_wiz_gem", 0.048, 0.09, 4),
		gem_mat, Vector3(0.0, 0.24, -0.22), Vector3(0.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		hg_wiz, "HatConeBase",
		LowPolyMeshes.lathe("hero_wiz_cone1", [
			Vector3(0.24, 0.0, 0.90),
			Vector3(0.15, 0.34, 1.02),
			Vector3(0.07, 0.52, 1.08),
		], 10),
		hat_fabric_mat, Vector3(0.0, 0.24, 0.04), Vector3(16.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		hg_wiz, "HatConeTip",
		LowPolyMeshes.lathe("hero_wiz_cone2", [
			Vector3(0.075, 0.0, 0.94),
			Vector3(0.032, 0.18, 1.04),
			Vector3(0.0, 0.28, 1.10),
		], 8),
		hat_fabric_mat, Vector3(0.0, 0.72, 0.18), Vector3(44.0, 0.0, -10.0)
	)
	headgear_nodes["wizard_hat"] = hg_wiz

	# 5c. Ranger / Rogue Hood (deep cowl framing face & eyes)
	var hg_hood: Node3D = Node3D.new()
	hg_hood.name = "Headgear_ranger_hood"
	rig.add_child(hg_hood)
	LowPolyMeshes.add_detail(
		hg_hood, "HoodCrown",
		LowPolyMeshes.lathe("hero_hood_crown", [
			Vector3(0.265, -0.14, 0.86),
			Vector3(0.295, 0.04, 0.98),
			Vector3(0.275, 0.20, 1.05),
			Vector3(0.16, 0.30, 1.10),
			Vector3(0.0, 0.34, 1.12),
		], 10, 1.0, 1.12),
		hat_fabric_mat, Vector3(0.0, 0.01, 0.05)
	)
	LowPolyMeshes.add_detail(
		hg_hood, "HoodPeak",
		LowPolyMeshes.beveled_block("hero_hood_peak", Vector3(0.46, 0.09, 0.22), 0.028, Vector2(0.84, 0.9), Vector2(1.06, 1.0)),
		hat_fabric_mat, Vector3(0.0, 0.21, -0.18), Vector3(16.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		hg_hood, "HoodTail",
		LowPolyMeshes.crystal("hero_hood_tail", 0.16, 0.34, 6),
		hat_fabric_mat, Vector3(0.0, 0.10, 0.30), Vector3(68.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		hg_hood, "HoodTrim",
		LowPolyMeshes.beveled_block("hero_hood_trim", Vector3(0.44, 0.04, 0.06), 0.010),
		gold_mat, Vector3(0.0, 0.185, -0.275), Vector3(16.0, 0.0, 0.0)
	)
	headgear_nodes["ranger_hood"] = hg_hood

	# 5d. Royal Paladin Crown / Circlet (sits cleanly over hair & open face)
	var hg_crown: Node3D = Node3D.new()
	hg_crown.name = "Headgear_crown"
	rig.add_child(hg_crown)
	LowPolyMeshes.add_detail(
		hg_crown, "CrownBand",
		LowPolyMeshes.lathe("hero_crown_band", [
			Vector3(0.268, 0.0, 0.96),
			Vector3(0.278, 0.09, 1.06),
		], 10, 0.98, 1.04),
		gold_mat, Vector3(0.0, 0.14, 0.0)
	)
	for ci in range(5):
		var ang: float = deg_to_rad(-72.0 + float(ci) * 36.0)
		var is_center: bool = (ci == 2)
		var h_sp: float = 0.17 if is_center else 0.115
		LowPolyMeshes.add_detail(
			hg_crown, "CrownPoint_%d" % ci,
			LowPolyMeshes.crystal("hero_crown_pt_%d" % ci, 0.036 if is_center else 0.028, h_sp, 4),
			gold_mat, Vector3(sin(ang) * 0.255, 0.23 + (0.02 if is_center else 0.0), -cos(ang) * 0.265)
		)
	LowPolyMeshes.add_detail(
		hg_crown, "CrownGem",
		LowPolyMeshes.crystal("hero_crown_gem", 0.044, 0.085, 4),
		gem_mat, Vector3(0.0, 0.195, -0.285)
	)
	headgear_nodes["crown"] = hg_crown

	return {
		"root": rig,
		"face_root": face_root,
		"eyes_root": eyes_root,
		"hair_nodes": hair_nodes,
		"headgear_nodes": headgear_nodes,
		"skin_mat": skin_mat,
		"lip_mat": lip_mat,
		"hair_mat": hair_mat,
		"iris_mat": iris_mat,
		"accent_mat": accent_mat,
		"hat_fabric_mat": hat_fabric_mat,
		"gem_mat": gem_mat,
		"helm_steel_mat": helm_steel_mat,
	}


static func apply_look(rig_info: Dictionary, cape_cfg: Dictionary, aura_cfg: Dictionary, appearance: Dictionary) -> void:
	if rig_info.is_empty():
		return
	var headgear: String = str(appearance.get("headgear", "knight_helm"))
	var hair_style: String = str(appearance.get("hair_style", "spiky"))
	var skin_col: Color = appearance.get("skin_color", Color(0.95, 0.79, 0.67, 1.0))
	var hair_col: Color = appearance.get("hair_color", Color(0.36, 0.21, 0.12, 1.0))
	var eye_col: Color = appearance.get("eye_color", Color(0.30, 0.76, 1.0, 1.0))
	var cls_def: Dictionary = appearance.get("class_def", {})
	var cls_accent: Color = cls_def.get("accent", Color(0.92, 0.42, 0.28, 1.0))
	var crest_col: Color = cape_cfg.get("crest_color", cls_accent)
	var tunic_col: Color = cape_cfg.get("tunic_color", Color(0.20, 0.40, 0.72, 1.0))
	var cape_col: Color = cape_cfg.get("cape_color", Color(0.62, 0.14, 0.18, 1.0))

	var skin_mat: StandardMaterial3D = rig_info.get("skin_mat", null) as StandardMaterial3D
	if skin_mat:
		skin_mat.albedo_color = skin_col

	var lip_mat: StandardMaterial3D = rig_info.get("lip_mat", null) as StandardMaterial3D
	if lip_mat:
		lip_mat.albedo_color = skin_col.lerp(Color(0.62, 0.30, 0.28, 1.0), 0.40)

	var hair_mat: StandardMaterial3D = rig_info.get("hair_mat", null) as StandardMaterial3D
	if hair_mat:
		hair_mat.albedo_color = hair_col

	var iris_mat: StandardMaterial3D = rig_info.get("iris_mat", null) as StandardMaterial3D
	if iris_mat:
		var use_eye_col: Color = eye_col
		if str(aura_cfg.get("id", "none")) != "none":
			use_eye_col = eye_col.lerp(aura_cfg.get("visor_color", eye_col), 0.35)
		iris_mat.albedo_color = use_eye_col
		iris_mat.emission_enabled = true
		iris_mat.emission = use_eye_col
		iris_mat.emission_energy_multiplier = 0.42 if headgear == "knight_helm" else 0.14

	var accent_mat: StandardMaterial3D = rig_info.get("accent_mat", null) as StandardMaterial3D
	if accent_mat:
		accent_mat.albedo_color = crest_col
		var glowing_crest: bool = str(cape_cfg.get("id", "crimson_royal")) != "crimson_royal"
		accent_mat.emission_enabled = glowing_crest
		accent_mat.emission = crest_col
		accent_mat.emission_energy_multiplier = 0.9 if glowing_crest else 0.0

	var hat_fabric_mat: StandardMaterial3D = rig_info.get("hat_fabric_mat", null) as StandardMaterial3D
	if hat_fabric_mat:
		# Blend cape/tunic color with class accent so Wizard Hat & Ranger Hood match both class and cloak!
		var fabric_col: Color = tunic_col.lerp(cls_accent, 0.35) if headgear == "wizard_hat" else cape_col.lerp(cls_accent, 0.25)
		hat_fabric_mat.albedo_color = fabric_col

	var gem_mat: StandardMaterial3D = rig_info.get("gem_mat", null) as StandardMaterial3D
	if gem_mat:
		var g_col: Color = cls_accent.lerp(aura_cfg.get("visor_color", cls_accent), 0.35)
		gem_mat.albedo_color = g_col
		gem_mat.emission_enabled = true
		gem_mat.emission = g_col
		gem_mat.emission_energy_multiplier = 2.0

	# Toggle Face vs Knight Helm
	var face_root: Node3D = rig_info.get("face_root", null) as Node3D
	if face_root:
		face_root.visible = (headgear != "knight_helm")

	# Position Eyes slightly forward when inside Knight Helm visor so they shine cleanly through the slit
	var eyes_root: Node3D = rig_info.get("eyes_root", null) as Node3D
	if eyes_root:
		eyes_root.position = Vector3(0.0, 0.0, -0.022) if headgear == "knight_helm" else Vector3.ZERO

	# Show Hair on open face, crown, wizard hat, and lightly under ranger hood (hidden under full knight helm)
	var show_hair: bool = (headgear != "knight_helm") and (hair_style != "none")
	var hair_nodes: Dictionary = rig_info.get("hair_nodes", {})
	for hs_id in hair_nodes.keys():
		var h_node: Node3D = hair_nodes[hs_id] as Node3D
		if h_node:
			h_node.visible = show_hair and (str(hs_id) == hair_style)

	# Toggle active Headgear
	var hg_nodes: Dictionary = rig_info.get("headgear_nodes", {})
	for hg_id in hg_nodes.keys():
		var hg_node: Node3D = hg_nodes[hg_id] as Node3D
		if hg_node:
			hg_node.visible = (str(hg_id) == headgear)
