class_name ChamberDoor
extends Node3D
## Interactive interior fortress/ruins doorway separating sub-rooms.
## Blocks movement and projectiles while shut; pressing E nearby swings the
## iron-banded low-poly door open and notifies DungeonManager to spawn/activate
## the enemies waiting inside that room.

signal door_opened(room_id: String, door: ChamberDoor)

@export var interact_radius: float = 3.7

var room_id: String = ""
var room_title: String = "Side Chamber"
var is_open: bool = false

var _door_width: float = 3.2
var _door_height: float = 3.0
var _hinge_pivot: Node3D
var _leaf_body: StaticBody3D
var _door_col: CollisionShape3D
var _lock_mat: ShaderMaterial
var _sconce_light: OmniLight3D
var _prompt_label: Label3D
var _open_angle: float = 0.0
var _target_angle: float = 0.0
var _pulse_phase: float = 0.0


func setup(
	p_room_id: String,
	p_room_title: String,
	theme_id: String,
	stone_color: Color,
	accent_color: Color,
	width: float = 3.2,
	height: float = 3.0,
	swing_sign: float = 1.0
) -> void:
	room_id = p_room_id
	room_title = p_room_title
	_door_width = width
	_door_height = height
	_target_angle = swing_sign * deg_to_rad(98.0)
	add_to_group("interactables")
	_build_door(theme_id, stone_color, accent_color)


func set_light_active(active: bool) -> void:
	if _sconce_light != null and is_instance_valid(_sconce_light):
		_sconce_light.visible = active


func _build_door(theme_id: String, stone_color: Color, accent_color: Color) -> void:
	if _hinge_pivot != null:
		return

	var frame_mat: ShaderMaterial = DungeonTextures.create_cutout_wall_material(
		stone_color.lightened(0.18), 0.56, 0.10 if theme_id == "citadel" else 0.04, theme_id
	)

	var wood_col: Color = Color(0.46, 0.38, 0.56, 1.0) if theme_id == "citadel" else Color(0.56, 0.38, 0.26, 1.0)
	var wood_mat: ShaderMaterial = DungeonTextures.create_cutout_door_material(wood_col, 0.46, 0.30 if theme_id == "citadel" else 0.18, theme_id)
	var iron_mat: ShaderMaterial = DungeonTextures.create_cutout_prop_material(Color(0.26, 0.27, 0.33, 1.0), 0.72, 0.36)
	var gold_mat: ShaderMaterial = DungeonTextures.create_cutout_prop_material(Color(0.95, 0.78, 0.30, 1.0), 0.78, 0.28)
	_lock_mat = DungeonTextures.create_cutout_prop_material(
		accent_color.lightened(0.15), 0.25, 0.25, accent_color, 2.2
	)

	# Stone archway jambs & top lintel (with cutout shader for 3rd-person visibility)
	var jamb_box: BoxMesh = BoxMesh.new()
	jamb_box.size = Vector3(0.46, _door_height + 0.35, 1.15)
	jamb_box.material = frame_mat
	for side in [-1.0, 1.0]:
		var jamb: MeshInstance3D = MeshInstance3D.new()
		jamb.mesh = jamb_box
		jamb.position = Vector3(side * (_door_width * 0.5 + 0.22), (_door_height + 0.35) * 0.5, 0.0)
		add_child(jamb)

	var lintel_box: BoxMesh = BoxMesh.new()
	lintel_box.size = Vector3(_door_width + 1.0, 0.45, 1.24)
	lintel_box.material = frame_mat
	var lintel: MeshInstance3D = MeshInstance3D.new()
	lintel.mesh = lintel_box
	lintel.position = Vector3(0.0, _door_height + 0.22, 0.0)
	add_child(lintel)

	# Hinged door leaf pivot positioned at the left edge of the doorway
	_hinge_pivot = Node3D.new()
	_hinge_pivot.name = "DoorHinge"
	_hinge_pivot.position = Vector3(-_door_width * 0.5, 0.0, 0.0)
	add_child(_hinge_pivot)

	_leaf_body = StaticBody3D.new()
	_leaf_body.name = "DoorLeafBody"
	_leaf_body.collision_layer = 1
	_leaf_body.collision_mask = 0
	_leaf_body.position = Vector3(_door_width * 0.5, _door_height * 0.5, 0.0)
	_hinge_pivot.add_child(_leaf_body)

	var leaf_w: float = _door_width - 0.10
	var leaf_h: float = _door_height - 0.06
	LowPolyMeshes.add_detail(
		_leaf_body, "DoorPlanks",
		LowPolyMeshes.beveled_block("chamber_door_leaf_%.1f" % leaf_w, Vector3(leaf_w, leaf_h, 0.30), 0.045),
		wood_mat
	)

	# Horizontal iron reinforcement bands
	for band_y in [-leaf_h * 0.30, 0.0, leaf_h * 0.30]:
		LowPolyMeshes.add_detail(
			_leaf_body, "IronBand_%s" % str(band_y).replace(".", "_").replace("-", "n"),
			LowPolyMeshes.beveled_block("chamber_door_band_%.1f" % leaf_w, Vector3(leaf_w + 0.04, 0.16, 0.35), 0.025),
			iron_mat, Vector3(0.0, band_y, 0.0)
		)

	# Golden ring handles & glowing rune lock emblem on both front and back faces
	for face_z in [-0.19, 0.19]:
		LowPolyMeshes.add_detail(
			_leaf_body, "Handle_%s" % ("F" if face_z < 0.0 else "B"),
			LowPolyMeshes.crystal("chamber_door_handle", 0.09, 0.20, 6),
			gold_mat, Vector3(leaf_w * 0.32, -0.05, face_z), Vector3.ZERO, Vector3(1.0, 1.0, 0.6)
		)
		LowPolyMeshes.add_detail(
			_leaf_body, "RuneSeal_%s" % ("F" if face_z < 0.0 else "B"),
			LowPolyMeshes.crystal("chamber_door_seal", 0.18, 0.36, 4),
			_lock_mat, Vector3(0.0, 0.24, face_z), Vector3.ZERO, Vector3(1.0, 1.0, 0.45)
		)

	var col_shape: BoxShape3D = BoxShape3D.new()
	col_shape.size = Vector3(_door_width, _door_height, 0.65)
	_door_col = CollisionShape3D.new()
	_door_col.shape = col_shape
	_leaf_body.add_child(_door_col)

	# Warm overhead beacon light
	_sconce_light = OmniLight3D.new()
	_sconce_light.light_color = accent_color.lerp(Color(1.0, 0.78, 0.36, 1.0), 0.45)
	_sconce_light.light_energy = 1.6
	_sconce_light.omni_range = 6.2
	_sconce_light.position = Vector3(0.0, _door_height - 0.25, 0.0)
	add_child(_sconce_light)

	# Floating prompt label above the door
	_prompt_label = Label3D.new()
	_prompt_label.text = "%s\nPress E to Open" % room_title.to_upper()
	_prompt_label.modulate = Color(1.0, 0.88, 0.46, 1.0)
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.font_size = 30
	_prompt_label.position = Vector3(0.0, _door_height + 0.92, 0.0)
	add_child(_prompt_label)


func open_door() -> void:
	if is_open:
		return
	is_open = true
	if _leaf_body:
		_leaf_body.set_deferred("collision_layer", 0)
	if _door_col:
		_door_col.set_deferred("disabled", true)
	if _prompt_label:
		_prompt_label.visible = false
	if _lock_mat:
		DungeonTextures.set_material_tint(_lock_mat, Color(0.40, 0.98, 0.62, 1.0))
		DungeonTextures.set_material_emission(_lock_mat, Color(0.32, 0.96, 0.55, 1.0), 1.2)
	if _sconce_light:
		_sconce_light.light_color = Color(0.55, 0.95, 0.72, 1.0)
		_sconce_light.light_energy = 1.1
	GameState.request_camera_shake(0.14, 0.16)
	SoundManager.play_sfx_at("door_open", global_position, 0.90, 1.0, 0.06)
	door_opened.emit(room_id, self)


func _process(delta: float) -> void:
	if _hinge_pivot == null:
		return

	if is_open:
		_open_angle = move_toward(_open_angle, _target_angle, 5.4 * delta)
		_hinge_pivot.rotation.y = _open_angle
		return

	_pulse_phase += delta * 3.0
	if _lock_mat:
		_lock_mat.set_shader_parameter("emission_energy", 1.8 + sin(_pulse_phase) * 0.6)

	var player: Node3D = GameState.get_nearest_player(global_position)
	if player == null:
		return

	var flat_diff: Vector3 = player.global_position - global_position
	flat_diff.y = 0.0
	var dist: float = flat_diff.length()

	if _prompt_label:
		var touch_on: bool = GameState.is_touch_controls_active()
		if dist <= interact_radius:
			_prompt_label.text = "%s\n%s" % [room_title.to_upper(), "Tap OPEN" if touch_on else "[E] Open Door"]
			_prompt_label.modulate = Color(1.0, 0.96, 0.54, 1.0)
		else:
			_prompt_label.text = "%s\n%s" % [room_title.to_upper(), "(Closed — Walk up to Open)" if touch_on else "(Closed — Press E nearby)"]
			_prompt_label.modulate = Color(0.88, 0.78, 0.56, 0.90)

	if not get_tree().paused and dist <= interact_radius and Input.is_action_just_pressed("interact"):
		open_door()


func get_interact_prompt_info(player_pos: Vector3) -> Dictionary:
	if is_open:
		return {"available": false}
	var flat_diff: Vector3 = player_pos - global_position
	flat_diff.y = 0.0
	var dist: float = flat_diff.length()
	return {
		"available": dist <= interact_radius,
		"distance": dist,
		"label": "OPEN",
	}
