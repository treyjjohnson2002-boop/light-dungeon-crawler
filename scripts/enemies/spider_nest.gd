class_name SpiderNest
extends StaticBody3D
## Destroyable low-poly Spider Nest ("Brood Cocoon") that hatches Crypt Weaver spiders
## up to a strict lifetime spawn cap. Only the first spawn drops XP & loot — subsequent
## respawned broodlings yield 0 XP and 0 loot so nests cannot be farmed.
## Supports elemental nest variants: "normal", "poison" (Venomfang), and "fire" (Cinder).

signal spider_spawned(spider: SpiderEnemy)
signal nest_destroyed(nest: SpiderNest)

const SPIDER_SCENE: PackedScene = preload("res://scenes/enemies/spider_enemy.tscn")

@export var nest_name: String = "Spider Nest"
@export var nest_variant: String = "normal"
@export var xp_reward: int = 65
@export var max_total_spawns: int = 4
@export var max_rewarded_spawns: int = 1
@export var max_concurrent_spiders: int = 2
@export var initial_spawn_delay: float = 1.2
@export var respawn_interval: float = 5.5
@export var spawn_radius: float = 1.55

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var visual: Node3D = $Visual
@onready var body_mesh: MeshInstance3D = $Visual/BodyMesh
@onready var hp_label: Label3D = $HpLabel
@onready var glow_light: OmniLight3D = $Visual/GlowLight

var _total_spawned: int = 0
var _active_spiders: Array = []
var _spawn_timer: float = 1.2
var _pulse_phase: float = 0.0
var _hit_flash_timer: float = 0.0
var _chill_timer: float = 0.0
var _burn_timer: float = 0.0
var _burn_dps: int = 5
var _burn_tick_accum: float = 0.0
var _poison_timer: float = 0.0
var _poison_dps: int = 6
var _poison_tick_accum: float = 0.0
var _death_timer: float = 0.0

var _hp_mult: float = 1.0
var _damage_mult: float = 1.0
var _speed_mult: float = 1.0

var _sac_mat: StandardMaterial3D
var _egg_pods: Array = []


func _ready() -> void:
	add_to_group("enemies")
	if nest_variant == "poison":
		nest_name = "Venomfang Nest"
	elif nest_variant == "fire":
		nest_name = "Cinder Nest"
	_build_low_poly_nest()
	_spawn_timer = initial_spawn_delay

	health.health_changed.connect(_on_health_changed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_update_label()


func _build_low_poly_nest() -> void:
	if visual == null:
		return

	var web_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.76, 0.78, 0.74, 1.0), 0.0, 0.86)
	var rock_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.24, 0.22, 0.26, 1.0), 0.06, 0.90)
	var sac_col: Color = Color(0.34, 0.26, 0.38, 1.0)
	var egg_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.36, 0.96, 0.46, 1.0), 0.08, 0.30, Color(0.24, 0.92, 0.36, 1.0), 2.1
	)

	if nest_variant == "poison":
		sac_col = Color(0.16, 0.34, 0.18, 1.0)
		web_mat = LowPolyMeshes.make_mat(Color(0.56, 0.78, 0.48, 1.0), 0.0, 0.82)
		egg_mat = LowPolyMeshes.make_mat(
			Color(0.42, 1.0, 0.22, 1.0), 0.08, 0.24, Color(0.28, 0.98, 0.18, 1.0), 2.8
		)
		if glow_light:
			glow_light.light_color = Color(0.36, 1.0, 0.24, 1.0)
	elif nest_variant == "fire":
		sac_col = Color(0.24, 0.14, 0.14, 1.0)
		rock_mat = LowPolyMeshes.make_mat(Color(0.16, 0.12, 0.12, 1.0), 0.10, 0.88)
		web_mat = LowPolyMeshes.make_mat(Color(0.48, 0.32, 0.26, 1.0), 0.0, 0.86)
		egg_mat = LowPolyMeshes.make_mat(
			Color(1.0, 0.50, 0.12, 1.0), 0.12, 0.26, Color(1.0, 0.38, 0.06, 1.0), 2.9
		)
		if glow_light:
			glow_light.light_color = Color(1.0, 0.48, 0.14, 1.0)

	# Central pulsing brood sac (BodyMesh)
	if body_mesh:
		_sac_mat = LowPolyMeshes.swap_mesh(
			body_mesh,
			LowPolyMeshes.lathe("nest_sac", [
				Vector3(0.86, -0.52, 0.72),
				Vector3(0.94, -0.18, 0.88),
				Vector3(0.80, 0.20, 1.00),
				Vector3(0.50, 0.48, 1.08),
				Vector3(0.18, 0.64, 1.10),
				Vector3(0.0, 0.70, 1.12),
			], 8, 1.04, 0.96, false, true),
			LowPolyMeshes.make_mat(sac_col, 0.08, 0.76)
		)

	# Craggy webbed rock base mound
	LowPolyMeshes.add_detail(
		visual, "BaseMound",
		LowPolyMeshes.lathe("nest_mound", [
			Vector3(1.24, 0.0, 0.74),
			Vector3(1.06, 0.26, 0.92),
			Vector3(0.72, 0.42, 1.04),
		], 8),
		rock_mat, Vector3.ZERO
	)

	# Radiating low-poly silk web struts anchoring the cocoon
	var strut_mesh: ArrayMesh = LowPolyMeshes.beveled_block("nest_web_strut", Vector3(0.14, 0.95, 0.10), 0.025, Vector2(0.55, 0.7), Vector2(1.2, 1.1))
	for i in range(6):
		var ang: float = (TAU / 6.0) * float(i) + 0.25
		var pos: Vector3 = Vector3(cos(ang) * 0.76, 0.46, sin(ang) * 0.76)
		var yaw_deg: float = rad_to_deg(atan2(-cos(ang), -sin(ang)))
		LowPolyMeshes.add_detail(
			visual, "WebStrut_%d" % i,
			strut_mesh, web_mat,
			pos, Vector3(32.0, yaw_deg, 0.0)
		)

	# Glowing egg pods representing remaining brood spawns (hidden as each spider hatches!)
	_egg_pods.clear()
	var egg_mesh: ArrayMesh = LowPolyMeshes.lathe("nest_egg", [
		Vector3(0.0, -0.22, 0.80),
		Vector3(0.18, -0.06, 0.98),
		Vector3(0.16, 0.12, 1.08),
		Vector3(0.0, 0.24, 1.12),
	], 6, 1.0, 1.0, false, false)
	for i in range(max_total_spawns):
		var ang: float = (TAU / float(maxi(1, max_total_spawns))) * float(i) + 0.4
		var e_pos: Vector3 = Vector3(cos(ang) * 0.64, 0.56 + (0.10 if i % 2 == 0 else 0.0), sin(ang) * 0.64)
		var pod: MeshInstance3D = LowPolyMeshes.add_detail(
			visual, "EggPod_%d" % i,
			egg_mesh, egg_mat,
			e_pos, Vector3(cos(ang) * 18.0, 0.0, -sin(ang) * 18.0)
		)
		if pod:
			_egg_pods.append(pod)

	if nest_variant == "poison":
		var vfx: Node3D = ElementalVFX.attach_element_vfx(visual, "poison", 0.55, false, "NestAuraVFX")
		if vfx:
			vfx.position = Vector3(0.0, 0.95, 0.0)
	elif nest_variant == "fire":
		var vfx: Node3D = ElementalVFX.attach_element_vfx(visual, "fire", 0.55, false, "NestAuraVFX")
		if vfx:
			vfx.position = Vector3(0.0, 0.85, 0.0)


func apply_difficulty_scale(hp_mult: float, damage_mult: float, speed_mult: float = 1.0) -> void:
	_hp_mult = hp_mult
	_damage_mult = damage_mult
	_speed_mult = speed_mult
	if health:
		health.max_health = maxi(1, int(round(health.max_health * hp_mult)))
		health.reset_health()
	_update_label()


func apply_chill(duration: float) -> void:
	if health.is_dead:
		return
	_chill_timer = maxf(_chill_timer, duration)
	_refresh_visual_state()
	_update_label()
	GameState.log_event("%s chilled — hatching slowed!" % nest_name)


func apply_elemental_effect(elem_type: String, duration: float, tick_damage: int = 0) -> void:
	if health.is_dead:
		return
	match elem_type:
		"frost":
			apply_chill(maxf(2.0, duration))
		"fire":
			_burn_timer = maxf(_burn_timer, maxf(2.0, duration))
			_burn_dps = maxi(_burn_dps, tick_damage if tick_damage > 0 else 5)
			_refresh_visual_state()
			_update_label()
		"poison":
			_poison_timer = maxf(_poison_timer, maxf(3.0, duration))
			_poison_dps = maxi(_poison_dps, tick_damage if tick_damage > 0 else 6)
			_refresh_visual_state()
			_update_label()


func get_remaining_spawns() -> int:
	return maxi(0, max_total_spawns - _total_spawned)


func _physics_process(delta: float) -> void:
	var label_dirty: bool = false
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if _hit_flash_timer <= 0.0:
			_refresh_visual_state()

	if _chill_timer > 0.0:
		_chill_timer = maxf(0.0, _chill_timer - delta)
		if _chill_timer <= 0.0:
			label_dirty = true

	if _burn_timer > 0.0 and not health.is_dead:
		_burn_timer = maxf(0.0, _burn_timer - delta)
		_burn_tick_accum += delta
		if _burn_tick_accum >= 0.65:
			_burn_tick_accum -= 0.65
			health.take_dot_damage(maxi(1, int(round(_burn_dps * 0.65))), 1)
		if _burn_timer <= 0.0:
			label_dirty = true

	if _poison_timer > 0.0 and not health.is_dead:
		_poison_timer = maxf(0.0, _poison_timer - delta)
		_poison_tick_accum += delta
		if _poison_tick_accum >= 0.65:
			_poison_tick_accum -= 0.65
			health.take_dot_damage(maxi(1, int(round(_poison_dps * 0.65))), 1)
		if _poison_timer <= 0.0:
			label_dirty = true

	if label_dirty:
		_refresh_visual_state()
		_update_label()

	if health.is_dead:
		_death_timer -= delta
		if visual:
			var shrink: float = clampf(_death_timer / 0.35, 0.05, 1.0)
			visual.scale = Vector3(shrink * 1.15, shrink * 0.7, shrink * 1.15)
		if _death_timer <= 0.0:
			queue_free()
		return

	# Clean out dead/freed spiders from active tracking
	var still_alive: Array = []
	for sp in _active_spiders:
		if is_instance_valid(sp) and not sp.health.is_dead:
			still_alive.append(sp)
	_active_spiders = still_alive

	var spawns_left: int = get_remaining_spawns()
	var can_spawn: bool = spawns_left > 0 and _active_spiders.size() < max_concurrent_spiders
	var tempo: float = 0.45 if _chill_timer > 0.0 else 1.0

	# Organic breathing pulse (faster when about to hatch!)
	var pulse_speed: float = 2.6
	if can_spawn and _spawn_timer <= 1.4:
		pulse_speed = 9.0
	_pulse_phase += delta * pulse_speed * tempo
	var p: float = sin(_pulse_phase) * 0.055
	if visual:
		visual.scale = Vector3(1.0 + p, 1.0 - p * 0.8, 1.0 + p)
	if glow_light:
		var base_e: float = 1.9 if spawns_left > 0 else 0.55
		glow_light.light_energy = base_e + sin(_pulse_phase) * 0.45

	if not can_spawn:
		return

	# Only hatch once a living player is present in the room
	if GameState.get_nearest_player(global_position) == null:
		return

	_spawn_timer -= delta * tempo
	if _spawn_timer <= 0.0:
		_hatch_spider()
		_spawn_timer = respawn_interval


func _hatch_spider() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null or SPIDER_SCENE == null:
		return

	var spider: SpiderEnemy = SPIDER_SCENE.instantiate() as SpiderEnemy
	if spider == null:
		return

	# Assign matching elemental spider variant BEFORE add_child so _ready() builds its variant look!
	if nest_variant == "poison":
		spider.variant_id = "venomfang"
	elif nest_variant == "fire":
		spider.variant_id = "cinder"

	_total_spawned += 1
	var is_extra_respawn: bool = _total_spawned > max_rewarded_spawns

	# Pick a safe spawn offset around the nest, clear of outer & interior walls
	var room_c: Vector3 = GameState.current_room_center
	var clamp_x: float = maxf(2.0, GameState.current_room_half_size.x - 1.8)
	var clamp_z: float = maxf(2.0, GameState.current_room_half_size.y - 2.0)
	var spawn_pos: Vector3 = Vector3(global_position.x, 0.2, global_position.z)
	var base_ang: float = randf() * TAU
	for attempt in range(8):
		var ang: float = base_ang + (TAU / 8.0) * float(attempt)
		var cand: Vector3 = global_position + Vector3(cos(ang) * spawn_radius, 0.2, sin(ang) * spawn_radius)
		cand.x = clampf(cand.x, room_c.x - clamp_x, room_c.x + clamp_x)
		cand.z = clampf(cand.z, room_c.z - clamp_z, room_c.z + clamp_z)
		var blocked: bool = false
		for w in GameState.current_wall_rects:
			var wp: Vector3 = w["pos"]
			var ws: Vector3 = w["size"]
			if absf(cand.x - wp.x) < (ws.x * 0.5 + 0.65) and absf(cand.z - wp.z) < (ws.z * 0.5 + 0.65):
				blocked = true
				break
		if not blocked:
			spawn_pos = cand
			break

	parent_node.add_child(spider)
	spider.global_position = spawn_pos

	if not is_equal_approx(_hp_mult, 1.0) or not is_equal_approx(_damage_mult, 1.0) or not is_equal_approx(_speed_mult, 1.0):
		spider.apply_difficulty_scale(_hp_mult, _damage_mult, _speed_mult)

	if is_extra_respawn:
		spider.configure_as_broodling()

	_active_spiders.append(spider)

	# Hide one egg pod visually so the player sees the nest depleting
	var pod_idx: int = _total_spawned - 1
	if pod_idx >= 0 and pod_idx < _egg_pods.size():
		var pod: MeshInstance3D = _egg_pods[pod_idx]
		if is_instance_valid(pod):
			pod.visible = false

	_update_label()
	SoundManager.play_enemy_voice("chitin", global_position, false, 0.85)
	if get_remaining_spawns() == 0:
		GameState.log_event("%s hatched its final broodling! Destroy the nest to clear the room!" % nest_name)
	elif is_extra_respawn:
		GameState.log_event("%s hatched a %s (no loot/XP) — destroy the nest!" % [nest_name, spider.enemy_name])
	else:
		GameState.log_event("A %s emerged from the %s!" % [spider.enemy_name, nest_name])

	spider_spawned.emit(spider)


func _refresh_visual_state() -> void:
	if _sac_mat == null:
		return
	if _hit_flash_timer > 0.0:
		_sac_mat.emission_enabled = true
		_sac_mat.emission = Color(1.0, 0.92, 0.82)
		_sac_mat.emission_energy_multiplier = 2.0
	elif _poison_timer > 0.0:
		_sac_mat.emission_enabled = true
		_sac_mat.emission = Color(0.32, 0.98, 0.22)
		_sac_mat.emission_energy_multiplier = 1.05
	elif _burn_timer > 0.0:
		_sac_mat.emission_enabled = true
		_sac_mat.emission = Color(1.0, 0.42, 0.10)
		_sac_mat.emission_energy_multiplier = 1.15
	elif _chill_timer > 0.0:
		_sac_mat.emission_enabled = true
		_sac_mat.emission = Color(0.45, 0.88, 1.0)
		_sac_mat.emission_energy_multiplier = 1.1
	else:
		_sac_mat.emission_enabled = false


func _update_label() -> void:
	if hp_label == null:
		return
	if health.is_dead:
		hp_label.text = ""
		return
	var left: int = get_remaining_spawns()
	var brood_txt: String = "Brood: %d left" % left if left > 0 else "Brood: Empty (Destroy!)"
	var tags: Array = []
	if _burn_timer > 0.0:
		tags.append("BURN")
	if _poison_timer > 0.0:
		tags.append("POISON")
	if _chill_timer > 0.0:
		tags.append("CHILL")
	var tag_txt: String = (" [%s]" % ", ".join(tags)) if not tags.is_empty() else ""
	hp_label.text = "%s%s\n%d / %d\n%s" % [nest_name, tag_txt, health.current_health, health.max_health, brood_txt]


func _on_health_changed(_current: int, _max_hp: int) -> void:
	_update_label()


func _on_damaged(amount: int, _knockback: Vector3, _source_id: int) -> void:
	_hit_flash_timer = 0.14
	_refresh_visual_state()
	DamageNumber.spawn(self, amount, 2.4)
	if not health.is_dead:
		SoundManager.play_enemy_hurt("chitin", global_position, false)
	GameState.log_event("Hit %s for %d damage" % [nest_name, amount])


func _on_died(_source_id: int) -> void:
	_death_timer = 0.35
	_chill_timer = 0.0
	_burn_timer = 0.0
	_poison_timer = 0.0
	if hurtbox:
		hurtbox.set_deferred("monitorable", false)
	var col = get_node_or_null("CollisionShape3D")
	if col is CollisionShape3D:
		col.set_deferred("disabled", true)
	if hp_label:
		hp_label.visible = false
	if glow_light:
		glow_light.visible = false
	SoundManager.play_enemy_death("chitin", global_position, false)
	GameState.request_camera_shake(0.24, 0.18)
	GameState.grant_xp(xp_reward)
	GameState.record_kill("spawner")
	GameState.log_event("%s destroyed! +%d XP" % [nest_name, xp_reward])
	nest_destroyed.emit(self)
