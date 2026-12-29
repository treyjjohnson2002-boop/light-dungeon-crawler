class_name Player
extends CharacterBody3D
## Light 3D dungeon crawler player controller with 3-hit melee combo,
## dedicated casting arm, elemental sword glow, dash i-frames, and leveling.

@export var peer_id: int = 1
@export var move_speed: float = 7.2
@export var acceleration: float = 44.0
@export var friction: float = 36.0
@export var gravity: float = 24.0

@export var dash_speed: float = 17.5
@export var dash_duration: float = 0.18
@export var dash_cooldown: float = 0.9
@export var dash_lockout: float = 0.28
@export var jump_velocity: float = 9.4
@export var max_stamina: float = 100.0
@export var stamina_regen_rate: float = 28.0
@export var stamina_regen_delay: float = 0.50
@export var dash_stamina_cost: float = 35.0
@export var jump_stamina_cost: float = 18.0
@export var bow_draw_time: float = 0.62
@export var bow_draw_stamina_rate: float = 18.0
@export var bow_hold_stamina_rate: float = 24.0

@export var melee_damage: int = 25
@export var combo_reset_window: float = 0.95

@export var ranged_damage: int = 18
@export var ranged_cooldown: float = 0.68
@export var cast_anim_duration: float = 0.36
@export var projectile_scene: PackedScene = preload("res://scenes/combat/projectile.tscn")

@onready var player_input: PlayerInput = $PlayerInput
@onready var health: HealthComponent = $HealthComponent
@onready var progression: ProgressionComponent = $ProgressionComponent
@onready var inventory: InventoryComponent = $InventoryComponent
@onready var melee_hitbox: HitboxComponent = $Visual/MeleeHitbox
@onready var visual: Node3D = $Visual
@onready var body_mesh: MeshInstance3D = $Visual/BodyMesh
@onready var armor_visual: Node3D = $Visual/ArmorVisual
@onready var armor_chest_mesh: MeshInstance3D = $Visual/ArmorVisual/ArmorChestMesh
@onready var armor_pauldron_l: MeshInstance3D = $Visual/ArmorVisual/ArmorPauldronL
@onready var armor_pauldron_r: MeshInstance3D = $Visual/ArmorVisual/ArmorPauldronR
@onready var armor_trim_mesh: MeshInstance3D = $Visual/ArmorVisual/ArmorTrimMesh
@onready var armor_sigil_mesh: MeshInstance3D = $Visual/ArmorVisual/ArmorSigilMesh
@onready var leg_pivot_l: Node3D = $Visual/LegPivotL
@onready var leg_pivot_r: Node3D = $Visual/LegPivotR
@onready var cape_pivot: Node3D = $Visual/CapePivot
@onready var cape_mesh: MeshInstance3D = $Visual/CapePivot/CapeMesh
@onready var helm_crest_mesh: MeshInstance3D = $Visual/HelmCrestMesh
@onready var visor_mesh: MeshInstance3D = $Visual/VisorMesh
@onready var hero_light: OmniLight3D = $Visual/HeroLight
@onready var weapon_pivot: Node3D = $Visual/WeaponPivot
@onready var sword_mesh: MeshInstance3D = $Visual/WeaponPivot/SwordMesh
@onready var slash_arc: MeshInstance3D = $Visual/SlashArcMesh
@onready var cast_arm_pivot: Node3D = $Visual/CastArmPivot
@onready var cast_orb_mesh: MeshInstance3D = $Visual/CastArmPivot/CastOrbMesh
@onready var ranged_muzzle: Marker3D = $Visual/CastArmPivot/RangedMuzzle

var _facing_dir: Vector3 = Vector3.FORWARD
var _aim_dir_3d: Vector3 = Vector3.FORWARD
var _aim_pitch: float = 0.0
var _walk_phase: float = 0.0
var _prev_step_index: int = 0
var _idle_phase: float = 0.0
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD
var _stamina: float = 100.0
var _stamina_regen_timer: float = 0.0
var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _low_stamina_flash: float = 0.0

# Melee & weapon-class combat state
var _combo_step: int = 0
var _combo_window_timer: float = 0.0
var _melee_timer: float = 0.0
var _melee_duration: float = 0.28
var _melee_hitbox_start: float = 0.06
var _melee_hitbox_end: float = 0.24
var _melee_hitbox_active: bool = false
var _melee_cooldown_timer: float = 0.0
var _active_melee_style: String = "sword"
var _is_heavy_special: bool = false
var _wind_trail_tint: Color = Color(0.90, 0.96, 1.0, 1.0)
var _melee_hitbox_base_pos: Vector3 = Vector3(0.0, 0.95, -1.2)

# Articulated arm pivots, wrist weapon socket, dynamic 3D weapon & sword-tip wind trail
var _right_arm_rig: Node3D = null
var _right_elbow_pivot: Node3D = null
var _weapon_hand_pivot: Node3D = null
var _default_sword_root: Node3D = null
var _left_elbow_pivot: Node3D = null
var _weapon_hand_rest_pos: Vector3 = Vector3(0.0, 0.0, -0.32)
var _sword_wind_trail: SwordWindTrail = null
var _default_sword_tip_marker: Node3D = null
var _default_sword_inner_marker: Node3D = null
var _weapon_muzzle_marker: Marker3D = null
var _bow_limb_top_pivot: Node3D = null
var _bow_limb_bot_pivot: Node3D = null
var _bow_string_upper: Node3D = null
var _bow_string_lower: Node3D = null
var _bow_arrow_node: Node3D = null
var _bow_arrow_mat: StandardMaterial3D = null
var _custom_weapon_node: Node3D = null
var _custom_weapon_id: String = ""
var _staff_orb_mat: StandardMaterial3D = null

# Ranged weapon motion, hold-to-draw bow state & melee swing-tangent tracking
var _weapon_action_timer: float = 0.0
var _weapon_action_duration: float = 0.26
var _weapon_action_kind: String = ""
var _wand_flick_side: int = 1
var _bow_drawing: bool = false
var _bow_draw_is_volley: bool = false
var _bow_draw_ratio: float = 0.0
var _bow_draw_hold_time: float = 0.0
var _prev_swing_angles: Vector2 = Vector2.ZERO
var _has_prev_swing_angles: bool = false

# Casting arm & sword glow state
var _ranged_cooldown_timer: float = 0.0
var _ranged_cooldown_max: float = 0.68
var _cast_anim_timer: float = 0.0
var _sword_glow_timer: float = 0.0
var _cast_arm_rest_pos: Vector3 = Vector3.ZERO

# Equipment, level-up upgrade bonuses & elixir buff state
var _base_max_health: int = 100
var _fury_buff_timer: float = 0.0
var _fury_damage_mult: float = 1.0
var _bonus_attack_speed: float = 0.0
var _bonus_crit_chance: float = 0.0
var _bonus_defense: int = 0
var _bonus_all_res: int = 0
var _bonus_lifesteal_on_kill: int = 0
var _bonus_spell_cdr: float = 0.0
var _bonus_melee_reach: float = 0.0
var _bonus_knockback_mult: float = 1.0

# Elemental status debuff state (from elemental enemy attacks)
var _burn_timer: float = 0.0
var _burn_dps: int = 4
var _burn_tick_accum: float = 0.0
var _poison_timer: float = 0.0
var _poison_dps: int = 4
var _poison_tick_accum: float = 0.0
var _chill_timer: float = 0.0
var _shock_timer: float = 0.0
var _status_vfx_node: Node3D = null
var _status_vfx_elem: String = ""
var _orb_vfx_node: Node3D = null

var _knockback_velocity: Vector3 = Vector3.ZERO
var _hit_flash_timer: float = 0.0
var _base_body_material: StandardMaterial3D
var _sword_material: StandardMaterial3D
var _slash_material: StandardMaterial3D
var _orb_material: StandardMaterial3D
var _armor_plate_material: StandardMaterial3D
var _armor_trim_material: StandardMaterial3D


func _ready() -> void:
	_base_max_health = health.max_health
	_stamina = max_stamina
	_melee_hitbox_base_pos = melee_hitbox.position
	melee_hitbox.damage = melee_damage
	melee_hitbox.owner_id = peer_id
	melee_hitbox.team = "player"
	slash_arc.visible = false

	var style_info: Dictionary = LowPolyStylizer.upgrade_player(self)
	_cast_arm_rest_pos = cast_arm_pivot.position
	_right_arm_rig = style_info.get("right_arm_rig", null) as Node3D
	_right_elbow_pivot = style_info.get("right_elbow_pivot", null) as Node3D
	_weapon_hand_pivot = style_info.get("weapon_hand_pivot", null) as Node3D
	_default_sword_root = style_info.get("default_sword_root", null) as Node3D
	_left_elbow_pivot = style_info.get("left_elbow_pivot", null) as Node3D
	if _weapon_hand_pivot:
		_weapon_hand_rest_pos = _weapon_hand_pivot.position

	_default_sword_tip_marker = style_info.get("sword_tip_marker", null) as Node3D
	_default_sword_inner_marker = style_info.get("sword_inner_marker", null) as Node3D
	if _default_sword_tip_marker and _default_sword_inner_marker:
		_sword_wind_trail = SwordWindTrail.new()
		_sword_wind_trail.name = "SwordWindTrail"
		add_child(_sword_wind_trail)
		_sword_wind_trail.bind_markers(_default_sword_tip_marker, _default_sword_inner_marker)

	_base_body_material = _duplicate_mesh_material(body_mesh)
	_sword_material = _duplicate_mesh_material(sword_mesh)
	_slash_material = _duplicate_mesh_material(slash_arc)
	_orb_material = _duplicate_mesh_material(cast_orb_mesh)
	_armor_plate_material = _duplicate_mesh_material(armor_chest_mesh)
	if _armor_plate_material:
		armor_pauldron_l.set_surface_override_material(0, _armor_plate_material)
		armor_pauldron_r.set_surface_override_material(0, _armor_plate_material)
		for extra_plate in style_info.get("armor_plate_nodes", []):
			if extra_plate is MeshInstance3D:
				(extra_plate as MeshInstance3D).set_surface_override_material(0, _armor_plate_material)
	_armor_trim_material = _duplicate_mesh_material(armor_trim_mesh)
	if _armor_trim_material:
		armor_sigil_mesh.set_surface_override_material(0, _armor_trim_material)
		for extra_trim in style_info.get("armor_trim_nodes", []):
			if extra_trim is MeshInstance3D:
				(extra_trim as MeshInstance3D).set_surface_override_material(0, _armor_trim_material)

	health.health_changed.connect(_on_health_changed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)

	progression.xp_changed.connect(_on_xp_changed)
	progression.leveled_up.connect(_on_leveled_up)
	progression.element_changed.connect(_on_element_changed)

	inventory.inventory_changed.connect(_on_inventory_changed)

	GameState.register_player(peer_id, self)
	GameState.camera_mode_changed.connect(_on_camera_mode_changed)
	GameState.trophy_kill_recorded.connect(_on_enemy_killed_for_sustain)
	if not GameState.carried_run_state.is_empty():
		var carried: Dictionary = GameState.carried_run_state
		melee_damage = int(carried.get("melee_damage", melee_damage))
		ranged_damage = int(carried.get("ranged_damage", ranged_damage))
		_base_max_health = int(carried.get("base_max_health", _base_max_health))
		move_speed = float(carried.get("move_speed", move_speed))
		max_stamina = float(carried.get("max_stamina", max_stamina))
		stamina_regen_rate = float(carried.get("stamina_regen_rate", stamina_regen_rate))
		_stamina = max_stamina
		_bonus_attack_speed = float(carried.get("bonus_attack_speed", 0.0))
		_bonus_crit_chance = float(carried.get("bonus_crit_chance", 0.0))
		_bonus_defense = int(carried.get("bonus_defense", 0))
		_bonus_all_res = int(carried.get("bonus_all_res", 0))
		_bonus_lifesteal_on_kill = int(carried.get("bonus_lifesteal_on_kill", 0))
		_bonus_spell_cdr = float(carried.get("bonus_spell_cdr", 0.0))
		_bonus_melee_reach = float(carried.get("bonus_melee_reach", 0.0))
		_bonus_knockback_mult = float(carried.get("bonus_knockback_mult", 1.0))
		if progression and carried.has("progression"):
			progression.import_state(carried["progression"])
		if inventory and carried.has("inventory"):
			inventory.import_snapshot(carried["inventory"])
	GameState.report_player_health(peer_id, health.current_health, health.max_health)
	GameState.report_player_xp(peer_id, progression.current_xp, progression.xp_to_next, progression.level)
	GameState.report_player_inventory(peer_id, inventory.get_snapshot())
	_apply_cosmetics()
	_sync_equipment_stats(true)
	_sync_active_spell_visuals()
	_sync_camera_visibility(GameState.first_person_camera)


func export_run_state(floor_loop: int) -> Dictionary:
	return {
		"floor_loop": floor_loop,
		"melee_damage": melee_damage,
		"ranged_damage": ranged_damage,
		"base_max_health": _base_max_health,
		"move_speed": move_speed,
		"max_stamina": max_stamina,
		"stamina_regen_rate": stamina_regen_rate,
		"bonus_attack_speed": _bonus_attack_speed,
		"bonus_crit_chance": _bonus_crit_chance,
		"bonus_defense": _bonus_defense,
		"bonus_all_res": _bonus_all_res,
		"bonus_lifesteal_on_kill": _bonus_lifesteal_on_kill,
		"bonus_spell_cdr": _bonus_spell_cdr,
		"bonus_melee_reach": _bonus_melee_reach,
		"bonus_knockback_mult": _bonus_knockback_mult,
		"progression": progression.export_state() if progression else {},
		"inventory": inventory.get_snapshot() if inventory else {},
	}


func _exit_tree() -> void:
	if GameState.camera_mode_changed.is_connected(_on_camera_mode_changed):
		GameState.camera_mode_changed.disconnect(_on_camera_mode_changed)
	if GameState.trophy_kill_recorded.is_connected(_on_enemy_killed_for_sustain):
		GameState.trophy_kill_recorded.disconnect(_on_enemy_killed_for_sustain)
	GameState.unregister_player(peer_id)


func _physics_process(delta: float) -> void:
	_tick_timers(delta)

	if health.is_dead:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)
		_apply_gravity(delta)
		move_and_slide()
		return

	var cam: Camera3D = get_viewport().get_camera_3d()
	player_input.poll_local_input(cam, global_position)
	if player_input.aim_direction_3d.length_squared() > 0.001:
		_aim_dir_3d = player_input.aim_direction_3d.normalized()
	_aim_pitch = player_input.aim_pitch

	if is_on_floor():
		_coyote_timer = 0.10
	elif _coyote_timer > 0.0:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if player_input.jump_pressed:
		_jump_buffer_timer = 0.10
	elif _jump_buffer_timer > 0.0:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)

	if player_input.cycle_spell_pressed:
		var info: Dictionary = progression.cycle_element()
		SoundManager.play_sfx("spell_cycle", 0.72, 1.0, 0.05)
		if inventory and not inventory.can_cast_spells():
			GameState.log_event("Active Spell: %s (Equip a Staff, Wand, or Spell Ring to cast!)" % str(info["label"]))
		else:
			GameState.log_event("Active Spell: %s (Lv %d)" % [info["label"], int(info["spell_level"])])

	if player_input.use_potion_pressed:
		use_quick_potion()

	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0 and _dash_timer <= 0.0:
		_try_jump()

	if player_input.dash_pressed and _dash_cooldown_timer <= 0.0 and _dash_timer <= 0.0:
		_try_start_dash()

	if _dash_timer > 0.0:
		velocity.x = _dash_dir.x * dash_speed
		velocity.z = _dash_dir.z * dash_speed
	else:
		_handle_movement(delta)
		_handle_combat(delta)

	if _knockback_velocity.length_squared() > 0.01:
		velocity.x += _knockback_velocity.x
		velocity.z += _knockback_velocity.z
		_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, 38.0 * delta)

	_update_facing(delta)
	_update_walk_motion(delta)
	_apply_gravity(delta)
	move_and_slide()


func gain_xp(amount: int) -> void:
	progression.add_xp(amount)


func collect_loot(loot_data: Dictionary) -> bool:
	if health.is_dead or inventory == null:
		return false
	var kind: String = str(loot_data.get("kind", "gold"))
	if kind == "gold":
		var amount: int = int(loot_data.get("amount", 10))
		inventory.add_gold(amount)
		SoundManager.play_sfx("pickup_gold", 0.72, 1.0, 0.08, 0.05)
		GameState.log_event("Picked up +%d Gold (Total: %dg)" % [amount, inventory.gold])
		return true

	var item_id: String = str(loot_data.get("item_id", ""))
	var qty: int = int(loot_data.get("qty", 1))
	var res: Dictionary = inventory.add_item(item_id, qty, true)
	if not bool(res.get("added", false)):
		if bool(res.get("bag_full", false)):
			GameState.log_event("Inventory full! Press I to use or swap items.")
		return false

	SoundManager.play_sfx("pickup_item", 0.78, 1.0, 0.06, 0.05)
	var def: Dictionary = res.get("def", {})
	var item_name: String = str(def.get("name", item_id))
	if bool(res.get("auto_equipped", false)):
		GameState.log_event("Equipped %s! (%s)" % [item_name, str(def.get("description", ""))])
	else:
		GameState.log_event("Looted %s (Press I for Inventory)" % item_name)
	return true


func use_quick_potion() -> bool:
	if health.is_dead or inventory == null:
		return false
	if health.current_health >= health.max_health:
		GameState.log_event("Health is already full!")
		return false
	var def: Dictionary = inventory.consume_by_id("health_potion")
	if def.is_empty():
		GameState.log_event("No Health Potions left!")
		return false
	_apply_consumable(def)
	return true


func use_or_equip_bag_item(bag_index: int) -> void:
	if health.is_dead or inventory == null:
		return
	if bag_index < 0 or bag_index >= inventory.bag.size():
		return
	var entry: Dictionary = inventory.bag[bag_index]
	var item_type: String = str(entry.get("type", ""))
	if item_type == "consumable":
		if str(entry.get("id", "")) == "health_potion" and health.current_health >= health.max_health:
			GameState.log_event("Health is already full!")
			return
		var def: Dictionary = inventory.consume_from_bag(bag_index)
		if not def.is_empty():
			_apply_consumable(def)
	else:
		var equipped: Dictionary = inventory.equip_from_bag(bag_index)
		if not equipped.is_empty():
			SoundManager.play_sfx("pickup_item", 0.72, 1.06, 0.04)
			GameState.log_event("Equipped %s! (%s)" % [str(equipped["name"]), str(equipped["description"])])


func remove_bag_item(bag_index: int) -> void:
	if inventory == null:
		return
	var removed: Dictionary = inventory.remove_from_bag(bag_index)
	if not removed.is_empty():
		SoundManager.play_sfx("ui_click", 0.65, 0.88, 0.04)
		GameState.log_event("Removed %s from inventory." % str(removed["name"]))


func unequip_gear_slot(slot_type: String) -> void:
	if inventory == null:
		return
	var res: Dictionary = inventory.unequip_slot(slot_type)
	if bool(res.get("ok", false)):
		SoundManager.play_sfx("ui_click", 0.68, 0.94, 0.04)
		var item: Dictionary = res.get("item", {})
		GameState.log_event("Unequipped %s." % str(item.get("name", slot_type)))
	elif str(res.get("reason", "")) == "bag_full":
		GameState.log_event("Bag is full! Remove an item before unequipping.")


func sell_bag_item(bag_index: int) -> Dictionary:
	if inventory == null:
		return {"ok": false}
	var res: Dictionary = inventory.sell_from_bag(bag_index)
	if bool(res.get("ok", false)):
		SoundManager.play_sfx("pickup_gold", 0.76, 1.05, 0.06)
		GameState.log_event("Sold %s for +%dg! (Treasury: %dg)" % [str(res["name"]), int(res["gold"]), GameState.banked_gold])
	return res


func sell_all_extra_gear() -> Dictionary:
	if inventory == null:
		return {"ok": false, "count": 0, "gold": 0}
	var res: Dictionary = inventory.sell_all_extra_gear()
	if bool(res.get("ok", false)):
		SoundManager.play_sfx("pickup_gold", 0.88, 1.08, 0.04)
		GameState.log_event("Sold %d spare gear item(s) for +%dg! (Treasury: %dg)" % [int(res["count"]), int(res["gold"]), GameState.banked_gold])
	return res


func buy_merchant_item(item_id: String, price_override: int = -1) -> Dictionary:
	if inventory == null:
		return {"ok": false, "message": "No inventory available."}
	var res: Dictionary = inventory.buy_item(item_id, price_override)
	if bool(res.get("ok", false)):
		SoundManager.play_sfx("pickup_item", 0.80, 1.04, 0.04)
		var equip_tag: String = " (Auto-Equipped!)" if bool(res.get("auto_equipped", false)) else ""
		GameState.log_event("Bought %s for %dg%s! (Treasury: %dg)" % [str(res["name"]), int(res["gold"]), equip_tag, GameState.banked_gold])
	return res


func _apply_cosmetics() -> void:
	var cape_cfg: Dictionary = GameState.get_cape_cosmetic()
	var aura_cfg: Dictionary = GameState.get_aura_cosmetic()

	var cape_mat: StandardMaterial3D = _duplicate_mesh_material(cape_mesh)
	if cape_mat:
		cape_mat.albedo_color = cape_cfg["cape_color"]
	var crest_mat: StandardMaterial3D = _duplicate_mesh_material(helm_crest_mesh)
	if crest_mat:
		var c_col: Color = cape_cfg["crest_color"]
		crest_mat.albedo_color = c_col
		if str(cape_cfg["id"]) != "crimson_royal":
			crest_mat.emission_enabled = true
			crest_mat.emission = c_col
			crest_mat.emission_energy_multiplier = 0.9
	if _base_body_material:
		_base_body_material.albedo_color = cape_cfg["tunic_color"]

	if hero_light:
		hero_light.light_color = aura_cfg["light_color"]
		hero_light.light_energy = float(aura_cfg["light_energy"])
	var visor_mat: StandardMaterial3D = _duplicate_mesh_material(visor_mesh)
	if visor_mat:
		var v_col: Color = aura_cfg["visor_color"]
		visor_mat.albedo_color = v_col
		visor_mat.emission = v_col
		visor_mat.emission_energy_multiplier = 2.2


func _apply_consumable(def: Dictionary) -> void:
	SoundManager.play_sfx("potion_drink", 0.86, 1.0, 0.05)
	var heal_amt: int = int(def.get("heal", 0))
	if heal_amt > 0:
		health.heal(heal_amt)
		_hit_flash_timer = 0.22
		if _base_body_material:
			_base_body_material.emission_enabled = true
			_base_body_material.emission = Color(0.25, 0.95, 0.45)
			_base_body_material.emission_energy_multiplier = 1.8
		GameState.log_event("Drank %s (+%d HP)!" % [str(def["name"]), heal_amt])

	var buff_dur: float = float(def.get("buff_duration", 0.0))
	if buff_dur > 0.0:
		_fury_damage_mult = float(def.get("buff_mult", 1.45))
		_fury_buff_timer = maxf(_fury_buff_timer, buff_dur)
		_hit_flash_timer = 0.3
		if _base_body_material:
			_base_body_material.emission_enabled = true
			_base_body_material.emission = Color(1.0, 0.55, 0.15)
			_base_body_material.emission_energy_multiplier = 2.2
		GameState.log_event("Drank %s — Damage boosted for %.0fs!" % [str(def["name"]), _fury_buff_timer])


func get_effective_melee_damage() -> int:
	var bonus: int = int(inventory.get_stat_bonuses()["melee_bonus"]) if inventory else 0
	var mult: float = _fury_damage_mult if _fury_buff_timer > 0.0 else 1.0
	return maxi(1, int(round((melee_damage + bonus) * mult)))


func get_effective_ranged_damage() -> int:
	var bonus: int = int(inventory.get_stat_bonuses()["spell_bonus"]) if inventory else 0
	var mult: float = _fury_damage_mult if _fury_buff_timer > 0.0 else 1.0
	return maxi(1, int(round((ranged_damage + bonus) * mult)))


func get_effective_move_speed() -> float:
	var bonus: float = float(inventory.get_stat_bonuses()["speed_bonus"]) if inventory else 0.0
	var status_mult: float = 1.0
	if _chill_timer > 0.0:
		status_mult = 0.68
	elif _shock_timer > 0.0:
		status_mult = 0.80
	return (move_speed + bonus) * status_mult


func get_effective_defense() -> int:
	var gear_def: int = int(inventory.get_stat_bonuses()["defense_bonus"]) if inventory else 0
	return gear_def + _bonus_defense


func get_effective_attack_speed_mult() -> float:
	var bonus: float = float(inventory.get_stat_bonuses().get("attack_speed_bonus", 0.0)) if inventory else 0.0
	return clampf(1.0 + bonus + _bonus_attack_speed, 0.75, 2.25)


func get_effective_crit_chance() -> float:
	return clampf(_bonus_crit_chance, 0.0, 0.75)


func _roll_crit(base_amount: int) -> Dictionary:
	var chance: float = get_effective_crit_chance()
	if chance > 0.0 and randf() < chance:
		return {
			"damage": maxi(1, int(round(float(base_amount) * 1.65))),
			"is_crit": true,
		}
	return {"damage": maxi(1, base_amount), "is_crit": false}


func get_aim_pitch_degrees() -> float:
	return rad_to_deg(_aim_pitch)


func get_combat_mode_summary() -> Dictionary:
	var w_class: String = inventory.get_equipped_weapon_class() if inventory else "sword"
	var has_ring: bool = inventory.has_spell_ring() if inventory else false
	var can_cast: bool = inventory.can_cast_spells() if inventory else false
	var lmb: String = "Slash"
	var rmb: String = "Spell" if has_ring else "Heavy Thrust"
	match w_class:
		"axe":
			lmb = "Heavy Cleave"
			rmb = "Spell" if has_ring else "Cleave Smash"
		"dagger":
			lmb = "Rapid Flurry"
			rmb = "Spell" if has_ring else "Dash-Slash"
		"bow":
			lmb = "Hold Draw Arrow"
			rmb = "Spell" if has_ring else "Hold Volley"
		"staff":
			lmb = "Heavy Spell"
			rmb = "Tri-Burst"
		"wand":
			lmb = "Rapid Spell"
			rmb = "Arcane Fan"
	return {
		"weapon_class": w_class,
		"lmb": lmb,
		"rmb": rmb,
		"can_cast": can_cast,
		"has_ring": has_ring,
		"pitch_deg": rad_to_deg(_aim_pitch),
	}


func get_fury_time_left() -> float:
	return _fury_buff_timer


func get_elemental_resistances() -> Dictionary:
	if inventory == null:
		return {"fire": _bonus_all_res, "frost": _bonus_all_res, "lightning": _bonus_all_res, "poison": _bonus_all_res}
	var b: Dictionary = inventory.get_stat_bonuses()
	return {
		"fire": int(b.get("fire_res", 0)) + _bonus_all_res,
		"frost": int(b.get("frost_res", 0)) + _bonus_all_res,
		"lightning": int(b.get("lightning_res", 0)) + _bonus_all_res,
		"poison": int(b.get("poison_res", 0)) + _bonus_all_res,
	}


func get_elemental_resistance(elem_type: String) -> float:
	var res_map: Dictionary = get_elemental_resistances()
	return clampf(float(int(res_map.get(elem_type, 0))) / 100.0, 0.0, 0.75)


func apply_elemental_effect(elem_type: String, duration: float, tick_damage: int = 0) -> void:
	if health == null or health.is_dead or health.external_invulnerable:
		return
	var res: float = get_elemental_resistance(elem_type)
	var dur_scale: float = clampf(1.0 - res * 0.65, 0.35, 1.0)
	var dps_scale: float = clampf(1.0 - res, 0.25, 1.0)

	match elem_type:
		"fire":
			var was_burning: bool = _burn_timer > 0.0
			_burn_timer = maxf(_burn_timer, maxf(1.2, duration * dur_scale))
			var base_dps: int = tick_damage if tick_damage > 0 else 4
			_burn_dps = maxi(1, int(round(float(base_dps) * dps_scale)))
			if not was_burning:
				_burn_tick_accum = 0.0
				GameState.log_event("You are BURNING! (Flame DoT)")
		"frost":
			var was_chilled: bool = _chill_timer > 0.0
			_chill_timer = maxf(_chill_timer, maxf(1.0, duration * dur_scale))
			if not was_chilled:
				GameState.log_event("You are CHILLED! (Movement slowed)")
		"lightning":
			var was_shocked: bool = _shock_timer > 0.0
			_shock_timer = maxf(_shock_timer, maxf(0.8, duration * dur_scale))
			if not was_shocked:
				GameState.log_event("You are SHOCKED by lightning!")
		"poison":
			var was_poisoned: bool = _poison_timer > 0.0
			_poison_timer = maxf(_poison_timer, maxf(1.5, duration * dur_scale))
			var base_p_dps: int = tick_damage if tick_damage > 0 else 4
			_poison_dps = maxi(1, int(round(float(base_p_dps) * dps_scale)))
			if not was_poisoned:
				_poison_tick_accum = 0.0
				GameState.log_event("You are POISONED! (Acid DoT)")
		_:
			return
	_sync_status_vfx()


func get_active_status_entries() -> Array:
	var out: Array = []
	if _burn_timer > 0.0:
		out.append({"text": "BURNING (%.1fs)" % _burn_timer, "color": Color(1.0, 0.48, 0.16, 1.0)})
	if _poison_timer > 0.0:
		out.append({"text": "POISONED (%.1fs)" % _poison_timer, "color": Color(0.42, 0.98, 0.28, 1.0)})
	if _chill_timer > 0.0:
		out.append({"text": "CHILLED (%.1fs)" % _chill_timer, "color": Color(0.56, 0.92, 1.0, 1.0)})
	if _shock_timer > 0.0:
		out.append({"text": "SHOCKED (%.1fs)" % _shock_timer, "color": Color(0.98, 0.94, 0.36, 1.0)})
	return out


func _get_dominant_status_element() -> String:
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
	_status_vfx_node = ElementalVFX.attach_element_vfx(visual, active_elem, 0.30, false, "PlayerStatusVFX")
	if _status_vfx_node:
		_status_vfx_node.position = Vector3(0.0, 0.92, 0.0)
		_status_vfx_node.visible = not GameState.first_person_camera


func apply_upgrade(choice: Dictionary) -> void:
	var upgrade_id: String = str(choice.get("id", ""))
	match upgrade_id:
		"damage":
			melee_damage += 8
			ranged_damage += 4
			GameState.log_event("Level Up: Sharpened Blade (+8 Weapon DMG, +4 Spell Power)!")
		"health":
			_base_max_health += 30
			_sync_equipment_stats()
			health.heal(45)
			GameState.report_player_health(peer_id, health.current_health, health.max_health)
			GameState.log_event("Level Up: Titan Vitality (+30 Max HP & healed 45 HP)!")
		"haste":
			_bonus_attack_speed = minf(0.80, _bonus_attack_speed + 0.12)
			GameState.log_event("Level Up: Bladedancer's Haste (+12%% Attack Speed)!")
		"crit":
			_bonus_crit_chance = minf(0.75, _bonus_crit_chance + 0.10)
			GameState.log_event("Level Up: Executioner's Focus (%d%% Crit Chance)!" % int(round(get_effective_crit_chance() * 100.0)))
		"vampiric":
			_bonus_lifesteal_on_kill += 6
			_base_max_health += 10
			_sync_equipment_stats()
			health.heal(10)
			GameState.report_player_health(peer_id, health.current_health, health.max_health)
			GameState.log_event("Level Up: Sanguine Reaver (+%d HP on kill, +10 Max HP)!" % _bonus_lifesteal_on_kill)
		"fortress":
			_bonus_defense += 4
			_bonus_all_res = mini(60, _bonus_all_res + 10)
			_sync_equipment_stats()
			GameState.log_event("Level Up: Ironclad Bulwark (+4 DEF, +10%% All Resist)!")
		"swiftness":
			move_speed += 0.8
			max_stamina += 20.0
			stamina_regen_rate += 6.0
			_stamina = minf(max_stamina, _stamina + 20.0)
			GameState.log_event("Level Up: Windstrider Boots (+0.8 Speed, +20 Max Stamina)!")
		"arcane_surge":
			ranged_damage += 10
			_bonus_spell_cdr = minf(0.50, _bonus_spell_cdr + 0.12)
			GameState.log_event("Level Up: Arcane Overcharge (+10 Spell Power, -12%% Spell CD)!")
		"cleave":
			_bonus_melee_reach = minf(0.72, _bonus_melee_reach + 0.16)
			_bonus_knockback_mult = minf(1.80, _bonus_knockback_mult + 0.15)
			melee_damage += 5
			GameState.log_event("Level Up: Titan's Reach (+16%% Melee Reach, +5 Weapon DMG)!")
		"element":
			var elem_id: String = str(choice.get("element_id", "fire"))
			var info: Dictionary = progression.unlock_or_upgrade_element(elem_id)
			GameState.log_event("Level Up: %s is now Lv %d! (Press Q to swap spells)" % [info["label"], int(info["spell_level"])])
	if progression:
		progression.record_upgrade_taken(choice)
		progression.consume_level_up()


func _on_enemy_killed_for_sustain(_category_id: String, _new_count: int) -> void:
	if _bonus_lifesteal_on_kill <= 0 or health == null or health.is_dead:
		return
	if health.current_health < health.max_health:
		var before: int = health.current_health
		health.heal(_bonus_lifesteal_on_kill)
		var gained: int = health.current_health - before
		if gained > 0:
			GameState.report_player_health(peer_id, health.current_health, health.max_health)
			DamageNumber.spawn_text(self, "+%d HP" % gained, 2.2, Color(0.32, 1.0, 0.56), 0.90)


func get_stamina() -> float:
	return _stamina


func get_max_stamina() -> float:
	return max_stamina


func get_stamina_ratio() -> float:
	if max_stamina <= 0.0:
		return 1.0
	return clampf(_stamina / max_stamina, 0.0, 1.0)


func is_stamina_flashing() -> bool:
	return _low_stamina_flash > 0.0


func get_dash_ready_ratio() -> float:
	return get_stamina_ratio()


func get_ranged_ready_ratio() -> float:
	if _ranged_cooldown_max <= 0.0:
		return 1.0
	return clampf(1.0 - (_ranged_cooldown_timer / _ranged_cooldown_max), 0.0, 1.0)


func is_bow_drawing() -> bool:
	return _bow_drawing


func get_bow_draw_ratio() -> float:
	return _bow_draw_ratio if _bow_drawing else 0.0


func is_bow_draw_volley() -> bool:
	return _bow_drawing and _bow_draw_is_volley


func _tick_timers(delta: float) -> void:
	if _dash_timer > 0.0:
		_dash_timer = maxf(0.0, _dash_timer - delta)
		if _dash_timer <= 0.0:
			health.external_invulnerable = false
	if _dash_cooldown_timer > 0.0:
		_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
	if _stamina_regen_timer > 0.0:
		_stamina_regen_timer = maxf(0.0, _stamina_regen_timer - delta)
	elif _dash_timer <= 0.0 and not _bow_drawing and not health.is_dead and _stamina < max_stamina:
		_stamina = minf(max_stamina, _stamina + stamina_regen_rate * delta)
	if _low_stamina_flash > 0.0:
		_low_stamina_flash = maxf(0.0, _low_stamina_flash - delta)
	if _melee_cooldown_timer > 0.0:
		_melee_cooldown_timer = maxf(0.0, _melee_cooldown_timer - delta)
	if _ranged_cooldown_timer > 0.0:
		_ranged_cooldown_timer = maxf(0.0, _ranged_cooldown_timer - delta)
	if _fury_buff_timer > 0.0:
		_fury_buff_timer = maxf(0.0, _fury_buff_timer - delta)

	# Tick elemental debuffs
	var status_expired: bool = false
	if _chill_timer > 0.0:
		_chill_timer = maxf(0.0, _chill_timer - delta)
		if _chill_timer <= 0.0:
			status_expired = true
	if _shock_timer > 0.0:
		_shock_timer = maxf(0.0, _shock_timer - delta)
		if _shock_timer <= 0.0:
			status_expired = true
	if _burn_timer > 0.0 and not health.is_dead:
		_burn_timer = maxf(0.0, _burn_timer - delta)
		_burn_tick_accum += delta
		if _burn_tick_accum >= 0.75:
			_burn_tick_accum -= 0.75
			health.take_dot_damage(maxi(1, int(round(_burn_dps * 0.75))), 0)
		if _burn_timer <= 0.0:
			status_expired = true
	if _poison_timer > 0.0 and not health.is_dead:
		_poison_timer = maxf(0.0, _poison_timer - delta)
		_poison_tick_accum += delta
		if _poison_tick_accum >= 0.75:
			_poison_tick_accum -= 0.75
			health.take_dot_damage(maxi(1, int(round(_poison_dps * 0.75))), 0)
		if _poison_timer <= 0.0:
			status_expired = true
	if status_expired:
		_sync_status_vfx()

	_idle_phase += delta * 2.3

	var rest_pitch_rot: Vector3 = Vector3(clampf(_aim_pitch * 0.70, -0.68, 0.78), 0.0, 0.0)
	if _melee_timer > 0.0:
		_update_melee_animation(delta)
	elif _bow_drawing:
		_update_bow_draw_animation(delta)
	elif _weapon_action_timer > 0.0:
		_update_ranged_weapon_animation(delta)
		if _combo_window_timer > 0.0:
			_combo_window_timer = maxf(0.0, _combo_window_timer - delta)
			if _combo_window_timer <= 0.0:
				_combo_step = 0
	else:
		if _combo_window_timer > 0.0:
			_combo_window_timer = maxf(0.0, _combo_window_timer - delta)
			if _combo_window_timer <= 0.0:
				_combo_step = 0
		weapon_pivot.rotation = _lerp_euler_angles(weapon_pivot.rotation, rest_pitch_rot, clampf(11.0 * delta, 0.0, 1.0))
		if _weapon_hand_pivot:
			var ready_hand_rot: Vector3 = _get_weapon_ready_hand_rotation()
			_weapon_hand_pivot.rotation = _lerp_euler_angles(_weapon_hand_pivot.rotation, ready_hand_rot, clampf(11.0 * delta, 0.0, 1.0))
			_weapon_hand_pivot.position = _weapon_hand_pivot.position.lerp(_weapon_hand_rest_pos, clampf(12.0 * delta, 0.0, 1.0))
		_update_bow_geometry(0.0, 0.0, true)

	if _bow_drawing:
		# Off-hand arm is driven by _update_bow_draw_animation while pulling the bowstring
		cast_orb_mesh.scale = cast_orb_mesh.scale.lerp(Vector3.ONE, 10.0 * delta)
	elif _cast_anim_timer > 0.0:
		_update_cast_arm_animation(delta)
	else:
		cast_arm_pivot.position = cast_arm_pivot.position.lerp(_cast_arm_rest_pos, 10.0 * delta)
		cast_orb_mesh.scale = cast_orb_mesh.scale.lerp(Vector3.ONE, 10.0 * delta)
	if cast_orb_mesh:
		cast_orb_mesh.rotation.y += delta * (5.2 if _cast_anim_timer > 0.0 else 1.8)

	if _sword_glow_timer > 0.0:
		_sword_glow_timer = maxf(0.0, _sword_glow_timer - delta)
		if _sword_glow_timer <= 0.0 and _sword_material:
			_restore_sword_base_material()

	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if _hit_flash_timer <= 0.0 and _base_body_material:
			_base_body_material.emission_enabled = false


func _handle_movement(delta: float) -> void:
	var input_vec: Vector2 = player_input.move_vector
	var move_dir: Vector3 = Vector3(input_vec.x, 0.0, input_vec.y)
	var speed_mult: float = 0.72 if _bow_drawing else (0.65 if _melee_timer > 0.0 else 1.0)
	var active_speed: float = get_effective_move_speed()
	if move_dir.length_squared() > 0.001:
		move_dir = move_dir.normalized()
		velocity.x = move_toward(velocity.x, move_dir.x * active_speed * speed_mult, acceleration * delta)
		velocity.z = move_toward(velocity.z, move_dir.z * active_speed * speed_mult, acceleration * delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		velocity.z = move_toward(velocity.z, 0.0, friction * delta)


func _handle_combat(delta: float) -> void:
	var w_class: String = inventory.get_equipped_weapon_class() if inventory else "sword"
	var has_ring: bool = inventory.has_spell_ring() if inventory else false

	# Active Bow Hold-to-Draw loop: charges arrow power & drains stamina while held, fires on release or exhaustion
	if _bow_drawing:
		if w_class != "bow":
			_cancel_bow_draw()
		else:
			var still_holding: bool = player_input.ranged_pressed if _bow_draw_is_volley else player_input.melee_pressed
			if still_holding:
				var spd_mult: float = get_effective_attack_speed_mult()
				var draw_dur: float = maxf(0.22, bow_draw_time / spd_mult)
				_bow_draw_ratio = minf(1.0, _bow_draw_ratio + delta / draw_dur)
				_bow_draw_hold_time += delta
				var drain_rate: float = bow_hold_stamina_rate if _bow_draw_ratio >= 0.99 else bow_draw_stamina_rate
				if _bow_draw_is_volley:
					drain_rate *= 1.22
				_stamina = maxf(0.0, _stamina - drain_rate * delta)
				_stamina_regen_timer = stamina_regen_delay
				if _stamina <= 0.01:
					_low_stamina_flash = 0.45
					_release_bow_draw()
			else:
				_release_bow_draw()
			return

	if player_input.melee_pressed:
		match w_class:
			"staff":
				if _ranged_cooldown_timer <= 0.0:
					_perform_spell_cast("staff", false)
			"wand":
				if _ranged_cooldown_timer <= 0.0:
					_perform_spell_cast("wand", false)
			"bow":
				if _melee_cooldown_timer <= 0.0:
					if _stamina >= 2.0:
						_start_bow_draw(false)
					else:
						_low_stamina_flash = 0.34
						_perform_bow_shot(false, 0.0)
			_:
				if _melee_cooldown_timer <= 0.0:
					_perform_melee(w_class, false)
	elif player_input.ranged_pressed:
		match w_class:
			"staff":
				if _ranged_cooldown_timer <= 0.0:
					_perform_spell_cast("staff", true)
			"wand":
				if _ranged_cooldown_timer <= 0.0:
					_perform_spell_cast("wand", true)
			"bow":
				if has_ring:
					if _ranged_cooldown_timer <= 0.0:
						_perform_spell_cast("ring", false)
				elif _ranged_cooldown_timer <= 0.0:
					if _stamina >= 4.0:
						_start_bow_draw(true)
					else:
						_low_stamina_flash = 0.34
						_perform_bow_shot(true, 0.0)
			_:
				if has_ring:
					if _ranged_cooldown_timer <= 0.0:
						_perform_spell_cast("ring", false)
				elif _melee_cooldown_timer <= 0.0 and _ranged_cooldown_timer <= 0.0:
					_perform_melee(w_class, true)


func _consume_stamina(cost: float) -> bool:
	if _stamina < cost - 0.01:
		_low_stamina_flash = 0.34
		return false
	_stamina = maxf(0.0, _stamina - cost)
	_stamina_regen_timer = stamina_regen_delay
	return true


func _try_jump() -> void:
	_jump_buffer_timer = 0.0
	if not _consume_stamina(jump_stamina_cost):
		return
	_coyote_timer = 0.0
	velocity.y = jump_velocity
	SoundManager.play_sfx("jump_whoosh", 0.65, 1.0, 0.07)


func _try_start_dash() -> void:
	if not _consume_stamina(dash_stamina_cost):
		return
	_cancel_bow_draw()
	_start_dash()


func _start_dash() -> void:
	var input_vec: Vector2 = player_input.move_vector
	if input_vec.length_squared() > 0.01:
		_dash_dir = Vector3(input_vec.x, 0.0, input_vec.y).normalized()
	else:
		_dash_dir = _facing_dir

	_dash_timer = dash_duration
	_dash_cooldown_timer = dash_lockout
	health.external_invulnerable = true
	_facing_dir = _dash_dir
	SoundManager.play_sfx("dash_whoosh", 0.78, 1.05, 0.07)


func _apply_vertical_melee_hitbox(w_class: String, is_special: bool) -> void:
	var pitch_clamped: float = clampf(_aim_pitch, deg_to_rad(-44.0), deg_to_rad(52.0))
	var reach: float = 1.24
	var box_scale: Vector3 = Vector3(1.05, 1.18, 1.05)
	match w_class:
		"axe":
			reach = 1.40
			box_scale = Vector3(1.75, 1.48, 1.45) if is_special else Vector3(1.48, 1.32, 1.28)
		"dagger":
			reach = 1.08
			box_scale = Vector3(1.08, 1.18, 1.18) if is_special else Vector3(0.86, 1.08, 0.94)
		_:
			reach = 1.36 if is_special else 1.22
			box_scale = Vector3(1.22, 1.28, 1.38) if is_special else Vector3(1.06, 1.18, 1.06)

	var reach_mult: float = 1.0 + _bonus_melee_reach
	reach *= reach_mult
	box_scale = Vector3(box_scale.x * (1.0 + _bonus_melee_reach * 0.85), box_scale.y * (1.0 + _bonus_melee_reach * 0.35), box_scale.z * reach_mult)

	var y_center: float = clampf(_melee_hitbox_base_pos.y + sin(pitch_clamped) * reach * 1.22, 0.28, 2.55)
	var z_center: float = -cos(pitch_clamped) * reach
	melee_hitbox.position = Vector3(0.0, y_center, z_center)
	melee_hitbox.rotation = Vector3(pitch_clamped, 0.0, 0.0)
	melee_hitbox.scale = box_scale


func _configure_melee_element_status() -> void:
	var w_elem: String = inventory.get_equipped_weapon_element() if inventory else ""
	if w_elem in ["fire", "frost", "lightning", "poison"]:
		melee_hitbox.damage_type = w_elem
		match w_elem:
			"fire":
				melee_hitbox.status_duration = 3.2
				melee_hitbox.status_tick_damage = 6
			"poison":
				melee_hitbox.status_duration = 3.6
				melee_hitbox.status_tick_damage = 6
			"frost":
				melee_hitbox.status_duration = 2.6
				melee_hitbox.status_tick_damage = 0
			"lightning":
				melee_hitbox.status_duration = 1.6
				melee_hitbox.status_tick_damage = 0
	else:
		melee_hitbox.damage_type = "physical"
		melee_hitbox.status_duration = 0.0
		melee_hitbox.status_tick_damage = 0


func _perform_melee(w_class: String = "sword", is_special: bool = false) -> void:
	_snap_facing_to_aim()
	_active_melee_style = w_class
	_is_heavy_special = is_special
	var spd_scale: float = 1.0 / get_effective_attack_speed_mult()
	if is_special:
		_combo_step = 3
	else:
		_combo_step = (_combo_step % 3) + 1
	_combo_window_timer = combo_reset_window
	_melee_hitbox_active = false

	var base_dmg: int = get_effective_melee_damage()
	var step_damage: int = base_dmg
	var step_knockback: float = 5.5
	var wind_color: Color = Color(0.88, 0.96, 1.0, 1.0)
	var lunge_impulse: float = 1.6

	if is_special:
		match w_class:
			"axe":
				_melee_duration = 0.50 * spd_scale
				_melee_hitbox_start = 0.16 * spd_scale
				_melee_hitbox_end = 0.44 * spd_scale
				_melee_cooldown_timer = 0.72 * spd_scale
				_ranged_cooldown_max = 1.05 * spd_scale
				_ranged_cooldown_timer = _ranged_cooldown_max
				step_damage = int(round(base_dmg * 1.95))
				step_knockback = 13.5
				wind_color = Color(1.0, 0.52, 0.24, 1.0)
				lunge_impulse = 3.8
				GameState.request_camera_shake(0.24, 0.22)
			"dagger":
				_melee_duration = 0.24 * spd_scale
				_melee_hitbox_start = 0.03 * spd_scale
				_melee_hitbox_end = 0.21 * spd_scale
				_melee_cooldown_timer = 0.30 * spd_scale
				_ranged_cooldown_max = 0.72 * spd_scale
				_ranged_cooldown_timer = _ranged_cooldown_max
				step_damage = int(round(base_dmg * 1.42))
				step_knockback = 5.8
				wind_color = Color(0.62, 0.96, 0.78, 1.0)
				lunge_impulse = 6.6
			_:
				# Sword Lunging Thrust
				_melee_duration = 0.34 * spd_scale
				_melee_hitbox_start = 0.07 * spd_scale
				_melee_hitbox_end = 0.29 * spd_scale
				_melee_cooldown_timer = 0.48 * spd_scale
				_ranged_cooldown_max = 0.88 * spd_scale
				_ranged_cooldown_timer = _ranged_cooldown_max
				step_damage = int(round(base_dmg * 1.62))
				step_knockback = 9.8
				wind_color = Color(1.0, 0.90, 0.52, 1.0)
				lunge_impulse = 5.2
	elif w_class == "axe":
		if _combo_step == 1:
			_melee_duration = 0.38 * spd_scale
			_melee_hitbox_start = 0.09 * spd_scale
			_melee_hitbox_end = 0.32 * spd_scale
			_melee_cooldown_timer = 0.54 * spd_scale
			step_damage = int(round(base_dmg * 1.32))
			step_knockback = 9.0
			wind_color = Color(1.0, 0.74, 0.44, 1.0)
			lunge_impulse = 2.0
		elif _combo_step == 2:
			_melee_duration = 0.40 * spd_scale
			_melee_hitbox_start = 0.10 * spd_scale
			_melee_hitbox_end = 0.34 * spd_scale
			_melee_cooldown_timer = 0.56 * spd_scale
			step_damage = int(round(base_dmg * 1.48))
			step_knockback = 10.2
			wind_color = Color(1.0, 0.66, 0.36, 1.0)
			lunge_impulse = 2.2
		else:
			_melee_duration = 0.54 * spd_scale
			_melee_hitbox_start = 0.18 * spd_scale
			_melee_hitbox_end = 0.47 * spd_scale
			_melee_cooldown_timer = 0.76 * spd_scale
			step_damage = int(round(base_dmg * 2.05))
			step_knockback = 13.0
			wind_color = Color(1.0, 0.48, 0.22, 1.0)
			lunge_impulse = 3.6
	elif w_class == "dagger":
		if _combo_step == 1:
			_melee_duration = 0.17 * spd_scale
			_melee_hitbox_start = 0.02 * spd_scale
			_melee_hitbox_end = 0.14 * spd_scale
			_melee_cooldown_timer = 0.22 * spd_scale
			step_damage = int(round(base_dmg * 0.72))
			step_knockback = 3.2
			wind_color = Color(0.76, 1.0, 0.88, 1.0)
			lunge_impulse = 1.9
		elif _combo_step == 2:
			_melee_duration = 0.17 * spd_scale
			_melee_hitbox_start = 0.02 * spd_scale
			_melee_hitbox_end = 0.14 * spd_scale
			_melee_cooldown_timer = 0.22 * spd_scale
			step_damage = int(round(base_dmg * 0.82))
			step_knockback = 3.6
			wind_color = Color(0.68, 0.98, 0.92, 1.0)
			lunge_impulse = 2.1
		else:
			_melee_duration = 0.25 * spd_scale
			_melee_hitbox_start = 0.04 * spd_scale
			_melee_hitbox_end = 0.21 * spd_scale
			_melee_cooldown_timer = 0.34 * spd_scale
			step_damage = int(round(base_dmg * 1.24))
			step_knockback = 5.4
			wind_color = Color(0.55, 0.96, 1.0, 1.0)
			lunge_impulse = 3.4
	else:
		# Classic Sword balanced 3-hit combo
		if _combo_step == 1:
			_melee_duration = 0.28 * spd_scale
			_melee_hitbox_start = 0.05 * spd_scale
			_melee_hitbox_end = 0.23 * spd_scale
			_melee_cooldown_timer = 0.38 * spd_scale
			step_damage = base_dmg
			step_knockback = 5.5
			wind_color = Color(0.88, 0.96, 1.0, 1.0)
			lunge_impulse = 1.6
		elif _combo_step == 2:
			_melee_duration = 0.30 * spd_scale
			_melee_hitbox_start = 0.05 * spd_scale
			_melee_hitbox_end = 0.25 * spd_scale
			_melee_cooldown_timer = 0.40 * spd_scale
			step_damage = int(round(base_dmg * 1.2))
			step_knockback = 6.5
			wind_color = Color(0.92, 0.97, 1.0, 1.0)
			lunge_impulse = 1.8
		else:
			_melee_duration = 0.44 * spd_scale
			_melee_hitbox_start = 0.13 * spd_scale
			_melee_hitbox_end = 0.38 * spd_scale
			_melee_cooldown_timer = 0.60 * spd_scale
			step_damage = int(round(base_dmg * 1.75))
			step_knockback = 9.5
			wind_color = Color(1.0, 0.88, 0.56, 1.0)
			lunge_impulse = 3.2

	var w_elem: String = inventory.get_equipped_weapon_element() if inventory else ""
	if w_elem in ["fire", "frost", "lightning", "poison"]:
		wind_color = wind_color.lerp(ElementalVFX.get_element_color(w_elem), 0.55)
	elif _sword_glow_timer > 0.0 and progression:
		var sp_col: Color = progression.get_active_spell_info()["color"]
		wind_color = wind_color.lerp(sp_col, 0.45)

	_wind_trail_tint = wind_color
	_melee_timer = _melee_duration
	_weapon_action_timer = 0.0
	_weapon_action_kind = ""
	_has_prev_swing_angles = false
	var crit_roll: Dictionary = _roll_crit(maxi(1, step_damage))
	melee_hitbox.damage = int(crit_roll["damage"])
	melee_hitbox.is_crit = bool(crit_roll["is_crit"])
	melee_hitbox.knockback_force = step_knockback * _bonus_knockback_mult
	if melee_hitbox.is_crit:
		_wind_trail_tint = Color(1.0, 0.72, 0.22, 1.0)
	_configure_melee_element_status()
	_apply_vertical_melee_hitbox(w_class, is_special)
	slash_arc.visible = false

	# Forward step into the swing
	_knockback_velocity += _facing_dir * lunge_impulse


func _lerp_euler_angles(cur: Vector3, target: Vector3, weight: float) -> Vector3:
	return Vector3(
		lerp_angle(cur.x, target.x, weight),
		lerp_angle(cur.y, target.y, weight),
		lerp_angle(cur.z, target.z, weight)
	)


func _smooth01(x: float) -> float:
	var c: float = clampf(x, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


## Computes the wrist roll around the weapon shaft (-Z) that aligns the standard
## primary cutting edge (-Y) directly with the swing's instantaneous motion direction.
func _compute_edge_roll_from_motion(d_pitch: float, d_yaw: float, fallback_roll: float) -> float:
	if d_pitch * d_pitch + d_yaw * d_yaw < 0.000001:
		return fallback_roll
	# Increasing yaw swings -Z toward -X (vx = -d_yaw); increasing pitch swings -Z toward +Y (vy = +d_pitch).
	# Rotating primary edge (0, -1, 0) around +Z by phi yields (sin(phi), -cos(phi), 0) || (vx, vy).
	return atan2(-d_yaw, -d_pitch)


func _get_weapon_ready_hand_rotation() -> Vector3:
	var w_class: String = inventory.get_equipped_weapon_class() if inventory else "sword"
	var breath: float = sin(_idle_phase)
	match w_class:
		"axe":
			return Vector3(deg_to_rad(54.0) + breath * 0.03, deg_to_rad(14.0), deg_to_rad(-22.0))
		"dagger":
			return Vector3(deg_to_rad(28.0) + breath * 0.04, deg_to_rad(18.0), deg_to_rad(-28.0))
		"bow":
			return Vector3(deg_to_rad(4.0), deg_to_rad(6.0), deg_to_rad(-16.0))
		"staff":
			return Vector3(deg_to_rad(78.0) + breath * 0.02, deg_to_rad(4.0), deg_to_rad(-8.0))
		"wand":
			return Vector3(deg_to_rad(38.0) + breath * 0.04, deg_to_rad(12.0), deg_to_rad(-12.0))
		_:
			return Vector3(deg_to_rad(46.0) + breath * 0.03, deg_to_rad(10.0), deg_to_rad(-16.0))


func _update_melee_animation(delta: float) -> void:
	_melee_timer = maxf(0.0, _melee_timer - delta)
	var elapsed: float = _melee_duration - _melee_timer
	var t: float = clampf(elapsed / maxf(0.001, _melee_duration), 0.0, 1.0)
	var pitch_offset: float = clampf(_aim_pitch * 0.85, -0.78, 0.88)

	var pivot_pitch: float = pitch_offset
	var pivot_yaw: float = 0.0
	var pivot_roll: float = 0.0

	var target_sh: Vector3 = Vector3(0.32 + pitch_offset * 0.35, 0.0, -0.16)
	var target_el: Vector3 = Vector3(0.18, 0.0, 0.0)
	var hand_pitch: float = 0.0
	var hand_yaw: float = 0.0
	var hand_pos_off: Vector3 = Vector3.ZERO
	var planned_dpitch: float = 0.0
	var planned_dyaw: float = 1.0
	var is_thrust_move: bool = false
	var manual_roll: float = 0.0
	var in_active_strike: bool = false

	if _active_melee_style == "axe":
		if _is_heavy_special or _combo_step == 3:
			# Crushing vertical overhead smash: axe blade rolls vertical (edge down) and whips through the slam
			planned_dpitch = -1.95
			planned_dyaw = 0.28
			if t < 0.36:
				var w: float = _smooth01(t / 0.36)
				pivot_pitch = pitch_offset + lerpf(0.22, 1.32, w)
				pivot_yaw = lerpf(-0.28, -0.14, w)
				pivot_roll = lerpf(0.05, 0.14, w)
				target_sh = Vector3(lerpf(0.36, 0.74, w) + pitch_offset * 0.32, -0.12, -0.24)
				target_el = Vector3(lerpf(0.22, 0.52, w), 0.14, 0.0)
				hand_pitch = lerpf(0.45, 0.88, w)
				hand_yaw = lerpf(0.06, -0.06, w)
			elif t < 0.76:
				in_active_strike = true
				var s: float = _smooth01((t - 0.36) / 0.40)
				pivot_pitch = pitch_offset + lerpf(1.32, -0.66, s)
				pivot_yaw = lerpf(-0.14, 0.20, s)
				pivot_roll = lerpf(0.14, -0.10, s)
				target_sh = Vector3(lerpf(0.74, 0.22, s) + pitch_offset * 0.35, 0.06, -0.14)
				target_el = Vector3(lerpf(0.52, 0.04, s), 0.0, 0.0)
				hand_pitch = lerpf(0.88, -0.46, s)
				hand_yaw = lerpf(-0.06, 0.08, s)
				hand_pos_off = Vector3(0.0, 0.0, -0.12 * sin(s * PI))
			else:
				var r: float = _smooth01((t - 0.76) / 0.24)
				pivot_pitch = pitch_offset + lerpf(-0.66, -0.44, r)
				pivot_yaw = lerpf(0.20, 0.12, r)
				pivot_roll = lerpf(-0.10, -0.04, r)
				target_sh = Vector3(0.24 + pitch_offset * 0.32, 0.04, -0.12)
				target_el = Vector3(lerpf(0.04, 0.14, r), 0.0, 0.0)
				hand_pitch = lerpf(-0.46, -0.22, r)
		elif _combo_step == 1:
			# Heavy right-to-left wide cleave with strong axe-head lag & crescent blade leading left (-X)
			planned_dpitch = -0.26
			planned_dyaw = 3.00
			if t < 0.24:
				var w: float = _smooth01(t / 0.24)
				pivot_pitch = pitch_offset + lerpf(0.06, 0.16, w)
				pivot_yaw = lerpf(-0.48, -1.58, w)
				pivot_roll = lerpf(0.04, 0.16, w)
				target_sh = Vector3(0.30 + pitch_offset * 0.32, -0.20, -0.24)
				target_el = Vector3(0.36, 0.18, 0.0)
				hand_pitch = lerpf(0.34, 0.22, w)
				hand_yaw = lerpf(-0.10, -0.48, w)
			else:
				in_active_strike = t < 0.86
				var s: float = _smooth01((t - 0.24) / 0.76)
				pivot_pitch = pitch_offset + lerpf(0.16, -0.12, s)
				pivot_yaw = lerpf(-1.58, 1.44, s)
				pivot_roll = lerpf(0.16, -0.14, s)
				target_sh = Vector3(0.36 + pitch_offset * 0.35, lerpf(-0.20, 0.22, s), -0.18)
				target_el = Vector3(lerpf(0.36, 0.06, s), 0.0, 0.0)
				hand_pitch = lerpf(0.22, -0.08, s)
				hand_yaw = lerpf(-0.48, 0.40, s)
				hand_pos_off = Vector3(0.0, 0.0, -0.10 * sin(s * PI))
		else:
			# Heavy left-to-right return cleave: wrist flips so the primary crescent edge leads right-up (+X)
			planned_dpitch = 0.48
			planned_dyaw = -2.94
			if t < 0.24:
				var w: float = _smooth01(t / 0.24)
				pivot_pitch = pitch_offset + lerpf(-0.10, -0.22, w)
				pivot_yaw = lerpf(0.75, 1.52, w)
				pivot_roll = lerpf(-0.10, -0.20, w)
				target_sh = Vector3(0.26 + pitch_offset * 0.32, 0.22, -0.14)
				target_el = Vector3(0.34, -0.14, 0.0)
				hand_pitch = lerpf(0.10, -0.18, w)
				hand_yaw = lerpf(0.16, 0.48, w)
			else:
				in_active_strike = t < 0.86
				var s: float = _smooth01((t - 0.24) / 0.76)
				pivot_pitch = pitch_offset + lerpf(-0.22, 0.26, s)
				pivot_yaw = lerpf(1.52, -1.42, s)
				pivot_roll = lerpf(-0.20, 0.16, s)
				target_sh = Vector3(0.38 + pitch_offset * 0.35, lerpf(0.22, -0.22, s), -0.20)
				target_el = Vector3(lerpf(0.34, 0.06, s), 0.0, 0.0)
				hand_pitch = lerpf(-0.18, 0.22, s)
				hand_yaw = lerpf(0.48, -0.40, s)
				hand_pos_off = Vector3(0.0, 0.0, -0.10 * sin(s * PI))
	elif _active_melee_style == "dagger":
		if _is_heavy_special:
			# Dash-Slash: coiled pullback into a razor-flat lunging horizontal cross-slash
			planned_dpitch = -0.10
			planned_dyaw = 2.70
			if t < 0.18:
				var w: float = _smooth01(t / 0.18)
				pivot_pitch = pitch_offset + lerpf(0.0, 0.08, w)
				pivot_yaw = lerpf(-0.35, -1.36, w)
				pivot_roll = 0.08
				target_sh = Vector3(0.24 + pitch_offset * 0.32, -0.18, -0.16)
				target_el = Vector3(0.42, 0.22, 0.0)
				hand_pitch = lerpf(0.22, 0.06, w)
				hand_yaw = lerpf(-0.08, -0.32, w)
				hand_pos_off = Vector3(0.0, 0.0, 0.10 * w)
			else:
				in_active_strike = t < 0.86
				var s: float = _smooth01((t - 0.18) / 0.82)
				pivot_pitch = pitch_offset + lerpf(0.08, -0.04, s)
				pivot_yaw = lerpf(-1.36, 1.36, s)
				pivot_roll = lerpf(0.08, -0.10, s)
				target_sh = Vector3(0.38 + pitch_offset * 0.35, lerpf(-0.18, 0.20, s), -0.14)
				target_el = Vector3(lerpf(0.42, 0.0, s), 0.0, 0.0)
				hand_pitch = lerpf(0.06, -0.04, s)
				hand_yaw = lerpf(-0.32, 0.42, s)
				hand_pos_off = Vector3(0.0, 0.0, lerpf(0.10, -0.36, sin(s * PI * 0.85)))
		elif _combo_step == 1:
			# Blistering diagonal inward cross-cut (high-right -> low-left)
			planned_dpitch = -0.54
			planned_dyaw = 2.30
			var s: float = _smooth01(t)
			in_active_strike = t >= 0.10 and t <= 0.86
			pivot_pitch = pitch_offset + lerpf(0.28, -0.26, s)
			pivot_yaw = lerpf(-1.12, 1.18, s)
			pivot_roll = lerpf(0.14, -0.10, s)
			target_sh = Vector3(0.30 + pitch_offset * 0.34, lerpf(-0.12, 0.14, s), -0.14)
			target_el = Vector3(0.22, 0.06, 0.0)
			hand_pitch = lerpf(0.20, -0.14, s)
			hand_yaw = lerpf(-0.28, 0.42, s)
		elif _combo_step == 2:
			# Snappy rising reverse backhand flick (low-left -> high-right)
			planned_dpitch = 0.56
			planned_dyaw = -2.30
			var s: float = _smooth01(t)
			in_active_strike = t >= 0.10 and t <= 0.86
			pivot_pitch = pitch_offset + lerpf(-0.24, 0.32, s)
			pivot_yaw = lerpf(1.18, -1.12, s)
			pivot_roll = lerpf(-0.16, 0.14, s)
			target_sh = Vector3(0.32 + pitch_offset * 0.34, lerpf(0.14, -0.14, s), -0.16)
			target_el = Vector3(0.20, -0.04, 0.0)
			hand_pitch = lerpf(-0.14, 0.24, s)
			hand_yaw = lerpf(0.30, -0.44, s)
		else:
			# Combo 3: Lightning piercing lunge stab straight along the 3D aim line
			is_thrust_move = true
			if t < 0.22:
				var w: float = _smooth01(t / 0.22)
				pivot_pitch = pitch_offset + lerpf(0.0, -0.10, w)
				pivot_yaw = lerpf(0.0, -0.26, w)
				target_sh = Vector3(0.10 + pitch_offset * 0.28, -0.18, -0.12)
				target_el = Vector3(0.56 * w, 0.26 * w, 0.0)
				hand_pitch = lerpf(0.34, 0.0, w)
				hand_yaw = lerpf(0.18, 0.22, w)
				hand_pos_off = Vector3(0.0, 0.0, 0.12 * w)
				manual_roll = deg_to_rad(-78.0)
			elif t < 0.76:
				var s: float = _smooth01((t - 0.22) / 0.54)
				pivot_pitch = pitch_offset + lerpf(-0.10, 0.14, s)
				pivot_yaw = lerpf(-0.26, 0.08, s)
				target_sh = Vector3(lerpf(0.10, 0.44, s) + pitch_offset * 0.35, lerpf(-0.18, 0.14, s), -0.10)
				target_el = Vector3(lerpf(0.56, -0.04, s), lerpf(0.26, -0.06, s), 0.0)
				hand_pitch = lerpf(0.0, 0.06, s)
				hand_yaw = lerpf(0.22, -0.06, s)
				hand_pos_off = Vector3(0.0, 0.0, lerpf(0.12, -0.38, s))
				manual_roll = lerpf(deg_to_rad(-78.0), deg_to_rad(18.0), s)
			else:
				var r: float = _smooth01((t - 0.76) / 0.24)
				pivot_pitch = pitch_offset + lerpf(0.14, 0.04, r)
				pivot_yaw = lerpf(0.08, 0.0, r)
				target_sh = Vector3(0.32 + pitch_offset * 0.30, 0.04, -0.12)
				target_el = Vector3(lerpf(-0.04, 0.16, r), 0.0, 0.0)
				hand_pitch = lerpf(0.06, 0.24, r)
				hand_yaw = lerpf(-0.06, 0.10, r)
				hand_pos_off = Vector3(0.0, 0.0, lerpf(-0.38, 0.0, r))
				manual_roll = lerpf(deg_to_rad(18.0), deg_to_rad(-24.0), r)
	else:
		# Classic Sword: balanced 3-hit combo + true RMB Lunging Thrust!
		if _is_heavy_special:
			# RMB Lunging Thrust: draws sword back level with hip, drives straight down the 3D aim line
			is_thrust_move = true
			if t < 0.26:
				var w: float = _smooth01(t / 0.26)
				pivot_pitch = pitch_offset + lerpf(0.0, -0.06, w)
				pivot_yaw = lerpf(0.0, -0.32, w)
				target_sh = Vector3(0.08 + pitch_offset * 0.25, -0.22, -0.14)
				target_el = Vector3(0.58 * w, 0.32 * w, 0.0)
				hand_pitch = lerpf(0.55, 0.0, w)
				hand_yaw = lerpf(0.16, 0.26, w)
				hand_pos_off = Vector3(0.0, 0.0, 0.14 * w)
				manual_roll = deg_to_rad(-82.0)
			elif t < 0.74:
				var s: float = _smooth01((t - 0.26) / 0.48)
				pivot_pitch = pitch_offset + lerpf(-0.06, 0.04, s)
				pivot_yaw = lerpf(-0.32, 0.10, s)
				target_sh = Vector3(lerpf(0.08, 0.44, s) + pitch_offset * 0.35, lerpf(-0.22, 0.18, s), -0.08)
				target_el = Vector3(lerpf(0.58, -0.04, s), lerpf(0.32, -0.06, s), 0.0)
				hand_pitch = 0.0
				hand_yaw = lerpf(0.26, -0.08, s)
				hand_pos_off = Vector3(0.0, 0.0, lerpf(0.14, -0.44, s))
				manual_roll = lerpf(deg_to_rad(-82.0), deg_to_rad(8.0), s)
			else:
				var r: float = _smooth01((t - 0.74) / 0.26)
				pivot_pitch = pitch_offset + lerpf(0.04, 0.0, r)
				pivot_yaw = lerpf(0.10, 0.0, r)
				target_sh = Vector3(0.30 + pitch_offset * 0.30, 0.04, -0.14)
				target_el = Vector3(lerpf(-0.04, 0.18, r), 0.0, 0.0)
				hand_pitch = lerpf(0.0, 0.36, r)
				hand_yaw = lerpf(-0.08, 0.10, r)
				hand_pos_off = Vector3(0.0, 0.0, lerpf(-0.44, 0.0, r))
				manual_roll = lerpf(deg_to_rad(8.0), deg_to_rad(-16.0), r)
		elif _combo_step == 1:
			# Right-to-left diagonal-horizontal slash
			planned_dpitch = -0.32
			planned_dyaw = 2.70
			if t < 0.18:
				var w: float = _smooth01(t / 0.18)
				pivot_pitch = pitch_offset + lerpf(0.08, 0.18, w)
				pivot_yaw = lerpf(-0.42, -1.38, w)
				pivot_roll = lerpf(0.06, 0.14, w)
				target_sh = Vector3(0.30 + pitch_offset * 0.34, -0.16, -0.20)
				target_el = Vector3(0.32, 0.14, 0.0)
				hand_pitch = lerpf(0.40, 0.22, w)
				hand_yaw = lerpf(-0.06, -0.34, w)
			else:
				in_active_strike = t < 0.86
				var s: float = _smooth01((t - 0.18) / 0.82)
				pivot_pitch = pitch_offset + lerpf(0.18, -0.14, s)
				pivot_yaw = lerpf(-1.38, 1.32, s)
				pivot_roll = lerpf(0.14, -0.08, s)
				target_sh = Vector3(0.34 + pitch_offset * 0.35, lerpf(-0.16, 0.18, s), -0.16)
				target_el = Vector3(lerpf(0.32, 0.10, s), 0.0, 0.0)
				hand_pitch = lerpf(0.22, -0.06, s)
				hand_yaw = lerpf(-0.34, 0.42, s)
				hand_pos_off = Vector3(0.0, 0.0, -0.08 * sin(s * PI))
		elif _combo_step == 2:
			# Left-to-right rising backhand slash
			planned_dpitch = 0.52
			planned_dyaw = -2.62
			if t < 0.18:
				var w: float = _smooth01(t / 0.18)
				pivot_pitch = pitch_offset + lerpf(-0.14, -0.24, w)
				pivot_yaw = lerpf(0.75, 1.34, w)
				pivot_roll = lerpf(-0.10, -0.18, w)
				target_sh = Vector3(0.28 + pitch_offset * 0.34, 0.18, -0.14)
				target_el = Vector3(0.30, -0.10, 0.0)
				hand_pitch = lerpf(0.05, -0.14, w)
				hand_yaw = lerpf(0.18, 0.36, w)
			else:
				in_active_strike = t < 0.86
				var s: float = _smooth01((t - 0.18) / 0.82)
				pivot_pitch = pitch_offset + lerpf(-0.24, 0.28, s)
				pivot_yaw = lerpf(1.34, -1.28, s)
				pivot_roll = lerpf(-0.18, 0.14, s)
				target_sh = Vector3(0.36 + pitch_offset * 0.35, lerpf(0.18, -0.18, s), -0.18)
				target_el = Vector3(lerpf(0.30, 0.10, s), 0.0, 0.0)
				hand_pitch = lerpf(-0.14, 0.22, s)
				hand_yaw = lerpf(0.36, -0.44, s)
				hand_pos_off = Vector3(0.0, 0.0, -0.08 * sin(s * PI))
		else:
			# Heavy 3rd-hit finisher: high overhead-right to low-left diagonal cleave
			planned_dpitch = -1.54
			planned_dyaw = 2.15
			if t < 0.30:
				var w: float = _smooth01(t / 0.30)
				pivot_pitch = pitch_offset + lerpf(0.10, 1.02, w)
				pivot_yaw = lerpf(-0.35, -0.92, w)
				pivot_roll = lerpf(0.12, 0.24, w)
				target_sh = Vector3(lerpf(0.36, 0.64, w) + pitch_offset * 0.34, -0.16, -0.26)
				target_el = Vector3(lerpf(0.24, 0.48, w), 0.18, 0.0)
				hand_pitch = lerpf(0.36, 0.72, w)
				hand_yaw = lerpf(-0.08, -0.22, w)
			else:
				in_active_strike = t < 0.88
				var s: float = _smooth01((t - 0.30) / 0.70)
				pivot_pitch = pitch_offset + lerpf(1.02, -0.52, s)
				pivot_yaw = lerpf(-0.92, 1.23, s)
				pivot_roll = lerpf(0.24, -0.18, s)
				target_sh = Vector3(lerpf(0.64, 0.26, s) + pitch_offset * 0.35, lerpf(-0.16, 0.18, s), -0.16)
				target_el = Vector3(lerpf(0.48, 0.06, s), lerpf(0.18, 0.0, s), 0.0)
				hand_pitch = lerpf(0.72, -0.36, s)
				hand_yaw = lerpf(-0.22, 0.32, s)
				hand_pos_off = Vector3(0.0, 0.0, -0.12 * sin(s * PI))

	weapon_pivot.rotation = Vector3(pivot_pitch, pivot_yaw, pivot_roll)

	# Compute exact cutting-edge roll from the attack's instantaneous swing motion tangent
	var target_hand_roll: float = manual_roll
	if not is_thrust_move:
		var planned_roll: float = _compute_edge_roll_from_motion(planned_dpitch, planned_dyaw, -PI * 0.5)
		target_hand_roll = planned_roll
		if in_active_strike and _has_prev_swing_angles:
			var inst_dpitch: float = pivot_pitch - _prev_swing_angles.x
			var inst_dyaw: float = pivot_yaw - _prev_swing_angles.y
			if inst_dpitch * inst_dpitch + inst_dyaw * inst_dyaw > 0.00008:
				var inst_roll: float = _compute_edge_roll_from_motion(inst_dpitch, inst_dyaw, planned_roll)
				target_hand_roll = lerp_angle(planned_roll, inst_roll, 0.75)
		# Compensate subtly for torso roll so the blade edge stays razor-true in the world swing plane
		target_hand_roll -= pivot_roll * 0.6

	_prev_swing_angles = Vector2(pivot_pitch, pivot_yaw)
	_has_prev_swing_angles = true

	var arm_lerp_w: float = clampf(22.0 * delta, 0.0, 1.0)
	if _right_arm_rig:
		_right_arm_rig.rotation = _right_arm_rig.rotation.lerp(target_sh, arm_lerp_w)
	if _right_elbow_pivot:
		_right_elbow_pivot.rotation = _right_elbow_pivot.rotation.lerp(target_el, arm_lerp_w)
	if _weapon_hand_pivot:
		var target_hand_rot: Vector3 = Vector3(hand_pitch, hand_yaw, target_hand_roll)
		var hand_lerp_w: float = clampf((28.0 if in_active_strike else 20.0) * delta, 0.0, 1.0)
		_weapon_hand_pivot.rotation = _lerp_euler_angles(_weapon_hand_pivot.rotation, target_hand_rot, hand_lerp_w)
		_weapon_hand_pivot.position = _weapon_hand_pivot.position.lerp(_weapon_hand_rest_pos + hand_pos_off, clampf(24.0 * delta, 0.0, 1.0))

	var should_hit: bool = elapsed >= _melee_hitbox_start and elapsed <= _melee_hitbox_end
	if should_hit and not _melee_hitbox_active:
		_melee_hitbox_active = true
		melee_hitbox.activate()
		SoundManager.play_melee_swing(_active_melee_style, _combo_step, _is_heavy_special)
		if _sword_wind_trail:
			_sword_wind_trail.start_swing(_wind_trail_tint, _combo_step == 3 or _active_melee_style == "axe")
	elif not should_hit and _melee_hitbox_active:
		_melee_hitbox_active = false
		melee_hitbox.deactivate()
		if _sword_wind_trail:
			_sword_wind_trail.stop_swing()

	if _melee_timer <= 0.0:
		_has_prev_swing_angles = false
		if _melee_hitbox_active:
			_melee_hitbox_active = false
			melee_hitbox.deactivate()
		if _sword_wind_trail:
			_sword_wind_trail.stop_swing()
		slash_arc.visible = false


func _start_bow_draw(is_volley: bool) -> void:
	_bow_drawing = true
	_bow_draw_is_volley = is_volley
	_bow_draw_ratio = 0.0
	_bow_draw_hold_time = 0.0
	_weapon_action_timer = 0.0
	_weapon_action_kind = ""
	_cast_anim_timer = 0.0
	_snap_facing_to_aim()
	SoundManager.play_sfx("bow_draw", 0.62, 0.96 if is_volley else 1.04, 0.05, 0.15)


func _release_bow_draw() -> void:
	if not _bow_drawing:
		return
	var was_volley: bool = _bow_draw_is_volley
	var charge: float = _bow_draw_ratio
	_bow_drawing = false
	_bow_draw_is_volley = false
	_bow_draw_ratio = 0.0
	_bow_draw_hold_time = 0.0
	_perform_bow_shot(was_volley, charge)


func _cancel_bow_draw() -> void:
	if not _bow_drawing:
		return
	_bow_drawing = false
	_bow_draw_is_volley = false
	_bow_draw_ratio = 0.0
	_bow_draw_hold_time = 0.0
	_update_bow_geometry(0.0, 0.0, true)


func _orient_bow_string_segment(seg: Node3D, p_a: Vector3, p_b: Vector3) -> void:
	if seg == null or not is_instance_valid(seg):
		return
	var diff: Vector3 = p_b - p_a
	var seg_len: float = maxf(0.05, diff.length())
	seg.position = (p_a + p_b) * 0.5
	seg.rotation = Vector3(atan2(diff.z, diff.y), 0.0, 0.0)
	seg.scale = Vector3(1.0, seg_len, 1.0)


## Flexes both bow limbs, bends the 2-segment V-bowstring from limb tips to nock,
## pulls the nocked arrow backward onto the nock point, and brightens arrowhead glow with charge.
func _update_bow_geometry(draw_amount: float, twang_z: float = 0.0, show_arrow: bool = true) -> void:
	var d: float = clampf(draw_amount, 0.0, 1.0)
	var limb_deg: float = lerpf(22.0, 42.0, d)
	var limb_rad: float = deg_to_rad(limb_deg)
	if _bow_limb_top_pivot != null and is_instance_valid(_bow_limb_top_pivot):
		_bow_limb_top_pivot.rotation = Vector3(limb_rad, 0.0, 0.0)
	if _bow_limb_bot_pivot != null and is_instance_valid(_bow_limb_bot_pivot):
		_bow_limb_bot_pivot.rotation = Vector3(-limb_rad, 0.0, 0.0)

	const LIMB_BASE_Y: float = 0.15
	const LIMB_LEN: float = 0.54
	var tip_y: float = LIMB_BASE_Y + LIMB_LEN * cos(limb_rad)
	var tip_z: float = LIMB_LEN * sin(limb_rad)
	var tip_top: Vector3 = Vector3(0.0, tip_y, tip_z)
	var tip_bot: Vector3 = Vector3(0.0, -tip_y, tip_z)
	var nock_z: float = lerpf(tip_z, 0.68, d) + twang_z
	var nock_pt: Vector3 = Vector3(0.0, 0.02, nock_z)

	_orient_bow_string_segment(_bow_string_upper, nock_pt, tip_top)
	_orient_bow_string_segment(_bow_string_lower, tip_bot, nock_pt)

	if _bow_arrow_node != null and is_instance_valid(_bow_arrow_node):
		_bow_arrow_node.visible = show_arrow
		# Arrow tail is at local +0.44 along +Z after 90 deg X rotation, locking tail onto nock_pt
		_bow_arrow_node.position = Vector3(0.0, 0.02, nock_z - 0.44)
	if _bow_arrow_mat != null:
		var glow_pulse: float = 0.35 + d * 1.95 + (0.65 * absf(sin(_idle_phase * 5.0)) if d >= 0.95 else 0.0)
		_bow_arrow_mat.emission_enabled = true
		_bow_arrow_mat.emission_energy_multiplier = glow_pulse


func _update_bow_draw_animation(delta: float) -> void:
	var d: float = _smooth01(_bow_draw_ratio)
	var pitch_off: float = clampf(_aim_pitch * 0.85, -0.74, 0.84)
	# Subtle tension tremor at full draw or low stamina so the player feels the pull
	var strain: float = 0.0
	if _bow_draw_ratio >= 0.92 or _stamina < 25.0:
		strain = (0.014 if _stamina < 25.0 else 0.007) * sin(_bow_draw_hold_time * 38.0)

	# Bring bow arm cleanly forward & slightly inward toward center aim line
	var target_pivot: Vector3 = Vector3(pitch_off + strain, lerpf(0.04, 0.24, d), 0.0)
	var target_sh: Vector3 = Vector3(lerpf(0.18, 0.42, d) + pitch_off * 0.35, lerpf(0.04, 0.20, d), lerpf(-0.08, -0.02, d))
	var target_el: Vector3 = Vector3(lerpf(0.18, -0.06, d), lerpf(0.08, 0.0, d), 0.0)
	# Roll bow sideways (-78 deg) when drawing a Volley to match the horizontal arrow fan!
	var cant_deg: float = lerpf(-16.0, -78.0, d) if _bow_draw_is_volley else lerpf(-14.0, -20.0, d)
	var target_hand: Vector3 = Vector3(
		deg_to_rad(4.0) + strain * 1.6,
		deg_to_rad(lerpf(6.0, -14.0, d)),
		deg_to_rad(cant_deg)
	)
	var hand_pos_off: Vector3 = Vector3(-0.06 * d, 0.04 * d, -0.18 * d)

	var w_rate: float = clampf(18.0 * delta, 0.0, 1.0)
	weapon_pivot.rotation = _lerp_euler_angles(weapon_pivot.rotation, target_pivot, w_rate)
	if _right_arm_rig:
		_right_arm_rig.rotation = _right_arm_rig.rotation.lerp(target_sh, w_rate)
	if _right_elbow_pivot:
		_right_elbow_pivot.rotation = _right_elbow_pivot.rotation.lerp(target_el, w_rate)
	if _weapon_hand_pivot:
		_weapon_hand_pivot.rotation = _lerp_euler_angles(_weapon_hand_pivot.rotation, target_hand, w_rate)
		_weapon_hand_pivot.position = _weapon_hand_pivot.position.lerp(_weapon_hand_rest_pos + hand_pos_off, w_rate)

	# Off-hand visibly reaches toward the bowstring and pulls sharply back toward the cheek/shoulder!
	var draw_pos_off: Vector3 = Vector3(
		lerpf(0.28, 0.14, d),
		lerpf(0.02, 0.08, d) + sin(pitch_off) * 0.08,
		lerpf(-0.14, 0.28, d)
	)
	cast_arm_pivot.position = cast_arm_pivot.position.lerp(_cast_arm_rest_pos + draw_pos_off, w_rate)
	var target_l_sh: Vector3 = Vector3(
		lerpf(0.28, 0.44, d) + pitch_off * 0.55,
		lerpf(-0.44, -0.18, d),
		lerpf(-0.18, -0.46, d)
	)
	cast_arm_pivot.rotation = cast_arm_pivot.rotation.lerp(target_l_sh, w_rate)
	if _left_elbow_pivot:
		var target_l_el: Vector3 = Vector3(lerpf(-0.12, -0.68, d), lerpf(-0.38, -0.78, d), lerpf(0.0, 0.22, d))
		_left_elbow_pivot.rotation = _left_elbow_pivot.rotation.lerp(target_l_el, w_rate)

	_update_bow_geometry(_bow_draw_ratio, strain * 0.6, true)


func _start_ranged_weapon_action(action_kind: String, duration: float) -> void:
	_weapon_action_kind = action_kind
	_weapon_action_duration = maxf(0.12, duration)
	_weapon_action_timer = _weapon_action_duration


func _update_ranged_weapon_animation(delta: float) -> void:
	_weapon_action_timer = maxf(0.0, _weapon_action_timer - delta)
	var elapsed: float = _weapon_action_duration - _weapon_action_timer
	var t: float = clampf(elapsed / maxf(0.001, _weapon_action_duration), 0.0, 1.0)
	var pitch_off: float = clampf(_aim_pitch * 0.80, -0.72, 0.82)

	var target_pivot: Vector3 = Vector3(pitch_off, 0.0, 0.0)
	var target_sh: Vector3 = Vector3(0.24 + pitch_off * 0.30, 0.0, -0.10)
	var target_el: Vector3 = Vector3(0.14, 0.0, 0.0)
	var target_hand: Vector3 = _get_weapon_ready_hand_rotation()
	var hand_pos_off: Vector3 = Vector3.ZERO

	match _weapon_action_kind:
		"bow_shot":
			# Crisp release recoil + visibly twanging V-bowstring & re-nocking arrow
			var kick: float = sin(clampf(t * 2.4, 0.0, 1.0) * PI)
			target_pivot = Vector3(pitch_off + kick * 0.18, lerpf(0.20, 0.0, _smooth01(t)), 0.0)
			target_sh = Vector3(0.30 + pitch_off * 0.35 + kick * 0.14, 0.06, -0.06)
			target_el = Vector3(0.06 + kick * 0.14, 0.04, 0.0)
			target_hand = Vector3(deg_to_rad(4.0) + kick * 0.18, deg_to_rad(4.0), deg_to_rad(-16.0))
			hand_pos_off = Vector3(0.0, 0.02 * kick, 0.10 * kick)
			var snap_d: float = lerpf(0.35, 0.0, clampf(t * 4.5, 0.0, 1.0))
			var twang: float = sin(t * PI * 4.0) * (1.0 - t) * 0.085
			_update_bow_geometry(snap_d, twang, t > 0.36)
		"bow_volley":
			# Horizontally canted volley release kickback + strong string twang
			var kick: float = sin(clampf(t * 2.0, 0.0, 1.0) * PI)
			var cant_blend: float = 1.0 - _smooth01(clampf((t - 0.15) / 0.85, 0.0, 1.0))
			target_pivot = Vector3(pitch_off + kick * 0.24, lerpf(0.20, 0.0, _smooth01(t)), 0.0)
			target_sh = Vector3(0.34 + pitch_off * 0.35 + kick * 0.16, 0.08, -0.12)
			target_el = Vector3(0.08 + kick * 0.18, 0.04, 0.0)
			target_hand = Vector3(
				deg_to_rad(6.0) + kick * 0.22,
				deg_to_rad(4.0),
				lerpf(deg_to_rad(-16.0), deg_to_rad(-78.0), cant_blend)
			)
			hand_pos_off = Vector3(0.0, 0.03 * kick, 0.14 * kick)
			var snap_dv: float = lerpf(0.42, 0.0, clampf(t * 4.0, 0.0, 1.0))
			var twang_v: float = sin(t * PI * 4.5) * (1.0 - t) * 0.10
			_update_bow_geometry(snap_dv, twang_v, t > 0.46)
		"staff_cast":
			# Sweep staff crystal forward straight along the 3D aim line, then recoil cleanly upright
			var pulse: float = sin(minf(t * 1.35, 1.0) * PI)
			target_pivot = Vector3(pitch_off + lerpf(0.12, -0.04, pulse), lerpf(-0.10, 0.04, pulse), 0.0)
			target_sh = Vector3(lerpf(0.18, 0.46, pulse) + pitch_off * 0.34, 0.06 * pulse, -0.10)
			target_el = Vector3(lerpf(0.28, -0.02, pulse), 0.0, 0.0)
			# Point staff orb from upright (+78 deg) forward (+6 deg) directly into the spell vector!
			target_hand = Vector3(
				lerpf(deg_to_rad(78.0), deg_to_rad(6.0), pulse),
				lerpf(deg_to_rad(4.0), deg_to_rad(-6.0), pulse),
				deg_to_rad(-6.0)
			)
			hand_pos_off = Vector3(0.0, 0.04 * pulse, -0.18 * pulse)
		"staff_burst":
			# Dramatic horizontal channeling sweep across the aim plane matching the multi-bolt arc
			var sweep_s: float = _smooth01(clampf(t / 0.78, 0.0, 1.0))
			var forward_arc: float = sin(minf(t * 1.25, 1.0) * PI)
			target_pivot = Vector3(pitch_off + 0.06 * forward_arc, lerpf(-0.78, 0.78, sweep_s), lerpf(0.12, -0.12, sweep_s))
			target_sh = Vector3(0.40 + pitch_off * 0.34, lerpf(-0.18, 0.18, sweep_s), -0.18)
			target_el = Vector3(0.10, 0.0, 0.0)
			target_hand = Vector3(
				lerpf(deg_to_rad(78.0), deg_to_rad(14.0), forward_arc),
				lerpf(-0.28, 0.34, sweep_s),
				lerpf(deg_to_rad(-35.0), deg_to_rad(-82.0), forward_arc)
			)
			hand_pos_off = Vector3(0.0, 0.03 * forward_arc, -0.14 * forward_arc)
		"wand_cast":
			# Alternating crisp "swish & flick" pointing the wand crystal directly at the target
			var flick: float = sin(minf(t * 1.45, 1.0) * PI)
			var side: float = float(_wand_flick_side)
			target_pivot = Vector3(pitch_off + lerpf(0.10, -0.08, flick), side * lerpf(-0.34, 0.22, _smooth01(t)), -side * 0.08 * flick)
			target_sh = Vector3(0.28 + pitch_off * 0.32 + 0.14 * flick, side * 0.10 * flick, -0.12)
			target_el = Vector3(lerpf(0.24, 0.02, flick), 0.0, 0.0)
			target_hand = Vector3(
				lerpf(deg_to_rad(38.0), deg_to_rad(-4.0), flick),
				side * lerpf(-0.28, 0.30, _smooth01(t)),
				side * deg_to_rad(-42.0) * flick
			)
			hand_pos_off = Vector3(0.0, 0.02 * flick, -0.14 * flick)
		"wand_fan":
			# Fast horizontal wrist sweep across the aim plane for Arcane Fan
			var sweep_s: float = _smooth01(clampf(t / 0.78, 0.0, 1.0))
			var ext: float = sin(minf(t * 1.3, 1.0) * PI)
			target_pivot = Vector3(pitch_off, lerpf(-0.84, 0.84, sweep_s), lerpf(0.10, -0.10, sweep_s))
			target_sh = Vector3(0.32 + pitch_off * 0.34, lerpf(-0.16, 0.16, sweep_s), -0.14)
			target_el = Vector3(0.08, 0.0, 0.0)
			target_hand = Vector3(
				lerpf(deg_to_rad(38.0), deg_to_rad(2.0), ext),
				lerpf(-0.35, 0.38, sweep_s),
				lerpf(deg_to_rad(-18.0), deg_to_rad(-82.0), ext)
			)
			hand_pos_off = Vector3(0.0, 0.0, -0.12 * ext)

	var w_rate: float = clampf(24.0 * delta, 0.0, 1.0)
	weapon_pivot.rotation = _lerp_euler_angles(weapon_pivot.rotation, target_pivot, w_rate)
	if _right_arm_rig:
		_right_arm_rig.rotation = _right_arm_rig.rotation.lerp(target_sh, w_rate)
	if _right_elbow_pivot:
		_right_elbow_pivot.rotation = _right_elbow_pivot.rotation.lerp(target_el, w_rate)
	if _weapon_hand_pivot:
		_weapon_hand_pivot.rotation = _lerp_euler_angles(_weapon_hand_pivot.rotation, target_hand, w_rate)
		_weapon_hand_pivot.position = _weapon_hand_pivot.position.lerp(_weapon_hand_rest_pos + hand_pos_off, w_rate)

	if _weapon_action_timer <= 0.0:
		_weapon_action_kind = ""


func _get_spread_direction(base_dir: Vector3, yaw_offset_rad: float) -> Vector3:
	if absf(yaw_offset_rad) < 0.0001:
		return base_dir
	var ref_up: Vector3 = Vector3.FORWARD if absf(base_dir.dot(Vector3.UP)) > 0.96 else Vector3.UP
	var right_axis: Vector3 = base_dir.cross(ref_up).normalized()
	var local_up: Vector3 = right_axis.cross(base_dir).normalized()
	return base_dir.rotated(local_up, yaw_offset_rad).normalized()


func _get_ranged_spawn_origin(use_weapon_muzzle: bool = false) -> Vector3:
	if GameState.first_person_camera:
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam != null:
			return cam.global_position + _aim_dir_3d * 0.72 + Vector3(0.0, -0.14, 0.0)
	if use_weapon_muzzle and _weapon_muzzle_marker != null and is_instance_valid(_weapon_muzzle_marker):
		# Blend slightly toward chest-level aim line so shots visibly originate from the weapon tip
		# while still hitting low targets accurately even before the cast swing finishes pitching down.
		var aim_anchor: Vector3 = global_position + Vector3(0.0, 1.05, 0.0) + _aim_dir_3d * 0.92
		var muzzle_pos: Vector3 = _weapon_muzzle_marker.global_position
		var blended: Vector3 = aim_anchor.lerp(muzzle_pos, 0.45)
		blended.y = clampf(blended.y, global_position.y + 0.68, global_position.y + 1.55)
		return blended
	var base_pos: Vector3 = ranged_muzzle.global_position if ranged_muzzle else (global_position + Vector3(0.0, 1.05, 0.0))
	return base_pos + Vector3(0.0, clampf(sin(_aim_pitch) * 0.25, -0.20, 0.30), 0.0)


func _perform_bow_shot(is_volley: bool = false, draw_ratio: float = 0.5) -> void:
	if projectile_scene == null:
		return
	_snap_facing_to_aim()
	var charge: float = clampf(draw_ratio, 0.0, 1.0)
	var spd_scale: float = 1.0 / get_effective_attack_speed_mult()
	var weapon_id: String = str(inventory.equipped_weapon.get("id", "")) if inventory else ""
	var w_elem: String = inventory.get_equipped_weapon_element() if inventory else ""
	# Reward holding the draw: uncharged tap ~0.72x, full draw ~1.48x damage + faster, heavier arrows!
	var charge_dmg_mult: float = lerpf(0.72, 1.48, charge)
	var base_dmg: int = maxi(1, int(round(get_effective_melee_damage() * (0.76 if is_volley else 1.0) * charge_dmg_mult)))

	var arrow_count: int = 1
	if is_volley:
		arrow_count = 5 if weapon_id == "astral_warbow" else 3
		_ranged_cooldown_max = 0.82 * spd_scale
		_ranged_cooldown_timer = _ranged_cooldown_max
		_melee_cooldown_timer = 0.34 * spd_scale
	else:
		_melee_cooldown_timer = 0.28 * spd_scale

	var anim_dur: float = (0.34 if is_volley else 0.26) * spd_scale
	_cast_anim_timer = anim_dur
	_start_ranged_weapon_action("bow_volley" if is_volley else "bow_shot", anim_dur)

	var arrow_col: Color = Color(0.92, 0.80, 0.56, 1.0)
	var arrow_info: Dictionary = {
		"id": w_elem if w_elem in ["fire", "frost", "lightning", "poison"] else "arrow",
		"visual_style": "arrow",
		"speed": lerpf(22.5, 34.0, charge),
		"lifetime": lerpf(1.35, 1.95, charge),
		"knockback": lerpf(3.0, 6.5, charge),
		"color": ElementalVFX.get_element_color(w_elem) if w_elem in ["fire", "frost", "lightning", "poison"] else arrow_col,
	}
	if charge >= 0.85:
		arrow_info["scale_mult"] = 1.16
		GameState.request_camera_shake(0.11 if not is_volley else 0.16, 0.12)
	match w_elem:
		"poison":
			arrow_info["poison_duration"] = 3.4
			arrow_info["poison_dps"] = 6
		"lightning":
			arrow_info["shock_duration"] = 1.6
			arrow_info["chain_radius"] = 4.5
		"fire":
			arrow_info["burn_duration"] = 3.0
			arrow_info["burn_dps"] = 6
		"frost":
			arrow_info["slow_duration"] = 2.4

	var aim_dir: Vector3 = _aim_dir_3d if _aim_dir_3d.length_squared() > 0.001 else _facing_dir
	var spawn_origin: Vector3 = _get_ranged_spawn_origin(true)
	var spread_step: float = deg_to_rad(lerpf(10.5, 7.2, charge))
	var half: float = float(arrow_count - 1) * 0.5

	for i in range(arrow_count):
		var angle_off: float = (float(i) - half) * spread_step
		var dir: Vector3 = _get_spread_direction(aim_dir, angle_off)
		var arrow: Projectile = projectile_scene.instantiate() as Projectile
		get_tree().current_scene.add_child(arrow)
		arrow.global_position = spawn_origin
		var crit_roll: Dictionary = _roll_crit(base_dmg)
		var shot_info: Dictionary = arrow_info.duplicate()
		shot_info["is_crit"] = bool(crit_roll["is_crit"])
		arrow.setup(dir, "player", peer_id, int(crit_roll["damage"]), shot_info)

	var bow_pitch: float = lerpf(0.92, 1.12, charge) * (0.94 if is_volley else 1.0)
	SoundManager.play_sfx("bow_release", lerpf(0.76, 1.02, charge), bow_pitch, 0.05, 0.05)


func _perform_spell_cast(focus_kind: String = "ring", is_burst: bool = false) -> void:
	if projectile_scene == null:
		return
	_snap_facing_to_aim()
	var spd_scale: float = 1.0 / get_effective_attack_speed_mult()
	var cdr_scale: float = clampf(1.0 - _bonus_spell_cdr, 0.50, 1.0)
	var weapon_id: String = str(inventory.equipped_weapon.get("id", "")) if inventory else ""

	var spell: Dictionary = progression.get_active_spell_info().duplicate(true)
	var spell_color: Color = spell["color"]
	var raw_damage: float = float(get_effective_ranged_damage() + int(spell["bonus_damage"]))
	var bolt_count: int = 1
	var spread_deg: float = 10.5

	match focus_kind:
		"staff":
			if is_burst:
				bolt_count = 5 if weapon_id == "voidlord_archstaff" else 3
				raw_damage *= 0.86
				_ranged_cooldown_max = 1.02 * spd_scale * cdr_scale
				_ranged_cooldown_timer = _ranged_cooldown_max
				_start_ranged_weapon_action("staff_burst", 0.42 * spd_scale)
			else:
				raw_damage *= 1.32
				spell["scale_mult"] = float(spell.get("scale_mult", 1.0)) * 1.24
				if float(spell.get("splash_radius", 0.0)) > 0.0:
					spell["splash_radius"] = float(spell["splash_radius"]) + 1.0
				_ranged_cooldown_max = 0.66 * spd_scale * cdr_scale
				_ranged_cooldown_timer = _ranged_cooldown_max
				_start_ranged_weapon_action("staff_cast", 0.34 * spd_scale)
		"wand":
			spell["speed"] = float(spell.get("speed", 18.0)) * 1.24
			if is_burst:
				bolt_count = 3
				spread_deg = 8.5
				raw_damage *= 0.74
				_ranged_cooldown_max = 0.78 * spd_scale * cdr_scale
				_ranged_cooldown_timer = _ranged_cooldown_max
				_start_ranged_weapon_action("wand_fan", 0.30 * spd_scale)
			else:
				raw_damage *= 0.86
				_ranged_cooldown_max = 0.36 * spd_scale * cdr_scale
				_ranged_cooldown_timer = _ranged_cooldown_max
				_wand_flick_side = -_wand_flick_side
				_start_ranged_weapon_action("wand_cast", 0.22 * spd_scale)
		_:
			# Spell Ring off-hand cast
			_ranged_cooldown_max = ranged_cooldown * spd_scale * cdr_scale
			_ranged_cooldown_timer = _ranged_cooldown_max

	var total_damage: int = maxi(1, int(round(raw_damage)))
	_cast_anim_timer = cast_anim_duration * (0.72 if focus_kind == "wand" else 1.0)

	# Tint & glow melee blade if wielding a sword alongside a Spell Ring
	_sword_glow_timer = 0.5
	if _sword_material:
		_sword_material.albedo_color = spell_color.lerp(Color.WHITE, 0.25)
		_sword_material.emission_enabled = true
		_sword_material.emission = spell_color
		_sword_material.emission_energy_multiplier = 2.0

	var aim_dir: Vector3 = _aim_dir_3d if _aim_dir_3d.length_squared() > 0.001 else _facing_dir
	var spawn_origin: Vector3 = _get_ranged_spawn_origin(focus_kind in ["staff", "wand"])
	var half: float = float(bolt_count - 1) * 0.5
	var spread_step: float = deg_to_rad(spread_deg)

	for i in range(bolt_count):
		var angle_off: float = (float(i) - half) * spread_step
		var dir: Vector3 = _get_spread_direction(aim_dir, angle_off)
		var bolt: Projectile = projectile_scene.instantiate() as Projectile
		get_tree().current_scene.add_child(bolt)
		bolt.global_position = spawn_origin
		var crit_roll: Dictionary = _roll_crit(total_damage)
		var bolt_info: Dictionary = spell.duplicate()
		bolt_info["is_crit"] = bool(crit_roll["is_crit"])
		bolt.setup(dir, "player", peer_id, int(crit_roll["damage"]), bolt_info)

	SoundManager.play_spell_cast(str(spell.get("id", "arcane")), focus_kind, is_burst)


func _perform_ranged() -> void:
	# Backwards-compatible wrapper for any external callers
	if inventory and inventory.can_cast_spells():
		_perform_spell_cast("staff" if inventory.has_spell_weapon() else "ring", false)
	elif inventory and inventory.get_equipped_weapon_class() == "bow":
		_perform_bow_shot(false)


func _update_cast_arm_animation(delta: float) -> void:
	_cast_anim_timer = maxf(0.0, _cast_anim_timer - delta)
	var t: float = 1.0 - (_cast_anim_timer / maxf(0.001, cast_anim_duration))
	var pitch_off: float = clampf(_aim_pitch * 0.75, -0.65, 0.80)
	if _weapon_action_kind in ["bow_shot", "bow_volley"]:
		# Off-hand draws back from the bowstring and follows through smoothly on release
		var draw_pull: float = sin(minf(t * 1.8, 1.0) * PI)
		cast_arm_pivot.position = _cast_arm_rest_pos + Vector3(0.18 * draw_pull, 0.03 * draw_pull, 0.14 * draw_pull)
		cast_arm_pivot.rotation = cast_arm_pivot.rotation.lerp(Vector3(0.14 + pitch_off * 0.6, -0.34 * draw_pull, -0.18 * draw_pull), 18.0 * delta)
		if _left_elbow_pivot:
			_left_elbow_pivot.rotation = _left_elbow_pivot.rotation.lerp(Vector3(-0.46, -0.32 * draw_pull, 0.0), 18.0 * delta)
		return
	# Smooth fluid raise & forward spell push tilted by vertical aim pitch
	var thrust: float = sin(minf(t * 1.4, 1.0) * PI)
	cast_arm_pivot.position = _cast_arm_rest_pos + Vector3(0.0, thrust * 0.05, -thrust * 0.14)
	cast_arm_pivot.rotation = cast_arm_pivot.rotation.lerp(Vector3(0.10 + pitch_off + thrust * 0.72, 0.0, -0.06 + thrust * 0.12), 16.0 * delta)
	if _left_elbow_pivot:
		_left_elbow_pivot.rotation = _left_elbow_pivot.rotation.lerp(Vector3(lerpf(-0.34, 0.14, thrust), lerpf(-0.14, 0.0, thrust), 0.0), 16.0 * delta)
	cast_orb_mesh.scale = Vector3.ONE * (1.0 + thrust * 0.72)


func _sync_active_spell_visuals() -> void:
	var spell: Dictionary = progression.get_active_spell_info()
	var spell_id: String = str(spell["id"])
	var spell_color: Color = spell["color"]
	var can_cast: bool = inventory != null and inventory.can_cast_spells()
	if _orb_material:
		_orb_material.albedo_color = spell_color
		_orb_material.emission_enabled = true
		_orb_material.emission = spell_color
		_orb_material.emission_energy_multiplier = 2.2
	if _staff_orb_mat:
		_staff_orb_mat.albedo_color = spell_color.lightened(0.18)
		_staff_orb_mat.emission_enabled = true
		_staff_orb_mat.emission = spell_color
		_staff_orb_mat.emission_energy_multiplier = 2.6
	if cast_orb_mesh:
		cast_orb_mesh.visible = can_cast
		if _orb_vfx_node != null and is_instance_valid(_orb_vfx_node):
			_orb_vfx_node.queue_free()
			_orb_vfx_node = null
		if can_cast and spell_id in ["fire", "frost", "lightning", "poison"]:
			_orb_vfx_node = ElementalVFX.attach_element_vfx(cast_orb_mesh, spell_id, 0.14, false, "CastOrbVFX")
			if _orb_vfx_node:
				_orb_vfx_node.visible = not GameState.first_person_camera
	GameState.report_player_element(peer_id, spell_id, str(spell["label"]), spell_color)


func _snap_facing_to_aim() -> void:
	if player_input.aim_direction.length_squared() > 0.001:
		_facing_dir = player_input.aim_direction
		visual.rotation.y = atan2(-_facing_dir.x, -_facing_dir.z)


func _update_facing(delta: float) -> void:
	if player_input.aim_direction.length_squared() > 0.001:
		_facing_dir = player_input.aim_direction
	var target_yaw: float = atan2(-_facing_dir.x, -_facing_dir.z)
	if GameState.first_person_camera:
		visual.rotation.y = target_yaw
		return
	var turn_speed: float = 10.0 if _melee_timer > 0.0 else 16.0
	visual.rotation.y = lerp_angle(visual.rotation.y, target_yaw, turn_speed * delta)


func _on_camera_mode_changed(is_first_person: bool) -> void:
	_sync_camera_visibility(is_first_person)


func _sync_camera_visibility(is_first_person: bool) -> void:
	if visual == null:
		return
	var hide_in_fp: Array = [
		"BodyMesh", "BeltMesh", "BuckleMesh", "CapePivot",
		"HeadMesh", "HelmCrestMesh", "VisorPlateMesh", "VisorMesh",
		"LegPivotL", "LegPivotR",
	]
	for node_name in hide_in_fp:
		var n = visual.get_node_or_null(node_name)
		if n is Node3D:
			(n as Node3D).visible = not is_first_person
	if armor_visual:
		armor_visual.visible = (not is_first_person) and inventory != null and (not inventory.equipped_armor.is_empty())
	if _status_vfx_node != null and is_instance_valid(_status_vfx_node):
		_status_vfx_node.visible = not is_first_person
	if _orb_vfx_node != null and is_instance_valid(_orb_vfx_node):
		_orb_vfx_node.visible = not is_first_person


func _update_walk_motion(delta: float) -> void:
	var breath: float = sin(_idle_phase)
	var right_arm_free: bool = _melee_timer <= 0.0 and _weapon_action_timer <= 0.0 and not _bow_drawing
	var left_arm_free: bool = _cast_anim_timer <= 0.0 and not _bow_drawing
	if not is_on_floor():
		visual.position.y = lerpf(visual.position.y, 0.04, 12.0 * delta)
		var tuck: float = 0.42 if velocity.y > 0.0 else -0.22
		if leg_pivot_l and leg_pivot_r:
			leg_pivot_l.rotation.x = lerpf(leg_pivot_l.rotation.x, tuck, 12.0 * delta)
			leg_pivot_r.rotation.x = lerpf(leg_pivot_r.rotation.x, -tuck * 0.55, 12.0 * delta)
		if cape_pivot:
			var air_cape: float = -deg_to_rad(42.0) if velocity.y > 0.0 else -deg_to_rad(58.0)
			cape_pivot.rotation.x = lerpf(cape_pivot.rotation.x, air_cape, 10.0 * delta)
		if right_arm_free:
			if _right_arm_rig:
				var r_air: Vector3 = Vector3(0.18 if velocity.y > 0.0 else 0.34, 0.0, 0.22)
				_right_arm_rig.rotation = _right_arm_rig.rotation.lerp(r_air, 10.0 * delta)
			if _right_elbow_pivot:
				_right_elbow_pivot.rotation = _right_elbow_pivot.rotation.lerp(Vector3(-0.42, 0.14, -0.10), 10.0 * delta)
		if left_arm_free:
			var l_air: Vector3 = Vector3(0.22 if velocity.y > 0.0 else 0.38, 0.0, -0.24)
			cast_arm_pivot.rotation = cast_arm_pivot.rotation.lerp(l_air, 10.0 * delta)
			if _left_elbow_pivot:
				_left_elbow_pivot.rotation = _left_elbow_pivot.rotation.lerp(Vector3(-0.44, -0.16, 0.08), 10.0 * delta)
		return

	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	if horiz_speed > 0.35:
		_walk_phase += delta * clampf(horiz_speed * 1.9, 6.0, 15.0)
		var step_idx: int = int(floor(_walk_phase / PI))
		if step_idx != _prev_step_index:
			_prev_step_index = step_idx
			SoundManager.play_sfx("footstep_stone", 0.32, 0.96, 0.14, 0.18)
		var bob: float = absf(sin(_walk_phase)) * 0.055
		var swing: float = sin(_walk_phase) * 0.52
		var stride_wave: float = sin(_walk_phase)
		var elbow_wave: float = cos(_walk_phase)
		visual.position.y = lerpf(visual.position.y, bob, 14.0 * delta)
		if leg_pivot_l and leg_pivot_r:
			leg_pivot_l.rotation.x = swing
			leg_pivot_r.rotation.x = -swing
		if cape_pivot:
			# Negative X rotation trails the cape downward & backward (+Z) from the shoulders
			var target_cape: float = -deg_to_rad(18.0) - clampf(horiz_speed * 0.03, 0.0, 0.3) - absf(stride_wave) * 0.14
			cape_pivot.rotation.x = lerpf(cape_pivot.rotation.x, target_cape, 10.0 * delta)
		# Fluid opposite-phase arm swing with relaxed elbow bend
		if right_arm_free:
			if _right_arm_rig:
				var r_sh: Vector3 = Vector3(-0.14 + stride_wave * 0.34, 0.0, 0.09 + absf(stride_wave) * 0.05)
				_right_arm_rig.rotation = _right_arm_rig.rotation.lerp(r_sh, 14.0 * delta)
			if _right_elbow_pivot:
				var r_el: Vector3 = Vector3(-0.34 + elbow_wave * 0.12, 0.14, -0.10)
				_right_elbow_pivot.rotation = _right_elbow_pivot.rotation.lerp(r_el, 14.0 * delta)
		if left_arm_free:
			var l_sh: Vector3 = Vector3(-0.12 - stride_wave * 0.42, 0.0, -0.09 - absf(stride_wave) * 0.05)
			cast_arm_pivot.rotation = cast_arm_pivot.rotation.lerp(l_sh, 14.0 * delta)
			if _left_elbow_pivot:
				var l_el: Vector3 = Vector3(-0.40 - elbow_wave * 0.14, -0.16, 0.08)
				_left_elbow_pivot.rotation = _left_elbow_pivot.rotation.lerp(l_el, 14.0 * delta)
	else:
		visual.position.y = lerpf(visual.position.y, 0.0, 12.0 * delta)
		if leg_pivot_l and leg_pivot_r:
			leg_pivot_l.rotation.x = lerpf(leg_pivot_l.rotation.x, 0.0, 12.0 * delta)
			leg_pivot_r.rotation.x = lerpf(leg_pivot_r.rotation.x, 0.0, 12.0 * delta)
		if cape_pivot:
			cape_pivot.rotation.x = lerpf(cape_pivot.rotation.x, -deg_to_rad(12.0), 8.0 * delta)
		# Natural relaxed bent guard with subtle idle breathing sway
		if right_arm_free:
			if _right_arm_rig:
				var r_idle: Vector3 = Vector3(-0.18 + breath * 0.04, 0.0, 0.08 + breath * 0.02)
				_right_arm_rig.rotation = _right_arm_rig.rotation.lerp(r_idle, 10.0 * delta)
			if _right_elbow_pivot:
				var re_idle: Vector3 = Vector3(-0.38 + breath * 0.05, 0.16, -0.10)
				_right_elbow_pivot.rotation = _right_elbow_pivot.rotation.lerp(re_idle, 10.0 * delta)
		if left_arm_free:
			var l_idle: Vector3 = Vector3(-0.15 - breath * 0.04, 0.0, -0.08 - breath * 0.02)
			cast_arm_pivot.rotation = cast_arm_pivot.rotation.lerp(l_idle, 10.0 * delta)
			if _left_elbow_pivot:
				var le_idle: Vector3 = Vector3(-0.44 + breath * 0.05, -0.18, 0.08)
				_left_elbow_pivot.rotation = _left_elbow_pivot.rotation.lerp(le_idle, 10.0 * delta)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0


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


func _on_health_changed(current: int, max_hp: int) -> void:
	GameState.report_player_health(peer_id, current, max_hp)


func _on_damaged(amount: int, knockback: Vector3, _source_id: int) -> void:
	_knockback_velocity = knockback
	_hit_flash_timer = 0.16
	SoundManager.play_sfx("player_hurt", 0.92, 1.0, 0.08, 0.08)
	if _base_body_material:
		_base_body_material.emission_enabled = true
		_base_body_material.emission = Color(1.0, 0.25, 0.25)
		_base_body_material.emission_energy_multiplier = 1.6
	GameState.log_event("Player took %d damage (%d/%d HP)" % [amount, health.current_health, health.max_health])


func _on_died(_source_id: int) -> void:
	SoundManager.play_sfx("player_death", 0.95, 1.0, 0.0)
	_cancel_bow_draw()
	_weapon_action_timer = 0.0
	_weapon_action_kind = ""
	_burn_timer = 0.0
	_poison_timer = 0.0
	_chill_timer = 0.0
	_shock_timer = 0.0
	if _status_vfx_node != null and is_instance_valid(_status_vfx_node):
		_status_vfx_node.queue_free()
		_status_vfx_node = null
	_status_vfx_elem = ""
	melee_hitbox.deactivate()
	if _sword_wind_trail:
		_sword_wind_trail.clear_trail()
	slash_arc.visible = false
	visual.rotation.x = deg_to_rad(85.0)
	GameState.report_player_died(peer_id)
	GameState.log_event("Player defeated! Press R to reset arena.")


func _on_xp_changed(current_xp: int, xp_to_next: int, level: int) -> void:
	GameState.report_player_xp(peer_id, current_xp, xp_to_next, level)


func _on_leveled_up(new_level: int) -> void:
	SoundManager.play_sfx("level_up", 0.90, 1.0, 0.02)
	_hit_flash_timer = 0.35
	if _base_body_material:
		_base_body_material.emission_enabled = true
		_base_body_material.emission = Color(1.0, 0.85, 0.3)
		_base_body_material.emission_energy_multiplier = 2.0
	GameState.report_player_leveled_up(peer_id, new_level)
	GameState.log_event("LEVEL UP! Reached Level %d — Pick an upgrade!" % new_level)


func _on_element_changed(_element_id: String, _spell_info: Dictionary) -> void:
	_sync_active_spell_visuals()


func _sync_equipment_stats(fill_initial_hp: bool = false) -> void:
	if health == null or inventory == null:
		return
	var bonuses: Dictionary = inventory.get_stat_bonuses()
	health.damage_reduction = int(bonuses["defense_bonus"]) + _bonus_defense

	var new_max_hp: int = _base_max_health + int(bonuses["max_hp_bonus"])
	if new_max_hp != health.max_health or fill_initial_hp:
		health.max_health = new_max_hp
		if fill_initial_hp:
			health.current_health = health.max_health
		else:
			health.current_health = mini(health.current_health, health.max_health)
		GameState.report_player_health(peer_id, health.current_health, health.max_health)

	if armor_visual:
		var has_armor: bool = not inventory.equipped_armor.is_empty()
		armor_visual.visible = has_armor and not GameState.first_person_camera
		if has_armor:
			var def: Dictionary = InventoryComponent.get_item_def(str(inventory.equipped_armor["id"]))
			var plate_col: Color = def.get("color", Color(0.66, 0.74, 0.84, 1.0))
			var trim_col: Color = def.get("trim_color", Color(1.0, 0.82, 0.25, 1.0))
			if _armor_plate_material:
				_armor_plate_material.albedo_color = plate_col
				_armor_plate_material.metallic = 0.72 if str(def.get("rarity", "")) in ["rare", "epic", "legendary"] else 0.35
			if _armor_trim_material:
				_armor_trim_material.albedo_color = trim_col
				_armor_trim_material.emission = trim_col
				_armor_trim_material.emission_energy_multiplier = 1.4 if str(def.get("rarity", "")) in ["epic", "legendary"] else 0.6

	_sync_weapon_visual()
	if progression:
		_sync_active_spell_visuals()


func _restore_sword_base_material() -> void:
	if _sword_material == null:
		return
	var base_col: Color = Color(0.82, 0.86, 0.92, 1.0)
	var emit_col: Color = Color.BLACK
	var emit_energy: float = 0.0
	if inventory and not inventory.equipped_weapon.is_empty():
		var def: Dictionary = InventoryComponent.get_item_def(str(inventory.equipped_weapon.get("id", "")))
		base_col = def.get("color", base_col)
		var rarity: String = str(def.get("rarity", "common"))
		if rarity in ["epic", "legendary"]:
			emit_col = def.get("trim_color", base_col)
			emit_energy = 1.25 if rarity == "legendary" else 0.7
	_sword_material.albedo_color = base_col
	_sword_material.emission_enabled = emit_energy > 0.0
	if emit_energy > 0.0:
		_sword_material.emission = emit_col
		_sword_material.emission_energy_multiplier = emit_energy


func _set_default_sword_visible(vis: bool) -> void:
	if _default_sword_root != null and is_instance_valid(_default_sword_root):
		_default_sword_root.visible = vis
		return
	if sword_mesh:
		sword_mesh.visible = vis
	var holder: Node3D = _weapon_hand_pivot if _weapon_hand_pivot != null else (_right_elbow_pivot if _right_elbow_pivot != null else weapon_pivot)
	if holder == null:
		return
	for part_name in ["PommelMesh", "GripMesh", "CrossguardMesh"]:
		var n = holder.get_node_or_null(part_name)
		if n is Node3D:
			(n as Node3D).visible = vis


func _bind_weapon_trail_markers(tip_m: Node3D, inner_m: Node3D) -> void:
	if _sword_wind_trail == null:
		return
	_sword_wind_trail.clear_trail()
	if tip_m != null and inner_m != null:
		_sword_wind_trail.bind_markers(tip_m, inner_m)


func _sync_weapon_visual() -> void:
	if inventory == null:
		return
	var weapon_id: String = str(inventory.equipped_weapon.get("id", "iron_shortsword"))
	var def: Dictionary = InventoryComponent.get_item_def(weapon_id)
	var w_class: String = str(def.get("weapon_class", "sword"))
	var primary: Color = def.get("color", Color(0.82, 0.86, 0.92, 1.0))
	var trim: Color = def.get("trim_color", Color(0.95, 0.78, 0.30, 1.0))
	var rarity: String = str(def.get("rarity", "common"))

	if w_class != "bow":
		_cancel_bow_draw()

	if w_class == "sword":
		_set_default_sword_visible(true)
		if _custom_weapon_node != null and is_instance_valid(_custom_weapon_node):
			_custom_weapon_node.visible = false
		_staff_orb_mat = null
		_weapon_muzzle_marker = null
		_bow_limb_top_pivot = null
		_bow_limb_bot_pivot = null
		_bow_string_upper = null
		_bow_string_lower = null
		_bow_arrow_node = null
		_bow_arrow_mat = null
		_custom_weapon_id = weapon_id
		_bind_weapon_trail_markers(_default_sword_tip_marker, _default_sword_inner_marker)
		if _sword_glow_timer <= 0.0:
			_restore_sword_base_material()
		return

	_set_default_sword_visible(false)
	var holder: Node3D = _weapon_hand_pivot if _weapon_hand_pivot != null else (_right_elbow_pivot if _right_elbow_pivot != null else weapon_pivot)
	if holder == null:
		return

	if _custom_weapon_node != null and is_instance_valid(_custom_weapon_node) and _custom_weapon_id == weapon_id:
		_custom_weapon_node.visible = true
		var existing_tip: Node3D = _custom_weapon_node.get_node_or_null("WeaponTipMarker") as Node3D
		var existing_inner: Node3D = _custom_weapon_node.get_node_or_null("WeaponInnerMarker") as Node3D
		if existing_tip and existing_inner:
			_bind_weapon_trail_markers(existing_tip, existing_inner)
		_weapon_muzzle_marker = _custom_weapon_node.get_node_or_null("WeaponMuzzle") as Marker3D
		_bow_limb_top_pivot = _custom_weapon_node.get_node_or_null("BowLimbTopPivot") as Node3D
		_bow_limb_bot_pivot = _custom_weapon_node.get_node_or_null("BowLimbBotPivot") as Node3D
		_bow_string_upper = _custom_weapon_node.get_node_or_null("BowStringUpper") as Node3D
		_bow_string_lower = _custom_weapon_node.get_node_or_null("BowStringLower") as Node3D
		_bow_arrow_node = _custom_weapon_node.get_node_or_null("NockedArrow") as Node3D
		if _bow_arrow_node is MeshInstance3D:
			var arr_mat: Material = (_bow_arrow_node as MeshInstance3D).get_surface_override_material(0)
			_bow_arrow_mat = arr_mat as StandardMaterial3D if arr_mat is StandardMaterial3D else null
		return

	if _custom_weapon_node != null and is_instance_valid(_custom_weapon_node):
		_custom_weapon_node.queue_free()
		_custom_weapon_node = null
	_staff_orb_mat = null
	_weapon_muzzle_marker = null
	_bow_limb_top_pivot = null
	_bow_limb_bot_pivot = null
	_bow_string_upper = null
	_bow_string_lower = null
	_bow_arrow_node = null
	_bow_arrow_mat = null
	_custom_weapon_id = weapon_id

	_custom_weapon_node = Node3D.new()
	_custom_weapon_node.name = "CustomWeaponVisual"
	# Grip sits at local (0, 0, 0) inside WeaponHandPivot so wrist motion pivots naturally around the hand
	_custom_weapon_node.position = Vector3.ZERO if _weapon_hand_pivot != null else (Vector3(0.0, 0.0, -0.32) if _right_elbow_pivot != null else Vector3(0.46, 0.0, -0.35))
	holder.add_child(_custom_weapon_node)

	var wood_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.42, 0.25, 0.14, 1.0), 0.08, 0.72)
	var blade_emit: Color = trim if rarity in ["epic", "legendary"] else Color.BLACK
	var blade_emit_e: float = 1.25 if rarity == "legendary" else (0.70 if rarity == "epic" else 0.0)
	var primary_mat: StandardMaterial3D = LowPolyMeshes.make_mat(primary, 0.74, 0.26, blade_emit, blade_emit_e)
	var trim_mat: StandardMaterial3D = LowPolyMeshes.make_mat(trim, 0.65, 0.28, trim, 1.1 if rarity in ["rare", "epic", "legendary"] else 0.35)

	var tip_marker: Marker3D = null
	var inner_marker: Marker3D = null

	match w_class:
		"axe":
			# Stout battleaxe along -Z with primary crescent cutting blade oriented along -Y
			# so dynamic edge-alignment roll always leads with the gleaming crescent edge.
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "AxeHaft",
				LowPolyMeshes.lathe("wpn_axe_haft_v2", [
					Vector3(0.044, -0.26, 0.88),
					Vector3(0.042, 0.30, 0.96),
					Vector3(0.054, 1.06, 1.04),
				], 6),
				wood_mat, Vector3(0.0, 0.0, 0.0), Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "AxeBladeMain",
				LowPolyMeshes.beveled_block("wpn_axe_head_v2", Vector3(0.088, 0.44, 0.46), 0.020, Vector2(1.12, 0.72), Vector2(0.32, 1.20)),
				primary_mat, Vector3(0.0, -0.20, -0.82)
			)
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "AxeEdgeBevel",
				LowPolyMeshes.beveled_block("wpn_axe_edge_v2", Vector3(0.036, 0.08, 0.56), 0.012, Vector2(1.0, 0.96), Vector2(0.35, 1.05)),
				trim_mat, Vector3(0.0, -0.40, -0.82)
			)
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "AxeBladeBack",
				LowPolyMeshes.beveled_block("wpn_axe_back_v2", Vector3(0.075, 0.22, 0.24), 0.018, Vector2(0.50, 0.65), Vector2(1.05, 0.95)),
				trim_mat, Vector3(0.0, 0.13, -0.82)
			)
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "AxeSpike",
				LowPolyMeshes.crystal("wpn_axe_spike", 0.065, 0.24, 4),
				trim_mat, Vector3(0.0, 0.0, -1.16), Vector3(-90.0, 0.0, 0.0)
			)
			tip_marker = Marker3D.new()
			tip_marker.name = "WeaponTipMarker"
			tip_marker.position = Vector3(0.0, -0.44, -0.98)
			_custom_weapon_node.add_child(tip_marker)

			inner_marker = Marker3D.new()
			inner_marker.name = "WeaponInnerMarker"
			inner_marker.position = Vector3(0.0, -0.14, -0.64)
			_custom_weapon_node.add_child(inner_marker)
		"dagger":
			# Sleek compact twin-edged dirk along -Z with sharp edges aligned along +/-Y
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "DaggerGrip",
				LowPolyMeshes.lathe("wpn_dag_grip_v2", [
					Vector3(0.042, -0.10, 0.88),
					Vector3(0.036, 0.0, 0.96),
					Vector3(0.044, 0.10, 1.02),
				], 6),
				wood_mat, Vector3(0.0, 0.0, 0.0), Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "DaggerGuard",
				LowPolyMeshes.beveled_block("wpn_dag_guard_v2", Vector3(0.06, 0.26, 0.07), 0.015),
				trim_mat, Vector3(0.0, 0.0, -0.12)
			)
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "DaggerBlade",
				LowPolyMeshes.sword_blade("wpn_dag_blade_v2", 0.64, 0.115, 0.044, 0.34, 0.0, 1.12),
				primary_mat, Vector3(0.0, 0.0, -0.44), Vector3(0.0, 0.0, 90.0)
			)
			tip_marker = Marker3D.new()
			tip_marker.name = "WeaponTipMarker"
			tip_marker.position = Vector3(0.0, 0.0, -0.76)
			_custom_weapon_node.add_child(tip_marker)

			inner_marker = Marker3D.new()
			inner_marker.name = "WeaponInnerMarker"
			inner_marker.position = Vector3(0.0, 0.0, -0.36)
			_custom_weapon_node.add_child(inner_marker)
		"bow":
			# Sculpted recurve bow with articulated flexing limbs, 2-segment V-bowstring, and charge-glowing arrow
			var bow_wood: StandardMaterial3D = LowPolyMeshes.make_mat(primary, 0.18, 0.56, blade_emit, blade_emit_e * 0.6)
			var string_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.95, 0.96, 1.0, 1.0), 0.0, 0.35, Color(0.92, 0.96, 1.0, 1.0), 0.85)
			var w_elem_bow: String = str(def.get("weapon_element", ""))
			var arrow_glow_col: Color = ElementalVFX.get_element_color(w_elem_bow) if w_elem_bow in ["fire", "frost", "lightning", "poison"] else trim
			_bow_arrow_mat = LowPolyMeshes.make_mat(arrow_glow_col.lightened(0.12), 0.35, 0.32, arrow_glow_col, 0.35)
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "BowRiser",
				LowPolyMeshes.beveled_block("wpn_bow_riser", Vector3(0.075, 0.34, 0.095), 0.018),
				trim_mat, Vector3(0.0, 0.0, 0.0)
			)
			_bow_limb_top_pivot = Node3D.new()
			_bow_limb_top_pivot.name = "BowLimbTopPivot"
			_bow_limb_top_pivot.position = Vector3(0.0, 0.15, 0.0)
			_custom_weapon_node.add_child(_bow_limb_top_pivot)
			LowPolyMeshes.add_detail(
				_bow_limb_top_pivot, "BowLimbTop",
				LowPolyMeshes.beveled_block("wpn_bow_limb_top_v2", Vector3(0.058, 0.54, 0.072), 0.015, Vector2(0.62, 0.66), Vector2(1.0, 1.0)),
				bow_wood, Vector3(0.0, 0.27, 0.0)
			)

			_bow_limb_bot_pivot = Node3D.new()
			_bow_limb_bot_pivot.name = "BowLimbBotPivot"
			_bow_limb_bot_pivot.position = Vector3(0.0, -0.15, 0.0)
			_custom_weapon_node.add_child(_bow_limb_bot_pivot)
			LowPolyMeshes.add_detail(
				_bow_limb_bot_pivot, "BowLimbBot",
				LowPolyMeshes.beveled_block("wpn_bow_limb_bot_v2", Vector3(0.058, 0.54, 0.072), 0.015, Vector2(1.0, 1.0), Vector2(0.62, 0.66)),
				bow_wood, Vector3(0.0, -0.27, 0.0)
			)

			_bow_string_upper = LowPolyMeshes.add_detail(
				_custom_weapon_node, "BowStringUpper",
				LowPolyMeshes.beveled_block("wpn_bow_string_seg", Vector3(0.022, 1.0, 0.022), 0.005),
				string_mat, Vector3(0.0, 0.32, 0.20)
			)
			_bow_string_lower = LowPolyMeshes.add_detail(
				_custom_weapon_node, "BowStringLower",
				LowPolyMeshes.beveled_block("wpn_bow_string_seg", Vector3(0.022, 1.0, 0.022), 0.005),
				string_mat, Vector3(0.0, -0.32, 0.20)
			)
			_bow_arrow_node = LowPolyMeshes.add_detail(
				_custom_weapon_node, "NockedArrow",
				LowPolyMeshes.lathe("wpn_bow_arrow_v2", [
					Vector3(0.0, -0.44, 1.15),
					Vector3(0.062, -0.29, 1.08),
					Vector3(0.022, -0.25, 0.96),
					Vector3(0.022, 0.30, 0.92),
					Vector3(0.064, 0.39, 1.04),
					Vector3(0.0, 0.44, 0.90),
				], 5, 1.0, 1.0, false, false),
				_bow_arrow_mat, Vector3(0.0, 0.02, -0.24), Vector3(90.0, 0.0, 0.0)
			)
			_weapon_muzzle_marker = Marker3D.new()
			_weapon_muzzle_marker.name = "WeaponMuzzle"
			_weapon_muzzle_marker.position = Vector3(0.0, 0.02, -0.58)
			_custom_weapon_node.add_child(_weapon_muzzle_marker)
			_update_bow_geometry(0.0, 0.0, true)
		"staff":
			# Tall arcane spellstaff held upright at rest, sweeping forward along aim when casting
			var shaft_mat: StandardMaterial3D = LowPolyMeshes.make_mat(primary, 0.18, 0.52)
			var spell_col: Color = progression.get_active_spell_info()["color"] if progression else trim
			_staff_orb_mat = LowPolyMeshes.make_mat(spell_col.lightened(0.18), 0.12, 0.20, spell_col, 2.6)
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "StaffShaft",
				LowPolyMeshes.lathe("wpn_staff_shaft_v2", [
					Vector3(0.036, -0.60, 0.86),
					Vector3(0.042, 0.22, 0.96),
					Vector3(0.056, 1.04, 1.06),
				], 6),
				shaft_mat, Vector3(0.0, 0.0, 0.0), Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "StaffCollar",
				LowPolyMeshes.beveled_block("wpn_staff_collar", Vector3(0.16, 0.16, 0.14), 0.03),
				trim_mat, Vector3(0.0, 0.0, -1.02)
			)
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "StaffProngU",
				LowPolyMeshes.curved_horn("wpn_staff_prong", 0.26, 0.036, 0.014, Vector3(0.0, 0.0, 0.07), 3, 4),
				trim_mat, Vector3(0.0, 0.06, -1.06), Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "StaffProngD",
				LowPolyMeshes.curved_horn("wpn_staff_prong", 0.26, 0.036, 0.014, Vector3(0.0, 0.0, 0.07), 3, 4),
				trim_mat, Vector3(0.0, -0.06, -1.06), Vector3(-90.0, 0.0, 180.0)
			)
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "StaffOrb",
				LowPolyMeshes.crystal("wpn_staff_orb", 0.16, 0.34, 6),
				_staff_orb_mat, Vector3(0.0, 0.0, -1.26)
			)
			_weapon_muzzle_marker = Marker3D.new()
			_weapon_muzzle_marker.name = "WeaponMuzzle"
			_weapon_muzzle_marker.position = Vector3(0.0, 0.0, -1.44)
			_custom_weapon_node.add_child(_weapon_muzzle_marker)
		"wand":
			# Slender focusing wand + faceted radiant arcane gem tip
			var wand_mat: StandardMaterial3D = LowPolyMeshes.make_mat(primary, 0.22, 0.48)
			var spell_col_w: Color = progression.get_active_spell_info()["color"] if progression else trim
			_staff_orb_mat = LowPolyMeshes.make_mat(spell_col_w.lightened(0.20), 0.10, 0.18, spell_col_w, 2.8)
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "WandShaft",
				LowPolyMeshes.lathe("wpn_wand_shaft_v2", [
					Vector3(0.034, -0.10, 0.90),
					Vector3(0.026, 0.28, 0.98),
					Vector3(0.017, 0.68, 1.06),
				], 6),
				wand_mat, Vector3(0.0, 0.0, 0.0), Vector3(-90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "WandCollar",
				LowPolyMeshes.beveled_block("wpn_wand_collar", Vector3(0.072, 0.072, 0.06), 0.014),
				trim_mat, Vector3(0.0, 0.0, -0.12)
			)
			LowPolyMeshes.add_detail(
				_custom_weapon_node, "WandTip",
				LowPolyMeshes.crystal("wpn_wand_tip", 0.085, 0.22, 5),
				_staff_orb_mat, Vector3(0.0, 0.0, -0.76), Vector3(-90.0, 0.0, 0.0)
			)
			_weapon_muzzle_marker = Marker3D.new()
			_weapon_muzzle_marker.name = "WeaponMuzzle"
			_weapon_muzzle_marker.position = Vector3(0.0, 0.0, -0.88)
			_custom_weapon_node.add_child(_weapon_muzzle_marker)

	if tip_marker != null and inner_marker != null:
		_bind_weapon_trail_markers(tip_marker, inner_marker)
	else:
		_bind_weapon_trail_markers(_default_sword_tip_marker, _default_sword_inner_marker)


func _on_inventory_changed(snapshot: Dictionary) -> void:
	_sync_equipment_stats()
	GameState.report_player_inventory(peer_id, snapshot)
