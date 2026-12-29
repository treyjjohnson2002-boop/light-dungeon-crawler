class_name DungeonMerchant
extends Node3D
## Wandering Runehaven-style low-poly Dungeon Merchant ("Bram the Peddler")
## who sets up camp beside the North Gate whenever a room is cleared so the
## player can sell unwanted gear and spare loot for gold (run + treasury).

@export var merchant_name: String = "Bram the Peddler"
@export var interact_radius: float = 3.8

var _body_root: Node3D
var _npc_pivot: Node3D
var _lantern_pivot: Node3D
var _lantern_light: OmniLight3D
var _prompt_label: Label3D

var _rising: bool = true
var _rise_timer: float = 0.0
var _rise_duration: float = 0.65
var _idle_phase: float = 0.0
var _interact_cooldown: float = 0.0
var stock_items: Array = []


func _ready() -> void:
	add_to_group("interactables")
	_build_low_poly_merchant()
	_build_merchant_stock()


func _build_merchant_stock() -> void:
	stock_items.clear()
	# Always carry potions & elixirs (repeatable buys)
	stock_items.append({
		"item_id": "health_potion",
		"price": InventoryComponent.get_buy_price("health_potion"),
		"sold": false,
		"unlimited": true,
	})
	stock_items.append({
		"item_id": "mana_potion",
		"price": InventoryComponent.get_buy_price("mana_potion"),
		"sold": false,
		"unlimited": true,
	})
	stock_items.append({
		"item_id": "fury_elixir",
		"price": InventoryComponent.get_buy_price("fury_elixir"),
		"sold": false,
		"unlimited": true,
	})

	# Curated mix of weapons (axes/daggers/bows/staves/wands/swords), rings, necklaces, bracelets & armor
	var zone_idx: int = GameState.current_level_index
	var weapon_pool: Array = []
	var jewelry_pool: Array = []
	var armor_pool: Array = []

	if zone_idx <= 4:
		weapon_pool = [
			"cleaver_hatchet", "shadow_dirk", "hunters_shortbow",
			"oak_spellstaff", "sparkwood_wand", "tempered_blade",
		]
		jewelry_pool = [
			"apprentice_ring", "ember_signet", "fang_pendant",
			"hearthstone_amulet", "iron_bracers", "venom_bangle", "grounded_talisman",
		]
		armor_pool = ["leather_tunic", "chainmail_vest", "cinder_mail", "glacier_plate"]
	elif zone_idx <= 9:
		weapon_pool = [
			"frostbone_battleaxe", "venomfang_daggers", "serpentwood_longbow",
			"pyre_conduit_staff", "glacier_wand", "crimson_fang",
		]
		jewelry_pool = [
			"ember_signet", "stormcoil_ring", "venomloop_ring",
			"serpent_torc", "hearthstone_amulet", "storm_cuffs",
			"venom_bangle", "guardian_charm", "grounded_talisman",
		]
		armor_pool = ["cinder_mail", "glacier_plate", "storm_hauberk", "plague_carapace", "knight_plate"]
	else:
		weapon_pool = [
			"obsidian_waraxe", "voidglass_twinblade", "astral_warbow",
			"voidlord_archstaff", "elder_rift_wand", "obsidian_reaver",
		]
		jewelry_pool = [
			"elemental_ward_ring", "azaroth_void_band", "soulfire_locket",
			"astral_pendant", "berserker_armband", "celestial_manacles",
			"arachna_charm", "marrow_sigil", "warden_crown",
		]
		armor_pool = ["storm_hauberk", "plague_carapace", "ember_cuirass", "prismatic_mantle", "warden_aegis"]

	weapon_pool.shuffle()
	jewelry_pool.shuffle()
	armor_pool.shuffle()

	var selected: Array = []
	for i in range(mini(2, weapon_pool.size())):
		selected.append(weapon_pool[i])
	for i in range(mini(2, jewelry_pool.size())):
		selected.append(jewelry_pool[i])
	for i in range(mini(2, armor_pool.size())):
		selected.append(armor_pool[i])

	for item_id in selected:
		stock_items.append({
			"item_id": str(item_id),
			"price": InventoryComponent.get_buy_price(str(item_id)),
			"sold": false,
			"unlimited": false,
		})


func _build_low_poly_merchant() -> void:
	if _body_root != null:
		return

	_body_root = Node3D.new()
	_body_root.position = Vector3(0.0, -1.8, 0.0)
	add_child(_body_root)

	var rug_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.56, 0.14, 0.18, 1.0), 0.0, 0.85)
	var gold_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.98, 0.80, 0.26, 1.0), 0.78, 0.26, Color(0.95, 0.72, 0.18, 1.0), 0.45
	)
	var wood_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.38, 0.23, 0.14, 1.0), 0.04, 0.82)
	var coat_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.14, 0.44, 0.32, 1.0), 0.05, 0.74)
	var tunic_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.72, 0.50, 0.22, 1.0), 0.05, 0.72)
	var leather_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.28, 0.18, 0.13, 1.0), 0.08, 0.78)
	var hat_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.20, 0.34, 0.28, 1.0), 0.04, 0.78)
	var shadow_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.08, 0.07, 0.10, 1.0), 0.0, 0.92)
	var eye_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.88, 0.42, 1.0), 0.0, 0.25, Color(1.0, 0.82, 0.30, 1.0), 2.5
	)
	var lantern_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.84, 0.38, 1.0), 0.1, 0.2, Color(1.0, 0.74, 0.24, 1.0), 3.0
	)
	var potion_red: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.95, 0.22, 0.30, 1.0), 0.1, 0.25, Color(0.95, 0.20, 0.28, 1.0), 1.4
	)

	# 1. Woven camp rug & supply crate with gold coins
	LowPolyMeshes.add_detail(
		_body_root, "CampRug",
		LowPolyMeshes.beveled_block("merch_rug", Vector3(2.45, 0.06, 1.85), 0.02),
		rug_mat, Vector3(0.15, 0.03, 0.10)
	)
	LowPolyMeshes.add_detail(
		_body_root, "RugTrim",
		LowPolyMeshes.beveled_block("merch_rug_trim", Vector3(2.22, 0.07, 1.62), 0.02),
		gold_mat, Vector3(0.15, 0.032, 0.10)
	)
	LowPolyMeshes.add_detail(
		_body_root, "SupplyCrate",
		LowPolyMeshes.beveled_block("merch_crate", Vector3(0.76, 0.62, 0.64), 0.06),
		wood_mat, Vector3(0.88, 0.34, 0.24), Vector3(0.0, -18.0, 0.0)
	)
	# Scattered faceted gold coin stacks on crate
	var coin_mesh: ArrayMesh = LowPolyMeshes.lathe("merch_coin_stack", [
		Vector3(0.11, 0.0, 0.84),
		Vector3(0.12, 0.12, 1.06),
	], 7)
	LowPolyMeshes.add_detail(_body_root, "CoinStack1", coin_mesh, gold_mat, Vector3(0.76, 0.65, 0.18))
	LowPolyMeshes.add_detail(_body_root, "CoinStack2", coin_mesh, gold_mat, Vector3(0.96, 0.65, 0.30), Vector3.ZERO, Vector3(0.85, 1.35, 0.85))
	LowPolyMeshes.add_detail(
		_body_root, "CratePotion",
		LowPolyMeshes.lathe("merch_potion", [
			Vector3(0.10, -0.16, 0.80),
			Vector3(0.15, -0.04, 0.98),
			Vector3(0.13, 0.06, 1.04),
			Vector3(0.06, 0.14, 1.02),
		], 7),
		potion_red, Vector3(0.84, 0.82, 0.38)
	)

	# 2. Rotating NPC body pivot (faces nearby player)
	_npc_pivot = Node3D.new()
	_npc_pivot.name = "NpcPivot"
	_body_root.add_child(_npc_pivot)

	# Boots
	for sx in [-0.16, 0.16]:
		LowPolyMeshes.add_detail(
			_npc_pivot, "Boot_%s" % ("L" if sx < 0.0 else "R"),
			LowPolyMeshes.beveled_block("merch_boot", Vector3(0.20, 0.20, 0.32), 0.035),
			leather_mat, Vector3(sx, 0.12, -0.04)
		)

	# Layered traveler cloak & ochre tunic
	LowPolyMeshes.add_detail(
		_npc_pivot, "MerchantRobe",
		LowPolyMeshes.lathe("merch_robe", [
			Vector3(0.46, 0.16, 0.74),
			Vector3(0.38, 0.56, 0.88),
			Vector3(0.34, 0.96, 1.00),
			Vector3(0.39, 1.24, 1.06),
			Vector3(0.24, 1.38, 1.08),
		], 8, 1.06, 0.92),
		coat_mat, Vector3.ZERO
	)
	LowPolyMeshes.add_detail(
		_npc_pivot, "TunicFront",
		LowPolyMeshes.beveled_block("merch_tunic", Vector3(0.34, 0.78, 0.14), 0.03, Vector2(0.85, 1.0), Vector2(1.12, 1.0)),
		tunic_mat, Vector3(0.0, 0.84, -0.30)
	)
	LowPolyMeshes.add_detail(
		_npc_pivot, "Belt",
		LowPolyMeshes.lathe("merch_belt", [
			Vector3(0.38, -0.06, 0.84),
			Vector3(0.41, 0.0, 1.02),
			Vector3(0.38, 0.06, 1.04),
		], 8, 1.06, 0.94),
		leather_mat, Vector3(0.0, 0.74, 0.0)
	)
	LowPolyMeshes.add_detail(
		_npc_pivot, "BeltBuckle",
		LowPolyMeshes.beveled_block("merch_buckle", Vector3(0.18, 0.14, 0.09), 0.025),
		gold_mat, Vector3(0.0, 0.74, -0.37)
	)

	# Shoulder shawl
	LowPolyMeshes.add_detail(
		_npc_pivot, "Shawl",
		LowPolyMeshes.lathe("merch_shawl", [
			Vector3(0.48, -0.14, 0.84),
			Vector3(0.42, 0.06, 1.02),
			Vector3(0.24, 0.16, 1.08),
		], 8, 1.12, 0.96),
		tunic_mat, Vector3(0.0, 1.28, 0.0)
	)

	# Hooded shadowed head + warm friendly glowing eyes + wide-brimmed adventurer hat
	LowPolyMeshes.add_detail(
		_npc_pivot, "HeadShadow",
		LowPolyMeshes.lathe("merch_head", [
			Vector3(0.18, -0.20, 0.76),
			Vector3(0.25, 0.0, 0.92),
			Vector3(0.20, 0.20, 1.02),
		], 7),
		shadow_mat, Vector3(0.0, 1.54, 0.0)
	)
	for ex in [-0.08, 0.08]:
		LowPolyMeshes.add_detail(
			_npc_pivot, "Eye_%s" % ("L" if ex < 0.0 else "R"),
			LowPolyMeshes.crystal("merch_eye", 0.036, 0.072, 4),
			eye_mat, Vector3(ex, 1.54, -0.22)
		)
	# Wide-brimmed low-poly merchant hat
	LowPolyMeshes.add_detail(
		_npc_pivot, "HatBrim",
		LowPolyMeshes.lathe("merch_hat_brim", [
			Vector3(0.56, -0.03, 0.82),
			Vector3(0.58, 0.02, 1.04),
			Vector3(0.28, 0.08, 1.06),
		], 9, 1.04, 1.04),
		hat_mat, Vector3(0.0, 1.72, 0.02), Vector3(-6.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		_npc_pivot, "HatBand",
		LowPolyMeshes.lathe("merch_hat_band", [
			Vector3(0.29, -0.04, 0.90),
			Vector3(0.28, 0.04, 1.08),
		], 8),
		gold_mat, Vector3(0.0, 1.80, 0.02), Vector3(-6.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		_npc_pivot, "HatCrown",
		LowPolyMeshes.curved_horn("merch_hat_crown", 0.48, 0.27, 0.04, Vector3(0.06, 0.0, 0.16), 3, 7),
		hat_mat, Vector3(0.0, 1.82, 0.02), Vector3(-6.0, 0.0, 0.0)
	)

	# Oversized merchant backpack brimming with rolled bedroll & wares
	LowPolyMeshes.add_detail(
		_npc_pivot, "MerchantPack",
		LowPolyMeshes.beveled_block("merch_pack", Vector3(0.72, 0.86, 0.50), 0.08, Vector2(1.06, 1.02), Vector2(0.90, 0.92)),
		leather_mat, Vector3(0.0, 1.12, 0.48), Vector3(8.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		_npc_pivot, "Bedroll",
		LowPolyMeshes.lathe("merch_bedroll", [
			Vector3(0.15, -0.44, 0.84),
			Vector3(0.17, 0.0, 1.04),
			Vector3(0.15, 0.44, 0.88),
		], 7),
		rug_mat, Vector3(0.0, 1.62, 0.48), Vector3(0.0, 0.0, 90.0)
	)
	LowPolyMeshes.add_detail(
		_npc_pivot, "PackStrapGold",
		LowPolyMeshes.beveled_block("merch_pack_buckle", Vector3(0.18, 0.16, 0.08), 0.025),
		gold_mat, Vector3(0.0, 1.16, 0.74)
	)

	# Crooked merchant staff & hanging swinging brass lantern
	LowPolyMeshes.add_detail(
		_npc_pivot, "Staff",
		LowPolyMeshes.lathe("merch_staff", [
			Vector3(0.052, 0.0, 0.80),
			Vector3(0.044, 1.15, 0.96),
			Vector3(0.056, 2.08, 1.06),
		], 6, 1.0, 1.0, true, true, 0.22),
		wood_mat, Vector3(-0.56, 0.0, -0.22)
	)
	LowPolyMeshes.add_detail(
		_npc_pivot, "StaffHook",
		LowPolyMeshes.beveled_block("merch_hook", Vector3(0.38, 0.07, 0.07), 0.02),
		wood_mat, Vector3(-0.68, 2.06, -0.22)
	)

	_lantern_pivot = Node3D.new()
	_lantern_pivot.name = "LanternPivot"
	_lantern_pivot.position = Vector3(-0.84, 2.02, -0.22)
	_npc_pivot.add_child(_lantern_pivot)

	LowPolyMeshes.add_detail(
		_lantern_pivot, "LanternCap",
		LowPolyMeshes.lathe("merch_lantern_cap", [
			Vector3(0.16, -0.05, 0.90),
			Vector3(0.04, 0.07, 1.08),
		], 6),
		gold_mat, Vector3(0.0, -0.14, 0.0)
	)
	LowPolyMeshes.add_detail(
		_lantern_pivot, "LanternGlow",
		LowPolyMeshes.crystal("merch_lantern_core", 0.13, 0.28, 6),
		lantern_mat, Vector3(0.0, -0.28, 0.0)
	)

	_lantern_light = OmniLight3D.new()
	_lantern_light.light_color = Color(1.0, 0.80, 0.36, 1.0)
	_lantern_light.light_energy = 2.6
	_lantern_light.omni_range = 7.2
	_lantern_light.position = Vector3(0.0, -0.32, 0.0)
	_lantern_pivot.add_child(_lantern_light)

	# 3. Floating prompt label
	_prompt_label = Label3D.new()
	_prompt_label.text = "%s\nPress E to Buy & Sell Gear" % merchant_name.to_upper()
	_prompt_label.modulate = Color(1.0, 0.90, 0.48, 1.0)
	_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt_label.font_size = 30
	_prompt_label.position = Vector3(0.0, 2.62, 0.0)
	_body_root.add_child(_prompt_label)


func _process(delta: float) -> void:
	if _body_root == null:
		return

	if _rising:
		_rise_timer += delta
		var t: float = clampf(_rise_timer / _rise_duration, 0.0, 1.0)
		var ease_out: float = 1.0 - pow(1.0 - t, 3.0)
		_body_root.position.y = lerpf(-1.8, 0.0, ease_out)
		if t >= 1.0:
			_rising = false
			_body_root.position.y = 0.0
		return

	_idle_phase += delta * 2.4
	if _lantern_pivot:
		_lantern_pivot.rotation.z = sin(_idle_phase) * 0.14
		_lantern_pivot.rotation.x = cos(_idle_phase * 0.8) * 0.08
	if _lantern_light:
		_lantern_light.light_energy = 2.45 + sin(_idle_phase * 2.6) * 0.35

	var player: Node3D = GameState.get_nearest_player(global_position)
	if player == null:
		return

	var to_player: Vector3 = player.global_position - global_position
	to_player.y = 0.0
	var dist: float = to_player.length()

	if _npc_pivot and dist > 0.2 and dist < 11.0:
		var target_yaw: float = atan2(-to_player.x, -to_player.z)
		_npc_pivot.rotation.y = lerp_angle(_npc_pivot.rotation.y, target_yaw, 5.0 * delta)

	if _prompt_label:
		var touch_on: bool = GameState.is_touch_controls_active()
		if dist <= interact_radius:
			_prompt_label.text = "%s\n%s" % [merchant_name.to_upper(), "Tap SHOP to Trade" if touch_on else "[E] Buy Resistance Gear & Sell Loot"]
			_prompt_label.modulate = Color(1.0, 0.96, 0.56, 1.0)
		else:
			_prompt_label.text = "%s\n%s" % [merchant_name.to_upper(), "(Merchant — Walk up to Trade)" if touch_on else "(Merchant — Walk up & press E)"]
			_prompt_label.modulate = Color(0.86, 0.80, 0.58, 0.92)

	if _interact_cooldown > 0.0:
		_interact_cooldown = maxf(0.0, _interact_cooldown - delta)

	if not get_tree().paused and _interact_cooldown <= 0.0 and dist <= interact_radius and Input.is_action_just_pressed("interact"):
		_interact_cooldown = 0.30
		GameState.request_merchant_open(merchant_name, stock_items)


func get_interact_prompt_info(player_pos: Vector3) -> Dictionary:
	if _rising:
		return {"available": false}
	var to_player: Vector3 = player_pos - global_position
	to_player.y = 0.0
	var dist: float = to_player.length()
	return {
		"available": dist <= interact_radius,
		"distance": dist,
		"label": "SHOP",
	}
