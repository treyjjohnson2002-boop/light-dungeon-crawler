class_name BossRevampCultistGod
extends RefCounted
## Additive eldritch priest-king realism pass for Azaroth (Cultist God):
## gaunt human-like face emerging behind a cracked half-mask, burning hollow eyes,
## antlered bone-and-gold crown, long gaunt arms with clawed fingered hands,
## heavy ritual chains, tattered lower robe strips, writhing void tendrils, and
## dark energy motes. Keeps all existing node names (ShieldDome, CastMuzzle, etc.).


static func apply(boss: Node3D) -> void:
	if boss == null:
		return
	var visual: Node3D = boss.get_node_or_null("Visual") as Node3D
	if visual == null:
		return

	var pale_skin: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.64, 0.58, 0.68, 1.0), 0.0, 0.78)
	var dark_skin: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.36, 0.30, 0.42, 1.0), 0.0, 0.85)
	var bone_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.80, 0.76, 0.68, 1.0), 0.06, 0.72)
	var iron_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.14, 0.12, 0.18, 1.0), 0.72, 0.44)
	var tatter_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.10, 0.04, 0.15, 1.0), 0.0, 0.94)
	var void_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.84, 0.28, 1.0, 1.0), 0.08, 0.22, Color(0.76, 0.18, 1.0, 1.0), 3.6
	)
	var eye_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.28, 0.58, 1.0), 0.05, 0.20, Color(1.0, 0.16, 0.48, 1.0), 4.4
	)

	# 1. Humanize the deity head: gaunt sculpted face, sunken cheeks, open chanting mouth,
	#    cracked gilded half-mask shifted up, and bone antler branches on the crown
	var head: MeshInstance3D = visual.get_node_or_null("DeityHead") as MeshInstance3D
	if head:
		var mask: MeshInstance3D = head.get_node_or_null("MaskFace") as MeshInstance3D
		if mask:
			# Turn the solid mask into a broken upper brow-mask so the gaunt lower face shows
			mask.position = Vector3(0.0, 0.24, -0.46)
			mask.scale = Vector3(0.96, 0.46, 0.9)
		# Gaunt human face below the mask
		LowPolyMeshes.add_detail(head, "RevFace", HumanoidEnemies.blob_mesh(0.36, 0.44, 8), pale_skin, Vector3(0.0, -0.06, -0.26))
		LowPolyMeshes.add_detail(head, "RevNose", HumanoidEnemies.block("bgod_nose", Vector3(0.08, 0.18, 0.14), 0.02), pale_skin, Vector3(0.0, -0.04, -0.60))
		LowPolyMeshes.add_detail(head, "RevJaw", HumanoidEnemies.block("bgod_jaw", Vector3(0.34, 0.20, 0.28), 0.04), dark_skin, Vector3(0.0, -0.34, -0.44))
		LowPolyMeshes.add_detail(head, "RevMouth", HumanoidEnemies.block("bgod_mouth", Vector3(0.18, 0.10, 0.08), 0.02), eye_mat, Vector3(0.0, -0.26, -0.58))
		for sx in [-1.0, 1.0]:
			var tag: String = "L" if sx < 0.0 else "R"
			LowPolyMeshes.add_detail(head, "RevCheek_%s" % tag, HumanoidEnemies.block("bgod_cheek", Vector3(0.14, 0.12, 0.18), 0.03), dark_skin, Vector3(sx * 0.28, -0.10, -0.48))
			# Bone antler branches off the crown
			LowPolyMeshes.add_detail(
				head, "RevAntler_%s" % tag,
				LowPolyMeshes.curved_horn("bgod_antler_%s" % tag, 0.95, 0.09, 0.015, Vector3(sx * 0.34, 0.32, -0.12), 4, 5),
				bone_mat, Vector3(sx * 0.26, 0.56, 0.04), Vector3(-16.0, 0.0, -sx * 32.0)
			)

	# 2. Long gaunt human arms with robes sleeves & clawed hands raised in invocation
	for sx in [-1.0, 1.0]:
		var tag: String = "L" if sx < 0.0 else "R"
		var sh: Vector3 = Vector3(sx * 1.02, 2.84, -0.06)
		var el: Vector3 = Vector3(sx * 1.56, 2.34, -0.34)
		var wr: Vector3 = Vector3(sx * 1.38, 2.72, -1.04)
		HumanoidEnemies.place_limb(visual, "RevUpperArm_%s" % tag, sh, el, 0.18, 0.15, tatter_mat)
		HumanoidEnemies.place_limb(visual, "RevForearm_%s" % tag, el, wr, 0.16, 0.10, pale_skin)
		LowPolyMeshes.add_detail(visual, "RevCuff_%s" % tag, HumanoidEnemies.block("bgod_cuff", Vector3(0.24, 0.16, 0.24), 0.03), iron_mat, (el + wr) * 0.5)
		LowPolyMeshes.add_detail(visual, "RevPalm_%s" % tag, HumanoidEnemies.blob_mesh(0.13, 0.15, 6), pale_skin, wr + Vector3(0.0, 0.02, -0.08))
		# 3 long gnarled clawed fingers per hand
		var finger: ArrayMesh = LowPolyMeshes.crystal("bgod_finger", 0.028, 0.28, 4)
		for fi in range(3):
			var spread: float = float(fi - 1) * 0.075
			LowPolyMeshes.add_detail(
				visual, "RevFinger_%s_%d" % [tag, fi], finger, bone_mat,
				wr + Vector3(spread, 0.10 + float(fi == 1) * 0.04, -0.22),
				Vector3(-68.0, spread * 120.0, 0.0)
			)

	# 3. Torso: ritual chains, tattered lower strips, and writhing void tendrils
	var body: MeshInstance3D = visual.get_node_or_null("BodyMesh") as MeshInstance3D
	if body:
		var link_mesh: ArrayMesh = LowPolyMeshes.lathe("bgod_link", [
			Vector3(0.06, -0.06, 0.9), Vector3(0.085, 0.0, 1.05), Vector3(0.06, 0.06, 0.9),
		], 5)
		for i in range(6):
			var t: float = float(i) / 5.0
			LowPolyMeshes.add_detail(
				body, "RevChain_%d" % i, link_mesh, iron_mat,
				Vector3(lerpf(-0.78, 0.78, t), 0.08 - absf(t - 0.5) * 0.45, -0.86),
				Vector3(90.0 if i % 2 == 0 else 0.0, 0.0, 0.0),
				Vector3(1.2, 1.2, 1.2)
			)
		# Tattered hem ribbons dangling below the floating robe
		var tatter: ArrayMesh = LowPolyMeshes.beveled_block(
			"bgod_tatter", Vector3(0.28, 0.95, 0.05), 0.015, Vector2(1.0, 1.0), Vector2(0.35, 1.0)
		)
		for i in range(6):
			var ang: float = (TAU / 6.0) * float(i) + 0.3
			LowPolyMeshes.add_detail(
				body, "RevTatter_%d" % i, tatter, tatter_mat,
				Vector3(cos(ang) * 0.96, -1.55, sin(ang) * 0.88),
				Vector3(0.0, -rad_to_deg(ang) + 90.0, 6.0 * float(i % 2 * 2 - 1)),
				Vector3(1.0, 0.85 + 0.25 * float(i % 2), 1.0)
			)
		# Writhing void tendrils curling out from the lower back
		var tendril: ArrayMesh = LowPolyMeshes.curved_horn("bgod_tendril", 1.55, 0.14, 0.025, Vector3(0.45, -0.25, 0.48), 5, 5)
		for sx in [-1.0, 1.0]:
			for ti in range(2):
				LowPolyMeshes.add_detail(
					body, "RevTendril_%d_%d" % [int(sx), ti], tendril, void_mat,
					Vector3(sx * (0.55 + float(ti) * 0.26), -0.35 - float(ti) * 0.45, 0.62),
					Vector3(35.0 + float(ti) * 20.0, 0.0, -sx * (28.0 + float(ti) * 18.0)),
					Vector3(sx, 1.0, 1.0)
				)

	# 4. Floating void ash / eldritch motes
	if visual.get_node_or_null("RevVoidMotes") == null:
		var motes: CPUParticles3D = CPUParticles3D.new()
		motes.name = "RevVoidMotes"
		motes.amount = 32
		motes.lifetime = 2.6
		motes.position = Vector3(0.0, 2.2, 0.0)
		motes.local_coords = false
		motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		motes.emission_sphere_radius = 1.65
		motes.direction = Vector3(0.0, 1.0, 0.0)
		motes.spread = 45.0
		motes.gravity = Vector3(0.0, 0.15, 0.0)
		motes.initial_velocity_min = 0.25
		motes.initial_velocity_max = 0.85
		var mm: BoxMesh = BoxMesh.new()
		mm.size = Vector3(0.09, 0.09, 0.09)
		mm.material = void_mat
		motes.mesh = mm
		motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(motes)
