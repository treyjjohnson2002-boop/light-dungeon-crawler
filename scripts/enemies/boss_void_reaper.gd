class_name BossVoidReaper
extends EnemyBase
## New Boss: "Malakor, the Void Reaper"
## Towering spectral abyssal scythe-lord wielding the Void element.
## Attacks: Void Scythe Cleave, Singularity Implosion Slam, Rift Volley, Phase 2 Overdrive!

signal phase_changed(new_phase: int)

enum State {
	CHASE,
	SCYTHE_WINDUP,
	SCYTHE_STRIKE,
	RIFT_CHARGE,
	SLAM_WINDUP,
	SLAM_STRIKE,
	PHASE_SHIFT,
	RECOVER,
}

@export var cleave_damage: int = 24
@export var slam_damage: int = 30
@export var bolt_damage: int = 16
@export var phase2_hp_ratio: float = 0.52
@export var projectile_scene: PackedScene = preload("res://scenes/combat/projectile.tscn")

var phase: int = 1
var _state: State = State.CHASE
var _state_timer: float = 0.0
var _decision_cooldown: float = 0.85
var _attack_counter: int = 0
var _lunge_dir: Vector3 = Vector3.FORWARD
var _bob_time: float = 0.0

var _scythe_pivot: Node3D
var _orbit_ring: Node3D
var _cleave_hitbox: HitboxComponent
var _slam_hitbox: HitboxComponent
var _cleave_mesh: MeshInstance3D
var _telegraph_ring: MeshInstance3D
var _shockwave_mesh: MeshInstance3D
var _aura_light: OmniLight3D


func _init() -> void:
	enemy_name = "Malakor, the Void Reaper"
	trophy_category = "boss_void_reaper"
	element_type = "void"
	is_boss = true
	show_hp_label = false
	move_speed = 4.3
	xp_reward = 340
	knockback_resistance = 0.15
	collision_layer = 4
	collision_mask = 7

	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.88
	cap.height = 2.85
	col.shape = cap
	col.position = Vector3(0.0, 1.42, 0.0)
	add_child(col)

	var vis: Node3D = Node3D.new()
	vis.name = "Visual"
	add_child(vis)

	var cloak_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.10, 0.04, 0.18, 1.0), 0.18, 0.52)
	var void_glow_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.76, 0.18, 1.0, 1.0), 0.28, 0.18, Color(0.72, 0.16, 1.0, 1.0), 3.0
	)
	var obsidian_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.18, 0.14, 0.28, 1.0), 0.68, 0.28)

	var body_mi: MeshInstance3D = LowPolyMeshes.add_detail(
		vis, "BodyMesh",
		LowPolyMeshes.lathe("bvr_cloak", [
			Vector3(0.76, 0.12, 0.72),
			Vector3(0.56, 1.10, 0.90),
			Vector3(0.72, 1.95, 1.04),
			Vector3(0.38, 2.35, 1.12),
		], 8),
		cloak_mat, Vector3.ZERO
	)
	body_mi.name = "BodyMesh"

	# Hooded reaper mask & twin sweeping obsidian horns
	LowPolyMeshes.add_detail(
		vis, "Hood",
		LowPolyMeshes.beveled_block("bvr_hood", Vector3(0.68, 0.76, 0.72), 0.12),
		obsidian_mat, Vector3(0.0, 2.62, 0.0)
	)
	LowPolyMeshes.add_detail(
		vis, "VoidVisor",
		LowPolyMeshes.beveled_block("bvr_visor", Vector3(0.42, 0.14, 0.16), 0.03),
		void_glow_mat, Vector3(0.0, 2.60, -0.34)
	)
	for sx in [-1.0, 1.0]:
		LowPolyMeshes.add_detail(
			vis, "Horn_%s" % ("L" if sx < 0.0 else "R"),
			LowPolyMeshes.curved_horn("bvr_horn", 0.92, 0.11, 0.02, Vector3(sx * 0.32, 0.28, -0.10), 4, 5),
			void_glow_mat, Vector3(sx * 0.34, 2.80, 0.0)
		)
		LowPolyMeshes.add_detail(
			vis, "Pauldron_%s" % ("L" if sx < 0.0 else "R"),
			LowPolyMeshes.pauldron("bvr_paul", 0.62, 0.44, 0.58, 0.10),
			obsidian_mat, Vector3(sx * 0.88, 2.04, 0.0), Vector3(0.0, 180.0 if sx > 0.0 else 0.0, sx * -18.0)
		)

	# Orbiting singularity ring
	_orbit_ring = Node3D.new()
	_orbit_ring.name = "OrbitRing"
	_orbit_ring.position = Vector3(0.0, 1.85, 0.0)
	vis.add_child(_orbit_ring)
	var shard_m: ArrayMesh = LowPolyMeshes.crystal("bvr_shard", 0.15, 0.54, 5)
	for i in range(6):
		var a: float = (TAU / 6.0) * float(i)
		LowPolyMeshes.add_detail(
			_orbit_ring, "Shard_%d" % i, shard_m, void_glow_mat,
			Vector3(cos(a) * 1.55, 0.0, sin(a) * 1.55), Vector3(0.0, 0.0, 26.0)
		)

	# Colossal Void Scythe
	_scythe_pivot = Node3D.new()
	_scythe_pivot.name = "ScythePivot"
	_scythe_pivot.position = Vector3(0.86, 1.62, -0.20)
	vis.add_child(_scythe_pivot)
	LowPolyMeshes.add_detail(
		_scythe_pivot, "ScytheShaft",
		LowPolyMeshes.lathe("bvr_shaft", [Vector3(0.06, -0.60, 0.86), Vector3(0.06, 1.75, 1.06)], 6),
		obsidian_mat, Vector3.ZERO, Vector3(68.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		_scythe_pivot, "ScytheBlade",
		LowPolyMeshes.beveled_block("bvr_blade", Vector3(1.55, 0.36, 0.14), 0.04, Vector2(0.85, 0.85), Vector2(0.45, 0.90)),
		void_glow_mat, Vector3(-0.62, 0.62, -1.58), Vector3(0.0, 16.0, -14.0)
	)

	var cleave_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.76, 0.22, 1.0, 0.66), 0.1, 0.2, Color(0.72, 0.18, 1.0, 1.0), 2.8, true
	)
	_cleave_mesh = LowPolyMeshes.add_detail(
		vis, "CleaveMesh",
		LowPolyMeshes.beveled_block("bvr_cleave", Vector3(3.4, 0.16, 2.5), 0.02),
		cleave_mat, Vector3(0.0, 1.25, -2.0)
	)
	_cleave_mesh.visible = false

	_cleave_hitbox = HitboxComponent.new()
	_cleave_hitbox.name = "CleaveHitbox"
	_cleave_hitbox.position = Vector3(0.0, 1.25, -2.0)
	_cleave_hitbox.collision_layer = 0
	_cleave_hitbox.collision_mask = 2
	_cleave_hitbox.damage = cleave_damage
	_cleave_hitbox.knockback_force = 9.0
	_cleave_hitbox.team = "enemy"
	_cleave_hitbox.owner_id = 0
	_cleave_hitbox.damage_type = "void"
	_cleave_hitbox.status_duration = 3.0
	var cshape: CollisionShape3D = CollisionShape3D.new()
	var cbox: BoxShape3D = BoxShape3D.new()
	cbox.size = Vector3(3.5, 1.5, 2.6)
	cshape.shape = cbox
	_cleave_hitbox.add_child(cshape)
	vis.add_child(_cleave_hitbox)

	var t_cyl: CylinderMesh = CylinderMesh.new()
	t_cyl.top_radius = 4.8
	t_cyl.bottom_radius = 4.8
	t_cyl.height = 0.08
	t_cyl.material = LowPolyMeshes.make_mat(
		Color(0.68, 0.16, 1.0, 0.45), 0.0, 0.3, Color(0.68, 0.14, 1.0, 1.0), 2.2, true
	)
	_telegraph_ring = MeshInstance3D.new()
	_telegraph_ring.mesh = t_cyl
	_telegraph_ring.position = Vector3(0.0, 0.06, 0.0)
	_telegraph_ring.visible = false
	vis.add_child(_telegraph_ring)

	var s_cyl: CylinderMesh = CylinderMesh.new()
	s_cyl.top_radius = 4.9
	s_cyl.bottom_radius = 4.9
	s_cyl.height = 0.30
	s_cyl.material = LowPolyMeshes.make_mat(
		Color(0.84, 0.28, 1.0, 0.82), 0.0, 0.2, Color(0.76, 0.18, 1.0, 1.0), 3.4, true
	)
	_shockwave_mesh = MeshInstance3D.new()
	_shockwave_mesh.mesh = s_cyl
	_shockwave_mesh.position = Vector3(0.0, 0.16, 0.0)
	_shockwave_mesh.visible = false
	vis.add_child(_shockwave_mesh)

	_slam_hitbox = HitboxComponent.new()
	_slam_hitbox.name = "SlamHitbox"
	_slam_hitbox.position = Vector3(0.0, 0.75, 0.0)
	_slam_hitbox.collision_layer = 0
	_slam_hitbox.collision_mask = 2
	_slam_hitbox.damage = slam_damage
	_slam_hitbox.knockback_force = 11.0
	_slam_hitbox.team = "enemy"
	_slam_hitbox.owner_id = 0
	_slam_hitbox.damage_type = "void"
	_slam_hitbox.status_duration = 3.2
	var sshape: CollisionShape3D = CollisionShape3D.new()
	var scyl: CylinderShape3D = CylinderShape3D.new()
	scyl.radius = 4.8
	scyl.height = 1.6
	sshape.shape = scyl
	_slam_hitbox.add_child(sshape)
	vis.add_child(_slam_hitbox)

	_aura_light = OmniLight3D.new()
	_aura_light.light_color = Color(0.76, 0.20, 1.0, 1.0)
	_aura_light.light_energy = 3.0
	_aura_light.omni_range = 9.5
	_aura_light.position = Vector3(0.0, 2.0, 0.0)
	vis.add_child(_aura_light)

	var lbl: Label3D = Label3D.new()
	lbl.name = "HpLabel"
	lbl.visible = false
	lbl.position = Vector3(0.0, 3.8, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.text = enemy_name
	add_child(lbl)

	var hc: HealthComponent = HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = 500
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
	hcap.radius = 1.08
	hcap.height = 2.9
	hshape.shape = hcap
	hshape.position = Vector3(0.0, 1.45, 0.0)
	hb.add_child(hshape)
	add_child(hb)


func _on_enemy_ready() -> void:
	ElementalVFX.attach_element_vfx(visual, "void", 0.55, false, "BossVoidAura")
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)


func _on_difficulty_scaled(damage_mult: float) -> void:
	cleave_damage = maxi(1, int(round(cleave_damage * damage_mult)))
	slam_damage = maxi(1, int(round(slam_damage * damage_mult)))
	bolt_damage = maxi(1, int(round(bolt_damage * damage_mult)))
	if _cleave_hitbox:
		_cleave_hitbox.damage = cleave_damage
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
	move_speed *= 1.20
	if _aura_light:
		_aura_light.light_color = Color(0.95, 0.24, 1.0, 1.0)
		_aura_light.light_energy = 4.4
	GameState.request_camera_shake(0.6, 0.6)
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)
	GameState.log_event("%s tears open the Abyss! Phase 2 Void Overdrive!" % enemy_name)
	phase_changed.emit(2)


func _tick_ai(delta: float, target: Node3D) -> void:
	_bob_time += delta
	if _orbit_ring:
		_orbit_ring.rotation.y += delta * (3.0 if phase >= 2 else 1.6)
		_orbit_ring.position.y = 1.85 + sin(_bob_time * 2.8) * 0.18

	var spd_mult: float = get_speed_multiplier()
	var tempo: float = 1.28 if phase >= 2 else 1.0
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
				_fire_rift_fan(dir, 8)
				_state = State.RECOVER
				_state_timer = 0.55
		State.CHASE:
			var steer: Vector3 = compute_avoidance_direction(dir, delta, 3.0, 0.88)
			_face_direction(steer, delta)
			velocity.x = steer.x * move_speed * spd_mult
			velocity.z = steer.z * move_speed * spd_mult
			_scythe_pivot.rotation = _scythe_pivot.rotation.lerp(Vector3.ZERO, 8.0 * delta)
			_decision_cooldown -= delta * spd_mult * tempo
			if _decision_cooldown <= 0.0:
				_attack_counter += 1
				if dist < 4.5 and _attack_counter % 2 == 0:
					_state = State.SLAM_WINDUP
					_state_timer = 0.85
					_telegraph_ring.visible = false
					SoundManager.play_enemy_windup("heavy", global_position, true)
				elif dist < 6.4 and _attack_counter % 3 == 1:
					_state = State.SCYTHE_WINDUP
					_state_timer = 0.48
					_lunge_dir = dir
					SoundManager.play_enemy_windup("melee", global_position, true)
				else:
					_state = State.RIFT_CHARGE
					_state_timer = 0.55
					SoundManager.play_enemy_windup("spell", global_position, true)
		State.SCYTHE_WINDUP:
			_face_direction(_lunge_dir, delta * 2.0)
			velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
			_scythe_pivot.rotation.y = lerpf(_scythe_pivot.rotation.y, -1.35, 10.0 * delta)
			_state_timer -= delta * tempo
			if _state_timer <= 0.0:
				_state = State.SCYTHE_STRIKE
				_state_timer = 0.30
				_cleave_mesh.visible = false
				_cleave_hitbox.activate()
				SoundManager.play_sfx_at("swing_heavy", global_position, 0.95, 0.72, 0.05)
		State.SCYTHE_STRIKE:
			velocity.x = _lunge_dir.x * 13.5 * spd_mult
			velocity.z = _lunge_dir.z * 13.5 * spd_mult
			_scythe_pivot.rotation.y = lerpf(_scythe_pivot.rotation.y, 1.55, 18.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_cleave_mesh.visible = false
				_cleave_hitbox.deactivate()
				_state = State.RECOVER
				_state_timer = 0.55 / tempo
		State.RIFT_CHARGE:
			_face_direction(dir, delta * 2.0)
			velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
			_state_timer -= delta * tempo
			if _state_timer <= 0.0:
				_fire_rift_fan(dir, 5 if phase >= 2 else 3)
				_state = State.RECOVER
				_state_timer = 0.65 / tempo
		State.SLAM_WINDUP:
			_face_direction(dir, delta)
			velocity.x = move_toward(velocity.x, 0.0, 28.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 28.0 * delta)
			_state_timer -= delta * tempo
			if _state_timer <= 0.0:
				_telegraph_ring.visible = false
				_shockwave_mesh.visible = false
				_slam_hitbox.activate()
				_state = State.SLAM_STRIKE
				_state_timer = 0.34
				SoundManager.play_sfx_at("boss_slam", global_position, 1.0, 0.85, 0.04)
				GameState.request_camera_shake(0.42, 0.28)
				ElementalVFX.spawn_impact_burst(get_tree().current_scene, global_position + Vector3(0.0, 0.4, 0.0), "void", 1.8)
		State.SLAM_STRIKE:
			velocity.x = 0.0
			velocity.z = 0.0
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


func _fire_rift_fan(dir: Vector3, count: int) -> void:
	if projectile_scene == null or get_tree().current_scene == null:
		return
	var spread: float = deg_to_rad(14.0 if count <= 5 else 360.0 / float(count))
	var half: float = float(count - 1) * 0.5
	for i in range(count):
		var ang: float = (float(i) - half) * spread if count <= 5 else float(i) * (TAU / float(count))
		var p_dir: Vector3 = dir.rotated(Vector3.UP, ang).normalized()
		var proj: Projectile = projectile_scene.instantiate() as Projectile
		get_tree().current_scene.add_child(proj)
		proj.global_position = global_position + Vector3(0.0, 1.45, 0.0) + p_dir * 1.1
		proj.setup(p_dir, "enemy", 0, bolt_damage, {
			"id": "void",
			"color": Color(0.76, 0.18, 1.0, 1.0),
			"speed": 14.5 if phase == 1 else 17.0,
			"void_duration": 3.0,
			"void_dps": 5,
			"intensity": 4,
		})
	SoundManager.play_sfx_at("cast_arcane", global_position, 0.90, 0.74, 0.05)


func _deactivate_attack_nodes() -> void:
	if _cleave_mesh:
		_cleave_mesh.visible = false
	if _cleave_hitbox:
		_cleave_hitbox.deactivate()
	if _shockwave_mesh:
		_shockwave_mesh.visible = false
	if _slam_hitbox:
		_slam_hitbox.deactivate()
	if _telegraph_ring:
		_telegraph_ring.visible = false
