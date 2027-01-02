class_name BossForgeTitan
extends EnemyBase
## Final Boss of Obsidian Crucible: "Ignis, the Forge Titan".
## Colossal basalt-and-magma juggernaut with Forge Hammer Cleave,
## Molten Slag Barrage, Seismic Magma Slam, and Phase 2 Lava Nova!

signal phase_changed(new_phase: int)

enum State {
	CHASE,
	CLEAVE_WINDUP,
	CLEAVE_STRIKE,
	BARRAGE_CHARGE,
	SLAM_WINDUP,
	SLAM_STRIKE,
	NOVA_CHARGE,
	PHASE_SHIFT,
	RECOVER,
}

@export var cleave_damage: int = 26
@export var slam_damage: int = 32
@export var slag_damage: int = 18
@export var phase2_hp_ratio: float = 0.55
@export var projectile_scene: PackedScene = preload("res://scenes/combat/projectile.tscn")

var phase: int = 1
var _state: State = State.CHASE
var _state_timer: float = 0.0
var _decision_cooldown: float = 1.0
var _attack_counter: int = 0
var _lunge_dir: Vector3 = Vector3.FORWARD

var _weapon_pivot: Node3D
var _furnace_core: MeshInstance3D
var _cleave_hitbox: HitboxComponent
var _slam_hitbox: HitboxComponent
var _cleave_mesh: MeshInstance3D
var _telegraph_ring: MeshInstance3D
var _shockwave_mesh: MeshInstance3D
var _telegraph_mat: StandardMaterial3D
var _aura_light: OmniLight3D


func _init() -> void:
	enemy_name = "Ignis, the Forge Titan"
	trophy_category = "boss_forge_titan"
	element_type = "fire"
	is_boss = true
	show_hp_label = false
	move_speed = 3.4
	xp_reward = 360
	knockback_resistance = 0.12
	collision_layer = 4
	collision_mask = 7

	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.96
	cap.height = 2.85
	col.shape = cap
	col.position = Vector3(0.0, 1.42, 0.0)
	add_child(col)

	var vis: Node3D = Node3D.new()
	vis.name = "Visual"
	add_child(vis)

	var basalt_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.14, 0.12, 0.13, 1.0), 0.35, 0.72)
	var iron_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.28, 0.24, 0.24, 1.0), 0.78, 0.36)
	var magma_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.56, 0.16, 1.0), 0.1, 0.22, Color(1.0, 0.38, 0.08, 1.0), 3.4
	)

	var body_mi: MeshInstance3D = LowPolyMeshes.add_detail(
		vis, "BodyMesh",
		LowPolyMeshes.beveled_block("bft_torso", Vector3(1.68, 1.56, 1.12), 0.14, Vector2(1.06, 1.0), Vector2(0.84, 0.90)),
		basalt_mat, Vector3(0.0, 1.62, 0.0)
	)
	body_mi.name = "BodyMesh"

	# Glowing chest furnace core
	_furnace_core = LowPolyMeshes.add_detail(
		vis, "FurnaceCore",
		LowPolyMeshes.crystal("bft_core", 0.34, 0.72, 6),
		magma_mat, Vector3(0.0, 1.68, -0.58)
	)

	# Heavy legs, horned anvil helm & shoulder pauldrons
	for sx in [-1.0, 1.0]:
		LowPolyMeshes.add_detail(
			vis, "Leg_%s" % ("L" if sx < 0.0 else "R"),
			LowPolyMeshes.beveled_block("bft_leg", Vector3(0.50, 0.92, 0.56), 0.06),
			iron_mat, Vector3(sx * 0.48, 0.46, 0.0)
		)
		LowPolyMeshes.add_detail(
			vis, "Pauldron_%s" % ("L" if sx < 0.0 else "R"),
			LowPolyMeshes.pauldron("bft_paul", 0.72, 0.56, 0.72, 0.12),
			iron_mat, Vector3(sx * 1.08, 2.22, 0.0), Vector3(0.0, 180.0 if sx > 0.0 else 0.0, sx * -14.0)
		)
		LowPolyMeshes.add_detail(
			vis, "Horn_%s" % ("L" if sx < 0.0 else "R"),
			LowPolyMeshes.curved_horn("bft_horn", 0.72, 0.12, 0.025, Vector3(sx * 0.24, 0.26, -0.06), 4, 5),
			magma_mat, Vector3(sx * 0.34, 2.74, 0.0)
		)

	LowPolyMeshes.add_detail(
		vis, "Helm",
		LowPolyMeshes.beveled_block("bft_helm", Vector3(0.76, 0.68, 0.74), 0.10),
		iron_mat, Vector3(0.0, 2.66, 0.0)
	)
	LowPolyMeshes.add_detail(
		vis, "Visor",
		LowPolyMeshes.beveled_block("bft_visor", Vector3(0.54, 0.14, 0.12), 0.02),
		magma_mat, Vector3(0.0, 2.66, -0.38)
	)

	# Giant twin-headed blazing Forge Hammer
	_weapon_pivot = Node3D.new()
	_weapon_pivot.name = "WeaponPivot"
	_weapon_pivot.position = Vector3(0.95, 1.75, 0.0)
	vis.add_child(_weapon_pivot)
	LowPolyMeshes.add_detail(
		_weapon_pivot, "Handle",
		LowPolyMeshes.lathe("bft_hhandle", [Vector3(0.08, -0.35, 0.85), Vector3(0.08, 2.15, 1.04)], 6),
		iron_mat, Vector3(0.0, 0.0, -0.25), Vector3(-90.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		_weapon_pivot, "HammerHead",
		LowPolyMeshes.beveled_block("bft_hhead", Vector3(1.12, 0.62, 0.68), 0.08),
		basalt_mat, Vector3(0.0, 0.0, -2.25)
	)
	LowPolyMeshes.add_detail(
		_weapon_pivot, "HammerCore",
		LowPolyMeshes.beveled_block("bft_hcore", Vector3(1.18, 0.24, 0.34), 0.03),
		magma_mat, Vector3(0.0, 0.0, -2.25)
	)

	var cleave_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.44, 0.12, 0.66), 0.0, 0.2, Color(1.0, 0.32, 0.08, 1.0), 2.8, true
	)
	_cleave_mesh = LowPolyMeshes.add_detail(
		vis, "CleaveMesh",
		LowPolyMeshes.beveled_block("bft_cleave", Vector3(3.4, 0.16, 2.4), 0.02),
		cleave_mat, Vector3(0.0, 1.2, -2.0)
	)
	_cleave_mesh.visible = false

	_cleave_hitbox = HitboxComponent.new()
	_cleave_hitbox.name = "CleaveHitbox"
	_cleave_hitbox.position = Vector3(0.0, 1.2, -2.05)
	_cleave_hitbox.collision_layer = 0
	_cleave_hitbox.collision_mask = 2
	_cleave_hitbox.damage = cleave_damage
	_cleave_hitbox.knockback_force = 11.5
	_cleave_hitbox.team = "enemy"
	_cleave_hitbox.owner_id = 0
	_cleave_hitbox.damage_type = "fire"
	_cleave_hitbox.status_duration = 3.0
	_cleave_hitbox.status_tick_damage = 5
	var cshape: CollisionShape3D = CollisionShape3D.new()
	var cbox: BoxShape3D = BoxShape3D.new()
	cbox.size = Vector3(3.5, 1.5, 2.45)
	cshape.shape = cbox
	_cleave_hitbox.add_child(cshape)
	vis.add_child(_cleave_hitbox)

	_telegraph_mat = LowPolyMeshes.make_mat(
		Color(1.0, 0.38, 0.10, 0.46), 0.0, 0.3, Color(1.0, 0.28, 0.06, 1.0), 2.2, true
	)
	var t_cyl: CylinderMesh = CylinderMesh.new()
	t_cyl.top_radius = 4.9
	t_cyl.bottom_radius = 4.9
	t_cyl.height = 0.08
	t_cyl.material = _telegraph_mat
	_telegraph_ring = MeshInstance3D.new()
	_telegraph_ring.mesh = t_cyl
	_telegraph_ring.position = Vector3(0.0, 0.06, 0.0)
	_telegraph_ring.visible = false
	vis.add_child(_telegraph_ring)

	var s_cyl: CylinderMesh = CylinderMesh.new()
	s_cyl.top_radius = 5.0
	s_cyl.bottom_radius = 5.0
	s_cyl.height = 0.30
	s_cyl.material = LowPolyMeshes.make_mat(
		Color(1.0, 0.66, 0.18, 0.82), 0.0, 0.2, Color(1.0, 0.44, 0.08, 1.0), 3.4, true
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
	_slam_hitbox.knockback_force = 12.0
	_slam_hitbox.team = "enemy"
	_slam_hitbox.owner_id = 0
	_slam_hitbox.damage_type = "fire"
	_slam_hitbox.status_duration = 3.0
	_slam_hitbox.status_tick_damage = 6
	var sshape: CollisionShape3D = CollisionShape3D.new()
	var scyl: CylinderShape3D = CylinderShape3D.new()
	scyl.radius = 4.9
	scyl.height = 1.5
	sshape.shape = scyl
	_slam_hitbox.add_child(sshape)
	vis.add_child(_slam_hitbox)

	_aura_light = OmniLight3D.new()
	_aura_light.light_color = Color(1.0, 0.46, 0.14, 1.0)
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
	hcap.radius = 1.12
	hcap.height = 2.95
	hshape.shape = hcap
	hshape.position = Vector3(0.0, 1.48, 0.0)
	hb.add_child(hshape)
	add_child(hb)


func _on_enemy_ready() -> void:
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)


func _on_difficulty_scaled(damage_mult: float) -> void:
	cleave_damage = maxi(1, int(round(cleave_damage * damage_mult)))
	slam_damage = maxi(1, int(round(slam_damage * damage_mult)))
	slag_damage = maxi(1, int(round(slag_damage * damage_mult)))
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
	GameState.request_camera_shake(0.7, 0.55)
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
	move_speed *= 1.22
	if _aura_light:
		_aura_light.light_color = Color(1.0, 0.24, 0.08, 1.0)
		_aura_light.light_energy = 4.6
	GameState.request_camera_shake(0.65, 0.72)
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)
	GameState.log_event("%s ignites the crucible! Molten obelisks shift!" % enemy_name)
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
			_furnace_core.scale = Vector3.ONE * (1.25 + sin(_state_timer * 24.0) * 0.22)
			if _state_timer <= 0.0:
				health.external_invulnerable = false
				_furnace_core.scale = Vector3.ONE
				_state = State.NOVA_CHARGE
				_state_timer = 0.70
				_telegraph_ring.visible = false
		State.CHASE:
			var steer: Vector3 = compute_avoidance_direction(dir, delta, 3.2, 0.92)
			_face_direction(steer, delta)
			velocity.x = steer.x * move_speed * spd_mult
			velocity.z = steer.z * move_speed * spd_mult
			_weapon_pivot.rotation = _weapon_pivot.rotation.lerp(Vector3.ZERO, 8.0 * delta)
			_decision_cooldown -= delta * spd_mult * tempo
			if _decision_cooldown <= 0.0:
				_attack_counter += 1
				if dist < 4.8 and _attack_counter % 2 == 0:
					_state = State.SLAM_WINDUP
					_state_timer = 0.90
					_telegraph_ring.visible = false
				elif dist < 5.6:
					_state = State.CLEAVE_WINDUP
					_state_timer = 0.54
				elif phase >= 2 and _attack_counter % 3 == 0:
					_state = State.NOVA_CHARGE
					_state_timer = 0.68
					_telegraph_ring.visible = false
				else:
					_state = State.BARRAGE_CHARGE
					_state_timer = 0.60
		State.CLEAVE_WINDUP:
			velocity.x = 0.0
			velocity.z = 0.0
			_face_direction(dir, delta * 0.85)
			_lunge_dir = _facing_dir
			_state_timer -= delta * spd_mult * tempo
			var t: float = 1.0 - clampf(_state_timer / 0.54, 0.0, 1.0)
			_weapon_pivot.rotation = Vector3(lerpf(0.0, 1.1, t), lerpf(0.0, -1.4, t), 0.3)
			if _state_timer <= 0.0:
				_state = State.CLEAVE_STRIKE
				_state_timer = 0.24
				_cleave_mesh.visible = false
				_cleave_hitbox.activate()
				SoundManager.play_sfx_at("swing_heavy", global_position, 1.0, 0.72, 0.05)
		State.CLEAVE_STRIKE:
			_state_timer -= delta
			velocity.x = _lunge_dir.x * (12.5 if phase >= 2 else 10.0) * spd_mult
			velocity.z = _lunge_dir.z * (12.5 if phase >= 2 else 10.0) * spd_mult
			var t: float = 1.0 - clampf(_state_timer / 0.24, 0.0, 1.0)
			_weapon_pivot.rotation = Vector3(lerpf(1.1, -0.35, t), lerpf(-1.4, 1.45, t), 0.3)
			if _state_timer <= 0.0:
				_cleave_mesh.visible = false
				_cleave_hitbox.deactivate()
				_start_recover(0.58)
		State.BARRAGE_CHARGE:
			velocity.x = 0.0
			velocity.z = 0.0
			_face_direction(dir, delta)
			_state_timer -= delta * spd_mult * tempo
			_furnace_core.scale = Vector3.ONE * (1.0 + (1.0 - clampf(_state_timer / 0.60, 0.0, 1.0)) * 0.65)
			if _state_timer <= 0.0:
				_furnace_core.scale = Vector3.ONE
				_fire_slag_barrage(dir)
				_start_recover(0.70)
		State.SLAM_WINDUP:
			velocity.x = 0.0
			velocity.z = 0.0
			_state_timer -= delta * spd_mult * tempo
			var t: float = 1.0 - clampf(_state_timer / 0.90, 0.0, 1.0)
			_weapon_pivot.rotation = Vector3(lerpf(0.0, 1.65, t), 0.0, 0.0)
			_telegraph_ring.scale = Vector3(lerpf(0.3, 1.0, t), 1.0, lerpf(0.3, 1.0, t))
			if _state_timer <= 0.0:
				_state = State.SLAM_STRIKE
				_state_timer = 0.22
				_telegraph_ring.visible = false
				_shockwave_mesh.visible = false
				_shockwave_mesh.scale = Vector3(0.4, 1.0, 0.4)
				_slam_hitbox.activate()
				GameState.request_camera_shake(0.56, 0.34)
				SoundManager.play_sfx_at("boss_slam", global_position, 1.0, 0.80, 0.05)
		State.SLAM_STRIKE:
			_state_timer -= delta
			var t: float = 1.0 - clampf(_state_timer / 0.22, 0.0, 1.0)
			_weapon_pivot.rotation = Vector3(lerpf(1.65, -0.5, t), 0.0, 0.0)
			_shockwave_mesh.scale = Vector3(lerpf(0.4, 1.12, t), 1.0, lerpf(0.4, 1.12, t))
			if _state_timer <= 0.0:
				_shockwave_mesh.visible = false
				_slam_hitbox.deactivate()
				_start_recover(0.76)
		State.NOVA_CHARGE:
			velocity.x = 0.0
			velocity.z = 0.0
			_state_timer -= delta * spd_mult
			var t: float = 1.0 - clampf(_state_timer / 0.68, 0.0, 1.0)
			_telegraph_ring.scale = Vector3(lerpf(0.25, 0.72, t), 1.0, lerpf(0.25, 0.72, t))
			if _state_timer <= 0.0:
				_telegraph_ring.visible = false
				_fire_lava_nova()
				_start_recover(0.84)
		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
			_state_timer -= delta * spd_mult * tempo
			if _state_timer <= 0.0:
				_state = State.CHASE
				_decision_cooldown = 0.65 if phase >= 2 else 0.92


func _start_recover(dur: float) -> void:
	_state = State.RECOVER
	_state_timer = dur


func _fire_slag_barrage(dir: Vector3) -> void:
	var count: int = 5 if phase >= 2 else 3
	SoundManager.play_enemy_cast("fire", global_position, true)
	for i in range(count):
		var off: float = float(i) - float(count - 1) * 0.5
		_spawn_fireball(dir.rotated(Vector3.UP, off * 0.19))


func _fire_lava_nova() -> void:
	SoundManager.play_enemy_cast("fire", global_position, true)
	for i in range(8):
		var ang: float = (TAU / 8.0) * float(i)
		_spawn_fireball(Vector3(cos(ang), 0.0, sin(ang)))


func _spawn_fireball(dir: Vector3) -> void:
	if projectile_scene == null or get_tree().current_scene == null:
		return
	var p: Projectile = projectile_scene.instantiate() as Projectile
	get_tree().current_scene.add_child(p)
	p.global_position = global_position + Vector3(0.0, 1.55, 0.0) + dir.normalized() * 1.2
	p.setup(dir, "enemy", 0, slag_damage, {
		"id": "fire",
		"speed": 13.5,
		"lifetime": 2.4,
		"splash_radius": 2.0,
		"burn_duration": 3.0,
		"burn_dps": 5,
		"color": Color(1.0, 0.44, 0.14, 1.0),
	})
