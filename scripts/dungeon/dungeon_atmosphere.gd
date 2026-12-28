class_name DungeonAtmosphere
extends Node3D
## Dynamic per-room 3D dungeon architecture, ceiling art, vaulted ribs/stalactites,
## theme-matched perimeter props (Cave -> Ruins -> Fortress -> Citadel),
## randomized floor relief & terrain cover clusters, flickering braziers, and dust motes.

var _dynamic_root: Node3D
var _braziers: Array = []
var _flame_mats: Array = []
var _chandelier_lights: Array = []
var _base_torch_energy: float = 2.6
var _rune_mat: StandardMaterial3D
var _dust_particles: CPUParticles3D
var _dust_mat: StandardMaterial3D
var _time: float = 0.0
var _flair_orbiters: Array = []
var _flair_lights: Array = []
var _flair_mats: Array = []
var _flair_embers: CPUParticles3D
var _surreal_floaters: Array = []


func _ready() -> void:
	_build_ambient_dust()


func rebuild_for_room(
	room_size: Vector2,
	wall_height: float,
	theme_id: String,
	wall_color: Color,
	torch_color: Color,
	torch_energy: float,
	accent_color: Color,
	avoid_points: Array,
	is_boss: bool = false,
	is_entrance_room: bool = false,
	skip_random_terrain: bool = false,
	has_open_south_entry: bool = false,
	boss_theme: String = ""
) -> void:
	if _dynamic_root and is_instance_valid(_dynamic_root):
		_dynamic_root.queue_free()
	_dynamic_root = Node3D.new()
	_dynamic_root.name = "RoomDecor"
	add_child(_dynamic_root)

	_braziers.clear()
	_flame_mats.clear()
	_chandelier_lights.clear()
	_flair_orbiters.clear()
	_flair_lights.clear()
	_flair_mats.clear()
	_flair_embers = null
	_surreal_floaters.clear()
	_rune_mat = null
	_base_torch_energy = torch_energy

	var half_w: float = room_size.x * 0.5
	var half_d: float = room_size.y * 0.5

	_build_ceiling_and_vaults(room_size, wall_height, theme_id, wall_color, torch_color, accent_color, is_boss, is_entrance_room)
	_build_architectural_trim(half_w, half_d, wall_height, theme_id, wall_color, has_open_south_entry)
	_build_south_entrance_arch(half_d, theme_id, wall_color, is_entrance_room, has_open_south_entry)
	_build_wall_depth_relief(half_w, half_d, wall_height, theme_id, wall_color, accent_color)
	_build_floor_relief_and_runes(half_w, half_d, theme_id, wall_color, accent_color, is_boss)
	if not boss_theme.is_empty():
		_build_boss_room_decor(half_w, half_d, wall_height, boss_theme, accent_color)
	if is_boss or not boss_theme.is_empty():
		_build_boss_flair(half_w, half_d, wall_height, accent_color, torch_color)
	if not is_boss and not skip_random_terrain:
		_build_randomized_terrain_features(half_w, half_d, theme_id, wall_color, accent_color, avoid_points)
	_build_surreal_decor(half_w, half_d, wall_height, accent_color, is_boss)
	_build_braziers(half_w, half_d, theme_id, torch_color, torch_energy)

	if _dust_particles:
		_dust_particles.emission_box_extents = Vector3(maxf(4.0, half_w - 1.4), 0.6, maxf(4.0, half_d - 1.4))
		_dust_particles.position = Vector3(0.0, 0.85, 0.0)

	set_theme(torch_color, torch_energy, accent_color)


func set_theme(torch_color: Color, torch_energy: float, accent_color: Color) -> void:
	_base_torch_energy = torch_energy
	for i in range(_braziers.size()):
		var b: Dictionary = _braziers[i]
		var light: OmniLight3D = b["light"]
		if is_instance_valid(light):
			light.light_color = torch_color
			light.light_energy = torch_energy
	for c_light in _chandelier_lights:
		if is_instance_valid(c_light):
			c_light.light_color = torch_color.lerp(Color(1.0, 0.88, 0.62, 1.0), 0.3)
			c_light.light_energy = torch_energy * 0.72
	for f_mat in _flame_mats:
		if f_mat is StandardMaterial3D:
			f_mat.albedo_color = torch_color.lightened(0.35)
			f_mat.emission = torch_color
	if _rune_mat:
		_rune_mat.albedo_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.36)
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

	# Surreal floaters: bob, sway and slowly turn
	for f in _surreal_floaters:
		var fn: Node3D = f["node"]
		if is_instance_valid(fn):
			fn.position.y = float(f["y"]) + sin(_time * float(f["speed"]) + float(f["phase"])) * float(f["amp"])
			fn.rotation.y += delta * float(f["spin"])
			fn.rotation.z = sin(_time * 0.6 + float(f["phase"])) * 0.12

	# Boss flair animation
	for o in _flair_orbiters:
		var node: Node3D = o["node"]
		if is_instance_valid(node):
			var a: float = _time * float(o["speed"]) + float(o["phase"])
			var r: float = float(o["radius"])
			node.position = Vector3(cos(a) * r, float(o["height"]) + sin(_time * 1.7 + float(o["phase"])) * 0.35, sin(a) * r)
			node.rotation.y += delta * 2.2
			node.rotation.x += delta * 0.9
	var pulse: float = 0.5 + 0.5 * sin(_time * 2.4)
	for m in _flair_mats:
		if m is StandardMaterial3D:
			m.emission_energy_multiplier = 1.6 + pulse * 2.2
	for l in _flair_lights:
		if is_instance_valid(l):
			l.light_energy = 1.4 + pulse * 1.8


func _build_ceiling_and_vaults(
	room_size: Vector2,
	wall_height: float,
	theme_id: String,
	wall_color: Color,
	torch_color: Color,
	accent_color: Color,
	is_boss: bool,
	is_entrance_room: bool
) -> void:
	var half_w: float = room_size.x * 0.5
	var half_d: float = room_size.y * 0.5

	# Downward-facing ceiling slab with custom procedural Ceiling Art.
	# Backface culling makes it invisible when the 3rd-person camera is above it,
	# while fully showcasing the artwork from below in First-Person and lowered 3rd-Person.
	var ceil_tint: Color = wall_color.lightened(0.28)
	var ceil_scale: float = 0.22 if theme_id == "cave" else (0.19 if theme_id == "citadel" else 0.21)
	var ceil_mat: ShaderMaterial = DungeonTextures.create_ceiling_art_material(ceil_tint, theme_id, ceil_scale)

	var ceil_plane: PlaneMesh = PlaneMesh.new()
	ceil_plane.size = Vector2(room_size.x + 1.2, room_size.y + 1.2)
	ceil_plane.material = ceil_mat

	var ceil_inst: MeshInstance3D = MeshInstance3D.new()
	ceil_inst.mesh = ceil_plane
	ceil_inst.position = Vector3(0.0, wall_height, 0.0)
	ceil_inst.rotation.x = PI
	ceil_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dynamic_root.add_child(ceil_inst)

	# Structural vault material (fades softly on camera side in 3rd-person, 100% solid in First-Person)
	var rib_tint: Color = wall_color.darkened(0.06).lightened(0.14)
	var rib_mat: ShaderMaterial = DungeonTextures.create_cutout_wall_material(
		rib_tint,
		0.52,
		0.14 if theme_id == "citadel" else 0.04,
		theme_id,
		4.2,
		0.08,
		true
	)

	if theme_id == "cave":
		# Natural rocky ceiling ledges & randomized stalactite clusters
		var stal_count: int = int(clampf((room_size.x * room_size.y) / 36.0, 8.0, 18.0))
		for i in range(stal_count):
			var sx: float = randf_range(-half_w + 1.8, half_w - 1.8)
			var sz: float = randf_range(-half_d + 1.8, half_d - 1.8)
			var st_h: float = randf_range(0.65, 1.55)
			var st_r: float = randf_range(0.26, 0.56)
			var cone: CylinderMesh = CylinderMesh.new()
			cone.top_radius = st_r
			cone.bottom_radius = 0.04
			cone.height = st_h
			cone.radial_segments = 6
			cone.material = rib_mat
			var st_inst: MeshInstance3D = MeshInstance3D.new()
			st_inst.mesh = cone
			st_inst.position = Vector3(sx, wall_height - st_h * 0.46, sz)
			st_inst.rotation = Vector3(randf_range(-0.1, 0.1), randf() * TAU, randf_range(-0.1, 0.1))
			st_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_dynamic_root.add_child(st_inst)

		# Cave Entrance Skylight Crack in Room 1 (sunlight/moonlight pouring into the cavern)
		if is_entrance_room:
			var sky_mat: StandardMaterial3D = StandardMaterial3D.new()
			sky_mat.albedo_color = Color(0.76, 0.92, 1.0, 1.0)
			sky_mat.emission_enabled = true
			sky_mat.emission = Color(0.62, 0.86, 1.0, 1.0)
			sky_mat.emission_energy_multiplier = 2.6
			var fissure: BoxMesh = BoxMesh.new()
			fissure.size = Vector3(4.2, 0.12, 2.2)
			fissure.material = sky_mat
			var fissure_inst: MeshInstance3D = MeshInstance3D.new()
			fissure_inst.mesh = fissure
			fissure_inst.position = Vector3(0.0, wall_height - 0.08, half_d * 0.25)
			fissure_inst.rotation.y = deg_to_rad(14.0)
			fissure_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_dynamic_root.add_child(fissure_inst)

			# Soft translucent sunbeam shaft descending from the cavern skylight
			var shaft_mat: StandardMaterial3D = StandardMaterial3D.new()
			shaft_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			shaft_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			shaft_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			shaft_mat.albedo_color = Color(0.72, 0.88, 1.0, 0.075)
			var shaft_mesh: CylinderMesh = CylinderMesh.new()
			shaft_mesh.top_radius = 1.5
			shaft_mesh.bottom_radius = 3.2
			shaft_mesh.height = wall_height - 0.3
			shaft_mesh.material = shaft_mat
			var shaft_inst: MeshInstance3D = MeshInstance3D.new()
			shaft_inst.mesh = shaft_mesh
			shaft_inst.position = Vector3(0.0, (wall_height - 0.3) * 0.5, half_d * 0.25)
			shaft_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_dynamic_root.add_child(shaft_inst)

	elif theme_id == "ruins":
		# Heavy dark oak cross-beams & stone wall corbels spanning East-West
		var wood_mat: ShaderMaterial = DungeonTextures.create_cutout_wall_material(
			Color(0.38, 0.25, 0.16, 1.0),
			0.65,
			0.05,
			"ruins",
			4.2,
			0.08,
			true
		)
		var beam_count: int = maxi(2, int(round(room_size.y / 6.2)))
		for i in range(beam_count):
			var t: float = float(i + 1) / float(beam_count + 1)
			var bz: float = lerpf(-half_d + 1.5, half_d - 1.5, t)
			var beam_box: BoxMesh = BoxMesh.new()
			beam_box.size = Vector3(room_size.x - 0.2, 0.42, 0.46)
			beam_box.material = wood_mat
			var beam: MeshInstance3D = MeshInstance3D.new()
			beam.mesh = beam_box
			beam.position = Vector3(0.0, wall_height - 0.24, bz)
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_dynamic_root.add_child(beam)

			# Angled timber knee braces at left & right walls
			for side in [-1.0, 1.0]:
				var brace_box: BoxMesh = BoxMesh.new()
				brace_box.size = Vector3(1.5, 0.26, 0.34)
				brace_box.material = wood_mat
				var brace: MeshInstance3D = MeshInstance3D.new()
				brace.mesh = brace_box
				brace.position = Vector3(side * (half_w - 0.9), wall_height - 0.82, bz)
				brace.rotation.z = side * deg_to_rad(38.0)
				brace.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_dynamic_root.add_child(brace)

	else:
		# Fortress & Citadel: Vaulted transverse stone arches + longitudinal ridge + chandeliers
		var arch_count: int = maxi(2, int(round(room_size.y / 6.8)))
		var key_col: Color = accent_color.lerp(Color(0.96, 0.78, 0.34, 1.0), 0.65) if theme_id == "citadel" else Color(0.62, 0.62, 0.70, 1.0)
		var key_mat: ShaderMaterial = DungeonTextures.create_cutout_wall_material(
			key_col,
			0.6,
			0.55,
			theme_id,
			4.2,
			0.35 if theme_id == "citadel" else 0.1,
			true
		)
		for i in range(arch_count):
			var t: float = float(i + 1) / float(arch_count + 1)
			var az: float = lerpf(-half_d + 2.0, half_d - 2.0, t)

			# Top transverse vault rib
			var top_rib: BoxMesh = BoxMesh.new()
			top_rib.size = Vector3(room_size.x - 0.2, 0.48, 0.56)
			top_rib.material = rib_mat
			var rib_inst: MeshInstance3D = MeshInstance3D.new()
			rib_inst.mesh = top_rib
			rib_inst.position = Vector3(0.0, wall_height - 0.26, az)
			rib_inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_dynamic_root.add_child(rib_inst)

			# Angled haunches descending smoothly into the side wall buttresses
			for side in [-1.0, 1.0]:
				var haunch_box: BoxMesh = BoxMesh.new()
				haunch_box.size = Vector3(2.2, 0.42, 0.52)
				haunch_box.material = rib_mat
				var haunch: MeshInstance3D = MeshInstance3D.new()
				haunch.mesh = haunch_box
				haunch.position = Vector3(side * (half_w - 1.15), wall_height - 0.95, az)
				haunch.rotation.z = side * deg_to_rad(36.0)
				haunch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_dynamic_root.add_child(haunch)

			# Carved gilded/glowing keystone boss at the crown of each arch
			var key_box: BoxMesh = BoxMesh.new()
			key_box.size = Vector3(0.72, 0.62, 0.72)
			key_box.material = key_mat
			var keystone: MeshInstance3D = MeshInstance3D.new()
			keystone.mesh = key_box
			keystone.position = Vector3(0.0, wall_height - 0.34, az)
			keystone.rotation.y = deg_to_rad(45.0)
			keystone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_dynamic_root.add_child(keystone)

		# Longitudinal spine rib along ceiling center
		var spine_box: BoxMesh = BoxMesh.new()
		spine_box.size = Vector3(0.52, 0.38, room_size.y - 0.2)
		spine_box.material = rib_mat
		var spine: MeshInstance3D = MeshInstance3D.new()
		spine.mesh = spine_box
		spine.position = Vector3(0.0, wall_height - 0.2, 0.0)
		spine.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dynamic_root.add_child(spine)

		# Hanging wrought-iron chandeliers (1 in normal fortress/citadel rooms, 2 in long/boss halls)
		var chand_z_list: Array = [0.0]
		if room_size.y >= 28.0 or is_boss:
			chand_z_list = [-half_d * 0.34, half_d * 0.28]
		for cz in chand_z_list:
			_spawn_chandelier(Vector3(0.0, wall_height, cz), theme_id, torch_color)


func _spawn_chandelier(anchor_pos: Vector3, theme_id: String, torch_color: Color) -> void:
	var iron_mat: ShaderMaterial = DungeonTextures.create_cutout_wall_material(
		Color(0.28, 0.24, 0.22, 1.0) if theme_id == "citadel" else Color(0.24, 0.24, 0.30, 1.0),
		0.75,
		0.72,
		theme_id,
		4.2,
		0.08,
		true
	)

	var gold_trim: ShaderMaterial = DungeonTextures.create_cutout_wall_material(
		Color(0.96, 0.78, 0.30, 1.0),
		0.75,
		0.78,
		theme_id,
		4.2,
		0.2,
		true
	)

	var root: Node3D = Node3D.new()
	root.position = anchor_pos
	_dynamic_root.add_child(root)

	var drop_len: float = 1.25
	var chain_mesh: CylinderMesh = CylinderMesh.new()
	chain_mesh.top_radius = 0.06
	chain_mesh.bottom_radius = 0.06
	chain_mesh.height = drop_len
	chain_mesh.material = iron_mat
	var chain: MeshInstance3D = MeshInstance3D.new()
	chain.mesh = chain_mesh
	chain.position = Vector3(0.0, -drop_len * 0.5, 0.0)
	chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(chain)

	# Chandelier ring built from 6 iron bars + glowing candle orbs
	var ring_r: float = 1.15 if theme_id == "citadel" else 0.92
	var flame_mat: StandardMaterial3D = StandardMaterial3D.new()
	flame_mat.albedo_color = torch_color.lightened(0.35)
	flame_mat.emission_enabled = true
	flame_mat.emission = torch_color
	flame_mat.emission_energy_multiplier = 3.0
	_flame_mats.append(flame_mat)

	for i in range(6):
		var a: float = (TAU / 6.0) * float(i)
		var bar_mesh: BoxMesh = BoxMesh.new()
		bar_mesh.size = Vector3(ring_r * 1.02, 0.12, 0.12)
		bar_mesh.material = gold_trim if theme_id == "citadel" else iron_mat
		var bar: MeshInstance3D = MeshInstance3D.new()
		bar.mesh = bar_mesh
		bar.position = Vector3(sin(a) * ring_r * 0.88, -drop_len, cos(a) * ring_r * 0.88)
		bar.rotation.y = a
		bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(bar)

		var candle_mesh: SphereMesh = SphereMesh.new()
		candle_mesh.radius = 0.11
		candle_mesh.height = 0.24
		candle_mesh.material = flame_mat
		var candle: MeshInstance3D = MeshInstance3D.new()
		candle.mesh = candle_mesh
		candle.position = Vector3(sin(a) * ring_r, -drop_len + 0.18, cos(a) * ring_r)
		candle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(candle)

	var c_light: OmniLight3D = OmniLight3D.new()
	c_light.position = Vector3(0.0, -drop_len - 0.3, 0.0)
	c_light.light_color = torch_color
	c_light.light_energy = _base_torch_energy * 0.72
	c_light.omni_range = 15.0
	root.add_child(c_light)
	_chandelier_lights.append(c_light)


func _build_architectural_trim(half_w: float, half_d: float, wall_height: float, theme_id: String, wall_color: Color, has_open_south_entry: bool = false) -> void:
	var trim_tint: Color = wall_color.darkened(0.12).lightened(0.16)
	var trim_mat: ShaderMaterial = DungeonTextures.create_cutout_wall_material(
		trim_tint,
		0.62,
		0.22 if theme_id != "cave" else 0.02,
		theme_id
	)
	var room_w: float = half_w * 2.0
	var room_d: float = half_d * 2.0
	var door_half: float = 2.2
	var north_seg_w: float = maxf(0.8, half_w - door_half + 0.6)
	var north_seg_x: float = door_half + north_seg_w * 0.5

	var strips: Array = [
		# Upper cornice molding along ceiling seam
		{"pos": Vector3(-half_w + 0.35, wall_height - 0.22, 0.0), "size": Vector3(0.65, 0.34, room_d + 0.4)},
		{"pos": Vector3(half_w - 0.35, wall_height - 0.22, 0.0), "size": Vector3(0.65, 0.34, room_d + 0.4)},
		{"pos": Vector3(0.0, wall_height - 0.22, half_d - 0.35), "size": Vector3(room_w + 0.4, 0.34, 0.65)},
		{"pos": Vector3(0.0, wall_height - 0.22, -half_d + 0.35), "size": Vector3(room_w + 0.4, 0.34, 0.65)},
		# Floor perimeter stone curb
		{"pos": Vector3(-half_w + 0.65, 0.14, 0.0), "size": Vector3(0.38, 0.28, room_d - 0.8)},
		{"pos": Vector3(half_w - 0.65, 0.14, 0.0), "size": Vector3(0.38, 0.28, room_d - 0.8)},
		{"pos": Vector3(-north_seg_x, 0.14, -half_d + 0.65), "size": Vector3(north_seg_w, 0.28, 0.38)},
		{"pos": Vector3(north_seg_x, 0.14, -half_d + 0.65), "size": Vector3(north_seg_w, 0.28, 0.38)},
	]
	if has_open_south_entry:
		strips.append({"pos": Vector3(-north_seg_x, 0.14, half_d - 0.65), "size": Vector3(north_seg_w, 0.28, 0.38)})
		strips.append({"pos": Vector3(north_seg_x, 0.14, half_d - 0.65), "size": Vector3(north_seg_w, 0.28, 0.38)})
	else:
		strips.append({"pos": Vector3(0.0, 0.14, half_d - 0.65), "size": Vector3(room_w - 0.8, 0.28, 0.38)})
	for spec in strips:
		var box: BoxMesh = BoxMesh.new()
		box.size = spec["size"]
		box.material = trim_mat
		var inst: MeshInstance3D = MeshInstance3D.new()
		inst.mesh = box
		inst.position = spec["pos"]
		_dynamic_root.add_child(inst)


func _build_south_entrance_arch(half_d: float, theme_id: String, wall_color: Color, is_entrance_room: bool, has_open_south_entry: bool = false) -> void:
	# Decorative entrance archway framing the south wall (left open when connected to a stone hallway!)
	var arch_mat: ShaderMaterial = DungeonTextures.create_cutout_wall_material(wall_color.lightened(0.08), 0.54, 0.1, theme_id)
	var recess_mat: StandardMaterial3D = StandardMaterial3D.new()
	recess_mat.albedo_color = Color(0.18, 0.26, 0.34, 1.0) if is_entrance_room else Color(0.04, 0.04, 0.06, 1.0)
	if is_entrance_room:
		recess_mat.emission_enabled = true
		recess_mat.emission = Color(0.28, 0.48, 0.68, 1.0)
		recess_mat.emission_energy_multiplier = 0.7

	var z_pos: float = half_d - 0.45
	for side in [-1.0, 1.0]:
		var jamb: BoxMesh = BoxMesh.new()
		jamb.size = Vector3(0.75, 3.6, 0.85)
		jamb.material = arch_mat
		var j_inst: MeshInstance3D = MeshInstance3D.new()
		j_inst.mesh = jamb
		j_inst.position = Vector3(side * 2.25, 1.8, z_pos)
		_dynamic_root.add_child(j_inst)

	var lintel: BoxMesh = BoxMesh.new()
	lintel.size = Vector3(5.4, 0.68, 0.95)
	lintel.material = arch_mat
	var l_inst: MeshInstance3D = MeshInstance3D.new()
	l_inst.mesh = lintel
	l_inst.position = Vector3(0.0, 3.65, z_pos)
	_dynamic_root.add_child(l_inst)

	if not has_open_south_entry:
		var backing: BoxMesh = BoxMesh.new()
		backing.size = Vector3(3.8, 3.3, 0.18)
		backing.material = recess_mat
		var b_inst: MeshInstance3D = MeshInstance3D.new()
		b_inst.mesh = backing
		b_inst.position = Vector3(0.0, 1.65, half_d - 0.56)
		_dynamic_root.add_child(b_inst)


func _build_wall_depth_relief(
	half_w: float,
	half_d: float,
	wall_height: float,
	theme_id: String,
	wall_color: Color,
	accent_color: Color
) -> void:
	var stone_mat: ShaderMaterial = DungeonTextures.create_cutout_wall_material(wall_color.lightened(0.14), 0.50, 0.06, theme_id)

	if theme_id == "cave":
		# Organic jagged rock wall outcrops & glowing cave crystal clusters along West/East walls
		var crystal_mat: StandardMaterial3D = StandardMaterial3D.new()
		crystal_mat.albedo_color = accent_color.lightened(0.25)
		crystal_mat.emission_enabled = true
		crystal_mat.emission = accent_color
		crystal_mat.emission_energy_multiplier = 1.9
		crystal_mat.roughness = 0.22

		var count_per_side: int = maxi(3, int(round(half_d / 3.4)))
		for side in [-1.0, 1.0]:
			for i in range(count_per_side):
				var t: float = (float(i) + 0.5) / float(count_per_side)
				var z_pos: float = lerpf(-half_d + 2.6, half_d - 2.6, t) + randf_range(-0.6, 0.6)
				var rw: float = randf_range(0.9, 1.65)
				var rh: float = randf_range(1.4, minf(wall_height - 0.8, 3.8))
				var rd: float = randf_range(1.6, 2.8)
				var rock_mesh: BoxMesh = BoxMesh.new()
				rock_mesh.size = Vector3(rw, rh, rd)
				rock_mesh.material = stone_mat
				var rock: MeshInstance3D = MeshInstance3D.new()
				rock.mesh = rock_mesh
				rock.position = Vector3(side * (half_w - rw * 0.35), rh * 0.48, z_pos)
				rock.rotation = Vector3(randf_range(-0.08, 0.08), randf_range(-0.22, 0.22), side * randf_range(-0.12, 0.06))
				_dynamic_root.add_child(rock)

				# Add glowing mineral crystal spires on ~60% of cave wall outcrops
				if randf() < 0.62:
					for c in range(2):
						var spire: CylinderMesh = CylinderMesh.new()
						spire.top_radius = 0.02
						spire.bottom_radius = randf_range(0.10, 0.16)
						spire.height = randf_range(0.55, 1.05)
						spire.radial_segments = 5
						spire.material = crystal_mat
						var c_inst: MeshInstance3D = MeshInstance3D.new()
						c_inst.mesh = spire
						c_inst.position = Vector3(
							side * (half_w - rw * 0.72),
							randf_range(0.55, 1.55),
							z_pos + randf_range(-0.55, 0.55)
						)
						c_inst.rotation = Vector3(randf_range(-0.35, 0.35), randf() * TAU, side * randf_range(0.25, 0.55))
						_dynamic_root.add_child(c_inst)

	else:
		# Architectural stone wall pilasters/buttresses along West & East walls
		var pilaster_count: int = maxi(2, int(round((half_d * 2.0) / 6.8)))
		var banner_mat: StandardMaterial3D = StandardMaterial3D.new()
		banner_mat.albedo_color = Color(0.58, 0.12, 0.18, 1.0) if theme_id == "citadel" else Color(0.18, 0.28, 0.54, 1.0)
		banner_mat.roughness = 0.85

		var gold_mat: StandardMaterial3D = StandardMaterial3D.new()
		gold_mat.albedo_color = Color(0.92, 0.76, 0.30, 1.0)
		gold_mat.metallic = 0.75
		gold_mat.roughness = 0.32

		var rune_strip_mat: StandardMaterial3D = StandardMaterial3D.new()
		rune_strip_mat.albedo_color = accent_color
		rune_strip_mat.emission_enabled = true
		rune_strip_mat.emission = accent_color
		rune_strip_mat.emission_energy_multiplier = 1.6

		for side in [-1.0, 1.0]:
			for i in range(pilaster_count):
				var t: float = float(i + 1) / float(pilaster_count + 1)
				var pz: float = lerpf(-half_d + 2.0, half_d - 2.0, t)

				var pil_box: BoxMesh = BoxMesh.new()
				pil_box.size = Vector3(0.75, wall_height - 0.3, 0.85)
				pil_box.material = stone_mat
				var pil: MeshInstance3D = MeshInstance3D.new()
				pil.mesh = pil_box
				pil.position = Vector3(side * (half_w - 0.58), (wall_height - 0.3) * 0.5, pz)
				_dynamic_root.add_child(pil)

				if theme_id == "citadel":
					var strip_box: BoxMesh = BoxMesh.new()
					strip_box.size = Vector3(0.08, wall_height - 1.6, 0.12)
					strip_box.material = rune_strip_mat
					var strip: MeshInstance3D = MeshInstance3D.new()
					strip.mesh = strip_box
					strip.position = Vector3(side * (half_w - 0.98), wall_height * 0.48, pz)
					_dynamic_root.add_child(strip)

				# Hang fortress/citadel tapestries between pilasters
				if (theme_id == "fortress" or theme_id == "citadel") and i < pilaster_count:
					var bz: float = pz + (half_d * 2.0 - 4.0) / float(pilaster_count + 1) * 0.5
					if absf(bz) < half_d - 2.2:
						var cloth: BoxMesh = BoxMesh.new()
						cloth.size = Vector3(0.06, 2.35, 1.05)
						cloth.material = banner_mat
						var cloth_inst: MeshInstance3D = MeshInstance3D.new()
						cloth_inst.mesh = cloth
						cloth_inst.position = Vector3(side * (half_w - 0.56), minf(wall_height - 1.85, 3.65), bz)
						_dynamic_root.add_child(cloth_inst)

						var rod: BoxMesh = BoxMesh.new()
						rod.size = Vector3(0.14, 0.1, 1.32)
						rod.material = gold_mat
						var rod_inst: MeshInstance3D = MeshInstance3D.new()
						rod_inst.mesh = rod
						rod_inst.position = Vector3(side * (half_w - 0.58), minf(wall_height - 0.65, 4.85), bz)
						_dynamic_root.add_child(rod_inst)


func _build_floor_relief_and_runes(
	half_w: float,
	half_d: float,
	theme_id: String,
	wall_color: Color,
	accent_color: Color,
	is_boss: bool
) -> void:
	if theme_id == "cave":
		# Organic mossy patches & glistening cave puddles (walkable low relief)
		var moss_mat: StandardMaterial3D = StandardMaterial3D.new()
		moss_mat.albedo_color = Color(0.16, 0.30, 0.18, 1.0)
		moss_mat.roughness = 0.94

		var puddle_mat: StandardMaterial3D = StandardMaterial3D.new()
		puddle_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puddle_mat.albedo_color = Color(0.14, 0.28, 0.34, 0.52)
		puddle_mat.roughness = 0.12
		puddle_mat.metallic = 0.25

		for i in range(6):
			var px: float = randf_range(-half_w + 2.2, half_w - 2.2)
			var pz: float = randf_range(-half_d + 2.4, half_d - 2.4)
			var disc: CylinderMesh = CylinderMesh.new()
			var r: float = randf_range(1.1, 2.3)
			disc.top_radius = r
			disc.bottom_radius = r * 1.06
			disc.height = 0.03
			disc.radial_segments = 9
			disc.material = puddle_mat if (i % 2 == 0) else moss_mat
			var d_inst: MeshInstance3D = MeshInstance3D.new()
			d_inst.mesh = disc
			d_inst.position = Vector3(px, 0.016, pz)
			d_inst.scale = Vector3(randf_range(0.75, 1.35), 1.0, randf_range(0.75, 1.35))
			d_inst.rotation.y = randf() * TAU
			_dynamic_root.add_child(d_inst)
	else:
		# Architectural floor details: runner aisle / floor grates / central rune medallion
		if theme_id == "ruins":
			var grate_mat: StandardMaterial3D = StandardMaterial3D.new()
			grate_mat.albedo_color = Color(0.16, 0.15, 0.18, 1.0)
			grate_mat.metallic = 0.65
			grate_mat.roughness = 0.55
			for i in range(3):
				var gx: float = randf_range(-half_w + 3.2, half_w - 3.2)
				var gz: float = randf_range(-half_d + 3.5, half_d - 3.5)
				var grate: BoxMesh = BoxMesh.new()
				grate.size = Vector3(1.9, 0.035, 1.9)
				grate.material = grate_mat
				var g_inst: MeshInstance3D = MeshInstance3D.new()
				g_inst.mesh = grate
				g_inst.position = Vector3(gx, 0.02, gz)
				_dynamic_root.add_child(g_inst)
		else:
			# Fortress / Citadel grand central stone runner leading from South entrance to North Gate
			var runner_mat: StandardMaterial3D = StandardMaterial3D.new()
			runner_mat.albedo_color = Color(0.36, 0.11, 0.15, 1.0) if theme_id == "citadel" else Color(0.18, 0.22, 0.34, 1.0)
			runner_mat.roughness = 0.82
			var runner: BoxMesh = BoxMesh.new()
			runner.size = Vector3(3.2, 0.028, maxf(6.0, half_d * 2.0 - 2.6))
			runner.material = runner_mat
			var r_inst: MeshInstance3D = MeshInstance3D.new()
			r_inst.mesh = runner
			r_inst.position = Vector3(0.0, 0.015, 0.0)
			_dynamic_root.add_child(r_inst)

			# Gold/bronze runner edging strips
			var edge_mat: StandardMaterial3D = StandardMaterial3D.new()
			edge_mat.albedo_color = Color(0.84, 0.68, 0.28, 1.0) if theme_id == "citadel" else Color(0.50, 0.52, 0.60, 1.0)
			edge_mat.metallic = 0.55
			edge_mat.roughness = 0.4
			for side in [-1.0, 1.0]:
				var strip: BoxMesh = BoxMesh.new()
				strip.size = Vector3(0.14, 0.034, maxf(6.0, half_d * 2.0 - 2.6))
				strip.material = edge_mat
				var s_inst: MeshInstance3D = MeshInstance3D.new()
				s_inst.mesh = strip
				s_inst.position = Vector3(side * 1.62, 0.018, 0.0)
				_dynamic_root.add_child(s_inst)

		# Glowing central rune medallion (sized gently to fit smaller or larger rooms)
		_rune_mat = StandardMaterial3D.new()
		_rune_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_rune_mat.albedo_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.35)
		_rune_mat.emission_enabled = true
		_rune_mat.emission = accent_color
		_rune_mat.emission_energy_multiplier = 1.35

		var radius: float = clampf(minf(half_w, half_d) * 0.32, 3.0, 5.2 if is_boss else 4.2)
		for i in range(8):
			var angle: float = (TAU / 8.0) * float(i)
			var seg_mesh: BoxMesh = BoxMesh.new()
			seg_mesh.size = Vector3(radius * 0.68, 0.03, 0.16)
			seg_mesh.material = _rune_mat
			var seg: MeshInstance3D = MeshInstance3D.new()
			seg.mesh = seg_mesh
			seg.position = Vector3(sin(angle) * radius, 0.025, cos(angle) * radius)
			seg.rotation.y = angle
			_dynamic_root.add_child(seg)

		for i in range(4):
			var angle: float = (TAU / 4.0) * float(i) + PI * 0.25
			var seg_mesh: BoxMesh = BoxMesh.new()
			seg_mesh.size = Vector3(radius * 0.44, 0.03, 0.12)
			seg_mesh.material = _rune_mat
			var seg: MeshInstance3D = MeshInstance3D.new()
			seg.mesh = seg_mesh
			seg.position = Vector3(sin(angle) * radius * 0.36, 0.025, cos(angle) * radius * 0.36)
			seg.rotation.y = angle
			_dynamic_root.add_child(seg)

	# Scattered low-profile floor stone slabs / pebbles for micro-depth in every biome
	var chip_mat: StandardMaterial3D = StandardMaterial3D.new()
	chip_mat.albedo_color = wall_color.darkened(0.08)
	chip_mat.roughness = 0.9
	for i in range(8):
		var sx: float = randf_range(-half_w + 1.8, half_w - 1.8)
		var sz: float = randf_range(-half_d + 1.8, half_d - 1.8)
		var chip: BoxMesh = BoxMesh.new()
		chip.size = Vector3(randf_range(0.32, 0.72), randf_range(0.05, 0.10), randf_range(0.28, 0.68))
		chip.material = chip_mat
		var c_inst: MeshInstance3D = MeshInstance3D.new()
		c_inst.mesh = chip
		c_inst.position = Vector3(sx, 0.03, sz)
		c_inst.rotation.y = randf() * TAU
		_dynamic_root.add_child(c_inst)


func _build_randomized_terrain_features(
	half_w: float,
	half_d: float,
	theme_id: String,
	wall_color: Color,
	accent_color: Color,
	avoid_points: Array
) -> void:
	# Place 2-4 randomized solid tactical terrain clusters safely clear of spawns, doors, and pillars
	var desired: int = randi_range(2, 4)
	var placed: Array = []
	var prop_mat: ShaderMaterial = DungeonTextures.create_cutout_wall_material(wall_color.lightened(0.16), 0.56, 0.06, theme_id)

	var crystal_mat: StandardMaterial3D = StandardMaterial3D.new()
	crystal_mat.albedo_color = accent_color.lightened(0.22)
	crystal_mat.emission_enabled = true
	crystal_mat.emission = accent_color
	crystal_mat.emission_energy_multiplier = 1.8

	var attempts: int = 0
	while placed.size() < desired and attempts < 45:
		attempts += 1
		var cx: float = randf_range(-half_w + 2.8, half_w - 2.8)
		var cz: float = randf_range(-half_d + 3.8, half_d - 4.2)
		var candidate: Vector3 = Vector3(cx, 0.0, cz)

		# Keep clear of direct center aisle right in front of North Gate & South Entrance
		if absf(cx) < 2.4 and (cz < -half_d + 5.0 or cz > half_d - 5.2):
			continue

		var blocked: bool = false
		for pt in avoid_points:
			if pt is Vector3:
				var d2: Vector2 = Vector2(cx - pt.x, cz - pt.z)
				if d2.length() < 3.1:
					blocked = true
					break
		if blocked:
			continue
		for prev in placed:
			if Vector2(cx - prev.x, cz - prev.z).length() < 4.2:
				blocked = true
				break
		if blocked:
			continue

		placed.append(candidate)
		_spawn_terrain_cluster(candidate, theme_id, prop_mat, crystal_mat)


func _spawn_terrain_cluster(pos: Vector3, theme_id: String, prop_mat: Material, accent_mat: StandardMaterial3D) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	_dynamic_root.add_child(body)

	var col_shape: BoxShape3D = BoxShape3D.new()
	if theme_id == "cave":
		# Layered jagged boulder & stalagmite outcrop with crystal accent
		col_shape.size = Vector3(1.55, 1.5, 1.55)
		var main_rock: CylinderMesh = CylinderMesh.new()
		main_rock.top_radius = 0.34
		main_rock.bottom_radius = 0.84
		main_rock.height = randf_range(1.25, 1.85)
		main_rock.radial_segments = 7
		main_rock.material = prop_mat
		var m_inst: MeshInstance3D = MeshInstance3D.new()
		m_inst.mesh = main_rock
		m_inst.position = Vector3(0.0, main_rock.height * 0.48, 0.0)
		m_inst.rotation.y = randf() * TAU
		body.add_child(m_inst)

		var sub_rock: BoxMesh = BoxMesh.new()
		sub_rock.size = Vector3(0.85, 0.68, 0.78)
		sub_rock.material = prop_mat
		var s_inst: MeshInstance3D = MeshInstance3D.new()
		s_inst.mesh = sub_rock
		s_inst.position = Vector3(0.42, 0.32, 0.36)
		s_inst.rotation = Vector3(0.14, randf() * TAU, -0.12)
		body.add_child(s_inst)

		var crystal: CylinderMesh = CylinderMesh.new()
		crystal.top_radius = 0.02
		crystal.bottom_radius = 0.14
		crystal.height = 0.85
		crystal.radial_segments = 5
		crystal.material = accent_mat
		var cr_inst: MeshInstance3D = MeshInstance3D.new()
		cr_inst.mesh = crystal
		cr_inst.position = Vector3(-0.36, 0.55, 0.25)
		cr_inst.rotation = Vector3(0.24, 0.6, 0.32)
		body.add_child(cr_inst)

	elif theme_id == "ruins":
		# Shattered ancient column drum + crumbled masonry base
		col_shape.size = Vector3(1.5, 1.4, 1.5)
		var plinth: BoxMesh = BoxMesh.new()
		plinth.size = Vector3(1.45, 0.42, 1.45)
		plinth.material = prop_mat
		var p_inst: MeshInstance3D = MeshInstance3D.new()
		p_inst.mesh = plinth
		p_inst.position = Vector3(0.0, 0.21, 0.0)
		p_inst.rotation.y = randf_range(-0.3, 0.3)
		body.add_child(p_inst)

		var stump: CylinderMesh = CylinderMesh.new()
		stump.top_radius = 0.46
		stump.bottom_radius = 0.52
		stump.height = randf_range(0.9, 1.45)
		stump.radial_segments = 10
		stump.material = prop_mat
		var st_inst: MeshInstance3D = MeshInstance3D.new()
		st_inst.mesh = stump
		st_inst.position = Vector3(-0.08, 0.42 + stump.height * 0.45, 0.05)
		st_inst.rotation = Vector3(randf_range(-0.14, 0.14), 0.0, randf_range(-0.14, 0.14))
		body.add_child(st_inst)

	else:
		# Fortress / Citadel carved stepped stone battlement plinth with glowing rune cap
		col_shape.size = Vector3(1.5, 1.5, 1.5)
		var base_box: BoxMesh = BoxMesh.new()
		base_box.size = Vector3(1.5, 0.42, 1.5)
		base_box.material = prop_mat
		var b_inst: MeshInstance3D = MeshInstance3D.new()
		b_inst.mesh = base_box
		b_inst.position = Vector3(0.0, 0.21, 0.0)
		body.add_child(b_inst)

		var mid_box: BoxMesh = BoxMesh.new()
		mid_box.size = Vector3(1.08, 1.05, 1.08)
		mid_box.material = prop_mat
		var m_inst: MeshInstance3D = MeshInstance3D.new()
		m_inst.mesh = mid_box
		m_inst.position = Vector3(0.0, 0.92, 0.0)
		body.add_child(m_inst)

		var cap_box: BoxMesh = BoxMesh.new()
		cap_box.size = Vector3(1.18, 0.14, 1.18)
		cap_box.material = accent_mat
		var c_inst: MeshInstance3D = MeshInstance3D.new()
		c_inst.mesh = cap_box
		c_inst.position = Vector3(0.0, 1.46, 0.0)
		body.add_child(c_inst)

	var col: CollisionShape3D = CollisionShape3D.new()
	col.shape = col_shape
	col.position = Vector3(0.0, col_shape.size.y * 0.5, 0.0)
	body.add_child(col)


func _build_braziers(half_w: float, half_d: float, theme_id: String, torch_color: Color, torch_energy: float) -> void:
	var iron_mat: StandardMaterial3D = StandardMaterial3D.new()
	iron_mat.albedo_color = Color(0.24, 0.18, 0.14, 1.0) if theme_id == "cave" else Color(0.18, 0.17, 0.21, 1.0)
	iron_mat.metallic = 0.25 if theme_id == "cave" else 0.72
	iron_mat.roughness = 0.65 if theme_id == "cave" else 0.42

	var ix: float = maxf(4.0, half_w - 1.75)
	var iz: float = maxf(4.0, half_d - 1.75)
	var positions: Array = [
		Vector3(-ix, 0.0, -iz),
		Vector3(ix, 0.0, -iz),
		Vector3(-ix, 0.0, iz),
		Vector3(ix, 0.0, iz),
		Vector3(-3.3, 0.0, -half_d + 1.25),
		Vector3(3.3, 0.0, -half_d + 1.25),
	]
	if half_d >= 12.5:
		positions.append(Vector3(-ix, 0.0, 0.0))
		positions.append(Vector3(ix, 0.0, 0.0))

	for pos in positions:
		var root: Node3D = Node3D.new()
		root.position = pos
		_dynamic_root.add_child(root)

		var stand_mesh: CylinderMesh = CylinderMesh.new()
		stand_mesh.top_radius = 0.16
		stand_mesh.bottom_radius = 0.28
		stand_mesh.height = 1.65
		stand_mesh.material = iron_mat
		var stand: MeshInstance3D = MeshInstance3D.new()
		stand.mesh = stand_mesh
		stand.position = Vector3(0.0, 0.82, 0.0)
		root.add_child(stand)

		var bowl_mesh: CylinderMesh = CylinderMesh.new()
		bowl_mesh.top_radius = 0.46
		bowl_mesh.bottom_radius = 0.24
		bowl_mesh.height = 0.34
		bowl_mesh.material = iron_mat
		var bowl: MeshInstance3D = MeshInstance3D.new()
		bowl.mesh = bowl_mesh
		bowl.position = Vector3(0.0, 1.72, 0.0)
		root.add_child(bowl)

		var f_mat: StandardMaterial3D = StandardMaterial3D.new()
		f_mat.albedo_color = torch_color.lightened(0.35)
		f_mat.emission_enabled = true
		f_mat.emission = torch_color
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
		light.light_color = torch_color
		light.light_energy = torch_energy
		light.omni_range = maxf(13.0, minf(half_w, half_d) * 1.25)
		root.add_child(light)

		_braziers.append({"light": light, "flame": flame})


func _build_ambient_dust() -> void:
	_dust_particles = CPUParticles3D.new()
	_dust_particles.position = Vector3(0.0, 0.85, 0.0)
	_dust_particles.amount = 40
	_dust_particles.lifetime = 4.8
	_dust_particles.preprocess = 2.0
	_dust_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust_particles.emission_box_extents = Vector3(11.5, 0.6, 11.5)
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


func _build_boss_room_decor(half_w: float, half_d: float, wall_height: float, boss_theme: String, accent_color: Color) -> void:
	if _dynamic_root == null:
		return

	match boss_theme:
		"spider":
			# Giant corner silk web drapes, glowing brood egg clusters along walls, and emerald venom floor pools
			var silk_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.76, 0.84, 0.76, 0.62), 0.0, 0.85, Color.BLACK, 0.0, true)
			var egg_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
				Color(0.36, 1.0, 0.28, 1.0), 0.08, 0.28,
				Color(0.24, 0.96, 0.18, 1.0), 2.2
			)
			var pool_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
				Color(0.16, 0.64, 0.22, 0.62), 0.12, 0.24,
				Color(0.20, 0.86, 0.24, 1.0), 1.35, true
			)
			var strand_mesh: ArrayMesh = LowPolyMeshes.beveled_block("boss_web_strand", Vector3(0.12, 6.2, 0.08), 0.02)
			var egg_mesh: ArrayMesh = LowPolyMeshes.lathe("boss_decor_egg", [
				Vector3(0.0, -0.34, 0.8), Vector3(0.28, -0.05, 1.0), Vector3(0.22, 0.24, 1.08), Vector3(0.0, 0.38, 1.1)
			], 6)
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var cx: float = sx * (half_w - 3.6)
					var cz: float = sz * (half_d - 3.6)
					# Angled corner web struts high above the ground
					for k in range(3):
						LowPolyMeshes.add_detail(
							_dynamic_root, "WebStrand_%s_%s_%d" % [str(sx), str(sz), k],
							strand_mesh, silk_mat,
							Vector3(cx - sx * float(k) * 0.7, wall_height - 1.8 - float(k) * 0.4, cz - sz * float(k) * 0.5),
							Vector3(sz * 38.0, float(k) * 24.0, -sx * 46.0)
						)
					# Glowing brood egg cluster near perimeter wall
					for e in range(3):
						LowPolyMeshes.add_detail(
							_dynamic_root, "WallEgg_%s_%s_%d" % [str(sx), str(sz), e],
							egg_mesh, egg_mat,
							Vector3(sx * (half_w - 2.3) - sx * float(e) * 0.52, 0.36 + float(e % 2) * 0.14, sz * (half_d - 4.8) - sz * float(e) * 0.45),
							Vector3(float(e) * 10.0, float(e) * 45.0, -sx * 14.0),
							Vector3.ONE * (0.9 + float(e) * 0.18)
						)
			# Shallow decorative venom floor puddles
			for p_pos in [Vector3(-6.2, 0.02, -4.5), Vector3(6.2, 0.02, -4.5), Vector3(0.0, 0.02, 4.8)]:
				var disc: CylinderMesh = CylinderMesh.new()
				disc.top_radius = 2.4
				disc.bottom_radius = 2.6
				disc.height = 0.03
				disc.radial_segments = 8
				disc.material = pool_mat
				var mi: MeshInstance3D = MeshInstance3D.new()
				mi.mesh = disc
				mi.position = p_pos
				_dynamic_root.add_child(mi)

		"serpent":
			# Sunken jade water basin inlay + 4 sculpted hooded Serpent Idol statues with glowing eyes
			var jade_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.08, 0.34, 0.30, 1.0), 0.25, 0.42)
			var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.88, 0.70, 0.24, 1.0), 0.72, 0.32)
			var water_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
				Color(0.08, 0.42, 0.44, 0.56), 0.18, 0.18,
				Color(0.14, 0.76, 0.70, 1.0), 0.95, true
			)
			var eye_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
				Color(0.28, 1.0, 0.78, 1.0), 0.1, 0.2,
				Color(0.20, 0.98, 0.72, 1.0), 3.2
			)
			# Sunken reflecting basin ring on floor
			var basin: CylinderMesh = CylinderMesh.new()
			basin.top_radius = 8.4
			basin.bottom_radius = 8.6
			basin.height = 0.028
			basin.radial_segments = 12
			basin.material = water_mat
			var b_mi: MeshInstance3D = MeshInstance3D.new()
			b_mi.mesh = basin
			b_mi.position = Vector3(0.0, 0.016, -1.5)
			_dynamic_root.add_child(b_mi)

			# 4 Perimeter Serpent Idol Statues facing the center
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var idol: Node3D = Node3D.new()
					var ix: float = sx * (half_w - 3.6)
					var iz: float = sz * (half_d - 4.2)
					idol.position = Vector3(ix, 0.0, iz)
					idol.rotation.y = atan2(-ix, -iz)
					_dynamic_root.add_child(idol)
					LowPolyMeshes.add_detail(idol, "Plinth", LowPolyMeshes.beveled_block("serp_idol_base", Vector3(1.8, 0.85, 1.8), 0.1), jade_mat, Vector3(0.0, 0.42, 0.0))
					LowPolyMeshes.add_detail(idol, "Neck", LowPolyMeshes.beveled_block("serp_idol_neck", Vector3(0.85, 2.4, 0.85), 0.12), jade_mat, Vector3(0.0, 2.0, 0.0))
					LowPolyMeshes.add_detail(idol, "Hood", LowPolyMeshes.shield("serp_idol_hood", 2.1, 1.7, 0.22), gold_mat, Vector3(0.0, 3.05, 0.18))
					LowPolyMeshes.add_detail(idol, "Head", LowPolyMeshes.beveled_block("serp_idol_head", Vector3(0.86, 0.62, 1.18), 0.1), jade_mat, Vector3(0.0, 3.35, -0.35))
					LowPolyMeshes.add_detail(idol, "EyeL", LowPolyMeshes.crystal("serp_idol_eye", 0.09, 0.22, 4), eye_mat, Vector3(-0.24, 3.42, -0.92))
					LowPolyMeshes.add_detail(idol, "EyeR", LowPolyMeshes.crystal("serp_idol_eye", 0.09, 0.22, 4), eye_mat, Vector3(0.24, 3.42, -0.92))

		"skeleton":
			# Giant Bone Rib Arches along West & East walls + Ossuary Skull Piles with Soulfire Glow
			var bone_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.84, 0.80, 0.70, 1.0), 0.08, 0.76)
			var dark_bone: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.58, 0.54, 0.46, 1.0), 0.10, 0.82)
			var soul_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
				Color(0.42, 0.90, 1.0, 1.0), 0.1, 0.2,
				Color(0.32, 0.84, 1.0, 1.0), 3.0
			)
			var rib_mesh: ArrayMesh = LowPolyMeshes.curved_horn("ossuary_rib_arch", 5.8, 0.36, 0.12, Vector3(2.2, 1.4, 0.0), 5, 5)
			var skull_mesh: ArrayMesh = LowPolyMeshes.beveled_block("ossuary_skull", Vector3(0.58, 0.58, 0.62), 0.12)
			for side in [-1.0, 1.0]:
				for rz in [-10.0, -3.5, 3.5, 10.0]:
					LowPolyMeshes.add_detail(
						_dynamic_root, "RibArch_%s_%s" % [str(side), str(rz)],
						rib_mesh, bone_mat,
						Vector3(side * (half_w - 1.15), 0.2, rz),
						Vector3(0.0, 180.0 if side > 0.0 else 0.0, 0.0)
					)
				# Stacked ossuary bone & skull alcoves
				for oz in [-7.0, 7.0]:
					for k in range(3):
						LowPolyMeshes.add_detail(
							_dynamic_root, "SkullPile_%s_%s_%d" % [str(side), str(oz), k],
							skull_mesh, bone_mat if k % 2 == 0 else dark_bone,
							Vector3(side * (half_w - 1.9), 0.32 + float(k) * 0.42, oz + float(k - 1) * 0.42),
							Vector3(0.0, -side * 90.0 + float(k) * 18.0, 0.0)
						)
					LowPolyMeshes.add_detail(
						_dynamic_root, "SoulFlame_%s_%s" % [str(side), str(oz)],
						LowPolyMeshes.crystal("ossuary_soul", 0.24, 0.85, 5),
						soul_mat,
						Vector3(side * (half_w - 1.9), 1.75, oz)
					)

		"cultist_god":
			# Massive glowing 5-pointed Void Ritual Pentagram inlaid across the floor + 4 Altar Monoliths with floating Void Crystals
			var obsidian_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.12, 0.07, 0.18, 1.0), 0.26, 0.52)
			var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.92, 0.72, 0.24, 1.0), 0.76, 0.28)
			var star_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
				Color(0.88, 0.24, 1.0, 0.72), 0.05, 0.2,
				Color(0.84, 0.18, 1.0, 1.0), 2.8, true
			)
			var star_r: float = minf(half_w, half_d) * 0.58
			# 5-point ritual pentagram star lines on the floor
			for i in range(5):
				var a0: float = (TAU / 5.0) * float(i) - PI * 0.5
				var a1: float = (TAU / 5.0) * float((i + 2) % 5) - PI * 0.5
				var p0: Vector3 = Vector3(cos(a0) * star_r, 0.032, sin(a0) * star_r)
				var p1: Vector3 = Vector3(cos(a1) * star_r, 0.032, sin(a1) * star_r)
				var mid: Vector3 = (p0 + p1) * 0.5
				var line_len: float = p0.distance_to(p1)
				var yaw: float = atan2(p1.x - p0.x, p1.z - p0.z)
				var bar: BoxMesh = BoxMesh.new()
				bar.size = Vector3(0.22, 0.035, line_len)
				bar.material = star_mat
				var mi: MeshInstance3D = MeshInstance3D.new()
				mi.mesh = bar
				mi.position = mid
				mi.rotation.y = yaw
				_dynamic_root.add_child(mi)

			# Outer 12-segment glowing ritual ring
			var ring_r: float = star_r + 0.55
			for i in range(12):
				var ang: float = (TAU / 12.0) * float(i)
				var seg: BoxMesh = BoxMesh.new()
				seg.size = Vector3(ring_r * 0.54, 0.035, 0.22)
				seg.material = star_mat
				var mi: MeshInstance3D = MeshInstance3D.new()
				mi.mesh = seg
				mi.position = Vector3(sin(ang) * ring_r, 0.032, cos(ang) * ring_r)
				mi.rotation.y = ang
				_dynamic_root.add_child(mi)

			# 4 Corner Cultist Altar Monoliths topped with glowing Void Crystals
			for sx in [-1.0, 1.0]:
				for sz in [-1.0, 1.0]:
					var m_pos: Vector3 = Vector3(sx * (half_w - 4.2), 0.0, sz * (half_d - 4.4))
					LowPolyMeshes.add_detail(
						_dynamic_root, "VoidMonolith_%s_%s" % [str(sx), str(sz)],
						LowPolyMeshes.lathe("void_monolith", [
							Vector3(1.05, 0.0, 0.78), Vector3(0.86, 0.9, 0.9), Vector3(0.54, 3.8, 1.02), Vector3(0.0, 4.4, 1.1)
						], 6),
						obsidian_mat, m_pos
					)
					LowPolyMeshes.add_detail(
						_dynamic_root, "VoidTrim_%s_%s" % [str(sx), str(sz)],
						LowPolyMeshes.beveled_block("void_trim", Vector3(1.45, 0.28, 1.45), 0.04),
						gold_mat, m_pos + Vector3(0.0, 0.95, 0.0)
					)
					LowPolyMeshes.add_detail(
						_dynamic_root, "VoidCrystal_%s_%s" % [str(sx), str(sz)],
						LowPolyMeshes.crystal("void_altar_crys", 0.42, 1.35, 6),
						star_mat, m_pos + Vector3(0.0, 5.15, 0.0)
					)
		_:
			# Warden or default boss accent
			var accent_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
				accent_color, 0.2, 0.3, accent_color, 2.0
			)
			for sx in [-1.0, 1.0]:
				LowPolyMeshes.add_detail(
					_dynamic_root, "WardenSconce_%s" % str(sx),
					LowPolyMeshes.crystal("warden_sconce", 0.35, 1.2, 5),
					accent_mat, Vector3(sx * (half_w - 3.2), 3.6, -half_d + 3.4)
				)



func _build_boss_flair(half_w: float, half_d: float, wall_height: float, accent: Color, torch_color: Color) -> void:
	## Extra spectacle shared by every boss arena: pulsing rune rings, light beams,
	## orbiting shards, a glowing accent light and rising embers.
	var glow_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(accent.r, accent.g, accent.b, 0.8), 0.1, 0.25, accent, 2.4, true
	)
	_flair_mats.append(glow_mat)
	var beam_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(accent.r, accent.g, accent.b, 0.14), 0.0, 0.4, accent, 1.6, true
	)
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.9, 0.72, 0.28, 1.0), 0.8, 0.3)

	# Concentric glowing rings on the floor around the arena center
	var base_r: float = clampf(minf(half_w, half_d) * 0.5, 3.5, 8.0)
	for ri in range(3):
		var ring: TorusMesh = TorusMesh.new()
		var rr: float = base_r * (0.55 + 0.3 * float(ri))
		ring.inner_radius = rr - 0.07
		ring.outer_radius = rr + 0.07
		ring.rings = 48
		ring.ring_segments = 6
		ring.material = glow_mat
		var rmi: MeshInstance3D = MeshInstance3D.new()
		rmi.mesh = ring
		rmi.scale = Vector3(1.0, 0.25, 1.0)
		rmi.position = Vector3(0.0, 0.05, 0.0)
		_dynamic_root.add_child(rmi)

	# Corner light beams with gilded bases
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var cx: float = sx * (half_w - 2.2)
			var cz: float = sz * (half_d - 2.2)
			var beam: CylinderMesh = CylinderMesh.new()
			beam.top_radius = 0.55
			beam.bottom_radius = 0.85
			beam.height = wall_height
			beam.radial_segments = 10
			beam.material = beam_mat
			var bmi: MeshInstance3D = MeshInstance3D.new()
			bmi.mesh = beam
			bmi.position = Vector3(cx, wall_height * 0.5, cz)
			bmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_dynamic_root.add_child(bmi)
			LowPolyMeshes.add_detail(_dynamic_root, "FlairBase", LowPolyMeshes.beveled_block("boss_flair_base", Vector3(1.5, 0.4, 1.5), 0.08), gold_mat, Vector3(cx, 0.2, cz))

	# Orbiting crystal shards above the arena
	var shard_mesh: ArrayMesh = LowPolyMeshes.crystal("boss_flair_shard", 0.3, 1.0, 5)
	for i in range(6):
		var shard: MeshInstance3D = MeshInstance3D.new()
		shard.mesh = shard_mesh
		shard.material_override = glow_mat
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_dynamic_root.add_child(shard)
		_flair_orbiters.append({
			"node": shard,
			"radius": base_r * 1.15,
			"height": 3.2 + float(i % 2) * 0.9,
			"speed": 0.45 if i % 2 == 0 else -0.35,
			"phase": TAU / 6.0 * float(i),
		})

	# Pulsing central accent light
	var core_light: OmniLight3D = OmniLight3D.new()
	core_light.light_color = accent.lerp(torch_color, 0.25)
	core_light.omni_range = maxf(half_w, half_d) * 1.6
	core_light.position = Vector3(0.0, 4.0, 0.0)
	core_light.shadow_enabled = false
	_dynamic_root.add_child(core_light)
	_flair_lights.append(core_light)

	# Rising embers in the accent color
	var embers: CPUParticles3D = CPUParticles3D.new()
	embers.amount = 60
	embers.lifetime = 5.0
	embers.preprocess = 3.0
	embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	embers.emission_box_extents = Vector3(half_w - 1.5, 0.2, half_d - 1.5)
	embers.direction = Vector3(0.0, 1.0, 0.0)
	embers.spread = 20.0
	embers.gravity = Vector3(0.0, 0.3, 0.0)
	embers.initial_velocity_min = 0.8
	embers.initial_velocity_max = 1.8
	var ember_mat: StandardMaterial3D = LowPolyMeshes.make_mat(accent.lightened(0.3), 0.0, 0.3, accent, 3.0)
	var ember_mesh: BoxMesh = BoxMesh.new()
	ember_mesh.size = Vector3(0.09, 0.09, 0.09)
	ember_mesh.material = ember_mat
	embers.mesh = ember_mesh
	embers.position = Vector3(0.0, 0.1, 0.0)
	_dynamic_root.add_child(embers)
	_flair_embers = embers


func _build_surreal_decor(half_w: float, half_d: float, wall_height: float, accent: Color, is_boss: bool) -> void:
	## Dreamlike set dressing: watching floating eyes, drooping melted clocks,
	## and upside-down floating monoliths hovering at impossible angles.
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.randomize()
	var white_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.96, 0.93, 0.88, 1.0), 0.0, 0.25)
	var iris_mat: StandardMaterial3D = LowPolyMeshes.make_mat(accent, 0.0, 0.2, accent, 1.8)
	var pupil_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.02, 0.0, 0.04, 1.0), 0.0, 0.1)
	var brass_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.86, 0.66, 0.3, 1.0), 0.85, 0.3)
	var face_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.98, 0.9, 0.7, 1.0), 0.0, 0.5)
	var stone_mat: StandardMaterial3D = LowPolyMeshes.make_mat(accent.darkened(0.55), 0.2, 0.5, accent, 0.5)
	var count: int = 7 if is_boss else 4

	for i in range(count):
		var pos: Vector3 = Vector3(
			rng.randf_range(-half_w + 2.5, half_w - 2.5),
			rng.randf_range(wall_height * 0.45, wall_height * 0.85),
			rng.randf_range(-half_d + 2.5, half_d - 2.5)
		)
		var root: Node3D = Node3D.new()
		root.position = pos
		_dynamic_root.add_child(root)
		var kind: int = i % 3
		if kind == 0:
			# Floating eyeball
			var eye: SphereMesh = SphereMesh.new()
			eye.radius = 0.7
			eye.height = 1.4
			eye.radial_segments = 16
			eye.rings = 8
			eye.material = white_mat
			var emi: MeshInstance3D = MeshInstance3D.new()
			emi.mesh = eye
			root.add_child(emi)
			var iris: CylinderMesh = CylinderMesh.new()
			iris.top_radius = 0.34
			iris.bottom_radius = 0.34
			iris.height = 0.06
			iris.material = iris_mat
			var imi: MeshInstance3D = MeshInstance3D.new()
			imi.mesh = iris
			imi.rotation.x = PI * 0.5
			imi.position = Vector3(0.0, 0.0, 0.66)
			root.add_child(imi)
			var pupil: CylinderMesh = CylinderMesh.new()
			pupil.top_radius = 0.15
			pupil.bottom_radius = 0.15
			pupil.height = 0.08
			pupil.material = pupil_mat
			var pmi: MeshInstance3D = MeshInstance3D.new()
			pmi.mesh = pupil
			pmi.rotation.x = PI * 0.5
			pmi.position = Vector3(0.0, 0.0, 0.69)
			root.add_child(pmi)
			root.rotation.y = atan2(-pos.x, -pos.z)
		elif kind == 1:
			# Melted clock: face disc with brass rim, drooping lobe underneath
			var face: CylinderMesh = CylinderMesh.new()
			face.top_radius = 0.8
			face.bottom_radius = 0.8
			face.height = 0.12
			face.material = face_mat
			var fmi: MeshInstance3D = MeshInstance3D.new()
			fmi.mesh = face
			fmi.rotation.x = PI * 0.5
			root.add_child(fmi)
			var rim: TorusMesh = TorusMesh.new()
			rim.inner_radius = 0.78
			rim.outer_radius = 0.92
			rim.material = brass_mat
			var rmi: MeshInstance3D = MeshInstance3D.new()
			rmi.mesh = rim
			rmi.rotation.x = PI * 0.5
			root.add_child(rmi)
			var drip: SphereMesh = SphereMesh.new()
			drip.radius = 0.55
			drip.height = 1.9
			drip.radial_segments = 12
			drip.rings = 6
			drip.material = face_mat
			var dmi: MeshInstance3D = MeshInstance3D.new()
			dmi.mesh = drip
			dmi.scale = Vector3(1.0, 1.0, 0.18)
			dmi.position = Vector3(0.25, -1.1, 0.0)
			root.add_child(dmi)
			for h in range(2):
				var hand: BoxMesh = BoxMesh.new()
				hand.size = Vector3(0.07, 0.55 + 0.25 * float(h), 0.05)
				hand.material = pupil_mat
				var hmi: MeshInstance3D = MeshInstance3D.new()
				hmi.mesh = hand
				hmi.position = Vector3(0.0, 0.25, 0.09)
				hmi.rotation.z = 0.6 + float(h) * 2.4
				root.add_child(hmi)
			root.rotation.y = atan2(-pos.x, -pos.z)
		else:
			# Inverted floating monolith
			var mono: BoxMesh = BoxMesh.new()
			mono.size = Vector3(0.9, 3.2, 0.9)
			mono.material = stone_mat
			var mmi: MeshInstance3D = MeshInstance3D.new()
			mmi.mesh = mono
			mmi.rotation.z = PI + rng.randf_range(-0.25, 0.25)
			root.add_child(mmi)
		_surreal_floaters.append({
			"node": root,
			"y": pos.y,
			"amp": rng.randf_range(0.25, 0.6),
			"speed": rng.randf_range(0.6, 1.3),
			"phase": rng.randf_range(0.0, TAU),
			"spin": rng.randf_range(-0.12, 0.12) if kind == 2 else 0.0,
		})
		for c in root.get_children():
			if c is GeometryInstance3D:
				c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
