class_name BossStormChimera
extends EnemyBase
## New Boss: "Voltaris, the Storm Colossus"
## Gilded bronze-and-crystal tempest golem with crackling Tesla coils.
## Attacks: Thunderclap Slam, Electrified Charge, Storm Bolt Volley, Phase 2 Overcharge!

signal phase_changed(new_phase: int)

enum State {
	CHASE,
	CHARGE_WINDUP,
	CHARGE_RUSH,
	STORM_VOLLEY,
	SLAM_WINDUP,
	SLAM_STRIKE,
	PHASE_SHIFT,
	RECOVER,
}

@export var charge_damage: int = 24
@export var slam_damage: int = 32
@export var bolt_damage: int = 15
@export var phase2_hp_ratio: float = 0.55
@export var projectile_scene: PackedScene = preload("res://scenes/combat/projectile.tscn")

var phase: int = 1
var _state: State = State.CHASE
var _state_timer: float = 0.0
var _decision_cooldown: float = 0.88
var _attack_counter: int = 0
var _charge_dir: Vector3 = Vector3.FORWARD

var _arm_l: Node3D
var _arm_r: Node3D
var _charge_hitbox: HitboxComponent
var _slam_hitbox: HitboxComponent
var _telegraph_ring: MeshInstance3D
var _shockwave_mesh: MeshInstance3D
var _aura_light: OmniLight3D


func _init() -> void:
	enemy_name = "Voltaris, the Storm Colossus"
	trophy_category = "boss_storm_chimera"
	element_type = "lightning"
	is_boss = true
	show_hp_label = false
	move_speed = 3.9
	xp_reward = 340
	knockback_resistance = 0.12
	collision_layer = 4
	collision_mask = 7

	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 1.05
	cap.height = 3.0
	col.shape = cap
	col.position = Vector3(0.0, 1.5, 0.0)
	add_child(col)

	var vis: Node3D = Node3D.new()
	vis.name = "Visual"
	add_child(vis)

	var bronze_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.56, 0.42, 0.24, 1.0), 0.72, 0.30)
	var storm_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.68, 0.32, 1.0, 1.0), 0.22, 0.16, Color(0.64, 0.28, 1.0, 1.0), 3.0
	)
	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.96, 0.80, 0.28, 1.0), 0.80, 0.24)

	var body_mi: MeshInstance3D = LowPolyMeshes.add_detail(
		vis, "BodyMesh",
		LowPolyMeshes.beveled_block("bsc_torso", Vector3(1.75, 1.55, 1.25), 0.16, Vector2(1.12, 1.08), Vector2(0.78, 0.84)),
		bronze_mat, Vector3(0.0, 1.68, 0.0)
	)
	body_mi.name = "BodyMesh"

	# Glowing Storm Core in chest
	LowPolyMeshes.add_detail(
		vis, "StormCore",
		LowPolyMeshes.crystal("bsc_core", 0.38, 0.72, 6),
		storm_mat, Vector3(0.0, 1.72, -0.58)
	)
	# Horned Tempest Helm
	LowPolyMeshes.add_detail(
		vis, "Head",
		LowPolyMeshes.beveled_block("bsc_head", Vector3(0.76, 0.74, 0.72), 0.10),
		gold_mat, Vector3(0.0, 2.74, -0.06)
	)
	LowPolyMeshes.add_detail(
		vis, "Eyes",
		LowPolyMeshes.beveled_block("bsc_eyes", Vector3(0.46, 0.14, 0.14), 0.02),
		storm_mat, Vector3(0.0, 2.74, -0.38)
	)

	# Shoulder Tesla Spires & Heavy Gauntlet Arms
	for sx in [-1.0, 1.0]:
		LowPolyMeshes.add_detail(
			vis, "Coil_%s" % ("L" if sx < 0.0 else "R"),
			LowPolyMeshes.crystal("bsc_coil", 0.22, 0.86, 5),
			storm_mat, Vector3(sx * 0.96, 2.68, 0.12), Vector3(0.0, 0.0, sx * -18.0)
		)
		var arm: Node3D = Node3D.new()
		arm.name = "Arm_%s" % ("L" if sx < 0.0 else "R")
		arm.position = Vector3(sx * 1.18, 2.15, 0.0)
		vis.add_child(arm)
		LowPolyMeshes.add_detail(
			arm, "Gauntlet",
			LowPolyMeshes.beveled_block("bsc_gauntlet", Vector3(0.56, 1.38, 0.56), 0.09, Vector2(0.86, 0.86), Vector2(1.12, 1.12)),
			bronze_mat, Vector3(0.0, -0.68, -0.10)
		)
		LowPolyMeshes.add_detail(
			arm, "KnuckleGem",
			LowPolyMeshes.crystal("bsc_kgem", 0.20, 0.42, 4),
			storm_mat, Vector3(0.0, -1.24, -0.24)
		)
		if sx < 0.0:
			_arm_l = arm
		else:
			_arm_r = arm

		# Pillar legs
		LowPolyMeshes.add_detail(
			vis, "Leg_%s" % ("L" if sx < 0.0 else "R"),
			LowPolyMeshes.beveled_block("bsc_leg", Vector3(0.54, 1.02, 0.58), 0.08),
			bronze_mat, Vector3(sx * 0.46, 0.52, 0.0)
		)

	_charge_hitbox = HitboxComponent.new()
	_charge_hitbox.name = "ChargeHitbox"
	_charge_hitbox.position = Vector3(0.0, 1.2, -1.2)
	_charge_hitbox.collision_layer = 0
	_charge_hitbox.collision_mask = 2
	_charge_hitbox.damage = charge_damage
	_charge_hitbox.knockback_force = 11.5
	_charge_hitbox.team = "enemy"
	_charge_hitbox.owner_id = 0
	_charge_hitbox.damage_type = "lightning"
	_charge_hitbox.status_duration = 1.8
	var cshape: CollisionShape3D = CollisionShape3D.new()
	var cbox: BoxShape3D = BoxShape3D.new()
	cbox.size = Vector3(2.4, 1.8, 2.2)
	cshape.shape = cbox
	_charge_hitbox.add_child(cshape)
	vis.add_child(_charge_hitbox)

	var t_cyl: CylinderMesh = CylinderMesh.new()
	t_cyl.top_radius = 5.0
	t_cyl.bottom_radius = 5.0
	t_cyl.height = 0.08
	t_cyl.material = LowPolyMeshes.make_mat(
		Color(0.64, 0.28, 1.0, 0.45), 0.0, 0.3, Color(0.64, 0.28, 1.0, 1.0), 2.2, true
	)
	_telegraph_ring = MeshInstance3D.new()
	_telegraph_ring.mesh = t_cyl
	_telegraph_ring.position = Vector3(0.0, 0.06, 0.0)
	_telegraph_ring.visible = false
	vis.add_child(_telegraph_ring)

	var s_cyl: CylinderMesh = CylinderMesh.new()
	s_cyl.top_radius = 5.1
	s_cyl.bottom_radius = 5.1
	s_cyl.height = 0.30
	s_cyl.material = LowPolyMeshes.make_mat(
		Color(0.76, 0.44, 1.0, 0.84), 0.0, 0.2, Color(0.68, 0.30, 1.0, 1.0), 3.4, true
	)
	_shockwave_mesh = MeshInstance3D.new()
	_shockwave_mesh.mesh = s_cyl
	_shockwave_mesh.position = Vector3(0.0, 0.16, 0.0)
	_shockwave_mesh.visible = false
	vis.add_child(_shockwave_mesh)

	_slam_hitbox = HitboxComponent.new()
	_slam_hitbox.name = "SlamHitbox"
	_slam_hitbox.position = Vector3(0.0, 0.8, 0.0)
	_slam_hitbox.collision_layer = 0
	_slam_hitbox.collision_mask = 2
	_slam_hitbox.damage = slam_damage
	_slam_hitbox.knockback_force = 12.0
	_slam_hitbox.team = "enemy"
	_slam_hitbox.owner_id = 0
	_slam_hitbox.damage_type = "lightning"
	_slam_hitbox.status_duration = 2.0
	var sshape: CollisionShape3D = CollisionShape3D.new()
	var scyl: CylinderShape3D = CylinderShape3D.new()
	scyl.radius = 5.0
	scyl.height = 1.6
	sshape.shape = scyl
	_slam_hitbox.add_child(sshape)
	vis.add_child(_slam_hitbox)

	_aura_light = OmniLight3D.new()
	_aura_light.light_color = Color(0.68, 0.34, 1.0, 1.0)
	_aura_light.light_energy = 3.0
	_aura_light.omni_range = 9.5
	_aura_light.position = Vector3(0.0, 2.2, 0.0)
	vis.add_child(_aura_light)

	var lbl: Label3D = Label3D.new()
	lbl.name = "HpLabel"
	lbl.visible = false
	lbl.position = Vector3(0.0, 4.0, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.text = enemy_name
	add_child(lbl)

	var hc: HealthComponent = HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = 520
	hc.invuln_duration = 0.06
	add_child(hc)

	var hb: HurtboxComponent = HurtboxComponent.new()
	hb.name = "HurtboxComponent"
	hb.collision_layer = 4
	hb.collision_mask = 0
	hb.team = "enemy"
	hb.health_component = hc
	var hshape: CollisionShape3D = CollisionShape3D.new()
	var hcap: CapsuleShape3D = CapsuleShape3D.new()
	hcap.radius = 1.2
	hcap.height = 3.1
	hshape.shape = hcap
	hshape.position = Vector3(0.0, 1.55, 0.0)
	hb.add_child(hshape)
	add_child(hb)


func _on_enemy_ready() -> void:
	ElementalVFX.attach_element_vfx(visual, "lightning", 0.60, false, "BossStormAura")
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)


func _on_difficulty_scaled(damage_mult: float) -> void:
	charge_damage = maxi(1, int(round(charge_damage * damage_mult)))
	slam_damage = maxi(1, int(round(slam_damage * damage_mult)))
	bolt_damage = maxi(1, int(round(bolt_damage * damage_mult)))
	if _charge_hitbox:
		_charge_hitbox.damage = charge_damage
	if _slam_hitbox:
		_slam_hitbox.damage = slam_damage
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)


func _on_health_changed(current: int, max_hp: int) -> void:
	super._on_health_changed(current, max_hp)
	GameState.report_boss_health(enemy_name, current, max_hp, phase, not health.is_dead)
	if phase == 1 and not health.is_dead and float(current) <= float(max_hp) * phase2_hp_ratio:
		_enter_phase_two()


func _on_died(source_id: int) -> void:
	GameState.report_boss_health(enemy_name, 0, health.max_health, phase, false)
	GameState.request_camera_shake(0.7, 0.5)
	super._on_died(source_id)


func _enter_phase_two() -> void:
	phase = 2
	_deactivate_attack_nodes()
	_state = State.PHASE_SHIFT
	_state_timer = 1.0
	health.external_invulnerable = true
	move_speed *= 1.18
	if _aura_light:
		_aura_light.light_energy = 4.4
	GameState.request_camera_shake(0.6, 0.6)
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)
	GameState.log_event("%s overcharges its Tesla Coils! Phase 2 Tempest!" % enemy_name)
	phase_changed.emit(2)


func _tick_ai(delta: float, target: Node3D) -> void:
	var spd_mult: float = get_speed_multiplier()
	var tempo: float = 1.25 if phase >= 2 else 1.0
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
			if _state_timer <= 0.0:
				health.external_invulnerable = false
				_fire_storm_bolts(dir, 8)
				_state = State.RECOVER
				_state_timer = 0.55
		State.CHASE:
			var steer: Vector3 = compute_avoidance_direction(dir, delta, 3.0, 1.05)
			_face_direction(steer, delta)
			velocity.x = steer.x * move_speed * spd_mult
			velocity.z = steer.z * move_speed * spd_mult
			if _arm_l and _arm_r:
				_arm_l.rotation.x = lerpf(_arm_l.rotation.x, sin(_walk_phase) * 0.35, 8.0 * delta)
				_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -sin(_walk_phase) * 0.35, 8.0 * delta)
			_decision_cooldown -= delta * spd_mult * tempo
			if _decision_cooldown <= 0.0:
				_attack_counter += 1
				if dist < 4.6 and _attack_counter % 2 == 0:
					_state = State.SLAM_WINDUP
					_state_timer = 0.90
					_telegraph_ring.visible = false
				elif dist < 11.0 and _attack_counter % 3 == 1:
					_state = State.CHARGE_WINDUP
					_state_timer = 0.58
					_charge_dir = dir
				else:
					_state = State.STORM_VOLLEY
					_state_timer = 0.52
		State.CHARGE_WINDUP:
			_face_direction(_charge_dir, delta * 2.0)
			velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
			if _arm_l and _arm_r:
				_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -1.2, 8.0 * delta)
				_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -1.2, 8.0 * delta)
			_state_timer -= delta * tempo
			if _state_timer <= 0.0:
				_state = State.CHARGE_RUSH
				_state_timer = 0.62
				_charge_hitbox.activate()
				SoundManager.play_sfx_at("boss_roar", global_position, 0.85, 1.05, 0.05)
		State.CHARGE_RUSH:
			velocity.x = _charge_dir.x * 14.5 * spd_mult
			velocity.z = _charge_dir.z * 14.5 * spd_mult
			_state_timer -= delta
			if _state_timer <= 0.0 or is_on_wall():
				_charge_hitbox.deactivate()
				_state = State.RECOVER
				_state_timer = 0.65 / tempo
		State.STORM_VOLLEY:
			_face_direction(dir, delta * 2.0)
			velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
			_state_timer -= delta * tempo
			if _state_timer <= 0.0:
				_fire_storm_bolts(dir, 5 if phase >= 2 else 3)
				_state = State.RECOVER
				_state_timer = 0.65 / tempo
		State.SLAM_WINDUP:
			_face_direction(dir, delta)
			velocity.x = move_toward(velocity.x, 0.0, 28.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 28.0 * delta)
			if _arm_l and _arm_r:
				_arm_l.rotation.x = lerpf(_arm_l.rotation.x, -2.4, 8.0 * delta)
				_arm_r.rotation.x = lerpf(_arm_r.rotation.x, -2.4, 8.0 * delta)
			_state_timer -= delta * tempo
			if _state_timer <= 0.0:
				_telegraph_ring.visible = false
				_shockwave_mesh.visible = false
				_slam_hitbox.activate()
				_state = State.SLAM_STRIKE
				_state_timer = 0.34
				SoundManager.play_sfx_at("boss_slam", global_position, 1.0, 0.90, 0.04)
				GameState.request_camera_shake(0.46, 0.30)
				ElementalVFX.spawn_impact_burst(get_tree().current_scene, global_position + Vector3(0.0, 0.4, 0.0), "lightning", 1.8)
		State.SLAM_STRIKE:
			velocity.x = 0.0
			velocity.z = 0.0
			if _arm_l and _arm_r:
				_arm_l.rotation.x = lerpf(_arm_l.rotation.x, 0.3, 18.0 * delta)
				_arm_r.rotation.x = lerpf(_arm_r.rotation.x, 0.3, 18.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_shockwave_mesh.visible = false
				_slam_hitbox.deactivate()
				_state = State.RECOVER
				_state_timer = 0.72 / tempo
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.CHASE
				_decision_cooldown = randf_range(0.65, 1.15) / tempo


func _fire_storm_bolts(dir: Vector3, count: int) -> void:
	if projectile_scene == null or get_tree().current_scene == null:
		return
	var spread: float = deg_to_rad(15.0)
	var half: float = float(count - 1) * 0.5
	for i in range(count):
		var ang: float = (float(i) - half) * spread if count <= 5 else float(i) * (TAU / float(count))
		var p_dir: Vector3 = dir.rotated(Vector3.UP, ang).normalized()
		var proj: Projectile = projectile_scene.instantiate() as Projectile
		get_tree().current_scene.add_child(proj)
		proj.global_position = global_position + Vector3(0.0, 1.65, 0.0) + p_dir * 1.2
		proj.setup(p_dir, "enemy", 0, bolt_damage, {
			"id": "lightning",
			"color": Color(0.68, 0.32, 1.0, 1.0),
			"speed": 18.0 if phase == 1 else 21.0,
			"shock_duration": 1.6,
			"intensity": 4,
		})
	SoundManager.play_sfx_at("cast_lightning", global_position, 0.90, 0.94, 0.05)


func _deactivate_attack_nodes() -> void:
	if _charge_hitbox:
		_charge_hitbox.deactivate()
	if _shockwave_mesh:
		_shockwave_mesh.visible = false
	if _slam_hitbox:
		_slam_hitbox.deactivate()
	if _telegraph_ring:
		_telegraph_ring.visible = false
