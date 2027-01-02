class_name BossSkeleton
extends EnemyBase
## Act III Boss ("Lord Marrow, Bone Colossus"): Towering giant skeleton warlord.
## Phase 1: Colossal Axe Cleave, Bone-Shatter Quake (+ radial frost shards), and Raise Ossuary Guard.
## Phase 2 (<55% HP): Enrages with blazing soulfire, raises bone pillars, and adds Whirlwind Bone Storm.

signal phase_changed(new_phase: int)
signal minion_spawned(enemy: EnemyBase)

const RUSHER_SCENE: PackedScene = preload("res://scenes/enemies/rusher_enemy.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/combat/projectile.tscn")

enum State {
	CHASE,
	CLEAVE_WINDUP,
	CLEAVE_STRIKE,
	QUAKE_WINDUP,
	QUAKE_STRIKE,
	SUMMON_CAST,
	WHIRLWIND_CHARGE,
	WHIRLWIND_SPIN,
	PHASE_SHIFT,
	RECOVER,
}

@export var cleave_damage: int = 24
@export var quake_damage: int = 30
@export var shard_damage: int = 16
@export var phase2_hp_ratio: float = 0.55

@onready var weapon_pivot: Node3D = $Visual/WeaponPivot
@onready var cleave_mesh: MeshInstance3D = $Visual/CleaveMesh
@onready var cleave_hitbox: HitboxComponent = $Visual/CleaveHitbox
@onready var slam_hitbox: HitboxComponent = $Visual/SlamHitbox
@onready var telegraph_ring: MeshInstance3D = $Visual/TelegraphRing
@onready var shockwave_mesh: MeshInstance3D = $Visual/ShockwaveMesh
@onready var soul_core: MeshInstance3D = $Visual/SoulCore
@onready var aura_light: OmniLight3D = $Visual/AuraLight
@onready var shard_muzzle: Marker3D = $Visual/ShardMuzzle

var phase: int = 1
var _state: State = State.CHASE
var _state_timer: float = 0.0
var _decision_cooldown: float = 0.95
var _attack_counter: int = 0
var _lunge_dir: Vector3 = Vector3.FORWARD
var _telegraph_mat: StandardMaterial3D
var _core_mat: StandardMaterial3D
var _whirl_shot_accum: float = 0.0
var _spawned_guards: Array = []
var _diff_hp_mult: float = 1.0
var _diff_dmg_mult: float = 1.0
var _diff_spd_mult: float = 1.0


func _apply_variant_config() -> void:
	is_boss = true
	trophy_category = "boss_skeleton"
	element_type = "frost"


func _upgrade_visual_model() -> void:
	if visual == null:
		return

	var bone_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.86, 0.82, 0.72, 1.0), 0.08, 0.72)
	var dark_bone_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.62, 0.58, 0.50, 1.0), 0.10, 0.78)
	var iron_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.18, 0.20, 0.26, 1.0), 0.68, 0.36)
	var cape_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.14, 0.22, 0.34, 1.0), 0.06, 0.88)
	var soul_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.46, 0.92, 1.0, 1.0), 0.10, 0.20,
		Color(0.32, 0.84, 1.0, 1.0), 3.4
	)

	# 1. Ribcage torso + spine (BodyMesh receives hit-flash)
	if body_mesh:
		LowPolyMeshes.swap_mesh(
			body_mesh,
			LowPolyMeshes.beveled_block("boss_skel_spine", Vector3(0.46, 1.48, 0.42), 0.08),
			bone_mat.duplicate()
		)
		body_mesh.position = Vector3(0.0, 2.08, 0.05)

		# Sculpted curved ribs wrapping around the glowing soulfire core
		var rib_mesh: ArrayMesh = LowPolyMeshes.beveled_block("boss_skel_rib", Vector3(1.52, 0.14, 0.82), 0.04, Vector2(0.92, 0.85), Vector2(0.96, 0.90))
		for i in range(4):
			var y_r: float = -0.45 + float(i) * 0.28
			var scale_w: float = 1.0 - absf(float(i) - 1.5) * 0.10
			LowPolyMeshes.add_detail(body_mesh, "Rib_%d" % i, rib_mesh, bone_mat, Vector3(0.0, y_r, -0.08), Vector3.ZERO, Vector3(scale_w, 1.0, 1.0))

		# Pelvis & bone belt
		LowPolyMeshes.add_detail(
			body_mesh, "Pelvis",
			LowPolyMeshes.beveled_block("boss_skel_pelvis", Vector3(1.18, 0.36, 0.62), 0.08, Vector2(0.84, 0.86), Vector2(1.06, 1.0)),
			dark_bone_mat, Vector3(0.0, -0.78, -0.02)
		)

		# Heavy iron pauldrons with bone spikes
		var pauld_mesh: ArrayMesh = LowPolyMeshes.pauldron("boss_skel_pauld", 0.72, 0.62, 0.78)
		LowPolyMeshes.add_detail(body_mesh, "PauldronL", pauld_mesh, iron_mat, Vector3(-1.05, 0.62, -0.04), Vector3(0.0, 0.0, 18.0))
		LowPolyMeshes.add_detail(body_mesh, "PauldronR", pauld_mesh, iron_mat, Vector3(1.05, 0.62, -0.04), Vector3(0.0, 180.0, -18.0))
		var spike_mesh: ArrayMesh = LowPolyMeshes.crystal("boss_skel_spike", 0.12, 0.56, 4)
		LowPolyMeshes.add_detail(body_mesh, "SpikeL", spike_mesh, bone_mat, Vector3(-1.26, 0.98, -0.04), Vector3(0.0, 0.0, 26.0))
		LowPolyMeshes.add_detail(body_mesh, "SpikeR", spike_mesh, bone_mat, Vector3(1.26, 0.98, -0.04), Vector3(0.0, 0.0, -26.0))

	# 2. Colossal Horned Skull + Blazing Cyan Eye Sockets + Iron Crown
	var skull: MeshInstance3D = LowPolyMeshes.add_detail(
		visual, "ColossusSkull",
		LowPolyMeshes.beveled_block("boss_skel_skull", Vector3(0.92, 0.92, 0.96), 0.16, Vector2(0.88, 0.92), Vector2(0.76, 0.80)),
		bone_mat, Vector3(0.0, 3.22, -0.08)
	)
	if skull:
		LowPolyMeshes.add_detail(skull, "Jaw", LowPolyMeshes.beveled_block("boss_skel_jaw", Vector3(0.58, 0.34, 0.62), 0.06), dark_bone_mat, Vector3(0.0, -0.46, -0.14))
		LowPolyMeshes.add_detail(skull, "EyeL", LowPolyMeshes.crystal("bskel_eye", 0.12, 0.24, 4), soul_mat, Vector3(-0.22, 0.04, -0.48))
		LowPolyMeshes.add_detail(skull, "EyeR", LowPolyMeshes.crystal("bskel_eye", 0.12, 0.24, 4), soul_mat, Vector3(0.22, 0.04, -0.48))
		LowPolyMeshes.add_detail(skull, "CrownRing", LowPolyMeshes.beveled_block("bskel_crown", Vector3(0.98, 0.20, 1.00), 0.04), iron_mat, Vector3(0.0, 0.44, 0.0))
		LowPolyMeshes.add_detail(skull, "HornL", LowPolyMeshes.curved_horn("bskel_horn_l", 0.96, 0.14, 0.025, Vector3(-0.34, 0.26, 0.08), 4, 5), dark_bone_mat, Vector3(-0.42, 0.36, 0.0), Vector3(0.0, 0.0, 26.0))
		LowPolyMeshes.add_detail(skull, "HornR", LowPolyMeshes.curved_horn("bskel_horn_r", 0.96, 0.14, 0.025, Vector3(0.34, 0.26, 0.08), 4, 5), dark_bone_mat, Vector3(0.42, 0.36, 0.0), Vector3(0.0, 0.0, -26.0))

	# 3. Articulated Skeletal Legs (picked up by EnemyBase._leg_pivot_l / _leg_pivot_r!)
	var leg_mesh: ArrayMesh = LowPolyMeshes.lathe("boss_skel_leg", [
		Vector3(0.22, -1.25, 0.85),
		Vector3(0.15, -0.62, 0.95),
		Vector3(0.24, 0.0, 1.05),
	], 6)
	for side_sign in [-1.0, 1.0]:
		var lp: Node3D = Node3D.new()
		lp.name = "LegPivotL" if side_sign < 0.0 else "LegPivotR"
		lp.position = Vector3(side_sign * 0.42, 1.28, 0.0)
		visual.add_child(lp)
		LowPolyMeshes.add_detail(lp, "Femur", leg_mesh, bone_mat, Vector3.ZERO)
		LowPolyMeshes.add_detail(lp, "Greave", LowPolyMeshes.beveled_block("bskel_boot", Vector3(0.38, 0.42, 0.56), 0.06), iron_mat, Vector3(0.0, -1.08, -0.10))

	# 4. Tattered Ossuary Cape (picked up by EnemyBase._cape_pivot!)
	var cp: Node3D = Node3D.new()
	cp.name = "CapePivot"
	cp.position = Vector3(0.0, 2.75, 0.42)
	visual.add_child(cp)
	LowPolyMeshes.add_detail(cp, "CapeMesh", LowPolyMeshes.cape("bskel_cape", 1.55, 2.25, 0.14), cape_mat, Vector3.ZERO)

	# 5. Colossal Bone & Glacial Greataxe attached to WeaponPivot
	if weapon_pivot:
		var haft: ArrayMesh = LowPolyMeshes.lathe("bskel_haft", [
			Vector3(0.08, -0.8, 0.88),
			Vector3(0.10, 1.85, 1.00),
			Vector3(0.12, 2.25, 1.06),
		], 6)
		LowPolyMeshes.add_detail(weapon_pivot, "AxeHaft", haft, dark_bone_mat, Vector3(0.0, 0.0, -0.35), Vector3(72.0, 0.0, 0.0))
		var blade_mesh: ArrayMesh = LowPolyMeshes.beveled_block("bskel_axe_blade", Vector3(0.14, 1.15, 1.38), 0.04, Vector2(0.45, 0.86), Vector2(1.0, 1.12))
		LowPolyMeshes.add_detail(weapon_pivot, "AxeBladeL", blade_mesh, iron_mat, Vector3(0.0, 0.56, -2.05), Vector3(72.0, 0.0, 0.0))
		LowPolyMeshes.add_detail(weapon_pivot, "AxeEdge", LowPolyMeshes.crystal("bskel_axe_edge", 0.18, 1.22, 4), soul_mat, Vector3(0.0, 0.56, -2.52), Vector3(72.0, 0.0, 0.0))

	var frost_vfx: Node3D = ElementalVFX.attach_element_vfx(visual, "frost", 0.55, false, "BoneColossusVFX")
	if frost_vfx:
		frost_vfx.position = Vector3(0.0, 2.1, 0.0)
	BossRevampSkeleton.apply(self)


func _on_enemy_ready() -> void:
	cleave_hitbox.damage = cleave_damage
	cleave_hitbox.knockback_force = 11.0
	cleave_hitbox.team = "enemy"
	cleave_hitbox.owner_id = 0
	cleave_hitbox.damage_type = "frost"
	cleave_hitbox.status_duration = 2.8

	slam_hitbox.damage = quake_damage
	slam_hitbox.knockback_force = 13.5
	slam_hitbox.team = "enemy"
	slam_hitbox.owner_id = 0
	slam_hitbox.damage_type = "frost"
	slam_hitbox.status_duration = 3.2

	cleave_mesh.visible = false
	telegraph_ring.visible = false
	shockwave_mesh.visible = false
	_telegraph_mat = _duplicate_mesh_material(telegraph_ring)
	_core_mat = _duplicate_mesh_material(soul_core)

	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)


func apply_difficulty_scale(hp_mult: float, damage_mult: float, speed_mult: float = 1.0) -> void:
	_diff_hp_mult = hp_mult
	_diff_dmg_mult = damage_mult
	_diff_spd_mult = speed_mult
	super.apply_difficulty_scale(hp_mult, damage_mult, speed_mult)


func _on_difficulty_scaled(damage_mult: float) -> void:
	cleave_damage = maxi(1, int(round(cleave_damage * damage_mult)))
	quake_damage = maxi(1, int(round(quake_damage * damage_mult)))
	shard_damage = maxi(1, int(round(shard_damage * damage_mult)))
	if cleave_hitbox:
		cleave_hitbox.damage = cleave_damage
	if slam_hitbox:
		slam_hitbox.damage = quake_damage
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)


func _apply_idle_emission() -> void:
	if _body_material == null:
		return
	if phase >= 2:
		_body_material.emission_enabled = true
		_body_material.emission = Color(0.36, 0.86, 1.0)
		_body_material.emission_energy_multiplier = 0.65
	else:
		_body_material.emission_enabled = false


func _on_health_changed(current: int, max_hp: int) -> void:
	super._on_health_changed(current, max_hp)
	GameState.report_boss_health(enemy_name, current, max_hp, phase, not health.is_dead)
	if phase == 1 and not health.is_dead and float(current) <= float(max_hp) * phase2_hp_ratio:
		_enter_phase_two()


func _on_died(source_id: int) -> void:
	GameState.report_boss_health(enemy_name, 0, health.max_health, phase, false)
	GameState.request_camera_shake(0.7, 0.52)
	super._on_died(source_id)


func _enter_phase_two() -> void:
	phase = 2
	_deactivate_attack_nodes()
	_state = State.PHASE_SHIFT
	_state_timer = 1.05
	health.external_invulnerable = true
	move_speed *= 1.18
	if aura_light:
		aura_light.light_color = Color(0.45, 0.92, 1.0)
		aura_light.light_energy = 4.6
	if _core_mat:
		_core_mat.emission = Color(0.56, 0.96, 1.0)
		_core_mat.emission_energy_multiplier = 4.5
	_refresh_status_visual()
	GameState.request_camera_shake(0.62, 0.72)
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)
	GameState.log_event("%s ROARS WITH SOULFIRE! Bone monoliths shatter through the floor!" % enemy_name)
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

	match _state:
		State.PHASE_SHIFT:
			velocity.x = 0.0
			velocity.z = 0.0
			_state_timer -= delta
			weapon_pivot.rotation = weapon_pivot.rotation.lerp(Vector3(1.5, 0.0, 0.0), 8.0 * delta)
			soul_core.scale = Vector3.ONE * (1.2 + sin(_state_timer * 24.0) * 0.25)
			if _state_timer <= 0.0:
				health.external_invulnerable = false
				soul_core.scale = Vector3.ONE
				_raise_skeletal_guards()
				_start_whirlwind_charge(dir)

		State.CHASE:
			var steer: Vector3 = compute_avoidance_direction(dir, delta, 3.2, 0.95)
			_face_direction(steer, delta)
			weapon_pivot.rotation = weapon_pivot.rotation.lerp(Vector3.ZERO, 8.0 * delta)
			velocity.x = steer.x * move_speed * spd_mult
			velocity.z = steer.z * move_speed * spd_mult

			_decision_cooldown -= delta * spd_mult * tempo
			if _decision_cooldown <= 0.0:
				_pick_next_attack(dist, dir)

		State.CLEAVE_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
			_face_direction(dir, delta * 0.85)
			_lunge_dir = _facing_dir
			_state_timer -= delta * spd_mult * tempo
			var t: float = 1.0 - clampf(_state_timer / 0.58, 0.0, 1.0)
			weapon_pivot.rotation = Vector3(lerpf(0.0, 1.1, t), lerpf(0.0, -1.4, t), lerpf(0.0, -1.11, t))
			if _state_timer <= 0.0:
				_state = State.CLEAVE_STRIKE
				_state_timer = 0.26
				cleave_mesh.visible = false
				cleave_hitbox.activate()
				SoundManager.play_sfx_at("swing_heavy", global_position, 1.0, 0.78, 0.05)

		State.CLEAVE_STRIKE:
			_state_timer -= delta
			velocity.x = _lunge_dir.x * 11.5 * spd_mult
			velocity.z = _lunge_dir.z * 11.5 * spd_mult
			var t: float = 1.0 - clampf(_state_timer / 0.26, 0.0, 1.0)
			weapon_pivot.rotation = Vector3(lerpf(1.1, -0.35, t), lerpf(-1.4, 1.5, t), -1.11)
			if _state_timer <= 0.0:
				cleave_mesh.visible = false
				cleave_hitbox.deactivate()
				_start_recover(0.58)

		State.QUAKE_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
			_state_timer -= delta * spd_mult * tempo
			var t: float = 1.0 - clampf(_state_timer / 0.90, 0.0, 1.0)
			weapon_pivot.rotation = Vector3(lerpf(0.0, 1.75, t), 0.0, 0.0)
			telegraph_ring.scale = Vector3(lerpf(0.3, 1.0, t), 1.0, lerpf(0.3, 1.0, t))
			if _telegraph_mat:
				_telegraph_mat.albedo_color = Color(0.42, 0.88, 1.0, 0.36 + t * 0.42)
				_telegraph_mat.emission_energy_multiplier = 1.6 + t * 2.6
			if _state_timer <= 0.0:
				_state = State.QUAKE_STRIKE
				_state_timer = 0.22
				telegraph_ring.visible = false
				shockwave_mesh.visible = false
				shockwave_mesh.scale = Vector3(0.45, 1.0, 0.45)
				slam_hitbox.activate()
				GameState.request_camera_shake(0.56, 0.34)
				SoundManager.play_sfx_at("boss_slam", global_position, 1.0, 0.88, 0.05)
				_fire_bone_shards(8 if phase >= 2 else 6)

		State.QUAKE_STRIKE:
			velocity.x = 0.0
			velocity.z = 0.0
			_state_timer -= delta
			var t: float = 1.0 - clampf(_state_timer / 0.22, 0.0, 1.0)
			weapon_pivot.rotation = Vector3(lerpf(1.75, -0.48, t), 0.0, 0.0)
			shockwave_mesh.scale = Vector3(lerpf(0.45, 1.14, t), 1.0, lerpf(0.45, 1.14, t))
			if _state_timer <= 0.0:
				shockwave_mesh.visible = false
				slam_hitbox.deactivate()
				_start_recover(0.75)

		State.SUMMON_CAST:
			velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
			_state_timer -= delta
			weapon_pivot.rotation = weapon_pivot.rotation.lerp(Vector3(1.5, 0.0, 0.0), 8.0 * delta)
			soul_core.scale = Vector3.ONE * (1.25 + sin(_state_timer * 20.0) * 0.2)
			if _state_timer <= 0.0:
				soul_core.scale = Vector3.ONE
				_raise_skeletal_guards()
				_start_recover(0.72)

		State.WHIRLWIND_CHARGE:
			velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
			_face_direction(dir, delta)
			_lunge_dir = _facing_dir
			_state_timer -= delta * spd_mult
			var t: float = 1.0 - clampf(_state_timer / 0.58, 0.0, 1.0)
			telegraph_ring.scale = Vector3(lerpf(0.25, 0.88, t), 1.0, lerpf(0.25, 0.88, t))
			if _state_timer <= 0.0:
				telegraph_ring.visible = false
				_state = State.WHIRLWIND_SPIN
				_state_timer = 1.45
				_whirl_shot_accum = 0.0
				cleave_mesh.visible = false
				cleave_hitbox.activate()
				SoundManager.play_sfx_at("swing_heavy", global_position, 0.94, 0.88, 0.05)

		State.WHIRLWIND_SPIN:
			_state_timer -= delta
			var chase_steer: Vector3 = compute_avoidance_direction(dir, delta, 2.8, 0.95)
			velocity.x = chase_steer.x * (move_speed * 1.42) * spd_mult
			velocity.z = chase_steer.z * (move_speed * 1.42) * spd_mult
			visual.rotation.y += delta * 12.5
			_whirl_shot_accum += delta
			if _whirl_shot_accum >= 0.34:
				_whirl_shot_accum -= 0.34
				cleave_hitbox.reset_hits()
				SoundManager.play_sfx_at("swing_heavy", global_position, 0.82, 0.94, 0.07)
				_fire_bone_shards(4, visual.rotation.y)
			if _state_timer <= 0.0:
				cleave_mesh.visible = false
				cleave_hitbox.deactivate()
				_start_recover(0.85)

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
			weapon_pivot.rotation = weapon_pivot.rotation.lerp(Vector3.ZERO, 7.0 * delta)
			_state_timer -= delta * spd_mult * tempo
			if _state_timer <= 0.0:
				_state = State.CHASE
				_decision_cooldown = 0.60 if phase >= 2 else 0.88


func _pick_next_attack(dist: float, dir: Vector3) -> void:
	_attack_counter += 1
	_prune_guards()

	if _attack_counter % 4 == 0 and _spawned_guards.size() < 2:
		_state = State.SUMMON_CAST
		_state_timer = 0.72
		return

	if phase >= 2 and _attack_counter % 3 == 0:
		_start_whirlwind_charge(dir)
		return

	if dist <= 4.9:
		if _attack_counter % 2 == 0:
			_start_quake_windup()
		else:
			_state = State.CLEAVE_WINDUP
			_state_timer = 0.58
			_lunge_dir = dir
	else:
		_start_quake_windup()


func _start_quake_windup() -> void:
	_state = State.QUAKE_WINDUP
	_state_timer = 0.90
	telegraph_ring.visible = false
	telegraph_ring.scale = Vector3(0.3, 1.0, 0.3)


func _start_whirlwind_charge(dir: Vector3) -> void:
	_state = State.WHIRLWIND_CHARGE
	_state_timer = 0.58
	_lunge_dir = dir
	telegraph_ring.visible = false
	telegraph_ring.scale = Vector3(0.25, 1.0, 0.25)


func _start_recover(duration: float) -> void:
	_state = State.RECOVER
	_state_timer = duration


func _prune_guards() -> void:
	var alive: Array = []
	for g in _spawned_guards:
		if is_instance_valid(g) and g is EnemyBase and not g.health.is_dead:
			alive.append(g)
	_spawned_guards = alive


func _raise_skeletal_guards() -> void:
	_prune_guards()
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var to_spawn: int = mini(2, 3 - _spawned_guards.size())
	var c: Vector3 = GameState.current_room_center
	var hx: float = maxf(3.0, GameState.current_room_half_size.x - 3.2)
	var hz: float = maxf(3.0, GameState.current_room_half_size.y - 3.4)
	for i in range(to_spawn):
		var sk: RusherEnemy = RUSHER_SCENE.instantiate() as RusherEnemy
		if sk == null:
			continue
		sk.variant_id = "frostbone" if (i % 2 == 0) else "ashen"
		var ang: float = randf() * TAU
		var raw_p: Vector3 = global_position + Vector3(cos(ang) * 3.6, 0.0, sin(ang) * 3.6)
		var pos: Vector3 = Vector3(clampf(raw_p.x, c.x - hx, c.x + hx), 0.2, clampf(raw_p.z, c.z - hz, c.z + hz))
		parent_node.add_child(sk)
		sk.global_position = pos
		sk.apply_difficulty_scale(_diff_hp_mult * 0.72, _diff_dmg_mult, _diff_spd_mult)
		sk.xp_reward = 0
		sk.drops_loot = false
		sk.enemy_name = "%s (Guard)" % sk.enemy_name
		_spawned_guards.append(sk)
		var scene_root: Node = get_tree().current_scene
		if scene_root:
			ElementalVFX.spawn_impact_burst(scene_root, pos + Vector3(0.0, 0.8, 0.0), "frost", 0.9)
		minion_spawned.emit(sk)
	if to_spawn > 0:
		SoundManager.play_enemy_cast("frost", global_position, true)
		GameState.log_event("%s raises %d Ossuary Guards from the crypt!" % [enemy_name, to_spawn])


func _fire_bone_shards(count: int, phase_angle: float = 0.0) -> void:
	SoundManager.play_enemy_cast("frost", global_position, true)
	for i in range(count):
		var ang: float = phase_angle + (TAU / float(count)) * float(i)
		var bolt: Projectile = PROJECTILE_SCENE.instantiate() as Projectile
		get_tree().current_scene.add_child(bolt)
		bolt.global_position = shard_muzzle.global_position
		var cfg: Dictionary = {
			"id": "frost",
			"color": Color(0.55, 0.94, 1.0, 1.0),
			"speed": 13.0 if phase == 1 else 14.8,
			"lifetime": 2.7,
			"knockback": 5.0,
			"scale_mult": 1.38,
			"slow_duration": 2.5,
		}
		bolt.setup(Vector3(sin(ang), 0.0, cos(ang)), "enemy", 0, shard_damage, cfg)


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
