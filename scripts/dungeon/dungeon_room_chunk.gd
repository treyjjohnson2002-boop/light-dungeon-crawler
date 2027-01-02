class_name DungeonRoomChunk
extends Node3D
## Self-contained, pre-buildable 3D dungeon room chunk positioned at an arbitrary
## world Z offset so consecutive rooms connect via a lit stone hallway with
## seamless walk-through transitions (zero teleportation).

signal chamber_door_opened(room_id: String, door: ChamberDoor)
signal player_entered_chunk(chunk: DungeonRoomChunk)
signal north_door_triggered(chunk: DungeonRoomChunk)

const CONNECTOR_LEN: float = 5.4
const DOOR_HALF_W: float = 2.2
const DOOR_H: float = 3.2
const WALL_THICK: float = 1.0

var zone_index: int = 0
var zone_data: Dictionary = {}
var layout_data: Dictionary = {}
var room_size: Vector2 = Vector2(32.0, 32.0)
var wall_height: float = 6.4
var theme_id: String = "cave"
var has_south_entry: bool = false
var has_north_connector: bool = true

var zone_door: ZoneDoor = null
var atmosphere: DungeonAtmosphere = null

var _floor_mat: StandardMaterial3D
var _wall_mat: ShaderMaterial
var _south_gate_body: StaticBody3D = null
var _south_gate_col: CollisionShape3D = null
var _south_gate_target_y: float = -2.2
var _entry_trigger: Area3D = null
var _entry_triggered: bool = false

var _local_wall_rects: Array = []
var _active_pillars: Array = []
var _connector_light: OmniLight3D = null
var _extra_lights: Array = []
var _chamber_doors: Array = []


func build_chunk(
	p_zone_index: int,
	p_zone_data: Dictionary,
	p_layout_data: Dictionary,
	p_has_south_entry: bool,
	p_has_north_connector: bool,
	p_instant_pillars: bool = true
) -> void:
	zone_index = p_zone_index
	zone_data = p_zone_data
	layout_data = p_layout_data
	room_size = p_layout_data["room_size"]
	wall_height = float(p_layout_data["wall_height"])
	theme_id = str(p_zone_data.get("theme", "fortress"))
	has_south_entry = p_has_south_entry
	has_north_connector = p_has_north_connector

	var floor_col: Color = (p_zone_data["floor_color"] as Color).lightened(0.20)
	var wall_col: Color = (p_zone_data["wall_color"] as Color).lightened(0.20)
	var torch_col: Color = p_zone_data.get("torch_color", Color(1.0, 0.7, 0.35, 1.0))
	var torch_energy: float = float(p_zone_data.get("torch_energy", 2.8))
	var accent_col: Color = p_zone_data.get("pillar_glow", Color(0.55, 0.88, 1.0, 1.0))

	_floor_mat = StandardMaterial3D.new()
	_floor_mat.roughness = 0.9
	_floor_mat.albedo_color = floor_col
	DungeonTextures.apply_floor_texture(_floor_mat, theme_id)

	_wall_mat = DungeonTextures.create_cutout_wall_material(
		wall_col,
		0.44 if theme_id == "cave" else 0.48,
		0.08 if theme_id == "citadel" else 0.0,
		theme_id
	)

	_build_outer_shell()
	if has_south_entry:
		_build_south_entry_gate_and_trigger()
	if has_north_connector:
		_build_north_connector_hallway(torch_col)

	_build_north_zone_door(p_zone_data)
	_build_interior_structure(p_layout_data, p_zone_data)

	var clamped_pillars: Array = clamp_pillar_specs(p_layout_data.get("pillars", []))
	shift_pillars(clamped_pillars, p_zone_data["pillar_color"], accent_col, p_instant_pillars)

	var avoid_pts: Array = _gather_local_avoid_points(p_zone_data, clamped_pillars)
	for pt in p_layout_data.get("avoid_points", []):
		avoid_pts.append(pt)

	atmosphere = DungeonAtmosphere.new()
	atmosphere.name = "DungeonAtmosphere"
	add_child(atmosphere)
	atmosphere.rebuild_for_room(
		room_size,
		wall_height,
		theme_id,
		p_zone_data["wall_color"],
		torch_col,
		torch_energy,
		accent_col,
		avoid_pts,
		bool(p_zone_data["is_boss"]),
		zone_index == 0,
		not _local_wall_rects.is_empty(),
		has_south_entry,
		str(p_zone_data.get("boss_theme", ""))
	)


func _process(delta: float) -> void:
	if _south_gate_body != null and is_instance_valid(_south_gate_body):
		_south_gate_body.position.y = move_toward(_south_gate_body.position.y, _south_gate_target_y, 7.0 * delta)


func _build_outer_shell() -> void:
	var half_w: float = room_size.x * 0.5
	var half_d: float = room_size.y * 0.5
	var header_h: float = maxf(0.4, wall_height - DOOR_H)
	var seg_w: float = maxf(1.2, half_w - DOOR_HALF_W + 0.5)
	var seg_x: float = DOOR_HALF_W + seg_w * 0.5

	# Floor slab (exact flush Z edges at +/-half_d so it never overlaps ConnectorFloor coplanarly!)
	_add_static_box("Floor", Vector3(0.0, -0.25, 0.0), Vector3(room_size.x + 1.2, 0.5, room_size.y), _floor_mat)

	# West & East outer walls
	_add_static_box("WallWest", Vector3(-half_w, wall_height * 0.5, 0.0), Vector3(WALL_THICK, wall_height, room_size.y + 1.0), _wall_mat)
	_add_static_box("WallEast", Vector3(half_w, wall_height * 0.5, 0.0), Vector3(WALL_THICK, wall_height, room_size.y + 1.0), _wall_mat)

	# North wall flanking ZoneDoor + header
	_add_static_box("WallNorthLeft", Vector3(-seg_x, wall_height * 0.5, -half_d), Vector3(seg_w, wall_height, WALL_THICK), _wall_mat)
	_add_static_box("WallNorthRight", Vector3(seg_x, wall_height * 0.5, -half_d), Vector3(seg_w, wall_height, WALL_THICK), _wall_mat)
	_add_static_box("WallNorthHeader", Vector3(0.0, DOOR_H + header_h * 0.5, -half_d), Vector3(DOOR_HALF_W * 2.0 + 0.4, header_h, WALL_THICK), _wall_mat)

	# South wall: solid for Room 1, split with open doorway for Rooms 2..8
	if not has_south_entry:
		_add_static_box("WallSouth", Vector3(0.0, wall_height * 0.5, half_d), Vector3(room_size.x + 1.6, wall_height, WALL_THICK), _wall_mat)
	else:
		_add_static_box("WallSouthLeft", Vector3(-seg_x, wall_height * 0.5, half_d), Vector3(seg_w, wall_height, WALL_THICK), _wall_mat)
		_add_static_box("WallSouthRight", Vector3(seg_x, wall_height * 0.5, half_d), Vector3(seg_w, wall_height, WALL_THICK), _wall_mat)
		_add_static_box("WallSouthHeader", Vector3(0.0, DOOR_H + header_h * 0.5, half_d), Vector3(DOOR_HALF_W * 2.0 + 0.4, header_h, WALL_THICK), _wall_mat)


func _build_south_entry_gate_and_trigger() -> void:
	var half_d: float = room_size.y * 0.5

	# Retractable stone portcullis starting recessed underground & completely intangible (layer 0)
	# until the player walks well inside the room!
	_south_gate_body = StaticBody3D.new()
	_south_gate_body.name = "SouthEntryGate"
	_south_gate_body.collision_layer = 0
	_south_gate_body.collision_mask = 0
	_south_gate_target_y = -DOOR_H * 0.5 - 0.35
	_south_gate_body.position = Vector3(0.0, _south_gate_target_y, half_d)
	_south_gate_body.visible = false
	add_child(_south_gate_body)

	var gate_box: BoxMesh = BoxMesh.new()
	gate_box.size = Vector3(DOOR_HALF_W * 2.0, DOOR_H, 0.72)
	var gate_mi: MeshInstance3D = MeshInstance3D.new()
	gate_mi.mesh = gate_box
	gate_mi.set_surface_override_material(0, _wall_mat)
	_south_gate_body.add_child(gate_mi)

	var gate_shape: BoxShape3D = BoxShape3D.new()
	gate_shape.size = Vector3(DOOR_HALF_W * 2.0, DOOR_H, 0.85)
	_south_gate_col = CollisionShape3D.new()
	_south_gate_col.shape = gate_shape
	_south_gate_col.disabled = true
	_south_gate_body.add_child(_south_gate_col)

	# Room Entry Trigger cleanly inside the south doorway (front edge at half_d - 2.6)
	_entry_trigger = Area3D.new()
	_entry_trigger.name = "RoomEntryTrigger"
	_entry_trigger.collision_layer = 16
	_entry_trigger.collision_mask = 2
	_entry_trigger.monitoring = false
	_entry_trigger.monitorable = false
	_entry_trigger.position = Vector3(0.0, 1.4, half_d - 3.8)
	add_child(_entry_trigger)

	var t_shape: BoxShape3D = BoxShape3D.new()
	t_shape.size = Vector3(maxf(6.0, room_size.x - 2.4), 3.2, 2.4)
	var t_col: CollisionShape3D = CollisionShape3D.new()
	t_col.shape = t_shape
	_entry_trigger.add_child(t_col)
	_entry_trigger.body_entered.connect(_on_entry_body_entered)
	_entry_trigger.set_deferred("monitoring", true)


func close_south_entry() -> void:
	_entry_triggered = true
	if _entry_trigger != null and is_instance_valid(_entry_trigger):
		_entry_trigger.set_deferred("monitoring", false)
	# Ensure no player is standing inside the south doorway threshold when the gate rises
	var gate_world_z: float = global_position.z + room_size.y * 0.5
	for p in GameState.get_all_players():
		if is_instance_valid(p) and p is Node3D:
			var p3: Node3D = p as Node3D
			if p3.global_position.z > gate_world_z - 1.35:
				p3.global_position.z = gate_world_z - 1.5
	if _south_gate_body != null and is_instance_valid(_south_gate_body):
		_south_gate_body.visible = true
		_south_gate_target_y = DOOR_H * 0.5
		_south_gate_body.set_deferred("collision_layer", 1)
	if _south_gate_col != null and is_instance_valid(_south_gate_col):
		_south_gate_col.set_deferred("disabled", false)
	SoundManager.play_sfx("gate_slide", 0.78, 0.82, 0.04)


func _on_entry_body_entered(body: Node3D) -> void:
	if _entry_triggered:
		return
	if not (body is Player):
		return
	var hp = body.get_node_or_null("HealthComponent")
	if hp is HealthComponent and hp.is_dead:
		return
	_entry_triggered = true
	# Defer signal emission out of PhysicsServer3D query flush so preloading the next
	# chunk never adds StaticBody3D / Area3D nodes during flushing_queries!
	call_deferred("_emit_player_entered")


func _emit_player_entered() -> void:
	player_entered_chunk.emit(self)


func _build_north_connector_hallway(torch_col: Color) -> void:
	var half_d: float = room_size.y * 0.5
	var hall_z: float = -half_d - CONNECTOR_LEN * 0.5
	var hall_w: float = DOOR_HALF_W * 2.0 + 0.4
	var hall_h: float = 3.85

	# Connector floor slab (flush edge-to-edge with both room floors — zero coplanar overlap!)
	_add_static_box("ConnectorFloor", Vector3(0.0, -0.25, hall_z), Vector3(hall_w + 1.4, 0.5, CONNECTOR_LEN), _floor_mat)

	# Connector West & East walls (using cutout wall shader so 3rd-person view stays clear!)
	var side_x: float = DOOR_HALF_W + 0.45
	_add_static_box("ConnectorWallWest", Vector3(-side_x, hall_h * 0.5, hall_z), Vector3(0.9, hall_h, CONNECTOR_LEN + 0.8), _wall_mat)
	_add_static_box("ConnectorWallEast", Vector3(side_x, hall_h * 0.5, hall_z), Vector3(0.9, hall_h, CONNECTOR_LEN + 0.8), _wall_mat)

	# Downward-facing hallway ceiling plane (fades on camera side in 3rd-person, solid in 1st-person!)
	var ceil_plane: PlaneMesh = PlaneMesh.new()
	ceil_plane.size = Vector2(hall_w + 0.6, CONNECTOR_LEN + 0.8)
	var wall_col: Color = (zone_data["wall_color"] as Color).lightened(0.20)
	var ceil_mat: ShaderMaterial = DungeonTextures.create_cutout_wall_material(
		wall_col,
		0.44 if theme_id == "cave" else 0.48,
		0.08 if theme_id == "citadel" else 0.0,
		theme_id,
		4.2,
		0.08,
		true
	)
	var ceil_mi: MeshInstance3D = MeshInstance3D.new()
	ceil_mi.name = "ConnectorCeiling"
	ceil_mi.mesh = ceil_plane
	ceil_mi.set_surface_override_material(0, ceil_mat)
	ceil_mi.position = Vector3(0.0, hall_h, hall_z)
	ceil_mi.rotation.x = PI
	ceil_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ceil_mi)

	# Warm hallway guiding sconce light
	var hall_light: OmniLight3D = OmniLight3D.new()
	hall_light.name = "ConnectorLight"
	hall_light.position = Vector3(0.0, 2.8, hall_z)
	hall_light.light_color = torch_col.lerp(Color(1.0, 0.86, 0.58, 1.0), 0.35)
	hall_light.light_energy = 2.4
	hall_light.omni_range = 10.5
	add_child(hall_light)
	_connector_light = hall_light


func _build_north_zone_door(zone: Dictionary) -> void:
	var half_d: float = room_size.y * 0.5
	zone_door = ZoneDoor.new()
	zone_door.name = "ZoneDoor"
	zone_door.seamless_mode = has_north_connector
	zone_door.position = Vector3(0.0, 0.0, -half_d)
	add_child(zone_door)
	zone_door.set_theme(theme_id, zone["wall_color"])

	var is_boss: bool = bool(zone.get("is_boss", false))
	var boss_label: String = str(zone.get("boss_name", "the Boss"))
	var has_sealed: bool = not (layout_data.get("sub_rooms", {}) as Dictionary).is_empty()
	var seal_text: String = "SEALED — Defeat %s" % boss_label if is_boss else (
		"SEALED — Clear all rooms & doors" if has_sealed else "SEALED — Defeat all enemies"
	)
	zone_door.lock_door(seal_text)
	zone_door.player_entered_door.connect(func() -> void: north_door_triggered.emit(self))


func _build_interior_structure(layout: Dictionary, zone: Dictionary) -> void:
	_local_wall_rects.clear()
	var wall_col: Color = zone.get("wall_color", Color(0.32, 0.28, 0.34, 1.0))
	var accent_col: Color = zone.get("pillar_glow", Color(0.55, 0.88, 1.0, 1.0))

	var rock_crystal_mat: ShaderMaterial = DungeonTextures.create_cutout_prop_material(
		accent_col.lightened(0.15), 0.15, 0.28, accent_col, 1.8
	)

	for w_spec in layout.get("wall_rects", []):
		var w_pos: Vector3 = w_spec["pos"]
		var w_size: Vector3 = w_spec["size"]
		var w_style: String = str(w_spec.get("style", "wall"))

		var body: StaticBody3D = StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = w_pos
		add_child(body)

		var box: BoxMesh = BoxMesh.new()
		box.size = w_size
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.mesh = box
		mi.set_surface_override_material(0, _wall_mat)
		body.add_child(mi)

		if bool(w_spec.get("has_collision", true)):
			var col: CollisionShape3D = CollisionShape3D.new()
			var shape: BoxShape3D = BoxShape3D.new()
			shape.size = w_size
			col.shape = shape
			body.add_child(col)
			if w_style != "header":
				_local_wall_rects.append({"pos": w_pos, "size": w_size})

		if w_style == "cave_rock":
			var outcrop_count: int = maxi(2, int(round(maxf(w_size.x, w_size.z) / 2.6)))
			var along_z: bool = w_size.z >= w_size.x
			var span: float = w_size.z if along_z else w_size.x
			var thick: float = w_size.x if along_z else w_size.z
			for oi in range(outcrop_count):
				var t: float = (float(oi) + 0.5) / float(outcrop_count)
				var offset_u: float = lerpf(-span * 0.42, span * 0.42, t)
				for side_s in [-1.0, 1.0]:
					var rock_h: float = randf_range(1.6, minf(w_size.y * 0.95, 4.2))
					var rock_mesh: ArrayMesh = LowPolyMeshes.organic_rock(
						"cave_outcrop_org_%d" % (oi % 4),
						Vector3(1.25, 2.4, 2.15),
						401 + (oi % 4) * 31,
						0.28, 10, 16, true
					)
					var rock_mi: MeshInstance3D = MeshInstance3D.new()
					rock_mi.mesh = rock_mesh
					rock_mi.set_surface_override_material(0, _wall_mat)
					rock_mi.scale = Vector3(randf_range(0.85, 1.25), rock_h / 2.4, randf_range(0.85, 1.25))
					if along_z:
						rock_mi.position = Vector3(side_s * (thick * 0.45), -w_size.y * 0.5 + rock_h * 0.46, offset_u)
						rock_mi.rotation_degrees = Vector3(randf_range(-8.0, 8.0), randf_range(-24.0, 24.0), side_s * randf_range(-10.0, 6.0))
					else:
						rock_mi.position = Vector3(offset_u, -w_size.y * 0.5 + rock_h * 0.46, side_s * (thick * 0.45))
						rock_mi.rotation_degrees = Vector3(side_s * randf_range(-10.0, 6.0), 90.0 + randf_range(-24.0, 24.0), randf_range(-8.0, 8.0))
					body.add_child(rock_mi)

			if randf() < 0.65:
				var inner_sign: float = 1.0 if w_pos.x < 0.0 else -1.0
				var edge_x: float = inner_sign * (w_size.x * 0.5)
				LowPolyMeshes.add_detail(
					body, "CaveCrystal",
					LowPolyMeshes.crystal("cave_wall_crys", 0.22, 0.78, 5),
					rock_crystal_mat,
					Vector3(edge_x + inner_sign * 0.14, -w_size.y * 0.5 + 1.35, randf_range(-w_size.z * 0.25, w_size.z * 0.25)),
					Vector3(randf_range(-16.0, 16.0), 0.0, -inner_sign * 32.0)
				)
		elif w_style == "wall":
			# Irregular 3D protruding rough-hewn medieval stones & base rubble softening flat divider walls
			var along_z: bool = w_size.z >= w_size.x
			var span: float = w_size.z if along_z else w_size.x
			var thick: float = w_size.x if along_z else w_size.z
			var st_count: int = maxi(2, int(round(span / 1.9)))
			var big_stone_m: ArrayMesh = LowPolyMeshes.rough_hewn_stone("int_wall_stone_a", Vector3(1.55, 0.72, thick + 0.34), 503, 0.14)
			var rubble_m: ArrayMesh = LowPolyMeshes.organic_rock("int_wall_rubble", Vector3(0.95, 0.52, 0.85), 521, 0.26, 8, 14, true)
			for si in range(st_count):
				var t: float = (float(si) + 0.5) / float(st_count)
				var u_pos: float = lerpf(-span * 0.44, span * 0.44, t)
				for row_i in range(2):
					var y_off: float = -w_size.y * 0.5 + 0.45 + float(row_i) * 1.45 + randf_range(-0.12, 0.12)
					if y_off > w_size.y * 0.42:
						continue
					var smi: MeshInstance3D = MeshInstance3D.new()
					smi.mesh = big_stone_m
					smi.set_surface_override_material(0, _wall_mat)
					smi.position = Vector3(0.0, y_off, u_pos) if along_z else Vector3(u_pos, y_off, 0.0)
					smi.rotation_degrees = Vector3(randf_range(-2.5, 2.5), (90.0 if along_z else 0.0) + randf_range(-3.5, 3.5), randf_range(-2.5, 2.5))
					smi.scale = Vector3(randf_range(0.85, 1.18), randf_range(0.88, 1.14), randf_range(0.96, 1.08))
					body.add_child(smi)
			# Organic corner rubble stones at both ends of divider wall
			for end_s in [-1.0, 1.0]:
				var rmi: MeshInstance3D = MeshInstance3D.new()
				rmi.mesh = rubble_m
				rmi.set_surface_override_material(0, _wall_mat)
				rmi.position = Vector3(randf_range(-0.18, 0.18), -w_size.y * 0.5 + 0.22, end_s * (span * 0.5 + 0.15)) if along_z else Vector3(end_s * (span * 0.5 + 0.15), -w_size.y * 0.5 + 0.22, randf_range(-0.18, 0.18))
				rmi.rotation_degrees = Vector3(randf_range(-8.0, 8.0), randf_range(0.0, 360.0), randf_range(-8.0, 8.0))
				body.add_child(rmi)

	for d_spec in layout.get("doors", []):
		var door: ChamberDoor = ChamberDoor.new()
		add_child(door)
		door.position = d_spec["pos"]
		door.rotation.y = float(d_spec["rot_y"])
		door.setup(
			str(d_spec["room_id"]),
			str(d_spec["title"]),
			theme_id,
			wall_col,
			accent_col,
			float(d_spec.get("width", 3.6)),
			float(d_spec.get("height", 3.2)),
			float(d_spec.get("swing_sign", 1.0))
		)
		door.door_opened.connect(func(rid: String, d: ChamberDoor) -> void: chamber_door_opened.emit(rid, d))
		_chamber_doors.append(door)

	for l_spec in layout.get("extra_lights", []):
		var light: OmniLight3D = OmniLight3D.new()
		light.position = l_spec["pos"]
		light.light_color = l_spec["color"]
		light.light_energy = float(l_spec.get("energy", 2.3))
		light.omni_range = 10.5
		add_child(light)
		_extra_lights.append(light)


func shift_pillars(layout: Array, stone_color: Color, glow_color: Color, instant: bool = false, warning_delay: float = 0.35) -> void:
	for old_pillar in _active_pillars:
		if is_instance_valid(old_pillar) and old_pillar is ShiftingPillar:
			if instant:
				old_pillar.queue_free()
			else:
				old_pillar.sink_into_ground(0.75)
	_active_pillars.clear()

	if not instant and not layout.is_empty():
		GameState.request_camera_shake(0.38, 0.75)

	for spec in layout:
		var pillar: ShiftingPillar = ShiftingPillar.new()
		add_child(pillar)
		pillar.position = spec["pos"]
		pillar.configure(spec["size"], stone_color, glow_color, theme_id)
		if instant:
			pillar.snap_raised()
		else:
			pillar.rise_from_ground(warning_delay, 0.85)
		_active_pillars.append(pillar)


func apply_theme_shift(torch_col: Color, energy: float, accent_col: Color) -> void:
	if atmosphere != null and is_instance_valid(atmosphere):
		atmosphere.set_theme(torch_col, energy, accent_col)


func set_room_active(active: bool) -> void:
	if atmosphere != null and is_instance_valid(atmosphere):
		atmosphere.set_room_active(active)
	if _connector_light != null and is_instance_valid(_connector_light):
		_connector_light.visible = active
	if zone_door != null and is_instance_valid(zone_door):
		zone_door.set_light_active(active)
	for extra_light in _extra_lights:
		if is_instance_valid(extra_light):
			(extra_light as OmniLight3D).visible = active
	for door in _chamber_doors:
		if is_instance_valid(door):
			(door as ChamberDoor).set_light_active(active)


func clamp_local_pos(raw_pos: Vector3, margin_x: float = 2.4, margin_z: float = 2.6) -> Vector3:
	var max_x: float = maxf(2.0, room_size.x * 0.5 - margin_x)
	var max_z: float = maxf(2.0, room_size.y * 0.5 - margin_z)
	return Vector3(
		clampf(raw_pos.x, -max_x, max_x),
		raw_pos.y,
		clampf(raw_pos.z, -max_z, max_z)
	)


func clamp_pillar_specs(raw_pillars: Array) -> Array:
	var out: Array = []
	for spec in raw_pillars:
		var sz: Vector3 = spec["size"]
		var p: Vector3 = clamp_local_pos(spec["pos"], sz.x * 0.5 + 2.2, sz.z * 0.5 + 2.8)
		out.append({"pos": p, "size": sz})
	return out


func get_world_wall_rects() -> Array:
	var out: Array = []
	for w in _local_wall_rects:
		out.append({
			"pos": global_position + (w["pos"] as Vector3),
			"size": w["size"],
		})
	return out


func is_world_point_clear(pt: Vector3, margin: float = 1.65) -> bool:
	for p in _active_pillars:
		if is_instance_valid(p) and p is Node3D:
			var p_pos: Vector3 = (p as Node3D).global_position
			if Vector2(pt.x - p_pos.x, pt.z - p_pos.z).length() < 2.6:
				return false
	for w in get_world_wall_rects():
		var wp: Vector3 = w["pos"]
		var ws: Vector3 = w["size"]
		if absf(pt.x - wp.x) < (ws.x * 0.5 + margin) and absf(pt.z - wp.z) < (ws.z * 0.5 + margin):
			return false
	return true


func _gather_local_avoid_points(zone: Dictionary, clamped_pillars: Array) -> Array:
	var half_d: float = room_size.y * 0.5
	var pts: Array = [
		Vector3(0.0, 0.0, half_d - 2.6),
		Vector3(0.0, 0.0, -half_d + 2.2),
		Vector3(0.0, 0.0, -2.5),
	]
	for spec in clamped_pillars:
		pts.append(spec["pos"])
	for e_spec in zone.get("enemies", []):
		pts.append(clamp_local_pos(e_spec["pos"], 2.2, 2.5))
	for h_spec in zone.get("hazards", []):
		pts.append(clamp_local_pos(h_spec["pos"], 2.2, 2.5))
	return pts


func _add_static_box(node_name: String, pos: Vector3, sz: Vector3, mat: Material) -> StaticBody3D:
	var body: StaticBody3D = StaticBody3D.new()
	body.name = node_name
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	add_child(body)

	var box: BoxMesh = BoxMesh.new()
	box.size = sz
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = "MeshInstance3D"
	mi.mesh = box
	if mat:
		mi.set_surface_override_material(0, mat)
	if node_name == "Floor" or node_name == "ConnectorFloor":
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(mi)

	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = sz
	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "CollisionShape3D"
	col.shape = shape
	body.add_child(col)
	return body
