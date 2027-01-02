class_name RewardChest
extends Node3D
## Boss victory reward chest that rises from the arena floor, opens on E or proximity,
## and launches a fountain of gold, potions, and guaranteed Epic/Legendary boss gear.

signal chest_opened

var _floor_loop: int = 1
var _loot_parent: Node3D

var _body_root: Node3D
var _lid_pivot: Node3D
var _glow_light: OmniLight3D
var _prompt_label: Label3D

var _rising: bool = true
var _rise_timer: float = 0.0
var _rise_duration: float = 0.75
var _opened: bool = false
var _lid_angle: float = 0.0
var _pulse_phase: float = 0.0


func setup(floor_loop: int, loot_parent: Node3D) -> void:
	_floor_loop = maxi(1, floor_loop)
	_loot_parent = loot_parent
	add_to_group("interactables")
	_build_chest()


func _build_chest() -> void:
	if _body_root != null:
		return

	_body_root = Node3D.new()
	_body_root.position = Vector3(0.0, -1.6, 0.0)
	add_child(_body_root)

	# Stepped beveled stone pedestal
	var plinth_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.28, 0.25, 0.34, 1.0), 0.08, 0.85)
	LowPolyMeshes.add_detail(
		_body_root, "Plinth",
		LowPolyMeshes.beveled_block("chest_plinth", Vector3(2.35, 0.30, 1.75), 0.08, Vector2(0.92, 0.92), Vector2(1.06, 1.06)),
		plinth_mat, Vector3(0.0, 0.15, 0.0)
	)

	# Chest wooden/obsidian base
	var wood_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.42, 0.22, 0.12, 1.0), 0.05, 0.72)
	LowPolyMeshes.add_detail(
		_body_root, "ChestBase",
		LowPolyMeshes.beveled_block("chest_base", Vector3(1.62, 0.74, 1.04), 0.07, Vector2(1.04, 1.03), Vector2(0.92, 0.92)),
		wood_mat, Vector3(0.0, 0.65, 0.0)
	)

	# Golden trim straps & faceted lock clasp
	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.82, 0.24, 1.0), 0.78, 0.25, Color(1.0, 0.72, 0.16, 1.0), 1.3
	)
	for band_x in [-0.52, 0.52]:
		LowPolyMeshes.add_detail(
			_body_root, "Band_%s" % str(band_x).replace(".", "_"),
			LowPolyMeshes.beveled_block("chest_band", Vector3(0.14, 0.76, 1.08), 0.025),
			gold_mat, Vector3(band_x, 0.65, 0.0)
		)
	LowPolyMeshes.add_detail(
		_body_root, "Clasp",
		LowPolyMeshes.beveled_block("chest_clasp", Vector3(0.28, 0.36, 0.14), 0.035, Vector2(1.06, 1.0), Vector2(0.75, 0.9)),
		gold_mat, Vector3(0.0, 0.88, 0.52)
	)

	# Hinged domed low-poly lid
	_lid_pivot = Node3D.new()
	_lid_pivot.position = Vector3(0.0, 1.02, -0.50)
	_body_root.add_child(_lid_pivot)

	LowPolyMeshes.add_detail(
		_lid_pivot, "LidWood",
		LowPolyMeshes.chest_lid("chest_lid_wood", 1.64, 0.42, 1.06),
		wood_mat, Vector3(0.0, 0.0, 0.50)
	)
	for band_x in [-0.52, 0.52]:
		LowPolyMeshes.add_detail(
			_lid_pivot, "LidBand_%s" % str(band_x).replace(".", "_"),
			LowPolyMeshes.chest_lid("chest_lid_band", 0.16, 0.45, 1.10),
			gold_mat, Vector3(band_x, 0.0, 0.50)
		)

	RealismPass.enhance_prop(_body_root)

	_glow_light = OmniLight3D.new()
	_glow_light.light_color = Color(1.0, 0.82, 0.3, 1.0)
	_glow_light.light_energy = 3.2
	_glow_light.omni_range = 7.5
	_glow_light.position = Vector3(0.0, 1.65, 0.0)
	_body_root.add_child(_glow_light)

	_prompt_label = Label3D.new()
	_prompt_label.text = "BOSS REWARD CHEST\nPress E (or walk up) to Open"
	_prompt_label.modulate = Color(1.0, 0.92, 0.45, 1.0)
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.font_size = 34
	_prompt_label.position = Vector3(0.0, 2.35, 0.0)
	_body_root.add_child(_prompt_label)


func _process(delta: float) -> void:
	if _body_root == null:
		return

	if _rising:
		_rise_timer += delta
		var t: float = clampf(_rise_timer / _rise_duration, 0.0, 1.0)
		var ease_out: float = 1.0 - pow(1.0 - t, 3.0)
		_body_root.position.y = lerpf(-1.6, 0.0, ease_out)
		if t >= 1.0:
			_rising = false
			_body_root.position.y = 0.0
		return

	if _opened:
		_lid_angle = move_toward(_lid_angle, deg_to_rad(-105.0), 4.8 * delta)
		_lid_pivot.rotation.x = _lid_angle
		_glow_light.light_energy = move_toward(_glow_light.light_energy, 1.2, 1.5 * delta)
		return

	_pulse_phase += delta * 3.4
	_glow_light.light_energy = 2.6 + sin(_pulse_phase) * 0.9

	var player: Node3D = GameState.get_nearest_player(global_position)
	if player == null:
		return
	var dist: float = global_position.distance_to(player.global_position)
	if dist <= 1.65 or (dist <= 3.4 and Input.is_action_just_pressed("interact")):
		_open_chest(player)


func get_interact_prompt_info(player_pos: Vector3) -> Dictionary:
	if _opened or _rising:
		return {"available": false}
	var dist: float = global_position.distance_to(player_pos)
	return {
		"available": dist <= 3.4,
		"distance": dist,
		"label": "CHEST",
	}


func _open_chest(opener: Node3D) -> void:
	_opened = true
	_prompt_label.text = "CLAIMED!"
	_prompt_label.modulate = Color(0.65, 1.0, 0.72, 1.0)
	_glow_light.light_energy = 5.5
	GameState.request_camera_shake(0.32, 0.28)
	SoundManager.play_sfx_at("chest_open", global_position, 0.95, 1.0, 0.03)
	GameState.log_event("Opened the Boss Reward Chest! Collect your treasure!")

	var parent_node: Node = _loot_parent if is_instance_valid(_loot_parent) else get_tree().current_scene
	if parent_node == null:
		return

	var rewards: Array = _build_reward_list(opener)
	var total: int = rewards.size()
	for i in range(total):
		var reward: Dictionary = rewards[i]
		var angle: float = (TAU / float(maxi(1, total))) * float(i) + randf_range(-0.18, 0.18)
		var launch_vel: Vector3 = Vector3(cos(angle) * 3.6, randf_range(5.2, 6.4), sin(angle) * 3.6)
		var drop: LootDrop = LootDrop.new()
		parent_node.add_child(drop)
		drop.global_position = global_position + Vector3(0.0, 1.15, 0.0)
		if str(reward["kind"]) == "gold":
			drop.configure_gold(int(reward["amount"]), launch_vel)
		else:
			drop.configure_item(str(reward["item_id"]), int(reward.get("qty", 1)), launch_vel)

	chest_opened.emit()


func _build_reward_list(opener: Node3D) -> Array:
	var diff: Dictionary = GameState.get_difficulty_info()
	var reward_mult: float = float(diff["reward_mult"])
	var tier: int = int(diff["tier"])
	var gold_chunk: int = int(round((54 + (_floor_loop - 1) * 18) * reward_mult))
	var rewards: Array = [
		{"kind": "gold", "amount": gold_chunk},
		{"kind": "gold", "amount": gold_chunk},
		{"kind": "gold", "amount": gold_chunk},
		{"kind": "item", "item_id": "health_potion", "qty": 1},
		{"kind": "item", "item_id": "mana_potion", "qty": 1},
		{"kind": "item", "item_id": "fury_elixir", "qty": 1},
	]

	# Guaranteed Boss Legendary/Epic Gear across all expanded weapons, armor, rings, necklaces, bracelets & relics
	var boss_pool: Array = [
		"warden_aegis", "prismatic_mantle",
		"azaroth_void_band", "elemental_ward_ring",
		"astral_pendant", "soulfire_locket",
		"celestial_manacles", "berserker_armband",
		"warden_crown", "arachna_charm", "marrow_sigil",
	]
	boss_pool.append_array(InventoryComponent.get_weapons_by_rarity("epic"))
	boss_pool.append_array(InventoryComponent.get_weapons_by_rarity("legendary"))
	boss_pool.shuffle()
	var inv = opener.get_node_or_null("InventoryComponent")
	var chosen_boss_gear: String = boss_pool[0]
	if inv is InventoryComponent:
		for candidate in boss_pool:
			if not inv.has_item_anywhere(candidate):
				chosen_boss_gear = candidate
				break
	rewards.append({"kind": "item", "item_id": chosen_boss_gear, "qty": 1})

	# Optional second bonus gear drop (35% chance to keep loot scarce & rewarding)
	if randf() <= 0.35:
		var bonus_pool: Array = [
			"ember_cuirass", "knight_plate", "ember_signet", "stormcoil_ring",
			"venomloop_ring", "serpent_torc", "hearthstone_amulet",
			"storm_cuffs", "venom_bangle", "guardian_charm",
		]
		bonus_pool.append_array(InventoryComponent.get_weapons_by_rarity("rare"))
		bonus_pool.shuffle()
		var bonus_id: String = bonus_pool[0]
		if inv is InventoryComponent:
			for candidate in bonus_pool:
				if candidate != chosen_boss_gear and not inv.has_item_anywhere(candidate):
					bonus_id = candidate
					break
		rewards.append({"kind": "item", "item_id": bonus_id, "qty": 1})

	return rewards
