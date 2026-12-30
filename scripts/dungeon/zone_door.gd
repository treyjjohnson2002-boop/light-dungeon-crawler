class_name ZoneDoor
extends Node3D
## Walk-through dungeon gate mounted in the north wall.
## Seals shut during combat and slides into the floor once the room is cleared,
## revealing a glowing doorway that advances players to the next zone.

signal player_entered_door

@export var door_width: float = 4.4
@export var door_height: float = 3.2
@export var seamless_mode: bool = true

var _gate_body: StaticBody3D
var _gate_collision: CollisionShape3D
var _backstop_body: StaticBody3D = null
var _backstop_col: CollisionShape3D = null
var _portal_mesh: MeshInstance3D
var _portal_mat: StandardMaterial3D
var _threshold_mesh: MeshInstance3D
var _threshold_mat: StandardMaterial3D
var _frame_mat: ShaderMaterial
var _gate_mat: ShaderMaterial
var _seal_mat: ShaderMaterial
var _beacon_light: OmniLight3D
var _status_label: Label3D
var _trigger_area: Area3D

var _is_unlocked: bool = false
var _is_victory_portal: bool = false
var _transition_consumed: bool = false
var _gate_target_y: float = 1.6
var _pulse_phase: float = 0.0


func _ready() -> void:
	_build_doorway()
	lock_door("SEALED — Defeat all enemies")


func set_theme(theme_id: String, stone_color: Color) -> void:
	if _frame_mat:
		DungeonTextures.apply_cutout_wall_theme(_frame_mat, stone_color.lightened(0.16), theme_id, 0.55, 0.08 if theme_id == "citadel" else 0.0)
	if _gate_mat:
		var door_tint: Color = Color(0.56, 0.42, 0.30, 1.0).lerp(stone_color.lightened(0.18), 0.32)
		if theme_id == "citadel":
			door_tint = Color(0.46, 0.38, 0.58, 1.0)
		elif theme_id == "glacier":
			door_tint = Color(0.48, 0.68, 0.84, 1.0)
		elif theme_id == "volcano":
			door_tint = Color(0.44, 0.28, 0.24, 1.0)
		elif theme_id == "sanctum":
			door_tint = Color(0.38, 0.52, 0.36, 1.0)
		DungeonTextures.apply_cutout_door_theme(_gate_mat, door_tint, theme_id, 0.44, 0.22 if theme_id == "cave" else 0.32)


func set_light_active(active: bool) -> void:
	if _beacon_light != null and is_instance_valid(_beacon_light):
		_beacon_light.visible = active


func _build_doorway() -> void:
	_frame_mat = DungeonTextures.create_cutout_wall_material(Color(0.34, 0.31, 0.39, 1.0), 0.55)

	# Left & right stone archway columns + top lintel
	var col_mesh: BoxMesh = BoxMesh.new()
	col_mesh.size = Vector3(0.7, door_height + 0.6, 1.35)
	col_mesh.material = _frame_mat

	var left_jamb: MeshInstance3D = MeshInstance3D.new()
	left_jamb.mesh = col_mesh
	left_jamb.position = Vector3(-door_width * 0.5 - 0.35, (door_height + 0.6) * 0.5, 0.0)
	add_child(left_jamb)

	var right_jamb: MeshInstance3D = MeshInstance3D.new()
	right_jamb.mesh = col_mesh
	right_jamb.position = Vector3(door_width * 0.5 + 0.35, (door_height + 0.6) * 0.5, 0.0)
	add_child(right_jamb)

	var lintel_mesh: BoxMesh = BoxMesh.new()
	lintel_mesh.size = Vector3(door_width + 1.6, 0.65, 1.45)
	lintel_mesh.material = _frame_mat

	var lintel: MeshInstance3D = MeshInstance3D.new()
	lintel.mesh = lintel_mesh
	lintel.position = Vector3(0.0, door_height + 0.35, 0.0)
	add_child(lintel)

	# Sliding ornate ironwood & forged-iron gate slab (blocks exit while locked)
	_gate_body = StaticBody3D.new()
	_gate_body.collision_layer = 1
	_gate_body.collision_mask = 0
	_gate_body.position = Vector3(0.0, door_height * 0.5, 0.0)
	add_child(_gate_body)

	_gate_mat = DungeonTextures.create_cutout_door_material(Color(0.52, 0.38, 0.28, 1.0), 0.44, 0.28)
	var iron_mat: ShaderMaterial = DungeonTextures.create_cutout_prop_material(Color(0.22, 0.23, 0.28, 1.0), 0.78, 0.34)
	var gold_mat: ShaderMaterial = DungeonTextures.create_cutout_prop_material(Color(0.94, 0.76, 0.30, 1.0), 0.80, 0.26)
	_seal_mat = DungeonTextures.create_cutout_prop_material(
		Color(1.0, 0.34, 0.22, 1.0), 0.25, 0.22, Color(1.0, 0.26, 0.16, 1.0), 2.4
	)

	LowPolyMeshes.add_detail(
		_gate_body, "GateSlab",
		LowPolyMeshes.beveled_block("zdoor_slab_%.1f_%.1f" % [door_width, door_height], Vector3(door_width, door_height, 0.62), 0.06),
		_gate_mat
	)
	# Forged iron crossbars & center double-door astragal
	for band_y in [-door_height * 0.32, 0.0, door_height * 0.32]:
		LowPolyMeshes.add_detail(
			_gate_body, "IronBand_%s" % str(band_y).replace(".", "_").replace("-", "n"),
			LowPolyMeshes.beveled_block("zdoor_band_%.1f" % door_width, Vector3(door_width + 0.04, 0.18, 0.70), 0.025),
			iron_mat, Vector3(0.0, band_y, 0.0)
		)
	LowPolyMeshes.add_detail(
		_gate_body, "CenterAstragal",
		LowPolyMeshes.beveled_block("zdoor_astrag_%.1f" % door_height, Vector3(0.18, door_height - 0.08, 0.72), 0.025),
		iron_mat
	)
	# Ornate gilded ring handles & glowing arcane lock seal on both faces
	for face_z in [-0.38, 0.38]:
		var ftag: String = "F" if face_z < 0.0 else "B"
		for hx in [-0.52, 0.52]:
			LowPolyMeshes.add_detail(
				_gate_body, "Ring_%s_%s" % [ftag, "L" if hx < 0.0 else "R"],
				LowPolyMeshes.crystal("zdoor_ring", 0.11, 0.24, 6),
				gold_mat, Vector3(hx, -0.08, face_z), Vector3.ZERO, Vector3(1.0, 1.0, 0.55)
			)
		LowPolyMeshes.add_detail(
			_gate_body, "RuneSeal_%s" % ftag,
			LowPolyMeshes.crystal("zdoor_seal", 0.24, 0.52, 6),
			_seal_mat, Vector3(0.0, 0.26, face_z), Vector3.ZERO, Vector3(1.0, 1.0, 0.45)
		)

	var gate_shape: BoxShape3D = BoxShape3D.new()
	gate_shape.size = Vector3(door_width, door_height, 0.9)
	_gate_collision = CollisionShape3D.new()
	_gate_collision.shape = gate_shape
	_gate_body.add_child(_gate_collision)

	# Glowing portal energy curtain (used for the Room 8 Victory Portal or non-seamless mode)
	var portal_box: BoxMesh = BoxMesh.new()
	portal_box.size = Vector3(door_width - 0.15, door_height - 0.1, 0.18)
	_portal_mat = StandardMaterial3D.new()
	_portal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_portal_mat.albedo_color = Color(0.25, 0.85, 1.0, 0.42)
	_portal_mat.emission_enabled = true
	_portal_mat.emission = Color(0.25, 0.85, 1.0, 1.0)
	_portal_mat.emission_energy_multiplier = 2.4
	portal_box.material = _portal_mat

	_portal_mesh = MeshInstance3D.new()
	_portal_mesh.mesh = portal_box
	_portal_mesh.position = Vector3(0.0, door_height * 0.5, -0.35)
	_portal_mesh.visible = false
	add_child(_portal_mesh)

	# Glowing floor threshold rune bar (used in seamless_mode so the open corridor is 100% visible!)
	var thresh_box: BoxMesh = BoxMesh.new()
	thresh_box.size = Vector3(door_width - 0.2, 0.06, 0.55)
	_threshold_mat = StandardMaterial3D.new()
	_threshold_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_threshold_mat.albedo_color = Color(0.28, 0.92, 1.0, 0.72)
	_threshold_mat.emission_enabled = true
	_threshold_mat.emission = Color(0.28, 0.92, 1.0, 1.0)
	_threshold_mat.emission_energy_multiplier = 2.6
	thresh_box.material = _threshold_mat

	_threshold_mesh = MeshInstance3D.new()
	_threshold_mesh.mesh = thresh_box
	_threshold_mesh.position = Vector3(0.0, 0.04, 0.0)
	_threshold_mesh.visible = false
	add_child(_threshold_mesh)

	# Overhead beacon light
	_beacon_light = OmniLight3D.new()
	_beacon_light.position = Vector3(0.0, 2.5, 1.1)
	_beacon_light.light_color = Color(0.85, 0.22, 0.2, 1.0)
	_beacon_light.light_energy = 1.6
	_beacon_light.omni_range = 9.0
	add_child(_beacon_light)

	# Floating 3D status label above the doorway
	_status_label = Label3D.new()
	_status_label.position = Vector3(0.0, door_height + 1.15, 0.4)
	_status_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_status_label.font_size = 38
	_status_label.text = "SEALED"
	add_child(_status_label)

	# Invisible backstop behind portal ONLY for non-seamless portal doorways (e.g. Room 8 Victory Gate).
	# Never spawned in seamless walk-through mode so no invisible wall can ever exist in the corridor!
	if not seamless_mode:
		_backstop_body = StaticBody3D.new()
		_backstop_body.collision_layer = 1
		_backstop_body.collision_mask = 0
		_backstop_body.position = Vector3(0.0, door_height * 0.5, -0.95)
		add_child(_backstop_body)
		var backstop_shape: BoxShape3D = BoxShape3D.new()
		backstop_shape.size = Vector3(door_width + 1.0, door_height, 0.5)
		_backstop_col = CollisionShape3D.new()
		_backstop_col.shape = backstop_shape
		_backstop_body.add_child(_backstop_col)

	# Walk-through trigger Area3D (detects player layer 2)
	_trigger_area = Area3D.new()
	_trigger_area.collision_layer = 16
	_trigger_area.collision_mask = 2
	_trigger_area.monitoring = false
	_trigger_area.monitorable = false
	_trigger_area.position = Vector3(0.0, 1.2, 0.25)
	add_child(_trigger_area)

	var trig_shape: BoxShape3D = BoxShape3D.new()
	trig_shape.size = Vector3(door_width - 0.2, 2.4, 1.9)
	var trig_col: CollisionShape3D = CollisionShape3D.new()
	trig_col.shape = trig_shape
	_trigger_area.add_child(trig_col)

	_trigger_area.body_entered.connect(_on_trigger_body_entered)
	_trigger_area.body_exited.connect(_on_trigger_body_exited)


func lock_door(reason_text: String = "SEALED — Defeat all enemies") -> void:
	_is_unlocked = false
	_is_victory_portal = false
	_transition_consumed = false
	_gate_target_y = door_height * 0.5
	if _gate_body:
		_gate_body.visible = true
	_gate_body.set_deferred("collision_layer", 1)
	_gate_collision.set_deferred("disabled", false)
	if _backstop_body != null and is_instance_valid(_backstop_body):
		_backstop_body.set_deferred("collision_layer", 0 if seamless_mode else 1)
	if _backstop_col != null and is_instance_valid(_backstop_col):
		_backstop_col.set_deferred("disabled", seamless_mode)
	_trigger_area.set_deferred("monitoring", false)
	_portal_mesh.visible = false
	_threshold_mesh.visible = false
	_beacon_light.light_color = Color(0.85, 0.22, 0.2, 1.0)
	_beacon_light.light_energy = 1.4
	if _seal_mat:
		DungeonTextures.set_material_tint(_seal_mat, Color(1.0, 0.34, 0.22, 1.0))
		DungeonTextures.set_material_emission(_seal_mat, Color(1.0, 0.26, 0.16, 1.0), 2.4)
	_status_label.text = reason_text
	_status_label.modulate = Color(1.0, 0.65, 0.55, 1.0)


func unlock_door(next_zone_label: String, is_boss_next: bool = false, is_victory_portal: bool = false) -> void:
	_is_unlocked = true
	_is_victory_portal = is_victory_portal
	_transition_consumed = false
	_gate_target_y = -door_height * 0.5 - 0.2
	_gate_body.set_deferred("collision_layer", 0)
	_gate_collision.set_deferred("disabled", true)

	var use_portal_curtain: bool = is_victory_portal or not seamless_mode
	if _backstop_body != null and is_instance_valid(_backstop_body):
		_backstop_body.set_deferred("collision_layer", 1 if use_portal_curtain else 0)
	if _backstop_col != null and is_instance_valid(_backstop_col):
		_backstop_col.set_deferred("disabled", not use_portal_curtain)
	_trigger_area.set_deferred("monitoring", use_portal_curtain)
	_portal_mesh.visible = use_portal_curtain
	_threshold_mesh.visible = not use_portal_curtain

	var col: Color = Color(0.28, 0.92, 1.0, 1.0)
	if is_boss_next:
		col = Color(1.0, 0.38, 0.14, 1.0)
	elif is_victory_portal:
		col = Color(1.0, 0.85, 0.28, 1.0)

	_portal_mat.albedo_color = Color(col.r, col.g, col.b, 0.45)
	_portal_mat.emission = col
	_threshold_mat.albedo_color = Color(col.r, col.g, col.b, 0.72)
	_threshold_mat.emission = col
	_beacon_light.light_color = col
	_beacon_light.light_energy = 3.2
	if _seal_mat:
		DungeonTextures.set_material_tint(_seal_mat, col.lightened(0.18))
		DungeonTextures.set_material_emission(_seal_mat, col, 2.8)
	_status_label.text = ("VICTORY EXIT: %s" if is_victory_portal else "OPEN -> %s") % next_zone_label
	_status_label.modulate = col.lerp(Color.WHITE, 0.3)
	GameState.request_camera_shake(0.22, 0.35)
	SoundManager.play_sfx_at("gate_slide", global_position, 0.85, 0.96, 0.05)


func _process(delta: float) -> void:
	_gate_body.position.y = move_toward(_gate_body.position.y, _gate_target_y, 5.2 * delta)
	if _is_unlocked:
		if _gate_body.visible and _gate_body.position.y <= -door_height * 0.5:
			_gate_body.visible = false
		if _gate_body.collision_layer != 0:
			_gate_body.collision_layer = 0
		if not _gate_collision.disabled:
			_gate_collision.disabled = true
		_pulse_phase += delta * 3.2
		var pulse: float = 0.5 + 0.5 * sin(_pulse_phase)
		_portal_mat.emission_energy_multiplier = 2.0 + pulse * 1.4
		_threshold_mat.emission_energy_multiplier = 1.8 + pulse * 1.4
		_beacon_light.light_energy = 2.6 + pulse * 1.2


func _on_trigger_body_entered(body: Node3D) -> void:
	if not _is_unlocked or _transition_consumed:
		return
	if not (body is Player):
		return
	var hp = body.get_node_or_null("HealthComponent")
	if hp is HealthComponent and hp.is_dead:
		return
	_transition_consumed = true
	call_deferred("_emit_player_entered_door")


func _emit_player_entered_door() -> void:
	player_entered_door.emit()


func _on_trigger_body_exited(body: Node3D) -> void:
	if _is_unlocked and body is Player:
		_transition_consumed = false
