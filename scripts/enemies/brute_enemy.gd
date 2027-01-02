class_name BruteEnemy
extends EnemyBase
## Heavy armored golem that marches slowly and unleashes a telegraphed AoE ground slam.
## Variants:
## - "base": Stone Brute (Physical)
## - "glacier": Glacier Golem (Frost — icy crystal spires + chilling snow slam)
## - "stormforged": Stormforged Colossus (Lightning — Tesla pylons + crackling 3D arc slam)

enum State { CHASE, WINDUP, SLAM, RECOVER }

@export var slam_trigger_range: float = 3.2
@export var slam_radius: float = 3.2
@export var slam_damage: int = 24
@export var slam_knockback: float = 9.5
@export var windup_duration: float = 0.85
@export var slam_active_duration: float = 0.16
@export var recover_duration: float = 0.95

@onready var slam_hitbox: HitboxComponent = $Visual/SlamHitbox
@onready var telegraph_ring: MeshInstance3D = $Visual/TelegraphRing
@onready var shockwave_mesh: MeshInstance3D = $Visual/ShockwaveMesh
@onready var arms_pivot: Node3D = $Visual/ArmsPivot

var _state: State = State.CHASE
var _state_timer: float = 0.0
var _telegraph_mat: StandardMaterial3D
var _shockwave_mat: StandardMaterial3D


func _apply_variant_config() -> void:
	trophy_category = "brute"
	if variant_id == "glacier":
		enemy_name = "Glacier Golem"
		element_type = "frost"
		xp_reward = 90
		if health:
			health.max_health = int(round(health.max_health * 1.18))
			health.reset_health()
	elif variant_id == "stormforged":
		enemy_name = "Stormforged Colossus"
		element_type = "lightning"
		windup_duration = 0.76
		xp_reward = 95


func _upgrade_visual_model() -> void:
	LowPolyStylizer.upgrade_brute(self, variant_id)
	HumanoidEnemies.humanize_brute(self, variant_id)


func _on_enemy_ready() -> void:
	slam_hitbox.damage = slam_damage
	slam_hitbox.knockback_force = slam_knockback
	slam_hitbox.team = "enemy"
	slam_hitbox.owner_id = 0
	slam_hitbox.damage_type = element_type
	if variant_id == "glacier":
		slam_hitbox.status_duration = 3.0
	elif variant_id == "stormforged":
		slam_hitbox.status_duration = 1.8

	telegraph_ring.visible = false
	shockwave_mesh.visible = false
	_telegraph_mat = _duplicate_mesh_material(telegraph_ring)
	_shockwave_mat = _duplicate_mesh_material(shockwave_mesh)
	if _shockwave_mat and variant_id != "base":
		var col: Color = ElementalVFX.get_element_color(element_type)
		_shockwave_mat.albedo_color = Color(col.r, col.g, col.b, 0.72)
		_shockwave_mat.emission_enabled = true
		_shockwave_mat.emission = col
		_shockwave_mat.emission_energy_multiplier = 3.2


func _on_difficulty_scaled(damage_mult: float) -> void:
	slam_damage = maxi(1, int(round(slam_damage * damage_mult)))
	if slam_hitbox:
		slam_hitbox.damage = slam_damage


func _tick_ai(delta: float, target: Node3D) -> void:
	var spd_mult: float = get_speed_multiplier()

	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		return

	var to_target: Vector3 = target.global_position - global_position
	to_target.y = 0.0
	var dist: float = to_target.length()
	var dir: Vector3 = to_target.normalized() if dist > 0.001 else _facing_dir

	match _state:
		State.CHASE:
			arms_pivot.rotation = arms_pivot.rotation.lerp(Vector3.ZERO, 6.0 * delta)
			if dist <= slam_trigger_range:
				_face_direction(dir, delta)
				_start_windup()
			else:
				var steer: Vector3 = compute_avoidance_direction(dir, delta, 2.8, 0.65)
				_face_direction(steer, delta)
				velocity.x = steer.x * move_speed * spd_mult
				velocity.z = steer.z * move_speed * spd_mult

		State.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 28.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 28.0 * delta)
			_state_timer -= delta * spd_mult
			var t: float = 1.0 - clampf(_state_timer / maxf(0.01, windup_duration), 0.0, 1.0)
			arms_pivot.rotation = Vector3(lerpf(0.0, 1.65, t), 0.0, 0.0)
			telegraph_ring.scale = Vector3(lerpf(0.35, 1.0, t), 1.0, lerpf(0.35, 1.0, t))
			if _telegraph_mat:
				if variant_id == "glacier":
					_telegraph_mat.albedo_color = Color(0.45, lerpf(0.86, 0.96, t), 1.0, 0.36 + t * 0.36)
					_telegraph_mat.emission = Color(0.42, 0.90, 1.0)
				elif variant_id == "stormforged":
					_telegraph_mat.albedo_color = Color(lerpf(0.46, 0.68, t), 0.16, 1.0, 0.38 + t * 0.36)
					_telegraph_mat.emission = Color(0.64, 0.22, 1.0)
				else:
					_telegraph_mat.albedo_color = Color(1.0, lerpf(0.55, 0.15, t), 0.1, 0.35 + t * 0.35)
				_telegraph_mat.emission_energy_multiplier = 1.2 + t * 2.5
			if _state_timer <= 0.0:
				_trigger_slam()

		State.SLAM:
			velocity.x = 0.0
			velocity.z = 0.0
			_state_timer -= delta
			var t: float = 1.0 - clampf(_state_timer / maxf(0.01, slam_active_duration), 0.0, 1.0)
			arms_pivot.rotation = Vector3(lerpf(1.65, -0.55, t), 0.0, 0.0)
			shockwave_mesh.scale = Vector3(lerpf(0.5, 1.15, t), 1.0, lerpf(0.5, 1.15, t))
			if _state_timer <= 0.0:
				_start_recover()

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
			arms_pivot.rotation = arms_pivot.rotation.lerp(Vector3.ZERO, 6.0 * delta)
			_state_timer -= delta * spd_mult
			if _state_timer <= 0.0:
				_state = State.CHASE


func _start_windup() -> void:
	_state = State.WINDUP
	_state_timer = windup_duration
	telegraph_ring.visible = false
	telegraph_ring.scale = Vector3(0.35, 1.0, 0.35)
	SoundManager.play_enemy_windup("heavy", global_position, false)


func _trigger_slam() -> void:
	_state = State.SLAM
	_state_timer = slam_active_duration
	telegraph_ring.visible = false
	shockwave_mesh.visible = false
	shockwave_mesh.scale = Vector3(0.5, 1.0, 0.5)
	slam_hitbox.activate()
	GameState.request_camera_shake(0.32, 0.22)
	SoundManager.play_sfx_at("boss_slam", global_position, 0.78, 1.15, 0.07, 0.08)

	var scene_root: Node = get_tree().current_scene
	if scene_root:
		var origin: Vector3 = global_position + Vector3(0.0, 0.45, 0.0)
		if variant_id == "glacier":
			ElementalVFX.spawn_impact_burst(scene_root, origin, "frost", 1.75)
			SoundManager.play_sfx_at("hit_frost", origin, 0.80, 0.92, 0.06, 0.08)
		elif variant_id == "stormforged":
			ElementalVFX.spawn_impact_burst(scene_root, origin, "lightning", 1.65)
			SoundManager.play_sfx_at("hit_lightning", origin, 0.85, 0.95, 0.06, 0.08)
			# Unleash 5 radial crackling 3D lightning tendrils shooting across the slam zone!
			for i in range(5):
				var ang: float = (TAU / 5.0) * float(i) + randf_range(-0.25, 0.25)
				var end_p: Vector3 = origin + Vector3(cos(ang) * slam_radius, randf_range(-0.1, 0.65), sin(ang) * slam_radius)
				ElementalVFX.spawn_lightning_arc(scene_root, origin + Vector3(0.0, 0.45, 0.0), end_p, Color(0.66, 0.24, 1.0, 1.0), 0.30, 0.055, 1)


func _start_recover() -> void:
	_state = State.RECOVER
	_state_timer = recover_duration
	shockwave_mesh.visible = false
	slam_hitbox.deactivate()


func _deactivate_attack_nodes() -> void:
	if slam_hitbox:
		slam_hitbox.deactivate()
	if telegraph_ring:
		telegraph_ring.visible = false
	if shockwave_mesh:
		shockwave_mesh.visible = false
