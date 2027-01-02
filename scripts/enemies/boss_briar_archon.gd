class_name BossBriarArchon
extends EnemyBase
## Final Boss of Overgrown Labyrinth: "Sylvaris, the Briar Archon".
## Ancient jade-armored Treant Archon with Venom-Thorn Volley, Briar Root Slam,
## Summon Briar Pod (SpiderNest), and Phase 2 Toxic Petal Nova!

signal phase_changed(new_phase: int)
signal spawner_spawned(spawner: Node)

enum State {
	CHASE,
	THORN_CHARGE,
	SLAM_WINDUP,
	SLAM_STRIKE,
	SUMMON_POD,
	NOVA_CHARGE,
	PHASE_SHIFT,
	RECOVER,
}

@export var slam_damage: int = 26
@export var thorn_damage: int = 16
@export var phase2_hp_ratio: float = 0.55
@export var projectile_scene: PackedScene = preload("res://scenes/combat/projectile.tscn")
@export var nest_scene: PackedScene = preload("res://scenes/enemies/spider_nest.tscn")

var phase: int = 1
var _state: State = State.CHASE
var _state_timer: float = 0.0
var _decision_cooldown: float = 0.95
var _attack_counter: int = 0
var _spawned_pods: Array = []

var _staff_pivot: Node3D
var _blossom_crown: Node3D
var _slam_hitbox: HitboxComponent
var _telegraph_ring: MeshInstance3D
var _shockwave_mesh: MeshInstance3D
var _telegraph_mat: StandardMaterial3D
var _aura_light: OmniLight3D


func _init() -> void:
	enemy_name = "Sylvaris, the Briar Archon"
	trophy_category = "boss_briar_archon"
	element_type = "poison"
	is_boss = true
	show_hp_label = false
	move_speed = 3.7
	xp_reward = 400
	knockback_resistance = 0.14
	collision_layer = 4
	collision_mask = 7

	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.90
	cap.height = 2.85
	col.shape = cap
	col.position = Vector3(0.0, 1.42, 0.0)
	add_child(col)

	var vis: Node3D = Node3D.new()
	vis.name = "Visual"
	add_child(vis)

	var bark_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.18, 0.12, 1.0), 0.08, 0.86)
	var jade_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.14, 0.42, 0.24, 1.0), 0.26, 0.44)
	var spore_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.42, 1.0, 0.46, 1.0), 0.1, 0.22, Color(0.30, 0.96, 0.38, 1.0), 2.8
	)

	var body_mi: MeshInstance3D = LowPolyMeshes.add_detail(
		vis, "BodyMesh",
		LowPolyMeshes.lathe("bba_torso", [
			Vector3(0.76, 0.0, 0.78),
			Vector3(0.56, 1.05, 0.92),
			Vector3(0.72, 1.92, 1.06),
			Vector3(0.44, 2.38, 1.08),
		], 8),
		bark_mat, Vector3.ZERO
	)
	body_mi.name = "BodyMesh"

	# Jade chestplate, wooden mask, and sweeping antlers with spore blossoms
	LowPolyMeshes.add_detail(
		vis, "JadeArmor",
		LowPolyMeshes.shield("bba_armor", 1.18, 1.24, 0.24),
		jade_mat, Vector3(0.0, 1.56, -0.50)
	)
	LowPolyMeshes.add_detail(
		vis, "Head",
		LowPolyMeshes.beveled_block("bba_head", Vector3(0.68, 0.78, 0.64), 0.10),
		bark_mat, Vector3(0.0, 2.66, 0.0)
	)
	LowPolyMeshes.add_detail(
		vis, "MaskEyes",
		LowPolyMeshes.beveled_block("bba_eyes", Vector3(0.46, 0.12, 0.12), 0.02),
		spore_mat, Vector3(0.0, 2.70, -0.34)
	)

	_blossom_crown = Node3D.new()
	_blossom_crown.name = "BlossomCrown"
	_blossom_crown.position = Vector3(0.0, 2.95, 0.0)
	vis.add_child(_blossom_crown)
	for sx in [-1.0, 1.0]:
		LowPolyMeshes.add_detail(
			_blossom_crown, "AntlerMain_%s" % ("L" if sx < 0.0 else "R"),
			LowPolyMeshes.curved_horn("bba_antler", 1.18, 0.12, 0.025, Vector3(sx * 0.56, 0.34, -0.10), 5, 5),
			bark_mat, Vector3(sx * 0.28, -0.08, 0.0)
		)
		LowPolyMeshes.add_detail(
			_blossom_crown, "Blossom_%s" % ("L" if sx < 0.0 else "R"),
			LowPolyMeshes.crystal("bba_blossom", 0.20, 0.42, 6),
			spore_mat, Vector3(sx * 0.80, 0.82, -0.06)
		)
		LowPolyMeshes.add_detail(
			vis, "Pauldron_%s" % ("L" if sx < 0.0 else "R"),
			LowPolyMeshes.pauldron("bba_paul", 0.62, 0.48, 0.62, 0.10),
			jade_mat, Vector3(sx * 0.90, 2.08, 0.0), Vector3(0.0, 180.0 if sx > 0.0 else 0.0, sx * -14.0)
		)

	_staff_pivot = Node3D.new()
	_staff_pivot.name = "StaffPivot"
	_staff_pivot.position = Vector3(0.86, 1.65, -0.25)
	vis.add_child(_staff_pivot)
	LowPolyMeshes.add_detail(
		_staff_pivot, "StaffShaft",
		LowPolyMeshes.lathe("bba_shaft", [Vector3(0.06, -0.5, 0.84), Vector3(0.06, 1.55, 1.04)], 6),
		bark_mat, Vector3.ZERO, Vector3(72.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		_staff_pivot, "StaffSpore",
		LowPolyMeshes.crystal("bba_ssp", 0.22, 0.48, 6),
		spore_mat, Vector3(0.0, 0.44, -1.42), Vector3(72.0, 0.0, 0.0)
	)

	_telegraph_mat = LowPolyMeshes.make_mat(
		Color(0.32, 0.96, 0.42, 0.44), 0.0, 0.3, Color(0.24, 0.92, 0.34, 1.0), 2.0, true
	)
	var t_cyl: CylinderMesh = CylinderMesh.new()
	t_cyl.top_radius = 4.7
	t_cyl.bottom_radius = 4.7
	t_cyl.height = 0.08
	t_cyl.material = _telegraph_mat
	_telegraph_ring = MeshInstance3D.new()
	_telegraph_ring.mesh = t_cyl
	_telegraph_ring.position = Vector3(0.0, 0.06, 0.0)
	_telegraph_ring.visible = false
	vis.add_child(_telegraph_ring)

	var s_cyl: CylinderMesh = CylinderMesh.new()
	s_cyl.top_radius = 4.8
	s_cyl.bottom_radius = 4.8
	s_cyl.height = 0.28
	s_cyl.material = LowPolyMeshes.make_mat(
		Color(0.46, 1.0, 0.48, 0.80), 0.0, 0.2, Color(0.30, 0.96, 0.38, 1.0), 3.2, true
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
	_slam_hitbox.damage_type = "poison"
	_slam_hitbox.status_duration = 3.2
	_slam_hitbox.status_tick_damage = 6
	var sshape: CollisionShape3D = CollisionShape3D.new()
	var scyl: CylinderShape3D = CylinderShape3D.new()
	scyl.radius = 4.7
	scyl.height = 1.5
	sshape.shape = scyl
	_slam_hitbox.add_child(sshape)
	vis.add_child(_slam_hitbox)

	_aura_light = OmniLight3D.new()
	_aura_light.light_color = Color(0.38, 0.98, 0.46, 1.0)
	_aura_light.light_energy = 2.8
	_aura_light.omni_range = 9.2
	_aura_light.position = Vector3(0.0, 2.2, 0.0)
	vis.add_child(_aura_light)

	var lbl: Label3D = Label3D.new()
	lbl.name = "HpLabel"
	lbl.visible = false
	lbl.position = Vector3(0.0, 4.1, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.text = enemy_name
	add_child(lbl)

	var hc: HealthComponent = HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = 540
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
	hcap.radius = 1.06
	hcap.height = 2.95
	hshape.shape = hcap
	hshape.position = Vector3(0.0, 1.48, 0.0)
	hb.add_child(hshape)
	add_child(hb)


func _on_enemy_ready() -> void:
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)


func _on_difficulty_scaled(damage_mult: float) -> void:
	slam_damage = maxi(1, int(round(slam_damage * damage_mult)))
	thorn_damage = maxi(1, int(round(thorn_damage * damage_mult)))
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
	GameState.request_camera_shake(0.68, 0.52)
	super._on_died(source_id)


func _enter_phase_two() -> void:
	phase = 2
	_shockwave_mesh.visible = false
	_slam_hitbox.deactivate()
	_telegraph_ring.visible = false
	_state = State.PHASE_SHIFT
	_state_timer = 1.05
	health.external_invulnerable = true
	move_speed *= 1.18
	if _aura_light:
		_aura_light.light_color = Color(0.56, 1.0, 0.28, 1.0)
		_aura_light.light_energy = 4.4
	GameState.request_camera_shake(0.60, 0.68)
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)
	GameState.log_event("%s awakens the ancient briars! Toxic petals burst forth!" % enemy_name)
	phase_changed.emit(2)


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

	_spawned_pods = _spawned_pods.filter(func(n): return is_instance_valid(n))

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
			var steer: Vector3 = compute_avoidance_direction(dir, delta, 3.0, 0.88)
			_face_direction(steer, delta)
			velocity.x = steer.x * move_speed * spd_mult
			velocity.z = steer.z * move_speed * spd_mult
			_decision_cooldown -= delta * spd_mult * tempo
			if _decision_cooldown <= 0.0:
				_attack_counter += 1
				if dist < 4.8 and _attack_counter % 2 == 0:
					_state = State.SLAM_WINDUP
					_state_timer = 0.88
					_telegraph_ring.visible = false
				elif _spawned_pods.size() < 2 and _attack_counter % 4 == 2:
					_state = State.SUMMON_POD
					_state_timer = 0.75
				elif phase >= 2 and _attack_counter % 3 == 0:
					_state = State.NOVA_CHARGE
					_state_timer = 0.68
					_telegraph_ring.visible = false
				else:
					_state = State.THORN_CHARGE
					_state_timer = 0.56
		State.THORN_CHARGE:
			velocity.x = 0.0
			velocity.z = 0.0
			_face_direction(dir, delta)
			_state_timer -= delta * spd_mult * tempo
			if _state_timer <= 0.0:
				_fire_thorn_volley(dir)
				_start_recover(0.66)
		State.SUMMON_POD:
			velocity.x = 0.0
			velocity.z = 0.0
			_state_timer -= delta * spd_mult
			if _state_timer <= 0.0:
				_summon_briar_pod()
				_start_recover(0.75)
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
				GameState.request_camera_shake(0.50, 0.30)
				SoundManager.play_sfx_at("boss_slam", global_position, 1.0, 0.88, 0.05)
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
			var t: float = 1.0 - clampf(_state_timer / 0.68, 0.0, 1.0)
			_telegraph_ring.scale = Vector3(lerpf(0.25, 0.72, t), 1.0, lerpf(0.25, 0.72, t))
			if _state_timer <= 0.0:
				_telegraph_ring.visible = false
				_fire_petal_nova()
				_start_recover(0.82)
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
			_state_timer -= delta * spd_mult * tempo
			if _state_timer <= 0.0:
				_state = State.CHASE
				_decision_cooldown = 0.68 if phase >= 2 else 0.92


func _start_recover(dur: float) -> void:
	_state = State.RECOVER
	_state_timer = dur


func _fire_thorn_volley(dir: Vector3) -> void:
	var count: int = 6 if phase >= 2 else 4
	SoundManager.play_enemy_cast("poison", global_position, true)
	for i in range(count):
		var off: float = float(i) - float(count - 1) * 0.5
		_spawn_thorn(dir.rotated(Vector3.UP, off * 0.14))


func _fire_petal_nova() -> void:
	var count: int = 10
	SoundManager.play_enemy_cast("poison", global_position, true)
	for i in range(count):
		var ang: float = (TAU / float(count)) * float(i)
		_spawn_thorn(Vector3(cos(ang), 0.0, sin(ang)))


func _spawn_thorn(dir: Vector3) -> void:
	if projectile_scene == null or get_tree().current_scene == null:
		return
	var p: Projectile = projectile_scene.instantiate() as Projectile
	get_tree().current_scene.add_child(p)
	p.global_position = global_position + Vector3(0.0, 1.5, 0.0) + dir.normalized() * 1.15
	p.setup(dir, "enemy", 0, thorn_damage, {
		"id": "poison",
		"speed": 14.5,
		"lifetime": 2.4,
		"poison_duration": 3.2,
		"poison_dps": 5,
		"color": Color(0.42, 1.0, 0.44, 1.0),
	})


func _summon_briar_pod() -> void:
	if nest_scene == null or get_parent() == null:
		return
	var pod = nest_scene.instantiate()
	if pod is SpiderNest:
		pod.nest_variant = "poison"
	get_parent().add_child(pod)
	var ang: float = randf() * TAU
	pod.global_position = global_position + Vector3(cos(ang) * 4.2, 0.0, sin(ang) * 4.2)
	_spawned_pods.append(pod)
	SoundManager.play_sfx_at("cast_poison", pod.global_position, 0.85, 0.84, 0.05)
	spawner_spawned.emit(pod)
