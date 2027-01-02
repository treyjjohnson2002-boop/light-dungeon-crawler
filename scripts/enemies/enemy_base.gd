class_name EnemyBase
extends CharacterBody3D
## Shared base class for dungeon enemies: health, elemental variants, elemental
## status effects (Burn, Chill, Shock, Poison), knockback, facing, hit-flash
## feedback, XP drops, and clean death notification.

signal enemy_died(enemy: EnemyBase)

@export var enemy_name: String = "Enemy"
@export var variant_id: String = "base"
@export var element_type: String = "physical"
@export var move_speed: float = 4.2
@export var xp_reward: int = 35
@export var knockback_friction: float = 34.0
@export var knockback_resistance: float = 1.0
@export var turn_speed: float = 10.0
@export var gravity: float = 24.0
@export var show_hp_label: bool = true
@export var drops_loot: bool = true
@export var is_boss: bool = false
@export var trophy_category: String = ""

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var visual: Node3D = $Visual
@onready var body_mesh: MeshInstance3D = $Visual/BodyMesh
@onready var hp_label: Label3D = $HpLabel

var _facing_dir: Vector3 = Vector3.FORWARD
var _walk_phase: float = 0.0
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
var _death_timer: float = 0.0
var _body_material: StandardMaterial3D
var _leg_pivot_l: Node3D
var _leg_pivot_r: Node3D
var _cape_pivot: Node3D
var _skinned_rig: SkinnedModelRig = null
var _status_vfx_node: Node3D = null
var _status_vfx_elem: String = ""
var _avoid_sign: float = 1.0
var _avoid_commit_timer: float = 0.0
var _stuck_check_timer: float = 0.0
var _stuck_flank_timer: float = 0.0
var _last_progress_pos: Vector3 = Vector3.ZERO
var _voice_cooldown: float = 0.0
var _has_aggro_barked: bool = false
var _prev_enemy_step_idx: int = -1


func _ready() -> void:
	add_to_group("enemies")
	_avoid_sign = 1.0 if randf() < 0.5 else -1.0
	_last_progress_pos = global_position
	_voice_cooldown = randf_range(2.2, 5.2)
	_apply_variant_config()
	_upgrade_visual_model()
	RealismPass.enhance_enemy(self)
	_body_material = _duplicate_mesh_material(body_mesh)
	if visual:
		_leg_pivot_l = visual.get_node_or_null("LegPivotL") as Node3D
		_leg_pivot_r = visual.get_node_or_null("LegPivotR") as Node3D
		_cape_pivot = visual.get_node_or_null("CapePivot") as Node3D

	health.health_changed.connect(_on_health_changed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	if has_signal("phase_changed"):
		connect("phase_changed", _on_boss_phase_changed)

	if hp_label:
		hp_label.visible = show_hp_label
	_on_enemy_ready()
	# Run RealismPass a second time after _on_enemy_ready() so bosses & custom enemies
	# that construct their 3D visual hierarchy inside _on_enemy_ready() also receive
	# full 2K PBR, SSS, chitin clearcoat, obsidian, and bone shaders!
	RealismPass.enhance_enemy(self)
	# Auto-mount a drop-in rigged .glb model if one exists in assets/models/enemies/ or bosses/
	var model_cat: String = "bosses" if is_boss else "enemies"
	var model_key: String = trophy_category if not trophy_category.is_empty() else name.to_lower()
	_skinned_rig = SkinnedModelRig.try_attach(visual, model_cat, model_key, variant_id, 3.2 if is_boss else 1.85, model_key)
	_update_hp_label()


func _apply_variant_config() -> void:
	pass


func _upgrade_visual_model() -> void:
	pass


func _on_enemy_ready() -> void:
	pass


func _physics_process(delta: float) -> void:
	_tick_status(delta)

	if health.is_dead:
		_death_timer -= delta
		if visual:
			var shrink: float = clampf(_death_timer / 0.35, 0.05, 1.0)
			visual.scale = Vector3.ONE * shrink
		if _death_timer <= 0.0:
			queue_free()
		return

	var target: Node3D = GameState.get_nearest_player(global_position)
	_tick_ai(delta, target)
	_tick_enemy_voice(delta, target)

	if _knockback_velocity.length_squared() > 0.01:
		velocity.x += _knockback_velocity.x
		velocity.z += _knockback_velocity.z
		_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, knockback_friction * delta)

	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= gravity * delta

	move_and_slide()
	_update_walk_motion(delta)


func get_sound_profile() -> String:
	match trophy_category:
		"rusher", "boss_skeleton":
			return "bone"
		"spider", "boss_spider", "boss_serpent":
			return "chitin"
		"arcane_golem", "boss_warden", "boss_forge_titan", "boss_frost_monarch", "boss_briar_archon", "boss_storm_chimera":
			return "stone"
		"void_wraith", "shadow_assassin", "boss_void_reaper", "boss_cultist_god":
			return "void"
		"goblin_sapper":
			return "goblin"
		"ember_hound":
			return "hound"
		"cultist", "plague_alchemist":
			return "cultist"
		"brute":
			return "brute"
	var lower_name: String = enemy_name.to_lower()
	if "skeleton" in lower_name or "bone" in lower_name:
		return "bone"
	if "spider" in lower_name or "weaver" in lower_name or "widow" in lower_name or "serpent" in lower_name:
		return "chitin"
	if "goblin" in lower_name:
		return "goblin"
	if "hound" in lower_name:
		return "hound"
	if "cultist" in lower_name or "warlock" in lower_name or "alchemist" in lower_name:
		return "cultist"
	if "void" in lower_name or "wraith" in lower_name or "shadow" in lower_name:
		return "void"
	if "golem" in lower_name or "titan" in lower_name or "colossus" in lower_name:
		return "stone"
	return "brute"


func _tick_enemy_voice(delta: float, target: Node3D) -> void:
	if target == null or health.is_dead:
		return
	var dist: float = global_position.distance_to(target.global_position)
	var aggro_range: float = 22.0 if is_boss else 14.5
	if not _has_aggro_barked and dist <= aggro_range:
		_has_aggro_barked = true
		_voice_cooldown = randf_range(4.4, 8.0)
		if is_boss:
			SoundManager.play_sfx_at("boss_roar", global_position, 0.90, 0.92, 0.05, 1.4)
		else:
			SoundManager.play_enemy_voice(get_sound_profile(), global_position, false, 0.90)
		return
	if _has_aggro_barked and dist <= (24.0 if is_boss else 16.5):
		_voice_cooldown -= delta
		if _voice_cooldown <= 0.0:
			_voice_cooldown = randf_range(5.4, 9.8)
			SoundManager.play_enemy_voice(get_sound_profile(), global_position, is_boss, 0.84 if is_boss else 0.72)


func _on_boss_phase_changed(new_phase: int) -> void:
	if new_phase >= 2:
		SoundManager.play_sfx_at("boss_roar", global_position, 1.0, 0.92, 0.04, 0.25)
		SoundManager.play_enemy_voice(get_sound_profile(), global_position, true, 1.05)


func _update_walk_motion(delta: float) -> void:
	if visual == null:
		return
	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	if _skinned_rig != null and is_instance_valid(_skinned_rig):
		_skinned_rig.tick_locomotion(delta, horiz_speed, horiz_speed > move_speed * 1.15, not is_on_floor())
		return
	if horiz_speed > 0.3:
		_walk_phase += delta * clampf(horiz_speed * 2.1, 5.5, 13.5)
		var step_idx: int = int(floor(_walk_phase / PI))
		if step_idx != _prev_enemy_step_idx and is_on_floor():
			_prev_enemy_step_idx = step_idx
			SoundManager.play_enemy_step(get_sound_profile(), global_position, is_boss)
		visual.position.y = lerpf(visual.position.y, absf(sin(_walk_phase)) * 0.055, 12.0 * delta)
		if _leg_pivot_l and _leg_pivot_r:
			var stride: float = sin(_walk_phase) * 0.5
			_leg_pivot_l.rotation.x = stride
			_leg_pivot_r.rotation.x = -stride
		else:
			# Subtle gliding robe sway for robed enemies like Cultists
			visual.rotation.z = lerpf(visual.rotation.z, sin(_walk_phase) * 0.055, 10.0 * delta)
		if _cape_pivot:
			var target_cape: float = -deg_to_rad(16.0) - clampf(horiz_speed * 0.035, 0.0, 0.28) - absf(sin(_walk_phase)) * 0.12
			_cape_pivot.rotation.x = lerpf(_cape_pivot.rotation.x, target_cape, 9.0 * delta)
	else:
		visual.position.y = lerpf(visual.position.y, 0.0, 10.0 * delta)
		visual.rotation.z = lerpf(visual.rotation.z, 0.0, 10.0 * delta)
		if _leg_pivot_l and _leg_pivot_r:
			_leg_pivot_l.rotation.x = lerpf(_leg_pivot_l.rotation.x, 0.0, 10.0 * delta)
			_leg_pivot_r.rotation.x = lerpf(_leg_pivot_r.rotation.x, 0.0, 10.0 * delta)
		if _cape_pivot:
			_cape_pivot.rotation.x = lerpf(_cape_pivot.rotation.x, -deg_to_rad(12.0), 8.0 * delta)


func _tick_ai(_delta: float, _target: Node3D) -> void:
	velocity.x = 0.0
	velocity.z = 0.0


## Multi-ray whisker obstacle avoidance around dungeon walls, cave rock, pillars,
## and closed doors (physics layer 1), plus stuck-corner lateral flank recovery.
func compute_avoidance_direction(desired_dir: Vector3, delta: float, lookahead: float = 2.5, body_radius: float = 0.45) -> Vector3:
	var flat: Vector3 = Vector3(desired_dir.x, 0.0, desired_dir.z)
	if flat.length_squared() < 0.0004:
		return Vector3.ZERO
	var base_dir: Vector3 = flat.normalized()

	if _avoid_commit_timer > 0.0:
		_avoid_commit_timer = maxf(0.0, _avoid_commit_timer - delta)
	if _stuck_flank_timer > 0.0:
		_stuck_flank_timer = maxf(0.0, _stuck_flank_timer - delta)

	# Monitor real displacement to detect getting snagged on wall corners / pillars
	_stuck_check_timer += delta
	if _stuck_check_timer >= 0.28:
		_stuck_check_timer = 0.0
		var moved: float = Vector2(global_position.x - _last_progress_pos.x, global_position.z - _last_progress_pos.z).length()
		_last_progress_pos = global_position
		if moved < 0.14:
			if _stuck_flank_timer > 0.0:
				_avoid_sign = -_avoid_sign
			_stuck_flank_timer = 0.62

	var world_ref: World3D = get_world_3d()
	if world_ref == null:
		return base_dir
	var space: PhysicsDirectSpaceState3D = world_ref.direct_space_state
	if space == null:
		return base_dir

	var origin: Vector3 = global_position + Vector3(0.0, 0.65, 0.0)
	var side_vec: Vector3 = Vector3(-base_dir.z, 0.0, base_dir.x)

	# Check forward center + left/right shoulder rays
	var direct_blocked: bool = false
	var center_hit: Dictionary = _cast_world_ray(space, origin, base_dir, lookahead)
	if not center_hit.is_empty():
		direct_blocked = true
	else:
		var left_hit: Dictionary = _cast_world_ray(space, origin + side_vec * body_radius, base_dir, lookahead * 0.85)
		var right_hit: Dictionary = _cast_world_ray(space, origin - side_vec * body_radius, base_dir, lookahead * 0.85)
		if not left_hit.is_empty() or not right_hit.is_empty():
			direct_blocked = true

	if not direct_blocked and _stuck_flank_timer <= 0.0:
		return base_dir

	# Evaluate fanned steering candidates (prefer open clearance + alignment + sticky side)
	var candidate_angles: Array = [28.0, -28.0, 56.0, -56.0, 86.0, -86.0, 118.0, -118.0]
	var probe_dist: float = lookahead * 1.18
	var best_dir: Vector3 = base_dir
	var best_score: float = -999.0
	var best_sign: float = _avoid_sign

	for deg_val in candidate_angles:
		var ang_deg: float = float(deg_val)
		var cand_dir: Vector3 = base_dir.rotated(Vector3.UP, deg_to_rad(ang_deg))
		var cand_side: float = 1.0 if ang_deg >= 0.0 else -1.0
		var hit: Dictionary = _cast_world_ray(space, origin, cand_dir, probe_dist)
		var clear_ratio: float = 1.0
		if not hit.is_empty():
			var hit_dist: float = origin.distance_to(hit["position"])
			clear_ratio = clampf(hit_dist / probe_dist, 0.0, 1.0)
		var align_score: float = maxf(-0.2, cand_dir.dot(base_dir))
		var sticky_bonus: float = 0.24 if (cand_side == _avoid_sign and (_avoid_commit_timer > 0.0 or _stuck_flank_timer > 0.0)) else 0.0
		var flank_bonus: float = 0.35 if (_stuck_flank_timer > 0.0 and absf(ang_deg) >= 50.0 and absf(ang_deg) <= 95.0) else 0.0
		var score: float = clear_ratio * 2.1 + align_score * 0.85 + sticky_bonus + flank_bonus
		if score > best_score:
			best_score = score
			best_dir = cand_dir
			best_sign = cand_side

	if best_score > 0.35:
		_avoid_sign = best_sign
		_avoid_commit_timer = 0.36
		return best_dir.normalized()

	# Last resort: slide perpendicular to the wall normal if wedged head-on
	if not center_hit.is_empty():
		var n: Vector3 = center_hit["normal"]
		n.y = 0.0
		if n.length_squared() > 0.001:
			var tangent: Vector3 = Vector3(-n.z, 0.0, n.x).normalized() * _avoid_sign
			return tangent
	return base_dir


func _cast_world_ray(space: PhysicsDirectSpaceState3D, origin: Vector3, dir: Vector3, max_dist: float) -> Dictionary:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, origin + dir * max_dist, 1)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return space.intersect_ray(query)


func get_speed_multiplier() -> float:
	if _chill_timer > 0.0:
		return 0.48
	if _shock_timer > 0.0:
		return 0.74
	if _void_timer > 0.0:
		return 0.82
	return 1.0


func apply_chill(duration: float) -> void:
	if health.is_dead:
		return
	var was_chilled: bool = _chill_timer > 0.0
	_chill_timer = maxf(_chill_timer, duration)
	_refresh_status_visual()
	_sync_status_vfx()
	_update_hp_label()
	if not was_chilled:
		GameState.log_event("%s chilled for %.1fs!" % [enemy_name, duration])


func apply_elemental_effect(elem_type: String, duration: float, tick_damage: int = 0) -> void:
	if health.is_dead:
		return
	match elem_type:
		"fire":
			var was_burning: bool = _burn_timer > 0.0
			_burn_timer = maxf(_burn_timer, maxf(2.0, duration))
			_burn_dps = maxi(_burn_dps, tick_damage if tick_damage > 0 else 5)
			if not was_burning:
				_burn_tick_accum = 0.0
				GameState.log_event("%s ignited! (Burn)" % enemy_name)
		"frost":
			apply_chill(maxf(2.0, duration))
			return
		"lightning":
			var was_shocked: bool = _shock_timer > 0.0
			_shock_timer = maxf(_shock_timer, maxf(1.2, duration))
			if not was_shocked:
				GameState.log_event("%s shocked by lightning!" % enemy_name)
		"poison":
			var was_poisoned: bool = _poison_timer > 0.0
			_poison_timer = maxf(_poison_timer, maxf(3.0, duration))
			_poison_dps = maxi(_poison_dps, tick_damage if tick_damage > 0 else 6)
			if not was_poisoned:
				_poison_tick_accum = 0.0
				GameState.log_event("%s poisoned with acid!" % enemy_name)
		"void":
			var was_voided: bool = _void_timer > 0.0
			_void_timer = maxf(_void_timer, maxf(3.0, duration))
			_void_dps = maxi(_void_dps, tick_damage if tick_damage > 0 else 7)
			if not was_voided:
				_void_tick_accum = 0.0
				GameState.log_event("%s afflicted by Void Rift!" % enemy_name)
		_:
			return
	_refresh_status_visual()
	_sync_status_vfx()
	_update_hp_label()


func apply_difficulty_scale(hp_mult: float, damage_mult: float, speed_mult: float = 1.0) -> void:
	if health:
		health.max_health = maxi(1, int(round(health.max_health * hp_mult)))
		health.reset_health()
	move_speed *= speed_mult
	_on_difficulty_scaled(damage_mult)
	_update_hp_label()


func _on_difficulty_scaled(_damage_mult: float) -> void:
	pass


func _face_direction(dir: Vector3, delta: float, instant: bool = false) -> void:
	var flat: Vector3 = Vector3(dir.x, 0.0, dir.z)
	if flat.length_squared() < 0.0001:
		return
	_facing_dir = flat.normalized()
	var target_yaw: float = atan2(-_facing_dir.x, -_facing_dir.z)
	if visual:
		if instant:
			visual.rotation.y = target_yaw
		else:
			visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, turn_speed * delta)


func _tick_status(delta: float) -> void:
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
			health.take_dot_damage(maxi(1, int(round(_burn_dps * 0.65))), 1)
		if _burn_timer <= 0.0:
			status_changed = true

	if _poison_timer > 0.0 and not health.is_dead:
		_poison_timer = maxf(0.0, _poison_timer - delta)
		_poison_tick_accum += delta
		if _poison_tick_accum >= 0.65:
			_poison_tick_accum -= 0.65
			health.take_dot_damage(maxi(1, int(round(_poison_dps * 0.65))), 1)
		if _poison_timer <= 0.0:
			status_changed = true

	if _void_timer > 0.0 and not health.is_dead:
		_void_timer = maxf(0.0, _void_timer - delta)
		_void_tick_accum += delta
		if _void_tick_accum >= 0.65:
			_void_tick_accum -= 0.65
			health.take_dot_damage(maxi(1, int(round(_void_dps * 0.65))), 1)
		if _void_timer <= 0.0:
			status_changed = true

	if status_changed:
		_refresh_status_visual()
		_sync_status_vfx()
		_update_hp_label()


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
	_status_vfx_node = ElementalVFX.attach_element_vfx(visual, active_elem, 0.34, false, "StatusEffectVFX")
	if _status_vfx_node:
		_status_vfx_node.position = Vector3(0.0, 0.95, 0.0)


func _refresh_status_visual() -> void:
	if _body_material == null:
		return
	if _hit_flash_timer > 0.0:
		_body_material.emission_enabled = true
		_body_material.emission = Color(1.0, 0.92, 0.82)
		_body_material.emission_energy_multiplier = 2.0
	elif _void_timer > 0.0:
		_body_material.emission_enabled = true
		_body_material.emission = Color(0.72, 0.16, 0.98)
		_body_material.emission_energy_multiplier = 1.25
	elif _poison_timer > 0.0:
		_body_material.emission_enabled = true
		_body_material.emission = Color(0.32, 0.98, 0.22)
		_body_material.emission_energy_multiplier = 1.05
	elif _burn_timer > 0.0:
		_body_material.emission_enabled = true
		_body_material.emission = Color(1.0, 0.42, 0.10)
		_body_material.emission_energy_multiplier = 1.15
	elif _shock_timer > 0.0:
		_body_material.emission_enabled = true
		_body_material.emission = Color(0.95, 0.95, 0.42)
		_body_material.emission_energy_multiplier = 1.2
	elif _chill_timer > 0.0:
		_body_material.emission_enabled = true
		_body_material.emission = Color(0.45, 0.88, 1.0)
		_body_material.emission_energy_multiplier = 1.15
	else:
		_apply_idle_emission()


func _apply_idle_emission() -> void:
	if _body_material:
		_body_material.emission_enabled = false


func _update_hp_label() -> void:
	if hp_label == null or not show_hp_label:
		return
	if health.is_dead:
		hp_label.text = ""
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
	hp_label.text = "%s\n%d / %d%s" % [enemy_name, health.current_health, health.max_health, tag_str]


func _duplicate_mesh_material(mesh_node: MeshInstance3D) -> StandardMaterial3D:
	if mesh_node == null:
		return null
	var src: Material = mesh_node.get_surface_override_material(0)
	if src == null and mesh_node.mesh != null and mesh_node.mesh.get_surface_count() > 0:
		src = mesh_node.mesh.surface_get_material(0)
	if src is StandardMaterial3D:
		var mat: StandardMaterial3D = (src as StandardMaterial3D).duplicate()
		mesh_node.set_surface_override_material(0, mat)
		return mat
	return null


func _on_health_changed(_current: int, _max_hp: int) -> void:
	_update_hp_label()


func _on_damaged(amount: int, knockback: Vector3, _source_id: int) -> void:
	_knockback_velocity = knockback * knockback_resistance * 0.45
	_hit_flash_timer = 0.13
	if _skinned_rig != null and is_instance_valid(_skinned_rig) and not health.is_dead:
		_skinned_rig.trigger_action("hit", 0.20)
	_refresh_status_visual()
	DamageNumber.spawn(self, amount, 2.4 if is_boss else 2.0)
	if not health.is_dead:
		SoundManager.play_enemy_hurt(get_sound_profile(), global_position, is_boss)
	GameState.log_event("Hit %s for %d damage" % [enemy_name, amount])


func apply_void_pull(pull_velocity: Vector3, delta: float) -> void:
	if health.is_dead:
		return
	var pull_mult: float = (0.42 if is_boss else 1.0) * clampf(knockback_resistance, 0.35, 1.2)
	var flat_pull: Vector3 = Vector3(pull_velocity.x, 0.0, pull_velocity.z) * pull_mult
	_knockback_velocity = _knockback_velocity.lerp(flat_pull, clampf(12.0 * delta, 0.0, 1.0))


func on_void_aura_hit(_amount: int, _closeness: float) -> void:
	if health.is_dead:
		return
	_hit_flash_timer = maxf(_hit_flash_timer, 0.08)
	_refresh_status_visual()


func _on_died(_source_id: int) -> void:
	if _skinned_rig != null and is_instance_valid(_skinned_rig):
		_skinned_rig.trigger_action("death", 1.2)
	_death_timer = 0.35
	_chill_timer = 0.0
	_burn_timer = 0.0
	_poison_timer = 0.0
	_shock_timer = 0.0
	_void_timer = 0.0
	if _status_vfx_node != null and is_instance_valid(_status_vfx_node):
		_status_vfx_node.queue_free()
		_status_vfx_node = null
	_status_vfx_elem = ""
	_deactivate_attack_nodes()
	if hurtbox:
		hurtbox.set_deferred("monitorable", false)
	var col = get_node_or_null("CollisionShape3D")
	if col is CollisionShape3D:
		col.set_deferred("disabled", true)
	if hp_label:
		hp_label.visible = false
	if not trophy_category.is_empty():
		GameState.record_kill(trophy_category)
	if xp_reward > 0:
		GameState.grant_xp(xp_reward)
		GameState.log_event("%s defeated! +%d XP" % [enemy_name, xp_reward])
	else:
		GameState.log_event("%s defeated! (No XP — destroy the spawner!)" % enemy_name)
	SoundManager.play_enemy_death(get_sound_profile(), global_position, is_boss)
	enemy_died.emit(self)


func _deactivate_attack_nodes() -> void:
	pass
