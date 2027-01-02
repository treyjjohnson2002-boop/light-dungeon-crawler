class_name BossWarden
extends EnemyBase
## Multi-phase dungeon boss ("The Pillar Warden").
## Phase 1: Cleave, 3-orb Volley, and Seismic Slam.
## Phase 2 (<55% HP): Emits phase_changed(2) to trigger a mid-fight terrain shift
## and adds 5-orb Volley + 8-way Radial Nova bursts.

signal phase_changed(new_phase: int)

enum State {
	CHASE,
	CLEAVE_WINDUP,
	CLEAVE_STRIKE,
	VOLLEY_CHARGE,
	SLAM_WINDUP,
	SLAM_STRIKE,
	NOVA_CHARGE,
	PHASE_SHIFT,
	RECOVER,
}

@export var cleave_damage: int = 22
@export var slam_damage: int = 28
@export var orb_damage: int = 15
@export var phase2_hp_ratio: float = 0.55
@export var projectile_scene: PackedScene = preload("res://scenes/combat/projectile.tscn")

@onready var weapon_pivot: Node3D = $Visual/WeaponPivot
@onready var cleave_mesh: MeshInstance3D = $Visual/CleaveMesh
@onready var cleave_hitbox: HitboxComponent = $Visual/CleaveHitbox
@onready var slam_hitbox: HitboxComponent = $Visual/SlamHitbox
@onready var telegraph_ring: MeshInstance3D = $Visual/TelegraphRing
@onready var shockwave_mesh: MeshInstance3D = $Visual/ShockwaveMesh
@onready var core_mesh: MeshInstance3D = $Visual/CoreMesh
@onready var aura_light: OmniLight3D = $Visual/AuraLight
@onready var volley_muzzle: Marker3D = $Visual/VolleyMuzzle

var phase: int = 1
var _state: State = State.CHASE
var _state_timer: float = 0.0
var _decision_cooldown: float = 1.0
var _attack_counter: int = 0
var _lunge_dir: Vector3 = Vector3.FORWARD
var _telegraph_mat: StandardMaterial3D
var _core_mat: StandardMaterial3D


func _upgrade_visual_model() -> void:
	LowPolyStylizer.upgrade_boss_warden(self)
	BossRevampWarden.apply(self)


func _on_enemy_ready() -> void:
	is_boss = true
	trophy_category = "boss_warden"
	cleave_hitbox.damage = cleave_damage
	cleave_hitbox.knockback_force = 9.0
	cleave_hitbox.team = "enemy"
	cleave_hitbox.owner_id = 0

	slam_hitbox.damage = slam_damage
	slam_hitbox.knockback_force = 11.0
	slam_hitbox.team = "enemy"
	slam_hitbox.owner_id = 0

	cleave_mesh.visible = false
	telegraph_ring.visible = false
	shockwave_mesh.visible = false
	_telegraph_mat = _duplicate_mesh_material(telegraph_ring)
	_core_mat = _duplicate_mesh_material(core_mesh)

	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)


func _on_difficulty_scaled(damage_mult: float) -> void:
	cleave_damage = maxi(1, int(round(cleave_damage * damage_mult)))
	slam_damage = maxi(1, int(round(slam_damage * damage_mult)))
	orb_damage = maxi(1, int(round(orb_damage * damage_mult)))
	if cleave_hitbox:
		cleave_hitbox.damage = cleave_damage
	if slam_hitbox:
		slam_hitbox.damage = slam_damage
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)


func _apply_idle_emission() -> void:
	if _body_material == null:
		return
	if phase >= 2:
		_body_material.emission_enabled = true
		_body_material.emission = Color(0.85, 0.2, 0.08)
		_body_material.emission_energy_multiplier = 0.75
	else:
		_body_material.emission_enabled = false


func _on_health_changed(current: int, max_hp: int) -> void:
	super._on_health_changed(current, max_hp)
	GameState.report_boss_health(enemy_name, current, max_hp, phase, not health.is_dead)
	if phase == 1 and not health.is_dead and float(current) <= float(max_hp) * phase2_hp_ratio:
		_enter_phase_two()


func _on_died(source_id: int) -> void:
	GameState.report_boss_health(enemy_name, 0, health.max_health, phase, false)
	GameState.request_camera_shake(0.65, 0.5)
	super._on_died(source_id)


func _enter_phase_two() -> void:
	phase = 2
	_deactivate_attack_nodes()
	_state = State.PHASE_SHIFT
	_state_timer = 1.05
	health.external_invulnerable = true
	move_speed *= 1.18
	if aura_light:
		aura_light.light_color = Color(1.0, 0.25, 0.1)
		aura_light.light_energy = 4.2
	if _core_mat:
		_core_mat.albedo_color = Color(1.0, 0.35, 0.1)
		_core_mat.emission = Color(1.0, 0.25, 0.05)
		_core_mat.emission_energy_multiplier = 4.0
	_refresh_status_visual()
	GameState.request_camera_shake(0.6, 0.75)
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)
	GameState.log_event("%s ENRAGES! The sanctum pillars are shifting!" % enemy_name)
	phase_changed.emit(2)


func _tick_ai(delta: float, target: Node3D) -> void:
	var spd_mult: float = get_speed_multiplier()
	var tempo: float = 1.2 if phase >= 2 else 1.0

	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		return

	var to_target: Vector3 = target.global_position - global_position
	to_target.y = 0.0
	var dist: float = to_target.length()
	var dir: Vector3 = to_target.normalized() if dist > 0.001 else _facing_dir

	match _state:
		State.PHASE_SHIFT:
			velocity.x = 0.0
			velocity.z = 0.0
			_state_timer -= delta
			weapon_pivot.rotation = weapon_pivot.rotation.lerp(Vector3(1.4, 0.0, 0.0), 8.0 * delta)
			core_mesh.scale = Vector3.ONE * (1.2 + sin(_state_timer * 24.0) * 0.25)
			if _state_timer <= 0.0:
				health.external_invulnerable = false
				core_mesh.scale = Vector3.ONE
				_start_nova_charge()

		State.CHASE:
			var steer: Vector3 = compute_avoidance_direction(dir, delta, 3.2, 0.85)
			_face_direction(steer, delta)
			weapon_pivot.rotation = weapon_pivot.rotation.lerp(Vector3.ZERO, 8.0 * delta)
			core_mesh.scale = core_mesh.scale.lerp(Vector3.ONE, 8.0 * delta)
			velocity.x = steer.x * move_speed * spd_mult
			velocity.z = steer.z * move_speed * spd_mult

			_decision_cooldown -= delta * spd_mult * tempo
			if _decision_cooldown <= 0.0:
				_pick_next_attack(dist, dir)

		State.CLEAVE_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
			_face_direction(dir, delta * 0.8)
			_lunge_dir = _facing_dir
			_state_timer -= delta * spd_mult * tempo
			var t: float = 1.0 - clampf(_state_timer / 0.55, 0.0, 1.0)
			weapon_pivot.rotation = Vector3(lerpf(0.0, 1.15, t), lerpf(0.0, -1.35, t), lerpf(0.0, 0.49, t))
			if _state_timer <= 0.0:
				_state = State.CLEAVE_STRIKE
				_state_timer = 0.24
				cleave_mesh.visible = false
				cleave_hitbox.activate()
				SoundManager.play_sfx_at("swing_heavy", global_position, 1.0, 0.78, 0.05)

		State.CLEAVE_STRIKE:
			_state_timer -= delta
			velocity.x = _lunge_dir.x * 10.5 * spd_mult
			velocity.z = _lunge_dir.z * 10.5 * spd_mult
			var t: float = 1.0 - clampf(_state_timer / 0.24, 0.0, 1.0)
			weapon_pivot.rotation = Vector3(lerpf(1.15, -0.35, t), lerpf(-1.35, 1.45, t), 0.49)
			if _state_timer <= 0.0:
				cleave_mesh.visible = false
				cleave_hitbox.deactivate()
				_start_recover(0.55)

		State.VOLLEY_CHARGE:
			velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
			_face_direction(dir, delta)
			_state_timer -= delta * spd_mult * tempo
			var t: float = 1.0 - clampf(_state_timer / 0.62, 0.0, 1.0)
			core_mesh.scale = Vector3.ONE * (1.0 + t * 0.9)
			weapon_pivot.rotation = Vector3(0.45 * t, 0.0, 0.0)
			if _state_timer <= 0.0:
				_fire_volley(dir)
				core_mesh.scale = Vector3.ONE
				_start_recover(0.7)

		State.SLAM_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
			_state_timer -= delta * spd_mult * tempo
			var t: float = 1.0 - clampf(_state_timer / 0.92, 0.0, 1.0)
			weapon_pivot.rotation = Vector3(lerpf(0.0, 1.7, t), 0.0, lerpf(0.0, PI * 0.5, t))
			telegraph_ring.scale = Vector3(lerpf(0.3, 1.0, t), 1.0, lerpf(0.3, 1.0, t))
			if _telegraph_mat:
				_telegraph_mat.albedo_color = Color(1.0, lerpf(0.5, 0.12, t), 0.08, 0.35 + t * 0.4)
				_telegraph_mat.emission_energy_multiplier = 1.5 + t * 2.6
			if _state_timer <= 0.0:
				_state = State.SLAM_STRIKE
				_state_timer = 0.2
				telegraph_ring.visible = false
				shockwave_mesh.visible = false
				shockwave_mesh.scale = Vector3(0.45, 1.0, 0.45)
				slam_hitbox.activate()
				GameState.request_camera_shake(0.5, 0.32)
				SoundManager.play_sfx_at("boss_slam", global_position, 1.0, 0.92, 0.05)

		State.SLAM_STRIKE:
			velocity.x = 0.0
			velocity.z = 0.0
			_state_timer -= delta
			var t: float = 1.0 - clampf(_state_timer / 0.2, 0.0, 1.0)
			weapon_pivot.rotation = Vector3(lerpf(1.7, -0.5, t), 0.0, PI * 0.5)
			shockwave_mesh.scale = Vector3(lerpf(0.45, 1.12, t), 1.0, lerpf(0.45, 1.12, t))
			if _state_timer <= 0.0:
				shockwave_mesh.visible = false
				slam_hitbox.deactivate()
				_start_recover(0.75)

		State.NOVA_CHARGE:
			velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
			_state_timer -= delta * spd_mult
			var t: float = 1.0 - clampf(_state_timer / 0.72, 0.0, 1.0)
			core_mesh.scale = Vector3.ONE * (1.0 + t * 1.25)
			telegraph_ring.scale = Vector3(lerpf(0.25, 0.7, t), 1.0, lerpf(0.25, 0.7, t))
			if _state_timer <= 0.0:
				telegraph_ring.visible = false
				core_mesh.scale = Vector3.ONE
				_fire_radial_nova()
				GameState.request_camera_shake(0.35, 0.22)
				_start_recover(0.85)

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
			weapon_pivot.rotation = weapon_pivot.rotation.lerp(Vector3.ZERO, 7.0 * delta)
			_state_timer -= delta * spd_mult * tempo
			if _state_timer <= 0.0:
				_state = State.CHASE
				_decision_cooldown = 0.65 if phase >= 2 else 0.9


func _pick_next_attack(dist: float, dir: Vector3) -> void:
	_attack_counter += 1
	if phase >= 2 and _attack_counter % 3 == 0:
		_start_nova_charge()
		return
	if dist <= 4.3:
		if _attack_counter % 2 == 0:
			_start_slam_windup()
		else:
			_state = State.CLEAVE_WINDUP
			_state_timer = 0.55
			_lunge_dir = dir
	else:
		_state = State.VOLLEY_CHARGE
		_state_timer = 0.62


func _start_slam_windup() -> void:
	_state = State.SLAM_WINDUP
	_state_timer = 0.92
	telegraph_ring.visible = false
	telegraph_ring.scale = Vector3(0.3, 1.0, 0.3)


func _start_nova_charge() -> void:
	_state = State.NOVA_CHARGE
	_state_timer = 0.72
	telegraph_ring.visible = false
	telegraph_ring.scale = Vector3(0.25, 1.0, 0.25)


func _start_recover(duration: float) -> void:
	_state = State.RECOVER
	_state_timer = duration


func _fire_volley(aim_dir: Vector3) -> void:
	SoundManager.play_enemy_cast("fire", global_position, true)
	var count: int = 5 if phase >= 2 else 3
	var spread_step: float = deg_to_rad(15.0)
	var half: float = float(count - 1) * 0.5
	for i in range(count):
		var angle: float = (float(i) - half) * spread_step
		var shot_dir: Vector3 = aim_dir.rotated(Vector3.UP, angle)
		_spawn_orb(shot_dir, 13.5 if phase == 1 else 15.0, Color(1.0, 0.32, 0.16, 1.0))


func _fire_radial_nova() -> void:
	SoundManager.play_enemy_cast("fire", global_position, true)
	var count: int = 10
	for i in range(count):
		var angle: float = (TAU / float(count)) * float(i)
		var shot_dir: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
		_spawn_orb(shot_dir, 12.0, Color(1.0, 0.62, 0.12, 1.0))


func _spawn_orb(shot_dir: Vector3, spd: float, col: Color) -> void:
	if projectile_scene == null:
		return
	var bolt: Projectile = projectile_scene.instantiate() as Projectile
	get_tree().current_scene.add_child(bolt)
	bolt.global_position = volley_muzzle.global_position
	var cfg: Dictionary = {
		"id": "warden_orb",
		"color": col,
		"speed": spd,
		"lifetime": 2.8,
		"knockback": 5.2,
		"scale_mult": 1.45,
	}
	bolt.setup(shot_dir, "enemy", 0, orb_damage, cfg)


func _deactivate_attack_nodes() -> void:
	if cleave_hitbox:
		cleave_hitbox.deactivate()
	if slam_hitbox:
		slam_hitbox.deactivate()
	if cleave_mesh:
		cleave_mesh.visible = false
	if telegraph_ring:
		telegraph_ring.visible = false
	if shockwave_mesh:
		shockwave_mesh.visible = false
