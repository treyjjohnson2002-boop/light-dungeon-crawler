class_name ElementalVFX
extends RefCounted
## Godot 4.2 GL-Compatibility-safe elemental visual effects factory.
## Provides:
## - Fire: flickering low-poly flames + billowing dark smoke puffs
## - Frost: sparkling snow & frost shard trail
## - Lightning: crackling 3D jagged lightning tendrils + electric sparks + chain arcs
## - Poison: heavy gravity-driven glowing acidic green drips + bubbling toxic fumes


static func get_element_color(elem_type: String) -> Color:
	match elem_type:
		"fire":
			return Color(1.0, 0.44, 0.12, 1.0)
		"frost":
			return Color(0.58, 0.94, 1.0, 1.0)
		"lightning":
			return Color(0.62, 0.24, 1.0, 1.0)
		"poison":
			return Color(0.36, 0.98, 0.24, 1.0)
		"void":
			return Color(0.72, 0.16, 0.98, 1.0)
		_:
			return Color(0.38, 0.85, 1.0, 1.0)


static func _get_flame_mesh() -> ArrayMesh:
	return LowPolyMeshes.lathe("vfx_flame_shard", [
		Vector3(0.0, -0.07, 0.90),
		Vector3(0.065, -0.01, 1.05),
		Vector3(0.045, 0.06, 1.08),
		Vector3(0.0, 0.15, 1.12),
	], 5, 1.0, 1.0, false, false)


static func _get_smoke_mesh() -> ArrayMesh:
	return LowPolyMeshes.lathe("vfx_smoke_puff", [
		Vector3(0.0, -0.10, 0.78),
		Vector3(0.11, -0.03, 0.92),
		Vector3(0.10, 0.05, 1.02),
		Vector3(0.0, 0.11, 1.08),
	], 6, 1.0, 1.0, false, false)


static func _get_snow_mesh() -> ArrayMesh:
	return LowPolyMeshes.crystal("vfx_snow_flake", 0.055, 0.11, 4)


static func _get_spark_mesh() -> ArrayMesh:
	return LowPolyMeshes.crystal("vfx_spark_shard", 0.032, 0.16, 4)


static func _get_acid_drop_mesh() -> ArrayMesh:
	# Faceted teardrop silhouette: bulbous rounded bottom, sharp pinched top tail
	return LowPolyMeshes.lathe("vfx_acid_drop", [
		Vector3(0.0, -0.095, 0.95),
		Vector3(0.062, -0.055, 1.08),
		Vector3(0.052, -0.005, 1.04),
		Vector3(0.025, 0.055, 0.98),
		Vector3(0.0, 0.115, 0.92),
	], 5, 1.0, 1.0, false, false)


static func _get_poison_fume_mesh() -> ArrayMesh:
	return LowPolyMeshes.lathe("vfx_poison_bubble", [
		Vector3(0.0, -0.065, 0.88),
		Vector3(0.072, 0.0, 1.06),
		Vector3(0.0, 0.065, 1.10),
	], 5, 1.0, 1.0, false, false)


static var _mat_cache: Dictionary = {}
static var _curve_cache: Dictionary = {}
static var _grad_cache: Dictionary = {}
static var _active_bursts: Array = []
static var _active_flash_lights: Array = []
const MAX_ACTIVE_BURSTS: int = 4
const MAX_ACTIVE_BURSTS_MOBILE: int = 2
const MAX_ACTIVE_FLASH_LIGHTS: int = 1


static func _particle_amount(desktop_amount: int) -> int:
	if GameState.is_mobile_platform():
		return maxi(4, int(round(float(desktop_amount) * 0.55)))
	return desktop_amount


static func _make_particle_mat(
	color: Color,
	emissive: bool = true,
	transparent: bool = true
) -> StandardMaterial3D:
	var key: String = "%d_%d_%d_%d_%d" % [
		int(round(color.r * 255.0)),
		int(round(color.g * 255.0)),
		int(round(color.b * 255.0)),
		1 if emissive else 0,
		1 if transparent else 0,
	]
	if _mat_cache.has(key):
		return _mat_cache[key] as StandardMaterial3D
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = color
	if emissive:
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		mat.roughness = 0.92
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_cache[key] = mat
	return mat


static func _make_taper_curve(start_v: float, mid_v: float, end_v: float) -> Curve:
	var key: String = "%d_%d_%d" % [int(round(start_v * 100.0)), int(round(mid_v * 100.0)), int(round(end_v * 100.0))]
	if _curve_cache.has(key):
		return _curve_cache[key] as Curve
	var c: Curve = Curve.new()
	c.min_value = 0.0
	c.max_value = maxf(1.0, maxf(start_v, maxf(mid_v, end_v)))
	c.add_point(Vector2(0.0, start_v))
	c.add_point(Vector2(0.35, mid_v))
	c.add_point(Vector2(1.0, end_v))
	_curve_cache[key] = c
	return c


static func _make_gradient(colors: Array, offsets: Array) -> Gradient:
	var key_parts: PackedStringArray = PackedStringArray()
	for i in range(colors.size()):
		var col: Color = colors[i]
		key_parts.append("%d:%d,%d,%d,%d" % [
			int(round(float(offsets[i]) * 100.0)),
			int(round(col.r * 255.0)),
			int(round(col.g * 255.0)),
			int(round(col.b * 255.0)),
			int(round(col.a * 255.0)),
		])
	var key: String = "|".join(key_parts)
	if _grad_cache.has(key):
		return _grad_cache[key] as Gradient
	var g: Gradient = Gradient.new()
	var off_arr: PackedFloat32Array = PackedFloat32Array()
	var col_arr: PackedColorArray = PackedColorArray()
	for i in range(colors.size()):
		off_arr.append(float(offsets[i]))
		col_arr.append(colors[i])
	g.offsets = off_arr
	g.colors = col_arr
	_grad_cache[key] = g
	return g


## Attaches an ongoing elemental VFX rig (particles and/or 3D lightning tendrils)
## to any Node3D: projectiles, enemy weapons/bodies, nests, or afflicted targets.
static func attach_element_vfx(
	parent: Node3D,
	elem_type: String,
	radius: float = 0.25,
	is_projectile: bool = false,
	node_name: String = "ElementalVFXRig"
) -> Node3D:
	if parent == null:
		return null
	var existing: Node = parent.get_node_or_null(node_name)
	if existing != null:
		existing.queue_free()

	if not (elem_type in ["fire", "frost", "lightning", "poison", "void"]):
		return null

	var rig: Node3D = Node3D.new()
	rig.name = node_name
	parent.add_child(rig)

	match elem_type:
		"fire":
			_build_fire_vfx(rig, radius, is_projectile)
		"frost":
			_build_frost_vfx(rig, radius, is_projectile)
		"lightning":
			_build_lightning_vfx(rig, radius, is_projectile)
		"poison":
			_build_poison_vfx(rig, radius, is_projectile)
		"void":
			_build_void_vfx(rig, radius, is_projectile)

	return rig


static func _build_fire_vfx(rig: Node3D, radius: float, is_projectile: bool) -> void:
	# 1. Flickering glowing flame tongues
	var flame: CPUParticles3D = CPUParticles3D.new()
	flame.name = "FlameParticles"
	flame.mesh = _get_flame_mesh()
	flame.material_override = _make_particle_mat(Color(1.0, 0.92, 0.72, 1.0), true, true)
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flame.local_coords = false
	flame.amount = _particle_amount(20 if is_projectile else 12)
	flame.lifetime = 0.36 if is_projectile else 0.52
	flame.preprocess = 0.1
	flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	flame.emission_sphere_radius = maxf(0.08, radius * 0.75)
	flame.direction = Vector3(0.0, 1.0, 0.0)
	flame.spread = 38.0
	flame.gravity = Vector3(0.0, 3.8, 0.0)
	flame.initial_velocity_min = 0.45
	flame.initial_velocity_max = 1.35 if is_projectile else 1.1
	flame.angular_velocity_min = -140.0
	flame.angular_velocity_max = 140.0
	flame.scale_amount_min = 0.85 if is_projectile else 0.75
	flame.scale_amount_max = 1.45 if is_projectile else 1.25
	flame.scale_amount_curve = _make_taper_curve(0.95, 1.15, 0.1)
	flame.color_ramp = _make_gradient(
		[
			Color(1.0, 0.96, 0.52, 0.98),
			Color(1.0, 0.48, 0.10, 0.90),
			Color(0.82, 0.16, 0.04, 0.0),
		],
		[0.0, 0.48, 1.0]
	)
	rig.add_child(flame)

	# 2. Rising dark charcoal smoke puffs trailing behind the flames
	var smoke: CPUParticles3D = CPUParticles3D.new()
	smoke.name = "SmokeParticles"
	smoke.mesh = _get_smoke_mesh()
	smoke.material_override = _make_particle_mat(Color(0.24, 0.21, 0.21, 1.0), true, true)
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.local_coords = false
	smoke.position = Vector3(0.0, 0.10, 0.0)
	smoke.amount = _particle_amount(14 if is_projectile else 9)
	smoke.lifetime = 0.68 if is_projectile else 0.88
	smoke.preprocess = 0.15
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = maxf(0.10, radius * 0.85)
	smoke.direction = Vector3(0.0, 1.0, 0.0)
	smoke.spread = 32.0
	smoke.gravity = Vector3(0.0, 2.2, 0.0)
	smoke.initial_velocity_min = 0.4
	smoke.initial_velocity_max = 1.05
	smoke.angular_velocity_min = -75.0
	smoke.angular_velocity_max = 75.0
	smoke.scale_amount_min = 0.85
	smoke.scale_amount_max = 1.45
	smoke.scale_amount_curve = _make_taper_curve(0.55, 1.25, 1.65)
	smoke.color_ramp = _make_gradient(
		[
			Color(0.32, 0.24, 0.20, 0.58),
			Color(0.15, 0.14, 0.15, 0.46),
			Color(0.08, 0.08, 0.10, 0.0),
		],
		[0.0, 0.52, 1.0]
	)
	rig.add_child(smoke)


static func _build_frost_vfx(rig: Node3D, radius: float, is_projectile: bool) -> void:
	# 1. Sparkling drifting snow trail behind the Ice Lance / around frost foes
	var snow: CPUParticles3D = CPUParticles3D.new()
	snow.name = "SnowTrailParticles"
	snow.mesh = _get_snow_mesh()
	snow.material_override = _make_particle_mat(Color(0.86, 0.98, 1.0, 1.0), true, true)
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snow.local_coords = false
	snow.amount = _particle_amount(28 if is_projectile else 14)
	snow.lifetime = 0.65 if is_projectile else 0.95
	snow.preprocess = 0.12
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	snow.emission_sphere_radius = maxf(0.10, radius * 0.95)
	snow.direction = Vector3(0.0, 0.35, 0.0)
	snow.spread = 115.0
	snow.gravity = Vector3(0.0, -1.65, 0.0)
	snow.initial_velocity_min = 0.35
	snow.initial_velocity_max = 1.25 if is_projectile else 0.85
	snow.angular_velocity_min = -180.0
	snow.angular_velocity_max = 180.0
	snow.scale_amount_min = 0.72
	snow.scale_amount_max = 1.38
	snow.scale_amount_curve = _make_taper_curve(1.0, 0.9, 0.12)
	snow.color_ramp = _make_gradient(
		[
			Color(0.96, 1.0, 1.0, 0.96),
			Color(0.55, 0.92, 1.0, 0.78),
			Color(0.45, 0.85, 1.0, 0.0),
		],
		[0.0, 0.55, 1.0]
	)
	rig.add_child(snow)

	if is_projectile:
		# Extra frosty mist shimmer flakes hugging the lance wake
		var frost_mist: CPUParticles3D = CPUParticles3D.new()
		frost_mist.name = "FrostMistParticles"
		frost_mist.mesh = _get_smoke_mesh()
		frost_mist.material_override = _make_particle_mat(Color(0.76, 0.96, 1.0, 1.0), true, true)
		frost_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		frost_mist.local_coords = false
		frost_mist.amount = _particle_amount(12)
		frost_mist.lifetime = 0.42
		frost_mist.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		frost_mist.emission_sphere_radius = maxf(0.08, radius * 0.6)
		frost_mist.direction = Vector3(0.0, 0.2, 0.0)
		frost_mist.spread = 45.0
		frost_mist.gravity = Vector3(0.0, -0.5, 0.0)
		frost_mist.initial_velocity_min = 0.15
		frost_mist.initial_velocity_max = 0.55
		frost_mist.scale_amount_min = 0.65
		frost_mist.scale_amount_max = 1.1
		frost_mist.scale_amount_curve = _make_taper_curve(0.65, 1.1, 1.35)
		frost_mist.color_ramp = _make_gradient(
			[
				Color(0.75, 0.96, 1.0, 0.42),
				Color(0.60, 0.90, 1.0, 0.0),
			],
			[0.0, 1.0]
		)
		rig.add_child(frost_mist)


static func _build_lightning_vfx(rig: Node3D, radius: float, is_projectile: bool) -> void:
	# 1. Animated crackling 3D jagged dark glowing purple lightning tendrils
	var tendrils: LightningTendrils = LightningTendrils.new()
	tendrils.name = "LightningTendrils"
	rig.add_child(tendrils)
	var is_mobile: bool = GameState.is_mobile_platform()
	var t_count: int = (3 if is_projectile else 2) if is_mobile else (5 if is_projectile else 4)
	var t_min: float = maxf(0.28, radius * 1.15)
	var t_max: float = maxf(0.64, radius * 2.25)
	var t_thick: float = 0.032 if is_projectile else 0.036
	tendrils.setup_ambient(t_count, radius * 0.72, t_min, t_max, Color(0.66, 0.24, 1.0, 1.0), t_thick)

	# 2. Snapping dark-violet electric sparks
	var sparks: CPUParticles3D = CPUParticles3D.new()
	sparks.name = "LightningSparks"
	sparks.mesh = _get_spark_mesh()
	sparks.material_override = _make_particle_mat(Color(0.74, 0.34, 1.0, 1.0), true, true)
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.local_coords = false
	sparks.amount = _particle_amount(14 if is_projectile else 9)
	sparks.lifetime = 0.26
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = maxf(0.08, radius * 0.8)
	sparks.direction = Vector3(0.0, 0.4, 0.0)
	sparks.spread = 180.0
	sparks.gravity = Vector3(0.0, -2.5, 0.0)
	sparks.initial_velocity_min = 1.6
	sparks.initial_velocity_max = 3.4
	sparks.angular_velocity_min = -320.0
	sparks.angular_velocity_max = 320.0
	sparks.scale_amount_min = 0.7
	sparks.scale_amount_max = 1.25
	sparks.scale_amount_curve = _make_taper_curve(1.0, 0.7, 0.05)
	sparks.color_ramp = _make_gradient(
		[
			Color(0.86, 0.56, 1.0, 1.0),
			Color(0.54, 0.14, 0.96, 0.90),
			Color(0.22, 0.04, 0.46, 0.0),
		],
		[0.0, 0.48, 1.0]
	)
	rig.add_child(sparks)


static func _build_poison_vfx(rig: Node3D, radius: float, is_projectile: bool) -> void:
	# 1. Heavy gravity-driven glowing acidic green drips falling straight off the projectile/weapon/target
	var drips: CPUParticles3D = CPUParticles3D.new()
	drips.name = "AcidDripParticles"
	drips.mesh = _get_acid_drop_mesh()
	drips.material_override = _make_particle_mat(Color(0.44, 1.0, 0.22, 1.0), true, true)
	drips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drips.local_coords = false
	drips.amount = _particle_amount(22 if is_projectile else 12)
	drips.lifetime = 0.52 if is_projectile else 0.62
	drips.preprocess = 0.1
	drips.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drips.emission_sphere_radius = maxf(0.08, radius * 0.78)
	drips.direction = Vector3(0.0, -1.0, 0.0)
	drips.spread = 28.0
	drips.gravity = Vector3(0.0, -13.5, 0.0)
	drips.initial_velocity_min = 0.35
	drips.initial_velocity_max = 1.15
	drips.scale_amount_min = 0.88 if is_projectile else 0.80
	drips.scale_amount_max = 1.42 if is_projectile else 1.25
	drips.scale_amount_curve = _make_taper_curve(0.95, 1.1, 0.25)
	drips.color_ramp = _make_gradient(
		[
			Color(0.62, 1.0, 0.28, 0.98),
			Color(0.24, 0.92, 0.18, 0.92),
			Color(0.14, 0.58, 0.10, 0.0),
		],
		[0.0, 0.62, 1.0]
	)
	rig.add_child(drips)

	# 2. Bubbling toxic emerald mist rising slightly off the acid
	var fumes: CPUParticles3D = CPUParticles3D.new()
	fumes.name = "PoisonFumeParticles"
	fumes.mesh = _get_poison_fume_mesh()
	fumes.material_override = _make_particle_mat(Color(0.32, 0.94, 0.26, 1.0), true, true)
	fumes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fumes.local_coords = false
	fumes.amount = _particle_amount(10 if is_projectile else 7)
	fumes.lifetime = 0.58
	fumes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fumes.emission_sphere_radius = maxf(0.08, radius * 0.72)
	fumes.direction = Vector3(0.0, 1.0, 0.0)
	fumes.spread = 45.0
	fumes.gravity = Vector3(0.0, 1.4, 0.0)
	fumes.initial_velocity_min = 0.25
	fumes.initial_velocity_max = 0.75
	fumes.scale_amount_min = 0.65
	fumes.scale_amount_max = 1.15
	fumes.scale_amount_curve = _make_taper_curve(0.6, 1.15, 0.2)
	fumes.color_ramp = _make_gradient(
		[
			Color(0.45, 0.98, 0.30, 0.55),
			Color(0.16, 0.68, 0.18, 0.0),
		],
		[0.0, 1.0]
	)
	rig.add_child(fumes)


static func _build_void_vfx(rig: Node3D, radius: float, is_projectile: bool) -> void:
	# 1. Black Hole Event Horizon: pure light-absorbing pitch-black singularity sphere
	var core_r: float = clampf(radius * (0.72 if is_projectile else 0.54), 0.10, 0.42)
	var horizon_mesh: SphereMesh = SphereMesh.new()
	horizon_mesh.radius = core_r
	horizon_mesh.height = core_r * 2.0
	horizon_mesh.radial_segments = 24
	horizon_mesh.rings = 14
	var horizon_mat: StandardMaterial3D = StandardMaterial3D.new()
	horizon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	horizon_mat.albedo_color = Color(0.0, 0.0, 0.0, 1.0)
	horizon_mesh.material = horizon_mat
	var horizon_mi: MeshInstance3D = MeshInstance3D.new()
	horizon_mi.name = "BlackHoleHorizon"
	horizon_mi.mesh = horizon_mesh
	horizon_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(horizon_mi)

	# 2. Luminous tilted Accretion Disk (flattened plasma ring orbiting the event horizon)
	var disk_mesh: TorusMesh = TorusMesh.new()
	disk_mesh.inner_radius = core_r * 1.12
	disk_mesh.outer_radius = core_r * 2.15
	disk_mesh.rings = 32
	disk_mesh.ring_segments = 12
	var disk_mat: StandardMaterial3D = StandardMaterial3D.new()
	disk_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disk_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	disk_mat.albedo_color = Color(0.84, 0.48, 1.0, 0.88)
	disk_mesh.material = disk_mat
	var disk_mi: MeshInstance3D = MeshInstance3D.new()
	disk_mi.name = "AccretionDisk"
	disk_mi.mesh = disk_mesh
	disk_mi.scale = Vector3(1.0, 0.16, 1.0)
	disk_mi.rotation_degrees = Vector3(18.0, 0.0, -14.0)
	disk_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(disk_mi)

	# 3. Gravitational Lensing Halo (thin perpendicular light-bent photon ring)
	var lens_mesh: TorusMesh = TorusMesh.new()
	lens_mesh.inner_radius = core_r * 1.04
	lens_mesh.outer_radius = core_r * 1.32
	lens_mesh.rings = 28
	lens_mesh.ring_segments = 10
	var lens_mat: StandardMaterial3D = StandardMaterial3D.new()
	lens_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lens_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lens_mat.albedo_color = Color(0.96, 0.80, 1.0, 0.62)
	lens_mesh.material = lens_mat
	var lens_mi: MeshInstance3D = MeshInstance3D.new()
	lens_mi.name = "LensingHalo"
	lens_mi.mesh = lens_mesh
	lens_mi.scale = Vector3(1.0, 0.22, 1.0)
	lens_mi.rotation_degrees = Vector3(84.0, 12.0, 10.0)
	lens_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rig.add_child(lens_mi)

	# 4. Inward-spiraling accretion stardust pulled into the singularity
	var motes: CPUParticles3D = CPUParticles3D.new()
	motes.name = "VoidMotes"
	motes.mesh = _get_spark_mesh()
	motes.material_override = _make_particle_mat(Color(0.82, 0.42, 1.0, 1.0), true, true)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.local_coords = false
	motes.amount = _particle_amount(22 if is_projectile else 14)
	motes.lifetime = 0.45 if is_projectile else 0.60
	motes.preprocess = 0.1
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = maxf(0.16, core_r * 2.4)
	motes.direction = Vector3(0.0, 0.0, 0.0)
	motes.spread = 180.0
	motes.gravity = Vector3.ZERO
	motes.radial_accel_min = -7.5
	motes.radial_accel_max = -4.2
	motes.tangential_accel_min = 2.6
	motes.tangential_accel_max = 4.4
	motes.initial_velocity_min = 0.2
	motes.initial_velocity_max = 0.7
	motes.angular_velocity_min = -240.0
	motes.angular_velocity_max = 240.0
	motes.scale_amount_min = 0.65
	motes.scale_amount_max = 1.15
	motes.scale_amount_curve = _make_taper_curve(0.95, 0.75, 0.02)
	motes.color_ramp = _make_gradient(
		[
			Color(0.95, 0.72, 1.0, 0.96),
			Color(0.46, 0.12, 0.82, 0.86),
			Color(0.02, 0.0, 0.06, 0.0),
		],
		[0.0, 0.55, 1.0]
	)
	rig.add_child(motes)


## Spawns a jagged 3D lightning bolt snapping between two world positions (e.g. Lightning Chain).
static func spawn_lightning_arc(
	parent: Node,
	start_pos: Vector3,
	end_pos: Vector3,
	color: Color = Color(0.66, 0.24, 1.0, 1.0),
	duration: float = 0.24,
	thickness: float = 0.052,
	branches: int = 2
) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	var arc: LightningTendrils = LightningTendrils.new()
	parent.add_child(arc)
	arc.global_position = (start_pos + end_pos) * 0.5
	var eff_branches: int = mini(branches, 1) if GameState.is_mobile_platform() else branches
	arc.setup_arc(start_pos, end_pos, color, duration, thickness, eff_branches)


## Spawns a one-shot elemental impact/explosion burst at world_pos and auto-frees it.
static func spawn_impact_burst(
	parent: Node,
	world_pos: Vector3,
	elem_type: String,
	scale_mult: float = 1.0
) -> void:
	if parent == null or not is_instance_valid(parent):
		return
	if not (elem_type in ["fire", "frost", "lightning", "poison", "void"]):
		return

	# Prune finished bursts and enforce strict cap so multi-target cleaves & AoEs stay 60fps
	var alive_bursts: Array = []
	for b in _active_bursts:
		if is_instance_valid(b):
			alive_bursts.append(b)
	_active_bursts = alive_bursts
	var max_bursts: int = MAX_ACTIVE_BURSTS_MOBILE if GameState.is_mobile_platform() else MAX_ACTIVE_BURSTS
	while _active_bursts.size() >= max_bursts:
		var oldest: Node = _active_bursts.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()

	var root: Node3D = Node3D.new()
	parent.add_child(root)
	root.global_position = world_pos
	_active_bursts.append(root)

	var burst: CPUParticles3D = CPUParticles3D.new()
	burst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	burst.one_shot = true
	burst.explosiveness = 0.88
	burst.local_coords = false
	burst.spread = 180.0
	burst.scale_amount_min = 0.9 * scale_mult
	burst.scale_amount_max = 1.55 * scale_mult
	burst.scale_amount_curve = _make_taper_curve(1.05, 0.9, 0.05)

	var col: Color = get_element_color(elem_type)

	var impact_tendrils: LightningTendrils = null
	match elem_type:
		"fire":
			burst.mesh = _get_flame_mesh()
			burst.material_override = _make_particle_mat(Color(1.0, 0.88, 0.55, 1.0), true, true)
			burst.amount = _particle_amount(maxi(6, int(round(12 * scale_mult))))
			burst.lifetime = 0.44
			burst.gravity = Vector3(0.0, 4.2, 0.0)
			burst.initial_velocity_min = 2.2 * scale_mult
			burst.initial_velocity_max = 5.0 * scale_mult
			burst.color_ramp = _make_gradient(
				[Color(1.0, 0.95, 0.5, 1.0), Color(1.0, 0.42, 0.08, 0.85), Color(0.25, 0.14, 0.12, 0.0)],
				[0.0, 0.5, 1.0]
			)
			# Extra smoke ring burst for larger fire explosions
			if scale_mult >= 1.0:
				var smoke: CPUParticles3D = CPUParticles3D.new()
				smoke.mesh = _get_smoke_mesh()
				smoke.material_override = _make_particle_mat(Color(0.20, 0.18, 0.18, 1.0), true, true)
				smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				smoke.one_shot = true
				smoke.explosiveness = 0.85
				smoke.local_coords = false
				smoke.amount = _particle_amount(maxi(5, int(round(8 * scale_mult))))
				smoke.lifetime = 0.62
				smoke.spread = 160.0
				smoke.gravity = Vector3(0.0, 2.8, 0.0)
				smoke.initial_velocity_min = 1.4 * scale_mult
				smoke.initial_velocity_max = 3.2 * scale_mult
				smoke.scale_amount_min = 1.0 * scale_mult
				smoke.scale_amount_max = 1.8 * scale_mult
				smoke.color_ramp = _make_gradient(
					[Color(0.28, 0.22, 0.20, 0.60), Color(0.10, 0.10, 0.11, 0.0)],
					[0.0, 1.0]
				)
				root.add_child(smoke)
				smoke.emitting = true

		"frost":
			burst.mesh = _get_snow_mesh()
			burst.material_override = _make_particle_mat(Color(0.84, 0.98, 1.0, 1.0), true, true)
			burst.amount = _particle_amount(maxi(6, int(round(14 * scale_mult))))
			burst.lifetime = 0.56
			burst.gravity = Vector3(0.0, -3.4, 0.0)
			burst.initial_velocity_min = 1.8 * scale_mult
			burst.initial_velocity_max = 4.4 * scale_mult
			burst.color_ramp = _make_gradient(
				[Color(0.96, 1.0, 1.0, 1.0), Color(0.50, 0.90, 1.0, 0.8), Color(0.42, 0.82, 1.0, 0.0)],
				[0.0, 0.55, 1.0]
			)

		"lightning":
			burst.mesh = _get_spark_mesh()
			burst.material_override = _make_particle_mat(Color(0.74, 0.34, 1.0, 1.0), true, true)
			burst.amount = _particle_amount(maxi(6, int(round(11 * scale_mult))))
			burst.lifetime = 0.34
			burst.gravity = Vector3(0.0, -2.0, 0.0)
			burst.initial_velocity_min = 3.0 * scale_mult
			burst.initial_velocity_max = 6.2 * scale_mult
			burst.color_ramp = _make_gradient(
				[Color(0.88, 0.58, 1.0, 1.0), Color(0.56, 0.14, 0.98, 0.88), Color(0.20, 0.03, 0.44, 0.0)],
				[0.0, 0.45, 1.0]
			)
			# Crackling burst of mini 3D dark-glowing purple lightning tendrils at impact point
			impact_tendrils = LightningTendrils.new()
			root.add_child(impact_tendrils)
			var impact_t_count: int = 2 if GameState.is_mobile_platform() else maxi(3, int(round(4 * scale_mult)))
			impact_tendrils.setup_ambient(
				impact_t_count,
				0.18 * scale_mult,
				0.55 * scale_mult,
				1.25 * scale_mult,
				Color(0.66, 0.24, 1.0, 1.0),
				0.040 * scale_mult
			)

		"poison":
			burst.mesh = _get_acid_drop_mesh()
			burst.material_override = _make_particle_mat(Color(0.44, 1.0, 0.24, 1.0), true, true)
			burst.amount = _particle_amount(maxi(6, int(round(13 * scale_mult))))
			burst.lifetime = 0.50
			burst.direction = Vector3(0.0, 0.55, 0.0)
			burst.spread = 115.0
			burst.gravity = Vector3(0.0, -14.5, 0.0)
			burst.initial_velocity_min = 1.8 * scale_mult
			burst.initial_velocity_max = 4.4 * scale_mult
			burst.color_ramp = _make_gradient(
				[Color(0.62, 1.0, 0.28, 1.0), Color(0.24, 0.92, 0.16, 0.85), Color(0.14, 0.56, 0.10, 0.0)],
				[0.0, 0.55, 1.0]
			)

		"void":
			burst.mesh = _get_spark_mesh()
			burst.material_override = _make_particle_mat(Color(0.82, 0.26, 1.0, 1.0), true, true)
			burst.amount = _particle_amount(maxi(7, int(round(14 * scale_mult))))
			burst.lifetime = 0.48
			burst.gravity = Vector3(0.0, 0.4, 0.0)
			burst.radial_accel_min = -6.0 * scale_mult
			burst.radial_accel_max = -2.5 * scale_mult
			burst.initial_velocity_min = 2.6 * scale_mult
			burst.initial_velocity_max = 5.4 * scale_mult
			burst.color_ramp = _make_gradient(
				[Color(0.96, 0.46, 1.0, 1.0), Color(0.46, 0.08, 0.78, 0.90), Color(0.06, 0.02, 0.14, 0.0)],
				[0.0, 0.48, 1.0]
			)

	root.add_child(burst)
	burst.emitting = true

	# Rate-limit dynamic OmniLight3D impact flashes so multi-hit AoEs never exceed GL Compatibility light budgets
	var alive_lights: Array = []
	for l in _active_flash_lights:
		if is_instance_valid(l) and (l as OmniLight3D).visible:
			alive_lights.append(l)
	_active_flash_lights = alive_lights

	var flash: OmniLight3D = null
	if _active_flash_lights.size() < MAX_ACTIVE_FLASH_LIGHTS:
		flash = OmniLight3D.new()
		flash.light_color = col
		flash.light_energy = 2.4 * scale_mult
		flash.omni_range = 4.2 * scale_mult
		root.add_child(flash)
		_active_flash_lights.append(flash)

	var tree: SceneTree = parent.get_tree()
	if tree:
		tree.create_timer(0.20).timeout.connect(func() -> void:
			if flash != null and is_instance_valid(flash):
				flash.visible = false
			if is_instance_valid(impact_tendrils):
				impact_tendrils.visible = false
		)
		tree.create_timer(0.82).timeout.connect(func() -> void:
			if is_instance_valid(root):
				root.queue_free()
		)
