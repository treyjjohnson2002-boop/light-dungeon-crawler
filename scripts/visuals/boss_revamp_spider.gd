class_name BossRevampSpider
extends RefCounted
## Additive tarantula/widow realism for the Broodmother Arachna boss: banded,
## bristled legs with knee joints and tarsal claws, pedipalps, extra eyes,
## chelicerae bases with venom drops, hairy abdomen with hourglass marking,
## spinnerets with silk strands and egg sacs. Keeps all existing node names.


static func apply(boss: Node3D) -> void:
	if boss == null:
		return
	var v: Node3D = boss.get_node_or_null("Visual") as Node3D
	if v == null:
		return

	var joint_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.05, 0.07, 0.06), 0.15, 0.55)
	var band_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.52, 0.44, 0.24), 0.05, 0.7)
	var hair_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.20, 0.17, 0.11), 0.0, 0.95)
	var claw_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.05, 0.05, 0.05), 0.35, 0.35)
	var silk_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.88, 0.9, 0.84), 0.0, 0.9)
	var sac_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.82, 0.84, 0.66), 0.0, 0.8, Color(0.4, 0.8, 0.2), 0.5
	)
	var venom_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.38, 1.0, 0.26), 0.10, 0.22, Color(0.28, 0.98, 0.18), 3.0
	)
	var widow_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.1, 0.06), 0.0, 0.3, Color(1.0, 0.12, 0.05), 2.6
	)

	# --- Legs: banded femur/tibia, knee joint, bristles, tarsal claw ---
	var band_f: ArrayMesh = LowPolyMeshes.lathe("bsr_band_f", [
		Vector3(0.128, -0.07, 1.0),
		Vector3(0.128, 0.07, 1.0),
	], 6)
	var band_t: ArrayMesh = LowPolyMeshes.lathe("bsr_band_t", [
		Vector3(0.076, -0.06, 1.0),
		Vector3(0.076, 0.06, 1.0),
	], 6)
	var knee_mesh: ArrayMesh = HumanoidEnemies.blob_mesh(0.125, 0.125, 6)
	var claw_mesh: ArrayMesh = LowPolyMeshes.crystal("bsr_claw", 0.035, 0.26, 4)
	var hair_mesh: ArrayMesh = LowPolyMeshes.crystal("bsr_leg_hair", 0.022, 0.24, 3)

	for child in v.get_children():
		if not child.name.begins_with("BossSpiderLeg_"):
			continue
		var femur: Node3D = child.get_node_or_null("Femur") as Node3D
		if femur == null:
			continue
		var side_sign: float = -1.0 if child.name.begins_with("BossSpiderLeg_L") else 1.0
		LowPolyMeshes.add_detail(femur, "R_BandF", band_f, band_mat, Vector3(0.0, 0.55, 0.0))
		LowPolyMeshes.add_detail(
			femur, "R_Hair", hair_mesh, hair_mat,
			Vector3(0.10, 0.30, 0.0), Vector3(0.0, 0.0, -75.0), Vector3(1.0, 1.4, 1.0)
		)
		var tibia: Node3D = femur.get_node_or_null("Tibia") as Node3D
		if tibia:
			LowPolyMeshes.add_detail(tibia, "R_Knee", knee_mesh, joint_mat, Vector3.ZERO)
			LowPolyMeshes.add_detail(tibia, "R_BandT", band_t, band_mat, Vector3(0.0, 0.62, 0.0))
			LowPolyMeshes.add_detail(
				tibia, "R_Claw", claw_mesh, claw_mat,
				Vector3(0.0, 1.50, 0.0), Vector3(0.0, 0.0, side_sign * 28.0)
			)

	# --- Cephalothorax: bristles, side eye clusters ---
	var thorax: MeshInstance3D = v.get_node_or_null("ThoraxMesh") as MeshInstance3D
	if thorax:
		var bristle: ArrayMesh = LowPolyMeshes.crystal("bsr_bristle", 0.03, 0.26, 3)
		for sx in [-1.0, 1.0]:
			LowPolyMeshes.add_detail(
				thorax, "R_Bristle_%d" % int(sx), bristle, hair_mat,
				Vector3(sx * 0.35, 0.40, 0.05), Vector3(-10.0, 0.0, -sx * 25.0)
			)
			LowPolyMeshes.add_detail(
				thorax, "R_SideEye_%d" % int(sx),
				HumanoidEnemies.blob_mesh(0.055, 0.055, 5), venom_mat,
				Vector3(sx * 0.52, 0.18, -0.46)
			)

	# --- Pedipalps (short leg-like feelers beside the fangs) ---
	for side in [-1.0, 1.0]:
		var tag: int = int(side)
		HumanoidEnemies.place_limb(
			v, "R_Palp_%d" % tag,
			Vector3(side * 0.60, 0.80, -0.98), Vector3(side * 0.74, 0.40, -1.42),
			0.085, 0.05, joint_mat
		)
		LowPolyMeshes.add_detail(
			v, "R_PalpTip_%d" % tag, HumanoidEnemies.blob_mesh(0.07, 0.08, 6),
			band_mat, Vector3(side * 0.74, 0.38, -1.44)
		)

	# --- Chelicerae bases + venom drops on the animated mandibles ---
	var chel_mesh: ArrayMesh = HumanoidEnemies.blob_mesh(0.20, 0.26, 6)
	var drop_mesh: ArrayMesh = LowPolyMeshes.crystal("bsr_drop", 0.04, 0.16, 4)
	for pair in [["MandibleL", -1.0], ["MandibleR", 1.0]]:
		var mand: Node3D = v.get_node_or_null(String(pair[0])) as Node3D
		if mand == null:
			continue
		var ms: float = float(pair[1])
		LowPolyMeshes.add_detail(mand, "R_Chelicera", chel_mesh, joint_mat, Vector3(0.0, 0.0, 0.08))
		LowPolyMeshes.add_detail(
			mand, "R_VenomDrop", drop_mesh, venom_mat,
			Vector3(-ms * 0.04, -0.28, -0.70), Vector3(180.0, 0.0, 0.0)
		)

	# --- Abdomen: hourglass marking, hair tufts, spinnerets, egg sacs ---
	var abdomen: MeshInstance3D = v.get_node_or_null("BodyMesh") as MeshInstance3D
	if abdomen:
		var hg: ArrayMesh = LowPolyMeshes.crystal("bsr_hourglass", 0.20, 0.34, 4)
		LowPolyMeshes.add_detail(
			abdomen, "R_HourglassTop", hg, widow_mat,
			Vector3(0.0, 0.22, -1.14), Vector3(180.0, 0.0, 0.0), Vector3(1.0, 1.0, 0.3)
		)
		LowPolyMeshes.add_detail(
			abdomen, "R_HourglassBottom", hg, widow_mat,
			Vector3(0.0, -0.12, -1.14), Vector3.ZERO, Vector3(1.0, 1.0, 0.3)
		)
		var tuft: ArrayMesh = LowPolyMeshes.crystal("bsr_tuft", 0.04, 0.34, 3)
		for i in range(4):
			var ang: float = TAU / 4.0 * float(i) + 0.4
			LowPolyMeshes.add_detail(
				abdomen, "R_Tuft_%d" % i, tuft, hair_mat,
				Vector3(cos(ang) * 0.9, 0.0 + 0.2 * sin(float(i) * 2.0), sin(ang) * 0.9 - 0.2),
				Vector3(0.0, 0.0, -cos(ang) * 80.0)
			)
		var spin: ArrayMesh = LowPolyMeshes.crystal("bsr_spinneret", 0.07, 0.34, 4)
		for sx in [-1.0, 1.0]:
			LowPolyMeshes.add_detail(
				abdomen, "R_Spinneret_%d" % int(sx), spin, joint_mat,
				Vector3(sx * 0.14, 0.98, 0.2), Vector3(0.0, 0.0, sx * 8.0)
			)
		# Egg sacs clinging beneath the abdomen
		var sac: ArrayMesh = HumanoidEnemies.blob_mesh(0.24, 0.24, 6)
		LowPolyMeshes.add_detail(abdomen, "R_EggSacL", sac, sac_mat, Vector3(-0.35, 0.55, 1.0))
		LowPolyMeshes.add_detail(abdomen, "R_EggSacR", sac, sac_mat, Vector3(0.38, 0.30, 1.05), Vector3.ZERO, Vector3(0.8, 0.8, 0.8))

	# --- Silk strands trailing from the spinnerets ---
	var silk_a: Vector3 = Vector3(0.0, 1.22, 1.78)
	HumanoidEnemies.place_limb(v, "R_Silk_0", silk_a, Vector3(0.0, 0.10, 2.9), 0.018, 0.008, silk_mat)
	HumanoidEnemies.place_limb(v, "R_Silk_1", silk_a, Vector3(-0.7, 0.08, 2.5), 0.014, 0.006, silk_mat)
	HumanoidEnemies.place_limb(v, "R_Silk_2", silk_a, Vector3(0.75, 0.06, 2.6), 0.014, 0.006, silk_mat)
