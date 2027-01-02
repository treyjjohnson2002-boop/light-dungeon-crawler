class_name BossCultistGod
extends EnemyBase
## Final Boss ("Azaroth, the Cultist God"): Towering levitating eldritch deity.
## Core Mechanic: Raises destroyable Void Ritual Obelisk spawners that summon Cultist minions
## and project a Void Shield rendering Azaroth invulnerable until every active obelisk is destroyed!
## - Phase 1: 2 Shield Ritual Obelisks -> Shatter both to stagger Azaroth and deal damage.
## - Phase 2 (<55% HP): Shifts sanctum pillars, raises 3 Shield Ritual Obelisks, adds Cataclysm Spiral.

signal phase_changed(new_phase: int)
signal spawner_spawned(spawner: Node)

const CULTIST_SPAWNER_SCENE: PackedScene = preload("res://scenes/enemies/cultist_spawner.tscn")
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/combat/projectile.tscn")

enum State {
	HOVER,
	BARRAGE_CHARGE,
	NOVA_WINDUP,
	NOVA_STRIKE,
	BLINK_CAST,
	SPIRAL_CAST,
	STAGGERED,
	PHASE_SHIFT,
	RECOVER,
}

@export var nova_damage: int = 30
@export var orb_damage: int = 17
@export var phase2_hp_ratio: float = 0.55

@onready var nova_hitbox: HitboxComponent = $Visual/NovaHitbox
@onready var telegraph_ring: MeshInstance3D = $Visual/TelegraphRing
@onready var shockwave_mesh: MeshInstance3D = $Visual/ShockwaveMesh
@onready var shield_dome: MeshInstance3D = $Visual/ShieldDome
@onready var aura_light: OmniLight3D = $Visual/AuraLight
@onready var cast_muzzle: Marker3D = $Visual/CastMuzzle

var phase: int = 1
var _state: State = State.HOVER
var _state_timer: float = 0.0
var _decision_cooldown: float = 1.15
var _attack_counter: int = 0
var _hover_time: float = 0.0
var _telegraph_mat: StandardMaterial3D
var _shield_mat: StandardMaterial3D
var _halo_outer: Node3D
var _halo_inner: Node3D
var _orbit_ring: Node3D
var _linked_spawners: Array = []
var _initial_obelisks_raised: bool = false
var _init_obelisk_timer: float = 0.35
var _diff_hp_mult: float = 1.0
var _diff_dmg_mult: float = 1.0
var _diff_spd_mult: float = 1.0


func _apply_variant_config() -> void:
	is_boss = true
	trophy_category = "boss_cultist_god"
	element_type = "lightning"


func _upgrade_visual_model() -> void:
	if visual == null:
		return

	var robe_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.14, 0.06, 0.20, 1.0), 0.14, 0.72)
	var crimson_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.56, 0.08, 0.22, 1.0), 0.18, 0.62)
	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.95, 0.74, 0.24, 1.0), 0.80, 0.26)
	var void_glow: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.86, 0.36, 1.0, 1.0), 0.10, 0.20,
		Color(0.78, 0.22, 1.0, 1.0), 3.6
	)
	var eye_glow: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.38, 0.65, 1.0), 0.08, 0.18,
		Color(1.0, 0.22, 0.56, 1.0), 4.0
	)

	# 1. Flowing levitating god-robes torso (BodyMesh receives hit-flash)
	if body_mesh:
		LowPolyMeshes.swap_mesh(
			body_mesh,
			LowPolyMeshes.lathe("azaroth_robes", [
				Vector3(1.18, -1.25, 0.70),
				Vector3(0.92, -0.55, 0.86),
				Vector3(0.74, 0.25, 0.98),
				Vector3(0.90, 0.96, 1.08),
				Vector3(0.56, 1.28, 1.05),
			], 8, 1.06, 0.92, false, true),
			robe_mat.duplicate()
		)
		body_mesh.position = Vector3(0.0, 1.95, 0.0)

		# Crimson ritual stole & golden sigil sash down the front
		LowPolyMeshes.add_detail(body_mesh, "Stole", LowPolyMeshes.beveled_block("azaroth_stole", Vector3(0.46, 2.25, 0.18), 0.04), crimson_mat, Vector3(0.0, -0.05, -0.78))
		LowPolyMeshes.add_detail(body_mesh, "ChestEye", LowPolyMeshes.crystal("azaroth_chest_gem", 0.24, 0.52, 5), void_glow, Vector3(0.0, 0.56, -0.88))

		# Towering spiked golden god-mantle pauldrons
		var p_mesh: ArrayMesh = LowPolyMeshes.pauldron("azaroth_pauld", 0.85, 0.78, 0.86)
		LowPolyMeshes.add_detail(body_mesh, "MantleL", p_mesh, gold_mat, Vector3(-1.12, 0.96, 0.0), Vector3(0.0, 0.0, 22.0))
		LowPolyMeshes.add_detail(body_mesh, "MantleR", p_mesh, gold_mat, Vector3(1.12, 0.96, 0.0), Vector3(0.0, 180.0, -22.0))

		# Tattered crimson ceremonial cape
		var cp: Node3D = Node3D.new()
		cp.name = "CapePivot"
		cp.position = Vector3(0.0, 1.05, 0.65)
		body_mesh.add_child(cp)
		LowPolyMeshes.add_detail(cp, "GodCape", LowPolyMeshes.cape("azaroth_cape", 1.95, 2.65, 0.18), crimson_mat, Vector3.ZERO)

	# 2. Horned Obsidian Cultist Deity Head / Mask + 3 Blazing Eldritch Eyes
	var head: MeshInstance3D = LowPolyMeshes.add_detail(
		visual, "DeityHead",
		LowPolyMeshes.beveled_block("azaroth_head", Vector3(0.84, 1.04, 0.88), 0.16, Vector2(0.86, 0.90), Vector2(0.66, 0.76)),
		robe_mat, Vector3(0.0, 3.65, -0.06)
	)
	if head:
		LowPolyMeshes.add_detail(head, "MaskFace", LowPolyMeshes.shield("azaroth_mask", 0.78, 0.96, 0.14), gold_mat, Vector3(0.0, -0.04, -0.44))
		LowPolyMeshes.add_detail(head, "EyeL", LowPolyMeshes.crystal("azaroth_eye", 0.09, 0.22, 4), eye_glow, Vector3(-0.18, 0.06, -0.54))
		LowPolyMeshes.add_detail(head, "EyeR", LowPolyMeshes.crystal("azaroth_eye", 0.09, 0.22, 4), eye_glow, Vector3(0.18, 0.06, -0.54))
		LowPolyMeshes.add_detail(head, "ThirdEye", LowPolyMeshes.crystal("azaroth_eye3", 0.11, 0.30, 5), void_glow, Vector3(0.0, 0.28, -0.54))
		# Sweeping curved deity crown horns
		LowPolyMeshes.add_detail(head, "HornOuterL", LowPolyMeshes.curved_horn("azaroth_h_ol", 1.35, 0.14, 0.025, Vector3(-0.48, 0.45, 0.12), 5, 5), gold_mat, Vector3(-0.34, 0.40, 0.0), Vector3(0.0, 0.0, 24.0))
		LowPolyMeshes.add_detail(head, "HornOuterR", LowPolyMeshes.curved_horn("azaroth_h_or", 1.35, 0.14, 0.025, Vector3(0.48, 0.45, 0.12), 5, 5), gold_mat, Vector3(0.34, 0.40, 0.0), Vector3(0.0, 0.0, -24.0))
		LowPolyMeshes.add_detail(head, "HornInnerL", LowPolyMeshes.curved_horn("azaroth_h_il", 0.85, 0.09, 0.02, Vector3(-0.18, 0.34, -0.06), 4, 5), void_glow, Vector3(-0.16, 0.48, -0.10), Vector3(0.0, 0.0, 12.0))
		LowPolyMeshes.add_detail(head, "HornInnerR", LowPolyMeshes.curved_horn("azaroth_h_ir", 0.85, 0.09, 0.02, Vector3(0.18, 0.34, -0.06), 4, 5), void_glow, Vector3(0.16, 0.48, -0.10), Vector3(0.0, 0.0, -12.0))

	# 3. Double Counter-Rotating Astral Halo behind Azaroth's head
	_halo_outer = Node3D.new()
	_halo_outer.name = "AstralHaloOuter"
	_halo_outer.position = Vector3(0.0, 3.65, 0.56)
	visual.add_child(_halo_outer)
	var seg_m: ArrayMesh = LowPolyMeshes.beveled_block("azaroth_halo_seg", Vector3(0.68, 0.14, 0.14), 0.03)
	for i in range(8):
		var a: float = (TAU / 8.0) * float(i)
		LowPolyMeshes.add_detail(_halo_outer, "OuterSeg_%d" % i, seg_m, gold_mat, Vector3(cos(a) * 1.55, sin(a) * 1.55, 0.0), Vector3(0.0, 0.0, rad_to_deg(a) + 90.0))
		LowPolyMeshes.add_detail(_halo_outer, "OuterGem_%d" % i, LowPolyMeshes.crystal("azaroth_hgem", 0.12, 0.42, 4), void_glow, Vector3(cos(a) * 1.92, sin(a) * 1.92, 0.0), Vector3(0.0, 0.0, rad_to_deg(a) - 90.0))

	_halo_inner = Node3D.new()
	_halo_inner.name = "AstralHaloInner"
	_halo_inner.position = Vector3(0.0, 3.65, 0.44)
	visual.add_child(_halo_inner)
	for i in range(6):
		var a: float = (TAU / 6.0) * float(i)
		LowPolyMeshes.add_detail(_halo_inner, "InnerGem_%d" % i, LowPolyMeshes.crystal("azaroth_igem", 0.11, 0.34, 4), eye_glow, Vector3(cos(a) * 1.05, sin(a) * 1.05, 0.0), Vector3(0.0, 0.0, rad_to_deg(a) - 90.0))

	# 4. 4 Orbiting Floating Arcane Relics around Azaroth's body
	_orbit_ring = Node3D.new()
	_orbit_ring.name = "OrbitingRelics"
	_orbit_ring.position = Vector3(0.0, 2.25, 0.0)
	visual.add_child(_orbit_ring)
	for i in range(4):
		var a: float = (TAU / 4.0) * float(i)
		LowPolyMeshes.add_detail(
			_orbit_ring, "OrbRelic_%d" % i,
			LowPolyMeshes.crystal("azaroth_orb_relic", 0.22, 0.72, 5),
			void_glow, Vector3(cos(a) * 1.75, 0.0, sin(a) * 1.75)
		)

	var vfx: Node3D = ElementalVFX.attach_element_vfx(visual, "lightning", 0.65, false, "AzarothAuraVFX")
	if vfx:
		vfx.position = Vector3(0.0, 2.35, 0.0)
	BossRevampCultistGod.apply(self)


func _on_enemy_ready() -> void:
	nova_hitbox.damage = nova_damage
	nova_hitbox.knockback_force = 13.5
	nova_hitbox.team = "enemy"
	nova_hitbox.owner_id = 0
	nova_hitbox.damage_type = "lightning"
	nova_hitbox.status_duration = 1.8

	telegraph_ring.visible = false
	shockwave_mesh.visible = false
	_telegraph_mat = _duplicate_mesh_material(telegraph_ring)
	_shield_mat = _duplicate_mesh_material(shield_dome)
	if shield_dome:
		shield_dome.visible = false

	_report_boss_bar()


func apply_difficulty_scale(hp_mult: float, damage_mult: float, speed_mult: float = 1.0) -> void:
	_diff_hp_mult = hp_mult
	_diff_dmg_mult = damage_mult
	_diff_spd_mult = speed_mult
	super.apply_difficulty_scale(hp_mult, damage_mult, speed_mult)


func _on_difficulty_scaled(damage_mult: float) -> void:
	nova_damage = maxi(1, int(round(nova_damage * damage_mult)))
	orb_damage = maxi(1, int(round(orb_damage * damage_mult)))
	if nova_hitbox:
		nova_hitbox.damage = nova_damage
	_report_boss_bar()


func _get_active_obelisk_count() -> int:
	var alive: Array = []
	for sp in _linked_spawners:
		if is_instance_valid(sp) and sp is CultistSpawner and not sp.health.is_dead:
			alive.append(sp)
	_linked_spawners = alive
	return _linked_spawners.size()


func _is_void_shielded() -> bool:
	return _get_active_obelisk_count() > 0


func _report_boss_bar() -> void:
	var ob_count: int = _get_active_obelisk_count()
	var note: String = ""
	if ob_count > 0:
		note = "VOID SHIELDED — DESTROY %d RITUAL OBELISK%s!" % [ob_count, "S" if ob_count != 1 else ""]
	elif _state == State.STAGGERED:
		note = "SHIELD SHATTERED — STAGGERED!"
	GameState.report_boss_health(enemy_name, health.current_health, health.max_health, phase, not health.is_dead, note)


func _sync_shield_state(announce_break: bool = true) -> void:
	var active_count: int = _get_active_obelisk_count()
	var should_shield: bool = active_count > 0 or _state == State.PHASE_SHIFT
	var was_shielded: bool = shield_dome != null and shield_dome.visible
	health.external_invulnerable = should_shield
	if shield_dome:
		shield_dome.visible = active_count > 0
	if was_shielded and active_count == 0 and announce_break and not health.is_dead and _state != State.PHASE_SHIFT:
		_deactivate_attack_nodes()
		_state = State.STAGGERED
		_state_timer = 2.2
		GameState.request_camera_shake(0.68, 0.45)
		var scene_root: Node = get_tree().current_scene
		if scene_root:
			ElementalVFX.spawn_impact_burst(scene_root, global_position + Vector3(0.0, 2.2, 0.0), "lightning", 1.8)
		GameState.log_event("VOID SHIELD SHATTERED! Azaroth is staggered — STRIKE NOW!")
	_report_boss_bar()


func _raise_ritual_obelisks(count: int) -> void:
	var parent_node: Node = get_parent()
	if parent_node == null:
		return
	var c: Vector3 = GameState.current_room_center
	var hx: float = maxf(6.0, GameState.current_room_half_size.x - 5.2)
	var hz: float = maxf(6.0, GameState.current_room_half_size.y - 5.8)

	var positions: Array = []
	if count == 2:
		positions = [
			Vector3(c.x - minf(11.0, hx), 0.0, c.z - 2.5),
			Vector3(c.x + minf(11.0, hx), 0.0, c.z - 2.5),
		]
	else:
		positions = [
			Vector3(c.x - minf(11.5, hx), 0.0, c.z - 6.0),
			Vector3(c.x + minf(11.5, hx), 0.0, c.z - 6.0),
			Vector3(c.x, 0.0, c.z + minf(7.8, hz)),
		]

	for i in range(mini(count, positions.size())):
		var spawner: CultistSpawner = CULTIST_SPAWNER_SCENE.instantiate() as CultistSpawner
		if spawner == null:
			continue
		spawner.initial_spawn_delay = 1.4 + float(i) * 1.1
		spawner.respawn_interval = 6.4 if phase == 1 else 5.6
		spawner.max_concurrent_minions = 2 if count == 2 else 1
		parent_node.add_child(spawner)
		spawner.global_position = positions[i]
		spawner.apply_difficulty_scale(_diff_hp_mult * 0.92, _diff_dmg_mult, _diff_spd_mult)
		spawner.link_to_boss(self)
		spawner.spawner_destroyed.connect(_on_linked_obelisk_destroyed)
		_linked_spawners.append(spawner)
		spawner_spawned.emit(spawner)

	_sync_shield_state(false)
	GameState.request_camera_shake(0.55, 0.45)
	GameState.log_event("%s raises %d Shield Ritual Obelisks! Destroy them all to break the Void Shield!" % [enemy_name, count])


func _on_linked_obelisk_destroyed(_spawner: CultistSpawner) -> void:
	call_deferred("_sync_shield_state", true)


func _apply_idle_emission() -> void:
	if _body_material == null:
		return
	if phase >= 2:
		_body_material.emission_enabled = true
		_body_material.emission = Color(0.76, 0.20, 1.0)
		_body_material.emission_energy_multiplier = 0.85
	else:
		_body_material.emission_enabled = false


func _on_health_changed(current: int, max_hp: int) -> void:
	super._on_health_changed(current, max_hp)
	_report_boss_bar()
	if phase == 1 and not health.is_dead and float(current) <= float(max_hp) * phase2_hp_ratio:
		_enter_phase_two()


func _on_died(source_id: int) -> void:
	if shield_dome:
		shield_dome.visible = false
	GameState.report_boss_health(enemy_name, 0, health.max_health, phase, false, "")
	GameState.request_camera_shake(0.85, 0.65)
	super._on_died(source_id)


func _enter_phase_two() -> void:
	phase = 2
	_deactivate_attack_nodes()
	_state = State.PHASE_SHIFT
	_state_timer = 1.25
	health.external_invulnerable = true
	move_speed *= 1.15
	if aura_light:
		aura_light.light_color = Color(1.0, 0.22, 0.72)
		aura_light.light_energy = 5.0
	_refresh_status_visual()
	GameState.request_camera_shake(0.72, 0.80)
	_report_boss_bar()
	GameState.log_event("%s ASCENDS! The Void Altar tears open — 3 Ritual Obelisks awaken!" % enemy_name)
	phase_changed.emit(2)


func _update_walk_motion(delta: float) -> void:
	if visual == null:
		return
	_hover_time += delta
	var bob_amp: float = 0.08 if _state == State.STAGGERED else 0.22
	var base_y: float = -0.35 if _state == State.STAGGERED else 0.25
	visual.position.y = lerpf(visual.position.y, base_y + sin(_hover_time * 2.4) * bob_amp, 6.0 * delta)
	if _halo_outer:
		_halo_outer.rotation.z += delta * (1.8 if phase >= 2 else 0.95)
	if _halo_inner:
		_halo_inner.rotation.z -= delta * (2.6 if phase >= 2 else 1.45)
	if _orbit_ring:
		_orbit_ring.rotation.y += delta * (2.2 if phase >= 2 else 1.25)
	if shield_dome and shield_dome.visible:
		var pulse: float = 1.0 + sin(_hover_time * 4.5) * 0.035
		shield_dome.scale = Vector3.ONE * pulse
		shield_dome.rotation.y += delta * 0.75


func _tick_ai(delta: float, target: Node3D) -> void:
	if not _initial_obelisks_raised and not health.is_dead:
		_init_obelisk_timer -= delta
		if _init_obelisk_timer <= 0.0:
			_initial_obelisks_raised = true
			_raise_ritual_obelisks(2)

	var spd_mult: float = get_speed_multiplier()
	var tempo: float = 1.22 if phase >= 2 else 1.0
	var shielded_pace: float = 0.78 if _is_void_shielded() else 1.0

	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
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
			visual.scale = Vector3.ONE * (1.0 + sin(_state_timer * 24.0) * 0.08)
			if _state_timer <= 0.0:
				visual.scale = Vector3.ONE
				_raise_ritual_obelisks(3)
				_start_spiral_cast()

		State.STAGGERED:
			velocity.x = move_toward(velocity.x, 0.0, 26.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 26.0 * delta)
			_state_timer -= delta
			if _state_timer <= 0.0:
				_state = State.HOVER
				_decision_cooldown = 0.85
				_report_boss_bar()

		State.HOVER:
			var desired_dir: Vector3 = Vector3.ZERO
			if dist > 11.5:
				desired_dir = dir
			elif dist < 5.5:
				desired_dir = -dir
			else:
				desired_dir = Vector3(-dir.z, 0.0, dir.x) * (1.0 if sin(_hover_time * 0.6) >= 0.0 else -1.0)
			var steer: Vector3 = compute_avoidance_direction(desired_dir, delta, 3.2, 0.95)
			_face_direction(dir, delta)
			velocity.x = steer.x * move_speed * spd_mult
			velocity.z = steer.z * move_speed * spd_mult

			_decision_cooldown -= delta * spd_mult * tempo * shielded_pace
			if _decision_cooldown <= 0.0:
				_pick_next_attack(dist)

		State.BARRAGE_CHARGE:
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
			_face_direction(dir, delta)
			_state_timer -= delta * spd_mult * tempo
			if _state_timer <= 0.0:
				_fire_eldritch_barrage(dir)
				_start_recover(0.82)

		State.NOVA_WINDUP:
			velocity.x = move_toward(velocity.x, 0.0, 22.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 22.0 * delta)
			_state_timer -= delta * spd_mult * tempo
			var t: float = 1.0 - clampf(_state_timer / 0.95, 0.0, 1.0)
			telegraph_ring.scale = Vector3(lerpf(0.28, 1.0, t), 1.0, lerpf(0.28, 1.0, t))
			if _telegraph_mat:
				_telegraph_mat.albedo_color = Color(0.86, 0.24, 1.0, 0.34 + t * 0.44)
				_telegraph_mat.emission_energy_multiplier = 1.6 + t * 2.8
			if _state_timer <= 0.0:
				_state = State.NOVA_STRIKE
				_state_timer = 0.24
				telegraph_ring.visible = false
				shockwave_mesh.visible = false
				shockwave_mesh.scale = Vector3(0.45, 1.0, 0.45)
				nova_hitbox.activate()
				GameState.request_camera_shake(0.54, 0.32)
				_fire_void_nova(14 if phase >= 2 else 10)

		State.NOVA_STRIKE:
			velocity.x = 0.0
			velocity.z = 0.0
			_state_timer -= delta
			var t: float = 1.0 - clampf(_state_timer / 0.24, 0.0, 1.0)
			shockwave_mesh.scale = Vector3(lerpf(0.45, 1.15, t), 1.0, lerpf(0.45, 1.15, t))
			if _state_timer <= 0.0:
				shockwave_mesh.visible = false
				nova_hitbox.deactivate()
				_start_recover(0.92)

		State.BLINK_CAST:
			velocity.x = 0.0
			velocity.z = 0.0
			_state_timer -= delta
			visual.scale = Vector3.ONE * clampf(_state_timer / 0.45, 0.2, 1.0)
			if _state_timer <= 0.0:
				_perform_abyssal_blink()
				visual.scale = Vector3.ONE
				_fire_eldritch_barrage(dir)
				_start_recover(0.75)

		State.SPIRAL_CAST:
			velocity.x = 0.0
			velocity.z = 0.0
			_state_timer -= delta
			var t: float = 1.0 - clampf(_state_timer / 0.78, 0.0, 1.0)
			telegraph_ring.scale = Vector3(lerpf(0.25, 0.85, t), 1.0, lerpf(0.25, 0.85, t))
			if _state_timer <= 0.0:
				telegraph_ring.visible = false
				_fire_cataclysm_spiral()
				GameState.request_camera_shake(0.46, 0.28)
				_start_recover(0.95)

		State.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			_state_timer -= delta * spd_mult * tempo
			if _state_timer <= 0.0:
				_state = State.HOVER
				_decision_cooldown = 0.75 if phase >= 2 else 1.05


func _pick_next_attack(dist: float) -> void:
	_attack_counter += 1
	if phase >= 2 and _attack_counter % 4 == 0:
		_start_spiral_cast()
		return
	if _attack_counter % 3 == 0:
		_state = State.BLINK_CAST
		_state_timer = 0.45
		return
	if dist <= 6.2 or _attack_counter % 2 == 0:
		_start_nova_windup()
	else:
		_state = State.BARRAGE_CHARGE
		_state_timer = 0.65


func _start_nova_windup() -> void:
	_state = State.NOVA_WINDUP
	_state_timer = 0.95
	telegraph_ring.visible = false
	telegraph_ring.scale = Vector3(0.28, 1.0, 0.28)
	SoundManager.play_enemy_windup("spell", global_position, true)


func _start_spiral_cast() -> void:
	_state = State.SPIRAL_CAST
	_state_timer = 0.78
	telegraph_ring.visible = false
	telegraph_ring.scale = Vector3(0.25, 1.0, 0.25)
	SoundManager.play_enemy_windup("spell", global_position, true)


func _start_recover(duration: float) -> void:
	_state = State.RECOVER
	_state_timer = duration


func _perform_abyssal_blink() -> void:
	var c: Vector3 = GameState.current_room_center
	var anchors: Array = [
		Vector3(c.x, 0.2, c.z - 8.5),
		Vector3(c.x - 8.5, 0.2, c.z - 2.5),
		Vector3(c.x + 8.5, 0.2, c.z - 2.5),
		Vector3(c.x, 0.2, c.z + 4.5),
	]
	var best: Vector3 = anchors[randi() % anchors.size()]
	var best_d: float = 0.0
	for a in anchors:
		var d: float = global_position.distance_to(a)
		if d > best_d and randf() < 0.75:
			best_d = d
			best = a
	var scene_root: Node = get_tree().current_scene
	if scene_root:
		ElementalVFX.spawn_impact_burst(scene_root, global_position + Vector3(0.0, 2.0, 0.0), "lightning", 1.2)
	SoundManager.play_sfx_at("cast_void", global_position, 0.90, 0.86, 0.05)
	SoundManager.play_sfx_at("dash_whoosh", global_position, 0.76, 0.72, 0.05)
	global_position = best
	if scene_root:
		ElementalVFX.spawn_impact_burst(scene_root, global_position + Vector3(0.0, 2.0, 0.0), "lightning", 1.3)


func _fire_eldritch_barrage(aim_dir: Vector3) -> void:
	SoundManager.play_enemy_cast("cultist_bolt", global_position, true)
	var count: int = 7 if phase >= 2 else 5
	var step: float = deg_to_rad(13.0)
	var half: float = float(count - 1) * 0.5
	for i in range(count):
		var ang: float = (float(i) - half) * step
		var elem: String = "lightning" if (i % 2 == 0) else "poison"
		_spawn_eldritch_orb(aim_dir.rotated(Vector3.UP, ang), 14.5 if phase == 1 else 16.2, elem)


func _fire_void_nova(count: int) -> void:
	SoundManager.play_sfx_at("boss_slam", global_position, 0.95, 1.05, 0.04)
	SoundManager.play_enemy_cast("lightning", global_position, true)
	for i in range(count):
		var ang: float = (TAU / float(count)) * float(i)
		var elem: String = "lightning" if (i % 2 == 0) else "fire"
		_spawn_eldritch_orb(Vector3(sin(ang), 0.0, cos(ang)), 12.2, elem)


func _fire_cataclysm_spiral() -> void:
	SoundManager.play_enemy_cast("lightning", global_position, true)
	var count: int = 12
	for i in range(count):
		var a1: float = (TAU / float(count)) * float(i)
		_spawn_eldritch_orb(Vector3(sin(a1), 0.0, cos(a1)), 13.8, "lightning")
		var a2: float = a1 + (TAU / float(count)) * 0.5
		_spawn_eldritch_orb(Vector3(sin(a2), 0.0, cos(a2)), 9.8, "poison")


func _spawn_eldritch_orb(shot_dir: Vector3, spd: float, elem: String) -> void:
	var bolt: Projectile = PROJECTILE_SCENE.instantiate() as Projectile
	get_tree().current_scene.add_child(bolt)
	bolt.global_position = cast_muzzle.global_position
	var col: Color = Color(0.88, 0.34, 1.0, 1.0) if elem == "lightning" else ElementalVFX.get_element_color(elem)
	var cfg: Dictionary = {
		"id": elem,
		"color": col,
		"speed": spd,
		"lifetime": 2.9,
		"knockback": 5.4,
		"scale_mult": 1.48,
	}
	if elem == "lightning":
		cfg["shock_duration"] = 1.6
	elif elem == "poison":
		cfg["poison_duration"] = 4.0
		cfg["poison_dps"] = 5
	elif elem == "fire":
		cfg["burn_duration"] = 3.2
		cfg["burn_dps"] = 5
	bolt.setup(shot_dir, "enemy", 0, orb_damage, cfg)


func _deactivate_attack_nodes() -> void:
	if nova_hitbox:
		nova_hitbox.deactivate()
	if telegraph_ring:
		telegraph_ring.visible = false
	if shockwave_mesh:
		shockwave_mesh.visible = false
