class_name EnemyBase
extends CharacterBody3D
## Shared base class for dungeon enemies: health, chill, knockback, facing,
## hit-flash feedback, XP drops, and clean death notification.

signal enemy_died(enemy: EnemyBase)

@export var enemy_name: String = "Enemy"
@export var move_speed: float = 4.2
@export var xp_reward: int = 35
@export var knockback_friction: float = 34.0
@export var knockback_resistance: float = 1.0
@export var turn_speed: float = 10.0
@export var gravity: float = 24.0
@export var show_hp_label: bool = true
@export var drops_loot: bool = true

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var visual: Node3D = $Visual
@onready var body_mesh: MeshInstance3D = $Visual/BodyMesh
@onready var hp_label: Label3D = $HpLabel

var _facing_dir: Vector3 = Vector3.FORWARD
var _walk_phase: float = 0.0
var _knockback_velocity: Vector3 = Vector3.ZERO
var _hit_flash_timer: float = 0.0
var _chill_timer: float = 0.0
var _death_timer: float = 0.0
var _body_material: StandardMaterial3D
var _leg_pivot_l: Node3D
var _leg_pivot_r: Node3D
var _cape_pivot: Node3D


func _ready() -> void:
	add_to_group("enemies")
	_upgrade_visual_model()
	_body_material = _duplicate_mesh_material(body_mesh)
	if visual:
		_leg_pivot_l = visual.get_node_or_null("LegPivotL") as Node3D
		_leg_pivot_r = visual.get_node_or_null("LegPivotR") as Node3D
		_cape_pivot = visual.get_node_or_null("CapePivot") as Node3D

	health.health_changed.connect(_on_health_changed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)

	if hp_label:
		hp_label.visible = show_hp_label
	_update_hp_label()
	_on_enemy_ready()


func _upgrade_visual_model() -> void:
	pass


func _on_enemy_ready() -> void:
	pass


func _physics_process(delta: float) -> void:
	_tick_status(delta)

	if health.is_dead:
		_death_timer -= delta
		if visual:
			var shrink: float = clampf(_death_timer / 0.35, 0.05, 1.0)
			visual.scale = Vector3.ONE * shrink
		if _death_timer <= 0.0:
			queue_free()
		return

	var target: Node3D = GameState.get_nearest_player(global_position)
	_tick_ai(delta, target)

	if _knockback_velocity.length_squared() > 0.01:
		velocity.x += _knockback_velocity.x
		velocity.z += _knockback_velocity.z
		_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, knockback_friction * delta)

	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= gravity * delta

	move_and_slide()
	_update_walk_motion(delta)


func _update_walk_motion(delta: float) -> void:
	if visual == null:
		return
	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	if horiz_speed > 0.3:
		_walk_phase += delta * clampf(horiz_speed * 2.1, 5.5, 13.5)
		visual.position.y = lerpf(visual.position.y, absf(sin(_walk_phase)) * 0.055, 12.0 * delta)
		if _leg_pivot_l and _leg_pivot_r:
			var stride: float = sin(_walk_phase) * 0.5
			_leg_pivot_l.rotation.x = stride
			_leg_pivot_r.rotation.x = -stride
		else:
			# Subtle gliding robe sway for robed enemies like Cultists
			visual.rotation.z = lerpf(visual.rotation.z, sin(_walk_phase) * 0.055, 10.0 * delta)
		if _cape_pivot:
			var target_cape: float = -deg_to_rad(16.0) - clampf(horiz_speed * 0.035, 0.0, 0.28) - absf(sin(_walk_phase)) * 0.12
			_cape_pivot.rotation.x = lerpf(_cape_pivot.rotation.x, target_cape, 9.0 * delta)
	else:
		visual.position.y = lerpf(visual.position.y, 0.0, 10.0 * delta)
		visual.rotation.z = lerpf(visual.rotation.z, 0.0, 10.0 * delta)
		if _leg_pivot_l and _leg_pivot_r:
			_leg_pivot_l.rotation.x = lerpf(_leg_pivot_l.rotation.x, 0.0, 10.0 * delta)
			_leg_pivot_r.rotation.x = lerpf(_leg_pivot_r.rotation.x, 0.0, 10.0 * delta)
		if _cape_pivot:
			_cape_pivot.rotation.x = lerpf(_cape_pivot.rotation.x, -deg_to_rad(12.0), 8.0 * delta)


func _tick_ai(_delta: float, _target: Node3D) -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func get_speed_multiplier() -> float:
	return 0.48 if _chill_timer > 0.0 else 1.0


func apply_chill(duration: float) -> void:
	if health.is_dead:
		return
	_chill_timer = maxf(_chill_timer, duration)
	_refresh_status_visual()
	_update_hp_label()
	GameState.log_event("%s chilled for %.1fs!" % [enemy_name, duration])


func apply_difficulty_scale(hp_mult: float, damage_mult: float, speed_mult: float = 1.0) -> void:
	if health:
		health.max_health = maxi(1, int(round(health.max_health * hp_mult)))
		health.reset_health()
	move_speed *= speed_mult
	_on_difficulty_scaled(damage_mult)
	_update_hp_label()


func _on_difficulty_scaled(_damage_mult: float) -> void:
	pass


func _face_direction(dir: Vector3, delta: float, instant: bool = false) -> void:
	var flat: Vector3 = Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() < 0.0001:
		return
	_facing_dir = flat.normalized()
	var target_yaw: float = atan2(-_facing_dir.x, -_facing_dir.z)
	if visual:
		if instant:
			visual.rotation.y = target_yaw
		else:
			visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, turn_speed * delta)


func _tick_status(delta: float) -> void:
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if _hit_flash_timer <= 0.0:
			_refresh_status_visual()

	if _chill_timer > 0.0:
		_chill_timer = maxf(0.0, _chill_timer - delta)
		if _chill_timer <= 0.0:
			_refresh_status_visual()
			_update_hp_label()


func _refresh_status_visual() -> void:
	if _body_material == null:
		return
	if _hit_flash_timer > 0.0:
		_body_material.emission_enabled = true
		_body_material.emission = Color(1.0, 0.92, 0.82)
		_body_material.emission_energy_multiplier = 2.0
	elif _chill_timer > 0.0:
		_body_material.emission_enabled = true
		_body_material.emission = Color(0.45, 0.88, 1.0)
		_body_material.emission_energy_multiplier = 1.15
	else:
		_apply_idle_emission()


func _apply_idle_emission() -> void:
	if _body_material:
		_body_material.emission_enabled = false


func _update_hp_label() -> void:
	if hp_label == null or not show_hp_label:
		return
	if health.is_dead:
		hp_label.text = ""
	elif _chill_timer > 0.0:
		hp_label.text = "%s\n%d / %d [CHILLED]" % [enemy_name, health.current_health, health.max_health]
	else:
		hp_label.text = "%s\n%d / %d" % [enemy_name, health.current_health, health.max_health]


func _duplicate_mesh_material(mesh_node: MeshInstance3D) -> StandardMaterial3D:
	if mesh_node == null:
		return null
	var src: Material = mesh_node.get_surface_override_material(0)
	if src == null and mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
		src = mesh_node.mesh.surface_get_material(0)
	if src is StandardMaterial3D:
		var mat: StandardMaterial3D = (src as StandardMaterial3D).duplicate()
		mesh_node.set_surface_override_material(0, mat)
		return mat
	return null


func _on_health_changed(_current: int, _max_hp: int) -> void:
	_update_hp_label()


func _on_damaged(amount: int, knockback: Vector3, _source_id: int) -> void:
	_knockback_velocity = knockback * knockback_resistance
	_hit_flash_timer = 0.13
	_refresh_status_visual()
	GameState.log_event("Hit %s for %d damage" % [enemy_name, amount])


func _on_died(_source_id: int) -> void:
	_death_timer = 0.35
	_chill_timer = 0.0
	_deactivate_attack_nodes()
	if hurtbox:
		hurtbox.set_deferred("monitorable", false)
	var col = get_node_or_null("CollisionShape3D")
	if col is CollisionShape3D:
		col.set_deferred("disabled", true)
	if hp_label:
		hp_label.visible = false
	if xp_reward > 0:
		GameState.grant_xp(xp_reward)
		GameState.log_event("%s defeated! +%d XP" % [enemy_name, xp_reward])
	else:
		GameState.log_event("%s defeated! (No XP — destroy the nest!)" % enemy_name)
	enemy_died.emit(self)


func _deactivate_attack_nodes() -> void:
	pass
