class_name GoblinSapperEnemy
extends EnemyBase
## New Enemy 2/6: "Goblin Sapper"
## Classic Dungeon Defenders-inspired frantic goblin hauling a glowing explosive
## powder keg overhead! Sprints toward the hero and detonates in a fiery blast.

@export var blast_damage: int = 24
@export var blast_radius: float = 3.2

var _fuse_started: bool = false
var _fuse_timer: float = 0.55
var _keg_node: MeshInstance3D
var _telegraph_ring: MeshInstance3D


func _init() -> void:
	enemy_name = "Goblin Sapper"
	trophy_category = "goblin_sapper"
	element_type = "fire"
	move_speed = 5.4
	xp_reward = 42
	collision_layer = 4
	collision_mask = 7

	var col: CollisionShape3D = CollisionShape3D.new()
	col.name = "CollisionShape3D"
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.35
	col.shape = cap
	col.position = Vector3(0.0, 0.68, 0.0)
	add_child(col)

	var vis: Node3D = Node3D.new()
	vis.name = "Visual"
	add_child(vis)

	var skin_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.32, 0.76, 0.24, 1.0), 0.04, 0.58)
	var vest_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.46, 0.24, 0.14, 1.0), 0.08, 0.66)
	var keg_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.92, 0.22, 0.12, 1.0), 0.16, 0.42, Color(1.0, 0.44, 0.12, 1.0), 1.4
	)
	var eye_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(1.0, 0.90, 0.24, 1.0), 0.0, 0.2, Color(1.0, 0.80, 0.18, 1.0), 2.2)

	var body_mi: MeshInstance3D = LowPolyMeshes.add_detail(
		vis, "BodyMesh",
		LowPolyMeshes.beveled_block("gs_body", Vector3(0.56, 0.62, 0.42), 0.08),
		vest_mat, Vector3(0.0, 0.68, 0.0)
	)
	body_mi.name = "BodyMesh"
	LowPolyMeshes.add_detail(vis, "Head", LowPolyMeshes.beveled_block("gs_head", Vector3(0.46, 0.42, 0.44), 0.08), skin_mat, Vector3(0.0, 1.16, -0.04))
	LowPolyMeshes.add_detail(vis, "Eyes", LowPolyMeshes.beveled_block("gs_eyes", Vector3(0.28, 0.09, 0.10), 0.02), eye_mat, Vector3(0.0, 1.18, -0.24))
	for sx in [-1.0, 1.0]:
		LowPolyMeshes.add_detail(vis, "Ear_%s" % ("L" if sx < 0.0 else "R"), LowPolyMeshes.crystal("gs_ear", 0.09, 0.34, 4), skin_mat, Vector3(sx * 0.32, 1.22, 0.0), Vector3(0.0, 0.0, sx * -68.0))
		LowPolyMeshes.add_detail(vis, "Leg_%s" % ("L" if sx < 0.0 else "R"), LowPolyMeshes.beveled_block("gs_leg", Vector3(0.18, 0.44, 0.20), 0.04), skin_mat, Vector3(sx * 0.16, 0.22, 0.0))

	# Glowing Explosive Keg held high overhead!
	_keg_node = LowPolyMeshes.add_detail(
		vis, "BombKeg",
		LowPolyMeshes.lathe("gs_keg", [
			Vector3(0.24, -0.32, 0.85),
			Vector3(0.34, 0.0, 1.05),
			Vector3(0.24, 0.32, 0.88),
		], 8),
		keg_mat, Vector3(0.0, 1.72, -0.06), Vector3(0.0, 0.0, 90.0)
	)

	var t_cyl: CylinderMesh = CylinderMesh.new()
	t_cyl.top_radius = blast_radius
	t_cyl.bottom_radius = blast_radius
	t_cyl.height = 0.06
	t_cyl.material = LowPolyMeshes.make_mat(Color(1.0, 0.34, 0.10, 0.46), 0.0, 0.3, Color(1.0, 0.38, 0.10, 1.0), 2.2, true)
	_telegraph_ring = MeshInstance3D.new()
	_telegraph_ring.mesh = t_cyl
	_telegraph_ring.position = Vector3(0.0, 0.05, 0.0)
	_telegraph_ring.visible = false
	vis.add_child(_telegraph_ring)

	var lbl: Label3D = Label3D.new()
	lbl.name = "HpLabel"
	lbl.position = Vector3(0.0, 2.35, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(lbl)

	var hc: HealthComponent = HealthComponent.new()
	hc.name = "HealthComponent"
	hc.max_health = 48
	add_child(hc)

	var hb: HurtboxComponent = HurtboxComponent.new()
	hb.name = "HurtboxComponent"
	hb.collision_layer = 4
	hb.collision_mask = 0
	hb.team = "enemy"
	hb.health_component = hc
	var hs: CollisionShape3D = CollisionShape3D.new()
	var hcap: CapsuleShape3D = CapsuleShape3D.new()
	hcap.radius = 0.54
	hcap.height = 1.65
	hs.shape = hcap
	hs.position = Vector3(0.0, 0.85, 0.0)
	hb.add_child(hs)
	add_child(hb)


func _on_enemy_ready() -> void:
	if _keg_node:
		ElementalVFX.attach_element_vfx(_keg_node, "fire", 0.22, false, "KegFuseVFX")


func _on_difficulty_scaled(damage_mult: float) -> void:
	blast_damage = maxi(1, int(round(blast_damage * damage_mult)))


func _tick_ai(delta: float, target: Node3D) -> void:
	if target == null:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var to_t: Vector3 = target.global_position - global_position
	to_t.y = 0.0
	var dist: float = to_t.length()
	var dir: Vector3 = to_t.normalized() if dist > 0.001 else _facing_dir

	if _fuse_started:
		velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
		_fuse_timer -= delta
		if _keg_node:
			var sc: float = 1.0 + (0.55 - _fuse_timer) * 0.85
			_keg_node.scale = Vector3.ONE * sc
		if _fuse_timer <= 0.0:
			_detonate()
		return

	var steer: Vector3 = compute_avoidance_direction(dir, delta)
	_face_direction(steer, delta)
	var spd: float = move_speed * get_speed_multiplier()
	velocity.x = steer.x * spd
	velocity.z = steer.z * spd

	if dist <= 2.35:
		_fuse_started = true
		_fuse_timer = 0.55
		_telegraph_ring.visible = false
		SoundManager.play_enemy_voice("goblin", global_position, false, 1.05)
		SoundManager.play_sfx_at("cast_fire", global_position, 0.80, 1.06, 0.05)


func _detonate() -> void:
	if health.is_dead:
		return
	var root: Node = get_tree().current_scene
	if root:
		ElementalVFX.spawn_impact_burst(root, global_position + Vector3(0.0, 0.8, 0.0), "fire", 1.55)
	SoundManager.play_sfx_at("boss_slam", global_position, 0.90, 1.25, 0.05)
	GameState.request_camera_shake(0.28, 0.18)
	for p in GameState.get_alive_players():
		if p is Node3D and global_position.distance_to(p.global_position) <= blast_radius:
			var hb = p.get_node_or_null("HurtboxComponent")
			if hb is HurtboxComponent:
				var push: Vector3 = (p.global_position - global_position).normalized()
				push.y = 0.0
				hb.receive_hit(blast_damage, push * 9.0, 0, "fire")
	health.take_dot_damage(health.max_health * 10, 0)
