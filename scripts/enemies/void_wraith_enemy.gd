class_name VoidWraithEnemy
extends EnemyBase
## New Enemy 1/6: "Void Wraith"
## Hovering spectral phantom that fires Void Rift bolts and phase-blinks laterally.

@export var bolt_damage: int = 13
@export var projectile_scene: PackedScene = preload("res://scenes/combat/projectile.tscn")

var _cast_timer: float = 1.4
var _blink_timer: float = 3.2
var _hover_t: float = 0.0


func _init() -> void:
	enemy_name = "Void Wraith"
	trophy_category = "void_wraith"
	element_type = "void"
	move_speed = 4.1
	xp_reward = 48
	collision_layer = 4
	collision_mask = 7

	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.85
	col.shape = cap
	col.position = Vector3(0.0, 0.95, 0.0)
	add_child(col)

	var vis: Node3D = Node3D.new()
	vis.name = "Visual"
	add_child(vis)

	var cloak_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.14, 0.05, 0.24, 1.0), 0.14, 0.50)
	var void_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.76, 0.20, 1.0, 1.0), 0.20, 0.20, Color(0.72, 0.16, 1.0, 1.0), 2.6
	)
	var body_mi: MeshInstance3D = LowPolyMeshes.add_detail(
		vis, "BodyMesh",
		LowPolyMeshes.lathe("vw_body", [
			Vector3(0.42, 0.18, 0.72),
			Vector3(0.32, 0.90, 0.92),
			Vector3(0.44, 1.45, 1.04),
			Vector3(0.24, 1.72, 1.08),
		], 7),
		cloak_mat, Vector3.ZERO
	)
	body_mi.name = "BodyMesh"
	LowPolyMeshes.add_detail(vis, "Hood", LowPolyMeshes.beveled_block("vw_hood", Vector3(0.46, 0.50, 0.50), 0.09), cloak_mat, Vector3(0.0, 1.84, 0.0))
	LowPolyMeshes.add_detail(vis, "Eyes", LowPolyMeshes.beveled_block("vw_eyes", Vector3(0.28, 0.09, 0.12), 0.02), void_mat, Vector3(0.0, 1.84, -0.22))
	LowPolyMeshes.add_detail(vis, "Halo", LowPolyMeshes.crystal("vw_halo", 0.14, 0.36, 5), void_mat, Vector3(0.0, 2.30, 0.0))

	var lbl: Label3D = Label3D.new()
	lbl.name = "HpLabel"
	lbl.position = Vector3(0.0, 2.65, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(lbl)

	var hc: HealthComponent = HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = 62
	add_child(hc)

	var hb: HurtboxComponent = HurtboxComponent.new()
	hb.name = "HurtboxComponent"
	hb.collision_layer = 4
	hb.collision_mask = 0
	hb.team = "enemy"
	hb.health_component = hc
	var hs: CollisionShape3D = CollisionShape3D.new()
	var hcap: CapsuleShape3D = CapsuleShape3D.new()
	hcap.radius = 0.58
	hcap.height = 1.9
	hs.shape = hcap
	hs.position = Vector3(0.0, 0.95, 0.0)
	hb.add_child(hs)
	add_child(hb)


func _on_enemy_ready() -> void:
	ElementalVFX.attach_element_vfx(visual, "void", 0.32, false, "WraithVoidVFX")


func _on_difficulty_scaled(damage_mult: float) -> void:
	bolt_damage = maxi(1, int(round(bolt_damage * damage_mult)))


func _tick_ai(delta: float, target: Node3D) -> void:
	_hover_t += delta
	if visual:
		visual.position.y = 0.12 + sin(_hover_t * 3.4) * 0.10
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
	if dist > 9.0:
		var steer: Vector3 = compute_avoidance_direction(dir, delta)
		velocity.x = steer.x * spd
		velocity.z = steer.z * spd
	elif dist < 4.8:
		var back: Vector3 = compute_avoidance_direction(-dir, delta)
		velocity.x = back.x * spd * 0.85
		velocity.z = back.z * spd * 0.85
	else:
		var strafe: Vector3 = Vector3(-dir.z, 0.0, dir.x) * _avoid_sign
		velocity.x = strafe.x * spd * 0.65
		velocity.z = strafe.z * spd * 0.65

	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_timer = randf_range(3.2, 4.8)
		_avoid_sign = -_avoid_sign
		ElementalVFX.spawn_impact_burst(get_tree().current_scene, global_position + Vector3(0.0, 1.0, 0.0), "void", 0.7)
		SoundManager.play_sfx_at("dash_whoosh", global_position, 0.62, 0.72, 0.06)
		SoundManager.play_enemy_voice("void", global_position, false, 0.82)

	_cast_timer -= delta * get_speed_multiplier()
	if _cast_timer <= 0.0 and dist < 16.0:
		_cast_timer = randf_range(1.7, 2.4)
		if projectile_scene and get_tree().current_scene:
			var proj: Projectile = projectile_scene.instantiate() as Projectile
			get_tree().current_scene.add_child(proj)
			proj.global_position = global_position + Vector3(0.0, 1.35, 0.0) + dir * 0.7
			proj.setup(dir, "enemy", 0, bolt_damage, {
				"id": "void",
				"color": Color(0.76, 0.18, 1.0, 1.0),
				"speed": 13.5,
				"void_duration": 2.8,
				"void_dps": 4,
				"intensity": 3,
			})
			SoundManager.play_sfx_at("cast_void", global_position, 0.76, 0.96, 0.06)
