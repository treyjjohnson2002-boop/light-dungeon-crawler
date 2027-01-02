class_name CultistSpawner
extends StaticBody3D
## Destroyable Void Ritual Obelisk that summons Cultist minions and optionally
## projects a glowing arcane shield tether to Azaroth, the Cultist God.
## Players must destroy active obelisks to stop minion waves and shatter Azaroth's Void Shield.

signal minion_spawned(enemy: EnemyBase)
signal spawner_destroyed(spawner: CultistSpawner)

const CULTIST_SCENE: PackedScene = preload("res://scenes/enemies/cultist_enemy.tscn")
const RUSHER_SCENE: PackedScene = preload("res://scenes/enemies/rusher_enemy.tscn")

@export var spawner_name: String = "Void Ritual Obelisk"
@export var xp_reward: int = 85
@export var max_total_spawns: int = 6
@export var max_rewarded_spawns: int = 1
@export var max_concurrent_minions: int = 2
@export var initial_spawn_delay: float = 1.6
@export var respawn_interval: float = 6.2
@export var spawn_radius: float = 1.9

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var visual: Node3D = $Visual
@onready var body_mesh: MeshInstance3D = $Visual/BodyMesh
@onready var hp_label: Label3D = $HpLabel
@onready var glow_light: OmniLight3D = $Visual/GlowLight

var linked_boss: Node3D = null
var is_boss_shield_pylon: bool = false

var _total_spawned: int = 0
var _active_minions: Array = []
var _spawn_timer: float = 1.6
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

var _crystal_pivot: Node3D
var _crystal_mat: StandardMaterial3D
var _ring_pivot: Node3D
var _tether_beam: MeshInstance3D = null
var _tether_mat: StandardMaterial3D = null


func _ready() -> void:
	add_to_group("enemies")
	_build_low_poly_obelisk()
	_spawn_timer = initial_spawn_delay

	health.health_changed.connect(_on_health_changed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_update_label()


func link_to_boss(boss_node: Node3D) -> void:
	linked_boss = boss_node
	is_boss_shield_pylon = boss_node != null
	if is_boss_shield_pylon:
		spawner_name = "Shield Ritual Obelisk"
		max_total_spawns = 8
		max_rewarded_spawns = 0
		_ensure_tether_beam()
	_update_label()


func _ensure_tether_beam() -> void:
	if _tether_beam != null and is_instance_valid(_tether_beam):
		return
	_tether_mat = LowPolyMeshes.make_mat(
		Color(0.84, 0.36, 1.0, 0.72), 0.0, 0.2,
		Color(0.76, 0.24, 1.0, 1.0), 3.4, true
	)
	var cyl: CylinderMesh = CylinderMesh.new()
	cyl.top_radius = 0.08
	cyl.bottom_radius = 0.08
	cyl.height = 1.0
	cyl.radial_segments = 6
	cyl.material = _tether_mat
	_tether_beam = MeshInstance3D.new()
	_tether_beam.name = "ShieldTetherBeam"
	_tether_beam.mesh = cyl
	_tether_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tether_beam)


func _build_low_poly_obelisk() -> void:
	if visual == null:
		return

	var obsidian_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.14, 0.10, 0.19, 1.0), 0.25, 0.56)
	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.78, 0.58, 0.22, 1.0), 0.65, 0.34)
	var rune_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.82, 0.34, 1.0, 0.85), 0.05, 0.22,
		Color(0.74, 0.22, 1.0, 1.0), 2.8, true
	)

	# Central sculpted obsidian monolith (BodyMesh receives hit-flash)
	if body_mesh:
		_crystal_mat = LowPolyMeshes.swap_mesh(
			body_mesh,
			LowPolyMeshes.lathe("cultist_obelisk_core", [
				Vector3(0.68, -0.82, 0.72),
				Vector3(0.56, -0.15, 0.88),
				Vector3(0.42, 0.62, 1.00),
				Vector3(0.18, 1.02, 1.08),
				Vector3(0.0, 1.18, 1.12),
			], 6, 1.0, 1.0, false, true),
			obsidian_mat.duplicate()
		)
		body_mesh.position = Vector3(0.0, 0.96, 0.0)

	# Stepped octagonal ritual altar base
	LowPolyMeshes.add_detail(
		visual, "AltarBase",
		LowPolyMeshes.lathe("cultist_altar_base", [
			Vector3(1.22, 0.0, 0.76),
			Vector3(1.12, 0.22, 0.90),
			Vector3(0.86, 0.34, 1.02),
		], 8),
		obsidian_mat, Vector3.ZERO
	)

	# 4 angled ritual prongs cradling the floating void crystal
	var prong_mesh: ArrayMesh = LowPolyMeshes.beveled_block("obelisk_prong", Vector3(0.18, 1.45, 0.18), 0.03, Vector2(0.48, 0.48), Vector2(1.15, 1.15))
	for i in range(4):
		var ang: float = (TAU / 4.0) * float(i) + PI * 0.25
		var px: float = cos(ang) * 0.72
		var pz: float = sin(ang) * 0.72
		LowPolyMeshes.add_detail(
			visual, "Prong_%d" % i,
			prong_mesh, gold_mat,
			Vector3(px, 0.96, pz),
			Vector3(-sin(ang) * 16.0, rad_to_deg(-ang), cos(ang) * 16.0)
		)

	# Floating spinning void crystal above the monolith
	_crystal_pivot = Node3D.new()
	_crystal_pivot.name = "CrystalPivot"
	_crystal_pivot.position = Vector3(0.0, 2.38, 0.0)
	visual.add_child(_crystal_pivot)
	LowPolyMeshes.add_detail(
		_crystal_pivot, "VoidCrystal",
		LowPolyMeshes.crystal("obelisk_void_crys", 0.36, 0.92, 6),
		rune_mat, Vector3.ZERO
	)

	# Rotating ground ritual summoning ring
	_ring_pivot = Node3D.new()
	_ring_pivot.name = "RitualRing"
	_ring_pivot.position = Vector3(0.0, 0.05, 0.0)
	visual.add_child(_ring_pivot)
	var seg_mesh: ArrayMesh = LowPolyMeshes.beveled_block("obelisk_ring_seg", Vector3(0.76, 0.04, 0.14), 0.01)
	for i in range(6):
		var a: float = (TAU / 6.0) * float(i)
		LowPolyMeshes.add_detail(
			_ring_pivot, "RingSeg_%d" % i,
			seg_mesh, rune_mat,
			Vector3(sin(a) * 1.38, 0.0, cos(a) * 1.38),
			Vector3(0.0, rad_to_deg(a), 0.0)
		)

	if glow_light:
		glow_light.light_color = Color(0.78, 0.30, 1.0, 1.0)
		glow_light.light_energy = 2.6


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
		if _tether_beam and is_instance_valid(_tether_beam):
			_tether_beam.visible = false
		_death_timer -= delta
		if visual:
			var shrink: float = clampf(_death_timer / 0.38, 0.05, 1.0)
			visual.scale = Vector3(shrink * 1.15, shrink, shrink * 1.15)
		if _death_timer <= 0.0:
			queue_free()
		return

	_pulse_phase += delta * 2.8
	if _crystal_pivot:
		_crystal_pivot.rotation.y += delta * 2.2
		_crystal_pivot.position.y = 2.38 + sin(_pulse_phase) * 0.14
	if _ring_pivot:
		_ring_pivot.rotation.y -= delta * 0.85
	if glow_light:
		glow_light.light_energy = 2.4 + sin(_pulse_phase * 1.5) * 0.55

	_update_tether_beam()

	# Clean out dead minions
	var still_alive: Array = []
	for m in _active_minions:
		if is_instance_valid(m) and m is EnemyBase and not m.health.is_dead:
			still_alive.append(m)
	_active_minions = still_alive

	var spawns_left: int = get_remaining_spawns()
	if spawns_left <= 0 or _active_minions.size() >= max_concurrent_minions:
		return
	if GameState.get_nearest_player(global_position) == null:
		return

	var tempo: float = 0.5 if _chill_timer > 0.0 else 1.0
	_spawn_timer -= delta * tempo
	if _spawn_timer <= 0.0:
		_summon_minion()
		_spawn_timer = respawn_interval


func _update_tether_beam() -> void:
	if _tether_beam == null or not is_instance_valid(_tether_beam):
		return
	if linked_boss == null or not is_instance_valid(linked_boss):
		_tether_beam.visible = false
		return
	var start_w: Vector3 = global_position + Vector3(0.0, 2.38, 0.0)
	var end_w: Vector3 = linked_boss.global_position + Vector3(0.0, 2.1, 0.0)
	var delta_v: Vector3 = end_w - start_w
	var dist: float = delta_v.length()
	if dist < 0.2:
		_tether_beam.visible = false
		return
	_tether_beam.visible = true
	_tether_beam.global_position = (start_w + end_w) * 0.5
	var up_dir: Vector3 = delta_v / dist
	var ref_axis: Vector3 = Vector3.RIGHT if absf(up_dir.dot(Vector3.UP)) > 0.95 else Vector3.UP
	var right_dir: Vector3 = ref_axis.cross(up_dir).normalized()
	var fwd_dir: Vector3 = up_dir.cross(right_dir).normalized()
	var pulse_r: float = 1.0 + sin(_pulse_phase * 3.5) * 0.25
	_tether_beam.global_transform.basis = Basis(right_dir * pulse_r, up_dir * dist, fwd_dir * pulse_r)


func _summon_minion() -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return

	_total_spawned += 1
	var is_extra: bool = _total_spawned > max_rewarded_spawns
	var spawn_cultist: bool = (_total_spawned % 3 != 0)
	var minion: EnemyBase = (CULTIST_SCENE.instantiate() if spawn_cultist else RUSHER_SCENE.instantiate()) as EnemyBase
	if minion == null:
		return

	if spawn_cultist:
		var variants: Array = ["base", "storm", "plague"]
		minion.variant_id = str(variants[_total_spawned % variants.size()])
	else:
		minion.variant_id = "ashen" if (_total_spawned % 2 == 0) else "frostbone"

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
			if absf(cand.x - wp.x) < (ws.x * 0.5 + 0.7) and absf(cand.z - wp.z) < (ws.z * 0.5 + 0.7):
				blocked = true
				break
		if not blocked:
			spawn_pos = cand
			break

	parent_node.add_child(minion)
	minion.global_position = spawn_pos

	if not is_equal_approx(_hp_mult, 1.0) or not is_equal_approx(_damage_mult, 1.0) or not is_equal_approx(_speed_mult, 1.0):
		minion.apply_difficulty_scale(_hp_mult * 0.78, _damage_mult, _speed_mult)

	if is_extra:
		minion.xp_reward = 0
		minion.drops_loot = false
		if not minion.enemy_name.ends_with("(Summoned)"):
			minion.enemy_name = "%s (Summoned)" % minion.enemy_name

	_active_minions.append(minion)
	var scene_root: Node = get_tree().current_scene
	if scene_root:
		ElementalVFX.spawn_impact_burst(scene_root, spawn_pos + Vector3(0.0, 0.8, 0.0), "lightning", 0.9)
	SoundManager.play_sfx_at("cast_void", global_position, 0.78, 0.92, 0.06)

	_update_label()
	GameState.log_event("%s summoned a %s!" % [spawner_name, minion.enemy_name])
	minion_spawned.emit(minion)


func _refresh_visual_state() -> void:
	if _crystal_mat == null:
		return
	if _hit_flash_timer > 0.0:
		_crystal_mat.emission_enabled = true
		_crystal_mat.emission = Color(1.0, 0.92, 0.82)
		_crystal_mat.emission_energy_multiplier = 2.2
	elif _poison_timer > 0.0:
		_crystal_mat.emission_enabled = true
		_crystal_mat.emission = Color(0.32, 0.98, 0.22)
		_crystal_mat.emission_energy_multiplier = 1.05
	elif _burn_timer > 0.0:
		_crystal_mat.emission_enabled = true
		_crystal_mat.emission = Color(1.0, 0.42, 0.10)
		_crystal_mat.emission_energy_multiplier = 1.15
	elif _chill_timer > 0.0:
		_crystal_mat.emission_enabled = true
		_crystal_mat.emission = Color(0.45, 0.88, 1.0)
		_crystal_mat.emission_energy_multiplier = 1.1
	else:
		_crystal_mat.emission_enabled = false


func _update_label() -> void:
	if hp_label == null:
		return
	if health.is_dead:
		hp_label.text = ""
		return
	var role_txt: String = "SHIELDING AZAROTH — DESTROY!" if is_boss_shield_pylon else ("Summons left: %d" % get_remaining_spawns())
	hp_label.text = "%s\n%d / %d\n%s" % [spawner_name, health.current_health, health.max_health, role_txt]


func _on_health_changed(_current: int, _max_hp: int) -> void:
	_update_label()


func _on_damaged(amount: int, _knockback: Vector3, _source_id: int) -> void:
	_hit_flash_timer = 0.14
	_refresh_visual_state()
	DamageNumber.spawn(self, amount, 2.6)
	if not health.is_dead:
		SoundManager.play_enemy_hurt("stone", global_position, false)
	GameState.log_event("Hit %s for %d damage" % [spawner_name, amount])


func _on_died(_source_id: int) -> void:
	_death_timer = 0.38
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
	if _tether_beam and is_instance_valid(_tether_beam):
		_tether_beam.visible = false
	var scene_root: Node = get_tree().current_scene
	if scene_root:
		ElementalVFX.spawn_impact_burst(scene_root, global_position + Vector3(0.0, 1.3, 0.0), "lightning", 1.35)
	SoundManager.play_enemy_death("stone", global_position, false)
	SoundManager.play_sfx_at("enemy_death_void", global_position, 0.76, 0.96, 0.05)
	GameState.request_camera_shake(0.30, 0.22)
	GameState.grant_xp(xp_reward)
	GameState.record_kill("spawner")
	GameState.log_event("%s shattered! +%d XP" % [spawner_name, xp_reward])
	spawner_destroyed.emit(self)
