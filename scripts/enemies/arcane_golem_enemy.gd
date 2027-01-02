class_name ArcaneGolemEnemy
extends EnemyBase
## New Enemy 3/6: "Crystal Golem"
## Heavy crystal-armored construct with articulated torso, limbs, and a full
## 3-phase overhead frost-shockwave slam animation (WINDUP -> SLAM -> RECOVER).

enum SlamState { CHASE, WINDUP, SLAM, RECOVER }

@export var slam_damage: int = 20
@export var slam_radius: float = 3.1
@export var windup_duration: float = 0.68
@export var slam_duration: float = 0.24
@export var recover_duration: float = 0.42

var _slam_state: SlamState = SlamState.CHASE
var _slam_cd: float = 1.4
var _state_timer: float = 0.0
var _slam_hit_done: bool = false

var _torso_pivot: Node3D
var _arms_pivot: Node3D
var _head_node: Node3D
var _core_mat: StandardMaterial3D


func _init() -> void:
	enemy_name = "Crystal Golem"
	trophy_category = "arcane_golem"
	element_type = "frost"
	move_speed = 2.9
	xp_reward = 56
	knockback_resistance = 0.25
	collision_layer = 4
	collision_mask = 7

	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.72
	cap.height = 2.25
	col.shape = cap
	col.position = Vector3(0.0, 1.12, 0.0)
	add_child(col)

	var vis: Node3D = Node3D.new()
	vis.name = "Visual"
	add_child(vis)

	# Anchor node so EnemyBase's @onready $Visual/BodyMesh resolves cleanly without warnings
	var body_anchor: MeshInstance3D = MeshInstance3D.new()
	body_anchor.name = "BodyMesh"
	vis.add_child(body_anchor)

	var stone_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.32, 0.36, 0.50, 1.0), 0.35, 0.54)
	_core_mat = LowPolyMeshes.make_mat(
		Color(0.42, 0.90, 1.0, 1.0), 0.22, 0.18, Color(0.34, 0.86, 1.0, 1.0), 1.8
	)

	# Articulated Legs (named LegPivotL/LegPivotR so EnemyBase animates walk stride automatically)
	for sx in [-1.0, 1.0]:
		var side: String = "L" if sx < 0.0 else "R"
		var leg_piv: Node3D = Node3D.new()
		leg_piv.name = "LegPivot%s" % side
		leg_piv.position = Vector3(sx * 0.34, 0.78, 0.0)
		vis.add_child(leg_piv)

		LowPolyMeshes.add_detail(
			leg_piv, "HipJoint%s" % side,
			LowPolyMeshes.sculpted_sphere("cg_hip_joint", 0.20, 0.20, 0.20, 8, 14),
			stone_mat, Vector3.ZERO
		)
		LowPolyMeshes.add_detail(
			leg_piv, "Leg%s" % side,
			LowPolyMeshes.beveled_block("cg_leg", Vector3(0.36, 0.78, 0.40), 0.07),
			stone_mat, Vector3(0.0, -0.39, 0.0)
		)
		LowPolyMeshes.add_detail(
			leg_piv, "KneeCrystal%s" % side,
			LowPolyMeshes.crystal("cg_knee_crys", 0.11, 0.24, 6),
			_core_mat, Vector3(0.0, -0.32, -0.22), Vector3(16.0, 0.0, 0.0)
		)

	# Articulated Upper Body Pivot (leans back during windup and slams forward on strike)
	_torso_pivot = Node3D.new()
	_torso_pivot.name = "TorsoPivot"
	_torso_pivot.position = Vector3(0.0, 0.84, 0.0)
	vis.add_child(_torso_pivot)

	var body_mi: MeshInstance3D = LowPolyMeshes.add_detail(
		_torso_pivot, "BodyMesh",
		LowPolyMeshes.beveled_block("cg_torso", Vector3(1.22, 1.15, 0.88), 0.14, Vector2(1.12, 1.06), Vector2(0.78, 0.84)),
		stone_mat, Vector3(0.0, 0.50, 0.0)
	)
	body_mi.name = "BodyMesh"
	# Keep a BodyMesh reference directly under Visual? EnemyBase only checks $Visual/BodyMesh for hit-flash,
	# so also expose BodyMesh at root of _torso_pivot and override _body_material in _on_enemy_ready().

	LowPolyMeshes.add_detail(
		_torso_pivot, "Core",
		LowPolyMeshes.crystal("cg_core", 0.28, 0.56, 6),
		_core_mat, Vector3(0.0, 0.54, -0.44)
	)
	_head_node = LowPolyMeshes.add_detail(
		_torso_pivot, "Head",
		LowPolyMeshes.crystal("cg_head", 0.30, 0.58, 6),
		_core_mat, Vector3(0.0, 1.28, 0.0)
	)

	# Articulated Arms Pivot (both massive arms raise overhead and slam down into the floor!)
	_arms_pivot = Node3D.new()
	_arms_pivot.name = "ArmsPivot"
	_arms_pivot.position = Vector3(0.0, 0.90, 0.0)
	_torso_pivot.add_child(_arms_pivot)

	for sx in [-1.0, 1.0]:
		var side: String = "L" if sx < 0.0 else "R"
		LowPolyMeshes.add_detail(
			_arms_pivot, "ShoulderJoint%s" % side,
			LowPolyMeshes.sculpted_sphere("cg_sh_joint", 0.25, 0.25, 0.25, 8, 14),
			stone_mat, Vector3(sx * 0.72, 0.0, 0.0)
		)
		LowPolyMeshes.add_detail(
			_arms_pivot, "ShoulderCrystal%s" % side,
			LowPolyMeshes.crystal("cg_sh_crys", 0.14, 0.38, 6),
			_core_mat, Vector3(sx * 0.80, 0.22, 0.02), Vector3(0.0, 0.0, -sx * 24.0)
		)
		LowPolyMeshes.add_detail(
			_arms_pivot, "Arm_%s" % side,
			LowPolyMeshes.beveled_block("cg_arm", Vector3(0.38, 1.06, 0.38), 0.07),
			stone_mat, Vector3(sx * 0.84, -0.48, -0.06)
		)
		LowPolyMeshes.add_detail(
			_arms_pivot, "Fist_%s" % side,
			LowPolyMeshes.sculpted_sphere("cg_fist", 0.26, 0.24, 0.28, 8, 14),
			stone_mat, Vector3(sx * 0.84, -1.02, -0.10)
		)
		LowPolyMeshes.add_detail(
			_arms_pivot, "FistCrystal_%s" % side,
			LowPolyMeshes.crystal("cg_fist_crys", 0.13, 0.30, 6),
			_core_mat, Vector3(sx * 0.84, -1.16, -0.14), Vector3(180.0, 0.0, 0.0)
		)

	var lbl: Label3D = Label3D.new()
	lbl.name = "HpLabel"
	lbl.position = Vector3(0.0, 2.75, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(lbl)

	var hc: HealthComponent = HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = 135
	add_child(hc)

	var hb: HurtboxComponent = HurtboxComponent.new()
	hb.name = "HurtboxComponent"
	hb.collision_layer = 4
	hb.collision_mask = 0
	hb.team = "enemy"
	hb.health_component = hc
	var hs: CollisionShape3D = CollisionShape3D.new()
	var hcap: CapsuleShape3D = CapsuleShape3D.new()
	hcap.radius = 0.85
	hcap.height = 2.35
	hs.shape = hcap
	hs.position = Vector3(0.0, 1.18, 0.0)
	hb.add_child(hs)
	add_child(hb)


func _on_enemy_ready() -> void:
	if _torso_pivot:
		var bm: MeshInstance3D = _torso_pivot.get_node_or_null("BodyMesh") as MeshInstance3D
		if bm:
			_body_material = _duplicate_mesh_material(bm)


func _on_difficulty_scaled(damage_mult: float) -> void:
	slam_damage = maxi(1, int(round(slam_damage * damage_mult)))


func _tick_ai(delta: float, target: Node3D) -> void:
	var spd_mult: float = get_speed_multiplier()
	if target == null:
		velocity.x = 0.0
		velocity.z = 0.0
		_lerp_rest_pose(delta)
		return

	var to_t: Vector3 = target.global_position - global_position
	to_t.y = 0.0
	var dist: float = to_t.length()
	var dir: Vector3 = to_t.normalized() if dist > 0.001 else _facing_dir

	match _slam_state:
		SlamState.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
			_face_direction(dir, delta * 0.55)
			_state_timer -= delta * spd_mult
			var t: float = 1.0 - clampf(_state_timer / maxf(0.01, windup_duration), 0.0, 1.0)
			var ease_t: float = t * t * (3.0 - 2.0 * t)
			# Lean torso back and raise both massive arms high overhead!
			if _torso_pivot:
				_torso_pivot.rotation.x = lerpf(0.0, -0.34, ease_t)
				_torso_pivot.position.y = lerpf(0.84, 0.96, ease_t)
			if _arms_pivot:
				_arms_pivot.rotation.x = lerpf(0.0, 2.48, ease_t)
			if _core_mat:
				_core_mat.emission_energy_multiplier = lerpf(1.6, 3.2, ease_t)
			if _state_timer <= 0.0:
				_slam_state = SlamState.SLAM
				_state_timer = slam_duration
				_slam_hit_done = false

		SlamState.SLAM:
			velocity.x = move_toward(velocity.x, 0.0, 32.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 32.0 * delta)
			_state_timer -= delta
			var t: float = 1.0 - clampf(_state_timer / maxf(0.01, slam_duration), 0.0, 1.0)
			var slam_t: float = clampf(t / 0.45, 0.0, 1.0)
			var snap: float = slam_t * slam_t
			# Violently slam both fists down into the floor!
			if _torso_pivot:
				_torso_pivot.rotation.x = lerpf(-0.34, 0.42, snap)
				_torso_pivot.position.y = lerpf(0.96, 0.64, snap)
			if _arms_pivot:
				_arms_pivot.rotation.x = lerpf(2.48, -0.62, snap)
			if not _slam_hit_done and slam_t >= 0.85:
				_slam_hit_done = true
				_execute_slam_impact()
			if _state_timer <= 0.0:
				_slam_state = SlamState.RECOVER
				_state_timer = recover_duration

		SlamState.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
			_state_timer -= delta * spd_mult
			_lerp_rest_pose(delta * 1.4)
			if _state_timer <= 0.0:
				_slam_state = SlamState.CHASE
				_slam_cd = 2.0

		SlamState.CHASE:
			var steer: Vector3 = compute_avoidance_direction(dir, delta, 2.8, 0.72)
			_face_direction(steer, delta)
			var spd: float = move_speed * spd_mult
			velocity.x = steer.x * spd
			velocity.z = steer.z * spd
			_lerp_rest_pose(delta)
			# Subtle heavy arm sway while stomping forward
			if _arms_pivot and Vector2(velocity.x, velocity.z).length() > 0.35:
				_arms_pivot.rotation.x = lerpf(_arms_pivot.rotation.x, sin(_walk_phase) * 0.16, 8.0 * delta)

			_slam_cd -= delta * spd_mult
			if dist <= 2.9 and _slam_cd <= 0.0:
				_slam_state = SlamState.WINDUP
				_state_timer = windup_duration
				SoundManager.play_enemy_windup("heavy", global_position, false)


func _lerp_rest_pose(delta: float) -> void:
	if _torso_pivot:
		_torso_pivot.rotation.x = lerpf(_torso_pivot.rotation.x, 0.0, 8.0 * delta)
		_torso_pivot.position.y = lerpf(_torso_pivot.position.y, 0.84, 8.0 * delta)
	if _arms_pivot:
		_arms_pivot.rotation.x = lerpf(_arms_pivot.rotation.x, 0.0, 8.0 * delta)
	if _core_mat:
		_core_mat.emission_energy_multiplier = lerpf(_core_mat.emission_energy_multiplier, 1.6, 8.0 * delta)


func _execute_slam_impact() -> void:
	SoundManager.play_sfx_at("boss_slam", global_position, 0.78, 1.12, 0.05)
	ElementalVFX.spawn_impact_burst(get_tree().current_scene, global_position + Vector3(0.0, 0.3, 0.0), "frost", 1.25)
	for p in GameState.get_alive_players():
		if p is Node3D and global_position.distance_to(p.global_position) <= slam_radius:
			var hb = p.get_node_or_null("HurtboxComponent")
			if hb is HurtboxComponent:
				var push: Vector3 = (p.global_position - global_position).normalized()
				push.y = 0.0
				hb.receive_hit(slam_damage, push * 8.0, 0, "frost")
