class_name SpiderEnemy
extends EnemyBase
## Fast low-poly arachnid flanker ("Crypt Weaver") with 8 articulated skittering legs,
## snapping mandibles, weaving pursuit, and a telegraphed pounce bite.
## Variants:
## - "base": Crypt Weaver (Physical)
## - "venomfang": Venomfang Weaver (Poison — swollen venom sacs + acid-dripping fangs, poisons on bite)
## - "cinder": Cinder Widow (Fire — volcanic obsidian carapace + magma spikes + flame/smoke, burns on bite)

enum State { CHASE, WINDUP, LUNGE, RECOVER }

@export var attack_range: float = 2.4
@export var attack_damage: int = 10
@export var attack_knockback: float = 4.6
@export var windup_duration: float = 0.34
@export var lunge_duration: float = 0.18
@export var lunge_speed: float = 13.0
@export var recover_duration: float = 0.46

@onready var attack_hitbox: HitboxComponent = $Visual/AttackHitbox
@onready var bite_mesh: MeshInstance3D = $Visual/BiteMesh

var is_broodling: bool = false

var _state: State = State.CHASE
var _state_timer: float = 0.0
var _lunge_dir: Vector3 = Vector3.FORWARD
var _weave_phase: float = 0.0
var _weave_sign: float = 1.0
var _mandible_l: Node3D
var _mandible_r: Node3D
var _leg_pivots_l: Array = []
var _leg_pivots_r: Array = []
var _windup_glow: Color = Color(0.28, 0.96, 0.42)


func _apply_variant_config() -> void:
	trophy_category = "spider"
	if variant_id == "venomfang":
		enemy_name = "Venomfang Weaver"
		element_type = "poison"
		xp_reward = 38
		_windup_glow = Color(0.36, 1.0, 0.24)
	elif variant_id == "cinder":
		enemy_name = "Cinder Widow"
		element_type = "fire"
		lunge_speed = 14.0
		xp_reward = 38
		_windup_glow = Color(1.0, 0.46, 0.10)


func configure_as_broodling() -> void:
	is_broodling = true
	if not enemy_name.ends_with("(Brood)"):
		enemy_name = "%s (Brood)" % enemy_name
	xp_reward = 0
	drops_loot = false
	if visual:
		visual.scale = Vector3.ONE * 0.86
	_update_hp_label()


func _upgrade_visual_model() -> void:
	if visual == null:
		return

	var chitin_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.16, 0.14, 0.20, 1.0), 0.22, 0.44)
	var leg_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.22, 0.18, 0.26, 1.0), 0.18, 0.50)
	var accent_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.32, 0.96, 0.44, 1.0), 0.12, 0.28, Color(0.24, 0.95, 0.36, 1.0), 2.4
	)
	var fang_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.76, 0.96, 0.62, 1.0), 0.25, 0.35, Color(0.26, 0.88, 0.34, 1.0), 1.1
	)

	if variant_id == "venomfang":
		chitin_mat = LowPolyMeshes.make_mat(Color(0.10, 0.20, 0.12, 1.0), 0.24, 0.40)
		leg_mat = LowPolyMeshes.make_mat(Color(0.15, 0.32, 0.14, 1.0), 0.18, 0.46)
		accent_mat = LowPolyMeshes.make_mat(
			Color(0.42, 1.0, 0.22, 1.0), 0.10, 0.20, Color(0.30, 0.98, 0.18, 1.0), 3.0
		)
		fang_mat = accent_mat
	elif variant_id == "cinder":
		chitin_mat = LowPolyMeshes.make_mat(Color(0.16, 0.10, 0.10, 1.0), 0.28, 0.42)
		leg_mat = LowPolyMeshes.make_mat(Color(0.26, 0.14, 0.12, 1.0), 0.24, 0.48)
		accent_mat = LowPolyMeshes.make_mat(
			Color(1.0, 0.48, 0.10, 1.0), 0.15, 0.24, Color(1.0, 0.36, 0.06, 1.0), 3.0
		)
		fang_mat = accent_mat

	# 1. Bulbous faceted abdomen (BodyMesh — receives hit-flash & status glow!)
	if body_mesh:
		LowPolyMeshes.swap_mesh(
			body_mesh,
			LowPolyMeshes.lathe("spider_abdomen", [
				Vector3(0.06, -0.34, 0.74),
				Vector3(0.26, -0.22, 0.86),
				Vector3(0.38, -0.02, 1.00),
				Vector3(0.32, 0.20, 1.08),
				Vector3(0.16, 0.32, 1.04),
				Vector3(0.0, 0.37, 1.02),
			], 7, 1.04, 1.18, false, true),
			chitin_mat.duplicate()
		)
		body_mesh.position = Vector3(0.0, 0.46, 0.30)
		body_mesh.rotation_degrees = Vector3(72.0, 0.0, 0.0)

		# Dorsal glowing diamond marking on abdomen
		LowPolyMeshes.add_detail(
			body_mesh, "VenomMark",
			LowPolyMeshes.crystal("spider_mark", 0.16, 0.30, 4),
			accent_mat, Vector3(0.0, 0.02, -0.34), Vector3(0.0, 0.0, 0.0), Vector3(1.0, 1.0, 0.42)
		)

		if variant_id == "venomfang":
			# Swollen glowing twin toxic venom sacs bulging from the abdomen sides
			var sac_mesh: ArrayMesh = LowPolyMeshes.lathe("spider_venom_sac", [
				Vector3(0.0, -0.15, 0.86),
				Vector3(0.16, -0.03, 1.04),
				Vector3(0.14, 0.10, 1.08),
				Vector3(0.0, 0.18, 1.12),
			], 6, 1.0, 1.0, false, false)
			LowPolyMeshes.add_detail(body_mesh, "VenomSacL", sac_mesh, accent_mat, Vector3(-0.32, 0.04, -0.08))
			LowPolyMeshes.add_detail(body_mesh, "VenomSacR", sac_mesh, accent_mat, Vector3(0.32, 0.04, -0.08))
		elif variant_id == "cinder":
			# Jagged volcanic magma dorsal spikes along the back + fire & smoke trail!
			var sp_mesh: ArrayMesh = LowPolyMeshes.crystal("spider_cinder_spike", 0.08, 0.34, 4)
			LowPolyMeshes.add_detail(body_mesh, "MagmaSpike1", sp_mesh, accent_mat, Vector3(0.0, 0.10, -0.38), Vector3(-70.0, 0.0, 0.0))
			LowPolyMeshes.add_detail(body_mesh, "MagmaSpike2", sp_mesh, accent_mat, Vector3(-0.18, -0.02, -0.32), Vector3(-68.0, 0.0, 22.0), Vector3.ONE * 0.82)
			LowPolyMeshes.add_detail(body_mesh, "MagmaSpike3", sp_mesh, accent_mat, Vector3(0.18, -0.02, -0.32), Vector3(-68.0, 0.0, -22.0), Vector3.ONE * 0.82)
			var fire_vfx: Node3D = ElementalVFX.attach_element_vfx(body_mesh, "fire", 0.22, false, "VariantAuraVFX")
			if fire_vfx:
				fire_vfx.position = Vector3(0.0, 0.02, -0.26)

	# 2. Chiseled armored cephalothorax (head + chest)
	var thorax: MeshInstance3D = LowPolyMeshes.add_detail(
		visual, "ThoraxMesh",
		LowPolyMeshes.beveled_block("spider_thorax", Vector3(0.46, 0.30, 0.48), 0.065, Vector2(0.86, 0.90), Vector2(1.06, 1.04)),
		chitin_mat, Vector3(0.0, 0.38, -0.20)
	)
	if thorax:
		# 6 glowing spider eyes across the brow
		var eye_offsets: Array = [
			Vector3(-0.07, 0.05, -0.23),
			Vector3(0.07, 0.05, -0.23),
			Vector3(-0.15, 0.02, -0.20),
			Vector3(0.15, 0.02, -0.20),
			Vector3(-0.04, -0.02, -0.24),
			Vector3(0.04, -0.02, -0.24),
		]
		for i in range(eye_offsets.size()):
			var eye_r: float = 0.042 if i < 2 else 0.028
			LowPolyMeshes.add_detail(
				thorax, "Eye_%d" % i,
				LowPolyMeshes.crystal("spider_eye_%d" % (0 if i < 2 else 1), eye_r, eye_r * 1.8, 4),
				accent_mat, eye_offsets[i]
			)

	# 3. Articulated snapping mandibles (+ dripping acid VFX for Venomfang Weaver!)
	var fang_scale: Vector3 = Vector3.ONE * (1.22 if variant_id == "venomfang" else 1.0)
	_mandible_l = Node3D.new()
	_mandible_l.name = "MandibleL"
	_mandible_l.position = Vector3(-0.13, 0.30, -0.40)
	visual.add_child(_mandible_l)
	LowPolyMeshes.add_detail(
		_mandible_l, "FangL",
		LowPolyMeshes.curved_horn("spider_fang_l", 0.28, 0.055, 0.012, Vector3(0.09, 0.0, -0.06), 3, 4),
		fang_mat, Vector3.ZERO, Vector3(-75.0, 12.0, 0.0), fang_scale
	)

	_mandible_r = Node3D.new()
	_mandible_r.name = "MandibleR"
	_mandible_r.position = Vector3(0.13, 0.30, -0.40)
	visual.add_child(_mandible_r)
	LowPolyMeshes.add_detail(
		_mandible_r, "FangR",
		LowPolyMeshes.curved_horn("spider_fang_r", 0.28, 0.055, 0.012, Vector3(-0.09, 0.0, -0.06), 3, 4),
		fang_mat, Vector3.ZERO, Vector3(-75.0, -12.0, 0.0), fang_scale
	)

	if variant_id == "venomfang":
		var drip_vfx: Node3D = ElementalVFX.attach_element_vfx(visual, "poison", 0.16, false, "VariantAuraVFX")
		if drip_vfx:
			drip_vfx.position = Vector3(0.0, 0.30, -0.52)

	# 4. 8 articulated two-segment low-poly legs (4 left, 4 right)
	_leg_pivots_l.clear()
	_leg_pivots_r.clear()
	var z_slots: Array = [-0.28, -0.10, 0.08, 0.26]
	var yaw_angles: Array = [-36.0, -12.0, 14.0, 38.0]
	var femur_mesh: ArrayMesh = LowPolyMeshes.lathe("spider_femur", [
		Vector3(0.052, 0.0, 0.86),
		Vector3(0.036, 0.44, 1.04),
	], 5)
	var tibia_mesh: ArrayMesh = LowPolyMeshes.lathe("spider_tibia", [
		Vector3(0.038, 0.0, 1.02),
		Vector3(0.014, 0.56, 0.80),
	], 5)

	for i in range(4):
		for side_sign in [-1.0, 1.0]:
			var pivot: Node3D = Node3D.new()
			pivot.name = "SpiderLeg_%s_%d" % ["L" if side_sign < 0.0 else "R", i]
			pivot.position = Vector3(side_sign * 0.20, 0.36, z_slots[i])
			pivot.rotation_degrees = Vector3(0.0, side_sign * yaw_angles[i], 0.0)
			visual.add_child(pivot)

			var femur: MeshInstance3D = LowPolyMeshes.add_detail(
				pivot, "Femur", femur_mesh, leg_mat,
				Vector3.ZERO, Vector3(0.0, 0.0, -side_sign * 56.0)
			)
			if femur:
				LowPolyMeshes.add_detail(
					femur, "Tibia", tibia_mesh, chitin_mat,
					Vector3(0.0, 0.42, 0.0), Vector3(0.0, 0.0, -side_sign * 96.0)
				)
			if side_sign < 0.0:
				_leg_pivots_l.append(pivot)
			else:
				_leg_pivots_r.append(pivot)

	# 5. Faceted elemental bite flash mesh
	if bite_mesh:
		var bite_mat: StandardMaterial3D = null
		if variant_id != "base":
			var bcol: Color = ElementalVFX.get_element_color(element_type)
			bite_mat = LowPolyMeshes.make_mat(Color(bcol.r, bcol.g, bcol.b, 0.68), 0.0, 0.3, bcol, 2.4, true)
		LowPolyMeshes.swap_mesh(
			bite_mesh,
			LowPolyMeshes.beveled_block("spider_bite_arc", Vector3(1.1, 0.10, 0.85), 0.03, Vector2(0.75, 0.72), Vector2(1.0, 1.0)),
			bite_mat
		)

	SpiderRealism.enhance(self, variant_id)


func _on_enemy_ready() -> void:
	_weave_phase = randf() * TAU
	_weave_sign = 1.0 if randf() > 0.5 else -1.0
	attack_hitbox.damage = attack_damage
	attack_hitbox.knockback_force = attack_knockback
	attack_hitbox.team = "enemy"
	attack_hitbox.owner_id = 0
	attack_hitbox.damage_type = element_type
	if variant_id == "venomfang":
		attack_hitbox.status_duration = 4.0
		attack_hitbox.status_tick_damage = 4
	elif variant_id == "cinder":
		attack_hitbox.status_duration = 3.0
		attack_hitbox.status_tick_damage = 4
	if bite_mesh:
		bite_mesh.visible = false
	if is_broodling and visual:
		visual.scale = Vector3.ONE * 0.86


func _on_difficulty_scaled(damage_mult: float) -> void:
	attack_damage = maxi(1, int(round(attack_damage * damage_mult)))
	if attack_hitbox:
		attack_hitbox.damage = attack_damage


func _update_walk_motion(delta: float) -> void:
	if visual == null:
		return
	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	var base_scale: float = 0.86 if is_broodling else 1.0
	if horiz_speed > 0.25:
		_walk_phase += delta * clampf(horiz_speed * 3.6, 10.0, 22.0)
		var step_idx: int = int(floor(_walk_phase / (PI * 1.5)))
		if step_idx != _prev_enemy_step_idx and is_on_floor():
			_prev_enemy_step_idx = step_idx
			SoundManager.play_enemy_step("chitin", global_position, false)
		visual.position.y = lerpf(visual.position.y, absf(sin(_walk_phase)) * 0.04, 16.0 * delta)
		for i in range(_leg_pivots_l.size()):
			var phase_l: float = _walk_phase + float(i) * 1.45
			var phase_r: float = phase_l + PI
			var lp: Node3D = _leg_pivots_l[i]
			var rp: Node3D = _leg_pivots_r[i]
			lp.rotation.z = sin(phase_l) * 0.22
			lp.rotation.x = cos(phase_l) * 0.16
			rp.rotation.z = -sin(phase_r) * 0.22
			rp.rotation.x = cos(phase_r) * 0.16
	else:
		visual.position.y = lerpf(visual.position.y, 0.0, 12.0 * delta)
		for i in range(_leg_pivots_l.size()):
			var lp: Node3D = _leg_pivots_l[i]
			var rp: Node3D = _leg_pivots_r[i]
			lp.rotation.z = lerpf(lp.rotation.z, 0.0, 10.0 * delta)
			lp.rotation.x = lerpf(lp.rotation.x, 0.0, 10.0 * delta)
			rp.rotation.z = lerpf(rp.rotation.z, 0.0, 10.0 * delta)
			rp.rotation.x = lerpf(rp.rotation.x, 0.0, 10.0 * delta)

	if _state == State.WINDUP:
		visual.scale = visual.scale.lerp(Vector3(base_scale * 1.12, base_scale * 0.80, base_scale * 1.08), 14.0 * delta)
	elif not health.is_dead:
		visual.scale = visual.scale.lerp(Vector3.ONE * base_scale, 10.0 * delta)


func _tick_ai(delta: float, target: Node3D) -> void:
	var spd_mult: float = get_speed_multiplier()

	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
		return

	var to_target: Vector3 = target.global_position - global_position
	to_target.y = 0.0
	var dist: float = to_target.length()
	var dir: Vector3 = to_target.normalized() if dist > 0.001 else _facing_dir

	match _state:
		State.CHASE:
			_weave_phase += delta * 4.5
			var strafe: Vector3 = Vector3(-dir.z, 0.0, dir.x) * (sin(_weave_phase) * 0.32 * _weave_sign)
			var move_dir: Vector3 = (dir + strafe).normalized() if dist > 3.0 else dir
			if _mandible_l and _mandible_r:
				_mandible_l.rotation.y = lerpf(_mandible_l.rotation.y, 0.0, 10.0 * delta)
				_mandible_r.rotation.y = lerpf(_mandible_r.rotation.y, 0.0, 10.0 * delta)

			if dist <= attack_range:
				_face_direction(dir, delta * 1.35)
				_start_windup(dir)
			else:
				var steer: Vector3 = compute_avoidance_direction(move_dir, delta, 2.2, 0.40)
				_face_direction(steer, delta * 1.35)
				velocity.x = steer.x * move_speed * spd_mult
				velocity.z = steer.z * move_speed * spd_mult

		State.WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 32.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 32.0 * delta)
			_face_direction(dir, delta * 0.9)
			_lunge_dir = _facing_dir
			_state_timer -= delta * spd_mult
			var t: float = 1.0 - clampf(_state_timer / maxf(0.01, windup_duration), 0.0, 1.0)
			if _mandible_l and _mandible_r:
				_mandible_l.rotation.y = lerpf(0.0, 0.58, t)
				_mandible_r.rotation.y = lerpf(0.0, -0.58, t)
			if _body_material and _hit_flash_timer <= 0.0:
				_body_material.emission_enabled = true
				_body_material.emission = _windup_glow
				_body_material.emission_energy_multiplier = 0.5 + t * 1.5
			if _state_timer <= 0.0:
				_start_lunge()

		State.LUNGE:
			_state_timer -= delta
			velocity.x = _lunge_dir.x * lunge_speed * spd_mult
			velocity.z = _lunge_dir.z * lunge_speed * spd_mult
			if _mandible_l and _mandible_r:
				_mandible_l.rotation.y = lerpf(_mandible_l.rotation.y, -0.25, 22.0 * delta)
				_mandible_r.rotation.y = lerpf(_mandible_r.rotation.y, 0.25, 22.0 * delta)
			if _state_timer <= 0.0:
				_start_recover()

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
			if _mandible_l and _mandible_r:
				_mandible_l.rotation.y = lerpf(_mandible_l.rotation.y, 0.0, 10.0 * delta)
				_mandible_r.rotation.y = lerpf(_mandible_r.rotation.y, 0.0, 10.0 * delta)
			_state_timer -= delta * spd_mult
			if _state_timer <= 0.0:
				_weave_sign *= -1.0
				_state = State.CHASE


func _start_windup(dir: Vector3) -> void:
	_state = State.WINDUP
	_state_timer = windup_duration
	_lunge_dir = dir
	SoundManager.play_enemy_voice("chitin", global_position, false, 0.92)


func _start_lunge() -> void:
	_state = State.LUNGE
	_state_timer = lunge_duration
	if bite_mesh:
		bite_mesh.visible = false
	attack_hitbox.activate()
	SoundManager.play_sfx_at("enemy_bite_snap", global_position, 0.78, 1.10, 0.08)
	SoundManager.play_sfx_at("dash_whoosh", global_position, 0.50, 1.18, 0.07)
	_refresh_status_visual()


func _start_recover() -> void:
	_state = State.RECOVER
	_state_timer = recover_duration
	if bite_mesh:
		bite_mesh.visible = false
	attack_hitbox.deactivate()


func _deactivate_attack_nodes() -> void:
	if attack_hitbox:
		attack_hitbox.deactivate()
	if bite_mesh:
		bite_mesh.visible = false
