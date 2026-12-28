class_name BossRevampWarden
extends RefCounted
## Additive dread-knight realism pass for the Warden boss: weathered/battle-scarred
## obsidian plate, iron chains, tattered loincloth, glowing eyes in a dark helm grill,
## spiked greaves/boots, blood & rust patches, serrated greatsword edge, and rising embers.
## Only adds children; never renames or removes existing animated pivots.


static func apply(boss: Node3D) -> void:
	if boss == null:
		return
	var visual: Node3D = boss.get_node_or_null("Visual") as Node3D
	if visual == null:
		return

	var dark_iron: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.14, 0.13, 0.16, 1.0), 0.72, 0.44)
	var rust_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.36, 0.16, 0.09, 1.0), 0.48, 0.82)
	var blood_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.28, 0.04, 0.05, 1.0), 0.18, 0.36)
	var cloth_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.16, 0.05, 0.07, 1.0), 0.0, 0.92)
	var scar_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.04, 0.03, 0.04, 1.0), 0.2, 0.95)
	var ember_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.42, 0.08, 1.0), 0.05, 0.25, Color(1.0, 0.28, 0.04, 1.0), 4.2
	)

	# 1. Torso: battle scars, rust patches, iron chains, and spiked dorsal ridge
	var body: MeshInstance3D = visual.get_node_or_null("BodyMesh") as MeshInstance3D
	if body:
		var scar_mesh: ArrayMesh = LowPolyMeshes.beveled_block("bwar_scar", Vector3(0.05, 0.72, 0.04), 0.01)
		LowPolyMeshes.add_detail(body, "RevScar1", scar_mesh, scar_mat, Vector3(-0.34, 0.18, -0.54), Vector3(0.0, 0.0, 26.0))
		LowPolyMeshes.add_detail(body, "RevScar2", scar_mesh, scar_mat, Vector3(0.28, -0.14, -0.54), Vector3(0.0, 0.0, -32.0), Vector3(1.0, 0.72, 1.0))
		LowPolyMeshes.add_detail(
			body, "RevRustPatch",
			LowPolyMeshes.beveled_block("bwar_rust", Vector3(0.46, 0.34, 0.04), 0.02),
			rust_mat, Vector3(0.36, 0.24, -0.53), Vector3(0.0, 0.0, -10.0)
		)
		LowPolyMeshes.add_detail(
			body, "RevBloodStain",
			LowPolyMeshes.beveled_block("bwar_blood", Vector3(0.42, 0.48, 0.04), 0.02),
			blood_mat, Vector3(-0.38, -0.22, -0.53), Vector3(0.0, 0.0, 14.0)
		)
		# Heavy iron chains draped diagonally across the breastplate
		var link_mesh: ArrayMesh = LowPolyMeshes.lathe("bwar_link", [
			Vector3(0.06, -0.06, 0.9),
			Vector3(0.085, 0.0, 1.05),
			Vector3(0.06, 0.06, 0.9),
		], 5)
		for i in range(7):
			var t: float = float(i) / 6.0
			LowPolyMeshes.add_detail(
				body, "RevChain_%d" % i, link_mesh, dark_iron,
				Vector3(lerpf(-0.68, 0.68, t), lerpf(0.60, -0.46, t), -0.58),
				Vector3(90.0 if i % 2 == 0 else 0.0, 0.0, 0.0),
				Vector3(1.25, 1.25, 1.25)
			)
		# Back spine spikes
		var sp_mesh: ArrayMesh = LowPolyMeshes.crystal("bwar_back_spike", 0.09, 0.36, 4)
		for i in range(3):
			LowPolyMeshes.add_detail(
				body, "RevBackSpike_%d" % i, sp_mesh, dark_iron,
				Vector3(0.0, 0.42 - float(i) * 0.36, 0.56),
				Vector3(75.0, 0.0, 0.0)
			)

	# 2. Tasset: tattered crimson war-tabard strips
	var tasset: MeshInstance3D = visual.get_node_or_null("TassetMesh") as MeshInstance3D
	if tasset:
		var strip_mesh: ArrayMesh = LowPolyMeshes.beveled_block(
			"bwar_tabard", Vector3(0.32, 0.88, 0.04), 0.012, Vector2(1.0, 1.0), Vector2(0.55, 1.0)
		)
		var xs: Array = [-0.46, 0.0, 0.46]
		var ys: Array = [0.88, 1.12, 0.84]
		for i in range(3):
			LowPolyMeshes.add_detail(
				tasset, "RevTabard_%d" % i, strip_mesh, cloth_mat,
				Vector3(float(xs[i]), -0.46, -0.56),
				Vector3(8.0, 0.0, float(i - 1) * -4.0),
				Vector3(1.0, float(ys[i]), 1.0)
			)

	# 3. Helm: dark visor grill bars, twin blazing eyes inside, iron cheek guards
	var helm: MeshInstance3D = visual.get_node_or_null("HelmMesh") as MeshInstance3D
	if helm:
		var bar_mesh: ArrayMesh = LowPolyMeshes.beveled_block("bwar_grill", Vector3(0.045, 0.26, 0.06), 0.01)
		for i in range(4):
			var gx: float = -0.18 + float(i) * 0.12
			LowPolyMeshes.add_detail(helm, "RevGrill_%d" % i, bar_mesh, dark_iron, Vector3(gx, -0.06, -0.39))
		var eye_mesh: ArrayMesh = LowPolyMeshes.crystal("bwar_eye", 0.055, 0.15, 4)
		LowPolyMeshes.add_detail(helm, "RevEyeL", eye_mesh, ember_mat, Vector3(-0.14, 0.04, -0.41), Vector3(0.0, 0.0, 90.0))
		LowPolyMeshes.add_detail(helm, "RevEyeR", eye_mesh, ember_mat, Vector3(0.14, 0.04, -0.41), Vector3(0.0, 0.0, 90.0))
		var cheek_mesh: ArrayMesh = LowPolyMeshes.beveled_block("bwar_cheek", Vector3(0.12, 0.34, 0.24), 0.025)
		LowPolyMeshes.add_detail(helm, "RevCheekL", cheek_mesh, dark_iron, Vector3(-0.34, -0.14, -0.22), Vector3(0.0, 18.0, 8.0))
		LowPolyMeshes.add_detail(helm, "RevCheekR", cheek_mesh, dark_iron, Vector3(0.34, -0.14, -0.22), Vector3(0.0, -18.0, -8.0))

	# 4. Pauldrons: extra outer spikes & hanging chains
	var spike_s: ArrayMesh = LowPolyMeshes.curved_horn("bwar_p_spike", 0.30, 0.065, 0.012, Vector3(-0.08, 0.0, 0.0), 3, 4)
	for side in ["L", "R"]:
		var p: MeshInstance3D = visual.get_node_or_null("Pauldron%s" % side) as MeshInstance3D
		if p:
			LowPolyMeshes.add_detail(p, "RevRimSpike", spike_s, dark_iron, Vector3(-0.30, 0.06, -0.16), Vector3(-12.0, 0.0, 56.0))
			LowPolyMeshes.add_detail(
				p, "RevRustTrim",
				LowPolyMeshes.beveled_block("bwar_p_rust", Vector3(0.42, 0.16, 0.44), 0.03),
				rust_mat, Vector3(0.0, 0.22, 0.0)
			)

	# 5. Legs & Boots: shin blades and spiked toe-caps
	var shin_blade: ArrayMesh = LowPolyMeshes.crystal("bwar_shin", 0.07, 0.34, 4)
	var toe_spike: ArrayMesh = LowPolyMeshes.crystal("bwar_toe", 0.055, 0.24, 4)
	for side in ["L", "R"]:
		var leg: MeshInstance3D = visual.get_node_or_null("LegPivot%s/Leg%s" % [side, side]) as MeshInstance3D
		if leg:
			LowPolyMeshes.add_detail(leg, "RevShinSpike", shin_blade, dark_iron, Vector3(0.0, -0.14, -0.26), Vector3(-16.0, 0.0, 0.0))
		var boot: MeshInstance3D = visual.get_node_or_null("LegPivot%s/Boot%s" % [side, side]) as MeshInstance3D
		if boot:
			LowPolyMeshes.add_detail(boot, "RevToeSpike", toe_spike, dark_iron, Vector3(0.0, -0.02, -0.38), Vector3(-90.0, 0.0, 0.0))

	# 6. Greatsword: serrated teeth along the blade and blood-stained tip
	var blade: MeshInstance3D = visual.get_node_or_null("WeaponPivot/BladeMesh") as MeshInstance3D
	if blade:
		var tooth: ArrayMesh = LowPolyMeshes.crystal("bwar_blade_tooth", 0.05, 0.20, 3)
		for i in range(4):
			var bz: float = -0.35 - float(i) * 0.42
			LowPolyMeshes.add_detail(blade, "RevEdgeL_%d" % i, tooth, dark_iron, Vector3(-0.18, 0.0, bz), Vector3(0.0, 0.0, 72.0))
			LowPolyMeshes.add_detail(blade, "RevEdgeR_%d" % i, tooth, dark_iron, Vector3(0.18, 0.0, bz), Vector3(0.0, 0.0, -72.0))
		LowPolyMeshes.add_detail(
			blade, "RevBloodEdge",
			LowPolyMeshes.beveled_block("bwar_blood_edge", Vector3(0.26, 0.14, 0.72), 0.02),
			blood_mat, Vector3(0.0, 0.0, -0.82)
		)

	# 7. Smoldering embers & dark ash drifting off the dread armor
	if visual.get_node_or_null("RevEmbers") == null:
		var embers: CPUParticles3D = CPUParticles3D.new()
		embers.name = "RevEmbers"
		embers.amount = 30
		embers.lifetime = 2.2
		embers.position = Vector3(0.0, 1.8, 0.0)
		embers.local_coords = false
		embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		embers.emission_sphere_radius = 1.15
		embers.direction = Vector3(0.0, 1.0, 0.0)
		embers.spread = 28.0
		embers.gravity = Vector3(0.0, 0.2, 0.0)
		embers.initial_velocity_min = 0.4
		embers.initial_velocity_max = 1.1
		var em_mesh: BoxMesh = BoxMesh.new()
		em_mesh.size = Vector3(0.08, 0.08, 0.08)
		em_mesh.material = ember_mat
		embers.mesh = em_mesh
		embers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		visual.add_child(embers)
