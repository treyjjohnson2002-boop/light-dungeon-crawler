class_name RealismPass
extends RefCounted
## Adds believable surface response to stylised low-poly materials: triplanar
## grit normal map, roughness/metalness clamping, subtle rim light, and
## soft contact shadows under actors.

static var _grit_normal: NoiseTexture2D
static var _contact_shadow_mat: StandardMaterial3D


static func _get_grit() -> NoiseTexture2D:
	if _grit_normal == null:
		var noise: FastNoiseLite = FastNoiseLite.new()
		noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		noise.frequency = 0.055
		noise.fractal_octaves = 2
		_grit_normal = NoiseTexture2D.new()
		_grit_normal.width = 128
		_grit_normal.height = 128
		_grit_normal.seamless = true
		_grit_normal.as_normal_map = true
		_grit_normal.bump_strength = 6.0
		_grit_normal.noise = noise
	return _grit_normal


static func _get_contact_shadow_mat() -> StandardMaterial3D:
	if _contact_shadow_mat == null:
		_contact_shadow_mat = StandardMaterial3D.new()
		_contact_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_contact_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_contact_shadow_mat.albedo_color = Color(0.0, 0.0, 0.0, 0.38)
	return _contact_shadow_mat


static func enhance_material(mat: StandardMaterial3D, grit_scale: float = 1.6, rim: float = 0.0) -> void:
	if mat == null or mat.has_meta("realism_done"):
		return
	mat.set_meta("realism_done", true)
	# Skip glowing / translucent effect materials
	if mat.emission_enabled and mat.emission_energy_multiplier > 1.0:
		return
	if mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
		return
	if mat.metallic > 0.35:
		# Worn metal: less mirror-like, slightly less metallic
		mat.metallic = minf(mat.metallic, 0.82)
		mat.roughness = clampf(mat.roughness, 0.34, 0.62)
	else:
		# Stone, bone, cloth: matte, never plasticky
		mat.roughness = clampf(mat.roughness, 0.6, 0.95)
	if mat.normal_texture == null:
		mat.normal_enabled = true
		mat.normal_texture = _get_grit()
		mat.normal_scale = 0.55
		mat.uv1_triplanar = true
		mat.uv1_scale = Vector3.ONE * grit_scale
	if rim > 0.0:
		mat.rim_enabled = true
		mat.rim = rim
		mat.rim_tint = 0.5


static func enhance_tree(root: Node, grit_scale: float = 1.6, rim: float = 0.0) -> void:
	if root == null:
		return
	if root is MeshInstance3D:
		var mi: MeshInstance3D = root
		if mi.mesh:
			for s in range(mi.mesh.get_surface_count()):
				var m: Material = mi.get_surface_override_material(s)
				if m == null:
					m = mi.mesh.surface_get_material(s)
				if m is StandardMaterial3D:
					enhance_material(m, grit_scale, rim)
		if mi.material_override is StandardMaterial3D:
			enhance_material(mi.material_override, grit_scale, rim)
	for c in root.get_children():
		enhance_tree(c, grit_scale, rim)


static func enhance_enemy(enemy: Node3D) -> void:
	var visual: Node3D = enemy.get_node_or_null("Visual") as Node3D
	if visual == null:
		return
	enhance_tree(visual, 3.0, 0.35)
	# Soft contact shadow so the enemy sits on the floor
	if enemy.get_node_or_null("ContactShadow") == null:
		var radius: float = 0.8
		var box: AABB = AABB()
		var first: bool = true
		for n in visual.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (n as MeshInstance3D).get_aabb()
			if first:
				box = b
				first = false
			else:
				box = box.merge(b)
		if not first:
			radius = clampf(maxf(box.size.x, box.size.z) * 0.55, 0.5, 4.0)
		var disc: CylinderMesh = CylinderMesh.new()
		disc.top_radius = radius
		disc.bottom_radius = radius
		disc.height = 0.01
		disc.radial_segments = 14
		disc.material = _get_contact_shadow_mat()
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.name = "ContactShadow"
		mi.mesh = disc
		mi.position = Vector3(0.0, 0.03, 0.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		enemy.add_child(mi)
