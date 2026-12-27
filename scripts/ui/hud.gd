class_name HUD
extends CanvasLayer
## Displays player stats, armor defense, 8-room progress, difficulty tier badge,
## boss HP bar, interactive inventory with live visual armor preview, pause menu,
## and post-run difficulty tier selection.

@onready var hp_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/HpBar
@onready var hp_label: Label = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/HpLabel
@onready var xp_label: Label = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/XpLabel
@onready var xp_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/XpBar
@onready var dash_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/DashBar
@onready var ranged_label: Label = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/RangedLabel
@onready var ranged_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/RangedBar
@onready var loot_summary_label: Label = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/LootSummaryLabel
@onready var buff_label: Label = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/BuffLabel
@onready var event_label: Label = $EventMargin/EventLabel

@onready var zone_label: Label = $TopCenterContainer/TopVBox/ZonePanel/ZoneVBox/ZoneLabel
@onready var objective_label: Label = $TopCenterContainer/TopVBox/ZonePanel/ZoneVBox/ObjectiveLabel
@onready var boss_panel: PanelContainer = $TopCenterContainer/TopVBox/BossPanel
@onready var boss_name_label: Label = $TopCenterContainer/TopVBox/BossPanel/BossVBox/BossNameLabel
@onready var boss_hp_bar: ProgressBar = $TopCenterContainer/TopVBox/BossPanel/BossVBox/BossHpBar

@onready var banner_container: CenterContainer = $BannerContainer
@onready var banner_label: Label = $BannerContainer/BannerPanel/BannerLabel

@onready var level_up_overlay: CenterContainer = $LevelUpOverlay
@onready var level_up_title: Label = $LevelUpOverlay/LevelUpPanel/LevelUpVBox/TitleLabel
@onready var choice_btn_1: Button = $LevelUpOverlay/LevelUpPanel/LevelUpVBox/ChoiceButton1
@onready var choice_btn_2: Button = $LevelUpOverlay/LevelUpPanel/LevelUpVBox/ChoiceButton2
@onready var choice_btn_3: Button = $LevelUpOverlay/LevelUpPanel/LevelUpVBox/ChoiceButton3

@onready var inventory_overlay: CenterContainer = $InventoryOverlay
@onready var inv_stats_label: Label = $InventoryOverlay/InventoryPanel/InventoryVBox/InvStatsLabel
@onready var hero_preview_rect: TextureRect = $InventoryOverlay/InventoryPanel/InventoryVBox/EquipmentRow/PreviewVBox/HeroPreviewRect
@onready var preview_caption_label: Label = $InventoryOverlay/InventoryPanel/InventoryVBox/EquipmentRow/PreviewVBox/PreviewCaptionLabel
@onready var weapon_icon_rect: TextureRect = $InventoryOverlay/InventoryPanel/InventoryVBox/EquipmentRow/SlotsVBox/WeaponSlotRow/WeaponIconRect
@onready var equipped_weapon_label: Label = $InventoryOverlay/InventoryPanel/InventoryVBox/EquipmentRow/SlotsVBox/WeaponSlotRow/EquippedWeaponLabel
@onready var armor_icon_rect: TextureRect = $InventoryOverlay/InventoryPanel/InventoryVBox/EquipmentRow/SlotsVBox/ArmorSlotRow/ArmorIconRect
@onready var equipped_armor_label: Label = $InventoryOverlay/InventoryPanel/InventoryVBox/EquipmentRow/SlotsVBox/ArmorSlotRow/EquippedArmorLabel
@onready var relic_icon_rect: TextureRect = $InventoryOverlay/InventoryPanel/InventoryVBox/EquipmentRow/SlotsVBox/RelicSlotRow/RelicIconRect
@onready var equipped_relic_label: Label = $InventoryOverlay/InventoryPanel/InventoryVBox/EquipmentRow/SlotsVBox/RelicSlotRow/EquippedRelicLabel
@onready var bag_list: VBoxContainer = $InventoryOverlay/InventoryPanel/InventoryVBox/BagScroll/BagList
@onready var close_inv_button: Button = $InventoryOverlay/InventoryPanel/InventoryVBox/CloseInvButton

@onready var pause_overlay: CenterContainer = $PauseOverlay
@onready var pause_status_label: Label = $PauseOverlay/PausePanel/PauseVBox/PauseStatusLabel
@onready var resume_button: Button = $PauseOverlay/PausePanel/PauseVBox/ResumeButton
@onready var pause_inventory_button: Button = $PauseOverlay/PausePanel/PauseVBox/PauseInventoryButton
@onready var pause_difficulty_button: Button = $PauseOverlay/PausePanel/PauseVBox/PauseDifficultyButton
@onready var pause_restart_button: Button = $PauseOverlay/PausePanel/PauseVBox/PauseRestartButton
@onready var quit_button: Button = $PauseOverlay/PausePanel/PauseVBox/QuitButton

@onready var difficulty_overlay: CenterContainer = $DifficultyOverlay
@onready var diff_title_label: Label = $DifficultyOverlay/DifficultyPanel/DifficultyVBox/DiffTitleLabel
@onready var diff_subtitle_label: Label = $DifficultyOverlay/DifficultyPanel/DifficultyVBox/DiffSubtitleLabel
@onready var keep_gear_check: CheckBox = $DifficultyOverlay/DifficultyPanel/DifficultyVBox/KeepGearCheck
@onready var diff_buttons_vbox: VBoxContainer = $DifficultyOverlay/DifficultyPanel/DifficultyVBox/DiffButtonsVBox
@onready var diff_cancel_button: Button = $DifficultyOverlay/DifficultyPanel/DifficultyVBox/DiffCancelButton

@onready var game_over_overlay: CenterContainer = $GameOverOverlay
@onready var restart_button: Button = $GameOverOverlay/GameOverPanel/GameOverVBox/RestartButton

var _local_peer_id: int = 1
var _current_choices: Array = []
var _last_inv_snapshot: Dictionary = {}
var _banner_timer: float = 0.0
var _last_boss_phase: int = 1
var _last_hp: int = 100
var _last_max_hp: int = 100


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	level_up_overlay.visible = false
	inventory_overlay.visible = false
	pause_overlay.visible = false
	difficulty_overlay.visible = false
	game_over_overlay.visible = false
	boss_panel.visible = false
	banner_container.visible = false
	buff_label.visible = false

	choice_btn_1.pressed.connect(func() -> void: _select_choice(0))
	choice_btn_2.pressed.connect(func() -> void: _select_choice(1))
	choice_btn_3.pressed.connect(func() -> void: _select_choice(2))
	close_inv_button.pressed.connect(_close_inventory)
	resume_button.pressed.connect(_close_pause_menu)
	pause_inventory_button.pressed.connect(_open_inventory_from_pause)
	pause_difficulty_button.pressed.connect(_open_difficulty_from_pause)
	pause_restart_button.pressed.connect(_on_restart_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	diff_cancel_button.pressed.connect(_close_difficulty_menu)
	restart_button.pressed.connect(_on_restart_pressed)

	GameState.player_health_changed.connect(_on_player_health_changed)
	GameState.player_xp_changed.connect(_on_player_xp_changed)
	GameState.player_leveled_up.connect(_on_player_leveled_up)
	GameState.player_element_changed.connect(_on_player_element_changed)
	GameState.player_inventory_changed.connect(_on_player_inventory_changed)
	GameState.player_died.connect(_on_player_died)
	GameState.combat_event.connect(_on_combat_event)
	GameState.zone_changed.connect(_on_zone_changed)
	GameState.enemies_remaining_changed.connect(_on_enemies_remaining_changed)
	GameState.room_cleared.connect(_on_room_cleared)
	GameState.boss_health_changed.connect(_on_boss_health_changed)
	GameState.victory_reached.connect(_on_victory_reached)
	GameState.difficulty_select_requested.connect(_on_difficulty_select_requested)

	var player: Player = _get_local_player()
	if player:
		if player.health:
			_on_player_health_changed(player.peer_id, player.health.current_health, player.health.max_health)
		if player.progression:
			_on_player_xp_changed(player.peer_id, player.progression.current_xp, player.progression.xp_to_next, player.progression.level)
			var spell: Dictionary = player.progression.get_active_spell_info()
			_on_player_element_changed(player.peer_id, str(spell["id"]), str(spell["label"]), spell["color"])
		if player.inventory:
			_on_player_inventory_changed(player.peer_id, player.inventory.get_snapshot())


func _process(delta: float) -> void:
	var player: Player = _get_local_player()
	if player:
		dash_bar.value = player.get_dash_ready_ratio() * 100.0
		ranged_bar.value = player.get_ranged_ready_ratio() * 100.0
		var fury_left: float = player.get_fury_time_left()
		if fury_left > 0.0:
			buff_label.visible = true
			buff_label.text = "Fury Elixir: %.1fs (+45%% DMG)" % fury_left
			buff_label.add_theme_color_override("font_color", Color(1.0, 0.65, 0.2, 1.0))
		else:
			buff_label.visible = false

	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			banner_container.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if level_up_overlay.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_1:
				_select_choice(0)
			elif event.keycode == KEY_2:
				_select_choice(1)
			elif event.keycode == KEY_3:
				_select_choice(2)
		return

	if game_over_overlay.visible:
		if event.is_action_pressed("restart_level"):
			_on_restart_pressed()
			get_viewport().set_input_as_handled()
		return

	if difficulty_overlay.visible:
		if event.is_action_pressed("pause_game"):
			_close_difficulty_menu()
			get_viewport().set_input_as_handled()
		return

	if pause_overlay.visible and event.is_action_pressed("restart_level"):
		_on_restart_pressed()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_inventory"):
		if inventory_overlay.visible:
			_close_inventory()
		else:
			pause_overlay.visible = false
			_open_inventory()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("pause_game"):
		if inventory_overlay.visible:
			_close_inventory()
		elif pause_overlay.visible:
			_close_pause_menu()
		else:
			_open_pause_menu()
		get_viewport().set_input_as_handled()


func _open_pause_menu() -> void:
	var player: Player = _get_local_player()
	var lvl: int = player.progression.level if (player and player.progression) else 1
	var gold_amt: int = int(_last_inv_snapshot.get("gold", 0))
	var z_name: String = GameState.current_zone_name if not GameState.current_zone_name.is_empty() else "Hall of Awakening"
	var diff_name: String = str(GameState.get_difficulty_info()["name"])
	pause_status_label.text = "Room %d/8: %s [%s]  |  Lv %d  |  %dg" % [GameState.current_level_index, z_name, diff_name, lvl, gold_amt]
	pause_difficulty_button.text = "Difficulty: %s (Unlocked: %d/4)" % [diff_name, GameState.highest_unlocked_difficulty]
	pause_overlay.visible = true
	get_tree().paused = true


func _close_pause_menu() -> void:
	pause_overlay.visible = false
	if not level_up_overlay.visible and not inventory_overlay.visible and not difficulty_overlay.visible:
		get_tree().paused = false


func _open_inventory_from_pause() -> void:
	pause_overlay.visible = false
	_open_inventory()


func _open_difficulty_from_pause() -> void:
	pause_overlay.visible = false
	_open_difficulty_menu(0, false)


func _on_difficulty_select_requested(newly_unlocked_tier: int, can_continue_gear: bool) -> void:
	_open_difficulty_menu(newly_unlocked_tier, can_continue_gear)


func _open_difficulty_menu(newly_unlocked_tier: int, can_continue_gear: bool) -> void:
	inventory_overlay.visible = false
	pause_overlay.visible = false

	if newly_unlocked_tier > 0:
		var unlocked_name: String = str(GameState.get_difficulty_info(newly_unlocked_tier)["name"]).to_upper()
		diff_title_label.text = "RUN COMPLETE! %s DIFFICULTY UNLOCKED!" % unlocked_name
		diff_subtitle_label.text = "Choose your difficulty tier for the next 8-room run:"
	elif can_continue_gear:
		diff_title_label.text = "RUN COMPLETE — CHOOSE NEXT DIFFICULTY"
		diff_subtitle_label.text = "Pick any unlocked Difficulty Tier for your next 8-room run:"
	else:
		diff_title_label.text = "DIFFICULTY TIERS (%d / %d Unlocked)" % [GameState.highest_unlocked_difficulty, GameState.DIFFICULTY_TIERS.size()]
		diff_subtitle_label.text = "Beat an 8-room run to unlock the next Difficulty Tier (starts a fresh run):"

	keep_gear_check.visible = can_continue_gear
	keep_gear_check.button_pressed = can_continue_gear

	for child in diff_buttons_vbox.get_children():
		child.queue_free()

	for tier_info in GameState.DIFFICULTY_TIERS:
		var t_num: int = int(tier_info["tier"])
		var t_name: String = str(tier_info["name"])
		var t_col: Color = tier_info["color"]
		var is_unlocked: bool = t_num <= GameState.highest_unlocked_difficulty

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 44)
		btn.disabled = not is_unlocked

		if is_unlocked:
			var badge: String = ""
			if t_num == newly_unlocked_tier:
				badge = " [NEW!]"
			elif t_num == GameState.current_difficulty_tier:
				badge = " [CURRENT]"
			btn.text = "Tier %d: %s%s — %s" % [t_num, t_name, badge, str(tier_info["summary"])]
			btn.add_theme_color_override("font_color", t_col)
			var chosen_tier: int = t_num
			var allow_keep: bool = can_continue_gear
			btn.pressed.connect(func() -> void: _select_difficulty_tier(chosen_tier, allow_keep))
		else:
			var prev_name: String = str(GameState.get_difficulty_info(t_num - 1)["name"])
			btn.text = "Tier %d: %s [LOCKED] — Complete %s to unlock" % [t_num, t_name, prev_name]

		diff_buttons_vbox.add_child(btn)

	difficulty_overlay.visible = true
	get_tree().paused = true


func _select_difficulty_tier(tier: int, allow_keep: bool) -> void:
	var keep_gear: bool = allow_keep and keep_gear_check.button_pressed
	difficulty_overlay.visible = false
	get_tree().paused = false
	GameState.choose_next_difficulty(tier, keep_gear)


func _close_difficulty_menu() -> void:
	difficulty_overlay.visible = false
	if not level_up_overlay.visible and not inventory_overlay.visible and not pause_overlay.visible:
		get_tree().paused = false


func _open_inventory() -> void:
	var player: Player = _get_local_player()
	if player and player.inventory:
		_last_inv_snapshot = player.inventory.get_snapshot()
	_refresh_inventory_panel()
	inventory_overlay.visible = true
	get_tree().paused = true


func _close_inventory() -> void:
	inventory_overlay.visible = false
	if not level_up_overlay.visible and not pause_overlay.visible and not difficulty_overlay.visible:
		get_tree().paused = false


func _refresh_inventory_panel() -> void:
	var player: Player = _get_local_player()
	var gold_amt: int = int(_last_inv_snapshot.get("gold", 0))
	if player:
		inv_stats_label.text = "Gold: %dg  |  Sword: %d  |  Spell: %d  |  Def: %d  |  Speed: %.1f" % [
			gold_amt,
			player.get_effective_melee_damage(),
			player.get_effective_ranged_damage(),
			player.get_effective_defense(),
			player.get_effective_move_speed(),
		]
	else:
		inv_stats_label.text = "Gold: %dg" % gold_amt

	var weapon: Dictionary = _last_inv_snapshot.get("weapon", {})
	var armor: Dictionary = _last_inv_snapshot.get("armor", {})
	var relic: Dictionary = _last_inv_snapshot.get("relic", {})

	# Live visual preview of the hero wearing equipped Armor + Weapon + Relic!
	hero_preview_rect.texture = InventoryArt.get_hero_armor_preview(weapon, armor, relic)
	if armor.is_empty():
		preview_caption_label.text = "Unarmored (0 DEF)"
		preview_caption_label.add_theme_color_override("font_color", Color(0.75, 0.78, 0.84, 1.0))
	else:
		var a_def: Dictionary = InventoryComponent.get_item_def(str(armor["id"]))
		preview_caption_label.text = "%s (%d DEF)" % [str(armor["name"]), int(a_def.get("defense_bonus", 0))]
		preview_caption_label.add_theme_color_override("font_color", InventoryComponent.get_rarity_color(str(armor["rarity"])))

	_update_equipped_slot_ui(weapon_icon_rect, equipped_weapon_label, "Weapon", weapon)
	_update_equipped_slot_ui(armor_icon_rect, equipped_armor_label, "Armor", armor)
	_update_equipped_slot_ui(relic_icon_rect, equipped_relic_label, "Relic", relic)

	for child in bag_list.get_children():
		child.queue_free()

	var bag: Array = _last_inv_snapshot.get("bag", [])
	if bag.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "Bag is empty — defeat enemies or open the Boss Reward Chest for armor & loot!"
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bag_list.add_child(empty_lbl)
		return

	for i in range(bag.size()):
		var entry: Dictionary = bag[i]
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 48)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.icon = InventoryArt.get_item_icon(str(entry["id"]))
		var action_tag: String = "USE" if str(entry["type"]) == "consumable" else "EQUIP"
		var qty_str: String = " x%d" % int(entry["qty"]) if int(entry["qty"]) > 1 else ""
		var rarity_str: String = str(entry["rarity"]).to_upper()
		btn.text = "[%s] %s%s (%s) — %s" % [
			action_tag,
			str(entry["name"]),
			qty_str,
			rarity_str,
			str(entry["description"]),
		]
		btn.add_theme_color_override("font_color", InventoryComponent.get_rarity_color(str(entry["rarity"])))
		var idx: int = i
		btn.pressed.connect(func() -> void: _on_bag_item_clicked(idx))
		bag_list.add_child(btn)


func _update_equipped_slot_ui(icon_rect: TextureRect, label: Label, slot_name: String, entry: Dictionary) -> void:
	if entry.is_empty():
		icon_rect.texture = null
		label.text = "%s: None (Loot %s to equip)" % [slot_name, slot_name.to_lower()]
		label.add_theme_color_override("font_color", Color(0.72, 0.75, 0.8, 1.0))
	else:
		icon_rect.texture = InventoryArt.get_item_icon(str(entry["id"]))
		label.text = "%s: %s [%s]\n%s" % [
			slot_name,
			str(entry["name"]),
			str(entry["rarity"]).to_upper(),
			str(entry["description"]),
		]
		label.add_theme_color_override("font_color", InventoryComponent.get_rarity_color(str(entry["rarity"])))


func _on_bag_item_clicked(bag_index: int) -> void:
	var player: Player = _get_local_player()
	if player:
		player.use_or_equip_bag_item(bag_index)
		if player.inventory:
			_last_inv_snapshot = player.inventory.get_snapshot()
	_refresh_inventory_panel()


func _show_banner(text: String, color: Color = Color.WHITE, duration: float = 2.6) -> void:
	banner_label.text = text
	banner_label.add_theme_color_override("font_color", color)
	banner_container.visible = true
	_banner_timer = duration


func _get_local_player() -> Player:
	if GameState.players.has(_local_peer_id):
		var node = GameState.players[_local_peer_id]
		if is_instance_valid(node) and node is Player:
			return node as Player
	return null


func _refresh_hp_label() -> void:
	var player: Player = _get_local_player()
	var def_val: int = player.get_effective_defense() if player else 0
	hp_label.text = "HP: %d / %d  |  DEF: %d" % [_last_hp, _last_max_hp, def_val]


func _on_player_health_changed(peer_id: int, current: int, max_hp: int) -> void:
	if peer_id != _local_peer_id:
		return
	_last_hp = current
	_last_max_hp = max_hp
	hp_bar.max_value = max_hp
	hp_bar.value = current
	_refresh_hp_label()


func _on_player_xp_changed(peer_id: int, current_xp: int, xp_to_next: int, level: int) -> void:
	if peer_id != _local_peer_id:
		return
	xp_bar.max_value = xp_to_next
	xp_bar.value = current_xp
	xp_label.text = "Lv %d  |  XP: %d / %d" % [level, current_xp, xp_to_next]


func _on_player_element_changed(peer_id: int, _element_id: String, label: String, color: Color) -> void:
	if peer_id != _local_peer_id:
		return
	ranged_label.text = "Spell: %s (RMB / Q swap)" % label
	ranged_label.add_theme_color_override("font_color", color.lerp(Color.WHITE, 0.25))


func _on_player_inventory_changed(peer_id: int, snapshot: Dictionary) -> void:
	if peer_id != _local_peer_id:
		return
	_last_inv_snapshot = snapshot
	loot_summary_label.text = "Gold: %dg  |  Potions (H): %d  |  Bag (I): %d/%d" % [
		int(snapshot.get("gold", 0)),
		int(snapshot.get("potions", 0)),
		int(snapshot.get("bag_count", 0)),
		int(snapshot.get("max_slots", 14)),
	]
	loot_summary_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45, 1.0))
	_refresh_hp_label()
	if inventory_overlay.visible:
		_refresh_inventory_panel()


func _on_player_leveled_up(peer_id: int, _new_level: int) -> void:
	if peer_id != _local_peer_id:
		return
	inventory_overlay.visible = false
	pause_overlay.visible = false
	_open_level_up_menu()


func _on_player_died(peer_id: int) -> void:
	if peer_id != _local_peer_id:
		return
	level_up_overlay.visible = false
	inventory_overlay.visible = false
	pause_overlay.visible = false
	difficulty_overlay.visible = false
	game_over_overlay.visible = true


func _on_zone_changed(zone_index: int, total_zones: int, zone_name: String, enemies_remaining: int) -> void:
	var diff_info: Dictionary = GameState.get_difficulty_info()
	var diff_name: String = str(diff_info["name"]).to_upper()
	zone_label.text = "ROOM %d / %d — %s  [%s]" % [zone_index, total_zones, zone_name.to_upper(), diff_name]
	zone_label.add_theme_color_override("font_color", (diff_info["color"] as Color).lerp(Color.WHITE, 0.35))
	objective_label.text = "Enemies Remaining: %d" % enemies_remaining
	objective_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.65, 1.0))
	_last_boss_phase = 1
	var banner_col: Color = Color(1.0, 0.45, 0.25, 1.0) if zone_index == total_zones else Color(0.65, 0.92, 1.0, 1.0)
	_show_banner("ROOM %d/%d: %s" % [zone_index, total_zones, zone_name.to_upper()], banner_col, 2.4)


func _on_enemies_remaining_changed(remaining: int, total: int) -> void:
	if remaining > 0:
		objective_label.text = "Enemies Remaining: %d / %d" % [remaining, total]
		objective_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.65, 1.0))


func _on_room_cleared(_zone_index: int, _zone_name: String, next_zone_name: String) -> void:
	objective_label.text = "NORTH GATE OPEN — Enter %s" % next_zone_name
	objective_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.72, 1.0))
	_show_banner("ROOM CLEARED! NORTH GATE OPEN", Color(0.45, 1.0, 0.75, 1.0), 3.0)


func _on_boss_health_changed(boss_name: String, current: int, max_hp: int, phase: int, is_visible: bool) -> void:
	boss_panel.visible = is_visible
	if not is_visible:
		return
	var phase_suffix: String = "PHASE 2 — ENRAGED" if phase >= 2 else "PHASE 1"
	boss_name_label.text = "%s — %s (%d / %d)" % [boss_name.to_upper(), phase_suffix, current, max_hp]
	boss_hp_bar.max_value = maxi(1, max_hp)
	boss_hp_bar.value = current
	if phase >= 2 and _last_boss_phase < 2:
		_last_boss_phase = phase
		_show_banner("PHASE 2 — THE PILLARS ARE SHIFTING!", Color(1.0, 0.35, 0.15, 1.0), 3.2)


func _on_victory_reached(zones_cleared: int) -> void:
	_show_banner("RUN COMPLETE! %d ROOMS CLEARED — OPEN THE REWARD CHEST!" % zones_cleared, Color(1.0, 0.88, 0.35, 1.0), 4.2)


func _open_level_up_menu() -> void:
	var player: Player = _get_local_player()
	if player == null or player.progression == null:
		return
	if player.progression.pending_level_ups <= 0:
		level_up_overlay.visible = false
		get_tree().paused = false
		return

	_current_choices = player.progression.get_upgrade_choices()
	level_up_title.text = "LEVEL %d — CHOOSE AN UPGRADE" % player.progression.level

	var buttons: Array = [choice_btn_1, choice_btn_2, choice_btn_3]
	for i in range(mini(buttons.size(), _current_choices.size())):
		var choice: Dictionary = _current_choices[i]
		var btn: Button = buttons[i]
		btn.text = "[%d] %s — %s" % [i + 1, choice["title"], choice["description"]]

	level_up_overlay.visible = true
	get_tree().paused = true


func _select_choice(index: int) -> void:
	if index < 0 or index >= _current_choices.size():
		return
	var player: Player = _get_local_player()
	if player:
		player.apply_upgrade(_current_choices[index])

	if player and player.progression and player.progression.pending_level_ups > 0:
		_open_level_up_menu()
	else:
		level_up_overlay.visible = false
		get_tree().paused = false


func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().quit()


func _on_combat_event(message: String) -> void:
	event_label.text = message
