class_name SpiderRealism
extends RefCounted
## Adds anatomically believable detail to the low-poly spiders: knee joints,
## banded legs with long tarsi and claws, pedipalps, spinnerets, hairy
## tufts, abdomen markings and a bristled cephalothorax.


static func enhance(spider: Node3D, variant_id: String) -> void:
	var v: Node3D = spider.get_node_or_null("Visual") as Node3D
	if v == null:
		return

	var base: Color = Color(0.22, 0.18, 0.26)
	var band_col: Color = Color(0.46, 0.38, 0.30)
	var hair_col: Color = Color(0.30, 0.24, 0.20)
	if variant_id == "venomfang":
		base = Color(0.15, 0.32, 0.14)
		band_col = Color(0.55, 0.62, 0.26)
		hair_col = Color(0.26, 0.34, 0.16)
	elif variant_id == "cinder":
		base = Color(0.26, 0.14, 0.12)
		band_col = Color(0.62, 0.30, 0.14)
		hair_col = Color(0.36, 0.18, 0.12)

	var joint_mat: StandardMaterial3D = LowPolyMeshes.make_mat(base.darkened(0.3), 0.15, 0.55)
	var band_mat: StandardMaterial3D = LowPolyMeshes.make_mat(band_col, 0.05, 0.7)
	var hair_mat: StandardMaterial3D = LowPolyMeshes.make_mat(hair_col, 0.0, 0.95)
	var claw_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.08, 0.07, 0.08), 0.3, 0.4)
	var stripe_mat: StandardMaterial3D = LowPolyMeshes.make_mat(band_col.darkened(0.1), 0.0, 0.75)

	var tarsus_mesh: ArrayMesh = LowPolyMeshes.lathe("spider_tarsus", [
		Vector3(0.014, 0.0, 1.0),
		Vector3(0.007, 0.34, 0.85),
	], 5)
	var knee_mesh: ArrayMesh = HumanoidEnemies.blob_mesh(0.052, 0.052, 6)
	var band_mesh: ArrayMesh = LowPolyMeshes.lathe("spider_band", [
		Vector3(0.050, -0.03, 1.0),
		Vector3(0.050, 0.03, 1.0),
	], 6)
	var claw_mesh: ArrayMesh = LowPolyMeshes.crystal("spider_claw", 0.012, 0.07, 3)

	# Legs: jointed knees, light bands, long tarsus and a claw
	for child in v.get_children():
		if not child.name.begins_with("SpiderLeg_"):
			continue
		var femur: Node3D = child.get_node_or_null("Femur") as Node3D
		if femur == null:
			continue
		var side_sign: float = -1.0 if child.name.begins_with("SpiderLeg_L") else 1.0
		LowPolyMeshes.add_detail(femur, "BandA", band_mesh, band_mat, Vector3(0.0, 0.16, 0.0))
		LowPolyMeshes.add_detail(femur, "Knee", knee_mesh, joint_mat, Vector3(0.0, 0.43, 0.0))
		var tibia: Node3D = femur.get_node_or_null("Tibia") as Node3D
		if tibia:
			LowPolyMeshes.add_detail(tibia, "BandB", band_mesh, band_mat, Vector3(0.0, 0.2, 0.0), Vector3.ZERO, Vector3(0.8, 1.0, 0.8))
			LowPolyMeshes.add_detail(tibia, "Ankle", knee_mesh, joint_mat, Vector3(0.0, 0.55, 0.0), Vector3.ZERO, Vector3.ONE * 0.7)
			var tarsus: MeshInstance3D = LowPolyMeshes.add_detail(
				tibia, "Tarsus", tarsus_mesh, joint_mat,
				Vector3(0.0, 0.55, 0.0), Vector3(0.0, 0.0, side_sign * 38.0)
			)
			if tarsus:
				LowPolyMeshes.add_detail(tarsus, "Claw", claw_mesh, claw_mat, Vector3(0.0, 0.34, 0.0), Vector3(0.0, 0.0, side_sign * 18.0))

	# Cephalothorax bristles
	var thorax: MeshInstance3D = v.get_node_or_null("ThoraxMesh") as MeshInstance3D
	if thorax:
		var bristle: ArrayMesh = LowPolyMeshes.crystal("spider_bristle", 0.014, 0.12, 3)
		for i in range(6):
			var sx: float = -1.0 if i % 2 == 0 else 1.0
			LowPolyMeshes.add_detail(
				thorax, "Bristle_%d" % i, bristle, hair_mat,
				Vector3(sx * (0.12 + 0.04 * float(i / 2)), 0.14, -0.06 + 0.1 * float(i / 2)),
				Vector3(-20.0, 0.0, -sx * 40.0)
			)

	# Pedipalps beside the fangs
	for side in [-1.0, 1.0]:
		HumanoidEnemies.place_limb(
			v, "Palp_%d" % int(side),
			Vector3(side * 0.10, 0.34, -0.30), Vector3(side * 0.13, 0.20, -0.52),
			0.032, 0.022, joint_mat
		)
		LowPolyMeshes.add_detail(v, "PalpTip_%d" % int(side), HumanoidEnemies.blob_mesh(0.03, 0.035, 6), band_mat, Vector3(side * 0.13, 0.19, -0.53))

	# Abdomen markings, tufts and spinnerets
	var abdomen: MeshInstance3D = v.get_node_or_null("BodyMesh") as MeshInstance3D
	if abdomen:
		var chevron: Array = [
			[-0.16, 0.30, 0.20], [0.06, 0.34, 0.26], [0.22, 0.24, 0.20],
		]
		for i in range(chevron.size()):
			var c: Array = chevron[i]
			LowPolyMeshes.add_detail(
				abdomen, "Stripe_%d" % i,
				LowPolyMeshes.beveled_block("spider_stripe_%d" % i, Vector3(float(c[1]), 0.03, float(c[2])), 0.01),
				stripe_mat, Vector3(0.0, float(c[0]), -0.34 - 0.03 * float(i == 1)), Vector3(0.0, 0.0, 0.0)
			)
		var tuft: ArrayMesh = LowPolyMeshes.crystal("spider_tuft", 0.02, 0.15, 3)
		for i in range(8):
			var ang: float = TAU / 8.0 * float(i)
			LowPolyMeshes.add_detail(
				abdomen, "Tuft_%d" % i, tuft, hair_mat,
				Vector3(cos(ang) * 0.3, -0.05 + 0.1 * sin(float(i) * 2.0), sin(ang) * 0.34),
				Vector3(rad_to_deg(sin(ang)) * 0.0 + 90.0 * sin(ang), 0.0, -90.0 * cos(ang))
			)
		for sx in [-1.0, 1.0]:
			LowPolyMeshes.add_detail(
				abdomen, "Spinneret_%d" % int(sx),
				LowPolyMeshes.crystal("spider_spinneret", 0.03, 0.12, 4), joint_mat,
				Vector3(sx * 0.05, 0.38, 0.05), Vector3(-10.0, 0.0, 0.0)
			)
