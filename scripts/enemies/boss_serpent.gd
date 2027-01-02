class_name BossSerpent
extends EnemyBase
## Act II Boss ("Ophidius the Abyssal Serpent"): Towering hooded temple serpent with
## a multi-segment undulating tail.
## Phase 1: Sinuous pursuit, Coiled Fang Lunge, Tail Whip Sweep, and Abyssal Venom Barrage.
## Phase 2 (<55% HP): Enrages, shifts sunken columns, and adds Serpent Coil Vortex (double radial wave).

signal phase_changed(new_phase: int)

const PROJECTILE_SCENE: PackedScene = preload("res://scenes/combat/projectile.tscn")

enum State {
	CHASE,
	LUNGE_WINDUP,
	LUNGE_STRIKE,
	SWEEP_WINDUP,
	SWEEP_STRIKE,
	BARRAGE_CHARGE,
	VORTEX_CHARGE,
	PHASE_SHIFT,
	RECOVER,
}

@export var lunge_damage: int = 21
@export var sweep_damage: int = 25
@export var spit_damage: int = 15
@export var phase2_hp_ratio: float = 0.55

@onready var lunge_hitbox: HitboxComponent = $Visual/LungeHitbox
@onready var sweep_hitbox: HitboxComponent = $Visual/SweepHitbox
@onready var strike_mesh: MeshInstance3D = $Visual/StrikeMesh
@onready var telegraph_ring: MeshInstance3D = $Visual/TelegraphRing
@onready var shockwave_mesh: MeshInstance3D = $Visual/ShockwaveMesh
@onready var aura_light: OmniLight3D = $Visual/AuraLight
@onready var spit_muzzle: Marker3D = $Visual/SpitMuzzle

var phase: int = 1
var _state: State = State.CHASE
var _state_timer: float = 0.0
var _decision_cooldown: float = 0.9
var _attack_counter: int = 0
var _lunge_dir: Vector3 = Vector3.FORWARD
var _slither_phase: float = 0.0
var _telegraph_mat: StandardMaterial3D
var _head_pivot: Node3D
var _hood_mesh: MeshInstance3D
var _tail_segments: Array = []


func _apply_variant_config() -> void:
	is_boss = true
	trophy_category = "boss_serpent"
	element_type = "poison"


func _upgrade_visual_model() -> void:
	if visual == null:
		return

	var scale_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.08, 0.34, 0.28, 1.0), 0.30, 0.36)
	var belly_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.68, 0.62, 0.34, 1.0), 0.24, 0.48)
	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.92, 0.74, 0.26, 1.0), 0.78, 0.28)
	var glow_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.28, 1.0, 0.78, 1.0), 0.12, 0.22,
		Color(0.18, 0.96, 0.72, 1.0), 3.0
	)
	var eye_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.86, 0.18, 1.0), 0.1, 0.2,
		Color(1.0, 0.74, 0.08, 1.0), 3.4
	)

	# 1. Upright coiled cobra torso/neck (BodyMesh receives hit-flash)
	if body_mesh:
		LowPolyMeshes.swap_mesh(
			body_mesh,
			LowPolyMeshes.lathe("boss_serpent_neck", [
				Vector3(0.92, 0.0, 0.78),
				Vector3(0.76, 0.45, 0.90),
				Vector3(0.58, 1.08, 1.00),
				Vector3(0.52, 1.72, 1.04),
				Vector3(0.46, 2.24, 1.08),
			], 8, 1.05, 0.95, false, true),
			scale_mat.duplicate()
		)
		body_mesh.position = Vector3(0.0, 0.05, 0.0)

		# Ribbed golden ventral belly scales running up the front of the serpent
		var rib_mesh: ArrayMesh = LowPolyMeshes.beveled_block("serpent_belly_rib", Vector3(0.64, 0.16, 0.16), 0.03)
		for i in range(6):
			LowPolyMeshes.add_detail(body_mesh, "BellyScale_%d" % i, rib_mesh, belly_mat, Vector3(0.0, 0.32 + float(i) * 0.30, -0.46 - float(i) * 0.01))

	# 2. Articulated Head + Flared Cobra Hood + Horned Crown + Fangs
	_head_pivot = Node3D.new()
	_head_pivot.name = "HeadPivot"
	_head_pivot.position = Vector3(0.0, 2.35, -0.10)
	visual.add_child(_head_pivot)

	# Wide sculpted cobra hood framing the neck
	_hood_mesh = LowPolyMeshes.add_detail(
		_head_pivot, "CobraHood",
		LowPolyMeshes.shield("serpent_hood", 2.15, 1.65, 0.22),
		scale_mat, Vector3(0.0, -0.32, 0.20), Vector3(12.0, 0.0, 0.0)
	)
	if _hood_mesh:
		LowPolyMeshes.add_detail(_hood_mesh, "HoodGoldL", LowPolyMeshes.beveled_block("serp_h_trim", Vector3(0.16, 1.25, 0.28), 0.03), gold_mat, Vector3(-0.78, 0.02, 0.0), Vector3(0.0, 0.0, -14.0))
		LowPolyMeshes.add_detail(_hood_mesh, "HoodGoldR", LowPolyMeshes.beveled_block("serp_h_trim_r", Vector3(0.16, 1.25, 0.28), 0.03), gold_mat, Vector3(0.78, 0.02, 0.0), Vector3(0.0, 0.0, 14.0))
		LowPolyMeshes.add_detail(_hood_mesh, "HoodSigilL", LowPolyMeshes.crystal("serp_sigil", 0.18, 0.56, 4), glow_mat, Vector3(-0.56, 0.08, -0.14), Vector3(0.0, 0.0, 16.0))
		LowPolyMeshes.add_detail(_hood_mesh, "HoodSigilR", LowPolyMeshes.crystal("serp_sigil_r", 0.18, 0.56, 4), glow_mat, Vector3(0.56, 0.08, -0.14), Vector3(0.0, 0.0, -16.0))

	# Snout & brow
	LowPolyMeshes.add_detail(
		_head_pivot, "SerpentHead",
		LowPolyMeshes.beveled_block("serpent_head", Vector3(0.92, 0.56, 1.38), 0.14, Vector2(0.68, 0.72), Vector2(1.06, 1.02)),
		scale_mat, Vector3(0.0, 0.15, -0.45)
	)
	# Golden temple diadem & swept serpent horns
	LowPolyMeshes.add_detail(
		_head_pivot, "SerpentCrown",
		LowPolyMeshes.crystal("serp_crown_gem", 0.18, 0.48, 5),
		glow_mat, Vector3(0.0, 0.54, -0.35), Vector3(-24.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		_head_pivot, "HornL",
		LowPolyMeshes.curved_horn("serp_horn_l", 0.85, 0.12, 0.025, Vector3(-0.24, 0.18, 0.35), 4, 5),
		gold_mat, Vector3(-0.34, 0.38, -0.22), Vector3(-34.0, 0.0, 16.0)
	)
	LowPolyMeshes.add_detail(
		_head_pivot, "HornR",
		LowPolyMeshes.curved_horn("serp_horn_r", 0.85, 0.12, 0.025, Vector3(0.24, 0.18, 0.35), 4, 5),
		gold_mat, Vector3(0.34, 0.38, -0.22), Vector3(-34.0, 0.0, -16.0)
	)
	# Blazing golden slit eyes
	LowPolyMeshes.add_detail(_head_pivot, "EyeL", LowPolyMeshes.crystal("serp_eye", 0.10, 0.24, 4), eye_mat, Vector3(-0.34, 0.24, -0.96), Vector3(0.0, 0.0, 90.0))
	LowPolyMeshes.add_detail(_head_pivot, "EyeR", LowPolyMeshes.crystal("serp_eye", 0.10, 0.24, 4), eye_mat, Vector3(0.34, 0.24, -0.96), Vector3(0.0, 0.0, 90.0))

	# Twin long venom fangs
	var fang_mesh: ArrayMesh = LowPolyMeshes.curved_horn("serp_fang", 0.44, 0.065, 0.012, Vector3(0.0, -0.14, -0.05), 3, 4)
	LowPolyMeshes.add_detail(_head_pivot, "FangL", fang_mesh, glow_mat, Vector3(-0.22, -0.08, -1.04), Vector3(175.0, 0.0, 0.0))
	LowPolyMeshes.add_detail(_head_pivot, "FangR", fang_mesh, glow_mat, Vector3(0.22, -0.08, -1.04), Vector3(175.0, 0.0, 0.0))

	# 3. Articulated 6-segment trailing serpentine tail
	_tail_segments.clear()
	var seg_radii: Array = [0.76, 0.66, 0.56, 0.46, 0.34, 0.22]
	var prev_z: float = 0.68
	for i in range(seg_radii.size()):
		var r: float = float(seg_radii[i])
		var seg_node: Node3D = Node3D.new()
		seg_node.name = "TailSeg_%d" % i
		seg_node.position = Vector3(0.0, r * 0.62, prev_z)
		visual.add_child(seg_node)

		var seg_mesh: ArrayMesh = LowPolyMeshes.lathe("serp_tail_%d" % i, [
			Vector3(r * 0.72, -0.45, 0.80),
			Vector3(r, 0.0, 1.00),
			Vector3(r * 0.78, 0.48, 0.88),
		], 7)
		LowPolyMeshes.add_detail(seg_node, "Body", seg_mesh, scale_mat, Vector3.ZERO, Vector3(90.0, 0.0, 0.0))
		if i % 2 == 0:
			LowPolyMeshes.add_detail(seg_node, "Ridge", LowPolyMeshes.crystal("serp_ridge", r * 0.24, r * 0.85, 4), gold_mat, Vector3(0.0, r * 0.78, 0.0))
		_tail_segments.append(seg_node)
		prev_z += 0.82

	var aura_vfx: Node3D = ElementalVFX.attach_element_vfx(visual, "poison", 0.48, false, "SerpentAuraVFX")
	if aura_vfx:
		aura_vfx.position = Vector3(0.0, 1.35, -0.25)
	BossRevampSerpent.apply(self)


func _on_enemy_ready() -> void:
	lunge_hitbox.damage = lunge_damage
	lunge_hitbox.knockback_force = 9.5
	lunge_hitbox.team = "enemy"
	lunge_hitbox.owner_id = 0
	lunge_hitbox.damage_type = "poison"
	lunge_hitbox.status_duration = 4.5
	lunge_hitbox.status_tick_damage = 5

	sweep_hitbox.damage = sweep_damage
	sweep_hitbox.knockback_force = 12.5
	sweep_hitbox.team = "enemy"
	sweep_hitbox.owner_id = 0
	sweep_hitbox.damage_type = "frost"
	sweep_hitbox.status_duration = 2.6

	strike_mesh.visible = false
	telegraph_ring.visible = false
	shockwave_mesh.visible = false
	_telegraph_mat = _duplicate_mesh_material(telegraph_ring)

	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)


func _on_difficulty_scaled(damage_mult: float) -> void:
	lunge_damage = maxi(1, int(round(lunge_damage * damage_mult)))
	sweep_damage = maxi(1, int(round(sweep_damage * damage_mult)))
	spit_damage = maxi(1, int(round(spit_damage * damage_mult)))
	if lunge_hitbox:
		lunge_hitbox.damage = lunge_damage
	if sweep_hitbox:
		sweep_hitbox.damage = sweep_damage
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)


func _apply_idle_emission() -> void:
	if _body_material == null:
		return
	if phase >= 2:
		_body_material.emission_enabled = true
		_body_material.emission = Color(0.16, 0.92, 0.72)
		_body_material.emission_energy_multiplier = 0.78
	else:
		_body_material.emission_enabled = false


func _on_health_changed(current: int, max_hp: int) -> void:
	super._on_health_changed(current, max_hp)
	GameState.report_boss_health(enemy_name, current, max_hp, phase, not health.is_dead)
	if phase == 1 and not health.is_dead and float(current) <= float(max_hp) * phase2_hp_ratio:
		_enter_phase_two()


func _on_died(source_id: int) -> void:
	GameState.report_boss_health(enemy_name, 0, health.max_health, phase, false)
	GameState.request_camera_shake(0.65, 0.5)
	super._on_died(source_id)


func _enter_phase_two() -> void:
	phase = 2
	_deactivate_attack_nodes()
	_state = State.PHASE_SHIFT
	_state_timer = 1.0
	health.external_invulnerable = true
	move_speed *= 1.22
	if aura_light:
		aura_light.light_color = Color(0.24, 1.0, 0.86)
		aura_light.light_energy = 4.4
	_refresh_status_visual()
	GameState.request_camera_shake(0.58, 0.70)
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, true)
	GameState.log_event("%s UNCOILS IN FURY! Ancient sunken columns rise from the basin!" % enemy_name)
	phase_changed.emit(2)


func _update_walk_motion(delta: float) -> void:
	if visual == null:
		return
	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	var wave_speed: float = clampf(horiz_speed * 1.45, 3.2, 9.5)
	_slither_phase += delta * wave_speed
	for i in range(_tail_segments.size()):
		var seg: Node3D = _tail_segments[i]
		if not is_instance_valid(seg):
			continue
		var amp: float = 0.24 + float(i) * 0.14
		var ph: float = _slither_phase - float(i) * 0.85
		seg.position.x = sin(ph) * amp
		seg.rotation.y = cos(ph) * 0.34
	if _head_pivot:
		_head_pivot.position.x = sin(_slither_phase + 0.6) * 0.14
		if _state == State.CHASE:
			_head_pivot.rotation.x = lerpf(_head_pivot.rotation.x, 0.0, 8.0 * delta)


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
			if _hood_mesh:
				_hood_mesh.scale = Vector3(1.25 + sin(_state_timer * 20.0) * 0.15, 1.15, 1.0)
			if _state_timer <= 0.0:
				if _hood_mesh:
					_hood_mesh.scale = Vector3.ONE
				health.external_invulnerable = false
				_start_vortex_charge()

		State.CHASE:
			var weave: Vector3 = Vector3(-dir.z, 0.0, dir.x) * sin(_slither_phase * 0.85) * 0.38
			var desired: Vector3 = (dir + weave).normalized() if dist > 4.0 else dir
			var steer: Vector3 = compute_avoidance_direction(desired, delta, 3.2, 0.85)
			_face_direction(steer, delta)
			velocity.x = steer.x * move_speed * spd_mult
			velocity.z = steer.z * move_speed * spd_mult

			_decision_cooldown -= delta * spd_mult * tempo
			if _decision_cooldown <= 0.0:
				_pick_next_attack(dist, dir)

		State.LUNGE_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
			_face_direction(dir, delta * 0.9)
			_lunge_dir = _facing_dir
			_state_timer -= delta * spd_mult * tempo
			var t: float = 1.0 - clampf(_state_timer / 0.56, 0.0, 1.0)
			if _head_pivot:
				_head_pivot.rotation.x = lerpf(0.0, 0.45, t)
				_head_pivot.position.z = lerpf(-0.10, 0.38, t)
			if _state_timer <= 0.0:
				if _head_pivot:
					_head_pivot.rotation.x = -0.35
					_head_pivot.position.z = -0.55
				_state = State.LUNGE_STRIKE
				_state_timer = 0.30
				strike_mesh.visible = false
				lunge_hitbox.activate()
				SoundManager.play_sfx_at("enemy_bite_snap", global_position, 0.96, 0.74, 0.05)
				SoundManager.play_sfx_at("dash_whoosh", global_position, 0.80, 0.86, 0.05)

		State.LUNGE_STRIKE:
			_state_timer -= delta
			velocity.x = _lunge_dir.x * 17.5 * spd_mult
			velocity.z = _lunge_dir.z * 17.5 * spd_mult
			if _state_timer <= 0.0:
				if _head_pivot:
					_head_pivot.position.z = -0.10
				strike_mesh.visible = false
				lunge_hitbox.deactivate()
				_start_recover(0.58)

		State.SWEEP_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
			_state_timer -= delta * spd_mult * tempo
			var t: float = 1.0 - clampf(_state_timer / 0.80, 0.0, 1.0)
			telegraph_ring.scale = Vector3(lerpf(0.3, 1.0, t), 1.0, lerpf(0.3, 1.0, t))
			if _telegraph_mat:
				_telegraph_mat.albedo_color = Color(0.24, 0.96, 0.78, 0.35 + t * 0.42)
				_telegraph_mat.emission_energy_multiplier = 1.5 + t * 2.5
			if _state_timer <= 0.0:
				_state = State.SWEEP_STRIKE
				_state_timer = 0.24
				telegraph_ring.visible = false
				shockwave_mesh.visible = false
				shockwave_mesh.scale = Vector3(0.45, 1.0, 0.45)
				sweep_hitbox.activate()
				GameState.request_camera_shake(0.48, 0.28)
				SoundManager.play_sfx_at("boss_slam", global_position, 0.92, 1.08, 0.05)

		State.SWEEP_STRIKE:
			velocity.x = 0.0
			velocity.z = 0.0
			_state_timer -= delta
			visual.rotation.y += delta * 14.0
			var t: float = 1.0 - clampf(_state_timer / 0.24, 0.0, 1.0)
			shockwave_mesh.scale = Vector3(lerpf(0.45, 1.12, t), 1.0, lerpf(0.45, 1.12, t))
			if _state_timer <= 0.0:
				shockwave_mesh.visible = false
				sweep_hitbox.deactivate()
				_start_recover(0.72)

		State.BARRAGE_CHARGE:
			velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
			_face_direction(dir, delta)
			_state_timer -= delta * spd_mult * tempo
			if _hood_mesh:
				var t: float = 1.0 - clampf(_state_timer / 0.58, 0.0, 1.0)
				_hood_mesh.scale = Vector3(1.0 + t * 0.28, 1.0 + t * 0.12, 1.0)
			if _state_timer <= 0.0:
				if _hood_mesh:
					_hood_mesh.scale = Vector3.ONE
				_fire_abyssal_barrage(dir)
				_start_recover(0.68)

		State.VORTEX_CHARGE:
			velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
			_state_timer -= delta * spd_mult
			var t: float = 1.0 - clampf(_state_timer / 0.72, 0.0, 1.0)
			telegraph_ring.scale = Vector3(lerpf(0.25, 0.82, t), 1.0, lerpf(0.25, 0.82, t))
			if _state_timer <= 0.0:
				telegraph_ring.visible = false
				_fire_serpent_vortex()
				GameState.request_camera_shake(0.42, 0.26)
				_start_recover(0.85)

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
			_state_timer -= delta * spd_mult * tempo
			if _state_timer <= 0.0:
				_state = State.CHASE
				_decision_cooldown = 0.56 if phase >= 2 else 0.84


func _pick_next_attack(dist: float, dir: Vector3) -> void:
	_attack_counter += 1
	if phase >= 2 and _attack_counter % 3 == 0:
		_start_vortex_charge()
		return
	if dist <= 5.0:
		if _attack_counter % 2 == 0:
			_start_sweep_windup()
		else:
			_state = State.LUNGE_WINDUP
			_state_timer = 0.56
			_lunge_dir = dir
	else:
		if _attack_counter % 3 == 0:
			_state = State.LUNGE_WINDUP
			_state_timer = 0.56
			_lunge_dir = dir
		else:
			_state = State.BARRAGE_CHARGE
			_state_timer = 0.58


func _start_sweep_windup() -> void:
	_state = State.SWEEP_WINDUP
	_state_timer = 0.80
	telegraph_ring.visible = false
	telegraph_ring.scale = Vector3(0.3, 1.0, 0.3)


func _start_vortex_charge() -> void:
	_state = State.VORTEX_CHARGE
	_state_timer = 0.72
	telegraph_ring.visible = false
	telegraph_ring.scale = Vector3(0.25, 1.0, 0.25)


func _start_recover(duration: float) -> void:
	_state = State.RECOVER
	_state_timer = duration


func _fire_abyssal_barrage(aim_dir: Vector3) -> void:
	SoundManager.play_enemy_cast("poison", global_position, true)
	var count: int = 6 if phase >= 2 else 4
	var step: float = deg_to_rad(13.0)
	var half: float = float(count - 1) * 0.5
	for i in range(count):
		var ang: float = (float(i) - half) * step
		var is_frost: bool = (i % 2 == 1)
		_spawn_serpent_bolt(aim_dir.rotated(Vector3.UP, ang), 14.2 if phase == 1 else 15.8, "frost" if is_frost else "poison")


func _fire_serpent_vortex() -> void:
	SoundManager.play_enemy_cast("lightning", global_position, true)
	var count: int = 10
	for i in range(count):
		var a1: float = (TAU / float(count)) * float(i)
		_spawn_serpent_bolt(Vector3(sin(a1), 0.0, cos(a1)), 12.6, "poison")
		var a2: float = a1 + (TAU / float(count)) * 0.5
		_spawn_serpent_bolt(Vector3(sin(a2), 0.0, cos(a2)), 9.6, "lightning")


func _spawn_serpent_bolt(shot_dir: Vector3, spd: float, elem: String) -> void:
	var bolt: Projectile = PROJECTILE_SCENE.instantiate() as Projectile
	get_tree().current_scene.add_child(bolt)
	bolt.global_position = spit_muzzle.global_position
	var cfg: Dictionary = {
		"id": elem,
		"color": ElementalVFX.get_element_color(elem),
		"speed": spd,
		"lifetime": 2.8,
		"knockback": 4.6,
		"scale_mult": 1.38,
	}
	if elem == "poison":
		cfg["poison_duration"] = 4.2
		cfg["poison_dps"] = 5
	elif elem == "frost":
		cfg["slow_duration"] = 2.6
	elif elem == "lightning":
		cfg["shock_duration"] = 1.6
	bolt.setup(shot_dir, "enemy", 0, spit_damage, cfg)


func _deactivate_attack_nodes() -> void:
	if lunge_hitbox:
		lunge_hitbox.deactivate()
	if sweep_hitbox:
		sweep_hitbox.deactivate()
	if strike_mesh:
		strike_mesh.visible = false
	if telegraph_ring:
		telegraph_ring.visible = false
	if shockwave_mesh:
		shockwave_mesh.visible = false
