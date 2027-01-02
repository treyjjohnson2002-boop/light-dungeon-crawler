class_name ShiftingPillar
extends Node3D
## Dynamic dungeon pillar that telegraphs on the floor, grows out of the ground,
## and sinks back beneath the arena during zone changes or boss phase shifts.

enum State { IDLE, WARNING, RISING, SINKING }

var pillar_size: Vector3 = Vector3(1.8, 3.4, 1.8)
var _stone_color: Color = Color(0.3, 0.28, 0.34, 1.0)
var _glow_color: Color = Color(1.0, 0.48, 0.16, 1.0)
var _theme_id: String = "fortress"

var _body: StaticBody3D
var _mesh: MeshInstance3D
var _trim_mesh: MeshInstance3D
var _collision: CollisionShape3D
var _warning_pad: MeshInstance3D
var _warning_mat: StandardMaterial3D

var _state: State = State.IDLE
var _timer: float = 0.0
var _duration: float = 0.85
var _rise_duration: float = 0.85
var _start_y: float = 0.0
var _target_y: float = 0.0
var _pushed_actors: bool = false


func configure(size: Vector3, stone_color: Color, glow_color: Color, theme_id: String = "fortress") -> void:
	pillar_size = size
	_stone_color = stone_color
	_glow_color = glow_color
	_theme_id = theme_id
	_build_nodes()


func _build_nodes() -> void:
	if _body != null:
		return

	_body = StaticBody3D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	add_child(_body)

	var stone_mat: ShaderMaterial = DungeonTextures.create_cutout_wall_material(_stone_color.lightened(0.18), 0.52, 0.08 if _theme_id == "citadel" else 0.0, _theme_id)
	var p_key: String = "%s_%d_%d_%d" % [_theme_id, int(round(pillar_size.x * 10.0)), int(round(pillar_size.y * 10.0)), int(round(pillar_size.z * 10.0))]

	_mesh = MeshInstance3D.new()
	if _theme_id == "cave":
		_mesh.mesh = LowPolyMeshes.organic_rock("sp_cave_" + p_key, pillar_size * Vector3(1.12, 1.04, 1.12), 1301, 0.26, 10, 16, true)
		_mesh.rotation_degrees = Vector3(randf_range(-3.5, 3.5), randf_range(0.0, 360.0), randf_range(-3.5, 3.5))
	else:
		_mesh.mesh = LowPolyMeshes.rough_hewn_stone("sp_stone_" + p_key, pillar_size * Vector3(1.04, 1.0, 1.04), 1327, 0.14)
		_mesh.rotation_degrees = Vector3(randf_range(-1.5, 1.5), randf_range(-10.0, 10.0), randf_range(-1.5, 1.5))
	_mesh.set_surface_override_material(0, stone_mat)
	_body.add_child(_mesh)

	# Glowing sculpted rune collar near top of pillar
	var trim_mat: ShaderMaterial = DungeonTextures.create_cutout_prop_material(_glow_color, 0.12, 0.35, _glow_color, 1.6)
	var collar_r: float = maxf(pillar_size.x, pillar_size.z) * 0.56
	_trim_mesh = MeshInstance3D.new()
	_trim_mesh.mesh = LowPolyMeshes.lathe("sp_collar_%d" % int(round(collar_r * 100.0)), [
		Vector3(collar_r * 0.96, -0.11, 0.9),
		Vector3(collar_r * 1.04, 0.0, 1.08),
		Vector3(collar_r * 0.96, 0.11, 0.9),
	], 8)
	_trim_mesh.set_surface_override_material(0, trim_mat)
	_trim_mesh.position = Vector3(0.0, pillar_size.y * 0.34, 0.0)
	_body.add_child(_trim_mesh)

	# Organic rough-hewn stone plinth / rocky skirt for visual grounding
	var plinth_inst: MeshInstance3D = MeshInstance3D.new()
	if _theme_id == "cave":
		plinth_inst.mesh = LowPolyMeshes.organic_rock("sp_cbase_" + p_key, Vector3(pillar_size.x + 0.65, 0.68, pillar_size.z + 0.65), 1361, 0.28, 8, 14, true)
		plinth_inst.position = Vector3(0.0, -pillar_size.y * 0.5 + 0.28, 0.0)
	else:
		plinth_inst.mesh = LowPolyMeshes.rough_hewn_stone("sp_sbase_" + p_key, Vector3(pillar_size.x + 0.44, 0.46, pillar_size.z + 0.44), 1381, 0.15)
		plinth_inst.position = Vector3(0.0, -pillar_size.y * 0.5 + 0.22, 0.0)
	plinth_inst.set_surface_override_material(0, stone_mat)
	_body.add_child(plinth_inst)

	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = pillar_size
	_collision = CollisionShape3D.new()
	_collision.shape = shape
	_body.add_child(_collision)

	# Floor warning pad shown before pillar erupts out of the ground
	var warn_mesh: BoxMesh = BoxMesh.new()
	warn_mesh.size = Vector3(pillar_size.x + 0.35, 0.05, pillar_size.z + 0.35)
	_warning_mat = StandardMaterial3D.new()
	_warning_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_warning_mat.albedo_color = Color(_glow_color.r, _glow_color.g, _glow_color.b, 0.45)
	_warning_mat.emission_enabled = true
	_warning_mat.emission = _glow_color
	_warning_mat.emission_energy_multiplier = 2.0
	warn_mesh.material = _warning_mat

	_warning_pad = MeshInstance3D.new()
	_warning_pad.mesh = warn_mesh
	_warning_pad.position = Vector3(0.0, 0.04, 0.0)
	_warning_pad.visible = false
	add_child(_warning_pad)


func snap_raised() -> void:
	_build_nodes()
	_state = State.IDLE
	_body.position = Vector3(0.0, pillar_size.y * 0.5, 0.0)
	_collision.disabled = false
	_warning_pad.visible = false


func rise_from_ground(warning_delay: float = 0.55, rise_duration: float = 0.85) -> void:
	_build_nodes()
	_start_y = -pillar_size.y * 0.5 - 0.35
	_target_y = pillar_size.y * 0.5
	_rise_duration = maxf(0.15, rise_duration)
	_body.position = Vector3(0.0, _start_y, 0.0)
	_collision.disabled = true
	_pushed_actors = false

	if warning_delay > 0.0:
		_state = State.WARNING
		_timer = warning_delay
		_duration = warning_delay
		_warning_pad.visible = true
	else:
		_begin_rising()


func sink_into_ground(sink_duration: float = 0.8) -> void:
	_build_nodes()
	_state = State.SINKING
	_duration = maxf(0.15, sink_duration)
	_timer = _duration
	_start_y = _body.position.y
	_target_y = -pillar_size.y * 0.5 - 0.45
	_warning_pad.visible = false


func _begin_rising() -> void:
	_state = State.RISING
	_duration = _rise_duration
	_timer = _duration
	_warning_pad.visible = false
	_push_overlapping_actors()
	_collision.disabled = false


func _process(delta: float) -> void:
	match _state:
		State.IDLE:
			return

		State.WARNING:
			_timer -= delta
			var t: float = 1.0 - clampf(_timer / maxf(0.01, _duration), 0.0, 1.0)
			var pulse: float = 0.5 + 0.5 * sin(t * TAU * 3.5)
			if _warning_mat:
				_warning_mat.albedo_color.a = 0.25 + pulse * 0.45
				_warning_mat.emission_energy_multiplier = 1.5 + pulse * 2.2
			if _timer <= 0.0:
				_begin_rising()

		State.RISING:
			_timer -= delta
			var t: float = 1.0 - clampf(_timer / maxf(0.01, _duration), 0.0, 1.0)
			var ease_out: float = 1.0 - pow(1.0 - t, 3.0)
			var rumble: float = (1.0 - t) * 0.06
			_body.position = Vector3(
				randf_range(-rumble, rumble),
				lerpf(_start_y, _target_y, ease_out),
				randf_range(-rumble, rumble)
			)
			if not _pushed_actors and t > 0.15:
				_push_overlapping_actors()
				_pushed_actors = true
			if _timer <= 0.0:
				_body.position = Vector3(0.0, _target_y, 0.0)
				_state = State.IDLE

		State.SINKING:
			_timer -= delta
			var t: float = 1.0 - clampf(_timer / maxf(0.01, _duration), 0.0, 1.0)
			var ease_in: float = t * t
			var rumble: float = (1.0 - t) * 0.05
			var new_y: float = lerpf(_start_y, _target_y, ease_in)
			_body.position = Vector3(
				randf_range(-rumble, rumble),
				new_y,
				randf_range(-rumble, rumble)
			)
			if new_y + pillar_size.y * 0.5 <= 0.25:
				_collision.disabled = true
			if _timer <= 0.0:
				queue_free()


func _push_overlapping_actors() -> void:
	var half_x: float = pillar_size.x * 0.5 + 0.65
	var half_z: float = pillar_size.z * 0.5 + 0.65
	var actors: Array = GameState.get_all_players()
	actors.append_array(get_tree().get_nodes_in_group("enemies"))

	for actor in actors:
		if not is_instance_valid(actor) or not (actor is Node3D):
			continue
		var node: Node3D = actor as Node3D
		var diff: Vector3 = node.global_position - global_position
		if absf(diff.x) < half_x and absf(diff.z) < half_z:
			var push_dir: Vector3 = Vector3(diff.x, 0.0, diff.z)
			if push_dir.length_squared() < 0.001:
				push_dir = Vector3(0.0, 0.0, 1.0)
			else:
				push_dir = push_dir.normalized()
			var push_dist: float = maxf(half_x, half_z) + 0.25
			node.global_position = Vector3(
				global_position.x + push_dir.x * push_dist,
				node.global_position.y,
				global_position.z + push_dir.z * push_dist
			)
