class_name BossRevampSkeleton
extends RefCounted
## Additive horror/realism pass for the Skeleton boss: vertebrae, extra ribs,
## cracked stained bone, broken teeth, hollow sockets with soul-fire,
## tattered shrouds, chains, rusted crown scraps and drifting wisps.
## Only adds children; never renames or removes the animated pivots.


static func apply(boss: Node3D) -> void:
	if boss == null:
		return
	var visual: Node3D = boss.get_node_or_null("Visual") as Node3D
	if visual == null:
		var v: Variant = boss.get("visual")
		if v is Node3D:
			visual = v as Node3D
	if visual == null:
		return

	var old_bone: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.80, 0.74, 0.58, 1.0), 0.04, 0.86)
	var stain_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.34, 0.27, 0.18, 1.0), 0.02, 0.95)
	var crack_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.05, 0.04, 0.04, 1.0), 0.0, 1.0)
	var void_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.01, 0.01, 0.02, 1.0), 0.0, 1.0)
	var tooth_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.72, 0.66, 0.46, 1.0), 0.02, 0.8)
	var rust_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.42, 0.20, 0.09, 1.0), 0.55, 0.85)
	var chain_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.16, 0.15, 0.15, 1.0), 0.7, 0.55)
	var shroud_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.10, 0.11, 0.13, 1.0), 0.0, 0.95)
	var fire_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.55, 0.95, 1.0, 1.0), 0.0, 0.3, Color(0.30, 0.85, 1.0, 1.0), 4.5
	)

	# ---------------- Torso: spine, ribs, sternum, clavicles ----------------
	var body: MeshInstance3D = boss.get("body_mesh") as MeshInstance3D
	if body:
		var vert_mesh: ArrayMesh = LowPolyMeshes.lathe("bskelrev_vert", [
			Vector3(0.10, -0.07, 0.8),
			Vector3(0.14, -0.03, 1.0),
			Vector3(0.09, 0.0, 0.7),
			Vector3(0.14, 0.03, 1.0),
			Vector3(0.10, 0.07, 0.8),
		], 6)
		var spinous: ArrayMesh = LowPolyMeshes.crystal("bskelrev_spinous", 0.05, 0.2, 3)
		for i in range(9):
			var y: float = -0.66 + float(i) * 0.17
			var s: float = 1.0 + 0.04 * float(i % 3)
			LowPolyMeshes.add_detail(body, "RevVert_%d" % i, vert_mesh, old_bone if i % 2 == 0 else stain_mat,
				Vector3(0.0, y, 0.25), Vector3(8.0, 0.0, 0.0), Vector3(s * 1.1, 1.2, s * 1.1))
			LowPolyMeshes.add_detail(body, "RevSpine_%d" % i, spinous, old_bone,
				Vector3(0.0, y, 0.36), Vector3(100.0, 0.0, 0.0))

		# Individual curved side ribs, 5 per side, getting shorter down the cage
		var rib_mesh: ArrayMesh = LowPolyMeshes.beveled_block("bskelrev_rib", Vector3(0.78, 0.07, 0.10), 0.025, Vector2(0.7, 0.8), Vector2(1.0, 1.0))
		for i in range(5):
			var ry: float = 0.52 - float(i) * 0.24
			var w: float = 1.0 - float(i) * 0.09
			var droop: float = -14.0 - float(i) * 3.0
			for side_sign in [-1.0, 1.0]:
				var tag: String = "L" if side_sign < 0.0 else "R"
				# lateral arc
				LowPolyMeshes.add_detail(body, "RevRib%s_%d" % [tag, i], rib_mesh,
					old_bone if i != 2 else stain_mat,
					Vector3(side_sign * 0.58 * w, ry, -0.02), Vector3(0.0, side_sign * -12.0, side_sign * droop * -1.0 * -1.0),
					Vector3(w, 1.0, 1.0))
				# front curl toward the sternum
				LowPolyMeshes.add_detail(body, "RevRibFront%s_%d" % [tag, i], rib_mesh,
					old_bone,
					Vector3(side_sign * 0.30 * w, ry - 0.03, -0.38), Vector3(0.0, side_sign * 62.0, side_sign * droop * -0.5),
					Vector3(0.55 * w, 1.0, 1.0))
		LowPolyMeshes.add_detail(body, "RevSternum", LowPolyMeshes.beveled_block("bskelrev_sternum", Vector3(0.16, 0.95, 0.07), 0.03, Vector2(0.9, 0.9), Vector2(0.4, 0.8)),
			old_bone, Vector3(0.0, 0.2, -0.50))
		var clav: ArrayMesh = LowPolyMeshes.beveled_block("bskelrev_clav", Vector3(0.78, 0.09, 0.10), 0.03)
		LowPolyMeshes.add_detail(body, "RevClavL", clav, old_bone, Vector3(-0.45, 0.78, -0.22), Vector3(0.0, 8.0, 8.0))
		LowPolyMeshes.add_detail(body, "RevClavR", clav, old_bone, Vector3(0.45, 0.78, -0.22), Vector3(0.0, -8.0, -8.0))
		# Staining and a nasty crack on the chest
		LowPolyMeshes.add_detail(body, "RevChestStain", LowPolyMeshes.beveled_block("bskelrev_stain", Vector3(0.6, 0.5, 0.05), 0.02),
			stain_mat, Vector3(-0.28, -0.05, -0.54), Vector3(0.0, 0.0, 12.0))
		LowPolyMeshes.add_detail(body, "RevChestCrack", LowPolyMeshes.beveled_block("bskelrev_crack", Vector3(0.03, 0.55, 0.03), 0.008),
			crack_mat, Vector3(0.22, 0.30, -0.52), Vector3(0.0, 0.0, 18.0))
		# Rusted chain bandolier across the ribcage
		var link: ArrayMesh = LowPolyMeshes.lathe("bskelrev_link", [
			Vector3(0.05, -0.05, 1.0), Vector3(0.07, 0.0, 1.0), Vector3(0.05, 0.05, 1.0),
		], 5)
		for i in range(7):
			var t: float = float(i) / 6.0
			LowPolyMeshes.add_detail(body, "RevChain_%d" % i, link, chain_mat,
				Vector3(lerpf(-0.62, 0.62, t), lerpf(0.62, -0.5, t), -0.58),
				Vector3(90.0 if i % 2 == 0 else 0.0, 0.0, 0.0), Vector3(1.4, 1.4, 1.4))
		# Rusted plate scrap
		LowPolyMeshes.add_detail(body, "RevRustPlate", LowPolyMeshes.beveled_block("bskelrev_plate", Vector3(0.34, 0.30, 0.05), 0.03, Vector2(0.8, 0.8), Vector2(1.0, 0.7)),
			rust_mat, Vector3(0.32, -0.38, -0.56), Vector3(0.0, 0.0, -14.0))

	# ---------------- Skull: sockets, fire, broken teeth, cracks ----------------
	var skull: MeshInstance3D = visual.get_node_or_null("ColossusSkull") as MeshInstance3D
	if skull:
		var socket: ArrayMesh = LowPolyMeshes.beveled_block("bskelrev_socket", Vector3(0.28, 0.26, 0.10), 0.05, Vector2(0.8, 0.7), Vector2(1.0, 1.0))
		LowPolyMeshes.add_detail(skull, "RevSocketL", socket, void_mat, Vector3(-0.22, 0.04, -0.46), Vector3(0.0, 0.0, 10.0))
		LowPolyMeshes.add_detail(skull, "RevSocketR", socket, void_mat, Vector3(0.22, 0.04, -0.46), Vector3(0.0, 0.0, -10.0))
		var flame: ArrayMesh = LowPolyMeshes.crystal("bskelrev_flame", 0.06, 0.2, 4)
		LowPolyMeshes.add_detail(skull, "RevFireL", flame, fire_mat, Vector3(-0.22, 0.04, -0.52))
		LowPolyMeshes.add_detail(skull, "RevFireR", flame, fire_mat, Vector3(0.22, 0.04, -0.52))
		# Nasal cavity
		LowPolyMeshes.add_detail(skull, "RevNose", LowPolyMeshes.crystal("bskelrev_nose", 0.07, 0.2, 3),
			void_mat, Vector3(0.0, -0.14, -0.49), Vector3(180.0, 0.0, 0.0))
		# Brow ridge and cheekbones
		LowPolyMeshes.add_detail(skull, "RevBrow", LowPolyMeshes.beveled_block("bskelrev_brow", Vector3(0.80, 0.10, 0.12), 0.03),
			old_bone, Vector3(0.0, 0.18, -0.47), Vector3(8.0, 0.0, 0.0))
		var cheek: ArrayMesh = LowPolyMeshes.beveled_block("bskelrev_cheek", Vector3(0.18, 0.10, 0.14), 0.03)
		LowPolyMeshes.add_detail(skull, "RevCheekL", cheek, old_bone, Vector3(-0.40, -0.12, -0.38), Vector3(0.0, -20.0, 0.0))
		LowPolyMeshes.add_detail(skull, "RevCheekR", cheek, old_bone, Vector3(0.40, -0.12, -0.38), Vector3(0.0, 20.0, 0.0))
		# Jagged broken teeth (upper row on skull, lower row on the jaw)
		var tooth_a: ArrayMesh = LowPolyMeshes.crystal("bskelrev_tooth_a", 0.035, 0.15, 3)
		var tooth_b: ArrayMesh = LowPolyMeshes.crystal("bskelrev_tooth_b", 0.03, 0.09, 3)
		for i in range(7):
			var tx: float = -0.27 + float(i) * 0.09
			var m: ArrayMesh = tooth_a if i % 3 != 1 else tooth_b
			LowPolyMeshes.add_detail(skull, "RevToothU_%d" % i, m, tooth_mat if i % 2 == 0 else stain_mat,
				Vector3(tx, -0.27, -0.46), Vector3(180.0, 0.0, float(i * 7 % 15) - 7.0))
		var jaw: MeshInstance3D = skull.get_node_or_null("Jaw") as MeshInstance3D
		if jaw:
			for i in range(6):
				var jx: float = -0.2 + float(i) * 0.08
				LowPolyMeshes.add_detail(jaw, "RevToothL_%d" % i, tooth_a if i % 2 == 0 else tooth_b,
					tooth_mat, Vector3(jx, 0.18, -0.28), Vector3(0.0, 0.0, float(i * 5 % 11) - 5.0))
		# Cracks and staining
		var crack: ArrayMesh = LowPolyMeshes.beveled_block("bskelrev_scrack", Vector3(0.025, 0.42, 0.025), 0.006)
		LowPolyMeshes.add_detail(skull, "RevCrack1", crack, crack_mat, Vector3(0.12, 0.30, -0.46), Vector3(0.0, 0.0, 22.0))
		LowPolyMeshes.add_detail(skull, "RevCrack2", crack, crack_mat, Vector3(-0.34, 0.12, -0.40), Vector3(0.0, -20.0, -35.0), Vector3(1.0, 0.6, 1.0))
		LowPolyMeshes.add_detail(skull, "RevStain", LowPolyMeshes.beveled_block("bskelrev_sstain", Vector3(0.30, 0.22, 0.04), 0.02),
			stain_mat, Vector3(-0.12, 0.28, -0.49), Vector3(0.0, 0.0, -8.0))
		# Rusted crown spikes (extra to the iron ring)
		var rspike: ArrayMesh = LowPolyMeshes.crystal("bskelrev_cspike", 0.07, 0.34, 4)
		for i in range(5):
			var a: float = -0.4 + float(i) * 0.2
			var hgt: float = 1.0 if i % 2 == 0 else 0.6
			LowPolyMeshes.add_detail(skull, "RevCrownSpike_%d" % i, rspike, rust_mat,
				Vector3(sin(a * 2.2) * 0.45, 0.56, -cos(a * 2.2) * 0.45), Vector3(0.0, 0.0, 0.0), Vector3(1.0, hgt, 1.0))

	# ---------------- Tattered shrouds hanging from hip ----------------
	var shroud: ArrayMesh = LowPolyMeshes.beveled_block("bskelrev_shroud", Vector3(0.34, 1.0, 0.04), 0.01, Vector2(1.0, 1.0), Vector2(0.45, 1.0))
	var hang_x: Array = [-0.52, -0.18, 0.18, 0.52]
	var hang_s: Array = [0.9, 1.15, 0.75, 1.0]
	for i in range(4):
		LowPolyMeshes.add_detail(visual, "RevShroud_%d" % i, shroud, shroud_mat,
			Vector3(float(hang_x[i]), 1.62, -0.34), Vector3(6.0 * float(i % 2 * 2 - 1), 0.0, 4.0 * float(i - 2)),
			Vector3(1.0, float(hang_s[i]), 1.0))

	# ---------------- Ghostly wisps ----------------
	if visual.get_node_or_null("RevWisps") == null:
		var wisps: CPUParticles3D = CPUParticles3D.new()
		wisps.name = "RevWisps"
		wisps.amount = 28
		wisps.lifetime = 2.6
		wisps.position = Vector3(0.0, 1.6, 0.0)
		wisps.local_coords = false
		wisps.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		wisps.emission_sphere_radius = 1.0
		wisps.direction = Vector3(0.0, 1.0, 0.0)
		wisps.spread = 25.0
		wisps.gravity = Vector3.ZERO
		wisps.initial_velocity_min = 0.3
		wisps.initial_velocity_max = 0.8
		wisps.scale_amount_min = 0.5
		wisps.scale_amount_max = 1.1
		var quad: QuadMesh = QuadMesh.new()
		quad.size = Vector2(0.28, 0.28)
		var wmat: StandardMaterial3D = StandardMaterial3D.new()
		wmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		wmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		wmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		wmat.albedo_color = Color(0.45, 0.85, 1.0, 0.22)
		wmat.disable_receive_shadows = true
		quad.material = wmat
		wisps.mesh = quad
		wisps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(wisps)
