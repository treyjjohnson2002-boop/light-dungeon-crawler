class_name RusherEnemy
extends EnemyBase
## Agile melee chaser that closes in and performs a telegraphed lunge slash.
## Variants:
## - "base": Skeleton Rusher (Physical)
## - "ashen": Ashen Skeleton (Fire — flaming falchion + smoke, ignites on hit)
## - "frostbone": Frostbone Stalker (Frost — ice falchion + snow trail, chills on hit)

enum State { CHASE, WINDUP, LUNGE, RECOVER }

@export var attack_range: float = 2.6
@export var attack_damage: int = 14
@export var attack_knockback: float = 6.2
@export var windup_duration: float = 0.42
@export var lunge_duration: float = 0.22
@export var lunge_speed: float = 11.5
@export var recover_duration: float = 0.58

@onready var attack_hitbox: HitboxComponent = $Visual/AttackHitbox
@onready var weapon_pivot: Node3D = $Visual/WeaponPivot
@onready var slash_mesh: MeshInstance3D = $Visual/SlashMesh

var _state: State = State.CHASE
var _state_timer: float = 0.0
var _lunge_dir: Vector3 = Vector3.FORWARD
var _slash_mat: StandardMaterial3D
var _windup_glow: Color = Color(1.0, 0.22, 0.16)


func _apply_variant_config() -> void:
	trophy_category = "rusher"
	if variant_id == "ashen":
		enemy_name = "Ashen Skeleton"
		element_type = "fire"
		lunge_speed = 12.4
		xp_reward = 42
		_windup_glow = Color(1.0, 0.48, 0.10)
	elif variant_id == "frostbone":
		enemy_name = "Frostbone Stalker"
		element_type = "frost"
		xp_reward = 42
		_windup_glow = Color(0.45, 0.92, 1.0)
		if health:
			health.max_health = int(round(health.max_health * 1.15))
			health.reset_health()


func _upgrade_visual_model() -> void:
	LowPolyStylizer.upgrade_rusher(self, variant_id)


func _on_enemy_ready() -> void:
	attack_hitbox.damage = attack_damage
	attack_hitbox.knockback_force = attack_knockback
	attack_hitbox.team = "enemy"
	attack_hitbox.owner_id = 0
	attack_hitbox.damage_type = element_type
	if variant_id == "ashen":
		attack_hitbox.status_duration = 3.0
		attack_hitbox.status_tick_damage = 4
	elif variant_id == "frostbone":
		attack_hitbox.status_duration = 2.6
		attack_hitbox.status_tick_damage = 0

	slash_mesh.visible = false
	_slash_mat = _duplicate_mesh_material(slash_mesh)
	if _slash_mat and variant_id != "base":
		var col: Color = ElementalVFX.get_element_color(element_type)
		_slash_mat.albedo_color = Color(col.r, col.g, col.b, 0.68)
		_slash_mat.emission_enabled = true
		_slash_mat.emission = col
		_slash_mat.emission_energy_multiplier = 2.4


func _on_difficulty_scaled(damage_mult: float) -> void:
	attack_damage = maxi(1, int(round(attack_damage * damage_mult)))
	if attack_hitbox:
		attack_hitbox.damage = attack_damage


func _tick_ai(delta: float, target: Node3D) -> void:
	var spd_mult: float = get_speed_multiplier()

	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		weapon_pivot.rotation = weapon_pivot.rotation.lerp(Vector3.ZERO, 8.0 * delta)
		return

	var to_target: Vector3 = target.global_position - global_position
	to_target.y = 0.0
	var dist: float = to_target.length()
	var dir: Vector3 = to_target.normalized() if dist > 0.001 else _facing_dir

	match _state:
		State.CHASE:
			weapon_pivot.rotation = weapon_pivot.rotation.lerp(Vector3.ZERO, 10.0 * delta)
			if dist <= attack_range:
				_face_direction(dir, delta)
				_start_windup(dir)
			else:
				var steer: Vector3 = compute_avoidance_direction(dir, delta, 2.5, 0.44)
				_face_direction(steer, delta)
				velocity.x = steer.x * move_speed * spd_mult
				velocity.z = steer.z * move_speed * spd_mult

		State.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 28.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 28.0 * delta)
			_face_direction(dir, delta * 0.7)
			_lunge_dir = _facing_dir
			_state_timer -= delta * spd_mult
			var t: float = 1.0 - clampf(_state_timer / maxf(0.01, windup_duration), 0.0, 1.0)
			weapon_pivot.rotation = Vector3(lerpf(0.0, 1.05, t), lerpf(0.0, -0.95, t), lerpf(0.0, 0.59, t))
			if _body_material and _hit_flash_timer <= 0.0:
				_body_material.emission_enabled = true
				_body_material.emission = _windup_glow
				_body_material.emission_energy_multiplier = 0.6 + t * 1.6
			if _state_timer <= 0.0:
				_start_lunge()

		State.LUNGE:
			_state_timer -= delta
			velocity.x = _lunge_dir.x * lunge_speed * spd_mult
			velocity.z = _lunge_dir.z * lunge_speed * spd_mult
			var t: float = 1.0 - clampf(_state_timer / maxf(0.01, lunge_duration), 0.0, 1.0)
			weapon_pivot.rotation = Vector3(lerpf(1.05, -0.45, t), lerpf(-0.95, 1.3, t), 0.59)
			if _state_timer <= 0.0:
				_start_recover()

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
			weapon_pivot.rotation = weapon_pivot.rotation.lerp(Vector3.ZERO, 8.0 * delta)
			_state_timer -= delta * spd_mult
			if _state_timer <= 0.0:
				_state = State.CHASE


func _start_windup(dir: Vector3) -> void:
	_state = State.WINDUP
	_state_timer = windup_duration
	_lunge_dir = dir
	SoundManager.play_enemy_windup("melee", global_position, false)


func _start_lunge() -> void:
	_state = State.LUNGE
	_state_timer = lunge_duration
	slash_mesh.visible = false
	attack_hitbox.activate()
	SoundManager.play_sfx_at("swing_sword", global_position, 0.74, 1.04, 0.08)
	_refresh_status_visual()


func _start_recover() -> void:
	_state = State.RECOVER
	_state_timer = recover_duration
	slash_mesh.visible = false
	attack_hitbox.deactivate()


func _deactivate_attack_nodes() -> void:
	if attack_hitbox:
		attack_hitbox.deactivate()
	if slash_mesh:
		slash_mesh.visible = false
