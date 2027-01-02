class_name BossSpider
extends EnemyBase
## Act I Boss ("Broodmother Arachna"): Giant venomous cave spider queen.
## Phase 1: Skittering pursuit, Venomous Fang Pounce, 3-way Venom Spit Fan, and Brood Hatching.
## Phase 2 (<55% HP): Enrages, raises webbed stalagmites, hatches a Venomfang Spider Nest,
## and adds Venomous Leap Slam (AoE poison shockwave + 8-way acid spray).

signal phase_changed(new_phase: int)
signal minion_spawned(enemy: EnemyBase)
signal spawner_spawned(spawner: Node)

const SPIDER_SCENE: PackedScene = preload("res://scenes/enemies/spider_enemy.tscn")
const SPIDER_NEST_SCENE: PackedScene = preload("res://scenes/enemies/spider_nest.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/combat/projectile.tscn")

enum State {
	CHASE,
	POUNCE_WINDUP,
	POUNCE_LUNGE,
	SPIT_CHARGE,
	SLAM_WINDUP,
	SLAM_STRIKE,
	BROOD_CALL,
	PHASE_SHIFT,
	RECOVER,
}

@export var bite_damage: int = 18
@export var slam_damage: int = 24
@export var spit_damage: int = 13
@export var phase2_hp_ratio: float = 0.55

@onready var bite_hitbox: HitboxComponent = $Visual/BiteHitbox
@onready var slam_hitbox: HitboxComponent = $Visual/SlamHitbox
@onready var bite_mesh: MeshInstance3D = $Visual/BiteMesh
@onready var telegraph_ring: MeshInstance3D = $Visual/TelegraphRing
@onready var shockwave_mesh: MeshInstance3D = $Visual/ShockwaveMesh
@onready var aura_light: OmniLight3D = $Visual/AuraLight
@onready var spit_muzzle: Marker3D = $Visual/SpitMuzzle

var phase: int = 1
var _state: State = State.CHASE
var _state_timer: float = 0.0
var _decision_cooldown: float = 0.9
var _attack_counter: int = 0
var _lunge_dir: Vector3 = Vector3.FORWARD
var _weave_phase: float = 0.0
var _telegraph_mat: StandardMaterial3D
var _mandible_l: Node3D
var _mandible_r: Node3D
var _leg_pivots_l: Array = []
var _leg_pivots_r: Array = []
var _spawned_minions: Array = []
var _spawned_nests: Array = []
var _diff_hp_mult: float = 1.0
var _diff_dmg_mult: float = 1.0
var _diff_spd_mult: float = 1.0


func _apply_variant_config() -> void:
	is_boss = true
	trophy_category = "boss_spider"
	element_type = "poison"


func _upgrade_visual_model() -> void:
	if visual == null:
		return

	var chitin_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.11, 0.16, 0.14, 1.0), 0.28, 0.38)
	var leg_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.18, 0.24, 0.18, 1.0), 0.22, 0.44)
	var venom_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.38, 1.0, 0.26, 1.0), 0.10, 0.22,
		Color(0.28, 0.98, 0.18, 1.0), 3.1
	)
	var crown_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.46, 0.22, 0.56, 1.0), 0.35, 0.42)

	# 1. Massive bulbous brood abdomen (BodyMesh)
	if body_mesh:
		LowPolyMeshes.swap_mesh(
			body_mesh,
			LowPolyMeshes.lathe("boss_spider_abdomen", [
				Vector3(0.12, -0.82, 0.72),
				Vector3(0.64, -0.52, 0.86),
				Vector3(0.95, -0.04, 1.00),
				Vector3(0.84, 0.48, 1.08),
				Vector3(0.42, 0.78, 1.04),
				Vector3(0.0, 0.92, 1.00),
			], 8, 1.06, 1.22, false, true),
			chitin_mat.duplicate()
		)
		body_mesh.position = Vector3(0.0, 1.05, 0.78)
		body_mesh.rotation_degrees = Vector3(68.0, 0.0, 0.0)

		# Glowing brood egg sacs & dorsal venom spikes
		var sac_mesh: ArrayMesh = LowPolyMeshes.lathe("boss_spider_sac", [
			Vector3(0.0, -0.32, 0.82),
			Vector3(0.34, -0.05, 1.02),
			Vector3(0.28, 0.22, 1.08),
			Vector3(0.0, 0.36, 1.10),
		], 6, 1.0, 1.0, false, false)
		LowPolyMeshes.add_detail(body_mesh, "BroodSacL", sac_mesh, venom_mat, Vector3(-0.76, 0.10, -0.18))
		LowPolyMeshes.add_detail(body_mesh, "BroodSacR", sac_mesh, venom_mat, Vector3(0.76, 0.10, -0.18))
		LowPolyMeshes.add_detail(body_mesh, "BroodSacTop", sac_mesh, venom_mat, Vector3(0.0, 0.22, -0.78), Vector3.ZERO, Vector3(1.15, 0.9, 0.8))

		var spine_mesh: ArrayMesh = LowPolyMeshes.crystal("boss_spider_spine", 0.16, 0.65, 5)
		for i in range(4):
			var z_off: float = -0.35 + float(i) * 0.24
			LowPolyMeshes.add_detail(body_mesh, "Spine_%d" % i, spine_mesh, crown_mat, Vector3(0.0, z_off, -0.84), Vector3(-75.0, 0.0, 0.0))

	# 2. Heavy armored cephalothorax + venomous brow crown & 8 glowing eyes
	var thorax: MeshInstance3D = LowPolyMeshes.add_detail(
		visual, "ThoraxMesh",
		LowPolyMeshes.beveled_block("boss_spider_thorax", Vector3(1.18, 0.74, 1.24), 0.15, Vector2(0.84, 0.88), Vector2(1.08, 1.06)),
		chitin_mat, Vector3(0.0, 0.92, -0.45)
	)
	if thorax:
		var eye_offsets: Array = [
			Vector3(-0.18, 0.16, -0.60), Vector3(0.18, 0.16, -0.60),
			Vector3(-0.38, 0.10, -0.54), Vector3(0.38, 0.10, -0.54),
			Vector3(-0.10, -0.02, -0.62), Vector3(0.10, -0.02, -0.62),
			Vector3(-0.28, -0.05, -0.58), Vector3(0.28, -0.05, -0.58),
		]
		for i in range(eye_offsets.size()):
			var r: float = 0.095 if i < 2 else 0.062
			LowPolyMeshes.add_detail(
				thorax, "Eye_%d" % i,
				LowPolyMeshes.crystal("bspider_eye_%d" % (0 if i < 2 else 1), r, r * 1.9, 4),
				venom_mat, eye_offsets[i]
			)
		# Horned spider-queen crest
		LowPolyMeshes.add_detail(
			thorax, "CrownHornL",
			LowPolyMeshes.curved_horn("bspider_horn_l", 0.65, 0.11, 0.025, Vector3(-0.22, 0.18, 0.15), 4, 5),
			crown_mat, Vector3(-0.32, 0.34, -0.18), Vector3(-20.0, 0.0, 18.0)
		)
		LowPolyMeshes.add_detail(
			thorax, "CrownHornR",
			LowPolyMeshes.curved_horn("bspider_horn_r", 0.65, 0.11, 0.025, Vector3(0.22, 0.18, 0.15), 4, 5),
			crown_mat, Vector3(0.32, 0.34, -0.18), Vector3(-20.0, 0.0, -18.0)
		)

	# 3. Colossal articulated mandibles + dripping venom VFX
	_mandible_l = Node3D.new()
	_mandible_l.name = "MandibleL"
	_mandible_l.position = Vector3(-0.34, 0.72, -1.02)
	visual.add_child(_mandible_l)
	LowPolyMeshes.add_detail(
		_mandible_l, "FangL",
		LowPolyMeshes.curved_horn("bspider_fang_l", 0.78, 0.13, 0.025, Vector3(0.22, 0.0, -0.16), 4, 5),
		venom_mat, Vector3.ZERO, Vector3(-72.0, 14.0, 0.0)
	)

	_mandible_r = Node3D.new()
	_mandible_r.name = "MandibleR"
	_mandible_r.position = Vector3(0.34, 0.72, -1.02)
	visual.add_child(_mandible_r)
	LowPolyMeshes.add_detail(
		_mandible_r, "FangR",
		LowPolyMeshes.curved_horn("bspider_fang_r", 0.78, 0.13, 0.025, Vector3(-0.22, 0.0, -0.16), 4, 5),
		venom_mat, Vector3.ZERO, Vector3(-72.0, -14.0, 0.0)
	)

	var drip_vfx: Node3D = ElementalVFX.attach_element_vfx(visual, "poison", 0.45, false, "BossPoisonVFX")
	if drip_vfx:
		drip_vfx.position = Vector3(0.0, 0.85, -1.15)

	# 4. 8 towering two-segment articulated legs
	_leg_pivots_l.clear()
	_leg_pivots_r.clear()
	var z_slots: Array = [-0.68, -0.24, 0.22, 0.68]
	var yaw_angles: Array = [-38.0, -12.0, 15.0, 40.0]
	var femur_mesh: ArrayMesh = LowPolyMeshes.lathe("bspider_femur", [
		Vector3(0.13, 0.0, 0.86),
		Vector3(0.09, 1.12, 1.04),
	], 5)
	var tibia_mesh: ArrayMesh = LowPolyMeshes.lathe("bspider_tibia", [
		Vector3(0.095, 0.0, 1.02),
		Vector3(0.032, 1.48, 0.80),
	], 5)

	for i in range(4):
		for side_sign in [-1.0, 1.0]:
			var pivot: Node3D = Node3D.new()
			pivot.name = "BossSpiderLeg_%s_%d" % ["L" if side_sign < 0.0 else "R", i]
			pivot.position = Vector3(side_sign * 0.52, 0.88, z_slots[i])
			pivot.rotation_degrees = Vector3(0.0, side_sign * yaw_angles[i], 0.0)
			visual.add_child(pivot)

			var femur: MeshInstance3D = LowPolyMeshes.add_detail(
				pivot, "Femur", femur_mesh, leg_mat,
				Vector3.ZERO, Vector3(0.0, 0.0, -side_sign * 54.0)
			)
			if femur:
				LowPolyMeshes.add_detail(
					femur, "Tibia", tibia_mesh, chitin_mat,
					Vector3(0.0, 1.08, 0.0), Vector3(0.0, 0.0, -side_sign * 96.0)
				)
			if side_sign < 0.0:
				_leg_pivots_l.append(pivot)
			else:
				_leg_pivots_r.append(pivot)
	BossRevampSpider.apply(self)


func _on_enemy_ready() -> void:
	bite_hitbox.damage = bite_damage
	bite_hitbox.knockback_force = 8.0
	bite_hitbox.team = "enemy"
	bite_hitbox.owner_id = 0
	bite_hitbox.damage_type = "poison"
	bite_hitbox.status_duration = 4.2
	bite_hitbox.status_tick_damage = 5

	slam_hitbox.damage = slam_damage
	slam_hitbox.knockback_force = 11.0
	slam_hitbox.team = "enemy"
	slam_hitbox.owner_id = 0
	slam_hitbox.damage_type = "poison"
	slam_hitbox.status_duration = 4.8
	slam_hitbox.status_tick_damage = 6

	bite_mesh.visible = false
	telegraph_ring.visible = false
	shockwave_mesh.visible = false
	_telegraph_mat = _duplicate_mesh_material(telegraph_ring)

	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)


func apply_difficulty_scale(hp_mult: float, damage_mult: float, speed_mult: float = 1.0) -> void:
	_diff_hp_mult = hp_mult
	_diff_dmg_mult = damage_mult
	_diff_spd_mult = speed_mult
	super.apply_difficulty_scale(hp_mult, damage_mult, speed_mult)


func _on_difficulty_scaled(damage_mult: float) -> void:
	bite_damage = maxi(1, int(round(bite_damage * damage_mult)))
	slam_damage = maxi(1, int(round(slam_damage * damage_mult)))
	spit_damage = maxi(1, int(round(spit_damage * damage_mult)))
	if bite_hitbox:
		bite_hitbox.damage = bite_damage
	if slam_hitbox:
		slam_hitbox.damage = slam_damage
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)


func _apply_idle_emission() -> void:
	if _body_material == null:
		return
	if phase >= 2:
		_body_material.emission_enabled = true
		_body_material.emission = Color(0.28, 0.96, 0.22)
		_body_material.emission_energy_multiplier = 0.72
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
	_state_timer = 1.0
	health.external_invulnerable = true
	move_speed *= 1.18
	if aura_light:
		aura_light.light_color = Color(0.45, 1.0, 0.18)
		aura_light.light_energy = 4.4
	_refresh_status_visual()
	GameState.request_camera_shake(0.55, 0.65)
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)
	GameState.log_event("%s SHRIEKS! Venomous brood nests erupt across the hollow!" % enemy_name)
	phase_changed.emit(2)


func _update_walk_motion(delta: float) -> void:
	if visual == null:
		return
	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	if horiz_speed > 0.25:
		_walk_phase += delta * clampf(horiz_speed * 2.4, 7.0, 15.0)
		var step_idx: int = int(floor(_walk_phase / (PI * 1.35)))
		if step_idx != _prev_enemy_step_idx and is_on_floor():
			_prev_enemy_step_idx = step_idx
			SoundManager.play_enemy_step("chitin", global_position, true)
		visual.position.y = lerpf(visual.position.y, absf(sin(_walk_phase)) * 0.08, 12.0 * delta)
		for i in range(_leg_pivots_l.size()):
			var phase_l: float = _walk_phase + float(i) * 1.45
			var phase_r: float = phase_l + PI
			var lp: Node3D = _leg_pivots_l[i]
			var rp: Node3D = _leg_pivots_r[i]
			lp.rotation.z = sin(phase_l) * 0.24
			lp.rotation.x = cos(phase_l) * 0.16
			rp.rotation.z = -sin(phase_r) * 0.24
			rp.rotation.x = cos(phase_r) * 0.16
	else:
		visual.position.y = lerpf(visual.position.y, 0.0, 10.0 * delta)
		for i in range(_leg_pivots_l.size()):
			(_leg_pivots_l[i] as Node3D).rotation.z = lerpf((_leg_pivots_l[i] as Node3D).rotation.z, 0.0, 8.0 * delta)
			(_leg_pivots_r[i] as Node3D).rotation.z = lerpf((_leg_pivots_r[i] as Node3D).rotation.z, 0.0, 8.0 * delta)


func _tick_ai(delta: float, target: Node3D) -> void:
	var spd_mult: float = get_speed_multiplier()
	var tempo: float = 1.22 if phase >= 2 else 1.0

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
			visual.scale = Vector3.ONE * (1.0 + sin(_state_timer * 22.0) * 0.09)
			if _state_timer <= 0.0:
				visual.scale = Vector3.ONE
				health.external_invulnerable = false
				_spawn_brood_nest()
				_start_slam_windup()

		State.CHASE:
			_weave_phase += delta * 2.8
			var strafe: Vector3 = Vector3(-dir.z, 0.0, dir.x) * sin(_weave_phase) * 0.28
			var desired: Vector3 = (dir + strafe).normalized() if dist > 4.2 else dir
			var steer: Vector3 = compute_avoidance_direction(desired, delta, 3.0, 0.9)
			_face_direction(steer, delta)
			velocity.x = steer.x * move_speed * spd_mult
			velocity.z = steer.z * move_speed * spd_mult
			if _mandible_l and _mandible_r:
				_mandible_l.rotation.y = lerpf(_mandible_l.rotation.y, 0.0, 10.0 * delta)
				_mandible_r.rotation.y = lerpf(_mandible_r.rotation.y, 0.0, 10.0 * delta)

			_decision_cooldown -= delta * spd_mult * tempo
			if _decision_cooldown <= 0.0:
				_pick_next_attack(dist, dir)

		State.POUNCE_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 28.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 28.0 * delta)
			_face_direction(dir, delta * 0.9)
			_lunge_dir = _facing_dir
			_state_timer -= delta * spd_mult * tempo
			var t: float = 1.0 - clampf(_state_timer / 0.52, 0.0, 1.0)
			visual.scale = Vector3(1.0 + t * 0.14, 1.0 - t * 0.22, 1.0 + t * 0.12)
			if _mandible_l and _mandible_r:
				_mandible_l.rotation.y = lerpf(0.0, 0.65, t)
				_mandible_r.rotation.y = lerpf(0.0, -0.65, t)
			if _state_timer <= 0.0:
				visual.scale = Vector3.ONE
				_state = State.POUNCE_LUNGE
				_state_timer = 0.28
				bite_mesh.visible = false
				bite_hitbox.activate()
				SoundManager.play_sfx_at("enemy_bite_snap", global_position, 0.95, 0.78, 0.06)
				SoundManager.play_sfx_at("dash_whoosh", global_position, 0.78, 0.92, 0.06)

		State.POUNCE_LUNGE:
			_state_timer -= delta
			velocity.x = _lunge_dir.x * 16.5 * spd_mult
			velocity.z = _lunge_dir.z * 16.5 * spd_mult
			if _mandible_l and _mandible_r:
				_mandible_l.rotation.y = lerpf(_mandible_l.rotation.y, -0.28, 22.0 * delta)
				_mandible_r.rotation.y = lerpf(_mandible_r.rotation.y, 0.28, 22.0 * delta)
			if _state_timer <= 0.0:
				bite_mesh.visible = false
				bite_hitbox.deactivate()
				_start_recover(0.55)

		State.SPIT_CHARGE:
			velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
			_face_direction(dir, delta)
			_state_timer -= delta * spd_mult * tempo
			if _state_timer <= 0.0:
				_fire_venom_fan(dir)
				_start_recover(0.65)

		State.SLAM_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
			_state_timer -= delta * spd_mult * tempo
			var t: float = 1.0 - clampf(_state_timer / 0.85, 0.0, 1.0)
			visual.position.y = sin(t * PI) * 1.45
			telegraph_ring.scale = Vector3(lerpf(0.3, 1.0, t), 1.0, lerpf(0.3, 1.0, t))
			if _telegraph_mat:
				_telegraph_mat.albedo_color = Color(0.35, 1.0, 0.22, 0.35 + t * 0.42)
				_telegraph_mat.emission_energy_multiplier = 1.6 + t * 2.5
			if _state_timer <= 0.0:
				visual.position.y = 0.0
				_state = State.SLAM_STRIKE
				_state_timer = 0.22
				telegraph_ring.visible = false
				shockwave_mesh.visible = false
				shockwave_mesh.scale = Vector3(0.45, 1.0, 0.45)
				slam_hitbox.activate()
				GameState.request_camera_shake(0.52, 0.32)
				SoundManager.play_sfx_at("boss_slam", global_position, 0.96, 1.04, 0.05)
				if phase >= 2:
					_fire_venom_nova()

		State.SLAM_STRIKE:
			velocity.x = 0.0
			velocity.z = 0.0
			_state_timer -= delta
			var t: float = 1.0 - clampf(_state_timer / 0.22, 0.0, 1.0)
			shockwave_mesh.scale = Vector3(lerpf(0.45, 1.15, t), 1.0, lerpf(0.45, 1.15, t))
			if _state_timer <= 0.0:
				shockwave_mesh.visible = false
				slam_hitbox.deactivate()
				_start_recover(0.75)

		State.BROOD_CALL:
			velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
			_state_timer -= delta
			visual.scale = Vector3.ONE * (1.0 + sin(_state_timer * 18.0) * 0.07)
			if _state_timer <= 0.0:
				visual.scale = Vector3.ONE
				SoundManager.play_enemy_voice("chitin", global_position, true, 1.15)
				_spawn_brood_wave()
				_start_recover(0.75)

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
			_state_timer -= delta * spd_mult * tempo
			if _state_timer <= 0.0:
				_state = State.CHASE
				_decision_cooldown = 0.58 if phase >= 2 else 0.85


func _pick_next_attack(dist: float, dir: Vector3) -> void:
	_attack_counter += 1
	_prune_summons()

	if _attack_counter % 4 == 0 and (_spawned_minions.size() < 2 or _spawned_nests.size() < (2 if phase >= 2 else 1)):
		_state = State.BROOD_CALL
		_state_timer = 0.65
		return

	if dist <= 5.6:
		if _attack_counter % 2 == 0:
			_start_slam_windup()
		else:
			_state = State.POUNCE_WINDUP
			_state_timer = 0.52
			_lunge_dir = dir
	else:
		if _attack_counter % 3 == 0:
			_state = State.POUNCE_WINDUP
			_state_timer = 0.52
			_lunge_dir = dir
		else:
			_state = State.SPIT_CHARGE
			_state_timer = 0.55


func _start_slam_windup() -> void:
	_state = State.SLAM_WINDUP
	_state_timer = 0.85
	telegraph_ring.visible = false
	telegraph_ring.scale = Vector3(0.3, 1.0, 0.3)


func _start_recover(duration: float) -> void:
	_state = State.RECOVER
	_state_timer = duration


func _prune_summons() -> void:
	var alive_m: Array = []
	for m in _spawned_minions:
		if is_instance_valid(m) and m is EnemyBase and not m.health.is_dead:
			alive_m.append(m)
	_spawned_minions = alive_m

	var alive_n: Array = []
	for n in _spawned_nests:
		if is_instance_valid(n) and n is SpiderNest and not n.health.is_dead:
			alive_n.append(n)
	_spawned_nests = alive_n


func _spawn_brood_wave() -> void:
	_prune_summons()
	if _spawned_nests.size() < (2 if phase >= 2 else 1):
		_spawn_brood_nest()
		return
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var to_spawn: int = mini(2, 3 - _spawned_minions.size())
	for i in range(to_spawn):
		var sp: SpiderEnemy = SPIDER_SCENE.instantiate() as SpiderEnemy
		if sp == null:
			continue
		sp.variant_id = "venomfang"
		var ang: float = randf() * TAU
		var offset: Vector3 = Vector3(cos(ang) * 2.8, 0.0, sin(ang) * 2.8)
		var pos: Vector3 = _clamp_to_room(global_position + offset)
		parent_node.add_child(sp)
		sp.global_position = Vector3(pos.x, 0.2, pos.z)
		sp.apply_difficulty_scale(_diff_hp_mult * 0.72, _diff_dmg_mult, _diff_spd_mult)
		sp.configure_as_broodling()
		_spawned_minions.append(sp)
		minion_spawned.emit(sp)
	if to_spawn > 0:
		GameState.log_event("%s summons %d Venomfang broodlings!" % [enemy_name, to_spawn])


func _spawn_brood_nest() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var nest: SpiderNest = SPIDER_NEST_SCENE.instantiate() as SpiderNest
	if nest == null:
		return
	nest.nest_variant = "poison"
	nest.max_total_spawns = 3
	nest.max_rewarded_spawns = 0
	nest.max_concurrent_spiders = 1
	var ang: float = randf() * TAU
	var pos: Vector3 = _clamp_to_room(global_position + Vector3(cos(ang) * 5.2, 0.0, sin(ang) * 5.2))
	parent_node.add_child(nest)
	nest.global_position = Vector3(pos.x, 0.0, pos.z)
	nest.apply_difficulty_scale(_diff_hp_mult * 0.75, _diff_dmg_mult, _diff_spd_mult)
	_spawned_nests.append(nest)
	spawner_spawned.emit(nest)
	GameState.log_event("%s laid a Venomfang Nest — destroy it!" % enemy_name)


func _clamp_to_room(raw_pos: Vector3) -> Vector3:
	var c: Vector3 = GameState.current_room_center
	var hx: float = maxf(3.0, GameState.current_room_half_size.x - 3.2)
	var hz: float = maxf(3.0, GameState.current_room_half_size.y - 3.4)
	return Vector3(clampf(raw_pos.x, c.x - hx, c.x + hx), raw_pos.y, clampf(raw_pos.z, c.z - hz, c.z + hz))


func _fire_venom_fan(aim_dir: Vector3) -> void:
	SoundManager.play_enemy_cast("poison", global_position, true)
	var count: int = 5 if phase >= 2 else 3
	var step: float = deg_to_rad(14.0)
	var half: float = float(count - 1) * 0.5
	for i in range(count):
		var angle: float = (float(i) - half) * step
		_spawn_venom_bolt(aim_dir.rotated(Vector3.UP, angle), 13.5 if phase == 1 else 15.2)


func _fire_venom_nova() -> void:
	SoundManager.play_enemy_cast("poison", global_position, true)
	var count: int = 8
	for i in range(count):
		var angle: float = (TAU / float(count)) * float(i)
		_spawn_venom_bolt(Vector3(sin(angle), 0.0, cos(angle)), 11.8)


func _spawn_venom_bolt(shot_dir: Vector3, spd: float) -> void:
	var bolt: Projectile = PROJECTILE_SCENE.instantiate() as Projectile
	get_tree().current_scene.add_child(bolt)
	bolt.global_position = spit_muzzle.global_position
	var cfg: Dictionary = {
		"id": "poison",
		"color": Color(0.38, 1.0, 0.24, 1.0),
		"speed": spd,
		"lifetime": 2.6,
		"knockback": 4.2,
		"scale_mult": 1.35,
		"poison_duration": 4.0,
		"poison_dps": 4,
	}
	bolt.setup(shot_dir, "enemy", 0, spit_damage, cfg)


func _deactivate_attack_nodes() -> void:
	if bite_hitbox:
		bite_hitbox.deactivate()
	if slam_hitbox:
		slam_hitbox.deactivate()
	if bite_mesh:
		bite_mesh.visible = false
	if telegraph_ring:
		telegraph_ring.visible = false
	if shockwave_mesh:
		shockwave_mesh.visible = false
