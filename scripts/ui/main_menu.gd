class_name MainMenu
extends Control
## Main Menu hub displaying persistent accumulated Treasury gold, difficulty selection,
## live hero cosmetic/starter preview, Starter Items Shop, and Cosmetics Shop.

@onready var cave_viewport_container: SubViewportContainer = $CaveViewportContainer
@onready var cave_scene: MenuCaveScene = $CaveViewportContainer/CaveViewport/MenuCaveScene
@onready var trophy_viewport_container: SubViewportContainer = $TrophyViewportContainer
@onready var trophy_hall_scene: MenuTrophyHallScene = $TrophyViewportContainer/TrophyViewport/MenuTrophyHallScene
@onready var scene_caption_label: Label = $SceneCaption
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
@onready var trophy_tab_btn: Button = $CenterContainer/MainPanel/MainMargin/RootVBox/BodyHBox/RightColumn/ShopTabsRow/TrophyTabButton
@onready var shop_hint_label: Label = $CenterContainer/MainPanel/MainMargin/RootVBox/BodyHBox/RightColumn/ShopHintLabel
@onready var shop_list: VBoxContainer = $CenterContainer/MainPanel/MainMargin/RootVBox/BodyHBox/RightColumn/ShopScroll/ShopList

var _active_tab: String = "starters"
var _focused_trophy_id: String = ""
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
	trophy_tab_btn.pressed.connect(func() -> void: _switch_tab("trophies"))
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
	var showing_trophies: bool = (_active_tab == "trophies")
	if cave_viewport_container:
		cave_viewport_container.visible = not showing_trophies
	if trophy_viewport_container:
		trophy_viewport_container.visible = showing_trophies
	if showing_trophies and trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		trophy_hall_scene.refresh_trophies()
		trophy_hall_scene.focus_trophy(_focused_trophy_id)
	_update_scene_caption()
	_refresh_shop()


func _update_scene_caption() -> void:
	if scene_caption_label == null:
		return
	if _active_tab == "trophies":
		scene_caption_label.text = "Hall of Trophies — %d/%d Bosses Slain  |  %d Total Kills" % [
			GameState.get_unique_bosses_slain(),
			GameState.get_total_boss_types(),
			GameState.get_total_kills(),
		]
	else:
		scene_caption_label.text = "Preparing at the Whispering Cave Mouth..."


func _refresh_all() -> void:
	var diff_info: Dictionary = GameState.get_difficulty_info()
	treasury_label.text = "Treasury Gold: %dg   |   Bag Size: %d Slots   |   Runs: %d   |   Bosses: %d/%d   |   %s" % [
		GameState.banked_gold,
		GameState.get_max_inventory_slots(),
		GameState.runs_completed,
		GameState.get_unique_bosses_slain(),
		GameState.get_total_boss_types(),
		str(diff_info["name"]),
	]
	treasury_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0))

	var cam_txt: String = "First-Person" if GameState.first_person_camera else "Isometric"
	camera_mode_button.text = "Camera: %s (Press V in-game)" % cam_txt

	if cave_scene != null and is_instance_valid(cave_scene):
		cave_scene.refresh_hero_look()
	if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		trophy_hall_scene.refresh_trophies()
	_update_scene_caption()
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
	if trophy_tab_btn:
		trophy_tab_btn.text = "[ TROPHIES ]" if _active_tab == "trophies" else "Trophies"

	for child in shop_list.get_children():
		child.queue_free()

	if _active_tab == "starters":
		shop_hint_label.text = "Upgrade your Backpack size & unlock permanent starter gear with accumulated gold:"
		_populate_starter_shop()
	elif _active_tab == "cosmetics":
		shop_hint_label.text = "Customize your knight's Cloak, Helm Crest, Tunic & Hero Aura Glow:"
		_populate_cosmetics_shop()
	else:
		shop_hint_label.text = "Hall of Trophies — Click any Boss Trophy to inspect its illuminated pedestal in 3D:"
		_populate_trophy_tab()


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


func _populate_trophy_tab() -> void:
	var summary_btn: Button = Button.new()
	summary_btn.custom_minimum_size = Vector2(0, 38)
	summary_btn.text = "[ HALL OVERVIEW ]  Bosses Claimed: %d/%d (%d Boss Kills)  |  Total Kills: %d" % [
		GameState.get_unique_bosses_slain(),
		GameState.get_total_boss_types(),
		GameState.get_boss_kills_total(),
		GameState.get_total_kills(),
	]
	summary_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45, 1.0))
	summary_btn.pressed.connect(func() -> void: _on_trophy_card_clicked(""))
	shop_list.add_child(summary_btn)

	var boss_hdr: Label = Label.new()
	boss_hdr.text = "— Boss Trophies (Click to Focus 3D Pedestal) —"
	boss_hdr.add_theme_color_override("font_color", Color(1.0, 0.84, 0.42, 1.0))
	shop_list.add_child(boss_hdr)

	for entry in GameState.TROPHY_CATALOG:
		if not bool(entry.get("is_boss", false)):
			continue
		var tid: String = str(entry["id"])
		var kills: int = GameState.get_kill_count(tid)
		var unlocked: bool = kills > 0
		var is_focused: bool = (_focused_trophy_id == tid)
		var accent: Color = entry["color"]

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 56)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.icon = InventoryArt.get_trophy_icon(tid, unlocked)

		var focus_tag: String = " [VIEWING]" if is_focused else ""
		if unlocked:
			btn.text = "[CLAIMED ★ x%d]%s %s — %s\n%s: %s" % [
				kills,
				focus_tag,
				str(entry["trophy_name"]),
				str(entry["name"]),
				str(entry["act"]),
				str(entry["description"]),
			]
			btn.add_theme_color_override("font_color", accent.lerp(Color.WHITE, 0.25))
		else:
			btn.text = "[UNCLAIMED]%s %s — %s\n%s: Defeat to ignite pedestal!" % [
				focus_tag,
				str(entry["name"]),
				str(entry["trophy_name"]),
				str(entry["act"]),
			]
			btn.add_theme_color_override("font_color", Color(0.62, 0.64, 0.72, 1.0))

		var chosen_tid: String = tid
		btn.pressed.connect(func() -> void: _on_trophy_card_clicked(chosen_tid))
		shop_list.add_child(btn)

	var foe_hdr: Label = Label.new()
	foe_hdr.text = "— Monster & Spawner Kill Tallies (Displayed on Trophy Hall Floor) —"
	foe_hdr.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0, 1.0))
	shop_list.add_child(foe_hdr)

	for entry in GameState.TROPHY_CATALOG:
		if bool(entry.get("is_boss", false)):
			continue
		var tid: String = str(entry["id"])
		var kills: int = GameState.get_kill_count(tid)
		var unlocked: bool = kills > 0
		var rank_str: String = _get_hunter_rank(kills)
		var accent: Color = entry["color"]

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 52)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.icon = InventoryArt.get_trophy_icon(tid, unlocked)
		btn.text = "[%s | %d Kills] %s — %s\n%s" % [
			rank_str,
			kills,
			str(entry["name"]),
			str(entry["trophy_name"]),
			str(entry["description"]),
		]
		btn.add_theme_color_override("font_color", accent.lerp(Color.WHITE, 0.28) if unlocked else Color(0.58, 0.60, 0.68, 1.0))
		btn.pressed.connect(func() -> void: _on_trophy_card_clicked(""))
		shop_list.add_child(btn)


func _get_hunter_rank(kills: int) -> String:
	if kills >= 50:
		return "LEGEND"
	if kills >= 25:
		return "VANQUISHER"
	if kills >= 10:
		return "SLAYER"
	if kills >= 1:
		return "HUNTER"
	return "UNPROVEN"


func _on_trophy_card_clicked(trophy_id: String) -> void:
	_focused_trophy_id = "" if (_focused_trophy_id == trophy_id and not trophy_id.is_empty()) else trophy_id
	if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		trophy_hall_scene.focus_trophy(_focused_trophy_id)
	if _focused_trophy_id.is_empty():
		feedback_label.text = "Viewing the full Hall of Trophies."
		feedback_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45, 1.0))
	else:
		var def: Dictionary = GameState.get_trophy_def(_focused_trophy_id)
		var kills: int = GameState.get_kill_count(_focused_trophy_id)
		feedback_label.text = "Inspecting %s (%s) — Slain %d time(s)." % [
			str(def.get("trophy_name", "Trophy")),
			str(def.get("name", "")),
			kills,
		]
		feedback_label.add_theme_color_override("font_color", (def.get("color", Color.GOLD) as Color).lerp(Color.WHITE, 0.25))
	_refresh_shop()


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
