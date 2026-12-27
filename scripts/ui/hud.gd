class_name HUD
extends CanvasLayer
## Displays player stats, loot summary, zone progression, boss HP bar,
## event banners, level-up modal, interactive inventory overlay, and game-over screen.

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
@onready var equipped_weapon_label: Label = $InventoryOverlay/InventoryPanel/InventoryVBox/EquippedWeaponLabel
@onready var equipped_relic_label: Label = $InventoryOverlay/InventoryPanel/InventoryVBox/EquippedRelicLabel
@onready var bag_list: VBoxContainer = $InventoryOverlay/InventoryPanel/InventoryVBox/BagScroll/BagList
@onready var close_inv_button: Button = $InventoryOverlay/InventoryPanel/InventoryVBox/CloseInvButton

@onready var pause_overlay: CenterContainer = $PauseOverlay
@onready var pause_status_label: Label = $PauseOverlay/PausePanel/PauseVBox/PauseStatusLabel
@onready var resume_button: Button = $PauseOverlay/PausePanel/PauseVBox/ResumeButton
@onready var pause_inventory_button: Button = $PauseOverlay/PausePanel/PauseVBox/PauseInventoryButton
@onready var pause_restart_button: Button = $PauseOverlay/PausePanel/PauseVBox/PauseRestartButton
@onready var quit_button: Button = $PauseOverlay/PausePanel/PauseVBox/QuitButton

@onready var game_over_overlay: CenterContainer = $GameOverOverlay
@onready var restart_button: Button = $GameOverOverlay/GameOverPanel/GameOverVBox/RestartButton

var _local_peer_id: int = 1
var _current_choices: Array = []
var _last_inv_snapshot: Dictionary = {}
var _banner_timer: float = 0.0
var _last_boss_phase: int = 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	level_up_overlay.visible = false
	inventory_overlay.visible = false
	pause_overlay.visible = false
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
	pause_restart_button.pressed.connect(_on_restart_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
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
	pause_status_label.text = "Zone %d: %s  |  Lv %d  |  %dg" % [GameState.current_level_index, z_name, lvl, gold_amt]
	pause_overlay.visible = true
	get_tree().paused = true


func _close_pause_menu() -> void:
	pause_overlay.visible = false
	if not level_up_overlay.visible and not inventory_overlay.visible:
		get_tree().paused = false


func _open_inventory_from_pause() -> void:
	pause_overlay.visible = false
	_open_inventory()


func _open_inventory() -> void:
	var player: Player = _get_local_player()
	if player and player.inventory:
		_last_inv_snapshot = player.inventory.get_snapshot()
	_refresh_inventory_panel()
	inventory_overlay.visible = true
	get_tree().paused = true


func _close_inventory() -> void:
	inventory_overlay.visible = false
	if not level_up_overlay.visible and not pause_overlay.visible:
		get_tree().paused = false


func _refresh_inventory_panel() -> void:
	var player: Player = _get_local_player()
	var gold_amt: int = int(_last_inv_snapshot.get("gold", 0))
	if player:
		inv_stats_label.text = "Gold: %dg  |  Sword: %d dmg  |  Spell: %d dmg  |  Speed: %.1f" % [
			gold_amt,
			player.get_effective_melee_damage(),
			player.get_effective_ranged_damage(),
			player.get_effective_move_speed(),
		]
	else:
		inv_stats_label.text = "Gold: %dg" % gold_amt

	var weapon: Dictionary = _last_inv_snapshot.get("weapon", {})
	if weapon.is_empty():
		equipped_weapon_label.text = "Weapon Slot: None (Loot weapons to equip)"
		equipped_weapon_label.add_theme_color_override("font_color", Color(0.75, 0.78, 0.82, 1.0))
	else:
		equipped_weapon_label.text = "Weapon: %s [%s] — %s" % [
			str(weapon["name"]),
			str(weapon["rarity"]).to_upper(),
			str(weapon["description"]),
		]
		equipped_weapon_label.add_theme_color_override("font_color", InventoryComponent.get_rarity_color(str(weapon["rarity"])))

	var relic: Dictionary = _last_inv_snapshot.get("relic", {})
	if relic.is_empty():
		equipped_relic_label.text = "Relic Slot: None (Loot relics to equip)"
		equipped_relic_label.add_theme_color_override("font_color", Color(0.75, 0.78, 0.82, 1.0))
	else:
		equipped_relic_label.text = "Relic: %s [%s] — %s" % [
			str(relic["name"]),
			str(relic["rarity"]).to_upper(),
			str(relic["description"]),
		]
		equipped_relic_label.add_theme_color_override("font_color", InventoryComponent.get_rarity_color(str(relic["rarity"])))

	for child in bag_list.get_children():
		child.queue_free()

	var bag: Array = _last_inv_snapshot.get("bag", [])
	if bag.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "Bag is empty — defeat enemies or open the Boss Reward Chest for loot!"
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bag_list.add_child(empty_lbl)
		return

	for i in range(bag.size()):
		var entry: Dictionary = bag[i]
		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 36)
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


func _on_player_health_changed(peer_id: int, current: int, max_hp: int) -> void:
	if peer_id != _local_peer_id:
		return
	hp_bar.max_value = max_hp
	hp_bar.value = current
	hp_label.text = "HP: %d / %d" % [current, max_hp]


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
		int(snapshot.get("max_slots", 12)),
	]
	loot_summary_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45, 1.0))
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
	game_over_overlay.visible = true


func _on_zone_changed(zone_index: int, total_zones: int, zone_name: String, enemies_remaining: int) -> void:
	zone_label.text = "ZONE %d / %d — %s" % [zone_index, total_zones, zone_name.to_upper()]
	objective_label.text = "Enemies Remaining: %d" % enemies_remaining
	objective_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.65, 1.0))
	_last_boss_phase = 1
	var banner_col: Color = Color(1.0, 0.45, 0.25, 1.0) if zone_index == total_zones else Color(0.65, 0.92, 1.0, 1.0)
	_show_banner("ZONE %d: %s" % [zone_index, zone_name.to_upper()], banner_col, 2.4)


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
	_show_banner("VICTORY! %d ZONES CLEARED — OPEN THE REWARD CHEST!" % zones_cleared, Color(1.0, 0.88, 0.35, 1.0), 4.2)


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
