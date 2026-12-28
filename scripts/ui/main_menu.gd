class_name MainMenu
extends Control
## Main Menu hub displaying persistent accumulated Treasury gold, difficulty selection,
## live hero cosmetic/starter preview, Starter Items Shop, and Cosmetics Shop.

@onready var cave_scene: MenuCaveScene = $CaveViewportContainer/CaveViewport/MenuCaveScene
@onready var treasury_label: Label = $CenterContainer/MainPanel/MainMargin/RootVBox/HeaderVBox/TreasuryLabel
@onready var feedback_label: Label = $CenterContainer/MainPanel/MainMargin/RootVBox/HeaderVBox/FeedbackLabel

@onready var hero_preview_rect: TextureRect = $CenterContainer/MainPanel/MainMargin/RootVBox/BodyHBox/LeftColumn/HeroPreviewRect
@onready var loadout_summary_label: Label = $CenterContainer/MainPanel/MainMargin/RootVBox/BodyHBox/LeftColumn/LoadoutSummaryLabel
@onready var difficulty_box: VBoxContainer = $CenterContainer/MainPanel/MainMargin/RootVBox/BodyHBox/LeftColumn/DifficultyBox
@onready var camera_mode_button: Button = $CenterContainer/MainPanel/MainMargin/RootVBox/BodyHBox/LeftColumn/CameraModeButton
@onready var play_button: Button = $CenterContainer/MainPanel/MainMargin/RootVBox/BodyHBox/LeftColumn/PlayButton
@onready var reset_progress_button: Button = $CenterContainer/MainPanel/MainMargin/RootVBox/BodyHBox/LeftColumn/ResetProgressButton
@onready var quit_button: Button = $CenterContainer/MainPanel/MainMargin/RootVBox/BodyHBox/LeftColumn/QuitButton

@onready var starter_tab_btn: Button = $CenterContainer/MainPanel/MainMargin/RootVBox/BodyHBox/RightColumn/ShopTabsRow/StarterTabButton
@onready var cosmetics_tab_btn: Button = $CenterContainer/MainPanel/MainMargin/RootVBox/BodyHBox/RightColumn/ShopTabsRow/CosmeticsTabButton
@onready var shop_hint_label: Label = $CenterContainer/MainPanel/MainMargin/RootVBox/BodyHBox/RightColumn/ShopHintLabel
@onready var shop_list: VBoxContainer = $CenterContainer/MainPanel/MainMargin/RootVBox/BodyHBox/RightColumn/ShopScroll/ShopList

var _active_tab: String = "starters"
var _reset_confirm_timer: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.carried_run_state = {}
	camera_mode_button.pressed.connect(_on_camera_mode_clicked)
	play_button.pressed.connect(_on_play_pressed)
	reset_progress_button.pressed.connect(_on_reset_progress_clicked)
	quit_button.pressed.connect(_on_quit_pressed)
	starter_tab_btn.pressed.connect(func() -> void: _switch_tab("starters"))
	cosmetics_tab_btn.pressed.connect(func() -> void: _switch_tab("cosmetics"))
	GameState.meta_progress_changed.connect(_refresh_all)
	_refresh_all()


func _process(delta: float) -> void:
	if _reset_confirm_timer > 0.0:
		_reset_confirm_timer -= delta
		if _reset_confirm_timer <= 0.0:
			_reset_confirm_timer = 0.0
			_refresh_reset_button()


func _refresh_reset_button() -> void:
	if reset_progress_button == null:
		return
	if _reset_confirm_timer > 0.0:
		reset_progress_button.text = "Click Again to Confirm Reset!"
		reset_progress_button.add_theme_color_override("font_color", Color(1.0, 0.28, 0.24, 1.0))
	else:
		reset_progress_button.text = "Reset Gold & Shop Items"
		reset_progress_button.add_theme_color_override("font_color", Color(1.0, 0.56, 0.48, 1.0))


func _switch_tab(tab_id: String) -> void:
	_active_tab = tab_id
	_refresh_shop()


func _refresh_all() -> void:
	var diff_info: Dictionary = GameState.get_difficulty_info()
	treasury_label.text = "Treasury Gold: %dg   |   Bag Size: %d Slots   |   Runs: %d   |   Difficulty: %s (%d/%d)" % [
		GameState.banked_gold,
		GameState.get_max_inventory_slots(),
		GameState.runs_completed,
		str(diff_info["name"]),
		GameState.highest_unlocked_difficulty,
		GameState.DIFFICULTY_TIERS.size(),
	]
	treasury_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0))

	var cam_txt: String = "First-Person" if GameState.first_person_camera else "Isometric"
	camera_mode_button.text = "Camera: %s (Press V in-game)" % cam_txt

	if cave_scene != null and is_instance_valid(cave_scene):
		cave_scene.refresh_hero_look()
	_refresh_hero_preview()
	_refresh_difficulty_buttons()
	_refresh_shop()


func _refresh_hero_preview() -> void:
	var preview_weapon: Dictionary = {}
	var preview_armor: Dictionary = {}
	var preview_relic: Dictionary = {}
	var extra_potions: int = 0
	var has_elixir: bool = false

	for starter in GameState.get_active_starter_entries():
		var item_id: String = str(starter["item_id"])
		var def: Dictionary = InventoryComponent.get_item_def(item_id)
		var item_type: String = str(def.get("type", ""))
		if item_type == "weapon":
			preview_weapon = def
		elif item_type == "armor":
			preview_armor = def
		elif item_type == "relic":
			preview_relic = def
		elif item_id == "health_potion":
			extra_potions += int(starter.get("qty", 1))
		elif item_id == "fury_elixir":
			has_elixir = true

	hero_preview_rect.texture = InventoryArt.get_hero_armor_preview(
		preview_weapon,
		preview_armor,
		preview_relic,
		GameState.equipped_cape,
		GameState.equipped_aura
	)

	var cape_name: String = str(GameState.get_cape_cosmetic()["name"])
	var aura_name: String = str(GameState.get_aura_cosmetic()["name"])
	var starters_txt: String = "%d Potion(s)" % (1 + extra_potions)
	if has_elixir:
		starters_txt += ", Fury Elixir"
	if not preview_weapon.is_empty():
		starters_txt += ", " + str(preview_weapon["name"])
	if not preview_armor.is_empty():
		starters_txt += ", " + str(preview_armor["name"])
	if not preview_relic.is_empty():
		starters_txt += ", " + str(preview_relic["name"])

	loadout_summary_label.text = "Cloak: %s  |  Aura: %s\nStarter Loadout: %s" % [cape_name, aura_name, starters_txt]


func _refresh_difficulty_buttons() -> void:
	for child in difficulty_box.get_children():
		child.queue_free()

	for tier_info in GameState.DIFFICULTY_TIERS:
		var t_num: int = int(tier_info["tier"])
		var t_name: String = str(tier_info["name"])
		var is_unlocked: bool = t_num <= GameState.highest_unlocked_difficulty
		var is_selected: bool = t_num == GameState.current_difficulty_tier

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 32)
		btn.disabled = not is_unlocked
		if is_unlocked:
			var prefix: String = "[SELECTED] " if is_selected else ""
			btn.text = "%sTier %d: %s" % [prefix, t_num, t_name]
			btn.add_theme_color_override("font_color", tier_info["color"])
			var chosen: int = t_num
			btn.pressed.connect(func() -> void: _on_difficulty_clicked(chosen))
		else:
			btn.text = "Tier %d: %s [LOCKED]" % [t_num, t_name]
		difficulty_box.add_child(btn)


func _refresh_shop() -> void:
	starter_tab_btn.text = "[ STARTER SHOP ]" if _active_tab == "starters" else "Starter Shop"
	cosmetics_tab_btn.text = "[ COSMETICS SHOP ]" if _active_tab == "cosmetics" else "Cosmetics Shop"

	for child in shop_list.get_children():
		child.queue_free()

	if _active_tab == "starters":
		shop_hint_label.text = "Upgrade your Backpack size & unlock permanent starter gear with accumulated gold:"
		_populate_starter_shop()
	else:
		shop_hint_label.text = "Customize your knight's Cloak, Helm Crest, Tunic & Hero Aura Glow:"
		_populate_cosmetics_shop()


func _populate_starter_shop() -> void:
	# Backpack Capacity Expansion Upgrade (+6 slots per tier: 12 -> 18 -> 24)
	var bp_btn: Button = Button.new()
	bp_btn.custom_minimum_size = Vector2(0, 52)
	bp_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	bp_btn.icon = InventoryArt.get_backpack_icon()
	var next_cost: int = GameState.get_next_backpack_cost()
	var cur_slots: int = GameState.get_max_inventory_slots()
	if next_cost < 0:
		bp_btn.text = "[MAXED ✓] Adventurer's Backpack — Inventory capacity maxed at %d slots" % cur_slots
		bp_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65, 1.0))
	else:
		var next_slots: int = cur_slots + GameState.BACKPACK_SLOTS_PER_LEVEL
		bp_btn.text = "[BUY %dg] Backpack Expansion (+%d Slots) — Expand bag %d -> %d slots" % [
			next_cost,
			GameState.BACKPACK_SLOTS_PER_LEVEL,
			cur_slots,
			next_slots,
		]
		bp_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0) if GameState.banked_gold >= next_cost else Color(0.65, 0.62, 0.62, 1.0))
	bp_btn.pressed.connect(_on_backpack_clicked)
	shop_list.add_child(bp_btn)

	for entry in GameState.STARTER_SHOP:
		var s_id: String = str(entry["id"])
		var item_id: String = str(entry["item_id"])
		var cost: int = int(entry["cost"])
		var is_owned: bool = GameState.owned_starters.has(s_id)
		var is_enabled: bool = GameState.enabled_starters.has(s_id)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 52)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.icon = InventoryArt.get_item_icon(item_id)

		if is_owned:
			var tag: String = "[ACTIVE ✓]" if is_enabled else "[DISABLED]"
			btn.text = "%s %s — %s" % [tag, str(entry["name"]), str(entry["description"])]
			btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65, 1.0) if is_enabled else Color(0.7, 0.72, 0.78, 1.0))
		else:
			btn.text = "[BUY %dg] %s — %s" % [cost, str(entry["name"]), str(entry["description"])]
			var can_afford: bool = GameState.banked_gold >= cost
			btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0) if can_afford else Color(0.65, 0.62, 0.62, 1.0))

		var chosen_id: String = s_id
		btn.pressed.connect(func() -> void: _on_starter_clicked(chosen_id))
		shop_list.add_child(btn)


func _populate_cosmetics_shop() -> void:
	var cape_hdr: Label = Label.new()
	cape_hdr.text = "— Cloaks, Tunics & Helm Crests —"
	cape_hdr.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0, 1.0))
	shop_list.add_child(cape_hdr)

	for entry in GameState.CAPE_COSMETICS:
		var c_id: String = str(entry["id"])
		var cost: int = int(entry["cost"])
		var is_owned: bool = GameState.owned_capes.has(c_id)
		var is_equipped: bool = GameState.equipped_cape == c_id

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 42)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if is_equipped:
			btn.text = "[EQUIPPED ✓] %s — %s" % [str(entry["name"]), str(entry["description"])]
			btn.add_theme_color_override("font_color", (entry["crest_color"] as Color).lerp(Color.WHITE, 0.25))
		elif is_owned:
			btn.text = "[EQUIP] %s — %s" % [str(entry["name"]), str(entry["description"])]
			btn.add_theme_color_override("font_color", Color(0.86, 0.9, 0.96, 1.0))
		else:
			btn.text = "[BUY %dg] %s — %s" % [cost, str(entry["name"]), str(entry["description"])]
			btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0) if GameState.banked_gold >= cost else Color(0.65, 0.62, 0.62, 1.0))

		var chosen_id: String = c_id
		btn.pressed.connect(func() -> void: _on_cape_clicked(chosen_id))
		shop_list.add_child(btn)

	var aura_hdr: Label = Label.new()
	aura_hdr.text = "— Hero Auras & Visor Glows —"
	aura_hdr.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0, 1.0))
	shop_list.add_child(aura_hdr)

	for entry in GameState.AURA_COSMETICS:
		var a_id: String = str(entry["id"])
		var cost: int = int(entry["cost"])
		var is_owned: bool = GameState.owned_auras.has(a_id)
		var is_equipped: bool = GameState.equipped_aura == a_id

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 42)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if is_equipped:
			btn.text = "[EQUIPPED ✓] %s — %s" % [str(entry["name"]), str(entry["description"])]
			btn.add_theme_color_override("font_color", (entry["light_color"] as Color).lerp(Color.WHITE, 0.2))
		elif is_owned:
			btn.text = "[EQUIP] %s — %s" % [str(entry["name"]), str(entry["description"])]
			btn.add_theme_color_override("font_color", Color(0.86, 0.9, 0.96, 1.0))
		else:
			btn.text = "[BUY %dg] %s — %s" % [cost, str(entry["name"]), str(entry["description"])]
			btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0) if GameState.banked_gold >= cost else Color(0.65, 0.62, 0.62, 1.0))

		var chosen_id: String = a_id
		btn.pressed.connect(func() -> void: _on_aura_clicked(chosen_id))
		shop_list.add_child(btn)


func _on_difficulty_clicked(tier: int) -> void:
	var info: Dictionary = GameState.set_difficulty(tier)
	feedback_label.text = "Difficulty set to %s — %s" % [str(info["name"]), str(info["summary"])]
	feedback_label.add_theme_color_override("font_color", info["color"])


func _on_backpack_clicked() -> void:
	var res: Dictionary = GameState.buy_backpack_upgrade()
	feedback_label.text = str(res["message"])
	feedback_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.68, 1.0) if bool(res["ok"]) else Color(1.0, 0.45, 0.4, 1.0))


func _on_camera_mode_clicked() -> void:
	var is_fp: bool = GameState.toggle_camera_mode()
	var mode_txt: String = "First-Person" if is_fp else "Isometric"
	feedback_label.text = "Camera mode set to %s (you can also press V in-game)." % mode_txt
	feedback_label.add_theme_color_override("font_color", Color(0.62, 0.92, 1.0, 1.0))


func _on_starter_clicked(starter_id: String) -> void:
	var res: Dictionary = GameState.buy_or_toggle_starter(starter_id)
	feedback_label.text = str(res["message"])
	feedback_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.68, 1.0) if bool(res["ok"]) else Color(1.0, 0.45, 0.4, 1.0))


func _on_cape_clicked(cape_id: String) -> void:
	var res: Dictionary = GameState.buy_or_equip_cape(cape_id)
	feedback_label.text = str(res["message"])
	feedback_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.68, 1.0) if bool(res["ok"]) else Color(1.0, 0.45, 0.4, 1.0))


func _on_aura_clicked(aura_id: String) -> void:
	var res: Dictionary = GameState.buy_or_equip_aura(aura_id)
	feedback_label.text = str(res["message"])
	feedback_label.add_theme_color_override("font_color", Color(0.5, 1.0, 0.68, 1.0) if bool(res["ok"]) else Color(1.0, 0.45, 0.4, 1.0))


func _on_reset_progress_clicked() -> void:
	if _reset_confirm_timer <= 0.0:
		_reset_confirm_timer = 4.5
		_refresh_reset_button()
		feedback_label.text = "WARNING: Click again within 4s to reset Treasury Gold, Backpack, Starters & Cosmetics to 0!"
		feedback_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.35, 1.0))
		return
	_reset_confirm_timer = 0.0
	GameState.reset_gold_and_shop()
	_refresh_reset_button()
	feedback_label.text = "Treasury Gold & all Shop items reset to fresh starter state (0g)!"
	feedback_label.add_theme_color_override("font_color", Color(0.55, 0.96, 1.0, 1.0))


func _on_play_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
