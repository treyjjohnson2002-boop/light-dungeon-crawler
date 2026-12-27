class_name Player
extends CharacterBody3D
## Light 3D dungeon crawler player controller (movement, dash, melee, ranged).

@export var peer_id: int = 1
@export var move_speed: float = 7.5
@export var acceleration: float = 48.0
@export var friction: float = 38.0
@export var gravity: float = 24.0

@export var dash_speed: float = 18.0
@export var dash_duration: float = 0.16
@export var dash_cooldown: float = 0.9

@export var melee_damage: int = 25
@export var melee_cooldown: float = 0.34
@export var melee_active_time: float = 0.14

@export var ranged_damage: int = 18
@export var ranged_cooldown: float = 0.55
@export var projectile_scene: PackedScene = preload("res://scenes/combat/projectile.tscn")

@onready var player_input: PlayerInput = $PlayerInput
@onready var health: HealthComponent = $HealthComponent
@onready var melee_hitbox: HitboxComponent = $Visual/MeleeHitbox
@onready var ranged_muzzle: Marker3D = $Visual/RangedMuzzle
@onready var visual: Node3D = $Visual
@onready var body_mesh: MeshInstance3D = $Visual/BodyMesh
@onready var weapon_pivot: Node3D = $Visual/WeaponPivot
@onready var slash_arc: MeshInstance3D = $Visual/SlashArcMesh

var _facing_dir: Vector3 = Vector3.FORWARD
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD

var _melee_active_timer: float = 0.0
var _melee_cooldown_timer: float = 0.0
var _swing_sign: float = 1.0

var _ranged_cooldown_timer: float = 0.0
var _knockback_velocity: Vector3 = Vector3.ZERO
var _hit_flash_timer: float = 0.0
var _base_body_material: StandardMaterial3D


func _ready() -> void:
	melee_hitbox.damage = melee_damage
	melee_hitbox.owner_id = peer_id
	melee_hitbox.team = "player"
	slash_arc.visible = false

	if body_mesh.mesh and body_mesh.mesh.surface_get_material(0) is StandardMaterial3D:
		_base_body_material = (body_mesh.mesh.surface_get_material(0) as StandardMaterial3D).duplicate()
		body_mesh.set_surface_override_material(0, _base_body_material)

	health.health_changed.connect(_on_health_changed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)

	GameState.register_player(peer_id, self)
	GameState.report_player_health(peer_id, health.current_health, health.max_health)


func _exit_tree() -> void:
	GameState.unregister_player(peer_id)


func _physics_process(delta: float) -> void:
	_tick_timers(delta)

	if health.is_dead:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)
		_apply_gravity(delta)
		move_and_slide()
		return

	var cam: Camera3D = get_viewport().get_camera_3d()
	player_input.poll_local_input(cam, global_position)

	if player_input.dash_pressed and _dash_cooldown_timer <= 0.0 and _dash_timer <= 0.0:
		_start_dash()

	if _dash_timer > 0.0:
		velocity.x = _dash_dir.x * dash_speed
		velocity.z = _dash_dir.z * dash_speed
	else:
		_handle_movement(delta)
		_handle_combat()

	if _knockback_velocity.length_squared() > 0.01:
		velocity.x += _knockback_velocity.x
		velocity.z += _knockback_velocity.z
		_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, 32.0 * delta)

	_update_facing(delta)
	_apply_gravity(delta)
	move_and_slide()


func get_dash_ready_ratio() -> float:
	if dash_cooldown <= 0.0:
		return 1.0
	return clampf(1.0 - (_dash_cooldown_timer / dash_cooldown), 0.0, 1.0)


func get_ranged_ready_ratio() -> float:
	if ranged_cooldown <= 0.0:
		return 1.0
	return clampf(1.0 - (_ranged_cooldown_timer / ranged_cooldown), 0.0, 1.0)


func _tick_timers(delta: float) -> void:
	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)
		if _dash_timer <= 0.0:
			health.external_invulnerable = false
	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
	if _melee_cooldown_timer > 0.0:
		_melee_cooldown_timer = maxf(0.0, _melee_cooldown_timer - delta)
	if _ranged_cooldown_timer > 0.0:
		_ranged_cooldown_timer = maxf(0.0, _ranged_cooldown_timer - delta)

	if _melee_active_timer > 0.0:
		_melee_active_timer = maxf(0.0, _melee_active_timer - delta)
		var progress: float = 1.0 - (_melee_active_timer / maxf(0.001, melee_active_time))
		weapon_pivot.rotation.y = lerpf(-1.15 * _swing_sign, 1.15 * _swing_sign, progress)
		if _melee_active_timer <= 0.0:
			melee_hitbox.deactivate()
			slash_arc.visible = false
			weapon_pivot.rotation.y = 0.0

	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if _hit_flash_timer <= 0.0 and _base_body_material:
			_base_body_material.emission_enabled = false


func _handle_movement(delta: float) -> void:
	var input_vec: Vector2 = player_input.move_vector
	var move_dir: Vector3 = Vector3(input_vec.x, 0.0, input_vec.y)
	if move_dir.length_squared() > 0.001:
		move_dir = move_dir.normalized()
		velocity.x = move_toward(velocity.x, move_dir.x * move_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, move_dir.z * move_speed, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)


func _handle_combat() -> void:
	if player_input.melee_pressed and _melee_cooldown_timer <= 0.0:
		_perform_melee()
	elif player_input.ranged_pressed and _ranged_cooldown_timer <= 0.0:
		_perform_ranged()


func _start_dash() -> void:
	var input_vec: Vector2 = player_input.move_vector
	if input_vec.length_squared() > 0.01:
		_dash_dir = Vector3(input_vec.x, 0.0, input_vec.y).normalized()
	else:
		_dash_dir = _facing_dir

	_dash_timer = dash_duration
	_dash_cooldown_timer = dash_cooldown
	health.external_invulnerable = true
	_facing_dir = _dash_dir


func _perform_melee() -> void:
	_snap_facing_to_aim()
	_melee_cooldown_timer = melee_cooldown
	_melee_active_timer = melee_active_time
	_swing_sign *= -1.0
	slash_arc.visible = true
	melee_hitbox.activate()


func _perform_ranged() -> void:
	if projectile_scene == null:
		return
	_snap_facing_to_aim()
	_ranged_cooldown_timer = ranged_cooldown

	var bolt: Projectile = projectile_scene.instantiate() as Projectile
	get_tree().current_scene.add_child(bolt)
	bolt.global_position = ranged_muzzle.global_position
	bolt.setup(_facing_dir, "player", peer_id, ranged_damage)


func _snap_facing_to_aim() -> void:
	if player_input.aim_direction.length_squared() > 0.001:
		_facing_dir = player_input.aim_direction
		visual.rotation.y = atan2(-_facing_dir.x, -_facing_dir.z)


func _update_facing(delta: float) -> void:
	if player_input.aim_direction.length_squared() > 0.001:
		_facing_dir = player_input.aim_direction
	var target_yaw: float = atan2(-_facing_dir.x, -_facing_dir.z)
	visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, 18.0 * delta)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0


func _on_health_changed(current: int, max_hp: int) -> void:
	GameState.report_player_health(peer_id, current, max_hp)


func _on_damaged(amount: int, knockback: Vector3, _source_id: int) -> void:
	_knockback_velocity = knockback
	_hit_flash_timer = 0.14
	if _base_body_material:
		_base_body_material.emission_enabled = true
		_base_body_material.emission = Color(1.0, 0.25, 0.25)
		_base_body_material.emission_energy_multiplier = 1.6
	GameState.log_event("Player took %d damage (%d/%d HP)" % [amount, health.current_health, health.max_health])


func _on_died(_source_id: int) -> void:
	melee_hitbox.deactivate()
	slash_arc.visible = false
	visual.rotation.x = deg_to_rad(85.0)
	GameState.report_player_died(peer_id)
	GameState.log_event("Player defeated! Press R to reset arena.")
