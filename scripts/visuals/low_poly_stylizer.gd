class_name LowPolyStylizer
extends RefCounted
## Upgrades hero, enemies, boss, projectiles, and hazards into cohesive
## Runehaven-style faceted low-poly models while preserving all animation
## pivots, node names, and first-person visibility hooks.


static func upgrade_player(player: Node3D) -> Dictionary:
	var visual: Node3D = player.get_node_or_null("Visual") as Node3D
	if visual == null:
		return {}

	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.95, 0.78, 0.30, 1.0), 0.78, 0.26)
	var steel_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.58, 0.65, 0.76, 1.0), 0.72, 0.30)
	var dark_leather_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.20, 0.15, 0.13, 1.0), 0.08, 0.78)

	# 1. Sculpted heroic torso tunic with collar & shoulder flare
	var body_mesh: MeshInstance3D = visual.get_node_or_null("BodyMesh") as MeshInstance3D
	if body_mesh:
		LowPolyMeshes.swap_mesh(
			body_mesh,
			LowPolyMeshes.lathe(
				"hero_torso",
				[
					Vector3(0.27, -0.37, 0.80),
					Vector3(0.23, -0.18, 0.88),
					Vector3(0.32, 0.12, 0.98),
					Vector3(0.36, 0.31, 1.06),
					Vector3(0.22, 0.38, 1.08),
				],
				8, 1.08, 0.82, true, true, 0.0, PI / 8.0
			)
		)
		# Tunic collar & shoulder straps (children of BodyMesh so FP mode hides them automatically)
		LowPolyMeshes.add_detail(
			body_mesh, "CollarRing",
			LowPolyMeshes.lathe("hero_collar", [
				Vector3(0.22, -0.04, 0.90),
				Vector3(0.24, 0.05, 1.06),
				Vector3(0.17, 0.08, 1.04),
			], 8, 1.02, 0.96),
			gold_mat, Vector3(0.0, 0.36, 0.0)
		)
		LowPolyMeshes.add_detail(
			body_mesh, "TunicShoulderL",
			LowPolyMeshes.pauldron("hero_base_sh", 0.24, 0.16, 0.28, 0.04),
			steel_mat, Vector3(-0.36, 0.26, 0.0), Vector3(0.0, 0.0, 14.0)
		)
		LowPolyMeshes.add_detail(
			body_mesh, "TunicShoulderR",
			LowPolyMeshes.pauldron("hero_base_sh", 0.24, 0.16, 0.28, 0.04),
			steel_mat, Vector3(0.36, 0.26, 0.0), Vector3(0.0, 180.0, -14.0)
		)
		# Sculpted pelvis block bridging the bottom of the torso cleanly into both hip joints
		LowPolyMeshes.add_detail(
			body_mesh, "PelvisBridge",
			LowPolyMeshes.beveled_block("hero_pelvis", Vector3(0.50, 0.20, 0.36), 0.055, Vector2(1.02, 1.0), Vector2(0.84, 0.88)),
			dark_leather_mat, Vector3(0.0, -0.34, 0.0)
		)
		# Medieval forged cloak clasps, cross-chest leather baldric strap & hip armor tassets
		LowPolyMeshes.add_detail(
			body_mesh, "CloakClaspL",
			LowPolyMeshes.sculpted_sphere("hero_clasp_medallion", 0.052, 0.052, 0.026, 8, 14),
			gold_mat, Vector3(-0.22, 0.30, -0.21)
		)
		LowPolyMeshes.add_detail(
			body_mesh, "CloakClaspR",
			LowPolyMeshes.sculpted_sphere("hero_clasp_medallion", 0.052, 0.052, 0.026, 8, 14),
			gold_mat, Vector3(0.22, 0.30, -0.21)
		)
		LowPolyMeshes.add_detail(
			body_mesh, "BaldricStrap",
			LowPolyMeshes.beveled_block("hero_baldric", Vector3(0.078, 0.72, 0.042), 0.012),
			dark_leather_mat, Vector3(0.0, 0.02, -0.27), Vector3(0.0, 0.0, 34.0)
		)
		for side_t in [-1.0, 1.0]:
			LowPolyMeshes.add_detail(
				body_mesh, "HipTasset_%s" % ("L" if side_t < 0.0 else "R"),
				LowPolyMeshes.beveled_block("hero_tasset", Vector3(0.18, 0.26, 0.22), 0.026, Vector2(0.95, 0.95), Vector2(0.78, 0.84)),
				steel_mat, Vector3(side_t * 0.29, -0.36, -0.04), Vector3(0.0, 0.0, side_t * -12.0)
			)

	# 2. Faceted belt + hanging medieval tabard skirt flap
	var belt_mesh: MeshInstance3D = visual.get_node_or_null("BeltMesh") as MeshInstance3D
	if belt_mesh:
		LowPolyMeshes.swap_mesh(
			belt_mesh,
			LowPolyMeshes.lathe("hero_belt", [
				Vector3(0.28, -0.07, 0.84),
				Vector3(0.30, 0.0, 1.0),
				Vector3(0.28, 0.07, 1.04),
			], 8, 1.08, 0.85, true, true, 0.0, PI / 8.0)
		)
		LowPolyMeshes.add_detail(
			belt_mesh, "FrontTabard",
			LowPolyMeshes.beveled_block("hero_tabard", Vector3(0.26, 0.32, 0.06), 0.02, Vector2(1.0, 1.0), Vector2(0.72, 0.8)),
			LowPolyMeshes.make_mat(Color(0.58, 0.15, 0.19, 1.0), 0.05, 0.78),
			Vector3(0.0, -0.18, -0.24), Vector3(-6.0, 0.0, 0.0)
		)

	var buckle_mesh: MeshInstance3D = visual.get_node_or_null("BuckleMesh") as MeshInstance3D
	if buckle_mesh:
		LowPolyMeshes.swap_mesh(
			buckle_mesh,
			LowPolyMeshes.beveled_block("hero_buckle", Vector3(0.18, 0.15, 0.09), 0.03, Vector2(0.95, 1.0), Vector2(0.85, 1.0))
		)

	# 3. Sculpted billowing hem-notched royal cape
	var cape_mesh: MeshInstance3D = visual.get_node_or_null("CapePivot/CapeMesh") as MeshInstance3D
	if cape_mesh:
		LowPolyMeshes.swap_mesh(
			cape_mesh,
			LowPolyMeshes.cape("hero_cape", 0.52, 0.76, 0.94, 0.055, 0.09, 0.10)
		)

	# 4. Expressive Hero Head Rig (Neck bridge + Face + Eyes + Hair + Class Headgear)
	var hero_head_rig: Dictionary = {}
	var head_mesh: MeshInstance3D = visual.get_node_or_null("HeadMesh") as MeshInstance3D
	if head_mesh:
		# Keep HeadMesh as the head pivot node (so FP visibility hides it automatically),
		# clear its legacy sphere mesh, and mount HeroLookBuilder directly underneath.
		head_mesh.mesh = null
		hero_head_rig = HeroLookBuilder.build_head_rig(head_mesh, "HeroHeadRig")

	var helm_crest: MeshInstance3D = visual.get_node_or_null("HelmCrestMesh") as MeshInstance3D
	if helm_crest:
		helm_crest.visible = false
	var visor_bg: MeshInstance3D = visual.get_node_or_null("VisorPlateMesh") as MeshInstance3D
	if visor_bg:
		visor_bg.visible = false
	var visor_mesh: MeshInstance3D = visual.get_node_or_null("VisorMesh") as MeshInstance3D
	if visor_mesh:
		visor_mesh.visible = false

	# 5. Sculpted tapered legs with seamless hip & ankle ball joints, knee cops, and beveled boots
	var joint_sphere_hip: SphereMesh = SphereMesh.new()
	joint_sphere_hip.radius = 0.135
	joint_sphere_hip.height = 0.27
	joint_sphere_hip.radial_segments = 10
	joint_sphere_hip.rings = 6
	var joint_sphere_ankle: SphereMesh = SphereMesh.new()
	joint_sphere_ankle.radius = 0.095
	joint_sphere_ankle.height = 0.19
	joint_sphere_ankle.radial_segments = 8
	joint_sphere_ankle.rings = 5

	for side in ["L", "R"]:
		var leg_pivot: Node3D = visual.get_node_or_null("LegPivot%s" % side) as Node3D
		if leg_pivot:
			var hip_ball: MeshInstance3D = MeshInstance3D.new()
			hip_ball.name = "HipJoint%s" % side
			hip_ball.mesh = joint_sphere_hip
			hip_ball.set_surface_override_material(0, dark_leather_mat)
			leg_pivot.add_child(hip_ball)

			var ankle_ball: MeshInstance3D = MeshInstance3D.new()
			ankle_ball.name = "AnkleJoint%s" % side
			ankle_ball.mesh = joint_sphere_ankle
			ankle_ball.set_surface_override_material(0, dark_leather_mat)
			ankle_ball.position = Vector3(0.0, -0.43, 0.0)
			leg_pivot.add_child(ankle_ball)

		var leg_node: MeshInstance3D = visual.get_node_or_null("LegPivot%s/Leg%s" % [side, side]) as MeshInstance3D
		if leg_node:
			LowPolyMeshes.swap_mesh(
				leg_node,
				LowPolyMeshes.lathe("hero_leg", [
					Vector3(0.095, -0.26, 0.80),
					Vector3(0.12, -0.02, 0.96),
					Vector3(0.135, 0.26, 1.04),
				], 6, 1.0, 1.04)
			)
			LowPolyMeshes.add_detail(
				leg_node, "KneeCop",
				LowPolyMeshes.beveled_block("hero_knee", Vector3(0.15, 0.13, 0.12), 0.03, Vector2(0.9, 0.9), Vector2(0.8, 0.9)),
				steel_mat, Vector3(0.0, -0.02, -0.10)
			)
		var boot_node: MeshInstance3D = visual.get_node_or_null("LegPivot%s/Boot%s" % [side, side]) as MeshInstance3D
		if boot_node:
			LowPolyMeshes.swap_mesh(
				boot_node,
				LowPolyMeshes.beveled_block("hero_boot", Vector3(0.21, 0.18, 0.36), 0.035, Vector2(0.86, 0.82), Vector2(1.06, 1.04))
			)

	# 6. Equippable Armor Visual set (sculpted breastplate, arched pauldrons, diamond sigil, waist fauld)
	var armor_plate_nodes: Array = []
	var armor_trim_nodes: Array = []
	var armor_vis: Node3D = visual.get_node_or_null("ArmorVisual") as Node3D
	if armor_vis:
		var a_chest: MeshInstance3D = armor_vis.get_node_or_null("ArmorChestMesh") as MeshInstance3D
		if a_chest:
			LowPolyMeshes.swap_mesh(
				a_chest,
				LowPolyMeshes.beveled_block("hero_armor_chest", Vector3(0.76, 0.64, 0.56), 0.075, Vector2(1.08, 1.04), Vector2(0.82, 0.84))
			)
			# Sculpted gorget collar attached to ArmorChestMesh
			var gorget: MeshInstance3D = LowPolyMeshes.add_detail(
				a_chest, "ArmorGorget",
				LowPolyMeshes.lathe("hero_gorget", [
					Vector3(0.26, -0.04, 0.92),
					Vector3(0.29, 0.05, 1.06),
					Vector3(0.23, 0.09, 1.08),
				], 8, 1.06, 0.92),
				null, Vector3(0.0, 0.33, 0.0)
			)
			if gorget:
				armor_plate_nodes.append(gorget)

		var a_pl: MeshInstance3D = armor_vis.get_node_or_null("ArmorPauldronL") as MeshInstance3D
		if a_pl:
			LowPolyMeshes.swap_mesh(a_pl, LowPolyMeshes.pauldron("hero_armor_pauldron", 0.36, 0.30, 0.44, 0.07))
			a_pl.rotation_degrees = Vector3(0.0, 0.0, 14.0)
			var rim_l: MeshInstance3D = LowPolyMeshes.add_detail(
				a_pl, "PauldronTrim",
				LowPolyMeshes.beveled_block("hero_pauldron_trim", Vector3(0.38, 0.07, 0.46), 0.02),
				null, Vector3(-0.02, -0.10, 0.0)
			)
			if rim_l:
				armor_trim_nodes.append(rim_l)

		var a_pr: MeshInstance3D = armor_vis.get_node_or_null("ArmorPauldronR") as MeshInstance3D
		if a_pr:
			LowPolyMeshes.swap_mesh(a_pr, LowPolyMeshes.pauldron("hero_armor_pauldron", 0.36, 0.30, 0.44, 0.07))
			a_pr.rotation_degrees = Vector3(0.0, 180.0, -14.0)
			var rim_r: MeshInstance3D = LowPolyMeshes.add_detail(
				a_pr, "PauldronTrim",
				LowPolyMeshes.beveled_block("hero_pauldron_trim", Vector3(0.38, 0.07, 0.46), 0.02),
				null, Vector3(-0.02, -0.10, 0.0)
			)
			if rim_r:
				armor_trim_nodes.append(rim_r)

		var a_trim: MeshInstance3D = armor_vis.get_node_or_null("ArmorTrimMesh") as MeshInstance3D
		if a_trim:
			LowPolyMeshes.swap_mesh(
				a_trim,
				LowPolyMeshes.beveled_block("hero_armor_fauld", Vector3(0.74, 0.14, 0.54), 0.035, Vector2(0.94, 0.94), Vector2(1.06, 1.06))
			)

		var a_sigil: MeshInstance3D = armor_vis.get_node_or_null("ArmorSigilMesh") as MeshInstance3D
		if a_sigil:
			LowPolyMeshes.swap_mesh(
				a_sigil,
				LowPolyMeshes.crystal("hero_armor_sigil", 0.14, 0.28, 4)
			)
			a_sigil.rotation_degrees = Vector3(0.0, 0.0, 0.0)
			a_sigil.scale = Vector3(1.0, 1.0, 0.48)

	# 7. Articulated Right Sword Arm (seamless shoulder/elbow/wrist joints + wrist WeaponHandPivot)
	var joint_sphere_sh: SphereMesh = SphereMesh.new()
	joint_sphere_sh.radius = 0.125
	joint_sphere_sh.height = 0.25
	joint_sphere_sh.radial_segments = 10
	joint_sphere_sh.rings = 6
	var joint_sphere_el: SphereMesh = SphereMesh.new()
	joint_sphere_el.radius = 0.102
	joint_sphere_el.height = 0.204
	joint_sphere_el.radial_segments = 10
	joint_sphere_el.rings = 6
	var joint_sphere_wr: SphereMesh = SphereMesh.new()
	joint_sphere_wr.radius = 0.078
	joint_sphere_wr.height = 0.156
	joint_sphere_wr.radial_segments = 8
	joint_sphere_wr.rings = 5

	var right_arm_rig: Node3D = null
	var right_elbow_pivot: Node3D = null
	var weapon_hand_pivot: Node3D = null
	var default_sword_root: Node3D = null
	var sword_tip_marker: Marker3D = null
	var sword_inner_marker: Marker3D = null
	var w_pivot: Node3D = visual.get_node_or_null("WeaponPivot") as Node3D
	if w_pivot:
		w_pivot.position = Vector3(0.0, 1.08, 0.0)
		var arm_sleeve_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.22, 0.38, 0.66, 1.0), 0.10, 0.62)
		var r_arm: MeshInstance3D = w_pivot.get_node_or_null("RightArmMesh") as MeshInstance3D
		if r_arm:
			var existing_arm_mat: Material = r_arm.get_surface_override_material(0)
			if existing_arm_mat == null and r_arm.mesh != null and r_arm.mesh.get_surface_count() > 0:
				existing_arm_mat = r_arm.mesh.surface_get_material(0)
			if existing_arm_mat is StandardMaterial3D:
				arm_sleeve_mat = (existing_arm_mat as StandardMaterial3D).duplicate()

		right_arm_rig = Node3D.new()
		right_arm_rig.name = "RightArmRig"
		right_arm_rig.position = Vector3(0.36, 0.07, 0.0)
		w_pivot.add_child(right_arm_rig)

		# Rounded shoulder socket ball so arm stays connected to torso at every angle
		var sh_ball_r: MeshInstance3D = MeshInstance3D.new()
		sh_ball_r.name = "ShoulderJointR"
		sh_ball_r.mesh = joint_sphere_sh
		sh_ball_r.set_surface_override_material(0, arm_sleeve_mat.duplicate())
		right_arm_rig.add_child(sh_ball_r)

		# Upper arm aligned directly from shoulder ball (0,0,0) into elbow ball (0,-0.265,0)
		if r_arm:
			r_arm.reparent(right_arm_rig, false)
			LowPolyMeshes.swap_mesh(
				r_arm,
				LowPolyMeshes.lathe("hero_upper_arm", [
					Vector3(0.086, -0.155, 0.86),
					Vector3(0.100, 0.0, 0.98),
					Vector3(0.112, 0.155, 1.04),
				], 6),
				arm_sleeve_mat.duplicate()
			)
			r_arm.position = Vector3(0.0, -0.135, 0.0)
			r_arm.rotation_degrees = Vector3.ZERO

		# Articulated Elbow Pivot centered exactly at the end of the upper arm
		right_elbow_pivot = Node3D.new()
		right_elbow_pivot.name = "RightElbowPivot"
		right_elbow_pivot.position = Vector3(0.0, -0.265, 0.0)
		right_arm_rig.add_child(right_elbow_pivot)

		var el_ball_r: MeshInstance3D = MeshInstance3D.new()
		el_ball_r.name = "ElbowJointR"
		el_ball_r.mesh = joint_sphere_el
		el_ball_r.set_surface_override_material(0, arm_sleeve_mat.duplicate())
		right_elbow_pivot.add_child(el_ball_r)

		LowPolyMeshes.add_detail(
			right_elbow_pivot, "ElbowCapR",
			LowPolyMeshes.beveled_block("hero_elbow_cap", Vector3(0.155, 0.145, 0.145), 0.038),
			steel_mat, Vector3(0.0, 0.0, 0.025)
		)
		LowPolyMeshes.add_detail(
			right_elbow_pivot, "RightForearm",
			LowPolyMeshes.beveled_block("hero_forearm_gauntlet", Vector3(0.155, 0.155, 0.31), 0.03, Vector2(0.95, 0.95), Vector2(0.84, 0.92)),
			arm_sleeve_mat.duplicate(), Vector3(0.0, 0.0, -0.135)
		)
		LowPolyMeshes.add_detail(
			right_elbow_pivot, "GauntletCuffR",
			LowPolyMeshes.beveled_block("hero_gauntlet_cuff", Vector3(0.185, 0.185, 0.10), 0.025),
			steel_mat, Vector3(0.0, 0.0, -0.245)
		)
		var wr_ball_r: MeshInstance3D = MeshInstance3D.new()
		wr_ball_r.name = "WristJointR"
		wr_ball_r.mesh = joint_sphere_wr
		wr_ball_r.set_surface_override_material(0, dark_leather_mat)
		wr_ball_r.position = Vector3(0.0, 0.0, -0.29)
		right_elbow_pivot.add_child(wr_ball_r)

		# Dedicated wrist/hand socket overlapping the wrist joint ball
		weapon_hand_pivot = Node3D.new()
		weapon_hand_pivot.name = "WeaponHandPivot"
		weapon_hand_pivot.position = Vector3(0.0, 0.0, -0.305)
		right_elbow_pivot.add_child(weapon_hand_pivot)

		# Sculpted Right Gauntlet Fist gripping the weapon handle (matches LeftHandMesh!)
		var right_hand_mesh: MeshInstance3D = LowPolyMeshes.add_detail(
			weapon_hand_pivot, "RightHandMesh",
			LowPolyMeshes.beveled_block("hero_gauntlet_hand", Vector3(0.115, 0.105, 0.115), 0.026, Vector2(0.95, 0.92), Vector2(0.84, 0.86)),
			dark_leather_mat, Vector3(0.0, 0.0, 0.0)
		)
		if right_hand_mesh:
			LowPolyMeshes.add_detail(
				right_hand_mesh, "KnucklePlateR",
				LowPolyMeshes.beveled_block("hero_knuckle_plate", Vector3(0.118, 0.036, 0.056), 0.010),
				steel_mat, Vector3(0.0, 0.044, -0.022)
			)
			LowPolyMeshes.add_detail(
				right_hand_mesh, "ThumbCapR",
				LowPolyMeshes.beveled_block("hero_thumb_cap", Vector3(0.042, 0.044, 0.068), 0.012),
				dark_leather_mat, Vector3(-0.052, 0.015, -0.022), Vector3(0.0, 14.0, 0.0)
			)

		default_sword_root = Node3D.new()
		default_sword_root.name = "DefaultSwordRoot"
		weapon_hand_pivot.add_child(default_sword_root)

		var pommel: MeshInstance3D = w_pivot.get_node_or_null("PommelMesh") as MeshInstance3D
		if pommel:
			pommel.reparent(default_sword_root, false)
			LowPolyMeshes.swap_mesh(pommel, LowPolyMeshes.crystal("hero_pommel", 0.085, 0.16, 6))
			pommel.position = Vector3(0.0, 0.0, 0.14)
			pommel.rotation_degrees = Vector3.ZERO
		var grip: MeshInstance3D = w_pivot.get_node_or_null("GripMesh") as MeshInstance3D
		if grip:
			grip.reparent(default_sword_root, false)
			LowPolyMeshes.swap_mesh(
				grip,
				LowPolyMeshes.lathe("hero_grip", [
					Vector3(0.048, -0.13, 0.85),
					Vector3(0.042, 0.0, 0.98),
					Vector3(0.052, 0.13, 1.05),
				], 6)
			)
			grip.position = Vector3(0.0, 0.0, 0.0)
			grip.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		var guard: MeshInstance3D = w_pivot.get_node_or_null("CrossguardMesh") as MeshInstance3D
		if guard:
			guard.reparent(default_sword_root, false)
			LowPolyMeshes.swap_mesh(
				guard,
				LowPolyMeshes.beveled_block("hero_crossguard", Vector3(0.42, 0.10, 0.12), 0.028, Vector2(1.05, 0.9), Vector2(0.88, 1.0))
			)
			guard.position = Vector3(0.0, 0.0, -0.15)
			# Rotate 90 deg around Z so crossguard wings align with the +/-Y blade cutting edges
			guard.rotation_degrees = Vector3(0.0, 0.0, 90.0)
			LowPolyMeshes.add_detail(
				guard, "GuardWingL",
				LowPolyMeshes.curved_horn("hero_guard_wing", 0.14, 0.045, 0.015, Vector3(0.0, 0.0, -0.05), 2, 4),
				gold_mat, Vector3(-0.18, 0.0, 0.0), Vector3(0.0, 0.0, 80.0)
			)
			LowPolyMeshes.add_detail(
				guard, "GuardWingR",
				LowPolyMeshes.curved_horn("hero_guard_wing", 0.14, 0.045, 0.015, Vector3(0.0, 0.0, -0.05), 2, 4),
				gold_mat, Vector3(0.18, 0.0, 0.0), Vector3(0.0, 0.0, -80.0)
			)
		var sword: MeshInstance3D = w_pivot.get_node_or_null("SwordMesh") as MeshInstance3D
		if sword:
			sword.reparent(default_sword_root, false)
			LowPolyMeshes.swap_mesh(
				sword,
				LowPolyMeshes.sword_blade("hero_broadsword", 1.24, 0.16, 0.065, 0.24, 0.0, 1.18)
			)
			sword.position = Vector3(0.0, 0.0, -0.77)
			# Rotate 90 deg around Z so sharp cutting edges sit at +/-Y (standard -Y primary edge)
			sword.rotation_degrees = Vector3(0.0, 0.0, 90.0)

			# Markers right near the sword tip for the sleek ghost wind crescent trail!
			sword_tip_marker = Marker3D.new()
			sword_tip_marker.name = "SwordTipMarker"
			sword_tip_marker.position = Vector3(0.0, 0.0, -0.62)
			sword.add_child(sword_tip_marker)

			sword_inner_marker = Marker3D.new()
			sword_inner_marker.name = "SwordInnerMarker"
			sword_inner_marker.position = Vector3(0.0, 0.0, -0.28)
			sword.add_child(sword_inner_marker)

	# 8. Articulated Left Casting Arm (shoulder + bent elbow + wrist cuff + gauntlet hand + spinning crystal)
	var left_elbow_pivot: Node3D = null
	var left_arm_mesh: MeshInstance3D = null
	var left_forearm_mesh: MeshInstance3D = null
	var left_cuff_mesh: MeshInstance3D = null
	var left_hand_mesh: MeshInstance3D = null
	var left_hand_socket: Marker3D = null
	var equipped_ring_root: Node3D = null
	var ring_band_mat: StandardMaterial3D = null
	var ring_gem_mat: StandardMaterial3D = null
	var c_pivot: Node3D = visual.get_node_or_null("CastArmPivot") as Node3D
	if c_pivot:
		c_pivot.position = Vector3(-0.36, 1.15, 0.0)
		var l_sleeve_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.22, 0.38, 0.66, 1.0), 0.10, 0.62)
		var l_arm: MeshInstance3D = c_pivot.get_node_or_null("LeftArmMesh") as MeshInstance3D
		if l_arm:
			left_arm_mesh = l_arm
			var existing_l: Material = l_arm.get_surface_override_material(0)
			if existing_l == null and l_arm.mesh != null and l_arm.mesh.get_surface_count() > 0:
				existing_l = l_arm.mesh.surface_get_material(0)
			if existing_l is StandardMaterial3D:
				l_sleeve_mat = (existing_l as StandardMaterial3D).duplicate()
			LowPolyMeshes.swap_mesh(
				l_arm,
				LowPolyMeshes.lathe("hero_upper_arm", [
					Vector3(0.086, -0.155, 0.86),
					Vector3(0.100, 0.0, 0.98),
					Vector3(0.112, 0.155, 1.04),
				], 6),
				l_sleeve_mat.duplicate()
			)
			l_arm.position = Vector3(0.0, -0.135, 0.0)
			l_arm.rotation_degrees = Vector3.ZERO

		var sh_ball_l: MeshInstance3D = MeshInstance3D.new()
		sh_ball_l.name = "ShoulderJointL"
		sh_ball_l.mesh = joint_sphere_sh
		sh_ball_l.set_surface_override_material(0, l_sleeve_mat.duplicate())
		c_pivot.add_child(sh_ball_l)

		left_elbow_pivot = Node3D.new()
		left_elbow_pivot.name = "LeftElbowPivot"
		left_elbow_pivot.position = Vector3(0.0, -0.265, 0.0)
		c_pivot.add_child(left_elbow_pivot)

		var el_ball_l: MeshInstance3D = MeshInstance3D.new()
		el_ball_l.name = "ElbowJointL"
		el_ball_l.mesh = joint_sphere_el
		el_ball_l.set_surface_override_material(0, l_sleeve_mat.duplicate())
		left_elbow_pivot.add_child(el_ball_l)

		LowPolyMeshes.add_detail(
			left_elbow_pivot, "ElbowCapL",
			LowPolyMeshes.beveled_block("hero_elbow_cap", Vector3(0.155, 0.145, 0.145), 0.038),
			steel_mat, Vector3(0.0, 0.0, 0.025)
		)
		left_forearm_mesh = LowPolyMeshes.add_detail(
			left_elbow_pivot, "LeftForearm",
			LowPolyMeshes.beveled_block("hero_forearm_gauntlet", Vector3(0.155, 0.155, 0.31), 0.03, Vector2(0.95, 0.95), Vector2(0.84, 0.92)),
			l_sleeve_mat.duplicate(), Vector3(0.0, 0.0, -0.135)
		)

		var cuff: MeshInstance3D = c_pivot.get_node_or_null("CastCuffMesh") as MeshInstance3D
		if cuff:
			left_cuff_mesh = cuff
			cuff.reparent(left_elbow_pivot, false)
			LowPolyMeshes.swap_mesh(
				cuff,
				LowPolyMeshes.lathe("hero_cast_cuff", [
					Vector3(0.10, -0.05, 0.88),
					Vector3(0.118, 0.0, 1.06),
					Vector3(0.10, 0.05, 0.95),
				], 8)
			)
			cuff.position = Vector3(0.0, 0.0, -0.255)
			cuff.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		var wr_ball_l: MeshInstance3D = MeshInstance3D.new()
		wr_ball_l.name = "WristJointL"
		wr_ball_l.mesh = joint_sphere_wr
		wr_ball_l.set_surface_override_material(0, dark_leather_mat)
		wr_ball_l.position = Vector3(0.0, 0.0, -0.29)
		left_elbow_pivot.add_child(wr_ball_l)

		left_hand_mesh = LowPolyMeshes.add_detail(
			left_elbow_pivot, "LeftHandMesh",
			LowPolyMeshes.beveled_block("hero_gauntlet_hand", Vector3(0.115, 0.105, 0.115), 0.026, Vector2(0.95, 0.92), Vector2(0.84, 0.86)),
			dark_leather_mat, Vector3(0.0, 0.0, -0.305)
		)
		if left_hand_mesh:
			LowPolyMeshes.add_detail(
				left_hand_mesh, "KnucklePlateL",
				LowPolyMeshes.beveled_block("hero_knuckle_plate", Vector3(0.118, 0.036, 0.056), 0.010),
				steel_mat, Vector3(0.0, 0.044, -0.022)
			)
			LowPolyMeshes.add_detail(
				left_hand_mesh, "ThumbCapL",
				LowPolyMeshes.beveled_block("hero_thumb_cap", Vector3(0.042, 0.044, 0.068), 0.012),
				dark_leather_mat, Vector3(0.052, 0.015, -0.022), Vector3(0.0, -14.0, 0.0)
			)
			# Detailed signet ring fitted cleanly around the left hand's ring finger / knuckle
			equipped_ring_root = Node3D.new()
			equipped_ring_root.name = "EquippedRingRoot"
			equipped_ring_root.position = Vector3(0.016, 0.032, -0.042)
			equipped_ring_root.visible = false
			left_hand_mesh.add_child(equipped_ring_root)

			ring_band_mat = LowPolyMeshes.make_mat(Color(0.92, 0.76, 0.32, 1.0), 0.86, 0.22)
			ring_gem_mat = LowPolyMeshes.make_mat(
				Color(0.45, 0.84, 1.0, 1.0), 0.18, 0.14, Color(0.40, 0.80, 1.0, 1.0), 0.85
			)

			var band_torus: TorusMesh = TorusMesh.new()
			band_torus.inner_radius = 0.018
			band_torus.outer_radius = 0.029
			band_torus.rings = 14
			band_torus.ring_segments = 8
			band_torus.material = ring_band_mat
			var band_mi: MeshInstance3D = MeshInstance3D.new()
			band_mi.name = "RingBand"
			band_mi.mesh = band_torus
			band_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			equipped_ring_root.add_child(band_mi)

			# Sculpted metallic bezel cup + 4 miniature prongs + faceted gemstone
			LowPolyMeshes.add_detail(
				equipped_ring_root, "RingBezel",
				LowPolyMeshes.beveled_block("hero_ring_bezel", Vector3(0.034, 0.015, 0.034), 0.005, Vector2(1.08, 1.08), Vector2(0.84, 0.84)),
				ring_band_mat, Vector3(0.0, 0.027, 0.0)
			)
			for p_off in [Vector3(0.013, 0.035, 0.013), Vector3(-0.013, 0.035, 0.013), Vector3(0.013, 0.035, -0.013), Vector3(-0.013, 0.035, -0.013)]:
				LowPolyMeshes.add_detail(
					equipped_ring_root, "RingProng_%d" % int(p_off.x * 1000.0 + p_off.z * 100.0),
					LowPolyMeshes.beveled_block("hero_ring_prong", Vector3(0.006, 0.013, 0.006), 0.0015),
					ring_band_mat, p_off
				)
			LowPolyMeshes.add_detail(
				equipped_ring_root, "RingGem",
				LowPolyMeshes.crystal("hero_ring_gem", 0.015, 0.022, 6),
				ring_gem_mat, Vector3(0.0, 0.037, 0.0)
			)

		left_hand_socket = Marker3D.new()
		left_hand_socket.name = "LeftHandSocket"
		left_hand_socket.position = Vector3(0.0, 0.0, -0.35)
		left_elbow_pivot.add_child(left_hand_socket)

		var orb: MeshInstance3D = c_pivot.get_node_or_null("CastOrbMesh") as MeshInstance3D
		if orb:
			orb.reparent(left_elbow_pivot, false)
			LowPolyMeshes.swap_mesh(orb, LowPolyMeshes.crystal("hero_spell_wisp", 0.045, 0.09, 6))
			orb.position = Vector3(0.0, 0.045, -0.39)
		var muzzle: Marker3D = c_pivot.get_node_or_null("RangedMuzzle") as Marker3D
		if muzzle:
			muzzle.reparent(left_elbow_pivot, false)
			muzzle.position = Vector3(0.0, 0.03, -0.66)

	# 9. Permanently hide the legacy blocky SlashArcMesh (replaced by SwordWindTrail)
	var slash_arc: MeshInstance3D = visual.get_node_or_null("SlashArcMesh") as MeshInstance3D
	if slash_arc:
		slash_arc.visible = false

	return {
		"hero_head_rig": hero_head_rig,
		"armor_plate_nodes": armor_plate_nodes,
		"armor_trim_nodes": armor_trim_nodes,
		"right_arm_rig": right_arm_rig,
		"right_elbow_pivot": right_elbow_pivot,
		"weapon_hand_pivot": weapon_hand_pivot,
		"default_sword_root": default_sword_root,
		"left_elbow_pivot": left_elbow_pivot,
		"left_arm_mesh": left_arm_mesh,
		"left_forearm_mesh": left_forearm_mesh,
		"left_cuff_mesh": left_cuff_mesh,
		"left_hand_mesh": left_hand_mesh,
		"left_hand_socket": left_hand_socket,
		"equipped_ring_root": equipped_ring_root,
		"ring_band_mat": ring_band_mat,
		"ring_gem_mat": ring_gem_mat,
		"sword_tip_marker": sword_tip_marker,
		"sword_inner_marker": sword_inner_marker,
	}


static func upgrade_rusher(rusher: Node3D, variant_id: String = "base") -> void:
	var visual: Node3D = rusher.get_node_or_null("Visual") as Node3D
	if visual == null:
		return

	var bone_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.84, 0.80, 0.71, 1.0), 0.0, 0.72)
	var iron_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.26, 0.24, 0.28, 1.0), 0.62, 0.46)
	var rust_trim: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.45, 0.24, 0.18, 1.0), 0.45, 0.58)
	var eye_mat: StandardMaterial3D = null
	var blade_mat: StandardMaterial3D = null
	var accent_mat: StandardMaterial3D = null
	var socket_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.06, 0.04, 0.06, 1.0), 0.0, 0.95)

	if variant_id == "ashen":
		bone_mat = LowPolyMeshes.make_mat(Color(0.24, 0.20, 0.22, 1.0), 0.12, 0.76)
		iron_mat = LowPolyMeshes.make_mat(Color(0.16, 0.12, 0.14, 1.0), 0.70, 0.42)
		rust_trim = LowPolyMeshes.make_mat(Color(1.0, 0.46, 0.10, 1.0), 0.25, 0.34, Color(1.0, 0.38, 0.06, 1.0), 2.4)
		eye_mat = LowPolyMeshes.make_mat(Color(1.0, 0.64, 0.12, 1.0), 0.0, 0.25, Color(1.0, 0.48, 0.06, 1.0), 3.4)
		blade_mat = LowPolyMeshes.make_mat(Color(1.0, 0.44, 0.12, 1.0), 0.35, 0.26, Color(1.0, 0.36, 0.06, 1.0), 2.6)
		accent_mat = rust_trim
	elif variant_id == "frostbone":
		bone_mat = LowPolyMeshes.make_mat(Color(0.72, 0.90, 0.98, 1.0), 0.16, 0.44)
		iron_mat = LowPolyMeshes.make_mat(Color(0.28, 0.44, 0.58, 1.0), 0.65, 0.32)
		rust_trim = LowPolyMeshes.make_mat(Color(0.54, 0.94, 1.0, 1.0), 0.22, 0.22, Color(0.42, 0.88, 1.0, 1.0), 2.2)
		eye_mat = LowPolyMeshes.make_mat(Color(0.62, 0.96, 1.0, 1.0), 0.0, 0.22, Color(0.46, 0.92, 1.0, 1.0), 3.2)
		blade_mat = LowPolyMeshes.make_mat(Color(0.62, 0.95, 1.0, 1.0), 0.28, 0.18, Color(0.38, 0.86, 1.0, 1.0), 2.3)
		accent_mat = rust_trim

	var use_custom_mats: bool = (variant_id != "base")

	# Ribcage torso
	var body_mesh: MeshInstance3D = visual.get_node_or_null("BodyMesh") as MeshInstance3D
	if body_mesh:
		LowPolyMeshes.swap_mesh(
			body_mesh,
			LowPolyMeshes.lathe("skel_torso", [
				Vector3(0.11, -0.30, 0.76),
				Vector3(0.14, -0.10, 0.88),
				Vector3(0.26, 0.12, 1.00),
				Vector3(0.28, 0.26, 1.06),
				Vector3(0.14, 0.32, 1.02),
			], 6, 1.08, 0.78),
			bone_mat.duplicate() if use_custom_mats else null
		)

	for rib_name in ["Rib1", "Rib2"]:
		var rib: MeshInstance3D = visual.get_node_or_null(rib_name) as MeshInstance3D
		if rib:
			LowPolyMeshes.swap_mesh(
				rib,
				LowPolyMeshes.beveled_block("skel_rib", Vector3(0.48, 0.07, 0.36), 0.022, Vector2(0.96, 0.94), Vector2(1.04, 1.02)),
				(accent_mat if variant_id == "ashen" else iron_mat) if use_custom_mats else null
			)

	var waist: MeshInstance3D = visual.get_node_or_null("WaistMesh") as MeshInstance3D
	if waist:
		LowPolyMeshes.swap_mesh(
			waist,
			LowPolyMeshes.beveled_block("skel_waist", Vector3(0.42, 0.20, 0.30), 0.04, Vector2(0.88, 0.9), Vector2(1.12, 1.04)),
			iron_mat if use_custom_mats else null
		)

	# Spiked iron / elemental pauldrons
	for side in ["L", "R"]:
		var sh: MeshInstance3D = visual.get_node_or_null("Shoulder%s" % side) as MeshInstance3D
		if sh:
			LowPolyMeshes.swap_mesh(
				sh,
				LowPolyMeshes.pauldron("skel_pauldron", 0.30, 0.24, 0.34, 0.05),
				iron_mat if use_custom_mats else null
			)
			sh.rotation_degrees = Vector3(0.0, 0.0 if side == "L" else 180.0, 18.0 if side == "L" else -18.0)
			if variant_id == "frostbone":
				LowPolyMeshes.add_detail(
					sh, "FrostIcicle",
					LowPolyMeshes.crystal("skel_frost_spike", 0.068, 0.34, 4),
					accent_mat, Vector3(-0.08, 0.16, 0.0), Vector3(0.0, 0.0, 24.0)
				)
			else:
				LowPolyMeshes.add_detail(
					sh, "Spike",
					LowPolyMeshes.curved_horn("skel_spike", 0.18, 0.045, 0.01, Vector3(-0.04, 0.0, 0.0), 2, 4),
					accent_mat if variant_id == "ashen" else iron_mat,
					Vector3(-0.06, 0.10, 0.0), Vector3(0.0, 0.0, 22.0)
				)

		var leg: MeshInstance3D = visual.get_node_or_null("LegPivot%s/Leg%s" % [side, side]) as MeshInstance3D
		if leg:
			LowPolyMeshes.swap_mesh(
				leg,
				LowPolyMeshes.lathe("skel_leg", [
					Vector3(0.08, -0.24, 0.84),
					Vector3(0.058, -0.02, 0.94),
					Vector3(0.088, 0.24, 1.04),
				], 5),
				bone_mat if use_custom_mats else null
			)
		var foot: MeshInstance3D = visual.get_node_or_null("LegPivot%s/Foot%s" % [side, side]) as MeshInstance3D
		if foot:
			LowPolyMeshes.swap_mesh(
				foot,
				LowPolyMeshes.beveled_block("skel_boot", Vector3(0.18, 0.13, 0.30), 0.028, Vector2(0.82, 0.85), Vector2(1.06, 1.05)),
				iron_mat if use_custom_mats else null
			)

	# Realistic anatomical skull with smooth cranium, neck spine, hollow sockets & glowing eye orbs
	var skull: MeshInstance3D = visual.get_node_or_null("SkullMesh") as MeshInstance3D
	if skull:
		LowPolyMeshes.swap_mesh(
			skull,
			LowPolyMeshes.sculpted_sphere("skel_skull_smooth", 0.22, 0.23, 0.24, 12, 20),
			bone_mat if use_custom_mats else null
		)
		LowPolyMeshes.add_detail(
			skull, "CervicalSpine",
			LowPolyMeshes.lathe("skel_neck_spine", [Vector3(0.068, -0.14, 0.85), Vector3(0.058, 0.0, 0.96), Vector3(0.068, 0.10, 1.0)], 8),
			bone_mat if use_custom_mats else null, Vector3(0.0, -0.22, 0.02)
		)
		LowPolyMeshes.add_detail(
			skull, "SocketL",
			LowPolyMeshes.sculpted_sphere("skel_socket_sph", 0.052, 0.048, 0.032, 8, 14),
			socket_mat, Vector3(-0.078, 0.005, -0.195)
		)
		LowPolyMeshes.add_detail(
			skull, "SocketR",
			LowPolyMeshes.sculpted_sphere("skel_socket_sph", 0.052, 0.048, 0.032, 8, 14),
			socket_mat, Vector3(0.078, 0.005, -0.195)
		)
		# Sculpted anatomical brow ridge, cheekbones, hollow nasal cavity & upper teeth row
		LowPolyMeshes.add_detail(
			skull, "SkullBrowRidge",
			LowPolyMeshes.beveled_block("skel_brow_ridge", Vector3(0.32, 0.048, 0.065), 0.014),
			bone_mat if use_custom_mats else null, Vector3(0.0, 0.068, -0.195), Vector3(10.0, 0.0, 0.0)
		)
		LowPolyMeshes.add_detail(
			skull, "SkullNasalCavity",
			LowPolyMeshes.crystal("skel_nasal_void", 0.026, 0.072, 3),
			socket_mat, Vector3(0.0, -0.055, -0.212), Vector3(180.0, 0.0, 0.0)
		)
		for side_c in [-1.0, 1.0]:
			LowPolyMeshes.add_detail(
				skull, "SkullCheek_%s" % ("L" if side_c < 0.0 else "R"),
				LowPolyMeshes.sculpted_sphere("skel_cheek_bone", 0.055, 0.038, 0.048, 8, 14),
				bone_mat if use_custom_mats else null, Vector3(side_c * 0.138, -0.042, -0.155)
			)
		for ti in range(5):
			var tx: float = -0.072 + float(ti) * 0.036
			LowPolyMeshes.add_detail(
				skull, "SkullTooth_%d" % ti,
				LowPolyMeshes.beveled_block("skel_tooth", Vector3(0.024, 0.036, 0.022), 0.006),
				bone_mat if use_custom_mats else null, Vector3(tx, -0.125, -0.192)
			)
		LowPolyMeshes.add_detail(
			skull, "SkullCrownBand",
			LowPolyMeshes.lathe("skel_band_ring", [Vector3(0.228, -0.028, 0.92), Vector3(0.232, 0.028, 1.04)], 10, 0.96, 1.04),
			iron_mat, Vector3(0.0, 0.125, 0.0)
		)
		if variant_id == "ashen":
			# Curved demon-ember horns curving up from charred skull
			LowPolyMeshes.add_detail(
				skull, "AshenHornL",
				LowPolyMeshes.curved_horn("skel_ashen_horn_l", 0.28, 0.052, 0.012, Vector3(-0.09, 0.0, -0.06), 3, 5),
				accent_mat, Vector3(-0.15, 0.15, -0.03), Vector3(14.0, 0.0, 28.0)
			)
			LowPolyMeshes.add_detail(
				skull, "AshenHornR",
				LowPolyMeshes.curved_horn("skel_ashen_horn_r", 0.28, 0.052, 0.012, Vector3(0.09, 0.0, -0.06), 3, 5),
				accent_mat, Vector3(0.15, 0.15, -0.03), Vector3(14.0, 0.0, -28.0)
			)
		elif variant_id == "frostbone":
			# Triple jagged glacial crystal crown spires on skull
			LowPolyMeshes.add_detail(
				skull, "FrostCrownC",
				LowPolyMeshes.crystal("skel_frost_crown", 0.065, 0.30, 4),
				accent_mat, Vector3(0.0, 0.24, -0.04), Vector3(10.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				skull, "FrostCrownL",
				LowPolyMeshes.crystal("skel_frost_crown_s", 0.048, 0.22, 4),
				accent_mat, Vector3(-0.13, 0.20, -0.02), Vector3(8.0, 0.0, 26.0)
			)
			LowPolyMeshes.add_detail(
				skull, "FrostCrownR",
				LowPolyMeshes.crystal("skel_frost_crown_s", 0.048, 0.22, 4),
				accent_mat, Vector3(0.13, 0.20, -0.02), Vector3(8.0, 0.0, -26.0)
			)

	var jaw: MeshInstance3D = visual.get_node_or_null("JawMesh") as MeshInstance3D
	if jaw:
		LowPolyMeshes.swap_mesh(
			jaw,
			LowPolyMeshes.beveled_block("skel_jaw", Vector3(0.20, 0.13, 0.20), 0.025, Vector2(1.06, 1.0), Vector2(0.72, 0.78)),
			bone_mat if use_custom_mats else null
		)

	for eye_name in ["EyeL", "EyeR"]:
		var eye: MeshInstance3D = visual.get_node_or_null(eye_name) as MeshInstance3D
		if eye:
			LowPolyMeshes.swap_mesh(eye, LowPolyMeshes.sculpted_sphere("skel_eye_orb", 0.036, 0.036, 0.032, 8, 14), eye_mat)

	# Left arm with battered iron or glacial crystal buckler shield
	var l_arm: MeshInstance3D = visual.get_node_or_null("LeftArmMesh") as MeshInstance3D
	if l_arm:
		LowPolyMeshes.swap_mesh(
			l_arm,
			LowPolyMeshes.lathe("skel_arm", [
				Vector3(0.068, -0.24, 0.84),
				Vector3(0.052, 0.0, 0.96),
				Vector3(0.072, 0.24, 1.04),
			], 5),
			bone_mat if use_custom_mats else null
		)
		LowPolyMeshes.add_detail(
			l_arm, "BucklerShield",
			LowPolyMeshes.shield("skel_buckler", 0.44, 0.56, 0.075),
			accent_mat if variant_id == "frostbone" else iron_mat,
			Vector3(-0.08, -0.14, -0.08), Vector3(-42.0, -28.0, 12.0)
		)
		LowPolyMeshes.add_detail(
			l_arm, "BucklerBoss",
			LowPolyMeshes.crystal("skel_boss", 0.075, 0.10, 4),
			rust_trim, Vector3(-0.11, -0.14, -0.13), Vector3(45.0, -28.0, 0.0)
		)

	# Weapon pivot: curved jagged falchion blade + elemental blade VFX
	var w_pivot: Node3D = visual.get_node_or_null("WeaponPivot") as Node3D
	if w_pivot:
		var r_arm: MeshInstance3D = w_pivot.get_node_or_null("RightArmMesh") as MeshInstance3D
		if r_arm:
			LowPolyMeshes.swap_mesh(
				r_arm,
				LowPolyMeshes.lathe("skel_arm", [
					Vector3(0.068, -0.24, 0.84),
					Vector3(0.052, 0.0, 0.96),
					Vector3(0.072, 0.24, 1.04),
				], 5),
				bone_mat if use_custom_mats else null
			)
		var guard: MeshInstance3D = w_pivot.get_node_or_null("GuardMesh") as MeshInstance3D
		if guard:
			LowPolyMeshes.swap_mesh(
				guard,
				LowPolyMeshes.beveled_block("skel_guard", Vector3(0.30, 0.08, 0.09), 0.02, Vector2(1.08, 0.9), Vector2(0.85, 1.0)),
				iron_mat if use_custom_mats else null
			)
		var blade: MeshInstance3D = w_pivot.get_node_or_null("BladeMesh") as MeshInstance3D
		if blade:
			LowPolyMeshes.swap_mesh(
				blade,
				LowPolyMeshes.sword_blade("skel_falchion", 1.12, 0.17, 0.06, 0.30, -0.11, 1.05),
				blade_mat
			)
			if variant_id == "ashen":
				var vfx: Node3D = ElementalVFX.attach_element_vfx(blade, "fire", 0.16, false, "WeaponVFX")
				if vfx:
					vfx.position = Vector3(0.0, 0.0, -0.32)
			elif variant_id == "frostbone":
				var vfx: Node3D = ElementalVFX.attach_element_vfx(blade, "frost", 0.16, false, "WeaponVFX")
				if vfx:
					vfx.position = Vector3(0.0, 0.0, -0.32)


static func upgrade_brute(brute: Node3D, variant_id: String = "base") -> void:
	var visual: Node3D = brute.get_node_or_null("Visual") as Node3D
	if visual == null:
		return

	var stone_mat: StandardMaterial3D = null
	var dark_rock: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.22, 0.22, 1.0), 0.08, 0.90)
	var crystal_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.55, 0.14, 1.0), 0.15, 0.35, Color(1.0, 0.42, 0.08, 1.0), 2.8
	)
	var copper_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.84, 0.56, 0.24, 1.0), 0.80, 0.28)

	if variant_id == "glacier":
		stone_mat = LowPolyMeshes.make_mat(Color(0.46, 0.64, 0.78, 1.0), 0.18, 0.46)
		dark_rock = LowPolyMeshes.make_mat(Color(0.22, 0.35, 0.48, 1.0), 0.22, 0.42)
		crystal_mat = LowPolyMeshes.make_mat(
			Color(0.62, 0.96, 1.0, 1.0), 0.20, 0.18, Color(0.40, 0.88, 1.0, 1.0), 2.6
		)
	elif variant_id == "stormforged":
		stone_mat = LowPolyMeshes.make_mat(Color(0.18, 0.20, 0.28, 1.0), 0.56, 0.44)
		dark_rock = LowPolyMeshes.make_mat(Color(0.12, 0.13, 0.20, 1.0), 0.64, 0.40)
		crystal_mat = LowPolyMeshes.make_mat(
			Color(0.32, 0.10, 0.58, 1.0), 0.24, 0.20, Color(0.66, 0.24, 1.0, 1.0), 3.1
		)

	var use_custom_mats: bool = (variant_id != "base")

	# Massive trapezoidal beveled monolith torso
	var body_mesh: MeshInstance3D = visual.get_node_or_null("BodyMesh") as MeshInstance3D
	if body_mesh:
		LowPolyMeshes.swap_mesh(
			body_mesh,
			LowPolyMeshes.beveled_block("brute_torso", Vector3(1.30, 1.24, 0.94), 0.14, Vector2(1.14, 1.06), Vector2(0.76, 0.82)),
			stone_mat.duplicate() if use_custom_mats else null
		)
		if variant_id == "glacier":
			# Towering jagged glacier ice spires rising off the back
			LowPolyMeshes.add_detail(
				body_mesh, "BackCrystalC",
				LowPolyMeshes.crystal("brute_ice_spire_c", 0.22, 0.88, 5),
				crystal_mat, Vector3(0.0, 0.66, 0.30), Vector3(-24.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				body_mesh, "BackCrystalL",
				LowPolyMeshes.crystal("brute_ice_spire_s", 0.15, 0.62, 5),
				crystal_mat, Vector3(-0.38, 0.56, 0.26), Vector3(-20.0, 0.0, 22.0)
			)
			LowPolyMeshes.add_detail(
				body_mesh, "BackCrystalR",
				LowPolyMeshes.crystal("brute_ice_spire_s", 0.15, 0.62, 5),
				crystal_mat, Vector3(0.38, 0.56, 0.26), Vector3(-20.0, 0.0, -22.0)
			)
			var ice_vfx: Node3D = ElementalVFX.attach_element_vfx(body_mesh, "frost", 0.55, false, "VariantAuraVFX")
			if ice_vfx:
				ice_vfx.position = Vector3(0.0, 0.45, 0.0)
		elif variant_id == "stormforged":
			# Conductive copper/gold Tesla lightning-rod pylons on the back + crackling 3D tendrils!
			var rod_mesh: ArrayMesh = LowPolyMeshes.lathe("brute_rod_tall", [
				Vector3(0.11, 0.0, 0.84),
				Vector3(0.08, 0.42, 0.98),
				Vector3(0.13, 0.52, 1.08),
				Vector3(0.06, 0.72, 1.04),
				Vector3(0.0, 0.92, 1.12),
			], 6, 1.0, 1.0, false, true)
			var rod_side_mesh: ArrayMesh = LowPolyMeshes.lathe("brute_rod_side", [
				Vector3(0.09, 0.0, 0.84),
				Vector3(0.065, 0.34, 0.98),
				Vector3(0.105, 0.44, 1.08),
				Vector3(0.0, 0.68, 1.12),
			], 6, 1.0, 1.0, false, true)
			LowPolyMeshes.add_detail(body_mesh, "TeslaRodC", rod_mesh, copper_mat, Vector3(0.0, 0.52, 0.24), Vector3(-16.0, 0.0, 0.0))
			LowPolyMeshes.add_detail(body_mesh, "TeslaRodL", rod_side_mesh, copper_mat, Vector3(-0.38, 0.48, 0.22), Vector3(-14.0, 0.0, 20.0))
			LowPolyMeshes.add_detail(body_mesh, "TeslaRodR", rod_side_mesh, copper_mat, Vector3(0.38, 0.48, 0.22), Vector3(-14.0, 0.0, -20.0))
			LowPolyMeshes.add_detail(
				body_mesh, "TeslaTipC",
				LowPolyMeshes.crystal("brute_rod_tip", 0.11, 0.22, 4),
				crystal_mat, Vector3(0.0, 1.38, 0.46)
			)
			var bolt_vfx: Node3D = ElementalVFX.attach_element_vfx(body_mesh, "lightning", 0.52, false, "VariantAuraVFX")
			if bolt_vfx:
				bolt_vfx.position = Vector3(0.0, 0.72, 0.16)
		else:
			# Glowing dorsal magma crystals emerging from back (Base Stone Brute)
			LowPolyMeshes.add_detail(
				body_mesh, "BackCrystalC",
				LowPolyMeshes.crystal("brute_back_crys", 0.18, 0.52, 5),
				crystal_mat, Vector3(0.0, 0.52, 0.32), Vector3(-28.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				body_mesh, "BackCrystalL",
				LowPolyMeshes.crystal("brute_back_crys_s", 0.13, 0.38, 5),
				crystal_mat, Vector3(-0.32, 0.46, 0.28), Vector3(-24.0, 0.0, 18.0)
			)
			LowPolyMeshes.add_detail(
				body_mesh, "BackCrystalR",
				LowPolyMeshes.crystal("brute_back_crys_s", 0.13, 0.38, 5),
				crystal_mat, Vector3(0.32, 0.46, 0.28), Vector3(-24.0, 0.0, -18.0)
			)

	# Jagged boulder shoulders with crystal/coil accents
	for side in ["L", "R"]:
		var sh: MeshInstance3D = visual.get_node_or_null("Shoulder%s" % side) as MeshInstance3D
		if sh:
			LowPolyMeshes.swap_mesh(
				sh,
				LowPolyMeshes.beveled_block("brute_shoulder", Vector3(0.64, 0.58, 0.68), 0.11, Vector2(0.86, 0.88), Vector2(1.06, 1.02)),
				stone_mat if use_custom_mats else null
			)
			if variant_id == "stormforged":
				LowPolyMeshes.add_detail(
					sh, "StormCoil",
					LowPolyMeshes.lathe("brute_rod_coil", [
						Vector3(0.14, 0.0, 0.85),
						Vector3(0.17, 0.12, 1.05),
						Vector3(0.12, 0.24, 1.02),
					], 6),
					copper_mat, Vector3(-0.08 if side == "L" else 0.08, 0.28, 0.0), Vector3(0.0, 0.0, 18.0 if side == "L" else -18.0)
				)
				LowPolyMeshes.add_detail(
					sh, "StormOrb",
					LowPolyMeshes.crystal("brute_sh_crys", 0.11, 0.34, 5),
					crystal_mat, Vector3(-0.12 if side == "L" else 0.12, 0.48, 0.0), Vector3(0.0, 0.0, 18.0 if side == "L" else -18.0)
				)
			else:
				LowPolyMeshes.add_detail(
					sh, "MagmaShard",
					LowPolyMeshes.crystal("brute_sh_crys", 0.11, 0.34, 5),
					crystal_mat, Vector3(-0.10 if side == "L" else 0.10, 0.30, 0.0), Vector3(0.0, 0.0, 22.0 if side == "L" else -22.0)
				)

		var leg: MeshInstance3D = visual.get_node_or_null("LegPivot%s/Leg%s" % [side, side]) as MeshInstance3D
		if leg:
			LowPolyMeshes.swap_mesh(
				leg,
				LowPolyMeshes.beveled_block("brute_leg", Vector3(0.42, 0.64, 0.46), 0.065, Vector2(1.06, 1.04), Vector2(0.88, 0.90)),
				dark_rock if use_custom_mats else null
			)
		var foot: MeshInstance3D = visual.get_node_or_null("LegPivot%s/Foot%s" % [side, side]) as MeshInstance3D
		if foot:
			LowPolyMeshes.swap_mesh(
				foot,
				LowPolyMeshes.beveled_block("brute_foot", Vector3(0.50, 0.20, 0.62), 0.05, Vector2(0.86, 0.86), Vector2(1.08, 1.06)),
				stone_mat if use_custom_mats else null
			)

	# Horned monolith head
	var head: MeshInstance3D = visual.get_node_or_null("HeadMesh") as MeshInstance3D
	if head:
		LowPolyMeshes.swap_mesh(
			head,
			LowPolyMeshes.beveled_block("brute_head", Vector3(0.60, 0.48, 0.54), 0.08, Vector2(0.92, 0.90), Vector2(1.04, 1.02)),
			dark_rock if use_custom_mats else null
		)
		var horn_mat: StandardMaterial3D = crystal_mat if variant_id == "glacier" else (copper_mat if variant_id == "stormforged" else dark_rock)
		LowPolyMeshes.add_detail(
			head, "HornL",
			LowPolyMeshes.curved_horn("brute_horn_l", 0.28, 0.08, 0.02, Vector3(-0.08, 0.0, -0.06), 3, 5),
			horn_mat, Vector3(-0.22, 0.18, -0.04), Vector3(12.0, 0.0, 28.0)
		)
		LowPolyMeshes.add_detail(
			head, "HornR",
			LowPolyMeshes.curved_horn("brute_horn_r", 0.28, 0.08, 0.02, Vector3(0.08, 0.0, -0.06), 3, 5),
			horn_mat, Vector3(0.22, 0.18, -0.04), Vector3(12.0, 0.0, -28.0)
		)

	var eye: MeshInstance3D = visual.get_node_or_null("EyeVisor") as MeshInstance3D
	if eye:
		LowPolyMeshes.swap_mesh(eye, LowPolyMeshes.beveled_block("brute_eye", Vector3(0.38, 0.09, 0.12), 0.02), crystal_mat if use_custom_mats else null)

	var core: MeshInstance3D = visual.get_node_or_null("CoreMesh") as MeshInstance3D
	if core:
		LowPolyMeshes.swap_mesh(core, LowPolyMeshes.crystal("brute_core", 0.26, 0.50, 6), crystal_mat if use_custom_mats else null)
		core.rotation_degrees = Vector3.ZERO
		core.scale = Vector3(1.0, 1.0, 0.65)

	# Monolith arms & runic fists
	var arms: Node3D = visual.get_node_or_null("ArmsPivot") as Node3D
	if arms:
		for prefix in ["Left", "Right"]:
			var arm: MeshInstance3D = arms.get_node_or_null("%sArmMesh" % prefix) as MeshInstance3D
			if arm:
				LowPolyMeshes.swap_mesh(
					arm,
					LowPolyMeshes.beveled_block("brute_arm", Vector3(0.38, 0.86, 0.40), 0.065, Vector2(0.92, 0.92), Vector2(1.08, 1.08)),
					dark_rock if use_custom_mats else null
				)
			var fist: MeshInstance3D = arms.get_node_or_null("%sFistMesh" % prefix) as MeshInstance3D
			if fist:
				LowPolyMeshes.swap_mesh(
					fist,
					LowPolyMeshes.beveled_block("brute_fist", Vector3(0.56, 0.56, 0.58), 0.095, Vector2(0.92, 0.92), Vector2(1.08, 1.06)),
					stone_mat if use_custom_mats else null
				)
			var knuckle: MeshInstance3D = arms.get_node_or_null("%sKnuckleMesh" % prefix) as MeshInstance3D
			if knuckle:
				LowPolyMeshes.swap_mesh(
					knuckle,
					LowPolyMeshes.beveled_block("brute_knuckle", Vector3(0.46, 0.14, 0.16), 0.03),
					crystal_mat if use_custom_mats else null
				)


static func upgrade_cultist(cultist: Node3D, variant_id: String = "base") -> void:
	var visual: Node3D = cultist.get_node_or_null("Visual") as Node3D
	if visual == null:
		return

	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.92, 0.74, 0.28, 1.0), 0.75, 0.28)
	var robe_mat: StandardMaterial3D = null
	var mantle_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.56, 0.12, 0.24, 1.0), 0.05, 0.76)
	var hood_mat: StandardMaterial3D = null
	var sash_mat: StandardMaterial3D = null
	var orb_mat: StandardMaterial3D = null
	var eye_mat: StandardMaterial3D = null

	if variant_id == "storm":
		robe_mat = LowPolyMeshes.make_mat(Color(0.14, 0.14, 0.32, 1.0), 0.08, 0.74)
		mantle_mat = LowPolyMeshes.make_mat(Color(0.22, 0.16, 0.44, 1.0), 0.14, 0.66)
		hood_mat = LowPolyMeshes.make_mat(Color(0.10, 0.10, 0.24, 1.0), 0.10, 0.76)
		sash_mat = LowPolyMeshes.make_mat(Color(0.56, 0.22, 0.92, 1.0), 0.68, 0.28, Color(0.62, 0.24, 1.0, 1.0), 0.75)
		orb_mat = LowPolyMeshes.make_mat(Color(0.32, 0.10, 0.58, 1.0), 0.15, 0.18, Color(0.66, 0.24, 1.0, 1.0), 3.1)
		eye_mat = orb_mat
		gold_mat = sash_mat
	elif variant_id == "plague":
		robe_mat = LowPolyMeshes.make_mat(Color(0.14, 0.24, 0.15, 1.0), 0.04, 0.82)
		mantle_mat = LowPolyMeshes.make_mat(Color(0.20, 0.36, 0.18, 1.0), 0.06, 0.76)
		hood_mat = LowPolyMeshes.make_mat(Color(0.11, 0.19, 0.12, 1.0), 0.04, 0.84)
		sash_mat = LowPolyMeshes.make_mat(Color(0.36, 0.94, 0.24, 1.0), 0.12, 0.42, Color(0.28, 0.88, 0.18, 1.0), 0.9)
		orb_mat = LowPolyMeshes.make_mat(Color(0.40, 1.0, 0.24, 1.0), 0.10, 0.22, Color(0.30, 0.96, 0.18, 1.0), 2.8)
		eye_mat = orb_mat
		gold_mat = LowPolyMeshes.make_mat(Color(0.62, 0.72, 0.44, 1.0), 0.45, 0.46)

	var use_custom_mats: bool = (variant_id != "base")

	# Draped fluted warlock robe
	var body_mesh: MeshInstance3D = visual.get_node_or_null("BodyMesh") as MeshInstance3D
	if body_mesh:
		LowPolyMeshes.swap_mesh(
			body_mesh,
			LowPolyMeshes.lathe("cultist_robe", [
				Vector3(0.56, -0.70, 0.72),
				Vector3(0.46, -0.30, 0.86),
				Vector3(0.32, 0.14, 0.96),
				Vector3(0.34, 0.50, 1.04),
				Vector3(0.24, 0.68, 1.06),
			], 9, 1.04, 0.96, true, true, 0.06),
			robe_mat.duplicate() if use_custom_mats else null
		)

	# High-collared scalloped ritual mantle
	var mantle: MeshInstance3D = visual.get_node_or_null("MantleMesh") as MeshInstance3D
	if mantle:
		LowPolyMeshes.swap_mesh(
			mantle,
			LowPolyMeshes.lathe("cultist_mantle", [
				Vector3(0.50, -0.18, 0.84),
				Vector3(0.44, 0.04, 0.98),
				Vector3(0.34, 0.18, 1.06),
				Vector3(0.22, 0.22, 1.08),
			], 8, 1.12, 0.95),
			mantle_mat if use_custom_mats else null
		)
		LowPolyMeshes.add_detail(
			mantle, "MantleClasp",
			LowPolyMeshes.crystal("cultist_clasp", 0.09, 0.16, 4),
			gold_mat, Vector3(0.0, 0.04, -0.40), Vector3(0.0, 0.0, 0.0), Vector3(1.0, 1.0, 0.5)
		)

	var sash: MeshInstance3D = visual.get_node_or_null("SashMesh") as MeshInstance3D
	if sash:
		LowPolyMeshes.swap_mesh(
			sash,
			LowPolyMeshes.beveled_block("cultist_sash", Vector3(0.18, 1.16, 0.08), 0.022, Vector2(0.84, 1.0), Vector2(1.18, 1.0)),
			sash_mat if use_custom_mats else null
		)

	# Pointed low-poly cowl hood + variant headwear (Storm Horns / Plague Doctor Beak!)
	var hood: MeshInstance3D = visual.get_node_or_null("HoodMesh") as MeshInstance3D
	if hood:
		LowPolyMeshes.swap_mesh(
			hood,
			LowPolyMeshes.lathe("cultist_hood", [
				Vector3(0.28, -0.24, 0.76),
				Vector3(0.32, -0.02, 0.94),
				Vector3(0.27, 0.18, 1.04),
				Vector3(0.14, 0.30, 1.08),
				Vector3(0.0, 0.35, 1.10),
			], 7, 1.0, 1.12, false, true),
			hood_mat if use_custom_mats else null
		)
		LowPolyMeshes.add_detail(
			hood, "HoodTrim",
			LowPolyMeshes.beveled_block("cultist_hood_trim", Vector3(0.42, 0.07, 0.10), 0.02),
			gold_mat, Vector3(0.0, 0.16, -0.24), Vector3(14.0, 0.0, 0.0)
		)
		if variant_id == "storm":
			# Twin gilded lightning-crown horns rising from the hood
			LowPolyMeshes.add_detail(
				hood, "StormHornL",
				LowPolyMeshes.curved_horn("cultist_storm_horn_l", 0.34, 0.048, 0.012, Vector3(-0.08, 0.0, -0.05), 3, 5),
				gold_mat, Vector3(-0.18, 0.16, -0.06), Vector3(12.0, 0.0, 26.0)
			)
			LowPolyMeshes.add_detail(
				hood, "StormHornR",
				LowPolyMeshes.curved_horn("cultist_storm_horn_r", 0.34, 0.048, 0.012, Vector3(0.08, 0.0, -0.05), 3, 5),
				gold_mat, Vector3(0.18, 0.16, -0.06), Vector3(12.0, 0.0, -26.0)
			)
		elif variant_id == "plague":
			# Iconic low-poly beaked Plague Doctor mask protruding forward from under the hood!
			var mask_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.84, 0.80, 0.68, 1.0), 0.05, 0.66)
			LowPolyMeshes.add_detail(
				hood, "PlagueBeak",
				LowPolyMeshes.lathe("cultist_plague_beak", [
					Vector3(0.13, -0.02, 0.88),
					Vector3(0.09, 0.14, 1.02),
					Vector3(0.03, 0.30, 1.08),
					Vector3(0.0, 0.36, 1.12),
				], 5, 0.92, 1.10, false, true),
				mask_mat, Vector3(0.0, -0.04, -0.22), Vector3(-102.0, 0.0, 0.0)
			)

	var cowl_tip: MeshInstance3D = visual.get_node_or_null("CowlTipMesh") as MeshInstance3D
	if cowl_tip:
		LowPolyMeshes.swap_mesh(
			cowl_tip,
			LowPolyMeshes.curved_horn("cultist_cowl_tip", 0.46, 0.20, 0.025, Vector3(0.0, 0.0, 0.16), 3, 6),
			hood_mat if use_custom_mats else null
		)

	var face_shadow: MeshInstance3D = visual.get_node_or_null("FaceShadowMesh") as MeshInstance3D
	if face_shadow:
		LowPolyMeshes.swap_mesh(
			face_shadow,
			LowPolyMeshes.lathe("cultist_shadow", [
				Vector3(0.14, -0.17, 0.7),
				Vector3(0.21, 0.0, 0.8),
				Vector3(0.15, 0.17, 0.85),
			], 6)
		)

	for eye_name in ["EyeL", "EyeR"]:
		var eye: MeshInstance3D = visual.get_node_or_null(eye_name) as MeshInstance3D
		if eye:
			LowPolyMeshes.swap_mesh(eye, LowPolyMeshes.crystal("cultist_eye", 0.048, 0.09, 4), eye_mat)

	# Gnarled twisted warlock staff + curved crescent prongs + floating crystal + elemental VFX
	var staff_pivot: Node3D = visual.get_node_or_null("StaffPivot") as Node3D
	if staff_pivot:
		var staff: MeshInstance3D = staff_pivot.get_node_or_null("StaffMesh") as MeshInstance3D
		if staff:
			LowPolyMeshes.swap_mesh(
				staff,
				LowPolyMeshes.lathe("cultist_staff", [
					Vector3(0.062, -0.82, 0.78),
					Vector3(0.046, -0.25, 0.90),
					Vector3(0.055, 0.25, 0.98),
					Vector3(0.044, 0.68, 1.04),
					Vector3(0.088, 0.84, 1.08),
				], 6, 1.0, 1.0, true, true, 0.28)
			)
			LowPolyMeshes.add_detail(
				staff, "StaffRibbon",
				LowPolyMeshes.beveled_block("cultist_ribbon", Vector3(0.13, 0.16, 0.13), 0.025),
				mantle_mat, Vector3(0.0, 0.64, 0.0)
			)
		var fork_l: MeshInstance3D = staff_pivot.get_node_or_null("StaffForkL") as MeshInstance3D
		if fork_l:
			LowPolyMeshes.swap_mesh(
				fork_l,
				LowPolyMeshes.curved_horn("cultist_prong_l", 0.36, 0.045, 0.015, Vector3(0.11, 0.0, 0.0), 3, 5),
				gold_mat if use_custom_mats else null
			)
			fork_l.position = Vector3(-0.10, 0.78, -0.25)
			fork_l.rotation_degrees = Vector3(0.0, 0.0, 24.0)
		var fork_r: MeshInstance3D = staff_pivot.get_node_or_null("StaffForkR") as MeshInstance3D
		if fork_r:
			LowPolyMeshes.swap_mesh(
				fork_r,
				LowPolyMeshes.curved_horn("cultist_prong_r", 0.36, 0.045, 0.015, Vector3(-0.11, 0.0, 0.0), 3, 5),
				gold_mat if use_custom_mats else null
			)
			fork_r.position = Vector3(0.10, 0.78, -0.25)
			fork_r.rotation_degrees = Vector3(0.0, 0.0, -24.0)
		var orb: MeshInstance3D = staff_pivot.get_node_or_null("StaffOrbMesh") as MeshInstance3D
		if orb:
			LowPolyMeshes.swap_mesh(orb, LowPolyMeshes.crystal("cultist_orb", 0.20, 0.44, 6), orb_mat.duplicate() if orb_mat else null)
			if variant_id == "storm":
				ElementalVFX.attach_element_vfx(orb, "lightning", 0.20, false, "StaffVFX")
			elif variant_id == "plague":
				ElementalVFX.attach_element_vfx(orb, "poison", 0.20, false, "StaffVFX")


static func upgrade_boss_warden(boss: Node3D) -> void:
	var visual: Node3D = boss.get_node_or_null("Visual") as Node3D
	if visual == null:
		return

	var crown_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.98, 0.72, 0.22, 1.0), 0.80, 0.24, Color(0.95, 0.46, 0.12, 1.0), 1.6
	)
	var obs_dark: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.11, 0.10, 0.16, 1.0), 0.55, 0.42)

	# Towering beveled obsidian chestplate + horned gorget
	var body_mesh: MeshInstance3D = visual.get_node_or_null("BodyMesh") as MeshInstance3D
	if body_mesh:
		LowPolyMeshes.swap_mesh(
			body_mesh,
			LowPolyMeshes.beveled_block("boss_torso", Vector3(1.56, 1.48, 1.04), 0.14, Vector2(1.12, 1.06), Vector2(0.80, 0.84))
		)
		LowPolyMeshes.add_detail(
			body_mesh, "Gorget",
			LowPolyMeshes.lathe("boss_gorget", [
				Vector3(0.50, -0.08, 0.88),
				Vector3(0.58, 0.10, 1.04),
				Vector3(0.44, 0.18, 1.08),
			], 8, 1.12, 0.94),
			crown_mat, Vector3(0.0, 0.76, 0.0)
		)

	var tasset: MeshInstance3D = visual.get_node_or_null("TassetMesh") as MeshInstance3D
	if tasset:
		LowPolyMeshes.swap_mesh(
			tasset,
			LowPolyMeshes.beveled_block("boss_tasset", Vector3(1.54, 0.24, 1.06), 0.06, Vector2(0.92, 0.92), Vector2(1.08, 1.06))
		)

	# Huge spiked arched obsidian pauldrons
	for side in ["L", "R"]:
		var p: MeshInstance3D = visual.get_node_or_null("Pauldron%s" % side) as MeshInstance3D
		if p:
			LowPolyMeshes.swap_mesh(p, LowPolyMeshes.pauldron("boss_pauldron", 0.78, 0.64, 0.86, 0.12))
			p.rotation_degrees = Vector3(0.0, 0.0 if side == "L" else 180.0, 18.0 if side == "L" else -18.0)
			LowPolyMeshes.add_detail(
				p, "PauldronSpike1",
				LowPolyMeshes.curved_horn("boss_sh_spike", 0.42, 0.09, 0.018, Vector3(-0.10, 0.0, 0.0), 3, 5),
				crown_mat, Vector3(-0.14, 0.26, 0.0), Vector3(0.0, 0.0, 26.0)
			)
			LowPolyMeshes.add_detail(
				p, "PauldronSpike2",
				LowPolyMeshes.curved_horn("boss_sh_spike_s", 0.28, 0.065, 0.015, Vector3(-0.08, 0.0, 0.0), 2, 4),
				crown_mat, Vector3(0.08, 0.28, -0.18), Vector3(-14.0, 0.0, 12.0)
			)

		var leg: MeshInstance3D = visual.get_node_or_null("LegPivot%s/Leg%s" % [side, side]) as MeshInstance3D
		if leg:
			LowPolyMeshes.swap_mesh(
				leg,
				LowPolyMeshes.beveled_block("boss_leg", Vector3(0.46, 0.86, 0.50), 0.07, Vector2(1.06, 1.04), Vector2(0.84, 0.88))
			)
			LowPolyMeshes.add_detail(
				leg, "KneePlate",
				LowPolyMeshes.crystal("boss_knee", 0.14, 0.24, 4),
				crown_mat, Vector3(0.0, 0.04, -0.24), Vector3(0.0, 0.0, 0.0), Vector3(1.0, 1.0, 0.5)
			)
		var boot: MeshInstance3D = visual.get_node_or_null("LegPivot%s/Boot%s" % [side, side]) as MeshInstance3D
		if boot:
			LowPolyMeshes.swap_mesh(
				boot,
				LowPolyMeshes.beveled_block("boss_boot", Vector3(0.54, 0.24, 0.68), 0.055, Vector2(0.84, 0.82), Vector2(1.08, 1.06))
			)

	# Sweeping tattered royal war-cape
	var cape_mesh: MeshInstance3D = visual.get_node_or_null("CapePivot/CapeMesh") as MeshInstance3D
	if cape_mesh:
		LowPolyMeshes.swap_mesh(
			cape_mesh,
			LowPolyMeshes.cape("boss_cape", 1.18, 1.62, 1.92, 0.08, 0.14, 0.20)
		)

	# Horned obsidian warhelm & jagged 5-spire crown
	var helm: MeshInstance3D = visual.get_node_or_null("HelmMesh") as MeshInstance3D
	if helm:
		LowPolyMeshes.swap_mesh(
			helm,
			LowPolyMeshes.lathe("boss_helm", [
				Vector3(0.30, -0.32, 0.78),
				Vector3(0.38, -0.10, 0.94),
				Vector3(0.40, 0.14, 1.04),
				Vector3(0.32, 0.30, 1.08),
				Vector3(0.0, 0.36, 1.10),
			], 8, 0.96, 1.02, false, true, 0.0, PI / 8.0)
		)
		LowPolyMeshes.add_detail(
			helm, "HelmHornL",
			LowPolyMeshes.curved_horn("boss_helm_horn_l", 0.44, 0.08, 0.015, Vector3(-0.14, 0.0, -0.10), 3, 5),
			obs_dark, Vector3(-0.30, 0.14, 0.0), Vector3(14.0, 0.0, 36.0)
		)
		LowPolyMeshes.add_detail(
			helm, "HelmHornR",
			LowPolyMeshes.curved_horn("boss_helm_horn_r", 0.44, 0.08, 0.015, Vector3(0.14, 0.0, -0.10), 3, 5),
			obs_dark, Vector3(0.30, 0.14, 0.0), Vector3(14.0, 0.0, -36.0)
		)

	var eye: MeshInstance3D = visual.get_node_or_null("EyeVisor") as MeshInstance3D
	if eye:
		LowPolyMeshes.swap_mesh(eye, LowPolyMeshes.beveled_block("boss_visor", Vector3(0.48, 0.11, 0.14), 0.025))

	var crown_base: MeshInstance3D = visual.get_node_or_null("CrownBase") as MeshInstance3D
	if crown_base:
		LowPolyMeshes.swap_mesh(
			crown_base,
			LowPolyMeshes.lathe("boss_crown_base", [
				Vector3(0.39, -0.09, 0.88),
				Vector3(0.45, 0.09, 1.08),
			], 8, 1.02, 0.96, true, true, 0.0, PI / 8.0)
		)
	for sp_name in ["CrownSpireL", "CrownSpireC", "CrownSpireR"]:
		var sp: MeshInstance3D = visual.get_node_or_null(sp_name) as MeshInstance3D
		if sp:
			LowPolyMeshes.swap_mesh(sp, LowPolyMeshes.crystal("boss_spire", 0.09, 0.50, 4))

	# Molten heart crystal
	var core: MeshInstance3D = visual.get_node_or_null("CoreMesh") as MeshInstance3D
	if core:
		LowPolyMeshes.swap_mesh(core, LowPolyMeshes.crystal("boss_core", 0.34, 0.68, 6))

	# Colossal runic greatsword
	var w_pivot: Node3D = visual.get_node_or_null("WeaponPivot") as Node3D
	if w_pivot:
		var r_arm: MeshInstance3D = w_pivot.get_node_or_null("RightArmMesh") as MeshInstance3D
		if r_arm:
			LowPolyMeshes.swap_mesh(
				r_arm,
				LowPolyMeshes.beveled_block("boss_arm", Vector3(0.38, 0.38, 0.88), 0.06, Vector2(1.0, 1.0), Vector2(0.86, 0.95))
			)
		var guard: MeshInstance3D = w_pivot.get_node_or_null("CrossguardMesh") as MeshInstance3D
		if guard:
			LowPolyMeshes.swap_mesh(
				guard,
				LowPolyMeshes.beveled_block("boss_guard", Vector3(0.96, 0.20, 0.24), 0.05, Vector2(1.06, 0.9), Vector2(0.86, 1.0))
			)
			LowPolyMeshes.add_detail(
				guard, "GuardSpireL",
				LowPolyMeshes.curved_horn("boss_guard_wing", 0.32, 0.075, 0.02, Vector3(0.0, 0.0, -0.10), 2, 4),
				crown_mat, Vector3(-0.42, 0.0, 0.0), Vector3(0.0, 0.0, 78.0)
			)
			LowPolyMeshes.add_detail(
				guard, "GuardSpireR",
				LowPolyMeshes.curved_horn("boss_guard_wing", 0.32, 0.075, 0.02, Vector3(0.0, 0.0, -0.10), 2, 4),
				crown_mat, Vector3(0.42, 0.0, 0.0), Vector3(0.0, 0.0, -78.0)
			)
		var blade: MeshInstance3D = w_pivot.get_node_or_null("BladeMesh") as MeshInstance3D
		if blade:
			LowPolyMeshes.swap_mesh(
				blade,
				LowPolyMeshes.sword_blade("boss_greatsword", 2.48, 0.34, 0.13, 0.24, 0.0, 1.16)
			)


static func upgrade_projectile(proj: Node3D) -> void:
	var vis: MeshInstance3D = proj.get_node_or_null("Visual") as MeshInstance3D
	if vis == null:
		return
	LowPolyMeshes.swap_mesh(vis, LowPolyMeshes.crystal("proj_crystal", 0.20, 0.56, 5))
	vis.rotation_degrees = Vector3(90.0, 0.0, 0.0)


static func upgrade_hazard_orb(orb: Node3D) -> void:
	var vis: MeshInstance3D = orb.get_node_or_null("Visual") as MeshInstance3D
	if vis == null:
		return
	var mat: StandardMaterial3D = LowPolyMeshes.swap_mesh(vis, LowPolyMeshes.crystal("hazard_crystal", 0.56, 1.16, 6))
	var ring_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.24, 0.16, 0.22, 1.0), 0.72, 0.32, Color(0.95, 0.18, 0.20, 1.0), 0.55
	)
	LowPolyMeshes.add_detail(
		vis, "OrbitBand",
		LowPolyMeshes.lathe("hazard_band", [
			Vector3(0.66, -0.07, 0.85),
			Vector3(0.72, 0.0, 1.06),
			Vector3(0.66, 0.07, 0.90),
		], 8),
		ring_mat, Vector3.ZERO, Vector3(24.0, 0.0, 18.0)
	)
	if mat == null:
		pass
