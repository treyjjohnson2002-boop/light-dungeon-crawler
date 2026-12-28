class_name BossRevampSerpent
extends RefCounted
## Additive viper/basilisk realism pass for the Serpent boss: overlapping keeled
## dorsal scales, cobra hood eye-spot markings, slit-pupil eyes, nostrils & heat pits,
## forked tongue, venom droplets on fangs, jagged spines, shed-skin scar patches,
## and rising venom mist. Only adds children; never breaks animated pivots.


static func apply(boss: Node3D) -> void:
	if boss == null:
		return
	var visual: Node3D = boss.get_node_or_null("Visual") as Node3D
	if visual == null:
		return

	var dark_scale: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.04, 0.18, 0.14, 1.0), 0.25, 0.44)
	var shed_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.56, 0.54, 0.42, 1.0), 0.05, 0.88)
	var pupil_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.02, 0.02, 0.02, 1.0), 0.1, 0.2)
	var tongue_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.68, 0.08, 0.14, 1.0), 0.05, 0.42)
	var eye_spot_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.95, 0.78, 0.18, 1.0), 0.1, 0.35, Color(0.92, 0.62, 0.08, 1.0), 1.8
	)
	var venom_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.30, 1.0, 0.64, 1.0), 0.08, 0.20, Color(0.18, 0.96, 0.52, 1.0), 3.4
	)

	# 1. Neck / torso: keeled dorsal spine scales + shed-skin scar patches
	var body: MeshInstance3D = visual.get_node_or_null("BodyMesh") as MeshInstance3D
	if body:
		var keel: ArrayMesh = LowPolyMeshes.crystal("bserp_keel", 0.10, 0.34, 4)
		for i in range(6):
			var y: float = 0.35 + float(i) * 0.32
			LowPolyMeshes.add_detail(
				body, "RevNeckSpine_%d" % i, keel, dark_scale,
				Vector3(0.0, y, 0.52 - float(i) * 0.02),
				Vector3(68.0, 0.0, 0.0)
			)
		var patch: ArrayMesh = LowPolyMeshes.beveled_block("bserp_shed", Vector3(0.28, 0.22, 0.06), 0.02)
		LowPolyMeshes.add_detail(body, "RevShedL", patch, shed_mat, Vector3(-0.56, 0.92, -0.14), Vector3(0.0, 56.0, 12.0))
		LowPolyMeshes.add_detail(body, "RevShedR", patch, shed_mat, Vector3(0.50, 1.48, -0.12), Vector3(0.0, -56.0, -14.0))

	# 2. Head pivot: nostrils, brow ridges, slit pupils, lower jaw, forked tongue, venom drops
	var head_pivot: Node3D = visual.get_node_or_null("HeadPivot") as Node3D
	if head_pivot:
		# Hood eye-spot ("spectacle") markings on both sides
		var hood: MeshInstance3D = head_pivot.get_node_or_null("CobraHood") as MeshInstance3D
		if hood:
			var spot_outer: ArrayMesh = HumanoidEnemies.blob_mesh(0.26, 0.28, 7)
			var spot_inner: ArrayMesh = HumanoidEnemies.blob_mesh(0.12, 0.16, 6)
			for sx in [-1.0, 1.0]:
				var tag: String = "L" if sx < 0.0 else "R"
				LowPolyMeshes.add_detail(hood, "RevHoodSpotO_%s" % tag, spot_outer, eye_spot_mat, Vector3(sx * 0.54, 0.08, 0.14), Vector3.ZERO, Vector3(1.0, 1.0, 0.25))
				LowPolyMeshes.add_detail(hood, "RevHoodSpotI_%s" % tag, spot_inner, pupil_mat, Vector3(sx * 0.54, 0.08, 0.18), Vector3.ZERO, Vector3(1.0, 1.0, 0.25))
				# Serrated hood edge frills
				for fi in range(3):
					LowPolyMeshes.add_detail(
						hood, "RevFrill_%s_%d" % [tag, fi],
						LowPolyMeshes.crystal("bserp_frill", 0.08, 0.28, 3),
						dark_scale,
						Vector3(sx * (0.98 - float(fi) * 0.06), 0.42 - float(fi) * 0.42, 0.0),
						Vector3(0.0, 0.0, -sx * 82.0)
					)

		# Brow ridges & slit pupils over existing eyes
		var brow: ArrayMesh = LowPolyMeshes.beveled_block("bserp_brow", Vector3(0.24, 0.08, 0.34), 0.025)
		var slit: ArrayMesh = LowPolyMeshes.beveled_block("bserp_slit", Vector3(0.04, 0.22, 0.05), 0.008)
		for sx in [-1.0, 1.0]:
			var tag: String = "L" if sx < 0.0 else "R"
			LowPolyMeshes.add_detail(head_pivot, "RevBrow_%s" % tag, brow, dark_scale, Vector3(sx * 0.34, 0.36, -0.88), Vector3(12.0, sx * -10.0, sx * -16.0))
			LowPolyMeshes.add_detail(head_pivot, "RevSlit_%s" % tag, slit, pupil_mat, Vector3(sx * 0.34, 0.24, -1.03))
			# Nostrils / heat pits near the snout tip
			LowPolyMeshes.add_detail(head_pivot, "RevPit_%s" % tag, HumanoidEnemies.blob_mesh(0.055, 0.04, 5), pupil_mat, Vector3(sx * 0.18, 0.14, -1.10))
			# Dripping venom bead at the fang tips
			LowPolyMeshes.add_detail(
				head_pivot, "RevFangDrop_%s" % tag,
				LowPolyMeshes.crystal("bserp_vdrop", 0.045, 0.18, 4),
				venom_mat, Vector3(sx * 0.22, -0.50, -1.08), Vector3(180.0, 0.0, 0.0)
			)

		# Lower jaw & forked crimson tongue
		LowPolyMeshes.add_detail(
			head_pivot, "RevLowerJaw",
			LowPolyMeshes.beveled_block("bserp_jaw", Vector3(0.68, 0.16, 1.02), 0.05, Vector2(0.76, 0.8), Vector2(1.0, 1.0)),
			dark_scale, Vector3(0.0, -0.20, -0.54), Vector3(16.0, 0.0, 0.0)
		)
		LowPolyMeshes.add_detail(
			head_pivot, "RevTongueStem",
			LowPolyMeshes.beveled_block("bserp_tstem", Vector3(0.07, 0.03, 0.56), 0.008),
			tongue_mat, Vector3(0.0, -0.10, -1.26), Vector3(12.0, 0.0, 0.0)
		)
		var fork: ArrayMesh = LowPolyMeshes.beveled_block("bserp_tfork", Vector3(0.04, 0.025, 0.28), 0.006)
		LowPolyMeshes.add_detail(head_pivot, "RevTongueL", fork, tongue_mat, Vector3(-0.08, -0.14, -1.62), Vector3(14.0, 24.0, 0.0))
		LowPolyMeshes.add_detail(head_pivot, "RevTongueR", fork, tongue_mat, Vector3(0.08, -0.14, -1.62), Vector3(14.0, -24.0, 0.0))

	# 3. Tail segments: overlapping lateral keeled scale plates & tail tip rattle-spikes
	var side_scale: ArrayMesh = LowPolyMeshes.crystal("bserp_side_scale", 0.12, 0.36, 4)
	for i in range(6):
		var seg: Node3D = visual.get_node_or_null("TailSeg_%d" % i) as Node3D
		if seg == null:
			continue
		var s: float = maxf(0.45, 1.0 - float(i) * 0.11)
		for sx in [-1.0, 1.0]:
			LowPolyMeshes.add_detail(
				seg, "RevScale_%d" % int(sx), side_scale, dark_scale,
				Vector3(sx * 0.62 * s, 0.10, 0.0),
				Vector3(0.0, 0.0, -sx * 64.0),
				Vector3.ONE * s
			)
		if i == 5:
			LowPolyMeshes.add_detail(
				seg, "RevTailSpike",
				LowPolyMeshes.curved_horn("bserp_tail_spike", 0.62, 0.14, 0.02, Vector3(0.0, 0.18, 0.28), 3, 5),
				dark_scale, Vector3(0.0, 0.05, 0.44), Vector3(72.0, 0.0, 0.0)
			)

	# 4. Subtle venom mist drifting around the jaws
	if visual.get_node_or_null("RevVenomMist") == null:
		var mist: CPUParticles3D = CPUParticles3D.new()
		mist.name = "RevVenomMist"
		mist.amount = 24
		mist.lifetime = 2.0
		mist.position = Vector3(0.0, 2.0, -1.0)
		mist.local_coords = false
		mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		mist.emission_sphere_radius = 0.55
		mist.direction = Vector3(0.0, -0.6, -0.4)
		mist.spread = 35.0
		mist.gravity = Vector3(0.0, -0.5, 0.0)
		mist.initial_velocity_min = 0.3
		mist.initial_velocity_max = 0.9
		var m_mesh: BoxMesh = BoxMesh.new()
		m_mesh.size = Vector3(0.09, 0.09, 0.09)
		m_mesh.material = venom_mat
		mist.mesh = m_mesh
		mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(mist)
