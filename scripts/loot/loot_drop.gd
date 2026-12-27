class_name LootDrop
extends Node3D
## 3D world loot pickup with pop-out arc, bob/spin animation, rarity beam,
## and smooth magnetic collection by nearby living players.

@export var magnet_radius: float = 2.8
@export var pickup_radius: float = 1.15
@export var magnet_speed: float = 11.5
@export var arena_clamp: float = 11.2

var loot_data: Dictionary = {}

var _visual: Node3D
var _label: Label3D
var _velocity: Vector3 = Vector3.ZERO
var _settle_timer: float = 0.32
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
	var col: Color = def.get("color", InventoryComponent.get_rarity_color(rarity))
	var show_beam: bool = rarity in ["rare", "epic", "legendary"] and item_type != "consumable"
	var tag: String = "" if rarity == "common" else " [%s]" % rarity.to_upper()
	_build_visual(str(def["name"]) + tag, col, item_type, show_beam)


func _init_motion(launch_vel: Vector3) -> void:
	add_to_group("loot_drops")
	_bob_phase = randf() * TAU
	if launch_vel.length_squared() > 0.001:
		_velocity = launch_vel
	else:
		var angle: float = randf() * TAU
		var horiz: float = randf_range(1.6, 3.4)
		_velocity = Vector3(cos(angle) * horiz, randf_range(4.2, 5.8), sin(angle) * horiz)


func _build_visual(title: String, col: Color, kind_style: String, show_beam: bool) -> void:
	if _visual != null:
		return

	_visual = Node3D.new()
	add_child(_visual)

	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.0
	mat.roughness = 0.3
	mat.metallic = 0.45

	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	if kind_style == "gold":
		var coin: CylinderMesh = CylinderMesh.new()
		coin.top_radius = 0.24
		coin.bottom_radius = 0.24
		coin.height = 0.08
		coin.material = mat
		mesh_inst.mesh = coin
		mesh_inst.rotation.x = deg_to_rad(90.0)
	elif kind_style == "consumable":
		var bottle: CylinderMesh = CylinderMesh.new()
		bottle.top_radius = 0.14
		bottle.bottom_radius = 0.2
		bottle.height = 0.42
		bottle.material = mat
		mesh_inst.mesh = bottle
	elif kind_style == "weapon":
		var blade: BoxMesh = BoxMesh.new()
		blade.size = Vector3(0.14, 0.78, 0.22)
		blade.material = mat
		mesh_inst.mesh = blade
		mesh_inst.rotation.z = deg_to_rad(25.0)
	elif kind_style == "armor":
		var chest: BoxMesh = BoxMesh.new()
		chest.size = Vector3(0.52, 0.54, 0.28)
		chest.material = mat
		mesh_inst.mesh = chest
		var sh_mesh: BoxMesh = BoxMesh.new()
		sh_mesh.size = Vector3(0.22, 0.2, 0.26)
		sh_mesh.material = mat
		var left_sh: MeshInstance3D = MeshInstance3D.new()
		left_sh.mesh = sh_mesh
		left_sh.position = Vector3(-0.34, 0.16, 0.0)
		_visual.add_child(left_sh)
		var right_sh: MeshInstance3D = MeshInstance3D.new()
		right_sh.mesh = sh_mesh
		right_sh.position = Vector3(0.34, 0.16, 0.0)
		_visual.add_child(right_sh)
	else:
		var gem: SphereMesh = SphereMesh.new()
		gem.radius = 0.26
		gem.height = 0.52
		gem.material = mat
		mesh_inst.mesh = gem
	_visual.add_child(mesh_inst)

	# Rarity light pillar for rare/epic/legendary gear
	if show_beam:
		var beam_mesh: CylinderMesh = CylinderMesh.new()
		beam_mesh.top_radius = 0.07
		beam_mesh.bottom_radius = 0.22
		beam_mesh.height = 2.8
		var beam_mat: StandardMaterial3D = StandardMaterial3D.new()
		beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		beam_mat.albedo_color = Color(col.r, col.g, col.b, 0.28)
		beam_mat.emission_enabled = true
		beam_mat.emission = col
		beam_mat.emission_energy_multiplier = 2.2
		beam_mesh.material = beam_mat
		var beam: MeshInstance3D = MeshInstance3D.new()
		beam.mesh = beam_mesh
		beam.position = Vector3(0.0, 1.35, 0.0)
		add_child(beam)

	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = col
	light.light_energy = 1.6 if not show_beam else 2.4
	light.omni_range = 3.2 if not show_beam else 5.0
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
		global_position += _velocity * delta
		var clamp_x: float = maxf(4.0, GameState.current_room_half_size.x - 1.35)
		var clamp_z: float = maxf(4.0, GameState.current_room_half_size.y - 1.35)
		global_position.x = clampf(global_position.x, -clamp_x, clamp_x)
		global_position.z = clampf(global_position.z, -clamp_z, clamp_z)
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
	if dist <= pickup_radius:
		if target.has_method("collect_loot") and target.collect_loot(loot_data):
			_collected = true
			queue_free()
		else:
			_retry_cooldown = 1.2
	elif dist <= magnet_radius and dist > 0.01:
		var pull_dir: Vector3 = diff.normalized()
		global_position += pull_dir * magnet_speed * delta
