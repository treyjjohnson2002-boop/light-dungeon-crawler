class_name PlagueAlchemistEnemy
extends EnemyBase
## New Enemy 5/6: "Plague Alchemist"
## Hooded apothecary carrying a glowing green venom tank that lobs arcing acid flasks.

@export var flask_damage: int = 12
@export var projectile_scene: PackedScene = preload("res://scenes/combat/projectile.tscn")

var _throw_timer: float = 1.6


func _init() -> void:
	enemy_name = "Plague Alchemist"
	trophy_category = "plague_alchemist"
	element_type = "poison"
	move_speed = 3.6
	xp_reward = 46
	collision_layer = 4
	collision_mask = 7

	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.8
	col.shape = cap
	col.position = Vector3(0.0, 0.9, 0.0)
	add_child(col)

	var vis: Node3D = Node3D.new()
	vis.name = "Visual"
	add_child(vis)

	var coat_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.20, 0.34, 0.24, 1.0), 0.10, 0.58)
	var mask_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.86, 0.82, 0.72, 1.0), 0.08, 0.52)
	var acid_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.36, 1.0, 0.24, 1.0), 0.12, 0.20, Color(0.32, 0.98, 0.20, 1.0), 2.4
	)

	var body_mi: MeshInstance3D = LowPolyMeshes.add_detail(
		vis, "BodyMesh",
		LowPolyMeshes.lathe("pa_coat", [
			Vector3(0.46, 0.08, 0.76),
			Vector3(0.36, 0.88, 0.94),
			Vector3(0.42, 1.44, 1.04),
		], 7),
		coat_mat, Vector3.ZERO
	)
	body_mi.name = "BodyMesh"
	LowPolyMeshes.add_detail(vis, "Head", LowPolyMeshes.beveled_block("pa_head", Vector3(0.44, 0.44, 0.46), 0.08), coat_mat, Vector3(0.0, 1.66, 0.0))
	# Plague doctor beak mask
	LowPolyMeshes.add_detail(vis, "Beak", LowPolyMeshes.crystal("pa_beak", 0.12, 0.42, 4), mask_mat, Vector3(0.0, 1.62, -0.34), Vector3(95.0, 0.0, 0.0))
	# Glowing green backpack acid tank
	LowPolyMeshes.add_detail(
		vis, "AcidTank",
		LowPolyMeshes.lathe("pa_tank", [Vector3(0.22, -0.34, 0.88), Vector3(0.26, 0.0, 1.06), Vector3(0.22, 0.34, 0.92)], 7),
		acid_mat, Vector3(0.0, 1.15, 0.38)
	)

	var lbl: Label3D = Label3D.new()
	lbl.name = "HpLabel"
	lbl.position = Vector3(0.0, 2.35, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(lbl)

	var hc: HealthComponent = HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = 66
	add_child(hc)

	var hb: HurtboxComponent = HurtboxComponent.new()
	hb.name = "HurtboxComponent"
	hb.collision_layer = 4
	hb.collision_mask = 0
	hb.team = "enemy"
	hb.health_component = hc
	var hs: CollisionShape3D = CollisionShape3D.new()
	var hcap: CapsuleShape3D = CapsuleShape3D.new()
	hcap.radius = 0.56
	hcap.height = 1.85
	hs.shape = hcap
	hs.position = Vector3(0.0, 0.92, 0.0)
	hb.add_child(hs)
	add_child(hb)


func _on_enemy_ready() -> void:
	ElementalVFX.attach_element_vfx(visual, "poison", 0.28, false, "AlchemistAcidVFX")


func _on_difficulty_scaled(damage_mult: float) -> void:
	flask_damage = maxi(1, int(round(flask_damage * damage_mult)))


func _tick_ai(delta: float, target: Node3D) -> void:
	if target == null:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var to_t: Vector3 = target.global_position - global_position
	to_t.y = 0.0
	var dist: float = to_t.length()
	var dir: Vector3 = to_t.normalized() if dist > 0.001 else _facing_dir
	_face_direction(dir, delta)

	var spd: float = move_speed * get_speed_multiplier()
	if dist > 10.5:
		var steer: Vector3 = compute_avoidance_direction(dir, delta)
		velocity.x = steer.x * spd
		velocity.z = steer.z * spd
	elif dist < 5.5:
		var back: Vector3 = compute_avoidance_direction(-dir, delta)
		velocity.x = back.x * spd * 0.85
		velocity.z = back.z * spd * 0.85
	else:
		velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)

	_throw_timer -= delta * get_speed_multiplier()
	if _throw_timer <= 0.0 and dist < 16.5:
		_throw_timer = randf_range(1.85, 2.55)
		if projectile_scene and get_tree().current_scene:
			var lob_dir: Vector3 = (dir + Vector3(0.0, 0.22, 0.0)).normalized()
			var proj: Projectile = projectile_scene.instantiate() as Projectile
			get_tree().current_scene.add_child(proj)
			proj.global_position = global_position + Vector3(0.0, 1.45, 0.0) + dir * 0.65
			proj.setup(lob_dir, "enemy", 0, flask_damage, {
				"id": "poison",
				"color": Color(0.36, 0.98, 0.24, 1.0),
				"speed": 12.5,
				"gravity": 7.5,
				"poison_duration": 4.0,
				"poison_dps": 5,
				"intensity": 3,
			})
			SoundManager.play_sfx_at("cast_poison", global_position, 0.78, 1.05, 0.06)
