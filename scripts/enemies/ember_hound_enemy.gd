class_name EmberHoundEnemy
extends EnemyBase
## New Enemy 6/6: "Ember Hellhound"
## Fast quadrupedal magma-veined beast that leaps forward with blazing bites.

@export var bite_damage: int = 14

var _pounce_cd: float = 1.6
var _pounce_timer: float = 0.0
var _pounce_dir: Vector3 = Vector3.FORWARD
var _hitbox: HitboxComponent


func _init() -> void:
	enemy_name = "Ember Hellhound"
	trophy_category = "ember_hound"
	element_type = "fire"
	move_speed = 6.5
	xp_reward = 44
	collision_layer = 4
	collision_mask = 7

	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.48
	cap.height = 1.2
	col.shape = cap
	col.position = Vector3(0.0, 0.60, 0.0)
	add_child(col)

	var vis: Node3D = Node3D.new()
	vis.name = "Visual"
	add_child(vis)

	var basalt_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.22, 0.14, 0.14, 1.0), 0.18, 0.56)
	var ember_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.46, 0.12, 1.0), 0.12, 0.22, Color(1.0, 0.42, 0.08, 1.0), 2.5
	)

	var body_mi: MeshInstance3D = LowPolyMeshes.add_detail(
		vis, "BodyMesh",
		LowPolyMeshes.beveled_block("eh_body", Vector3(0.58, 0.52, 1.24), 0.09),
		basalt_mat, Vector3(0.0, 0.64, 0.0)
	)
	body_mi.name = "BodyMesh"
	LowPolyMeshes.add_detail(vis, "Head", LowPolyMeshes.beveled_block("eh_head", Vector3(0.46, 0.42, 0.54), 0.07), basalt_mat, Vector3(0.0, 0.84, -0.72))
	LowPolyMeshes.add_detail(vis, "Eyes", LowPolyMeshes.beveled_block("eh_eyes", Vector3(0.32, 0.10, 0.10), 0.02), ember_mat, Vector3(0.0, 0.90, -0.96))
	# Blazing flame mane spikes along spine
	for iz in range(3):
		LowPolyMeshes.add_detail(vis, "Mane_%d" % iz, LowPolyMeshes.crystal("eh_mane", 0.12, 0.36, 4), ember_mat, Vector3(0.0, 1.04, -0.35 + float(iz) * 0.36), Vector3(-24.0, 0.0, 0.0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			LowPolyMeshes.add_detail(vis, "Leg_%s_%s" % [str(sx), str(sz)], LowPolyMeshes.beveled_block("eh_leg", Vector3(0.16, 0.50, 0.18), 0.04), basalt_mat, Vector3(sx * 0.24, 0.25, sz * 0.44))

	_hitbox = HitboxComponent.new()
	_hitbox.name = "BiteHitbox"
	_hitbox.position = Vector3(0.0, 0.72, -1.05)
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 2
	_hitbox.damage = bite_damage
	_hitbox.knockback_force = 6.0
	_hitbox.team = "enemy"
	_hitbox.owner_id = 0
	_hitbox.damage_type = "fire"
	_hitbox.status_duration = 2.6
	var cshape: CollisionShape3D = CollisionShape3D.new()
	var cbox: BoxShape3D = BoxShape3D.new()
	cbox.size = Vector3(1.2, 1.0, 1.2)
	cshape.shape = cbox
	_hitbox.add_child(cshape)
	vis.add_child(_hitbox)

	var lbl: Label3D = Label3D.new()
	lbl.name = "HpLabel"
	lbl.position = Vector3(0.0, 1.65, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(lbl)

	var hc: HealthComponent = HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = 64
	add_child(hc)

	var hb: HurtboxComponent = HurtboxComponent.new()
	hb.name = "HurtboxComponent"
	hb.collision_layer = 4
	hb.collision_mask = 0
	hb.team = "enemy"
	hb.health_component = hc
	var hs: CollisionShape3D = CollisionShape3D.new()
	var hcap: CapsuleShape3D = CapsuleShape3D.new()
	hcap.radius = 0.60
	hcap.height = 1.25
	hs.shape = hcap
	hs.position = Vector3(0.0, 0.65, 0.0)
	hb.add_child(hs)
	add_child(hb)


func _on_enemy_ready() -> void:
	ElementalVFX.attach_element_vfx(visual, "fire", 0.28, false, "HoundFireVFX")


func _on_difficulty_scaled(damage_mult: float) -> void:
	bite_damage = maxi(1, int(round(bite_damage * damage_mult)))
	if _hitbox:
		_hitbox.damage = bite_damage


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

	if _pounce_timer > 0.0:
		_pounce_timer -= delta
		velocity.x = _pounce_dir.x * 13.5 * get_speed_multiplier()
		velocity.z = _pounce_dir.z * 13.5 * get_speed_multiplier()
		if _pounce_timer <= 0.0:
			_hitbox.deactivate()
		return

	var steer: Vector3 = compute_avoidance_direction(dir, delta)
	_face_direction(steer, delta)
	velocity.x = steer.x * spd
	velocity.z = steer.z * spd

	_pounce_cd -= delta * get_speed_multiplier()
	if dist < 4.8 and _pounce_cd <= 0.0:
		_pounce_cd = randf_range(1.6, 2.3)
		_pounce_timer = 0.30
		_pounce_dir = dir
		if is_on_floor():
			velocity.y = 5.4
		_hitbox.activate()
		SoundManager.play_enemy_voice("hound", global_position, false, 0.95)
		SoundManager.play_sfx_at("enemy_bite_snap", global_position, 0.78, 0.94, 0.07)
		SoundManager.play_sfx_at("cast_fire", global_position, 0.72, 1.08, 0.06)


func _deactivate_attack_nodes() -> void:
	if _hitbox:
		_hitbox.deactivate()
