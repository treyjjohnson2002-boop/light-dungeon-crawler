class_name LootDrop
extends Node3D
## 3D world loot pickup with pop-out arc, bob/spin animation, rarity beam,
## and smooth magnetic collection by nearby living players.

@export var magnet_radius: float = 4.6
@export var pickup_radius: float = 1.38
@export var magnet_speed: float = 14.5
@export var arena_clamp: float = 11.2

var loot_data: Dictionary = {}

var _visual: Node3D
var _label: Label3D
var _velocity: Vector3 = Vector3.ZERO
var _settle_timer: float = 0.28
var _retry_cooldown: float = 0.0
var _bob_phase: float = 0.0
var _landed: bool = false
var _collected: bool = false


func configure_gold(amount: int, launch_vel: Vector3 = Vector3.ZERO) -> void:
	loot_data = {
		"kind": "gold",
		"amount": maxi(1, amount),
	}
	_init_motion(launch_vel)
	_build_visual(
		"+%dg" % int(loot_data["amount"]),
		Color(1.0, 0.84, 0.22, 1.0),
		"gold",
		false
	)


func configure_item(item_id: String, qty: int = 1, launch_vel: Vector3 = Vector3.ZERO) -> void:
	var def: Dictionary = InventoryComponent.get_item_def(item_id)
	if def.is_empty():
		queue_free()
		return
	loot_data = {
		"kind": "item",
		"item_id": item_id,
		"qty": maxi(1, qty),
	}
	_init_motion(launch_vel)
	var rarity: String = str(def.get("rarity", "common"))
	var item_type: String = str(def.get("type", "consumable"))
	var w_class: String = str(def.get("weapon_class", ""))
	var style_key: String = w_class if (item_type == "weapon" and not w_class.is_empty()) else item_type
	var col: Color = def.get("color", InventoryComponent.get_rarity_color(rarity))
	var show_beam: bool = rarity in ["rare", "epic", "legendary"] and item_type != "consumable"
	var tag: String = "" if rarity == "common" else " [%s]" % rarity.to_upper()
	_build_visual(str(def["name"]) + tag, col, style_key, show_beam)


func _init_motion(launch_vel: Vector3) -> void:
	add_to_group("loot_drops")
	_bob_phase = randf() * TAU
	if launch_vel.length_squared() > 0.001:
		_velocity = launch_vel
	else:
		var angle: float = randf() * TAU
		var horiz: float = randf_range(1.6, 3.2)
		_velocity = Vector3(cos(angle) * horiz, randf_range(4.0, 5.4), sin(angle) * horiz)


static var _shared_trim_mat: StandardMaterial3D = null
static var _shared_wood_mat: StandardMaterial3D = null
static var _shared_cork_mat: StandardMaterial3D = null
static var _shared_item_mats: Dictionary = {}
static var _shared_beam_mats: Dictionary = {}
static var _shared_beam_mesh: CylinderMesh = null
static var _shared_torus_meshes: Dictionary = {}


static func _get_cached_item_mat(col: Color) -> StandardMaterial3D:
	var key: String = "%d_%d_%d" % [int(round(col.r * 255.0)), int(round(col.g * 255.0)), int(round(col.b * 255.0))]
	if not _shared_item_mats.has(key):
		var im: StandardMaterial3D = LowPolyMeshes.make_mat(col, 0.48, 0.28, col, 1.85)
		RealismPass.enhance_material(im, 2.0, 0.65, "weapon")
		_shared_item_mats[key] = im
	return _shared_item_mats[key] as StandardMaterial3D


static func _get_cached_beam_mat(col: Color) -> StandardMaterial3D:
	var key: String = "%d_%d_%d" % [int(round(col.r * 255.0)), int(round(col.g * 255.0)), int(round(col.b * 255.0))]
	if not _shared_beam_mats.has(key):
		var beam_mat: StandardMaterial3D = StandardMaterial3D.new()
		beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam_mat.albedo_color = Color(col.r, col.g, col.b, 0.28)
		beam_mat.emission_enabled = true
		beam_mat.emission = col
		beam_mat.emission_energy_multiplier = 2.2
		_shared_beam_mats[key] = beam_mat
	return _shared_beam_mats[key] as StandardMaterial3D


static func _disable_shadows_recursive(node: Node) -> void:
	if node is GeometryInstance3D:
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in node.get_children():
		_disable_shadows_recursive(c)


func _build_visual(title: String, col: Color, kind_style: String, show_beam: bool) -> void:
	if _visual != null:
		return

	_visual = Node3D.new()
	add_child(_visual)

	if _shared_trim_mat == null:
		_shared_trim_mat = LowPolyMeshes.make_mat(Color(0.95, 0.78, 0.30, 1.0), 0.76, 0.26)
	if _shared_wood_mat == null:
		_shared_wood_mat = LowPolyMeshes.make_mat(Color(0.46, 0.28, 0.14, 1.0), 0.05, 0.80)
	if _shared_cork_mat == null:
		_shared_cork_mat = LowPolyMeshes.make_mat(Color(0.56, 0.38, 0.22, 1.0), 0.0, 0.85)

	var mat: StandardMaterial3D = _get_cached_item_mat(col)
	var trim_mat: StandardMaterial3D = _shared_trim_mat
	var wood_mat: StandardMaterial3D = _shared_wood_mat
	var cork_mat: StandardMaterial3D = _shared_cork_mat

	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	if kind_style == "gold":
		mesh_inst.mesh = LowPolyMeshes.lathe("loot_coin", [
			Vector3(0.24, -0.05, 0.86),
			Vector3(0.28, 0.0, 1.08),
			Vector3(0.24, 0.05, 0.96),
		], 8)
		mesh_inst.set_surface_override_material(0, mat)
		mesh_inst.rotation.x = deg_to_rad(90.0)
	elif kind_style == "consumable":
		mesh_inst.mesh = LowPolyMeshes.lathe("loot_potion", [
			Vector3(0.14, -0.22, 0.80),
			Vector3(0.22, -0.06, 0.98),
			Vector3(0.19, 0.08, 1.04),
			Vector3(0.08, 0.16, 1.02),
			Vector3(0.10, 0.22, 1.06),
		], 7)
		mesh_inst.set_surface_override_material(0, mat)
		LowPolyMeshes.add_detail(
			_visual, "Cork",
			LowPolyMeshes.lathe("loot_cork", [
				Vector3(0.065, -0.04, 0.88),
				Vector3(0.075, 0.04, 1.04),
			], 6),
			cork_mat, Vector3(0.0, 0.25, 0.0)
		)
	elif kind_style in ["weapon", "sword", "dagger"]:
		var blade_len: float = 0.52 if kind_style == "dagger" else 0.78
		mesh_inst.mesh = LowPolyMeshes.sword_blade("loot_" + kind_style, blade_len, 0.14 if kind_style == "dagger" else 0.16, 0.06, 0.25, 0.0, 1.15)
		mesh_inst.set_surface_override_material(0, mat)
		mesh_inst.rotation_degrees = Vector3(68.0, 0.0, 22.0)
		LowPolyMeshes.add_detail(
			mesh_inst, "LootGuard",
			LowPolyMeshes.beveled_block("loot_guard", Vector3(0.28, 0.08, 0.09), 0.02),
			trim_mat, Vector3(0.0, 0.0, blade_len * 0.45)
		)
	elif kind_style == "axe":
		mesh_inst.mesh = LowPolyMeshes.beveled_block("loot_axe_haft", Vector3(0.08, 0.85, 0.08), 0.015)
		mesh_inst.set_surface_override_material(0, wood_mat)
		mesh_inst.rotation_degrees = Vector3(16.0, 0.0, 28.0)
		LowPolyMeshes.add_detail(mesh_inst, "AxeHead", LowPolyMeshes.beveled_block("loot_axe_head", Vector3(0.42, 0.32, 0.09), 0.02), mat, Vector3(0.18, 0.24, 0.0))
	elif kind_style == "bow":
		mesh_inst.mesh = LowPolyMeshes.curved_horn("loot_bow_arc", 0.85, 0.055, 0.045, Vector3(0.32, 0.0, 0.0), 5, 5)
		mesh_inst.set_surface_override_material(0, mat)
		mesh_inst.position = Vector3(-0.12, -0.35, 0.0)
		LowPolyMeshes.add_detail(mesh_inst, "BowGrip", LowPolyMeshes.beveled_block("loot_bow_grip", Vector3(0.09, 0.18, 0.09), 0.015), trim_mat, Vector3(0.14, 0.42, 0.0))
	elif kind_style in ["staff", "wand"]:
		var h: float = 0.96 if kind_style == "staff" else 0.54
		mesh_inst.mesh = LowPolyMeshes.beveled_block("loot_" + kind_style + "_rod", Vector3(0.07, h, 0.07), 0.015)
		mesh_inst.set_surface_override_material(0, wood_mat)
		mesh_inst.rotation_degrees = Vector3(14.0, 0.0, 22.0)
		LowPolyMeshes.add_detail(mesh_inst, "FocusGem", LowPolyMeshes.crystal("loot_focus_gem", 0.14 if kind_style == "staff" else 0.11, 0.34, 5), mat, Vector3(0.0, h * 0.56, 0.0))
	elif kind_style in ["ring", "bracelet"]:
		var rad: float = 0.24 if kind_style == "bracelet" else 0.18
		if not _shared_torus_meshes.has(kind_style):
			var torus: TorusMesh = TorusMesh.new()
			torus.inner_radius = rad * 0.62
			torus.outer_radius = rad
			torus.rings = 10
			torus.ring_segments = 6
			_shared_torus_meshes[kind_style] = torus
		mesh_inst.mesh = _shared_torus_meshes[kind_style]
		mesh_inst.set_surface_override_material(0, trim_mat)
		mesh_inst.rotation_degrees = Vector3(65.0, 0.0, 0.0)
		LowPolyMeshes.add_detail(mesh_inst, "RingGem", LowPolyMeshes.crystal("loot_ring_gem", 0.09, 0.18, 5), mat, Vector3(0.0, 0.0, -rad))
	elif kind_style == "necklace":
		mesh_inst.mesh = LowPolyMeshes.crystal("loot_neck_gem", 0.20, 0.44, 6)
		mesh_inst.set_surface_override_material(0, mat)
		LowPolyMeshes.add_detail(mesh_inst, "NeckSetting", LowPolyMeshes.beveled_block("loot_neck_set", Vector3(0.28, 0.10, 0.16), 0.02), trim_mat, Vector3(0.0, 0.20, 0.0))
	elif kind_style == "armor":
		mesh_inst.mesh = LowPolyMeshes.beveled_block("loot_armor_chest", Vector3(0.54, 0.56, 0.32), 0.065, Vector2(1.08, 1.02), Vector2(0.82, 0.84))
		mesh_inst.set_surface_override_material(0, mat)
		LowPolyMeshes.add_detail(
			_visual, "PauldronL",
			LowPolyMeshes.pauldron("loot_pauldron", 0.24, 0.20, 0.28, 0.04),
			mat, Vector3(-0.34, 0.18, 0.0), Vector3(0.0, 0.0, 14.0)
		)
		LowPolyMeshes.add_detail(
			_visual, "PauldronR",
			LowPolyMeshes.pauldron("loot_pauldron", 0.24, 0.20, 0.28, 0.04),
			mat, Vector3(0.34, 0.18, 0.0), Vector3(0.0, 180.0, -14.0)
		)
		LowPolyMeshes.add_detail(
			_visual, "ChestCrest",
			LowPolyMeshes.crystal("loot_crest", 0.09, 0.18, 4),
			trim_mat, Vector3(0.0, 0.06, -0.17), Vector3.ZERO, Vector3(1.0, 1.0, 0.45)
		)
	else:
		mesh_inst.mesh = LowPolyMeshes.crystal("loot_relic", 0.26, 0.56, 6)
		mesh_inst.set_surface_override_material(0, mat)
	_visual.add_child(mesh_inst)
	_disable_shadows_recursive(_visual)

	# Rarity light pillar + point light only for rare/epic/legendary gear (keeps multi-kills light-free!)
	if show_beam:
		if _shared_beam_mesh == null:
			_shared_beam_mesh = CylinderMesh.new()
			_shared_beam_mesh.top_radius = 0.07
			_shared_beam_mesh.bottom_radius = 0.22
			_shared_beam_mesh.height = 2.8
			_shared_beam_mesh.radial_segments = 8
		var beam: MeshInstance3D = MeshInstance3D.new()
		beam.mesh = _shared_beam_mesh
		beam.set_surface_override_material(0, _get_cached_beam_mat(col))
		beam.position = Vector3(0.0, 1.35, 0.0)
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(beam)

		var light: OmniLight3D = OmniLight3D.new()
		light.light_color = col
		light.light_energy = 2.2
		light.omni_range = 4.6
		light.position = Vector3(0.0, 0.35, 0.0)
		add_child(light)

	_label = Label3D.new()
	_label.text = title
	_label.modulate = col.lerp(Color.WHITE, 0.35)
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.font_size = 28
	_label.position = Vector3(0.0, 1.05, 0.0)
	add_child(_label)


func _process(delta: float) -> void:
	if _collected:
		return

	_bob_phase += delta * 3.8
	if _visual:
		_visual.rotation.y += delta * 2.4
		_visual.position.y = 0.32 + sin(_bob_phase) * 0.1

	if not _landed:
		_velocity.y -= 16.0 * delta
		var next_pos: Vector3 = global_position + _velocity * delta
		for w in GameState.current_wall_rects:
			var wp: Vector3 = w["pos"]
			var ws: Vector3 = w["size"]
			if absf(next_pos.x - wp.x) < (ws.x * 0.5 + 0.45) and absf(next_pos.z - wp.z) < (ws.z * 0.5 + 0.45):
				next_pos.x = global_position.x
				next_pos.z = global_position.z
				_velocity.x = 0.0
				_velocity.z = 0.0
				break
		global_position = next_pos
		var room_c: Vector3 = GameState.current_room_center
		var clamp_x: float = maxf(4.0, GameState.current_room_half_size.x - 1.35)
		var clamp_z: float = maxf(4.0, GameState.current_room_half_size.y - 1.35)
		global_position.x = clampf(global_position.x, room_c.x - clamp_x, room_c.x + clamp_x)
		global_position.z = clampf(global_position.z, room_c.z - clamp_z, room_c.z + clamp_z)
		if global_position.y <= 0.12:
			global_position.y = 0.12
			_velocity = Vector3.ZERO
			_landed = true

	if _settle_timer > 0.0:
		_settle_timer -= delta
		return
	if _retry_cooldown > 0.0:
		_retry_cooldown -= delta
		return

	var target: Node3D = GameState.get_nearest_player(global_position)
	if target == null:
		return

	var diff: Vector3 = target.global_position - global_position
	diff.y = 0.0
	var dist: float = diff.length()
	var effective_magnet: float = 6.8 if str(loot_data.get("kind", "")) == "gold" else magnet_radius
	if dist <= pickup_radius:
		if target.has_method("collect_loot") and target.collect_loot(loot_data):
			_collected = true
			queue_free()
		else:
			_retry_cooldown = 1.2
	elif dist <= effective_magnet and dist > 0.01:
		var pull_dir: Vector3 = diff.normalized()
		global_position += pull_dir * magnet_speed * delta
