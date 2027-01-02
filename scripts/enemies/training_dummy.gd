class_name TrainingDummy
extends CharacterBody3D
## Interactive weapon & element test dummy supporting all 5 elemental effects
## (Fire Burn, Frost Chill, Lightning Shock/Chain, Poison DoT, Void Pull & Rift),
## live rolling DPS & Last-Hit readout, spring wobble feedback, and automatic reset.

@export var dummy_name: String = "Training Dummy"
@export var xp_reward: int = 0
@export var respawn_delay: float = 1.6
@export var knockback_friction: float = 22.0
@export var is_armored_dummy: bool = false

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var visual: Node3D = $Visual
@onready var body_mesh: MeshInstance3D = $Visual/BodyMesh
@onready var crossbar_mesh: MeshInstance3D = $Visual/CrossbarMesh
@onready var hp_label: Label3D = $HpLabel

var _spawn_position: Vector3 = Vector3.ZERO
var _knockback_velocity: Vector3 = Vector3.ZERO
var _hit_flash_timer: float = 0.0
var _chill_timer: float = 0.0
var _burn_timer: float = 0.0
var _burn_dps: int = 5
var _burn_tick_accum: float = 0.0
var _poison_timer: float = 0.0
var _poison_dps: int = 6
var _poison_tick_accum: float = 0.0
var _shock_timer: float = 0.0
var _void_timer: float = 0.0
var _void_dps: int = 7
var _void_tick_accum: float = 0.0
var _respawn_timer: float = 0.0
var _combat_idle_timer: float = 0.0
var _pull_idle_timer: float = 0.0

var _material: StandardMaterial3D = null
var _status_vfx_node: Node3D = null
var _status_vfx_elem: String = ""

var _wobble_x: float = 0.0
var _wobble_z: float = 0.0
var _wobble_vx: float = 0.0
var _wobble_vz: float = 0.0

var _time_s: float = 0.0
var _last_hit_dmg: int = 0
var _dmg_events: Array = [] # Array of {"t": float, "amt": int}
var _label_refresh_accum: float = 0.0


func configure_dummy(label_name: String, max_hp: int = 1200, armor_def: int = 0, armored: bool = false) -> void:
	dummy_name = label_name
	is_armored_dummy = armored
	if health:
		health.max_health = maxi(100, max_hp)
		health.damage_reduction = maxi(0, armor_def)
		health.reset_health()
	if is_inside_tree():
		_build_dummy_visual()
		_update_label()


func _ready() -> void:
	add_to_group("enemies")
	add_to_group("training_dummies")
	_spawn_position = global_position
	_build_dummy_visual()

	health.health_changed.connect(_on_health_changed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	if hp_label:
		hp_label.position = Vector3(0.0, 2.38, 0.0)
		hp_label.font_size = 32
		hp_label.outline_size = 8
	_update_label()


func _build_dummy_visual() -> void:
	if visual == null:
		return
	for child in visual.get_children():
		if child != body_mesh and child != crossbar_mesh:
			child.queue_free()

	var wood_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.42, 0.27, 0.16, 1.0), 0.05, 0.84)
	var straw_col: Color = Color(0.56, 0.58, 0.64, 1.0) if is_armored_dummy else Color(0.76, 0.60, 0.34, 1.0)
	var burlap_mat: StandardMaterial3D = LowPolyMeshes.make_mat(straw_col, 0.55 if is_armored_dummy else 0.04, 0.42 if is_armored_dummy else 0.84)
	var red_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.84, 0.18, 0.16, 1.0), 0.08, 0.64)
	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.95, 0.78, 0.28, 1.0), 0.45, 0.38)
	var iron_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.44, 0.48, 0.56, 1.0), 0.72, 0.34)

	if body_mesh:
		_material = LowPolyMeshes.swap_mesh(
			body_mesh,
			LowPolyMeshes.lathe("dummy_torso_v2", [
				Vector3(0.24, -0.42, 0.82),
				Vector3(0.42, -0.24, 0.94),
				Vector3(0.44, 0.18, 1.02),
				Vector3(0.36, 0.42, 1.06),
				Vector3(0.16, 0.48, 1.08),
			], 10, 1.06, 0.88),
			burlap_mat
		)
		body_mesh.position = Vector3(0.0, 1.08, 0.0)

	if crossbar_mesh:
		LowPolyMeshes.swap_mesh(
			crossbar_mesh,
			LowPolyMeshes.beveled_block("dummy_arms_v2", Vector3(1.48, 0.16, 0.16), 0.03),
			wood_mat
		)
		crossbar_mesh.position = Vector3(0.0, 1.24, 0.0)

	# Heavy oak base stand + central support stake
	LowPolyMeshes.add_detail(
		visual, "BaseCrossA",
		LowPolyMeshes.beveled_block("dummy_base_a", Vector3(1.12, 0.12, 0.22), 0.02),
		wood_mat, Vector3(0.0, 0.06, 0.0)
	)
	LowPolyMeshes.add_detail(
		visual, "BaseCrossB",
		LowPolyMeshes.beveled_block("dummy_base_b", Vector3(0.22, 0.12, 1.12), 0.02),
		wood_mat, Vector3(0.0, 0.06, 0.0)
	)
	LowPolyMeshes.add_detail(
		visual, "CenterPost",
		LowPolyMeshes.lathe("dummy_post", [Vector3(0.11, 0.0, 0.85), Vector3(0.09, 1.72, 1.0)], 8),
		wood_mat, Vector3(0.0, 0.05, 0.0)
	)

	# Painted red & gold bullseye target rings on front and back of chest
	for sz in [-1.0, 1.0]:
		LowPolyMeshes.add_detail(
			visual, "TargetOuter_%s" % str(sz),
			LowPolyMeshes.lathe("dummy_tgt_o", [Vector3(0.26, -0.02, 1.0), Vector3(0.26, 0.02, 1.0)], 12),
			red_mat, Vector3(0.0, 1.12, sz * 0.37), Vector3(90.0, 0.0, 0.0)
		)
		LowPolyMeshes.add_detail(
			visual, "TargetCenter_%s" % str(sz),
			LowPolyMeshes.lathe("dummy_tgt_c", [Vector3(0.12, -0.03, 1.0), Vector3(0.12, 0.03, 1.0)], 10),
			gold_mat, Vector3(0.0, 1.12, sz * 0.38), Vector3(90.0, 0.0, 0.0)
		)

	# Head: burlap straw sack OR armored knight helm + steel pauldrons
	var head_mat: StandardMaterial3D = iron_mat if is_armored_dummy else LowPolyMeshes.make_mat(Color(0.80, 0.68, 0.44, 1.0), 0.04, 0.86)
	LowPolyMeshes.add_detail(
		visual, "DummyHead",
		LowPolyMeshes.sculpted_sphere("dummy_head", 0.24, 0.26, 0.24, 8, 12),
		head_mat, Vector3(0.0, 1.78, 0.0)
	)
	if is_armored_dummy:
		LowPolyMeshes.add_detail(visual, "HelmCrest", LowPolyMeshes.beveled_block("dummy_crest", Vector3(0.08, 0.20, 0.42), 0.02), gold_mat, Vector3(0.0, 2.04, 0.0))
		LowPolyMeshes.add_detail(visual, "PauldronL", LowPolyMeshes.sculpted_sphere("dummy_pl", 0.22, 0.16, 0.22, 7, 10), iron_mat, Vector3(-0.52, 1.34, 0.0))
		LowPolyMeshes.add_detail(visual, "PauldronR", LowPolyMeshes.sculpted_sphere("dummy_pr", 0.22, 0.16, 0.22, 7, 10), iron_mat, Vector3(0.52, 1.34, 0.0))
	else:
		LowPolyMeshes.add_detail(visual, "HatBrim", LowPolyMeshes.lathe("dummy_hat", [Vector3(0.32, 0.0, 0.9), Vector3(0.18, 0.22, 1.05), Vector3(0.0, 0.30, 1.1)], 8), red_mat, Vector3(0.0, 1.94, 0.0))


func _physics_process(delta: float) -> void:
	_time_s += delta
	_combat_idle_timer += delta
	_pull_idle_timer += delta

	var status_changed: bool = false
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if _hit_flash_timer <= 0.0:
			_refresh_status_visual()

	if _chill_timer > 0.0:
		_chill_timer = maxf(0.0, _chill_timer - delta)
		if _chill_timer <= 0.0:
			status_changed = true

	if _shock_timer > 0.0:
		_shock_timer = maxf(0.0, _shock_timer - delta)
		if _shock_timer <= 0.0:
			status_changed = true

	if _burn_timer > 0.0 and not health.is_dead:
		_burn_timer = maxf(0.0, _burn_timer - delta)
		_burn_tick_accum += delta
		if _burn_tick_accum >= 0.65:
			_burn_tick_accum -= 0.65
			var dmg_b: int = maxi(1, int(round(float(_burn_dps) * 0.65)))
			if health.take_dot_damage(dmg_b, 1):
				_record_damage_sample(dmg_b)
				DamageNumber.spawn(self, dmg_b, 2.05, Color(1.0, 0.48, 0.14))
		if _burn_timer <= 0.0:
			status_changed = true

	if _poison_timer > 0.0 and not health.is_dead:
		_poison_timer = maxf(0.0, _poison_timer - delta)
		_poison_tick_accum += delta
		if _poison_tick_accum >= 0.65:
			_poison_tick_accum -= 0.65
			var dmg_p: int = maxi(1, int(round(float(_poison_dps) * 0.65)))
			if health.take_dot_damage(dmg_p, 1):
				_record_damage_sample(dmg_p)
				DamageNumber.spawn(self, dmg_p, 2.05, Color(0.38, 1.0, 0.28))
		if _poison_timer <= 0.0:
			status_changed = true

	if _void_timer > 0.0 and not health.is_dead:
		_void_timer = maxf(0.0, _void_timer - delta)
		_void_tick_accum += delta
		if _void_tick_accum >= 0.65:
			_void_tick_accum -= 0.65
			var dmg_v: int = maxi(1, int(round(float(_void_dps) * 0.65)))
			if health.take_dot_damage(dmg_v, 1):
				_record_damage_sample(dmg_v)
				DamageNumber.spawn(self, dmg_v, 2.05, Color(0.80, 0.34, 1.0))
		if _void_timer <= 0.0:
			status_changed = true

	if status_changed:
		_refresh_status_visual()
		_sync_status_vfx()
		_update_label()

	# Damped spring recoil wobble on visual
	if visual:
		_wobble_vx += (-_wobble_x * 135.0 - _wobble_vx * 11.5) * delta
		_wobble_vz += (-_wobble_z * 135.0 - _wobble_vz * 11.5) * delta
		_wobble_x += _wobble_vx * delta
		_wobble_z += _wobble_vz * delta
		visual.rotation.x = clampf(_wobble_x, -0.42, 0.42)
		visual.rotation.z = clampf(_wobble_z, -0.42, 0.42)

	if health.is_dead:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_respawn()
		return

	# Auto-heal after 4.5s out of combat so players can test combos back-to-back
	if _combat_idle_timer >= 4.5 and health.current_health < health.max_health:
		health.reset_health()
		_dmg_events.clear()
		_last_hit_dmg = 0
		_update_label()

	# Smoothly glide back toward original training post after knockback / Void pull stops
	var return_vel: Vector3 = Vector3.ZERO
	if _pull_idle_timer >= 2.6:
		var to_home: Vector3 = _spawn_position - global_position
		to_home.y = 0.0
		if to_home.length() > 0.12:
			return_vel = to_home.normalized() * minf(4.2, to_home.length() * 2.4)

	var chill_mult: float = 0.48 if _chill_timer > 0.0 else (0.76 if _shock_timer > 0.0 else 1.0)
	velocity.x = _knockback_velocity.x * chill_mult + return_vel.x
	velocity.z = _knockback_velocity.z * chill_mult + return_vel.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - 24.0 * delta
	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, knockback_friction * delta)
	move_and_slide()

	# Refresh rolling DPS display periodically while active
	if not _dmg_events.is_empty():
		_label_refresh_accum += delta
		if _label_refresh_accum >= 0.25:
			_label_refresh_accum = 0.0
			_update_label()


func apply_chill(duration: float) -> void:
	apply_elemental_effect("frost", duration, 0)


func apply_elemental_effect(elem_type: String, duration: float, tick_damage: int = 0) -> void:
	if health.is_dead:
		return
	match elem_type:
		"fire":
			_burn_timer = maxf(_burn_timer, maxf(2.0, duration))
			_burn_dps = maxi(_burn_dps, tick_damage if tick_damage > 0 else 5)
		"frost":
			_chill_timer = maxf(_chill_timer, maxf(2.0, duration))
		"lightning":
			_shock_timer = maxf(_shock_timer, maxf(1.2, duration))
		"poison":
			_poison_timer = maxf(_poison_timer, maxf(3.0, duration))
			_poison_dps = maxi(_poison_dps, tick_damage if tick_damage > 0 else 6)
		"void":
			_void_timer = maxf(_void_timer, maxf(3.0, duration))
			_void_dps = maxi(_void_dps, tick_damage if tick_damage > 0 else 7)
		_:
			return
	_combat_idle_timer = 0.0
	_refresh_status_visual()
	_sync_status_vfx()
	_update_label()


func apply_void_pull(pull_velocity: Vector3, delta: float) -> void:
	if health.is_dead:
		return
	_pull_idle_timer = 0.0
	_combat_idle_timer = 0.0
	var pull_mult: float = 0.72 if is_armored_dummy else 1.05
	var flat_pull: Vector3 = Vector3(pull_velocity.x, 0.0, pull_velocity.z) * pull_mult
	_knockback_velocity = _knockback_velocity.lerp(flat_pull, clampf(14.0 * delta, 0.0, 1.0))


func on_void_aura_hit(amount: int, closeness: float) -> void:
	if health.is_dead:
		return
	_combat_idle_timer = 0.0
	_pull_idle_timer = 0.0
	_hit_flash_timer = maxf(_hit_flash_timer, 0.09)
	_wobble_vx += randf_range(-1.4, 1.4) * (0.5 + closeness)
	_wobble_vz += randf_range(-1.4, 1.4) * (0.5 + closeness)
	_record_damage_sample(amount)
	_refresh_status_visual()
	_update_label()


func reset_dummy() -> void:
	_respawn()
	_dmg_events.clear()
	_last_hit_dmg = 0
	_combat_idle_timer = 0.0
	_pull_idle_timer = 0.0
	_update_label()


func _record_damage_sample(amount: int) -> void:
	if amount <= 0:
		return
	_combat_idle_timer = 0.0
	_last_hit_dmg = amount
	_dmg_events.append({"t": _time_s, "amt": amount})
	_prune_damage_samples()


func _prune_damage_samples() -> void:
	var cutoff: float = _time_s - 4.0
	while not _dmg_events.is_empty() and float(_dmg_events[0]["t"]) < cutoff:
		_dmg_events.pop_front()


func _compute_rolling_dps() -> float:
	_prune_damage_samples()
	if _dmg_events.is_empty():
		return 0.0
	var total: float = 0.0
	for ev in _dmg_events:
		total += float(ev["amt"])
	var span: float = maxf(1.0, _time_s - float(_dmg_events[0]["t"]))
	return total / minf(4.0, span)


func _get_dominant_status_element() -> String:
	if _void_timer > 0.0:
		return "void"
	if _poison_timer > 0.0:
		return "poison"
	if _burn_timer > 0.0:
		return "fire"
	if _shock_timer > 0.0:
		return "lightning"
	if _chill_timer > 0.0:
		return "frost"
	return ""


func _sync_status_vfx() -> void:
	if visual == null:
		return
	var active_elem: String = _get_dominant_status_element()
	if active_elem == _status_vfx_elem:
		return
	if _status_vfx_node != null and is_instance_valid(_status_vfx_node):
		_status_vfx_node.queue_free()
		_status_vfx_node = null
	_status_vfx_elem = active_elem
	if active_elem.is_empty():
		return
	_status_vfx_node = ElementalVFX.attach_element_vfx(visual, active_elem, 0.36, false, "DummyStatusVFX")
	if _status_vfx_node:
		_status_vfx_node.position = Vector3(0.0, 1.08, 0.0)


func _refresh_status_visual() -> void:
	if _material == null:
		return
	if _hit_flash_timer > 0.0:
		_material.emission_enabled = true
		_material.emission = Color(1.0, 0.92, 0.80)
		_material.emission_energy_multiplier = 2.0
	elif _void_timer > 0.0:
		_material.emission_enabled = true
		_material.emission = Color(0.74, 0.18, 1.0)
		_material.emission_energy_multiplier = 1.25
	elif _poison_timer > 0.0:
		_material.emission_enabled = true
		_material.emission = Color(0.34, 0.98, 0.24)
		_material.emission_energy_multiplier = 1.05
	elif _burn_timer > 0.0:
		_material.emission_enabled = true
		_material.emission = Color(1.0, 0.44, 0.12)
		_material.emission_energy_multiplier = 1.15
	elif _shock_timer > 0.0:
		_material.emission_enabled = true
		_material.emission = Color(0.95, 0.95, 0.42)
		_material.emission_energy_multiplier = 1.2
	elif _chill_timer > 0.0:
		_material.emission_enabled = true
		_material.emission = Color(0.45, 0.88, 1.0)
		_material.emission_energy_multiplier = 1.15
	else:
		_material.emission_enabled = false


func _update_label() -> void:
	if hp_label == null:
		return
	if health.is_dead:
		hp_label.text = "%s\nRespawning..." % dummy_name
		return
	var tags: Array = []
	if _void_timer > 0.0:
		tags.append("VOID")
	if _burn_timer > 0.0:
		tags.append("BURN")
	if _poison_timer > 0.0:
		tags.append("POISON")
	if _chill_timer > 0.0:
		tags.append("CHILL")
	if _shock_timer > 0.0:
		tags.append("SHOCK")
	var tag_str: String = (" [%s]" % ", ".join(tags)) if not tags.is_empty() else ""
	var def_str: String = (" (%d DEF)" % health.damage_reduction) if health.damage_reduction > 0 else ""
	var dps_val: float = _compute_rolling_dps()
	var stat_line: String = "Last: %d  |  DPS: %.1f" % [_last_hit_dmg, dps_val] if _last_hit_dmg > 0 else "Hit to test weapon & elements"
	hp_label.text = "%s%s%s\n%d / %d HP\n%s" % [dummy_name, def_str, tag_str, health.current_health, health.max_health, stat_line]


func _on_health_changed(_current: int, _max_hp: int) -> void:
	_update_label()


func _on_damaged(amount: int, knockback: Vector3, _source_id: int) -> void:
	_knockback_velocity = knockback * (0.45 if is_armored_dummy else 0.72)
	_pull_idle_timer = 0.0
	_hit_flash_timer = 0.14
	_wobble_vx += clampf(knockback.z * 0.65, -4.5, 4.5)
	_wobble_vz += clampf(-knockback.x * 0.65, -4.5, 4.5)
	_record_damage_sample(amount)
	_refresh_status_visual()
	_update_label()
	DamageNumber.spawn(self, amount, 2.15)
	if not health.is_dead:
		SoundManager.play_enemy_hurt("stone" if is_armored_dummy else "bone", global_position, false)


func _on_died(_source_id: int) -> void:
	_respawn_timer = respawn_delay
	_clear_statuses()
	visual.visible = false
	_update_label()
	hurtbox.set_deferred("monitorable", false)
	$CollisionShape3D.set_deferred("disabled", true)
	SoundManager.play_enemy_death("stone" if is_armored_dummy else "bone", global_position, false)
	if xp_reward > 0 and not GameState.training_grounds_active:
		GameState.grant_xp(xp_reward)
	GameState.log_event("%s shattered! Respawning in %.1fs..." % [dummy_name, respawn_delay])


func _clear_statuses() -> void:
	_chill_timer = 0.0
	_burn_timer = 0.0
	_poison_timer = 0.0
	_shock_timer = 0.0
	_void_timer = 0.0
	if _status_vfx_node != null and is_instance_valid(_status_vfx_node):
		_status_vfx_node.queue_free()
		_status_vfx_node = null
	_status_vfx_elem = ""


func _respawn() -> void:
	global_position = _spawn_position
	_knockback_velocity = Vector3.ZERO
	_wobble_x = 0.0
	_wobble_z = 0.0
	_wobble_vx = 0.0
	_wobble_vz = 0.0
	_clear_statuses()
	health.reset_health()
	visual.visible = true
	_refresh_status_visual()
	_update_label()
	hurtbox.set_deferred("monitorable", true)
	$CollisionShape3D.set_deferred("disabled", false)
