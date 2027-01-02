class_name ShadowAssassinEnemy
extends EnemyBase
## New Enemy 4/6: "Shadow Assassin"
## Agile twin-dagger flanker that weaves rapidly and lunges with lightning-fast slashes.

@export var slash_damage: int = 13

var _dash_cd: float = 2.0
var _slash_cd: float = 0.8
var _dash_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD
var _hitbox: HitboxComponent


func _init() -> void:
	enemy_name = "Shadow Assassin"
	trophy_category = "shadow_assassin"
	element_type = "void"
	move_speed = 6.2
	xp_reward = 46
	collision_layer = 4
	collision_mask = 7

	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.75
	col.shape = cap
	col.position = Vector3(0.0, 0.88, 0.0)
	add_child(col)

	var vis: Node3D = Node3D.new()
	vis.name = "Visual"
	add_child(vis)

	var suit_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.14, 0.10, 0.22, 1.0), 0.18, 0.50)
	var scarf_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.68, 0.16, 0.96, 1.0), 0.12, 0.42, Color(0.64, 0.14, 0.96, 1.0), 1.4)
	var blade_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.86, 0.44, 1.0, 1.0), 0.72, 0.20, Color(0.76, 0.22, 1.0, 1.0), 1.8)

	var body_mi: MeshInstance3D = LowPolyMeshes.add_detail(
		vis, "BodyMesh",
		LowPolyMeshes.beveled_block("sa_body", Vector3(0.54, 0.82, 0.36), 0.07),
		suit_mat, Vector3(0.0, 1.02, 0.0)
	)
	body_mi.name = "BodyMesh"
	LowPolyMeshes.add_detail(vis, "Head", LowPolyMeshes.beveled_block("sa_head", Vector3(0.42, 0.42, 0.44), 0.08), suit_mat, Vector3(0.0, 1.62, 0.0))
	LowPolyMeshes.add_detail(vis, "Scarf", LowPolyMeshes.beveled_block("sa_scarf", Vector3(0.46, 0.16, 0.48), 0.04), scarf_mat, Vector3(0.0, 1.44, 0.04))
	for sx in [-1.0, 1.0]:
		LowPolyMeshes.add_detail(vis, "Dagger_%s" % ("L" if sx < 0.0 else "R"), LowPolyMeshes.crystal("sa_dag", 0.08, 0.62, 4), blade_mat, Vector3(sx * 0.42, 1.02, -0.45), Vector3(82.0, 0.0, 0.0))
		LowPolyMeshes.add_detail(vis, "Leg_%s" % ("L" if sx < 0.0 else "R"), LowPolyMeshes.beveled_block("sa_leg", Vector3(0.18, 0.60, 0.20), 0.04), suit_mat, Vector3(sx * 0.16, 0.32, 0.0))

	_hitbox = HitboxComponent.new()
	_hitbox.name = "SlashHitbox"
	_hitbox.position = Vector3(0.0, 1.0, -0.95)
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.damage = slash_damage
	_hitbox.knockback_force = 4.5
	_hitbox.team = "enemy"
	_hitbox.owner_id = 0
	_hitbox.damage_type = "void"
	_hitbox.status_duration = 2.4
	var cshape: CollisionShape3D = CollisionShape3D.new()
	var cbox: BoxShape3D = BoxShape3D.new()
	cbox.size = Vector3(1.4, 1.2, 1.4)
	cshape.shape = cbox
	_hitbox.add_child(cshape)
	vis.add_child(_hitbox)

	var lbl: Label3D = Label3D.new()
	lbl.name = "HpLabel"
	lbl.position = Vector3(0.0, 2.25, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(lbl)

	var hc: HealthComponent = HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = 58
	add_child(hc)

	var hb: HurtboxComponent = HurtboxComponent.new()
	hb.name = "HurtboxComponent"
	hb.collision_layer = 4
	hb.collision_mask = 0
	hb.team = "enemy"
	hb.health_component = hc
	var hs: CollisionShape3D = CollisionShape3D.new()
	var hcap: CapsuleShape3D = CapsuleShape3D.new()
	hcap.radius = 0.52
	hcap.height = 1.8
	hs.shape = hcap
	hs.position = Vector3(0.0, 0.9, 0.0)
	hb.add_child(hs)
	add_child(hb)


func _on_difficulty_scaled(damage_mult: float) -> void:
	slash_damage = maxi(1, int(round(slash_damage * damage_mult)))
	if _hitbox:
		_hitbox.damage = slash_damage


func _tick_ai(delta: float, target: Node3D) -> void:
	if target == null:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var to_t: Vector3 = target.global_position - global_position
	to_t.y = 0.0
	var dist: float = to_t.length()
	var dir: Vector3 = to_t.normalized() if dist > 0.001 else _facing_dir
	var spd: float = move_speed * get_speed_multiplier()

	if _dash_timer > 0.0:
		_dash_timer -= delta
		velocity.x = _dash_dir.x * 13.0 * get_speed_multiplier()
		velocity.z = _dash_dir.z * 13.0 * get_speed_multiplier()
		if _dash_timer <= 0.0:
			_hitbox.deactivate()
		return

	var steer: Vector3 = compute_avoidance_direction(dir, delta)
	_face_direction(steer, delta)
	velocity.x = steer.x * spd
	velocity.z = steer.z * spd

	_dash_cd -= delta
	_slash_cd -= delta * get_speed_multiplier()
	if dist < 4.5 and _dash_cd <= 0.0:
		_dash_cd = randf_range(2.2, 3.2)
		_dash_timer = 0.24
		_dash_dir = dir
		_hitbox.activate()
		SoundManager.play_sfx_at("dash_whoosh", global_position, 0.72, 1.25, 0.06)
	elif dist < 2.1 and _slash_cd <= 0.0:
		_slash_cd = 0.95
		_dash_timer = 0.16
		_dash_dir = dir
		_hitbox.activate()
		SoundManager.play_sfx_at("swing_dagger", global_position, 0.74, 1.15, 0.06)


func _deactivate_attack_nodes() -> void:
	if _hitbox:
		_hitbox.deactivate()
