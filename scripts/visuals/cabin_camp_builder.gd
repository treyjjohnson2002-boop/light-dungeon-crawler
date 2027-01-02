class_name CabinCampBuilder
extends RefCounted
## Builds the expanded Sanctuary Camp surrounding the Home Cabin:
## 1. Rich background scenery (ring of craggy cliffs, dense forest, stone ruins,
##    distant smoking Castle of Elderguard & the 4 glowing Boss Fortresses).
## 2. Luminous Magical Barrier dome + 12 Runic Ward-Stone Pylons enclosing the
##    over-doubled walkable yard & refugee sanctuary.
## 3. Six distinct animated 3D Refugee NPCs actively performing camp tasks
##    (chopping firewood, stirring cauldron, channeling the barrier ward,
##    hammering at camp anvil, repairing a supply cart, and patrolling with a lantern)
##    with refugee tents, campfires, supplies, colliders, and talk interactables.


static func _make_rect(cx: float, cz: float, w: float, d: float) -> Rect2:
	return Rect2(cx - w * 0.5, cz - d * 0.5, w, d)


static func build_background_scenery(parent: Node3D) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "SanctuaryBackgroundVista"
	parent.add_child(root)

	var cliff_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.24, 0.23, 0.29, 1.0), 0.35, 0.04, 0.88, 1.1)
	var ruin_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.42, 0.40, 0.44, 1.0), 0.45, 0.05, 0.84, 1.2)
	var trunk_mat: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.36, 0.23, 0.14, 1.0), 0.90, 0.0, 0.82, 0.6)
	var pine_dark_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.18, 0.42, 0.22, 1.0), 0.0, 0.72)
	var pine_mid_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.26, 0.56, 0.25, 1.0), 0.0, 0.68)
	var blossom_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.92, 0.46, 0.64, 1.0), 0.0, 0.64)

	# 1. Outer Ring of Organic Sculpted Craggy Cliffs & Mountain Ridges (radius 46m..70m)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 61024
	for ci in range(24):
		var ang: float = float(ci) * (TAU / 24.0) + rng.randf_range(-0.09, 0.09)
		var dist: float = rng.randf_range(49.0, 68.0)
		var cx: float = cos(ang) * dist
		var cz: float = 2.0 + sin(ang) * dist
		var cw: float = rng.randf_range(11.0, 20.0)
		var ch: float = rng.randf_range(10.0, 22.0)
		var cd: float = rng.randf_range(9.0, 16.0)
		LowPolyMeshes.add_detail(
			root, "CliffRidge_%d" % ci,
			LowPolyMeshes.organic_rock("bg_cliff_org_%d" % (ci % 6), Vector3(cw, ch, cd), 200 + (ci % 6) * 19, 0.28, 10, 16, true),
			cliff_mat, Vector3(cx, ch * 0.38, cz), Vector3(rng.randf_range(-8.0, 8.0), rad_to_deg(-ang) + rng.randf_range(-28.0, 28.0), rng.randf_range(-9.0, 9.0))
		)

	# 2. Dense Forest Ring Outside the Magical Barrier (radius 35m..49m)
	var trunk_m: ArrayMesh = LowPolyMeshes.lathe("bg_pine_tr", [Vector3(0.38, 0.0, 0.8), Vector3(0.22, 3.0, 1.0)], 7)
	var tier1_m: ArrayMesh = LowPolyMeshes.lathe("bg_pine_t1", [Vector3(2.4, 0.0, 0.86), Vector3(0.0, 3.8, 1.05)], 7)
	var tier2_m: ArrayMesh = LowPolyMeshes.lathe("bg_pine_t2", [Vector3(1.85, 0.0, 0.88), Vector3(0.0, 3.4, 1.06)], 7)
	var tier3_m: ArrayMesh = LowPolyMeshes.lathe("bg_pine_t3", [Vector3(1.25, 0.0, 0.90), Vector3(0.0, 2.8, 1.08)], 7)

	for ti in range(44):
		var ang: float = float(ti) * (TAU / 44.0) + rng.randf_range(-0.05, 0.05)
		var dist: float = rng.randf_range(35.5, 48.5)
		var tx: float = cos(ang) * dist
		var tz: float = 2.0 + sin(ang) * dist
		var t_node: Node3D = Node3D.new()
		t_node.position = Vector3(tx, 0.0, tz)
		var sc: float = rng.randf_range(0.95, 1.55)
		t_node.scale = Vector3.ONE * sc
		root.add_child(t_node)
		LowPolyMeshes.add_detail(t_node, "Tr", trunk_m, trunk_mat, Vector3.ZERO)
		var fmat: StandardMaterial3D = blossom_mat if (ti % 7 == 0) else (pine_dark_mat if (ti % 2 == 0) else pine_mid_mat)
		LowPolyMeshes.add_detail(t_node, "T1", tier1_m, fmat, Vector3(0.0, 2.2, 0.0))
		LowPolyMeshes.add_detail(t_node, "T2", tier2_m, fmat, Vector3(0.0, 4.3, 0.0))
		LowPolyMeshes.add_detail(t_node, "T3", tier3_m, fmat, Vector3(0.0, 6.2, 0.0))

	# 3. Ancient Crumbling Stone Ruins & Broken Aqueduct Arches outside the camp
	var ruin_spots: Array = [
		{"pos": Vector3(-36.5, 0.0, 18.0), "yaw": 34.0},
		{"pos": Vector3(36.0, 0.0, 15.0), "yaw": -28.0},
		{"pos": Vector3(-28.0, 0.0, -34.0), "yaw": 12.0},
		{"pos": Vector3(30.0, 0.0, -32.0), "yaw": -18.0},
	]
	for ri in range(ruin_spots.size()):
		var rs: Dictionary = ruin_spots[ri]
		var rn: Node3D = Node3D.new()
		rn.position = rs["pos"]
		rn.rotation_degrees = Vector3(0.0, float(rs["yaw"]), 0.0)
		root.add_child(rn)
		LowPolyMeshes.add_detail(rn, "ColL", LowPolyMeshes.beveled_block("bg_rc", Vector3(1.1, 5.4, 1.1), 0.10), ruin_mat, Vector3(-2.4, 2.7, 0.0))
		LowPolyMeshes.add_detail(rn, "ColR", LowPolyMeshes.beveled_block("bg_rc2", Vector3(1.1, 3.8, 1.1), 0.10), ruin_mat, Vector3(2.4, 1.9, 0.0), Vector3(0.0, 0.0, -8.0))
		LowPolyMeshes.add_detail(rn, "Lintel", LowPolyMeshes.beveled_block("bg_rl", Vector3(3.4, 0.85, 1.2), 0.08), ruin_mat, Vector3(-0.9, 5.4, 0.0), Vector3(0.0, 0.0, -6.0))

	# 4. Distant Silhouettes of the 4 Glowing Boss Fortresses looming on the far horizon!
	var distant_forts: Array = [
		{"name": "FarFrostpeak", "pos": Vector3(-42.0, 0.0, -54.0), "col": Color(0.44, 0.94, 1.0, 1.0), "base": Color(0.20, 0.34, 0.48, 1.0), "h": 24.0},
		{"name": "FarVoidCitadel", "pos": Vector3(-6.0, 0.0, -62.0), "col": Color(0.84, 0.34, 1.0, 1.0), "base": Color(0.18, 0.12, 0.28, 1.0), "h": 30.0},
		{"name": "FarCrucible", "pos": Vector3(38.0, 0.0, -54.0), "col": Color(1.0, 0.42, 0.12, 1.0), "base": Color(0.24, 0.16, 0.16, 1.0), "h": 26.0},
		{"name": "FarBriar", "pos": Vector3(56.0, 0.0, 4.0), "col": Color(0.32, 0.98, 0.44, 1.0), "base": Color(0.18, 0.28, 0.20, 1.0), "h": 22.0},
		{"name": "FarRuinedCastle", "pos": Vector3(-34.0, 0.0, 62.0), "col": Color(1.0, 0.56, 0.22, 1.0), "base": Color(0.28, 0.25, 0.30, 1.0), "h": 18.0},
	]
	for df in distant_forts:
		var fn: Node3D = Node3D.new()
		fn.name = str(df["name"])
		fn.position = df["pos"]
		root.add_child(fn)
		var fh: float = float(df["h"])
		var bmat: StandardMaterial3D = LowPolyMeshes.make_mat(df["base"], 0.15, 0.72)
		var gcol: Color = df["col"]
		var gmat: StandardMaterial3D = LowPolyMeshes.make_mat(gcol, 0.08, 0.2, gcol, 3.0)
		LowPolyMeshes.add_detail(fn, "Base", LowPolyMeshes.beveled_block("bg_fb_%s" % str(df["name"]), Vector3(9.5, fh * 0.55, 8.5), 0.3), bmat, Vector3(0.0, fh * 0.275, 0.0))
		LowPolyMeshes.add_detail(fn, "Spire", LowPolyMeshes.crystal("bg_fs_%s" % str(df["name"]), 2.8, fh * 0.65, 6), bmat, Vector3(0.0, fh * 0.75, 0.0))
		LowPolyMeshes.add_detail(fn, "Core", LowPolyMeshes.crystal("bg_fc_%s" % str(df["name"]), 1.1, 4.2, 6), gmat, Vector3(0.0, fh * 1.08, 0.0))
		# Soft vertical sky beacon
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 2.0
		cyl.bottom_radius = 0.5
		cyl.height = 36.0
		var bcm: StandardMaterial3D = StandardMaterial3D.new()
		bcm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		bcm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bcm.albedo_color = Color(gcol.r, gcol.g, gcol.b, 0.15)
		var bmi: MeshInstance3D = MeshInstance3D.new()
		bmi.mesh = cyl
		bmi.material_override = bcm
		bmi.position = Vector3(0.0, fh + 16.0, 0.0)
		fn.add_child(bmi)

	return root


static func build_magical_barrier(parent: Node3D, center: Vector3 = Vector3(0.0, 0.0, 2.0), radius: float = 31.8) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "SanctuaryMagicalBarrier"
	root.position = center
	parent.add_child(root)

	var stone_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.32, 0.34, 0.42, 1.0), 0.65, 0.10, 0.80, 1.2)
	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.92, 0.76, 0.30, 1.0), 1.5, 0.75, 0.30, 0.6)
	var rune_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.40, 0.92, 1.0, 1.0), 0.10, 0.16, Color(0.32, 0.86, 1.0, 1.0), 3.4)

	# Translucent shimmering arcane shield material (visible from both inside & outside!)
	var shield_mat: StandardMaterial3D = StandardMaterial3D.new()
	shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shield_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	shield_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	shield_mat.albedo_color = Color(0.34, 0.84, 1.0, 0.10)

	var ribbon_mat: StandardMaterial3D = StandardMaterial3D.new()
	ribbon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ribbon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ribbon_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	ribbon_mat.albedo_color = Color(0.56, 0.96, 1.0, 0.46)

	var pylon_count: int = 12
	var ward_crystals: Array = []
	var colliders: Array = []
	var pylon_m: ArrayMesh = LowPolyMeshes.lathe("mb_pylon", [
		Vector3(0.74, 0.0, 0.82),
		Vector3(0.56, 1.8, 0.96),
		Vector3(0.46, 3.6, 1.02),
		Vector3(0.62, 4.1, 1.08),
		Vector3(0.32, 4.5, 1.02),
	], 6)
	var crys_m: ArrayMesh = LowPolyMeshes.crystal("mb_ward_crys", 0.30, 1.05, 6)

	var seg_len: float = 2.0 * radius * sin(PI / float(pylon_count))
	var wall_h: float = 11.4
	var wall_panel_m: BoxMesh = BoxMesh.new()
	wall_panel_m.size = Vector3(seg_len, wall_h, 0.08)
	var ribbon_m: BoxMesh = BoxMesh.new()
	ribbon_m.size = Vector3(seg_len, 0.24, 0.14)

	for i in range(pylon_count):
		var a0: float = float(i) * (TAU / float(pylon_count))
		var a1: float = float((i + 1) % pylon_count) * (TAU / float(pylon_count))
		var p0: Vector3 = Vector3(cos(a0) * radius, 0.0, sin(a0) * radius)
		var p1: Vector3 = Vector3(cos(a1) * radius, 0.0, sin(a1) * radius)

		# Ward-Stone Obelisk Pylon
		var p_node: Node3D = Node3D.new()
		p_node.name = "WardPylon_%d" % i
		p_node.position = p0
		p_node.rotation.y = -a0
		root.add_child(p_node)
		LowPolyMeshes.add_detail(p_node, "Body", pylon_m, stone_mat, Vector3.ZERO)
		LowPolyMeshes.add_detail(p_node, "GoldBand", LowPolyMeshes.lathe("mb_gband", [Vector3(0.64, 3.7, 1.0), Vector3(0.64, 4.0, 1.0)], 6), gold_mat, Vector3.ZERO)
		LowPolyMeshes.add_detail(p_node, "RuneBand", LowPolyMeshes.lathe("mb_rband", [Vector3(0.58, 2.2, 1.0), Vector3(0.58, 2.48, 1.0)], 6), rune_mat, Vector3.ZERO)
		var wc: MeshInstance3D = LowPolyMeshes.add_detail(p_node, "WardCrystal", crys_m, rune_mat, Vector3(0.0, 5.45, 0.0))
		if wc:
			ward_crystals.append(wc)
		colliders.append(_make_rect(center.x + p0.x, center.z + p0.z, 1.5, 1.5))

		# Translucent Barrier Wall Curtain & Energy Ribbons spanning between adjacent pylons
		var mid: Vector3 = (p0 + p1) * 0.5
		var seg_ang: float = atan2(p1.z - p0.z, p1.x - p0.x)
		var seg_holder: Node3D = Node3D.new()
		seg_holder.position = mid
		seg_holder.rotation.y = -seg_ang
		root.add_child(seg_holder)

		var wmi: MeshInstance3D = MeshInstance3D.new()
		wmi.mesh = wall_panel_m
		wmi.material_override = shield_mat
		wmi.position = Vector3(0.0, wall_h * 0.5, 0.0)
		seg_holder.add_child(wmi)

		for ry in [1.1, 6.0, wall_h - 0.15]:
			var rmi: MeshInstance3D = MeshInstance3D.new()
			rmi.mesh = ribbon_m
			rmi.material_override = ribbon_mat
			rmi.position = Vector3(0.0, float(ry), 0.0)
			seg_holder.add_child(rmi)

	# Translucent Overhead Arcane Barrier Dome Canopy curving HIGH above the entire cabin,
	# cupola spire (12.2m), and all wings so it NEVER clips or cuts into any roof!
	var dome_mesh: SphereMesh = SphereMesh.new()
	dome_mesh.radius = radius * 1.01
	dome_mesh.height = radius * 1.52
	dome_mesh.radial_segments = 48
	dome_mesh.rings = 20
	dome_mesh.is_hemisphere = true
	var dome_mi: MeshInstance3D = MeshInstance3D.new()
	dome_mi.name = "BarrierDomeShell"
	dome_mi.mesh = dome_mesh
	dome_mi.material_override = shield_mat
	dome_mi.position = Vector3(0.0, wall_h - 0.15, 0.0)
	root.add_child(dome_mi)

	# Floating rotating overhead Sanctuary Glyph Crown Ring at the high apex of the dome
	var crown_ring: Node3D = Node3D.new()
	crown_ring.name = "BarrierCrownRing"
	crown_ring.position = Vector3(0.0, wall_h + radius * 0.68, 0.0)
	root.add_child(crown_ring)
	var arc_m: BoxMesh = BoxMesh.new()
	arc_m.size = Vector3(3.4, 0.34, 0.34)
	for ri in range(12):
		var ra: float = float(ri) * (TAU / 12.0)
		var ami: MeshInstance3D = MeshInstance3D.new()
		ami.mesh = arc_m
		ami.material_override = ribbon_mat
		ami.position = Vector3(cos(ra) * 9.5, 0.0, sin(ra) * 9.5)
		ami.rotation.y = -ra + PI * 0.5
		crown_ring.add_child(ami)

	return {
		"root": root,
		"shield_mat": shield_mat,
		"ribbon_mat": ribbon_mat,
		"ward_crystals": ward_crystals,
		"crown_ring": crown_ring,
		"colliders": colliders,
	}


static func _build_refugee_npc(
	parent: Node3D,
	npc_name: String,
	pos: Vector3,
	yaw_deg: float,
	tunic_col: Color,
	cloak_col: Color,
	skin_col: Color,
	hair_col: Color,
	tool_kind: String
) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "Refugee_%s" % npc_name
	root.position = pos
	root.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	parent.add_child(root)

	var tunic_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", tunic_col, 1.4, 0.02, 0.85, 0.7)
	var cloak_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", cloak_col, 1.4, 0.02, 0.88, 0.7)
	var skin_mat: StandardMaterial3D = LowPolyMeshes.make_mat(skin_col, 0.02, 0.68)
	var hair_mat: StandardMaterial3D = LowPolyMeshes.make_mat(hair_col, 0.05, 0.72)
	var boot_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.16, 0.11, 1.0), 0.04, 0.82)
	var wood_mat: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.42, 0.26, 0.15, 1.0), 1.0, 0.04, 0.80, 0.9)
	var steel_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.72, 0.76, 0.84, 1.0), 0.78, 0.28)
	var eye_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.08, 0.08, 0.12, 1.0), 0.0, 0.3)

	var leg_l: Node3D = Node3D.new()
	leg_l.position = Vector3(-0.14, 0.72, 0.0)
	root.add_child(leg_l)
	LowPolyMeshes.add_detail(leg_l, "Leg", LowPolyMeshes.beveled_block("ref_leg", Vector3(0.18, 0.72, 0.20), 0.03), boot_mat, Vector3(0.0, -0.36, 0.0))

	var leg_r: Node3D = Node3D.new()
	leg_r.position = Vector3(0.14, 0.72, 0.0)
	root.add_child(leg_r)
	LowPolyMeshes.add_detail(leg_r, "Leg", LowPolyMeshes.beveled_block("ref_leg", Vector3(0.18, 0.72, 0.20), 0.03), boot_mat, Vector3(0.0, -0.36, 0.0))

	var torso: Node3D = Node3D.new()
	torso.position = Vector3(0.0, 0.74, 0.0)
	root.add_child(torso)
	LowPolyMeshes.add_detail(torso, "Body", LowPolyMeshes.beveled_block("ref_tor", Vector3(0.48, 0.68, 0.32), 0.06), tunic_mat, Vector3(0.0, 0.34, 0.0))
	LowPolyMeshes.add_detail(torso, "Cloak", LowPolyMeshes.beveled_block("ref_clk", Vector3(0.52, 0.78, 0.08), 0.02), cloak_mat, Vector3(0.0, 0.26, -0.18), Vector3(-6.0, 0.0, 0.0))

	var head: Node3D = Node3D.new()
	head.position = Vector3(0.0, 0.86, 0.0)
	torso.add_child(head)
	LowPolyMeshes.add_detail(head, "Skull", LowPolyMeshes.sculpted_sphere("ref_hd", 0.20, 0.22, 0.21, 8, 12), skin_mat, Vector3.ZERO)
	LowPolyMeshes.add_detail(head, "Hair", LowPolyMeshes.sculpted_sphere("ref_hr", 0.215, 0.16, 0.22, 8, 12), hair_mat, Vector3(0.0, 0.08, -0.02))
	LowPolyMeshes.add_detail(head, "EyeL", LowPolyMeshes.sculpted_sphere("ref_ey", 0.025, 0.025, 0.02, 6, 8), eye_mat, Vector3(-0.07, 0.01, 0.19))
	LowPolyMeshes.add_detail(head, "EyeR", LowPolyMeshes.sculpted_sphere("ref_ey", 0.025, 0.025, 0.02, 6, 8), eye_mat, Vector3(0.07, 0.01, 0.19))

	var arm_l: Node3D = Node3D.new()
	arm_l.position = Vector3(-0.32, 0.60, 0.0)
	torso.add_child(arm_l)
	LowPolyMeshes.add_detail(arm_l, "Arm", LowPolyMeshes.beveled_block("ref_arm", Vector3(0.14, 0.52, 0.14), 0.03), tunic_mat, Vector3(0.0, -0.24, 0.0))

	var arm_r: Node3D = Node3D.new()
	arm_r.position = Vector3(0.32, 0.60, 0.0)
	torso.add_child(arm_r)
	LowPolyMeshes.add_detail(arm_r, "Arm", LowPolyMeshes.beveled_block("ref_arm", Vector3(0.14, 0.52, 0.14), 0.03), tunic_mat, Vector3(0.0, -0.24, 0.0))

	# Held tool per camp role
	match tool_kind:
		"axe":
			LowPolyMeshes.add_detail(arm_r, "Haft", LowPolyMeshes.beveled_block("ref_axh", Vector3(0.06, 0.85, 0.06), 0.01), wood_mat, Vector3(0.0, -0.45, 0.35), Vector3(82.0, 0.0, 0.0))
			LowPolyMeshes.add_detail(arm_r, "Blade", LowPolyMeshes.beveled_block("ref_axb", Vector3(0.05, 0.28, 0.24), 0.02), steel_mat, Vector3(0.0, -0.52, 0.72), Vector3(82.0, 0.0, 0.0))
		"hammer":
			LowPolyMeshes.add_detail(arm_r, "Haft", LowPolyMeshes.beveled_block("ref_hmh", Vector3(0.05, 0.52, 0.05), 0.01), wood_mat, Vector3(0.0, -0.45, 0.22), Vector3(84.0, 0.0, 0.0))
			LowPolyMeshes.add_detail(arm_r, "Head", LowPolyMeshes.beveled_block("ref_hmb", Vector3(0.14, 0.14, 0.24), 0.02), steel_mat, Vector3(0.0, -0.46, 0.44))
		"ladle":
			LowPolyMeshes.add_detail(arm_r, "Stick", LowPolyMeshes.beveled_block("ref_ld", Vector3(0.05, 0.95, 0.05), 0.01), wood_mat, Vector3(0.0, -0.52, 0.42), Vector3(45.0, 0.0, 0.0))
		"staff":
			var glow_m: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.42, 0.94, 1.0, 1.0), 0.1, 0.15, Color(0.36, 0.90, 1.0, 1.0), 3.4)
			LowPolyMeshes.add_detail(arm_r, "Staff", LowPolyMeshes.beveled_block("ref_st", Vector3(0.06, 1.65, 0.06), 0.01), wood_mat, Vector3(0.0, -0.10, 0.18))
			LowPolyMeshes.add_detail(arm_r, "Orb", LowPolyMeshes.crystal("ref_so", 0.12, 0.30, 6), glow_m, Vector3(0.0, 0.80, 0.18))
		"lantern_spear":
			var lan_m: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.86, 0.42, 1.0), 0.0, 0.2, Color(1.0, 0.72, 0.22, 1.0), 3.4)
			LowPolyMeshes.add_detail(arm_l, "Lantern", LowPolyMeshes.crystal("ref_lan", 0.11, 0.26, 6), lan_m, Vector3(0.0, -0.56, 0.16))
			LowPolyMeshes.add_detail(arm_r, "Spear", LowPolyMeshes.beveled_block("ref_sp", Vector3(0.05, 2.05, 0.05), 0.01), wood_mat, Vector3(0.0, 0.18, 0.16))
			LowPolyMeshes.add_detail(arm_r, "Tip", LowPolyMeshes.crystal("ref_spt", 0.08, 0.28, 4), steel_mat, Vector3(0.0, 1.25, 0.16))

	var lbl: Label3D = Label3D.new()
	lbl.position = Vector3(0.0, 2.15, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 20
	lbl.outline_size = 5
	lbl.text = npc_name
	lbl.modulate = Color(0.95, 0.90, 0.72, 0.92)
	root.add_child(lbl)

	return {
		"root": root,
		"torso": torso,
		"head": head,
		"arm_l": arm_l,
		"arm_r": arm_r,
		"leg_l": leg_l,
		"leg_r": leg_r,
		"base_pos": pos,
	}


static func _build_camp_tent(parent: Node3D, tname: String, pos: Vector3, yaw_deg: float, canvas_col: Color) -> Rect2:
	var root: Node3D = Node3D.new()
	root.name = tname
	root.position = pos
	root.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	parent.add_child(root)
	var tent_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", canvas_col, 1.2, 0.02, 0.88, 0.8)
	var pole_mat: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.36, 0.22, 0.13, 1.0), 1.0, 0.04, 0.82, 0.9)
	LowPolyMeshes.add_detail(root, "SlopeL", LowPolyMeshes.beveled_block("camp_tsl", Vector3(2.5, 0.10, 3.2), 0.02), tent_mat, Vector3(-0.92, 1.05, 0.0), Vector3(0.0, 0.0, 48.0))
	LowPolyMeshes.add_detail(root, "SlopeR", LowPolyMeshes.beveled_block("camp_tsr", Vector3(2.5, 0.10, 3.2), 0.02), tent_mat, Vector3(0.92, 1.05, 0.0), Vector3(0.0, 0.0, -48.0))
	LowPolyMeshes.add_detail(root, "Back", LowPolyMeshes.beveled_block("camp_tbk", Vector3(3.1, 1.9, 0.10), 0.02, Vector2(0.08, 1.0), Vector2(1.0, 1.0)), tent_mat, Vector3(0.0, 0.95, -1.55))
	LowPolyMeshes.add_detail(root, "Ridge", LowPolyMeshes.beveled_block("camp_trdg", Vector3(0.10, 0.10, 3.5), 0.01), pole_mat, Vector3(0.0, 2.02, 0.0))
	for pz in [-1.62, 1.62]:
		LowPolyMeshes.add_detail(root, "Pole_%s" % str(pz), LowPolyMeshes.beveled_block("camp_tpl", Vector3(0.10, 2.15, 0.10), 0.01), pole_mat, Vector3(0.0, 1.07, pz))
	return _make_rect(pos.x, pos.z, 3.4, 3.4)


static func build_refugee_camp(parent: Node3D) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "RefugeeSanctuaryCamp"
	parent.add_child(root)

	var wood_mat: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.42, 0.25, 0.14, 1.0), 0.9, 0.04, 0.82, 1.0)
	var stone_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.36, 0.35, 0.38, 1.0), 0.7, 0.06, 0.86, 1.1)
	var iron_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.22, 0.23, 0.28, 1.0), 0.78, 0.36)
	var ember_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.44, 0.12, 1.0), 0.0, 0.2, Color(1.0, 0.38, 0.08, 1.0), 3.4)
	var soup_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.86, 0.56, 0.20, 1.0), 0.05, 0.35, Color(0.92, 0.50, 0.12, 1.0), 0.8)

	var colliders: Array = []
	var interactables: Array = []
	var workers: Array = []

	# Refugee Tents pitched around the expanded camp perimeter
	colliders.append(_build_camp_tent(root, "RefugeeTent_W", Vector3(-21.5, 0.0, 14.5), 42.0, Color(0.68, 0.56, 0.40, 1.0)))
	colliders.append(_build_camp_tent(root, "RefugeeTent_E", Vector3(21.0, 0.0, 8.5), -35.0, Color(0.56, 0.42, 0.32, 1.0)))
	colliders.append(_build_camp_tent(root, "RefugeeTent_NE", Vector3(20.0, 0.0, -14.5), -140.0, Color(0.42, 0.52, 0.44, 1.0)))
	colliders.append(_build_camp_tent(root, "RefugeeTent_SW", Vector3(-19.5, 0.0, 26.0), 22.0, Color(0.62, 0.48, 0.36, 1.0)))

	# 1. ALDEN THE WOODCUTTER (West Yard, chopping firewood at a stump)
	var p1: Vector3 = Vector3(-17.2, 0.0, 10.5)
	LowPolyMeshes.add_detail(root, "ChopStump", LowPolyMeshes.lathe("camp_stump", [Vector3(0.46, 0.0, 0.85), Vector3(0.42, 0.68, 1.0)], 8), wood_mat, p1 + Vector3(0.0, 0.0, 0.95))
	for li in range(5):
		LowPolyMeshes.add_detail(root, "FireLog_%d" % li, LowPolyMeshes.beveled_block("camp_log", Vector3(0.95, 0.22, 0.22), 0.03), wood_mat, p1 + Vector3(-1.35, 0.14 + float(li / 2) * 0.22, 0.4 + float(li % 2) * 0.26))
	var w1: Dictionary = _build_refugee_npc(root, "Alden (Woodcutter)", p1, 0.0, Color(0.48, 0.34, 0.22, 1.0), Color(0.28, 0.42, 0.24, 1.0), Color(0.88, 0.70, 0.56, 1.0), Color(0.32, 0.20, 0.12, 1.0), "axe")
	w1["task"] = "chop"
	w1["phase"] = 0.0
	workers.append(w1)
	colliders.append(_make_rect(p1.x, p1.z + 0.5, 1.8, 2.0))
	interactables.append({
		"id": "refugee_alden", "pos": p1 + Vector3(0.0, 1.2, 0.0), "radius": 3.0, "kind": "refugee_talk",
		"title": "Alden — Elderguard Refugee",
		"prompt": "Speak with Alden",
		"body": "We barely made it out of Elderguard before the castle towers fell. Your cabin's ward-barrier saved our lives—least I can do is keep the hearths stocked with firewood!",
	})

	# 2. MAREN THE CAMP COOK (East Yard, stirring cauldron over stone firepit)
	var p2: Vector3 = Vector3(16.8, 0.0, 11.2)
	var caul_p: Vector3 = p2 + Vector3(0.0, 0.0, 1.05)
	LowPolyMeshes.add_detail(root, "CookFireBase", LowPolyMeshes.lathe("camp_cfire", [Vector3(0.76, 0.0, 0.85), Vector3(0.62, 0.24, 1.0)], 8), stone_mat, caul_p)
	LowPolyMeshes.add_detail(root, "CookEmbers", LowPolyMeshes.sculpted_sphere("camp_cemb", 0.44, 0.22, 0.44, 6, 10), ember_mat, caul_p + Vector3(0.0, 0.22, 0.0))
	LowPolyMeshes.add_detail(root, "Cauldron", LowPolyMeshes.lathe("camp_caul", [Vector3(0.42, 0.36, 0.85), Vector3(0.56, 0.72, 1.0), Vector3(0.46, 0.98, 1.06)], 10), iron_mat, caul_p)
	LowPolyMeshes.add_detail(root, "CauldronSoup", LowPolyMeshes.lathe("camp_soup", [Vector3(0.42, 0.92, 1.0), Vector3(0.0, 0.94, 1.0)], 8), soup_mat, caul_p)
	var w2: Dictionary = _build_refugee_npc(root, "Maren (Camp Cook)", p2, 0.0, Color(0.68, 0.36, 0.26, 1.0), Color(0.84, 0.78, 0.66, 1.0), Color(0.92, 0.76, 0.64, 1.0), Color(0.54, 0.28, 0.16, 1.0), "ladle")
	w2["task"] = "stir"
	w2["phase"] = 1.4
	workers.append(w2)
	colliders.append(_make_rect(caul_p.x, caul_p.z, 1.7, 1.7))
	interactables.append({
		"id": "refugee_maren", "pos": p2 + Vector3(0.0, 1.2, 0.0), "radius": 3.0, "kind": "refugee_talk",
		"title": "Maren — Camp Cook",
		"prompt": "Speak with Maren",
		"body": "Hot root stew for everyone who made it inside the barrier! Grab a bowl before you step through that eerie dungeon portal out west.",
	})

	# 3. TORIN THE BARRIER MAGE (West Perimeter, channeling mana into Ward-Stone!)
	var p3: Vector3 = Vector3(-25.5, 0.0, 3.8)
	var w3: Dictionary = _build_refugee_npc(root, "Torin (Barrier Mage)", p3, -90.0, Color(0.24, 0.36, 0.72, 1.0), Color(0.18, 0.24, 0.56, 1.0), Color(0.86, 0.74, 0.66, 1.0), Color(0.82, 0.85, 0.92, 1.0), "staff")
	w3["task"] = "channel"
	w3["phase"] = 0.7
	workers.append(w3)
	colliders.append(_make_rect(p3.x, p3.z, 1.2, 1.2))
	interactables.append({
		"id": "refugee_torin", "pos": p3 + Vector3(0.0, 1.2, 0.0), "radius": 3.2, "kind": "refugee_talk",
		"title": "Torin — Barrier Keeper",
		"prompt": "Speak with Torin",
		"body": "The twelve Ward-Stones hold the dome against the fortresses beyond the trees. Every boss you defeat weakens the pressure on our shield!",
	})

	# 4. BRAMWELL THE TINKER (SE Camp, hammering metal on camp anvil)
	var p4: Vector3 = Vector3(19.2, 0.0, 20.5)
	var anv_p: Vector3 = p4 + Vector3(0.0, 0.0, 0.95)
	LowPolyMeshes.add_detail(root, "CampAnvilBase", LowPolyMeshes.beveled_block("camp_ab", Vector3(0.55, 0.58, 0.55), 0.04), wood_mat, anv_p + Vector3(0.0, 0.29, 0.0))
	LowPolyMeshes.add_detail(root, "CampAnvilTop", LowPolyMeshes.beveled_block("camp_at", Vector3(0.46, 0.32, 0.88), 0.04), iron_mat, anv_p + Vector3(0.0, 0.74, 0.0))
	LowPolyMeshes.add_detail(root, "CampCrate", LowPolyMeshes.beveled_block("camp_cr", Vector3(0.95, 0.85, 0.95), 0.05), wood_mat, p4 + Vector3(1.4, 0.42, 0.2))
	var w4: Dictionary = _build_refugee_npc(root, "Bramwell (Tinker)", p4, 0.0, Color(0.36, 0.30, 0.28, 1.0), Color(0.54, 0.32, 0.16, 1.0), Color(0.76, 0.56, 0.42, 1.0), Color(0.18, 0.16, 0.18, 1.0), "hammer")
	w4["task"] = "hammer"
	w4["phase"] = 2.2
	workers.append(w4)
	colliders.append(_make_rect(anv_p.x, anv_p.z, 1.6, 1.6))
	interactables.append({
		"id": "refugee_bramwell", "pos": p4 + Vector3(0.0, 1.2, 0.0), "radius": 3.0, "kind": "refugee_talk",
		"title": "Bramwell — Camp Tinker",
		"prompt": "Speak with Bramwell",
		"body": "Patching up armor and wagon wheels for the camp. Bring elemental gems back from the dungeons and your cabin Forge will craft weapons twice as strong!",
	})

	# 5. LYRA THE CARPENTER (NE Yard near Trophy Hall East Door, mending a supply cart)
	var p5: Vector3 = Vector3(14.8, 0.0, -11.5)
	var cart_p: Vector3 = p5 + Vector3(1.15, 0.0, 0.0)
	LowPolyMeshes.add_detail(root, "SupplyCartBed", LowPolyMeshes.beveled_block("camp_cart", Vector3(1.45, 0.65, 2.25), 0.05), wood_mat, cart_p + Vector3(0.0, 0.68, 0.0))
	for wx in [-0.78, 0.78]:
		LowPolyMeshes.add_detail(root, "CartWheel_%s" % str(wx), LowPolyMeshes.lathe("camp_wh", [Vector3(0.42, -0.06, 0.9), Vector3(0.42, 0.06, 1.0)], 10), wood_mat, cart_p + Vector3(wx, 0.42, 0.0), Vector3(0.0, 0.0, 90.0))
	var w5: Dictionary = _build_refugee_npc(root, "Lyra (Carpenter)", p5, 90.0, Color(0.32, 0.54, 0.40, 1.0), Color(0.48, 0.36, 0.24, 1.0), Color(0.90, 0.72, 0.58, 1.0), Color(0.84, 0.66, 0.28, 1.0), "hammer")
	w5["task"] = "hammer"
	w5["phase"] = 3.1
	workers.append(w5)
	colliders.append(_make_rect(cart_p.x, cart_p.z, 1.8, 2.5))
	interactables.append({
		"id": "refugee_lyra", "pos": p5 + Vector3(0.0, 1.2, 0.0), "radius": 3.0, "kind": "refugee_talk",
		"title": "Lyra — Carpenter",
		"prompt": "Speak with Lyra",
		"body": "We cut new windows and side doors into the cabin so everyone can keep watch over the yard. Just finishing repairs on this supply wagon!",
	})

	# 6. GIDEON THE SCOUT (South Perimeter, actively patrolling with spear & lantern)
	var p6: Vector3 = Vector3(0.0, 0.0, 27.5)
	var w6: Dictionary = _build_refugee_npc(root, "Gideon (Camp Watch)", p6, 90.0, Color(0.26, 0.38, 0.28, 1.0), Color(0.20, 0.24, 0.20, 1.0), Color(0.84, 0.64, 0.50, 1.0), Color(0.22, 0.16, 0.12, 1.0), "lantern_spear")
	w6["task"] = "patrol"
	w6["phase"] = 0.0
	w6["patrol_min_x"] = -6.5
	w6["patrol_max_x"] = 6.5
	workers.append(w6)
	interactables.append({
		"id": "refugee_gideon", "pos": p6 + Vector3(0.0, 1.2, 0.0), "radius": 3.5, "kind": "refugee_talk",
		"title": "Gideon — Perimeter Watch",
		"prompt": "Speak with Gideon",
		"body": "All quiet along the southern barrier, though the red glow over the ruined castle hasn't faded. Stay sharp if you head into the dungeons!",
	})

	return {
		"root": root,
		"workers": workers,
		"colliders": colliders,
		"interactables": interactables,
	}


static func animate_camp(barrier_info: Dictionary, camp_info: Dictionary, time_s: float, dt: float) -> void:
	# 1. Shimmering Magical Barrier pulse & rotating Ward Crystals / Crown Ring
	if not barrier_info.is_empty():
		var shield_mat: StandardMaterial3D = barrier_info.get("shield_mat", null) as StandardMaterial3D
		if shield_mat:
			shield_mat.albedo_color.a = 0.085 + 0.030 * sin(time_s * 1.8)
		var crown: Node3D = barrier_info.get("crown_ring", null) as Node3D
		if crown and is_instance_valid(crown):
			crown.rotation.y += dt * 0.18
		for wc in barrier_info.get("ward_crystals", []):
			if is_instance_valid(wc) and wc is Node3D:
				(wc as Node3D).rotation.y += dt * 1.15
				(wc as Node3D).position.y = 5.45 + sin(time_s * 2.4 + (wc as Node3D).global_position.x) * 0.14

	# 2. Animated Refugee NPCs performing their camp tasks!
	for w in camp_info.get("workers", []):
		var r_node: Node3D = w.get("root", null) as Node3D
		if r_node == null or not is_instance_valid(r_node):
			continue
		var task: String = str(w.get("task", "idle"))
		var ph: float = float(w.get("phase", 0.0))
		var torso: Node3D = w.get("torso", null) as Node3D
		var arm_r: Node3D = w.get("arm_r", null) as Node3D
		var arm_l: Node3D = w.get("arm_l", null) as Node3D
		var leg_l: Node3D = w.get("leg_l", null) as Node3D
		var leg_r: Node3D = w.get("leg_r", null) as Node3D

		match task:
			"chop":
				var cyc: float = fmod(time_s * 1.35 + ph, 1.0)
				var swing: float = -125.0 * sin(cyc * PI) if cyc < 0.72 else lerpf(-95.0, 28.0, (cyc - 0.72) / 0.28)
				if arm_r:
					arm_r.rotation_degrees.x = swing
				if arm_l:
					arm_l.rotation_degrees.x = swing * 0.82
				if torso:
					torso.rotation_degrees.x = 12.0 * maxf(0.0, sin((cyc - 0.55) * PI))
			"hammer":
				var strike: float = sin(time_s * 4.8 + ph)
				if arm_r:
					arm_r.rotation_degrees.x = -55.0 + strike * 48.0
				if arm_l:
					arm_l.rotation_degrees.x = -28.0
				if torso:
					torso.rotation_degrees.x = 8.0 + strike * 4.0
			"stir":
				var sx: float = sin(time_s * 2.6 + ph)
				var cz: float = cos(time_s * 2.6 + ph)
				if arm_r:
					arm_r.rotation_degrees = Vector3(-42.0 + sx * 12.0, 0.0, cz * 16.0)
				if torso:
					torso.rotation_degrees.y = sx * 6.0
			"channel":
				var pulse: float = sin(time_s * 2.8 + ph)
				if arm_r:
					arm_r.rotation_degrees = Vector3(-86.0 + pulse * 10.0, 0.0, -12.0)
				if arm_l:
					arm_l.rotation_degrees = Vector3(-76.0 - pulse * 10.0, 0.0, 14.0)
				if torso:
					torso.position.y = 0.74 + pulse * 0.03
			"patrol":
				var p_min: float = float(w.get("patrol_min_x", -6.0))
				var p_max: float = float(w.get("patrol_max_x", 6.0))
				var wave: float = sin(time_s * 0.28 + ph)
				var d_wave: float = cos(time_s * 0.28 + ph)
				var bp: Vector3 = w.get("base_pos", Vector3.ZERO)
				r_node.position.x = lerpf(p_min, p_max, 0.5 + 0.5 * wave)
				r_node.rotation_degrees.y = 90.0 if d_wave >= 0.0 else -90.0
				var walk: float = sin(time_s * 5.2) * 26.0
				if leg_l:
					leg_l.rotation_degrees.x = walk
				if leg_r:
					leg_r.rotation_degrees.x = -walk
				if arm_l:
					arm_l.rotation_degrees.x = -38.0 + sin(time_s * 2.6) * 6.0
				if arm_r:
					arm_r.rotation_degrees.x = -12.0 - walk * 0.35
				r_node.position.y = bp.y + absf(sin(time_s * 5.2)) * 0.05
