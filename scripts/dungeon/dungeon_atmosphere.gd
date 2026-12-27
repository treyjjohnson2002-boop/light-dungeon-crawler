class_name DungeonAtmosphere
extends Node3D
## Procedural 3D dungeon visual detail: flickering brazier sconces, central rune medallion,
## architectural wall trim, and drifting ambient dust/ember motes.

var _braziers: Array = []
var _flame_mats: Array = []
var _base_torch_energy: float = 2.6
var _rune_mat: StandardMaterial3D
var _dust_particles: CPUParticles3D
var _dust_mat: StandardMaterial3D
var _time: float = 0.0


func _ready() -> void:
	_build_architectural_trim()
	_build_central_rune_circle()
	_build_braziers()
	_build_ambient_dust()


func set_theme(torch_color: Color, torch_energy: float, accent_color: Color) -> void:
	_base_torch_energy = torch_energy
	for i in range(_braziers.size()):
		var b: Dictionary = _braziers[i]
		var light: OmniLight3D = b["light"]
		if is_instance_valid(light):
			light.light_color = torch_color
			light.light_energy = torch_energy
	for f_mat in _flame_mats:
		if f_mat is StandardMaterial3D:
			f_mat.albedo_color = torch_color.lightened(0.35)
			f_mat.emission = torch_color
	if _rune_mat:
		_rune_mat.albedo_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.35)
		_rune_mat.emission = accent_color
	if _dust_mat:
		_dust_mat.albedo_color = Color(torch_color.r, torch_color.g, torch_color.b, 0.65)
		_dust_mat.emission = torch_color


func _process(delta: float) -> void:
	_time += delta
	for i in range(_braziers.size()):
		var b: Dictionary = _braziers[i]
		var phase: float = _time * (5.8 + float(i) * 0.7) + float(i) * 1.9
		var flicker: float = sin(phase) * 0.12 + sin(phase * 2.3) * 0.07
		var light: OmniLight3D = b["light"]
		if is_instance_valid(light):
			light.light_energy = maxf(0.6, _base_torch_energy * (1.0 + flicker))
		var flame: MeshInstance3D = b["flame"]
		if is_instance_valid(flame):
			flame.scale = Vector3(1.0 + flicker * 0.35, 1.0 + flicker * 0.7, 1.0 + flicker * 0.35)
			flame.rotation.y += delta * 1.8

	if _rune_mat:
		_rune_mat.emission_energy_multiplier = 1.15 + sin(_time * 2.1) * 0.35


func _build_architectural_trim() -> void:
	var trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.24, 0.23, 0.28, 1.0)
	trim_mat.metallic = 0.25
	trim_mat.roughness = 0.72
	DungeonTextures.apply_wall_texture(trim_mat, 0.65)

	# Upper stone cornice cap along West, East, and South walls
	var strips: Array = [
		{"pos": Vector3(-13.0, 3.3, 0.0), "size": Vector3(1.25, 0.26, 26.8)},
		{"pos": Vector3(13.0, 3.3, 0.0), "size": Vector3(1.25, 0.26, 26.8)},
		{"pos": Vector3(0.0, 3.3, 13.0), "size": Vector3(27.2, 0.26, 1.25)},
		{"pos": Vector3(-7.85, 3.3, -13.0), "size": Vector3(11.6, 0.26, 1.25)},
		{"pos": Vector3(7.85, 3.3, -13.0), "size": Vector3(11.6, 0.26, 1.25)},
		# Floor perimeter stone curb
		{"pos": Vector3(-12.35, 0.14, 0.0), "size": Vector3(0.35, 0.28, 25.0)},
		{"pos": Vector3(12.35, 0.14, 0.0), "size": Vector3(0.35, 0.28, 25.0)},
		{"pos": Vector3(0.0, 0.14, 12.35), "size": Vector3(25.0, 0.28, 0.35)},
	]
	for spec in strips:
		var box: BoxMesh = BoxMesh.new()
		box.size = spec["size"]
		box.material = trim_mat
		var inst: MeshInstance3D = MeshInstance3D.new()
		inst.mesh = box
		inst.position = spec["pos"]
		add_child(inst)


func _build_central_rune_circle() -> void:
	_rune_mat = StandardMaterial3D.new()
	_rune_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_rune_mat.albedo_color = Color(0.35, 0.82, 1.0, 0.32)
	_rune_mat.emission_enabled = true
	_rune_mat.emission = Color(0.35, 0.82, 1.0, 1.0)
	_rune_mat.emission_energy_multiplier = 1.3

	# Outer inlaid octagonal ring built from 8 glowing floor segments
	var radius: float = 4.2
	for i in range(8):
		var angle: float = (TAU / 8.0) * float(i)
		var seg_mesh: BoxMesh = BoxMesh.new()
		seg_mesh.size = Vector3(2.9, 0.03, 0.16)
		seg_mesh.material = _rune_mat
		var seg: MeshInstance3D = MeshInstance3D.new()
		seg.mesh = seg_mesh
		seg.position = Vector3(sin(angle) * radius, 0.02, cos(angle) * radius)
		seg.rotation.y = angle
		add_child(seg)

	# Inner diamond medallion
	for i in range(4):
		var angle: float = (TAU / 4.0) * float(i) + PI * 0.25
		var seg_mesh: BoxMesh = BoxMesh.new()
		seg_mesh.size = Vector3(1.85, 0.03, 0.12)
		seg_mesh.material = _rune_mat
		var seg: MeshInstance3D = MeshInstance3D.new()
		seg.mesh = seg_mesh
		seg.position = Vector3(sin(angle) * 1.5, 0.02, cos(angle) * 1.5)
		seg.rotation.y = angle
		add_child(seg)


func _build_braziers() -> void:
	var iron_mat: StandardMaterial3D = StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.18, 0.17, 0.2, 1.0)
	iron_mat.metallic = 0.72
	iron_mat.roughness = 0.42

	var positions: Array = [
		Vector3(-11.2, 0.0, -11.2),
		Vector3(11.2, 0.0, -11.2),
		Vector3(-11.2, 0.0, 11.2),
		Vector3(11.2, 0.0, 11.2),
		Vector3(-3.4, 0.0, -11.8),
		Vector3(3.4, 0.0, -11.8),
	]

	for pos in positions:
		var root: Node3D = Node3D.new()
		root.position = pos
		add_child(root)

		# Iron stand
		var stand_mesh: CylinderMesh = CylinderMesh.new()
		stand_mesh.top_radius = 0.16
		stand_mesh.bottom_radius = 0.28
		stand_mesh.height = 1.65
		stand_mesh.material = iron_mat
		var stand: MeshInstance3D = MeshInstance3D.new()
		stand.mesh = stand_mesh
		stand.position = Vector3(0.0, 0.82, 0.0)
		root.add_child(stand)

		# Bowl
		var bowl_mesh: CylinderMesh = CylinderMesh.new()
		bowl_mesh.top_radius = 0.46
		bowl_mesh.bottom_radius = 0.24
		bowl_mesh.height = 0.34
		bowl_mesh.material = iron_mat
		var bowl: MeshInstance3D = MeshInstance3D.new()
		bowl.mesh = bowl_mesh
		bowl.position = Vector3(0.0, 1.72, 0.0)
		root.add_child(bowl)

		# Glowing animated flame crystal
		var f_mat: StandardMaterial3D = StandardMaterial3D.new()
		f_mat.albedo_color = Color(1.0, 0.85, 0.45, 1.0)
		f_mat.emission_enabled = true
		f_mat.emission = Color(1.0, 0.62, 0.24, 1.0)
		f_mat.emission_energy_multiplier = 3.2
		_flame_mats.append(f_mat)

		var flame_mesh: BoxMesh = BoxMesh.new()
		flame_mesh.size = Vector3(0.32, 0.56, 0.32)
		flame_mesh.material = f_mat
		var flame: MeshInstance3D = MeshInstance3D.new()
		flame.mesh = flame_mesh
		flame.position = Vector3(0.0, 2.15, 0.0)
		flame.rotation = Vector3(deg_to_rad(12.0), deg_to_rad(45.0), deg_to_rad(12.0))
		root.add_child(flame)

		var light: OmniLight3D = OmniLight3D.new()
		light.position = Vector3(0.0, 2.75, 0.0)
		light.light_color = Color(1.0, 0.65, 0.3, 1.0)
		light.light_energy = _base_torch_energy
		light.omni_range = 13.0
		root.add_child(light)

		_braziers.append({"light": light, "flame": flame})


func _build_ambient_dust() -> void:
	_dust_particles = CPUParticles3D.new()
	_dust_particles.position = Vector3(0.0, 0.6, 0.0)
	_dust_particles.amount = 36
	_dust_particles.lifetime = 4.8
	_dust_particles.preprocess = 2.0
	_dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust_particles.emission_box_extents = Vector3(11.5, 0.4, 11.5)
	_dust_particles.direction = Vector3(0.0, 1.0, 0.0)
	_dust_particles.spread = 28.0
	_dust_particles.gravity = Vector3(0.0, 0.12, 0.0)
	_dust_particles.initial_velocity_min = 0.25
	_dust_particles.initial_velocity_max = 0.65

	_dust_mat = StandardMaterial3D.new()
	_dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_dust_mat.albedo_color = Color(1.0, 0.78, 0.48, 0.6)
	_dust_mat.emission_enabled = true
	_dust_mat.emission = Color(1.0, 0.68, 0.35, 1.0)
	_dust_mat.emission_energy_multiplier = 2.0

	var mote: BoxMesh = BoxMesh.new()
	mote.size = Vector3(0.07, 0.07, 0.07)
	mote.material = _dust_mat
	_dust_particles.mesh = mote
	add_child(_dust_particles)
