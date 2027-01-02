class_name BossFrostMonarch
extends EnemyBase
## Final Boss of Frostpeak Gauntlet: "Glacius, the Frost Sovereign".
## Floating crystalline Ice Monarch with Frost Lance Fan, Glacial Ring Slam,
## Ice Glide Lunge, and Phase 2 Glacial Nova + pillar shift!

signal phase_changed(new_phase: int)

enum State {
	CHASE,
	LANCE_CHARGE,
	GLIDE_WINDUP,
	GLIDE_STRIKE,
	SLAM_WINDUP,
	SLAM_STRIKE,
	NOVA_CHARGE,
	PHASE_SHIFT,
	RECOVER,
}

@export var cleave_damage: int = 22
@export var slam_damage: int = 28
@export var lance_damage: int = 16
@export var phase2_hp_ratio: float = 0.55
@export var projectile_scene: PackedScene = preload("res://scenes/combat/projectile.tscn")

var phase: int = 1
var _state: State = State.CHASE
var _state_timer: float = 0.0
var _decision_cooldown: float = 0.9
var _attack_counter: int = 0
var _lunge_dir: Vector3 = Vector3.FORWARD
var _bob_time: float = 0.0

var _scepter_pivot: Node3D
var _orbit_ring: Node3D
var _cleave_hitbox: HitboxComponent
var _slam_hitbox: HitboxComponent
var _cleave_mesh: MeshInstance3D
var _telegraph_ring: MeshInstance3D
var _shockwave_mesh: MeshInstance3D
var _telegraph_mat: StandardMaterial3D
var _aura_light: OmniLight3D


func _init() -> void:
	enemy_name = "Glacius, the Frost Sovereign"
	trophy_category = "boss_frost_monarch"
	element_type = "frost"
	is_boss = true
	show_hp_label = false
	move_speed = 4.0
	xp_reward = 320
	knockback_resistance = 0.16
	collision_layer = 4
	collision_mask = 7

	# Body collision
	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.85
	cap.height = 2.7
	col.shape = cap
	col.position = Vector3(0.0, 1.35, 0.0)
	add_child(col)

	# Visual root
	var vis: Node3D = Node3D.new()
	vis.name = "Visual"
	add_child(vis)

	var ice_robe_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.14, 0.34, 0.56, 1.0), 0.24, 0.42)
	var frost_crystal_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.56, 0.92, 1.0, 1.0), 0.22, 0.16, Color(0.32, 0.84, 1.0, 1.0), 2.8
	)
	var silver_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.84, 0.92, 1.0, 1.0), 0.78, 0.22)

	var body_mi: MeshInstance3D = LowPolyMeshes.add_detail(
		vis, "BodyMesh",
		LowPolyMeshes.lathe("bfm_torso", [
			Vector3(0.68, 0.15, 0.78),
			Vector3(0.52, 1.05, 0.92),
			Vector3(0.66, 1.85, 1.04),
			Vector3(0.36, 2.22, 1.10),
		], 8),
		ice_robe_mat, Vector3.ZERO
	)
	body_mi.name = "BodyMesh"

	# Crowned crystalline head & sweeping ice horns
	LowPolyMeshes.add_detail(
		vis, "Head",
		LowPolyMeshes.beveled_block("bfm_head", Vector3(0.62, 0.74, 0.62), 0.10),
		silver_mat, Vector3(0.0, 2.52, 0.0)
	)
	LowPolyMeshes.add_detail(
		vis, "Crown",
		LowPolyMeshes.crystal("bfm_crown", 0.26, 0.58, 6),
		frost_crystal_mat, Vector3(0.0, 3.04, 0.0)
	)
	for sx in [-1.0, 1.0]:
		LowPolyMeshes.add_detail(
			vis, "Horn_%s" % ("L" if sx < 0.0 else "R"),
			LowPolyMeshes.curved_horn("bfm_horn", 0.78, 0.10, 0.02, Vector3(sx * 0.28, 0.24, 0.08), 4, 5),
			frost_crystal_mat, Vector3(sx * 0.34, 2.66, 0.0)
		)
		LowPolyMeshes.add_detail(
			vis, "Pauldron_%s" % ("L" if sx < 0.0 else "R"),
			LowPolyMeshes.pauldron("bfm_paul", 0.56, 0.42, 0.56, 0.10),
			frost_crystal_mat, Vector3(sx * 0.86, 1.98, 0.0), Vector3(0.0, 180.0 if sx > 0.0 else 0.0, sx * -16.0)
		)

	# Orbiting frost shard ring
	_orbit_ring = Node3D.new()
	_orbit_ring.name = "OrbitRing"
	_orbit_ring.position = Vector3(0.0, 1.75, 0.0)
	vis.add_child(_orbit_ring)
	var shard_m: ArrayMesh = LowPolyMeshes.crystal("bfm_shard", 0.14, 0.56, 5)
	for i in range(5):
		var a: float = (TAU / 5.0) * float(i)
		LowPolyMeshes.add_detail(
			_orbit_ring, "Shard_%d" % i, shard_m, frost_crystal_mat,
			Vector3(cos(a) * 1.48, 0.0, sin(a) * 1.48), Vector3(0.0, 0.0, 20.0)
		)

	# Frost Scepter pivot
	_scepter_pivot = Node3D.new()
	_scepter_pivot.name = "ScepterPivot"
	_scepter_pivot.position = Vector3(0.82, 1.65, -0.25)
	vis.add_child(_scepter_pivot)
	LowPolyMeshes.add_detail(
		_scepter_pivot, "Shaft",
		LowPolyMeshes.lathe("bfm_shaft", [Vector3(0.055, -0.45, 0.86), Vector3(0.055, 1.35, 1.04)], 6),
		silver_mat, Vector3.ZERO, Vector3(72.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		_scepter_pivot, "ScepterGem",
		LowPolyMeshes.crystal("bfm_sgem", 0.20, 0.56, 6),
		frost_crystal_mat, Vector3(0.0, 0.36, -1.25), Vector3(72.0, 0.0, 0.0)
	)

	# Cleave visual & hitbox
	var cleave_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.46, 0.90, 1.0, 0.62), 0.1, 0.2, Color(0.36, 0.84, 1.0, 1.0), 2.4, true
	)
	_cleave_mesh = LowPolyMeshes.add_detail(
		vis, "CleaveMesh",
		LowPolyMeshes.beveled_block("bfm_cleave", Vector3(3.0, 0.14, 2.2), 0.02),
		cleave_mat, Vector3(0.0, 1.2, -1.85)
	)
	_cleave_mesh.visible = false

	_cleave_hitbox = HitboxComponent.new()
	_cleave_hitbox.name = "CleaveHitbox"
	_cleave_hitbox.position = Vector3(0.0, 1.2, -1.9)
	_cleave_hitbox.collision_layer = 0
	_cleave_hitbox.collision_mask = 2
	_cleave_hitbox.damage = cleave_damage
	_cleave_hitbox.knockback_force = 8.5
	_cleave_hitbox.team = "enemy"
	_cleave_hitbox.owner_id = 0
	_cleave_hitbox.damage_type = "frost"
	_cleave_hitbox.status_duration = 2.4
	var cshape: CollisionShape3D = CollisionShape3D.new()
	var cbox: BoxShape3D = BoxShape3D.new()
	cbox.size = Vector3(3.1, 1.4, 2.3)
	cshape.shape = cbox
	_cleave_hitbox.add_child(cshape)
	vis.add_child(_cleave_hitbox)

	# Slam telegraph & shockwave
	_telegraph_mat = LowPolyMeshes.make_mat(
		Color(0.36, 0.88, 1.0, 0.44), 0.0, 0.3, Color(0.28, 0.82, 1.0, 1.0), 2.0, true
	)
	var t_cyl: CylinderMesh = CylinderMesh.new()
	t_cyl.top_radius = 4.5
	t_cyl.bottom_radius = 4.5
	t_cyl.height = 0.08
	t_cyl.material = _telegraph_mat
	_telegraph_ring = MeshInstance3D.new()
	_telegraph_ring.mesh = t_cyl
	_telegraph_ring.position = Vector3(0.0, 0.06, 0.0)
	_telegraph_ring.visible = false
	vis.add_child(_telegraph_ring)

	var s_cyl: CylinderMesh = CylinderMesh.new()
	s_cyl.top_radius = 4.6
	s_cyl.bottom_radius = 4.6
	s_cyl.height = 0.28
	s_cyl.material = LowPolyMeshes.make_mat(
		Color(0.68, 0.96, 1.0, 0.80), 0.0, 0.2, Color(0.42, 0.90, 1.0, 1.0), 3.2, true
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
	_slam_hitbox.knockback_force = 10.5
	_slam_hitbox.team = "enemy"
	_slam_hitbox.owner_id = 0
	_slam_hitbox.damage_type = "frost"
	_slam_hitbox.status_duration = 2.6
	var sshape: CollisionShape3D = CollisionShape3D.new()
	var scyl: CylinderShape3D = CylinderShape3D.new()
	scyl.radius = 4.5
	scyl.height = 1.5
	sshape.shape = scyl
	_slam_hitbox.add_child(sshape)
	vis.add_child(_slam_hitbox)

	_aura_light = OmniLight3D.new()
	_aura_light.light_color = Color(0.44, 0.90, 1.0, 1.0)
	_aura_light.light_energy = 2.8
	_aura_light.omni_range = 9.0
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
	hc.max_health = 460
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
	hcap.radius = 1.05
	hcap.height = 2.8
	hshape.shape = hcap
	hshape.position = Vector3(0.0, 1.4, 0.0)
	hb.add_child(hshape)
	add_child(hb)


func _on_enemy_ready() -> void:
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)


func _on_difficulty_scaled(damage_mult: float) -> void:
	cleave_damage = maxi(1, int(round(cleave_damage * damage_mult)))
	slam_damage = maxi(1, int(round(slam_damage * damage_mult)))
	lance_damage = maxi(1, int(round(lance_damage * damage_mult)))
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
	GameState.request_camera_shake(0.65, 0.5)
	super._on_died(source_id)


func _enter_phase_two() -> void:
	phase = 2
	_cleave_mesh.visible = false
	_cleave_hitbox.deactivate()
	_shockwave_mesh.visible = false
	_slam_hitbox.deactivate()
	_telegraph_ring.visible = false
	_state = State.PHASE_SHIFT
	_state_timer = 1.05
	health.external_invulnerable = true
	move_speed *= 1.18
	if _aura_light:
		_aura_light.light_color = Color(0.64, 0.98, 1.0, 1.0)
		_aura_light.light_energy = 4.2
	GameState.request_camera_shake(0.55, 0.65)
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)
	GameState.log_event("%s summons a blizzard! Frost spires rise across the arena!" % enemy_name)
	phase_changed.emit(2)


func _tick_ai(delta: float, target: Node3D) -> void:
	_bob_time += delta
	if _orbit_ring:
		_orbit_ring.rotation.y += delta * (2.6 if phase >= 2 else 1.4)
		_orbit_ring.position.y = 1.75 + sin(_bob_time * 2.4) * 0.16

	var spd_mult: float = get_speed_multiplier()
	var tempo: float = 1.24 if phase >= 2 else 1.0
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
				_state = State.NOVA_CHARGE
				_state_timer = 0.72
				_telegraph_ring.visible = false
		State.CHASE:
			var steer: Vector3 = compute_avoidance_direction(dir, delta, 3.0, 0.85)
			_face_direction(steer, delta)
			velocity.x = steer.x * move_speed * spd_mult
			velocity.z = steer.z * move_speed * spd_mult
			_scepter_pivot.rotation = _scepter_pivot.rotation.lerp(Vector3.ZERO, 8.0 * delta)
			_decision_cooldown -= delta * spd_mult * tempo
			if _decision_cooldown <= 0.0:
				_attack_counter += 1
				if dist < 4.4 and _attack_counter % 2 == 0:
					_state = State.SLAM_WINDUP
					_state_timer = 0.88
					_telegraph_ring.visible = false
				elif dist < 6.0 and _attack_counter % 3 == 1:
					_state = State.GLIDE_WINDUP
					_state_timer = 0.50
				elif phase >= 2 and _attack_counter % 4 == 0:
					_state = State.NOVA_CHARGE
					_state_timer = 0.70
					_telegraph_ring.visible = false
				else:
					_state = State.LANCE_CHARGE
					_state_timer = 0.58
		State.GLIDE_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
			_face_direction(dir, delta)
			_lunge_dir = _facing_dir
			_state_timer -= delta * spd_mult * tempo
			_scepter_pivot.rotation = _scepter_pivot.rotation.lerp(Vector3(0.6, -1.2, 0.0), 8.0 * delta)
			if _state_timer <= 0.0:
				_state = State.GLIDE_STRIKE
				_state_timer = 0.28
				_cleave_mesh.visible = false
				_cleave_hitbox.activate()
				SoundManager.play_sfx_at("cast_frost", global_position, 0.9, 1.05, 0.05)
		State.GLIDE_STRIKE:
			_state_timer -= delta
			velocity.x = _lunge_dir.x * 13.5 * spd_mult
			velocity.z = _lunge_dir.z * 13.5 * spd_mult
			_scepter_pivot.rotation = _scepter_pivot.rotation.lerp(Vector3(-0.3, 1.4, 0.0), 14.0 * delta)
			if _state_timer <= 0.0:
				_cleave_mesh.visible = false
				_cleave_hitbox.deactivate()
				_start_recover(0.55)
		State.LANCE_CHARGE:
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
			_face_direction(dir, delta)
			_state_timer -= delta * spd_mult * tempo
			if _state_timer <= 0.0:
				_fire_frost_fan(dir)
				_start_recover(0.68)
		State.SLAM_WINDUP:
			velocity.x = 0.0
			velocity.z = 0.0
			_state_timer -= delta * spd_mult * tempo
			var t: float = 1.0 - clampf(_state_timer / 0.88, 0.0, 1.0)
			_telegraph_ring.scale = Vector3(lerpf(0.3, 1.0, t), 1.0, lerpf(0.3, 1.0, t))
			if _state_timer <= 0.0:
				_state = State.SLAM_STRIKE
				_state_timer = 0.22
				_telegraph_ring.visible = false
				_shockwave_mesh.visible = false
				_shockwave_mesh.scale = Vector3(0.4, 1.0, 0.4)
				_slam_hitbox.activate()
				GameState.request_camera_shake(0.48, 0.30)
				SoundManager.play_sfx_at("boss_slam", global_position, 1.0, 1.12, 0.05)
		State.SLAM_STRIKE:
			_state_timer -= delta
			var t: float = 1.0 - clampf(_state_timer / 0.22, 0.0, 1.0)
			_shockwave_mesh.scale = Vector3(lerpf(0.4, 1.12, t), 1.0, lerpf(0.4, 1.12, t))
			if _state_timer <= 0.0:
				_shockwave_mesh.visible = false
				_slam_hitbox.deactivate()
				_start_recover(0.72)
		State.NOVA_CHARGE:
			velocity.x = 0.0
			velocity.z = 0.0
			_state_timer -= delta * spd_mult
			var t: float = 1.0 - clampf(_state_timer / 0.72, 0.0, 1.0)
			_telegraph_ring.scale = Vector3(lerpf(0.25, 0.72, t), 1.0, lerpf(0.25, 0.72, t))
			if _state_timer <= 0.0:
				_telegraph_ring.visible = false
				_fire_frost_nova()
				_start_recover(0.82)
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
			_state_timer -= delta * spd_mult * tempo
			if _state_timer <= 0.0:
				_state = State.CHASE
				_decision_cooldown = 0.65 if phase >= 2 else 0.90


func _start_recover(dur: float) -> void:
	_state = State.RECOVER
	_state_timer = dur


func _fire_frost_fan(dir: Vector3) -> void:
	var count: int = 7 if phase >= 2 else 5
	var spread: float = 0.16
	SoundManager.play_enemy_cast("frost", global_position, true)
	for i in range(count):
		var offset: float = float(i) - float(count - 1) * 0.5
		_spawn_lance(dir.rotated(Vector3.UP, offset * spread))


func _fire_frost_nova() -> void:
	var count: int = 9
	SoundManager.play_enemy_cast("frost", global_position, true)
	for i in range(count):
		var ang: float = (TAU / float(count)) * float(i)
		_spawn_lance(Vector3(cos(ang), 0.0, sin(ang)))


func _spawn_lance(dir: Vector3) -> void:
	if projectile_scene == null or get_tree().current_scene == null:
		return
	var p: Projectile = projectile_scene.instantiate() as Projectile
	get_tree().current_scene.add_child(p)
	p.global_position = global_position + Vector3(0.0, 1.45, 0.0) + dir.normalized() * 1.1
	p.setup(dir, "enemy", 0, lance_damage, {
		"id": "frost",
		"speed": 15.0,
		"lifetime": 2.4,
		"slow_duration": 2.2,
		"color": Color(0.56, 0.94, 1.0, 1.0),
	})
