class_name HUD
extends CanvasLayer
## Displays player stats, First-Person crosshair, 8-room progress, boss HP bar,
## Minecraft-style rarity-bordered box inventory with hover popup tooltips,
## pause menu (with camera toggle), and post-run difficulty tier selector.

@onready var crosshair_container: CenterContainer = $CrosshairContainer
@onready var stats_margin: MarginContainer = $MarginContainer
@onready var top_center_container: MarginContainer = $TopCenterContainer
@onready var controls_margin: MarginContainer = $ControlsMargin
@onready var event_margin: MarginContainer = $EventMargin
@onready var hp_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/HpBar
@onready var hp_label: Label = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/HpLabel
@onready var xp_label: Label = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/XpLabel
@onready var xp_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/XpBar
@onready var dash_label: Label = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/DashLabel
@onready var dash_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/DashBar
@onready var mana_label: Label = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/ManaLabel
@onready var mana_bar: ProgressBar = $MarginContainer/VBoxContainer/StatsPanel/StatsVBox/ManaBar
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
@onready var inventory_vbox: VBoxContainer = $InventoryOverlay/InventoryPanel/InvMargin/InventoryVBox
@onready var inv_stats_label: Label = $InventoryOverlay/InventoryPanel/InvMargin/InventoryVBox/InvStatsLabel
@onready var hero_preview_rect: TextureRect = $InventoryOverlay/InventoryPanel/InvMargin/InventoryVBox/EquipmentRow/PreviewVBox/HeroPreviewRect
@onready var preview_caption_label: Label = $InventoryOverlay/InventoryPanel/InvMargin/InventoryVBox/EquipmentRow/PreviewVBox/PreviewCaptionLabel
@onready var equipped_header: Label = $InventoryOverlay/InventoryPanel/InvMargin/InventoryVBox/EquipmentRow/EquippedVBox/EquippedHeader
@onready var equipped_grid: GridContainer = $InventoryOverlay/InventoryPanel/InvMargin/InventoryVBox/EquipmentRow/EquippedVBox/EquippedGrid
@onready var bag_header_label: Label = $InventoryOverlay/InventoryPanel/InvMargin/InventoryVBox/BagHeaderLabel
@onready var bag_grid: GridContainer = $InventoryOverlay/InventoryPanel/InvMargin/InventoryVBox/BagCenter/BagGrid
@onready var close_inv_button: Button = $InventoryOverlay/InventoryPanel/InvMargin/InventoryVBox/CloseInvButton

@onready var merchant_overlay: CenterContainer = $MerchantOverlay
@onready var merchant_title_label: Label = $MerchantOverlay/MerchantPanel/MerchMargin/MerchantVBox/MerchantTitleLabel
@onready var merchant_stats_label: Label = $MerchantOverlay/MerchantPanel/MerchMargin/MerchantVBox/MerchantStatsLabel
@onready var merchant_buy_tab_btn: Button = $MerchantOverlay/MerchantPanel/MerchMargin/MerchantVBox/MerchantTabsRow/MerchantBuyTabButton
@onready var merchant_sell_tab_btn: Button = $MerchantOverlay/MerchantPanel/MerchMargin/MerchantVBox/MerchantTabsRow/MerchantSellTabButton
@onready var merchant_hint_label: Label = $MerchantOverlay/MerchantPanel/MerchMargin/MerchantVBox/MerchantHintLabel
@onready var merchant_buy_scroll: ScrollContainer = $MerchantOverlay/MerchantPanel/MerchMargin/MerchantVBox/MerchantBuyScroll
@onready var merchant_buy_list: VBoxContainer = $MerchantOverlay/MerchantPanel/MerchMargin/MerchantVBox/MerchantBuyScroll/MerchantBuyList
@onready var merchant_bag_center: CenterContainer = $MerchantOverlay/MerchantPanel/MerchMargin/MerchantVBox/MerchantBagCenter
@onready var merchant_bag_grid: GridContainer = $MerchantOverlay/MerchantPanel/MerchMargin/MerchantVBox/MerchantBagCenter/MerchantBagGrid
@onready var merchant_feedback_label: Label = $MerchantOverlay/MerchantPanel/MerchMargin/MerchantVBox/MerchantFeedbackLabel
@onready var sell_all_gear_button: Button = $MerchantOverlay/MerchantPanel/MerchMargin/MerchantVBox/MerchantButtonsRow/SellAllGearButton
@onready var close_merchant_button: Button = $MerchantOverlay/MerchantPanel/MerchMargin/MerchantVBox/MerchantButtonsRow/CloseMerchantButton

@onready var tooltip_panel: PanelContainer = $ItemTooltipPanel
@onready var tooltip_name_label: Label = $ItemTooltipPanel/TooltipMargin/TooltipVBox/TooltipNameLabel
@onready var tooltip_rarity_label: Label = $ItemTooltipPanel/TooltipMargin/TooltipVBox/TooltipRarityLabel
@onready var tooltip_desc_label: Label = $ItemTooltipPanel/TooltipMargin/TooltipVBox/TooltipDescLabel
@onready var tooltip_hint_label: Label = $ItemTooltipPanel/TooltipMargin/TooltipVBox/TooltipHintLabel

@onready var pause_overlay: CenterContainer = $PauseOverlay
@onready var pause_vbox: VBoxContainer = $PauseOverlay/PausePanel/PauseVBox
@onready var pause_status_label: Label = $PauseOverlay/PausePanel/PauseVBox/PauseStatusLabel
@onready var resume_button: Button = $PauseOverlay/PausePanel/PauseVBox/ResumeButton
@onready var pause_inventory_button: Button = $PauseOverlay/PausePanel/PauseVBox/PauseInventoryButton
@onready var pause_camera_button: Button = $PauseOverlay/PausePanel/PauseVBox/PauseCameraButton
@onready var pause_difficulty_button: Button = $PauseOverlay/PausePanel/PauseVBox/PauseDifficultyButton
@onready var pause_restart_button: Button = $PauseOverlay/PausePanel/PauseVBox/PauseRestartButton
@onready var pause_main_menu_button: Button = $PauseOverlay/PausePanel/PauseVBox/PauseMainMenuButton
@onready var quit_button: Button = $PauseOverlay/PausePanel/PauseVBox/QuitButton

@onready var difficulty_overlay: CenterContainer = $DifficultyOverlay
@onready var diff_title_label: Label = $DifficultyOverlay/DifficultyPanel/DifficultyVBox/DiffTitleLabel
@onready var diff_subtitle_label: Label = $DifficultyOverlay/DifficultyPanel/DifficultyVBox/DiffSubtitleLabel
@onready var keep_gear_check: CheckBox = $DifficultyOverlay/DifficultyPanel/DifficultyVBox/KeepGearCheck
@onready var diff_buttons_vbox: VBoxContainer = $DifficultyOverlay/DifficultyPanel/DifficultyVBox/DiffButtonsVBox
@onready var diff_victory_button: Button = $DifficultyOverlay/DifficultyPanel/DifficultyVBox/DiffVictoryButton
@onready var diff_cancel_button: Button = $DifficultyOverlay/DifficultyPanel/DifficultyVBox/DiffCancelButton

@onready var game_over_overlay: CenterContainer = $GameOverOverlay
@onready var restart_button: Button = $GameOverOverlay/GameOverPanel/GameOverVBox/RestartButton
@onready var game_over_main_menu_button: Button = $GameOverOverlay/GameOverPanel/GameOverVBox/GameOverMainMenuButton

var _local_peer_id: int = 1
var _current_choices: Array = []
var _last_inv_snapshot: Dictionary = {}
var _banner_timer: float = 0.0
var _last_boss_phase: int = 1
var _last_hp: int = 100
var _last_max_hp: int = 100
var _active_merchant_name: String = "Bram the Peddler"
var _merchant_tab: String = "buy"
var _last_spell_label: String = "Arcane Bolt"
var _last_spell_color: Color = Color(0.45, 0.85, 1.0, 1.0)
var _current_round_num: int = 1
var _total_round_num: int = 3
var _cutscene_overlay: CutsceneOverlay = null

var _mobile_controls: MobileTouchControls = null
var _pause_touch_button: Button = null
var _pause_audio_button: Button = null
var _pause_fov_slider: HSlider = null
var _pause_fov_val_label: Label = null
var _settings_overlay: CenterContainer = null
var _settings_list: VBoxContainer = null
var _touch_inv_bar: PanelContainer = null
var _touch_inv_info_label: Label = null
var _touch_inv_primary_btn: Button = null
var _touch_inv_remove_btn: Button = null
var _selected_inv_kind: String = "" # "equipped" or "bag"
var _selected_inv_slot: String = ""
var _selected_inv_bag_idx: int = -1
var _selected_merchant_sell_idx: int = -1

var _level_up_backdrop: ColorRect = null
var _level_up_panel: PanelContainer = null
var _level_up_vbox: VBoxContainer = null
var _level_up_badge_label: Label = null
var _level_up_pending_label: Label = null
var _level_up_cards_row: HBoxContainer = null
var _level_up_stats_label: Label = null
var _level_up_reroll_btn: Button = null
var _level_up_rerolls_left: int = 1
var _level_up_card_nodes: Array = []

var _hp_flair_bar: ResourceBarFlair = null
var _mana_flair_bar: ResourceBarFlair = null
var _stamina_flair_bar: ResourceBarFlair = null

var _inventory_backdrop: ColorRect = null
var _inventory_panel: PanelContainer = null
var _merchant_backdrop: ColorRect = null
var _merchant_panel: PanelContainer = null
var _merchant_buy_grid: GridContainer = null
var _merchant_card_nodes: Array = []
var _merchant_sell_card_nodes: Array = []
var _training_top_bar: HBoxContainer = null
var _training_bench_overlay: Control = null
var _training_bench_weapon: String = "staff"
var _training_bench_elem: String = "void"
var _training_bench_ring: String = "none"
var _training_weapon_btns: Dictionary = {}
var _training_elem_btns: Dictionary = {}
var _training_ring_btns: Dictionary = {}
var _training_elem_guide_lbl: Label = null
var _training_loadout_lbl: Label = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	level_up_overlay.visible = false
	inventory_overlay.visible = false
	merchant_overlay.visible = false
	pause_overlay.visible = false
	difficulty_overlay.visible = false
	game_over_overlay.visible = false
	boss_panel.visible = false
	banner_container.visible = false
	buff_label.visible = false
	tooltip_panel.visible = false

	_setup_mobile_ui()
	_setup_level_up_flair_ui()
	_setup_resource_bars_flair_ui()
	_setup_hud_chrome_flair_ui()
	_setup_inventory_flair_ui()
	_setup_merchant_flair_ui()
	if GameState.training_grounds_active:
		_setup_training_bench_ui()
	_cutscene_overlay = CutsceneOverlay.new()
	add_child(_cutscene_overlay)

	choice_btn_1.pressed.connect(func() -> void: _select_choice(0))
	choice_btn_2.pressed.connect(func() -> void: _select_choice(1))
	choice_btn_3.pressed.connect(func() -> void: _select_choice(2))
	close_inv_button.pressed.connect(_close_inventory)
	merchant_buy_tab_btn.pressed.connect(func() -> void: _switch_merchant_tab("buy"))
	merchant_sell_tab_btn.pressed.connect(func() -> void: _switch_merchant_tab("sell"))
	sell_all_gear_button.pressed.connect(_on_sell_all_gear_pressed)
	close_merchant_button.pressed.connect(_close_merchant_shop)
	resume_button.pressed.connect(_close_pause_menu)
	pause_inventory_button.pressed.connect(_open_inventory_from_pause)
	pause_camera_button.pressed.connect(_on_toggle_camera_pressed)
	pause_difficulty_button.pressed.connect(_open_difficulty_from_pause)
	pause_restart_button.pressed.connect(_on_restart_pressed)
	pause_main_menu_button.pressed.connect(_on_main_menu_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	diff_victory_button.pressed.connect(_on_diff_victory_pressed)
	diff_cancel_button.pressed.connect(_close_difficulty_menu)
	restart_button.pressed.connect(_on_restart_pressed)
	game_over_main_menu_button.pressed.connect(_on_main_menu_pressed)

	GameState.player_health_changed.connect(_on_player_health_changed)
	GameState.player_xp_changed.connect(_on_player_xp_changed)
	GameState.player_leveled_up.connect(_on_player_leveled_up)
	GameState.player_element_changed.connect(_on_player_element_changed)
	GameState.player_inventory_changed.connect(_on_player_inventory_changed)
	GameState.player_died.connect(_on_player_died)
	GameState.combat_event.connect(_on_combat_event)
	GameState.zone_changed.connect(_on_zone_changed)
	GameState.round_changed.connect(_on_round_changed)
	GameState.boss_cutscene_requested.connect(_on_boss_cutscene_requested)
	GameState.enemies_remaining_changed.connect(_on_enemies_remaining_changed)
	GameState.room_cleared.connect(_on_room_cleared)
	GameState.boss_health_changed.connect(_on_boss_health_changed)
	GameState.victory_reached.connect(_on_victory_reached)
	GameState.difficulty_select_requested.connect(_on_difficulty_select_requested)
	GameState.camera_mode_changed.connect(_on_camera_mode_changed)
	GameState.merchant_open_requested.connect(_on_merchant_open_requested)
	GameState.touch_controls_changed.connect(_on_touch_controls_changed)
	GameState.audio_settings_changed.connect(_refresh_pause_audio_label)
	GameState.camera_settings_changed.connect(_refresh_pause_fov_ui)
	GameState.achievement_unlocked.connect(_on_achievement_unlocked)
	get_viewport().size_changed.connect(_sync_mobile_hud_layout)

	var player: Player = _get_local_player()
	if player:
		if player.health:
			_on_player_health_changed(player.peer_id, player.health.current_health, player.health.max_health)
			if _hp_flair_bar and player.health.max_health > 0:
				_hp_flair_bar.set_ratio(float(player.health.current_health) / float(player.health.max_health), true)
		if player.progression:
			_on_player_xp_changed(player.peer_id, player.progression.current_xp, player.progression.xp_to_next, player.progression.level)
			var spell: Dictionary = player.progression.get_active_spell_info()
			_on_player_element_changed(player.peer_id, str(spell["id"]), str(spell["label"]), spell["color"])
		if player.inventory:
			_on_player_inventory_changed(player.peer_id, player.inventory.get_snapshot())
		if _stamina_flair_bar:
			_stamina_flair_bar.set_ratio(player.get_stamina_ratio(), true)
		if _mana_flair_bar:
			_mana_flair_bar.set_ratio(player.get_mana_ratio(), true)
	_style_stamina_bar()
	_sync_mobile_hud_layout()
	_sync_crosshair()


func _setup_mobile_ui() -> void:
	_mobile_controls = MobileTouchControls.new()
	add_child(_mobile_controls)
	# Place right after CrosshairContainer so modal overlays always render above touch controls
	move_child(_mobile_controls, 1)
	_mobile_controls.inventory_requested.connect(func() -> void:
		if inventory_overlay.visible:
			_close_inventory()
		elif not level_up_overlay.visible and not game_over_overlay.visible and not difficulty_overlay.visible:
			pause_overlay.visible = false
			if _settings_overlay:
				_settings_overlay.visible = false
			_set_merchant_visible(false)
			_open_inventory()
	)
	_mobile_controls.camera_toggle_requested.connect(_on_toggle_camera_pressed)
	_mobile_controls.pause_requested.connect(func() -> void:
		if _settings_overlay and _settings_overlay.visible:
			_close_settings_to_pause()
		elif pause_overlay.visible:
			_close_pause_menu()
		elif not level_up_overlay.visible and not game_over_overlay.visible and not difficulty_overlay.visible:
			_open_pause_menu()
	)

	# Pause menu FOV slider bar (50° - 130°) directly below Camera button
	var fov_card: PanelContainer = PanelContainer.new()
	fov_card.add_theme_stylebox_override("panel", _make_slot_style(Color(0.55, 0.62, 0.80, 0.45), Color(0.08, 0.09, 0.15, 0.86), 1))
	var fov_margin: MarginContainer = MarginContainer.new()
	fov_margin.add_theme_constant_override("margin_left", 10)
	fov_margin.add_theme_constant_override("margin_right", 10)
	fov_margin.add_theme_constant_override("margin_top", 5)
	fov_margin.add_theme_constant_override("margin_bottom", 5)
	fov_card.add_child(fov_margin)

	var fov_vbox: VBoxContainer = VBoxContainer.new()
	fov_vbox.add_theme_constant_override("separation", 3)
	fov_margin.add_child(fov_vbox)

	var fov_top: HBoxContainer = HBoxContainer.new()
	fov_vbox.add_child(fov_top)

	var fov_lbl: Label = Label.new()
	fov_lbl.text = "Field of View (FOV)"
	fov_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fov_lbl.add_theme_font_size_override("font_size", 12)
	fov_lbl.add_theme_color_override("font_color", Color(0.90, 0.92, 0.98, 1.0))
	fov_top.add_child(fov_lbl)

	_pause_fov_val_label = Label.new()
	_pause_fov_val_label.text = "%d°" % int(round(GameState.camera_fov))
	_pause_fov_val_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pause_fov_val_label.add_theme_font_size_override("font_size", 12)
	_pause_fov_val_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 1.0))
	fov_top.add_child(_pause_fov_val_label)

	_pause_fov_slider = HSlider.new()
	_pause_fov_slider.min_value = 50.0
	_pause_fov_slider.max_value = 130.0
	_pause_fov_slider.step = 1.0
	_pause_fov_slider.value = GameState.camera_fov
	_pause_fov_slider.custom_minimum_size = Vector2(0, 22)
	_pause_fov_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_fov_slider.value_changed.connect(func(v: float) -> void:
		if _pause_fov_val_label:
			_pause_fov_val_label.text = "%d°" % int(round(v))
		GameState.set_camera_fov(v, false)
	)
	_pause_fov_slider.drag_ended.connect(func(_changed: bool) -> void:
		GameState.set_camera_fov(_pause_fov_slider.value, true)
	)
	fov_vbox.add_child(_pause_fov_slider)
	pause_vbox.add_child(fov_card)
	var cam_idx: int = pause_camera_button.get_index()
	pause_vbox.move_child(fov_card, cam_idx + 1)

	# Pause menu button to cycle Touch Controls (Auto / On / Off)
	_pause_touch_button = Button.new()
	_pause_touch_button.custom_minimum_size = Vector2(0, 38)
	_pause_touch_button.pressed.connect(_on_toggle_touch_controls_pressed)
	pause_vbox.add_child(_pause_touch_button)
	pause_vbox.move_child(_pause_touch_button, cam_idx + 2)

	# Pause menu button to open Settings (Audio Volumes, Camera Sensitivity, Brightness)
	_pause_audio_button = Button.new()
	_pause_audio_button.custom_minimum_size = Vector2(0, 38)
	_pause_audio_button.pressed.connect(_open_settings_from_pause)
	pause_vbox.add_child(_pause_audio_button)
	pause_vbox.move_child(_pause_audio_button, cam_idx + 3)

	_setup_settings_overlay()

	# Inline Touch Item Action Bar for Inventory (replaces hover + right-click on iPhone)
	_touch_inv_bar = PanelContainer.new()
	_touch_inv_bar.visible = false
	_touch_inv_bar.add_theme_stylebox_override("panel", _make_slot_style(Color(0.84, 0.72, 0.34, 0.7), Color(0.08, 0.09, 0.14, 0.96), 1))
	var bar_margin := MarginContainer.new()
	bar_margin.add_theme_constant_override("margin_left", 10)
	bar_margin.add_theme_constant_override("margin_top", 6)
	bar_margin.add_theme_constant_override("margin_right", 10)
	bar_margin.add_theme_constant_override("margin_bottom", 6)
	_touch_inv_bar.add_child(bar_margin)

	var bar_hbox := HBoxContainer.new()
	bar_hbox.add_theme_constant_override("separation", 8)
	bar_margin.add_child(bar_hbox)

	_touch_inv_info_label = Label.new()
	_touch_inv_info_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_touch_inv_info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_touch_inv_info_label.add_theme_font_size_override("font_size", 12)
	_touch_inv_info_label.text = "Tap any item slot to inspect, equip, use, or drop."
	bar_hbox.add_child(_touch_inv_info_label)

	_touch_inv_primary_btn = Button.new()
	_touch_inv_primary_btn.custom_minimum_size = Vector2(96, 36)
	_touch_inv_primary_btn.text = "Equip"
	_touch_inv_primary_btn.disabled = true
	_touch_inv_primary_btn.pressed.connect(_on_touch_inv_primary_pressed)
	bar_hbox.add_child(_touch_inv_primary_btn)

	_touch_inv_remove_btn = Button.new()
	_touch_inv_remove_btn.custom_minimum_size = Vector2(78, 36)
	_touch_inv_remove_btn.text = "Drop"
	_touch_inv_remove_btn.disabled = true
	_touch_inv_remove_btn.add_theme_color_override("font_color", Color(1.0, 0.56, 0.48, 1.0))
	_touch_inv_remove_btn.pressed.connect(_on_touch_inv_remove_pressed)
	bar_hbox.add_child(_touch_inv_remove_btn)

	inventory_vbox.add_child(_touch_inv_bar)
	inventory_vbox.move_child(_touch_inv_bar, close_inv_button.get_index())


func _setup_settings_overlay() -> void:
	_settings_overlay = CenterContainer.new()
	_settings_overlay.name = "SettingsOverlay"
	_settings_overlay.visible = false
	_settings_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_settings_overlay)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(460, 0)
	var panel_style: StyleBoxFlat = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.05, 0.06, 0.10, 0.90)
	panel_style.border_width_left = 2
	panel_style.border_width_top = 2
	panel_style.border_width_right = 2
	panel_style.border_width_bottom = 2
	panel_style.border_color = Color(0.84, 0.68, 0.32, 0.65)
	panel_style.corner_radius_top_left = 10
	panel_style.corner_radius_top_right = 10
	panel_style.corner_radius_bottom_right = 10
	panel_style.corner_radius_bottom_left = 10
	panel_style.content_margin_left = 16
	panel_style.content_margin_right = 16
	panel_style.content_margin_top = 14
	panel_style.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", panel_style)
	_settings_overlay.add_child(panel)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 10)
	panel.add_child(root_vbox)

	var title_lbl: Label = Label.new()
	title_lbl.text = "SETTINGS"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68, 1.0))
	root_vbox.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Audio volumes, camera sensitivity & display brightness:"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 12)
	sub_lbl.add_theme_color_override("font_color", Color(0.82, 0.84, 0.90, 0.9))
	root_vbox.add_child(sub_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(428, 340)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vbox.add_child(scroll)

	_settings_list = VBoxContainer.new()
	_settings_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_settings_list)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	root_vbox.add_child(btn_row)

	var reset_btn: Button = Button.new()
	reset_btn.custom_minimum_size = Vector2(0, 38)
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.text = "Reset Defaults"
	reset_btn.add_theme_color_override("font_color", Color(1.0, 0.78, 0.45, 1.0))
	reset_btn.pressed.connect(func() -> void:
		GameState.reset_settings_to_defaults()
		SoundManager.play_sfx("ui_click", 0.72, 1.04, 0.03)
		_populate_settings_overlay()
		_refresh_pause_audio_label()
	)
	btn_row.add_child(reset_btn)

	var back_btn: Button = Button.new()
	back_btn.custom_minimum_size = Vector2(0, 38)
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_btn.text = "Back to Pause"
	back_btn.pressed.connect(_close_settings_to_pause)
	btn_row.add_child(back_btn)


func _add_hud_settings_header(title: String, col: Color) -> void:
	var lbl: Label = Label.new()
	lbl.text = "— %s —" % title
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", col)
	_settings_list.add_child(lbl)


func _add_hud_settings_slider(
	label_text: String,
	min_val: float,
	max_val: float,
	step_val: float,
	initial_val: float,
	on_live_change: Callable,
	on_commit: Callable,
	value_scale: float = 100.0,
	value_suffix: String = "%"
) -> void:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_slot_style(Color(0.45, 0.44, 0.58, 0.35), Color(0.08, 0.09, 0.14, 0.82), 1))
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	margin.add_child(vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	vbox.add_child(top_row)

	var name_lbl: Label = Label.new()
	name_lbl.text = label_text
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84, 1.0))
	top_row.add_child(name_lbl)

	var val_lbl: Label = Label.new()
	val_lbl.text = "%d%s" % [int(round(initial_val * value_scale)), value_suffix]
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 12)
	val_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 1.0))
	top_row.add_child(val_lbl)

	var slider: HSlider = HSlider.new()
	slider.min_value = min_val
	slider.max_value = max_val
	slider.step = step_val
	slider.value = initial_val
	slider.custom_minimum_size = Vector2(0, 24)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(v: float) -> void:
		val_lbl.text = "%d%s" % [int(round(v * value_scale)), value_suffix]
		on_live_change.call(v)
	)
	slider.drag_ended.connect(func(_changed: bool) -> void:
		on_commit.call(slider.value)
	)
	vbox.add_child(slider)
	_settings_list.add_child(card)


func _populate_settings_overlay() -> void:
	if _settings_list == null:
		return
	for child in _settings_list.get_children():
		child.queue_free()

	_add_hud_settings_header("Audio", Color(0.68, 0.94, 0.78, 1.0))
	var mute_btn: Button = Button.new()
	mute_btn.custom_minimum_size = Vector2(0, 36)
	var update_mute := func() -> void:
		if GameState.audio_muted:
			mute_btn.text = "Audio: MUTED (Tap to Unmute)"
			mute_btn.add_theme_color_override("font_color", Color(1.0, 0.48, 0.42, 1.0))
		else:
			mute_btn.text = "Audio: ACTIVE (Tap to Mute)"
			mute_btn.add_theme_color_override("font_color", Color(0.55, 1.0, 0.68, 1.0))
	update_mute.call()
	mute_btn.pressed.connect(func() -> void:
		GameState.set_audio_muted(not GameState.audio_muted, true)
		update_mute.call()
		_refresh_pause_audio_label()
		if not GameState.audio_muted:
			SoundManager.play_sfx("ui_click", 0.72, 1.08, 0.03)
	)
	_settings_list.add_child(mute_btn)

	_add_hud_settings_slider(
		"Master Volume", 0.0, 1.0, 0.05, GameState.master_volume,
		func(v: float) -> void: GameState.set_master_volume(v, false),
		func(v: float) -> void:
			GameState.set_master_volume(v, true)
			_refresh_pause_audio_label()
			if not GameState.audio_muted:
				SoundManager.play_sfx("ui_click", 0.7, 1.0, 0.02)
	)
	_add_hud_settings_slider(
		"Sound Effects (SFX)", 0.0, 1.0, 0.05, GameState.sfx_volume,
		func(v: float) -> void: GameState.set_sfx_volume(v, false),
		func(v: float) -> void:
			GameState.set_sfx_volume(v, true)
			if not GameState.audio_muted:
				SoundManager.play_sfx("ui_click", 0.75, 1.06, 0.03)
	)
	_add_hud_settings_slider(
		"Background Music", 0.0, 1.0, 0.05, GameState.music_volume,
		func(v: float) -> void: GameState.set_music_volume(v, false),
		func(v: float) -> void:
			GameState.set_music_volume(v, true)
			_refresh_pause_audio_label()
	)
	_add_hud_settings_slider(
		"Ambient Environment", 0.0, 1.0, 0.05, GameState.ambient_volume,
		func(v: float) -> void: GameState.set_ambient_volume(v, false),
		func(v: float) -> void:
			GameState.set_ambient_volume(v, true)
			_refresh_pause_audio_label()
	)

	_add_hud_settings_header("Camera Sensitivity", Color(0.66, 0.88, 1.0, 1.0))
	_add_hud_settings_slider(
		"Mouse Look Sensitivity", 0.25, 2.5, 0.05, GameState.camera_mouse_sensitivity,
		func(v: float) -> void: GameState.set_camera_mouse_sensitivity(v, false),
		func(v: float) -> void: GameState.set_camera_mouse_sensitivity(v, true)
	)
	_add_hud_settings_slider(
		"Touch Look Sensitivity", 0.25, 2.5, 0.05, GameState.camera_touch_sensitivity,
		func(v: float) -> void: GameState.set_camera_touch_sensitivity(v, false),
		func(v: float) -> void: GameState.set_camera_touch_sensitivity(v, true)
	)

	_add_hud_settings_header("Display", Color(1.0, 0.88, 0.56, 1.0))
	_add_hud_settings_slider(
		"Field of View (FOV)", 50.0, 130.0, 1.0, GameState.camera_fov,
		func(v: float) -> void: GameState.set_camera_fov(v, false),
		func(v: float) -> void: GameState.set_camera_fov(v, true),
		1.0, "°"
	)
	_add_hud_settings_slider(
		"Brightness", 0.6, 1.6, 0.05, GameState.brightness_level,
		func(v: float) -> void: GameState.set_brightness_level(v, false),
		func(v: float) -> void: GameState.set_brightness_level(v, true)
	)


func _open_settings_from_pause() -> void:
	SoundManager.play_sfx("ui_click", 0.68, 1.04, 0.03)
	pause_overlay.visible = false
	_populate_settings_overlay()
	if _settings_overlay:
		_settings_overlay.visible = true
	get_tree().paused = true


func _close_settings_to_pause() -> void:
	SoundManager.play_sfx("ui_click", 0.65, 0.96, 0.03)
	if _settings_overlay:
		_settings_overlay.visible = false
	_open_pause_menu()


func _on_toggle_touch_controls_pressed() -> void:
	GameState.cycle_touch_controls_mode()
	SoundManager.play_sfx("ui_click", 0.65, 1.0, 0.04)
	_refresh_pause_touch_label()


func _on_touch_controls_changed(_enabled: bool) -> void:
	_sync_mobile_hud_layout()
	_refresh_pause_touch_label()
	if inventory_overlay.visible:
		_refresh_inventory_panel()


func _refresh_pause_touch_label() -> void:
	if _pause_touch_button:
		_pause_touch_button.text = "Touch Controls: %s" % GameState.get_touch_controls_mode_label()


func _refresh_pause_audio_label() -> void:
	if _pause_audio_button:
		_pause_audio_button.text = "Settings (Sound: %s)" % GameState.get_audio_mode_label()


func _refresh_pause_fov_ui() -> void:
	if _pause_fov_slider and not is_equal_approx(_pause_fov_slider.value, GameState.camera_fov):
		_pause_fov_slider.set_value_no_signal(GameState.camera_fov)
	if _pause_fov_val_label:
		_pause_fov_val_label.text = "%d°" % int(round(GameState.camera_fov))


func _sync_mobile_hud_layout() -> void:
	var touch_on: bool = GameState.is_touch_controls_active()
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var insets: Dictionary = GameState.get_safe_area_insets(vp_size)
	var pad_l: int = maxi(16, int(round(float(insets["left"]) + 10.0)))
	var pad_t: int = maxi(12, int(round(float(insets["top"]) + 8.0)))

	if _mobile_controls:
		_mobile_controls.visible = touch_on
		if not touch_on:
			_mobile_controls.reset_touches()

	if controls_margin:
		controls_margin.visible = not touch_on

	if stats_margin:
		stats_margin.add_theme_constant_override("margin_left", pad_l)
		stats_margin.add_theme_constant_override("margin_top", pad_t)

	if top_center_container:
		top_center_container.add_theme_constant_override("margin_top", pad_t)

	if event_margin:
		if touch_on:
			# Move event toast to upper-center below objective so it never overlaps the thumbstick
			event_margin.anchor_left = 0.5
			event_margin.anchor_right = 0.5
			event_margin.anchor_top = 0.0
			event_margin.anchor_bottom = 0.0
			event_margin.offset_left = -280.0
			event_margin.offset_right = 280.0
			event_margin.offset_top = float(pad_t) + 74.0
			event_margin.offset_bottom = float(pad_t) + 106.0
			event_margin.add_theme_constant_override("margin_left", 0)
			event_margin.add_theme_constant_override("margin_bottom", 0)
			event_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			event_margin.anchor_left = 0.0
			event_margin.anchor_right = 0.0
			event_margin.anchor_top = 1.0
			event_margin.anchor_bottom = 1.0
			event_margin.offset_left = 0.0
			event_margin.offset_right = 640.0
			event_margin.offset_top = -64.0
			event_margin.offset_bottom = 0.0
			event_margin.add_theme_constant_override("margin_left", 16)
			event_margin.add_theme_constant_override("margin_bottom", 14)
			event_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	if quit_button:
		quit_button.visible = not (GameState.is_mobile_platform() or GameState.is_web_platform())

	if resume_button:
		resume_button.text = "Resume Game" if touch_on else "Resume (Esc / P)"
		resume_button.custom_minimum_size = Vector2(0, 44 if touch_on else 40)
	if pause_inventory_button:
		pause_inventory_button.text = "Inventory & Armory" if touch_on else "Open Inventory & Armory (I)"
		pause_inventory_button.custom_minimum_size = Vector2(0, 42 if touch_on else 38)
	if pause_camera_button:
		pause_camera_button.custom_minimum_size = Vector2(0, 42 if touch_on else 38)
	if _pause_touch_button:
		_pause_touch_button.custom_minimum_size = Vector2(0, 42 if touch_on else 38)
	if _pause_audio_button:
		_pause_audio_button.custom_minimum_size = Vector2(0, 42 if touch_on else 38)
	if pause_difficulty_button:
		pause_difficulty_button.custom_minimum_size = Vector2(0, 42 if touch_on else 38)
	if pause_restart_button:
		pause_restart_button.text = "Restart Run" if touch_on else "Restart Run (R)"
		pause_restart_button.custom_minimum_size = Vector2(0, 42 if touch_on else 38)
	if pause_main_menu_button:
		pause_main_menu_button.custom_minimum_size = Vector2(0, 42 if touch_on else 38)

	if equipped_header:
		equipped_header.text = "Equipped (Tap to inspect / unequip):" if touch_on else "Equipped (6 Slots — Hover for stats, Click to unequip):"
	if bag_header_label:
		bag_header_label.text = "Backpack (Tap to inspect, Tap again to Use/Equip):" if touch_on else "Backpack (Left-Click: Use/Equip  |  Right-Click: Remove):"
	if close_inv_button:
		close_inv_button.text = "Close Inventory" if touch_on else "Close Inventory (I / Tab)"
		close_inv_button.custom_minimum_size = Vector2(280, 42 if touch_on else 40)
	if _touch_inv_bar:
		_touch_inv_bar.visible = touch_on
	_refresh_pause_touch_label()
	_refresh_pause_audio_label()
	_refresh_pause_camera_label()
	_resize_fullscreenish_modals()


func _setup_resource_bars_flair_ui() -> void:
	var stats_panel: PanelContainer = get_node_or_null("MarginContainer/VBoxContainer/StatsPanel") as PanelContainer
	var stats_vbox: VBoxContainer = get_node_or_null("MarginContainer/VBoxContainer/StatsPanel/StatsVBox") as VBoxContainer
	if stats_panel:
		var panel_sb: StyleBoxFlat = StyleBoxFlat.new()
		panel_sb.bg_color = Color(0.06, 0.055, 0.11, 0.86)
		panel_sb.border_width_left = 1
		panel_sb.border_width_top = 2
		panel_sb.border_width_right = 1
		panel_sb.border_width_bottom = 1
		panel_sb.border_color = Color(0.92, 0.74, 0.30, 0.52)
		panel_sb.corner_radius_top_left = 12
		panel_sb.corner_radius_top_right = 12
		panel_sb.corner_radius_bottom_left = 12
		panel_sb.corner_radius_bottom_right = 12
		panel_sb.content_margin_left = 12
		panel_sb.content_margin_right = 12
		panel_sb.content_margin_top = 10
		panel_sb.content_margin_bottom = 10
		panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
		panel_sb.shadow_size = 10
		panel_sb.shadow_offset = Vector2(0, 4)
		stats_panel.add_theme_stylebox_override("panel", panel_sb)
		stats_panel.custom_minimum_size = Vector2(304, 0)

	if stats_vbox == null:
		return

	stats_vbox.add_theme_constant_override("separation", 5)

	# Keep all stat labels crisp and bounded so StatsPanel never overlaps the top-center Zone banner
	for stat_lbl in [hp_label, xp_label, dash_label, mana_label, ranged_label, loot_summary_label, buff_label]:
		if stat_lbl:
			stat_lbl.custom_minimum_size.x = 278.0
			stat_lbl.clip_text = true
			stat_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			stat_lbl.add_theme_font_size_override("font_size", 11)
			stat_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.78))
			stat_lbl.add_theme_constant_override("shadow_offset_y", 1)

	# Upgrade HP bar with custom animated ResourceBarFlair
	if hp_bar:
		hp_bar.visible = false
		_hp_flair_bar = ResourceBarFlair.new()
		_hp_flair_bar.name = "HpFlairBar"
		_hp_flair_bar.custom_minimum_size = Vector2(276, 22)
		_hp_flair_bar.configure("hp")
		stats_vbox.add_child(_hp_flair_bar)
		stats_vbox.move_child(_hp_flair_bar, hp_bar.get_index() + 1)
	if hp_label:
		hp_label.add_theme_font_size_override("font_size", 13)
		hp_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.82, 1.0))
		hp_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
		hp_label.add_theme_constant_override("shadow_offset_y", 1)

	# Upgrade Stamina bar with custom animated ResourceBarFlair
	if dash_bar:
		dash_bar.visible = false
		_stamina_flair_bar = ResourceBarFlair.new()
		_stamina_flair_bar.name = "StaminaFlairBar"
		_stamina_flair_bar.custom_minimum_size = Vector2(276, 18)
		_stamina_flair_bar.configure("stamina")
		stats_vbox.add_child(_stamina_flair_bar)
		stats_vbox.move_child(_stamina_flair_bar, dash_bar.get_index() + 1)
	if dash_label:
		dash_label.add_theme_font_size_override("font_size", 12)
		dash_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
		dash_label.add_theme_constant_override("shadow_offset_y", 1)

	# Upgrade Mana bar with custom animated ResourceBarFlair
	if mana_bar:
		mana_bar.visible = false
		_mana_flair_bar = ResourceBarFlair.new()
		_mana_flair_bar.name = "ManaFlairBar"
		_mana_flair_bar.custom_minimum_size = Vector2(276, 18)
		_mana_flair_bar.configure("mana")
		stats_vbox.add_child(_mana_flair_bar)
		stats_vbox.move_child(_mana_flair_bar, mana_bar.get_index() + 1)
	if mana_label:
		mana_label.add_theme_font_size_override("font_size", 12)
		mana_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.75))
		mana_label.add_theme_constant_override("shadow_offset_y", 1)


func _setup_hud_chrome_flair_ui() -> void:
	# 1. Top-Center Zone & Objective Banner Panel
	var zone_panel: PanelContainer = get_node_or_null("TopCenterContainer/TopVBox/ZonePanel") as PanelContainer
	if zone_panel:
		var z_sb: StyleBoxFlat = StyleBoxFlat.new()
		z_sb.bg_color = Color(0.06, 0.055, 0.11, 0.86)
		z_sb.border_width_left = 1
		z_sb.border_width_top = 2
		z_sb.border_width_right = 1
		z_sb.border_width_bottom = 1
		z_sb.border_color = Color(0.95, 0.76, 0.32, 0.68)
		z_sb.corner_radius_top_left = 12
		z_sb.corner_radius_top_right = 12
		z_sb.corner_radius_bottom_left = 12
		z_sb.corner_radius_bottom_right = 12
		z_sb.content_margin_left = 18
		z_sb.content_margin_right = 18
		z_sb.content_margin_top = 8
		z_sb.content_margin_bottom = 8
		z_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.40)
		z_sb.shadow_size = 12
		z_sb.shadow_offset = Vector2(0, 4)
		zone_panel.add_theme_stylebox_override("panel", z_sb)
	if zone_label:
		zone_label.add_theme_font_size_override("font_size", 14)
		zone_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
		zone_label.add_theme_constant_override("shadow_offset_y", 1)
	if objective_label:
		objective_label.add_theme_font_size_override("font_size", 12)
		objective_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.85))
		objective_label.add_theme_constant_override("shadow_offset_y", 1)

	# 2. Top-Center Boss Health Panel & Bar
	if boss_panel:
		var b_sb: StyleBoxFlat = StyleBoxFlat.new()
		b_sb.bg_color = Color(0.09, 0.045, 0.08, 0.90)
		b_sb.border_width_left = 1
		b_sb.border_width_top = 3
		b_sb.border_width_right = 1
		b_sb.border_width_bottom = 1
		b_sb.border_color = Color(1.0, 0.34, 0.24, 0.85)
		b_sb.corner_radius_top_left = 12
		b_sb.corner_radius_top_right = 12
		b_sb.corner_radius_bottom_left = 12
		b_sb.corner_radius_bottom_right = 12
		b_sb.content_margin_left = 16
		b_sb.content_margin_right = 16
		b_sb.content_margin_top = 8
		b_sb.content_margin_bottom = 10
		b_sb.shadow_color = Color(0.85, 0.16, 0.12, 0.28)
		b_sb.shadow_size = 14
		b_sb.shadow_offset = Vector2(0, 4)
		boss_panel.add_theme_stylebox_override("panel", b_sb)
	if boss_name_label:
		boss_name_label.add_theme_font_size_override("font_size", 13)
		boss_name_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.72, 1.0))
		boss_name_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
		boss_name_label.add_theme_constant_override("shadow_offset_y", 1)
	if boss_hp_bar:
		var bh_bg: StyleBoxFlat = StyleBoxFlat.new()
		bh_bg.bg_color = Color(0.08, 0.03, 0.05, 0.96)
		bh_bg.set_border_width_all(1)
		bh_bg.border_color = Color(0.95, 0.64, 0.28, 0.72)
		bh_bg.set_corner_radius_all(5)
		boss_hp_bar.add_theme_stylebox_override("background", bh_bg)
		var bh_fill: StyleBoxFlat = StyleBoxFlat.new()
		bh_fill.bg_color = Color(0.92, 0.18, 0.22, 1.0)
		bh_fill.set_corner_radius_all(4)
		boss_hp_bar.add_theme_stylebox_override("fill", bh_fill)

	# 3. Room Announcement Banner Panel
	var banner_panel: PanelContainer = get_node_or_null("BannerContainer/BannerPanel") as PanelContainer
	if banner_panel:
		var bn_sb: StyleBoxFlat = StyleBoxFlat.new()
		bn_sb.bg_color = Color(0.06, 0.055, 0.12, 0.92)
		bn_sb.border_width_left = 2
		bn_sb.border_width_top = 2
		bn_sb.border_width_right = 2
		bn_sb.border_width_bottom = 2
		bn_sb.border_color = Color(0.98, 0.78, 0.30, 0.80)
		bn_sb.corner_radius_top_left = 14
		bn_sb.corner_radius_top_right = 14
		bn_sb.corner_radius_bottom_left = 14
		bn_sb.corner_radius_bottom_right = 14
		bn_sb.content_margin_left = 24
		bn_sb.content_margin_right = 24
		bn_sb.content_margin_top = 10
		bn_sb.content_margin_bottom = 10
		bn_sb.shadow_color = Color(0.95, 0.72, 0.20, 0.24)
		bn_sb.shadow_size = 16
		bn_sb.shadow_offset = Vector2(0, 4)
		banner_panel.add_theme_stylebox_override("panel", bn_sb)
	if banner_label:
		banner_label.add_theme_font_size_override("font_size", 18)
		banner_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.88))
		banner_label.add_theme_constant_override("shadow_offset_y", 2)

	# 4. Compact Obsidian-and-Gold Keycap Controls Card (replaces tall grey text block)
	var controls_panel: PanelContainer = get_node_or_null("ControlsMargin/ControlsPanel") as PanelContainer
	var legacy_ctrl_lbl: Label = get_node_or_null("ControlsMargin/ControlsPanel/ControlsLabel") as Label
	if controls_margin:
		controls_margin.offset_left = -246.0
		controls_margin.offset_bottom = 270.0
	if controls_panel:
		var c_sb: StyleBoxFlat = StyleBoxFlat.new()
		c_sb.bg_color = Color(0.06, 0.055, 0.11, 0.82)
		c_sb.border_width_left = 1
		c_sb.border_width_top = 2
		c_sb.border_width_right = 1
		c_sb.border_width_bottom = 1
		c_sb.border_color = Color(0.92, 0.74, 0.30, 0.48)
		c_sb.corner_radius_top_left = 12
		c_sb.corner_radius_top_right = 12
		c_sb.corner_radius_bottom_left = 12
		c_sb.corner_radius_bottom_right = 12
		c_sb.content_margin_left = 10
		c_sb.content_margin_right = 10
		c_sb.content_margin_top = 8
		c_sb.content_margin_bottom = 8
		c_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.34)
		c_sb.shadow_size = 10
		c_sb.shadow_offset = Vector2(0, 4)
		controls_panel.add_theme_stylebox_override("panel", c_sb)

		if legacy_ctrl_lbl:
			legacy_ctrl_lbl.visible = false

		var ctrl_vbox: VBoxContainer = VBoxContainer.new()
		ctrl_vbox.name = "ControlsCardVBox"
		ctrl_vbox.add_theme_constant_override("separation", 3)
		controls_panel.add_child(ctrl_vbox)

		var hdr: Label = Label.new()
		hdr.text = "CONTROLS"
		hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hdr.add_theme_font_size_override("font_size", 11)
		hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.52, 0.96))
		ctrl_vbox.add_child(hdr)

		var c_div: ColorRect = ColorRect.new()
		c_div.custom_minimum_size = Vector2(0, 1)
		c_div.color = Color(0.95, 0.76, 0.32, 0.30)
		ctrl_vbox.add_child(c_div)

		var key_sb: StyleBoxFlat = StyleBoxFlat.new()
		key_sb.bg_color = Color(0.14, 0.13, 0.22, 0.95)
		key_sb.border_width_left = 1
		key_sb.border_width_top = 1
		key_sb.border_width_right = 1
		key_sb.border_width_bottom = 2
		key_sb.border_color = Color(0.86, 0.70, 0.32, 0.55)
		key_sb.corner_radius_top_left = 4
		key_sb.corner_radius_top_right = 4
		key_sb.corner_radius_bottom_left = 4
		key_sb.corner_radius_bottom_right = 4
		key_sb.content_margin_left = 5
		key_sb.content_margin_right = 5
		key_sb.content_margin_top = 1
		key_sb.content_margin_bottom = 1

		var rows: Array = [
			["WASD", "Move"],
			["Hold Shift", "Sprint"],
			["2× Shift", "Dash (i-frames)"],
			["Space", "Jump"],
			["LMB / RMB", "Attack / Special"],
			["Q", "Cycle Spell / Infusion"],
			["H / M", "HP / Mana Potion"],
			["E", "Door / Chest / Trader"],
			["I / Tab", "Inventory & Armory"],
			["V", "1st-Person Camera"],
			["Esc / P", "Pause & FOV"],
		]
		for row_data in rows:
			var r_hbox: HBoxContainer = HBoxContainer.new()
			r_hbox.add_theme_constant_override("separation", 7)
			ctrl_vbox.add_child(r_hbox)

			var cap: PanelContainer = PanelContainer.new()
			cap.custom_minimum_size = Vector2(78, 0)
			cap.add_theme_stylebox_override("panel", key_sb)
			r_hbox.add_child(cap)

			var k_lbl: Label = Label.new()
			k_lbl.text = str(row_data[0])
			k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			k_lbl.add_theme_font_size_override("font_size", 10)
			k_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.58, 1.0))
			cap.add_child(k_lbl)

			var a_lbl: Label = Label.new()
			a_lbl.text = str(row_data[1])
			a_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			a_lbl.add_theme_font_size_override("font_size", 10)
			a_lbl.add_theme_color_override("font_color", Color(0.86, 0.88, 0.94, 0.94))
			r_hbox.add_child(a_lbl)

	# 5. Bottom-Left Event Log Toast Pill
	if event_margin and event_label and event_label.get_parent() == event_margin:
		var ev_panel: PanelContainer = PanelContainer.new()
		ev_panel.name = "EventToastPanel"
		ev_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		ev_panel.size_flags_vertical = Control.SIZE_SHRINK_END
		var ev_sb: StyleBoxFlat = StyleBoxFlat.new()
		ev_sb.bg_color = Color(0.06, 0.055, 0.11, 0.84)
		ev_sb.border_width_left = 3
		ev_sb.border_width_top = 1
		ev_sb.border_width_right = 1
		ev_sb.border_width_bottom = 1
		ev_sb.border_color = Color(0.95, 0.78, 0.34, 0.78)
		ev_sb.corner_radius_top_left = 6
		ev_sb.corner_radius_top_right = 10
		ev_sb.corner_radius_bottom_left = 6
		ev_sb.corner_radius_bottom_right = 10
		ev_sb.content_margin_left = 12
		ev_sb.content_margin_right = 14
		ev_sb.content_margin_top = 7
		ev_sb.content_margin_bottom = 7
		ev_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
		ev_sb.shadow_size = 10
		ev_sb.shadow_offset = Vector2(0, 3)
		ev_panel.add_theme_stylebox_override("panel", ev_sb)

		event_margin.remove_child(event_label)
		event_margin.add_child(ev_panel)
		ev_panel.add_child(event_label)
		event_label.add_theme_font_size_override("font_size", 12)
		event_label.add_theme_color_override("font_color", Color(0.95, 0.92, 0.84, 1.0))
		event_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.82))
		event_label.add_theme_constant_override("shadow_offset_y", 1)


func _style_stamina_bar() -> void:
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color(0.08, 0.11, 0.14, 0.92)
	bg_sb.set_border_width_all(1)
	bg_sb.border_color = Color(0.28, 0.36, 0.42, 0.7)
	bg_sb.set_corner_radius_all(3)
	dash_bar.add_theme_stylebox_override("background", bg_sb)

	var fill_sb := StyleBoxFlat.new()
	fill_sb.bg_color = Color(0.24, 0.84, 0.62, 1.0)
	fill_sb.set_corner_radius_all(3)
	dash_bar.add_theme_stylebox_override("fill", fill_sb)

	if mana_bar:
		var mp_bg := StyleBoxFlat.new()
		mp_bg.bg_color = Color(0.07, 0.09, 0.18, 0.92)
		mp_bg.set_border_width_all(1)
		mp_bg.border_color = Color(0.28, 0.46, 0.78, 0.78)
		mp_bg.set_corner_radius_all(3)
		mana_bar.add_theme_stylebox_override("background", mp_bg)

		var mp_fill := StyleBoxFlat.new()
		mp_fill.bg_color = Color(0.26, 0.58, 1.0, 1.0)
		mp_fill.set_corner_radius_all(3)
		mana_bar.add_theme_stylebox_override("fill", mp_fill)

	if xp_bar:
		var xp_bg := StyleBoxFlat.new()
		xp_bg.bg_color = Color(0.08, 0.07, 0.14, 0.92)
		xp_bg.set_border_width_all(1)
		xp_bg.border_color = Color(0.74, 0.62, 0.28, 0.60)
		xp_bg.set_corner_radius_all(4)
		xp_bar.add_theme_stylebox_override("background", xp_bg)

		var xp_fill := StyleBoxFlat.new()
		xp_fill.bg_color = Color(0.96, 0.78, 0.28, 1.0)
		xp_fill.set_corner_radius_all(4)
		xp_bar.add_theme_stylebox_override("fill", xp_fill)

	if ranged_bar:
		var rg_bg := StyleBoxFlat.new()
		rg_bg.bg_color = Color(0.07, 0.07, 0.13, 0.92)
		rg_bg.set_border_width_all(1)
		rg_bg.border_color = Color(0.50, 0.56, 0.74, 0.55)
		rg_bg.set_corner_radius_all(4)
		ranged_bar.add_theme_stylebox_override("background", rg_bg)

		var rg_fill := StyleBoxFlat.new()
		rg_fill.bg_color = Color(0.68, 0.56, 1.0, 1.0)
		rg_fill.set_corner_radius_all(4)
		ranged_bar.add_theme_stylebox_override("fill", rg_fill)


func _process(delta: float) -> void:
	var touch_on: bool = GameState.is_touch_controls_active()
	var player: Player = _get_local_player()
	if player:
		var stam_cur: float = player.get_stamina()
		var stam_max: float = player.get_max_stamina()
		var bow_drawing: bool = player.is_bow_drawing()
		var sprinting: bool = player.is_sprinting()
		var bow_draw_pct: int = int(round(player.get_bow_draw_ratio() * 100.0))
		var stam_exhausted: bool = player.is_stamina_exhausted()
		dash_bar.value = player.get_stamina_ratio() * 100.0
		if _stamina_flair_bar:
			_stamina_flair_bar.set_ratio(player.get_stamina_ratio())
			var flair_col: Color = Color(1.0, 0.84, 0.32, 1.0) if bow_drawing else Color(0.36, 0.96, 0.84, 1.0)
			_stamina_flair_bar.set_state(player.is_stamina_flashing() or stam_exhausted, bow_drawing or sprinting, flair_col)
		if stam_exhausted:
			dash_label.text = "Stamina: %d / %d (Exhausted — Recovering...)" % [int(round(stam_cur)), int(round(stam_max))]
		elif bow_drawing:
			dash_label.text = "Stamina: %d / %d (Holding Bow!)" % [int(round(stam_cur)), int(round(stam_max))]
		elif sprinting:
			dash_label.text = "Stamina: %d / %d (Sprinting!)" % [int(round(stam_cur)), int(round(stam_max))]
		elif touch_on:
			dash_label.text = "Stamina: %d / %d" % [int(round(stam_cur)), int(round(stam_max))]
		else:
			dash_label.text = "Stamina: %d / %d (Hold Shift Sprint | 2× Shift Dash)" % [int(round(stam_cur)), int(round(stam_max))]
		if stam_exhausted or player.is_stamina_flashing():
			dash_label.add_theme_color_override("font_color", Color(1.0, 0.34, 0.30, 1.0))
		elif bow_drawing:
			dash_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.32, 1.0))
		elif sprinting:
			dash_label.add_theme_color_override("font_color", Color(0.42, 0.98, 0.88, 1.0))
		elif stam_cur < player.dash_stamina_cost:
			dash_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36, 1.0))
		else:
			dash_label.add_theme_color_override("font_color", Color(0.76, 0.96, 0.88, 1.0))

		var mp_cur: float = player.get_mana()
		var mp_max: float = player.get_max_mana()
		var mp_reg: float = player.get_effective_mana_regen()
		var mp_sum: Dictionary = player.get_active_spell_cost_summary()
		var spell_charging: bool = player.is_spell_charging()
		var spell_charge_pct: int = int(round(player.get_spell_charge_ratio() * 100.0))
		var mp_spent: int = int(round(player.get_spell_charge_mana_spent()))
		var mp_full: int = int(round(player.get_spell_charge_full_cost()))
		if mana_bar:
			mana_bar.value = player.get_mana_ratio() * 100.0
		if _mana_flair_bar:
			_mana_flair_bar.set_ratio(player.get_mana_ratio())
			_mana_flair_bar.set_state(player.is_mana_flashing(), spell_charging, Color(0.76, 0.56, 1.0, 1.0))
		if mana_label:
			if player.is_mana_flashing():
				mana_label.text = "Mana: %d / %d (Not Enough Mana!)" % [int(round(mp_cur)), int(round(mp_max))]
				mana_label.add_theme_color_override("font_color", Color(1.0, 0.34, 0.56, 1.0))
			elif spell_charging:
				mana_label.text = "Mana: %d / %d (Channeling %d/%d MP)" % [int(round(mp_cur)), int(round(mp_max)), mp_spent, mp_full]
				mana_label.add_theme_color_override("font_color", Color(0.76, 0.58, 1.0, 1.0))
			else:
				mana_label.text = "Mana: %d / %d" % [int(round(mp_cur)), int(round(mp_max))] if touch_on else "Mana: %d / %d (+%.0f/s | M Potion)" % [int(round(mp_cur)), int(round(mp_max)), mp_reg]
				if not bool(mp_sum.get("can_start_primary", true)):
					mana_label.add_theme_color_override("font_color", Color(0.98, 0.62, 0.78, 1.0))
				else:
					mana_label.add_theme_color_override("font_color", Color(0.62, 0.84, 1.0, 1.0))

		if bow_drawing:
			ranged_bar.value = player.get_bow_draw_ratio() * 100.0
		elif spell_charging:
			ranged_bar.value = player.get_spell_charge_ratio() * 100.0
		else:
			ranged_bar.value = player.get_ranged_ready_ratio() * 100.0
		var cm: Dictionary = player.get_combat_mode_summary()
		var w_class: String = str(cm["weapon_class"])
		var w_tag: String = w_class.to_upper()
		var bow_ring_tag: String = str(cm.get("bow_ring_tag", ""))
		var bow_ring_col: Color = cm.get("bow_ring_color", Color(0.95, 0.86, 0.62, 1.0))
		var melee_ring_tag: String = str(cm.get("melee_ring_tag", ""))
		var melee_ring_col: Color = cm.get("melee_ring_color", Color(0.95, 0.86, 0.62, 1.0))
		var pitch_deg: int = int(round(float(cm["pitch_deg"])))
		var pitch_txt: String = "  |  Aim %+d°" % pitch_deg if abs(pitch_deg) >= 3 else ""
		if bow_drawing:
			var draw_mode: String = "VOLLEY" if player.is_bow_draw_volley() else "ARROW"
			var state_txt: String = "FULL DRAW!" if bow_draw_pct >= 98 else ("DRAWING %d%%" % bow_draw_pct)
			var ring_suffix: String = ("  [%s]" % bow_ring_tag) if not bow_ring_tag.is_empty() else ""
			ranged_label.text = "BOW %s: %s%s%s" % [draw_mode, state_txt, ring_suffix, pitch_txt]
			ranged_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.36, 1.0) if bow_draw_pct >= 98 else bow_ring_col.lerp(Color.WHITE, 0.25))
		elif spell_charging:
			var chg_mode: String = "BURST" if player.is_spell_charge_burst() else "SPELL"
			var chg_state: String = ("FULL CHARGE! (%d/%d MP)" % [mp_spent, mp_full]) if spell_charge_pct >= 98 else ("CHARGING %d%% (%d/%d MP)" % [spell_charge_pct, mp_spent, mp_full])
			ranged_label.text = "%s %s: %s%s" % [_last_spell_label.to_upper(), chg_mode, chg_state, pitch_txt]
			ranged_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.42, 1.0) if spell_charge_pct >= 98 else _last_spell_color.lerp(Color.WHITE, 0.30))
		elif bool(cm["can_cast"]):
			var int_lbl: String = str(mp_sum.get("intensity_label", "Light"))
			var p_min: int = int(mp_sum.get("min_primary_cost", 4))
			var p_cost: int = int(mp_sum.get("primary_cost", 8))
			var b_min: int = int(mp_sum.get("min_burst_cost", p_min))
			var b_cost: int = int(mp_sum.get("burst_cost", p_cost))
			var cost_txt: String = ("%d-%d / %d-%d MP" % [p_min, p_cost, b_min, b_cost]) if (w_class in ["staff", "wand"] and b_cost != p_cost) else ("%d-%d MP" % [p_min, p_cost])
			if touch_on:
				ranged_label.text = "%s | %s · %s (%s)%s" % [w_tag, _last_spell_label, int_lbl, cost_txt, pitch_txt]
			else:
				ranged_label.text = "%s: %s / %s [%s · %s · %s]%s" % [w_tag, str(cm["lmb"]), str(cm["rmb"]), _last_spell_label, int_lbl, cost_txt, pitch_txt]
			var sp_lbl_col: Color = _last_spell_color.lerp(Color.WHITE, 0.25) if bool(mp_sum.get("can_start_primary", true)) else Color(1.0, 0.52, 0.58, 1.0)
			ranged_label.add_theme_color_override("font_color", sp_lbl_col)
		elif w_class == "bow" and not bow_ring_tag.is_empty():
			ranged_label.text = "%s: %s / %s [%s]%s" % [w_tag, str(cm["lmb"]), str(cm["rmb"]), bow_ring_tag, pitch_txt]
			ranged_label.add_theme_color_override("font_color", bow_ring_col.lerp(Color.WHITE, 0.25))
		elif not (w_class in ["bow", "staff", "wand"]) and not melee_ring_tag.is_empty():
			ranged_label.text = "%s: %s / %s [%s]%s" % [w_tag, str(cm["lmb"]), str(cm["rmb"]), melee_ring_tag, pitch_txt]
			ranged_label.add_theme_color_override("font_color", melee_ring_col.lerp(Color.WHITE, 0.25))
		else:
			ranged_label.text = "%s: %s / %s%s" % [w_tag, str(cm["lmb"]), str(cm["rmb"]), pitch_txt] if touch_on else "%s: %s / %s (Equip Staff/Wand for Spells)%s" % [w_tag, str(cm["lmb"]), str(cm["rmb"]), pitch_txt]
			ranged_label.add_theme_color_override("font_color", Color(0.95, 0.86, 0.62, 1.0))
		var status_parts: Array = []
		var status_col: Color = Color(1.0, 0.65, 0.2, 1.0)
		var fury_left: float = player.get_fury_time_left()
		if fury_left > 0.0:
			status_parts.append("Fury Elixir: %.1fs (+45%% DMG)" % fury_left)
		var debuffs: Array = player.get_active_status_entries()
		for db in debuffs:
			status_parts.append(str(db["text"]))
			status_col = db["color"]
		if not status_parts.is_empty():
			buff_label.visible = true
			buff_label.text = "  |  ".join(status_parts)
			buff_label.add_theme_color_override("font_color", status_col)
		else:
			buff_label.visible = false

	if _banner_timer > 0.0:
		_banner_timer -= delta
		if _banner_timer <= 0.0:
			banner_container.visible = false

	if tooltip_panel.visible:
		if touch_on or (not inventory_overlay.visible and not merchant_overlay.visible):
			tooltip_panel.visible = false
		else:
			_position_tooltip_at_mouse()

	_sync_crosshair()


func _sync_crosshair() -> void:
	var settings_open: bool = _settings_overlay != null and _settings_overlay.visible
	var bench_open: bool = _training_bench_overlay != null and _training_bench_overlay.visible
	var any_modal: bool = level_up_overlay.visible or inventory_overlay.visible or merchant_overlay.visible or pause_overlay.visible or settings_open or bench_open or difficulty_overlay.visible or game_over_overlay.visible
	crosshair_container.visible = GameState.first_person_camera and not any_modal
	if _mobile_controls:
		_mobile_controls.set_modal_blocked(any_modal)


func _position_tooltip_at_mouse() -> void:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var m_pos: Vector2 = get_viewport().get_mouse_position()
	var tip_size: Vector2 = tooltip_panel.size
	var target: Vector2 = m_pos + Vector2(18.0, 14.0)
	if target.x + tip_size.x > vp_size.x - 10.0:
		target.x = m_pos.x - tip_size.x - 14.0
	if target.y + tip_size.y > vp_size.y - 10.0:
		target.y = m_pos.y - tip_size.y - 14.0
	tooltip_panel.global_position = Vector2(maxf(8.0, target.x), maxf(8.0, target.y))


func _unhandled_input(event: InputEvent) -> void:
	if level_up_overlay.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_1:
				_select_choice(0)
				get_viewport().set_input_as_handled()
			elif event.keycode == KEY_2:
				_select_choice(1)
				get_viewport().set_input_as_handled()
			elif event.keycode == KEY_3:
				_select_choice(2)
				get_viewport().set_input_as_handled()
			elif event.keycode == KEY_R:
				_on_reroll_level_up_pressed()
				get_viewport().set_input_as_handled()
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

	if _settings_overlay and _settings_overlay.visible:
		if event.is_action_pressed("pause_game"):
			_close_settings_to_pause()
			get_viewport().set_input_as_handled()
		return

	if merchant_overlay.visible:
		if event.is_action_pressed("pause_game") or event.is_action_pressed("interact") or event.is_action_pressed("toggle_inventory"):
			_close_merchant_shop()
			get_viewport().set_input_as_handled()
		return

	if pause_overlay.visible and event.is_action_pressed("restart_level"):
		_on_restart_pressed()
		get_viewport().set_input_as_handled()
		return

	if GameState.training_grounds_active and event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_T:
		if not inventory_overlay.visible and not pause_overlay.visible and not merchant_overlay.visible:
			if _training_bench_overlay and _training_bench_overlay.visible:
				_close_training_bench()
			else:
				_open_training_bench()
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("toggle_camera") and not inventory_overlay.visible and not pause_overlay.visible and not merchant_overlay.visible and not (_training_bench_overlay != null and _training_bench_overlay.visible):
		_on_toggle_camera_pressed()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("toggle_inventory"):
		if _training_bench_overlay and _training_bench_overlay.visible:
			_close_training_bench()
		if inventory_overlay.visible:
			_close_inventory()
		else:
			pause_overlay.visible = false
			_open_inventory()
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("pause_game"):
		if _training_bench_overlay and _training_bench_overlay.visible:
			_close_training_bench()
		elif inventory_overlay.visible:
			_close_inventory()
		elif pause_overlay.visible:
			_close_pause_menu()
		else:
			_open_pause_menu()
		get_viewport().set_input_as_handled()


func _on_toggle_camera_pressed() -> void:
	var is_fp: bool = GameState.toggle_camera_mode()
	var mode_name: String = "First-Person" if is_fp else "Isometric"
	GameState.log_event("Camera switched to %s mode (Press V to toggle)." % mode_name)
	_show_banner("CAMERA: %s" % mode_name.to_upper(), Color(0.62, 0.92, 1.0, 1.0), 1.5)
	_refresh_pause_camera_label()


func _on_camera_mode_changed(_is_first_person: bool) -> void:
	_refresh_pause_camera_label()
	_sync_crosshair()


func _refresh_pause_camera_label() -> void:
	var mode_txt: String = "First-Person" if GameState.first_person_camera else "Isometric"
	pause_camera_button.text = ("Camera: %s" % mode_txt) if GameState.is_touch_controls_active() else ("Camera: %s (V to switch)" % mode_txt)


func _open_pause_menu() -> void:
	tooltip_panel.visible = false
	if _settings_overlay:
		_settings_overlay.visible = false
	var player: Player = _get_local_player()
	var lvl: int = player.progression.level if (player and player.progression) else 1
	var z_name: String = GameState.current_zone_name if not GameState.current_zone_name.is_empty() else "Hall of Awakening"
	var diff_name: String = str(GameState.get_difficulty_info()["name"])
	pause_status_label.text = "Room %d/%d: %s [%s]  |  Lv %d  |  Treasury: %dg" % [GameState.current_level_index, GameState.get_active_run_rooms(), z_name, diff_name, lvl, GameState.banked_gold]
	pause_difficulty_button.text = "Difficulty: %s (Unlocked: %d/4)" % [diff_name, GameState.highest_unlocked_difficulty]
	_refresh_pause_camera_label()
	_refresh_pause_fov_ui()
	_refresh_pause_audio_label()
	pause_overlay.visible = true
	get_tree().paused = true


func _close_pause_menu() -> void:
	pause_overlay.visible = false
	if _settings_overlay:
		_settings_overlay.visible = false
	if not level_up_overlay.visible and not inventory_overlay.visible and not merchant_overlay.visible and not difficulty_overlay.visible:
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
	tooltip_panel.visible = false
	_set_inventory_visible(false)
	_set_merchant_visible(false)
	pause_overlay.visible = false

	var next_loop: int = GameState.current_run_loop + 1
	var next_hp_pct: int = (next_loop - 1) * 35
	var next_dmg_pct: int = (next_loop - 1) * 25
	var next_spd_pct: int = mini(35, (next_loop - 1) * 6)

	if newly_unlocked_tier > 0:
		var unlocked_name: String = str(GameState.get_difficulty_info(newly_unlocked_tier)["name"]).to_upper()
		diff_title_label.text = "RUN %d COMPLETE! %s DIFFICULTY UNLOCKED!" % [GameState.current_run_loop, unlocked_name]
		diff_subtitle_label.text = "Keep going into harder Run %d (+%d%% HP, +%d%% DMG, +%d%% SPD) or claim Victory & return to Main Menu!" % [next_loop, next_hp_pct, next_dmg_pct, next_spd_pct]
	elif can_continue_gear:
		diff_title_label.text = "RUN %d COMPLETE — KEEP GOING OR CLAIM VICTORY!" % GameState.current_run_loop
		diff_subtitle_label.text = "Continue into Run %d (+%d%% HP, +%d%% DMG, +%d%% SPD) or return to Main Menu for your Victory Scene:" % [next_loop, next_hp_pct, next_dmg_pct, next_spd_pct]
	else:
		diff_title_label.text = "DIFFICULTY TIERS (%d / %d Unlocked)" % [GameState.highest_unlocked_difficulty, GameState.DIFFICULTY_TIERS.size()]
		diff_subtitle_label.text = "Beat a %d-room dungeon run to unlock the next Difficulty Tier (starts a fresh run):" % GameState.get_active_run_rooms()

	keep_gear_check.visible = false
	keep_gear_check.button_pressed = false
	diff_victory_button.visible = can_continue_gear
	diff_cancel_button.text = "Stay in Boss Room" if can_continue_gear else "Cancel"

	for child in diff_buttons_vbox.get_children():
		child.queue_free()

	if can_continue_gear:
		var cur_tier: int = GameState.current_difficulty_tier
		var cur_name: String = str(GameState.get_difficulty_info(cur_tier)["name"])
		var endless_btn: Button = Button.new()
		endless_btn.custom_minimum_size = Vector2(0, 48)
		endless_btn.text = "KEEP GOING — RUN %d (%s | +%d%% HP, +%d%% DMG, +%d%% SPD)" % [next_loop, cur_name, next_hp_pct, next_dmg_pct, next_spd_pct]
		endless_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.62, 1.0))
		endless_btn.pressed.connect(func() -> void: _select_difficulty_tier(cur_tier, true))
		diff_buttons_vbox.add_child(endless_btn)

	for tier_info in GameState.DIFFICULTY_TIERS:
		var t_num: int = int(tier_info["tier"])
		var t_name: String = str(tier_info["name"])
		var t_col: Color = tier_info["color"]
		var is_unlocked: bool = t_num <= GameState.highest_unlocked_difficulty

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 40)
		btn.disabled = not is_unlocked

		if is_unlocked:
			var badge: String = ""
			if t_num == newly_unlocked_tier:
				badge = " [NEW!]"
			elif t_num == GameState.current_difficulty_tier:
				badge = " [CURRENT]"
			var prefix: String = "Keep Going on " if can_continue_gear else ""
			btn.text = "%sTier %d: %s%s — %s" % [prefix, t_num, t_name, badge, str(tier_info["summary"])]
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


func _on_diff_victory_pressed() -> void:
	difficulty_overlay.visible = false
	get_tree().paused = false
	GameState.request_victory_menu()


func _select_difficulty_tier(tier: int, _allow_keep: bool) -> void:
	difficulty_overlay.visible = false
	get_tree().paused = false
	GameState.choose_next_difficulty(tier, false)


func _close_difficulty_menu() -> void:
	difficulty_overlay.visible = false
	if not level_up_overlay.visible and not inventory_overlay.visible and not merchant_overlay.visible and not pause_overlay.visible:
		get_tree().paused = false


func _set_inventory_visible(vis: bool) -> void:
	if inventory_overlay:
		inventory_overlay.visible = vis
	if _inventory_backdrop:
		_inventory_backdrop.visible = vis


func _set_merchant_visible(vis: bool) -> void:
	if merchant_overlay:
		merchant_overlay.visible = vis
	if _merchant_backdrop:
		_merchant_backdrop.visible = vis


func _get_fullscreenish_panel_size() -> Vector2:
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	return Vector2(
		clampf(vp_size.x * 0.90, 660.0, 1480.0),
		clampf(vp_size.y * 0.88, 460.0, 940.0)
	)


func _resize_fullscreenish_modals() -> void:
	var target_sz: Vector2 = _get_fullscreenish_panel_size()
	if _inventory_panel:
		_inventory_panel.custom_minimum_size = target_sz
	if _merchant_panel:
		_merchant_panel.custom_minimum_size = target_sz
	if hero_preview_rect:
		var compact: bool = target_sz.y < 560.0 or target_sz.x < 880.0
		hero_preview_rect.custom_minimum_size = Vector2(128, 128) if compact else Vector2(168, 168)


func _open_inventory() -> void:
	tooltip_panel.visible = false
	_set_merchant_visible(false)
	_clear_touch_inv_selection()
	var player: Player = _get_local_player()
	if player and player.inventory:
		_last_inv_snapshot = player.inventory.get_snapshot()
	_resize_fullscreenish_modals()
	_refresh_inventory_panel()
	var was_open: bool = inventory_overlay.visible
	_set_inventory_visible(true)
	get_tree().paused = true
	if not was_open:
		_animate_modal_entrance(_inventory_backdrop, _inventory_panel)


func _close_inventory() -> void:
	tooltip_panel.visible = false
	_clear_touch_inv_selection()
	_set_inventory_visible(false)
	if not level_up_overlay.visible and not merchant_overlay.visible and not pause_overlay.visible and not difficulty_overlay.visible:
		get_tree().paused = false


func _on_merchant_open_requested(merchant_name: String) -> void:
	if level_up_overlay.visible or game_over_overlay.visible or difficulty_overlay.visible:
		return
	_active_merchant_name = merchant_name
	_open_merchant_shop()


func _open_merchant_shop() -> void:
	tooltip_panel.visible = false
	_set_inventory_visible(false)
	pause_overlay.visible = false
	_selected_merchant_sell_idx = -1
	var player: Player = _get_local_player()
	if player and player.inventory:
		_last_inv_snapshot = player.inventory.get_snapshot()
	_resize_fullscreenish_modals()
	merchant_feedback_label.text = "\"Browse my elemental-warding wares or sell your spare dungeon spoils!\""
	merchant_feedback_label.add_theme_color_override("font_color", Color(0.92, 0.88, 0.68, 1.0))
	_refresh_merchant_panel()
	var was_open: bool = merchant_overlay.visible
	_set_merchant_visible(true)
	get_tree().paused = true
	if not was_open:
		_animate_modal_entrance(_merchant_backdrop, _merchant_panel, _merchant_card_nodes if _merchant_tab == "buy" else _merchant_sell_card_nodes)


func _close_merchant_shop() -> void:
	tooltip_panel.visible = false
	_selected_merchant_sell_idx = -1
	_set_merchant_visible(false)
	if not level_up_overlay.visible and not inventory_overlay.visible and not pause_overlay.visible and not difficulty_overlay.visible:
		get_tree().paused = false


func _make_ornate_frame_style(
	border_col: Color = Color(0.98, 0.78, 0.30, 0.85),
	shadow_col: Color = Color(0.95, 0.72, 0.20, 0.24),
	pad_h: int = 24,
	pad_v: int = 18
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.065, 0.125, 0.96)
	sb.border_width_left = 2
	sb.border_width_top = 3
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = border_col
	sb.corner_radius_top_left = 18
	sb.corner_radius_top_right = 18
	sb.corner_radius_bottom_left = 18
	sb.corner_radius_bottom_right = 18
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.shadow_color = shadow_col
	sb.shadow_size = 24
	sb.shadow_offset = Vector2(0, 8)
	return sb


func _make_ornate_card_style(
	accent: Color,
	bg_col: Color,
	top_border: int = 4,
	corner_r: int = 12,
	shadow_alpha: float = 0.16,
	shadow_sz: int = 10
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_width_left = 2
	sb.border_width_top = top_border
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = accent
	sb.corner_radius_top_left = corner_r
	sb.corner_radius_top_right = corner_r
	sb.corner_radius_bottom_left = corner_r
	sb.corner_radius_bottom_right = corner_r
	if shadow_alpha > 0.0:
		sb.shadow_color = Color(accent.r, accent.g, accent.b, shadow_alpha)
		sb.shadow_size = shadow_sz
		sb.shadow_offset = Vector2(0, 4)
	return sb


func _make_stats_pill_style() -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.11, 0.18, 0.90)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.55, 0.58, 0.74, 0.36)
	sb.corner_radius_top_left = 9
	sb.corner_radius_top_right = 9
	sb.corner_radius_bottom_left = 9
	sb.corner_radius_bottom_right = 9
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	return sb


func _make_gold_divider() -> ColorRect:
	var div: ColorRect = ColorRect.new()
	div.custom_minimum_size = Vector2(0, 2)
	div.color = Color(0.98, 0.78, 0.30, 0.32)
	return div


func _style_ornate_button(btn: Button, accent: Color = Color(0.95, 0.76, 0.34, 1.0), active: bool = false) -> void:
	if btn == null:
		return
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var sb_norm: StyleBoxFlat = StyleBoxFlat.new()
	sb_norm.bg_color = Color(0.24, 0.18, 0.36, 0.98) if active else Color(0.14, 0.12, 0.22, 0.94)
	sb_norm.border_width_left = 1
	sb_norm.border_width_top = 2 if active else 1
	sb_norm.border_width_right = 1
	sb_norm.border_width_bottom = 1
	sb_norm.border_color = accent if active else Color(accent.r, accent.g, accent.b, 0.55)
	sb_norm.corner_radius_top_left = 9
	sb_norm.corner_radius_top_right = 9
	sb_norm.corner_radius_bottom_left = 9
	sb_norm.corner_radius_bottom_right = 9
	sb_norm.content_margin_left = 14
	sb_norm.content_margin_right = 14
	sb_norm.content_margin_top = 6
	sb_norm.content_margin_bottom = 6
	if active:
		sb_norm.shadow_color = Color(accent.r, accent.g, accent.b, 0.26)
		sb_norm.shadow_size = 10
		sb_norm.shadow_offset = Vector2(0, 2)
	var sb_hover: StyleBoxFlat = sb_norm.duplicate()
	sb_hover.bg_color = Color(0.28, 0.21, 0.42, 0.98)
	sb_hover.border_color = accent.lerp(Color.WHITE, 0.24)
	var sb_dis: StyleBoxFlat = sb_norm.duplicate()
	sb_dis.bg_color = Color(0.10, 0.095, 0.14, 0.55)
	sb_dis.border_color = Color(0.38, 0.38, 0.46, 0.28)
	sb_dis.shadow_size = 0
	btn.add_theme_stylebox_override("normal", sb_norm)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb_hover)
	btn.add_theme_stylebox_override("disabled", sb_dis)
	btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.68, 1.0) if active else Color(0.92, 0.88, 0.76, 1.0))


func _animate_modal_entrance(backdrop: ColorRect, panel: Control, cards: Array = []) -> void:
	if backdrop:
		backdrop.modulate.a = 0.0
		var b_tw: Tween = create_tween()
		b_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		b_tw.tween_property(backdrop, "modulate:a", 1.0, 0.16)
	if panel:
		panel.modulate.a = 0.0
		var p_tw: Tween = create_tween()
		p_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		p_tw.tween_property(panel, "modulate:a", 1.0, 0.18)
	for i in range(cards.size()):
		var card: Control = cards[i] as Control
		if card == null or not is_instance_valid(card):
			continue
		card.modulate.a = 0.0
		card.scale = Vector2(0.88, 0.88)
		var delay_s: float = float(i) * 0.045
		var tw: Tween = create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.set_parallel(true)
		tw.tween_property(card, "modulate:a", 1.0, 0.16).set_delay(delay_s)
		tw.tween_property(card, "scale", Vector2.ONE, 0.22).set_delay(delay_s).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _setup_inventory_flair_ui() -> void:
	if inventory_overlay == null:
		return
	_inventory_panel = inventory_overlay.get_node_or_null("InventoryPanel") as PanelContainer
	var inv_margin: MarginContainer = inventory_overlay.get_node_or_null("InventoryPanel/InvMargin") as MarginContainer
	if _inventory_panel == null or inventory_vbox == null:
		return

	_inventory_backdrop = ColorRect.new()
	_inventory_backdrop.name = "InventoryBackdrop"
	_inventory_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_inventory_backdrop.color = Color(0.03, 0.025, 0.07, 0.78)
	_inventory_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_inventory_backdrop.visible = false
	add_child(_inventory_backdrop)
	move_child(_inventory_backdrop, inventory_overlay.get_index())

	_inventory_panel.add_theme_stylebox_override("panel", _make_ornate_frame_style())
	_inventory_panel.custom_minimum_size = Vector2(740, 560)
	if inv_margin:
		inv_margin.add_theme_constant_override("margin_left", 0)
		inv_margin.add_theme_constant_override("margin_top", 0)
		inv_margin.add_theme_constant_override("margin_right", 0)
		inv_margin.add_theme_constant_override("margin_bottom", 0)
	inventory_vbox.add_theme_constant_override("separation", 10)

	var inv_title: Label = inventory_vbox.get_node_or_null("InvTitleLabel") as Label
	if inv_title:
		inv_title.text = "INVENTORY  &  ARMORY"
		inv_title.add_theme_font_size_override("font_size", 24)
		inv_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56, 1.0))
		inv_title.add_theme_color_override("font_shadow_color", Color(0.45, 0.24, 0.02, 0.85))
		inv_title.add_theme_constant_override("shadow_offset_y", 2)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "EQUIP WEAPONS, ARMOR & RELICS TO FORGE YOUR BUILD"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 11)
	sub_lbl.add_theme_color_override("font_color", Color(0.76, 0.78, 0.90, 0.90))
	inventory_vbox.add_child(sub_lbl)
	inventory_vbox.move_child(sub_lbl, 1)

	var div: ColorRect = _make_gold_divider()
	inventory_vbox.add_child(div)
	inventory_vbox.move_child(div, 2)

	# Wrap InvStatsLabel inside a matching dark stats pill
	if inv_stats_label and inv_stats_label.get_parent() == inventory_vbox:
		var stats_idx: int = inv_stats_label.get_index()
		var stats_pill: PanelContainer = PanelContainer.new()
		stats_pill.add_theme_stylebox_override("panel", _make_stats_pill_style())
		inventory_vbox.add_child(stats_pill)
		inventory_vbox.move_child(stats_pill, stats_idx)
		inventory_vbox.remove_child(inv_stats_label)
		stats_pill.add_child(inv_stats_label)
		inv_stats_label.add_theme_font_size_override("font_size", 12)
		inv_stats_label.add_theme_color_override("font_color", Color(0.88, 0.90, 0.96, 1.0))

	# Fullscreenish 2-column body: Left = Hero Showcase + Equipped Gear, Right = Spacious Backpack
	var eq_row: HBoxContainer = inventory_vbox.get_node_or_null("EquipmentRow") as HBoxContainer
	var bag_center: CenterContainer = inventory_vbox.get_node_or_null("BagCenter") as CenterContainer
	if eq_row and bag_center:
		var insert_idx: int = eq_row.get_index()
		var body_hbox: HBoxContainer = HBoxContainer.new()
		body_hbox.name = "InventoryBodyColumns"
		body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body_hbox.add_theme_constant_override("separation", 18)
		inventory_vbox.add_child(body_hbox)
		inventory_vbox.move_child(body_hbox, insert_idx)

		# Left column: Hero Paperdoll + Equipped 6-Slot Armory
		var left_col: VBoxContainer = VBoxContainer.new()
		left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		left_col.size_flags_stretch_ratio = 0.92
		left_col.add_theme_constant_override("separation", 14)
		body_hbox.add_child(left_col)

		var preview_vbox: VBoxContainer = eq_row.get_node_or_null("PreviewVBox") as VBoxContainer
		if preview_vbox:
			var preview_card: PanelContainer = PanelContainer.new()
			preview_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var p_sb: StyleBoxFlat = _make_ornate_card_style(Color(0.95, 0.76, 0.34, 0.68), Color(0.10, 0.095, 0.17, 0.96), 4, 14, 0.16, 12)
			p_sb.content_margin_left = 16
			p_sb.content_margin_right = 16
			p_sb.content_margin_top = 12
			p_sb.content_margin_bottom = 10
			preview_card.add_theme_stylebox_override("panel", p_sb)
			left_col.add_child(preview_card)
			eq_row.remove_child(preview_vbox)
			preview_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
			preview_card.add_child(preview_vbox)
			hero_preview_rect.custom_minimum_size = Vector2(168, 168)
			preview_caption_label.add_theme_font_size_override("font_size", 13)

		var eq_vbox: VBoxContainer = eq_row.get_node_or_null("EquippedVBox") as VBoxContainer
		if eq_vbox:
			var eq_card: PanelContainer = PanelContainer.new()
			eq_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			eq_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
			var e_sb: StyleBoxFlat = _make_ornate_card_style(Color(0.62, 0.66, 0.84, 0.45), Color(0.095, 0.09, 0.16, 0.94), 3, 14, 0.08, 8)
			e_sb.content_margin_left = 16
			e_sb.content_margin_right = 16
			e_sb.content_margin_top = 12
			e_sb.content_margin_bottom = 12
			eq_card.add_theme_stylebox_override("panel", e_sb)
			left_col.add_child(eq_card)
			eq_row.remove_child(eq_vbox)
			eq_card.add_child(eq_vbox)
			if equipped_grid:
				equipped_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				equipped_grid.add_theme_constant_override("h_separation", 12)
				equipped_grid.add_theme_constant_override("v_separation", 12)

		eq_row.visible = false

		# Right column: Full-height Ornate Backpack Panel
		var bag_card: PanelContainer = PanelContainer.new()
		bag_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bag_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bag_card.size_flags_stretch_ratio = 1.25
		var b_sb: StyleBoxFlat = _make_ornate_card_style(Color(0.62, 0.66, 0.84, 0.45), Color(0.09, 0.085, 0.15, 0.94), 3, 14, 0.08, 8)
		b_sb.content_margin_left = 18
		b_sb.content_margin_right = 18
		b_sb.content_margin_top = 14
		b_sb.content_margin_bottom = 14
		bag_card.add_theme_stylebox_override("panel", b_sb)
		body_hbox.add_child(bag_card)

		var bag_col_vbox: VBoxContainer = VBoxContainer.new()
		bag_col_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bag_col_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
		bag_col_vbox.add_theme_constant_override("separation", 12)
		bag_card.add_child(bag_col_vbox)

		if bag_header_label and bag_header_label.get_parent() == inventory_vbox:
			inventory_vbox.remove_child(bag_header_label)
			bag_col_vbox.add_child(bag_header_label)
		if bag_center.get_parent() == inventory_vbox:
			inventory_vbox.remove_child(bag_center)
			bag_col_vbox.add_child(bag_center)
		if bag_grid:
			bag_grid.add_theme_constant_override("h_separation", 10)
			bag_grid.add_theme_constant_override("v_separation", 10)

	if equipped_header:
		equipped_header.add_theme_font_size_override("font_size", 12)
		equipped_header.add_theme_color_override("font_color", Color(1.0, 0.88, 0.56, 0.95))
	if bag_header_label:
		bag_header_label.add_theme_font_size_override("font_size", 13)
		bag_header_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.56, 0.95))

	_style_ornate_button(close_inv_button, Color(0.95, 0.76, 0.34, 1.0), false)
	close_inv_button.custom_minimum_size = Vector2(280, 40)
	close_inv_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if _touch_inv_bar:
		_touch_inv_bar.add_theme_stylebox_override("panel", _make_stats_pill_style())
	_style_ornate_button(_touch_inv_primary_btn, Color(0.45, 0.92, 0.68, 1.0), true)
	_style_ornate_button(_touch_inv_remove_btn, Color(1.0, 0.48, 0.42, 1.0), false)
	_resize_fullscreenish_modals()


func _setup_merchant_flair_ui() -> void:
	if merchant_overlay == null:
		return
	_merchant_panel = merchant_overlay.get_node_or_null("MerchantPanel") as PanelContainer
	var merch_margin: MarginContainer = merchant_overlay.get_node_or_null("MerchantPanel/MerchMargin") as MarginContainer
	var merch_vbox: VBoxContainer = merchant_overlay.get_node_or_null("MerchantPanel/MerchMargin/MerchantVBox") as VBoxContainer
	if _merchant_panel == null or merch_vbox == null:
		return

	_merchant_backdrop = ColorRect.new()
	_merchant_backdrop.name = "MerchantBackdrop"
	_merchant_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_merchant_backdrop.color = Color(0.03, 0.025, 0.07, 0.78)
	_merchant_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_merchant_backdrop.visible = false
	add_child(_merchant_backdrop)
	move_child(_merchant_backdrop, merchant_overlay.get_index())

	_merchant_panel.add_theme_stylebox_override("panel", _make_ornate_frame_style())
	_merchant_panel.custom_minimum_size = Vector2(820, 560)
	if merch_margin:
		merch_margin.add_theme_constant_override("margin_left", 0)
		merch_margin.add_theme_constant_override("margin_top", 0)
		merch_margin.add_theme_constant_override("margin_right", 0)
		merch_margin.add_theme_constant_override("margin_bottom", 0)
	merch_vbox.add_theme_constant_override("separation", 10)

	if merchant_title_label:
		merchant_title_label.add_theme_font_size_override("font_size", 24)
		merchant_title_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56, 1.0))
		merchant_title_label.add_theme_color_override("font_shadow_color", Color(0.45, 0.24, 0.02, 0.85))
		merchant_title_label.add_theme_constant_override("shadow_offset_y", 2)

	var div: ColorRect = _make_gold_divider()
	merch_vbox.add_child(div)
	merch_vbox.move_child(div, 1)

	# Wrap MerchantStatsLabel in a dark stats pill
	if merchant_stats_label and merchant_stats_label.get_parent() == merch_vbox:
		var s_idx: int = merchant_stats_label.get_index()
		var stats_pill: PanelContainer = PanelContainer.new()
		stats_pill.add_theme_stylebox_override("panel", _make_stats_pill_style())
		merch_vbox.add_child(stats_pill)
		merch_vbox.move_child(stats_pill, s_idx)
		merch_vbox.remove_child(merchant_stats_label)
		stats_pill.add_child(merchant_stats_label)
		merchant_stats_label.add_theme_font_size_override("font_size", 12)
		merchant_stats_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.58, 1.0))

	if merchant_hint_label:
		merchant_hint_label.add_theme_font_size_override("font_size", 12)
		merchant_hint_label.add_theme_color_override("font_color", Color(0.76, 0.78, 0.90, 0.92))

	if merchant_buy_scroll:
		merchant_buy_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED

	# Wrap sell-tab bag grid in a vertical ScrollContainer so sell cards match the buy screen seamlessly
	if merchant_bag_center and merchant_bag_grid and merchant_bag_grid.get_parent() == merchant_bag_center:
		merchant_bag_center.remove_child(merchant_bag_grid)
		var sell_scroll: ScrollContainer = ScrollContainer.new()
		sell_scroll.name = "MerchantSellScroll"
		sell_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sell_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sell_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var sell_center: CenterContainer = CenterContainer.new()
		sell_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sell_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sell_scroll.add_child(sell_center)
		sell_center.add_child(merchant_bag_grid)
		var merch_idx: int = merchant_bag_center.get_index()
		merch_vbox.add_child(sell_scroll)
		merch_vbox.move_child(sell_scroll, merch_idx)
		merchant_bag_center.visible = false
		merchant_bag_center = sell_center
		# Keep merchant_bag_center pointing to the scroll wrapper's visibility via helper
		sell_scroll.set_meta("is_sell_scroll", true)

	if merchant_feedback_label:
		merchant_feedback_label.add_theme_font_size_override("font_size", 12)

	_style_ornate_button(sell_all_gear_button, Color(1.0, 0.86, 0.36, 1.0), false)
	_style_ornate_button(close_merchant_button, Color(0.95, 0.76, 0.34, 1.0), false)


func _make_slot_style(border_col: Color, fill_col: Color, border_w: int = 2) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = fill_col
	sb.border_color = border_col
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.corner_radius_top_left = 4
	sb.corner_radius_top_right = 4
	sb.corner_radius_bottom_left = 4
	sb.corner_radius_bottom_right = 4
	return sb


func _create_item_slot_box(entry: Dictionary, empty_label: String, is_equipped: bool, bag_idx: int, slot_type: String) -> Button:
	var btn: Button = Button.new()
	var touch_on: bool = GameState.is_touch_controls_active()
	var max_slots: int = int(_last_inv_snapshot.get("max_slots", GameState.get_max_inventory_slots()))
	var panel_sz: Vector2 = _get_fullscreenish_panel_size()
	var compact: bool = panel_sz.y < 560.0 or panel_sz.x < 920.0
	var slot_px: float = 58.0 if (touch_on and max_slots > 12) else (66.0 if compact else 78.0)
	btn.custom_minimum_size = Vector2(slot_px, slot_px)
	btn.pivot_offset = Vector2(slot_px * 0.5, slot_px * 0.5)
	btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn.expand_icon = false
	btn.focus_mode = Control.FOCUS_NONE

	if entry.is_empty():
		var empty_sb: StyleBoxFlat = _make_ornate_card_style(Color(0.30, 0.31, 0.42, 0.75), Color(0.085, 0.085, 0.14, 0.92), 2, 10, 0.0, 0)
		var empty_hover: StyleBoxFlat = _make_ornate_card_style(Color(0.48, 0.50, 0.64, 0.90), Color(0.12, 0.12, 0.19, 0.95), 2, 10, 0.0, 0)
		btn.add_theme_stylebox_override("normal", empty_sb)
		btn.add_theme_stylebox_override("hover", empty_hover)
		btn.add_theme_stylebox_override("pressed", empty_sb)
		btn.text = empty_label
		btn.add_theme_color_override("font_color", Color(0.50, 0.54, 0.66, 0.90))
		btn.add_theme_font_size_override("font_size", 11)
		return btn

	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var rarity: String = str(entry.get("rarity", "common"))
	var r_col: Color = InventoryComponent.get_rarity_color(rarity)
	var fill_col: Color = Color(
		lerpf(0.10, r_col.r, 0.14),
		lerpf(0.095, r_col.g, 0.14),
		lerpf(0.17, r_col.b, 0.14),
		0.96
	)
	var hover_fill: Color = Color(
		lerpf(0.14, r_col.r, 0.24),
		lerpf(0.135, r_col.g, 0.24),
		lerpf(0.24, r_col.b, 0.24),
		0.99
	)

	var is_selected: bool = (
		touch_on
		and (
			(is_equipped and _selected_inv_kind == "equipped" and _selected_inv_slot == slot_type)
			or (not is_equipped and _selected_inv_kind == "bag" and _selected_inv_bag_idx == bag_idx)
		)
	)
	var normal_border: Color = Color(1.0, 0.92, 0.42, 1.0) if is_selected else Color(r_col.r, r_col.g, r_col.b, 0.78)
	var normal_top: int = 5 if is_selected else 4
	var normal_fill: Color = hover_fill if is_selected else fill_col

	btn.add_theme_stylebox_override("normal", _make_ornate_card_style(normal_border, normal_fill, normal_top, 10, 0.16, 8))
	btn.add_theme_stylebox_override("hover", _make_ornate_card_style(r_col.lerp(Color.WHITE, 0.28), hover_fill, 4, 10, 0.36, 14))
	btn.add_theme_stylebox_override("pressed", _make_ornate_card_style(Color.WHITE, hover_fill.lightened(0.08), 4, 10, 0.36, 14))
	btn.icon = InventoryArt.get_item_icon(str(entry["id"]))
	btn.text = ""

	# Stack count badge in bottom-right corner
	var qty: int = int(entry.get("qty", 1))
	if qty > 1:
		var qty_lbl: Label = Label.new()
		qty_lbl.text = str(qty)
		qty_lbl.anchor_left = 1.0
		qty_lbl.anchor_top = 1.0
		qty_lbl.anchor_right = 1.0
		qty_lbl.anchor_bottom = 1.0
		qty_lbl.offset_left = -26.0
		qty_lbl.offset_top = -20.0
		qty_lbl.offset_right = -5.0
		qty_lbl.offset_bottom = -2.0
		qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		qty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		qty_lbl.add_theme_font_size_override("font_size", 12)
		qty_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84, 1.0))
		qty_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
		qty_lbl.add_theme_constant_override("shadow_offset_y", 1)
		btn.add_child(qty_lbl)

	var item_copy: Dictionary = entry.duplicate(true)
	btn.mouse_entered.connect(func() -> void:
		if not GameState.is_touch_controls_active():
			_show_item_tooltip(item_copy, is_equipped)
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2(1.06, 1.06), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		_hide_item_tooltip()
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)

	if touch_on:
		btn.pressed.connect(func() -> void:
			_on_touch_inv_slot_tapped(is_equipped, slot_type, bag_idx)
		)
	else:
		btn.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and ev.pressed:
				var mb: InputEventMouseButton = ev as InputEventMouseButton
				if is_equipped:
					if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_RIGHT:
						_on_unequip_clicked(slot_type)
				else:
					if mb.button_index == MOUSE_BUTTON_LEFT:
						_on_bag_item_clicked(bag_idx)
					elif mb.button_index == MOUSE_BUTTON_RIGHT:
						_on_remove_bag_item_clicked(bag_idx)
		)
	return btn


func _show_item_tooltip(entry: Dictionary, is_equipped: bool, is_merchant_mode: bool = false, buy_price: int = 0) -> void:
	var rarity: String = str(entry.get("rarity", "common"))
	var item_type: String = str(entry.get("type", "consumable"))
	var r_col: Color = InventoryComponent.get_rarity_color(rarity)
	var sell_val: int = InventoryComponent.get_sell_value(str(entry.get("id", "")))

	var tip_sb: StyleBoxFlat = _make_ornate_card_style(r_col, Color(0.07, 0.065, 0.125, 0.98), 4, 12, 0.28, 14)
	tooltip_panel.add_theme_stylebox_override("panel", tip_sb)

	var qty: int = int(entry.get("qty", 1))
	var qty_suffix: String = " x%d" % qty if qty > 1 else ""
	tooltip_name_label.text = str(entry["name"]) + qty_suffix
	tooltip_name_label.add_theme_color_override("font_color", r_col)

	var def_full: Dictionary = InventoryComponent.get_item_def(str(entry.get("id", "")))
	var type_label: String = item_type.to_upper()
	if item_type == "weapon":
		type_label = str(def_full.get("weapon_class", "weapon")).to_upper()
	elif item_type == "relic":
		type_label = "CHARM / RELIC"
	var focus_badge: String = " • SPELL FOCUS" if bool(def_full.get("enables_spells", false)) else ""
	tooltip_rarity_label.text = "%s %s%s" % [rarity.to_upper(), type_label, focus_badge]
	tooltip_rarity_label.add_theme_color_override("font_color", r_col.lerp(Color.WHITE, 0.25))

	if buy_price > 0:
		tooltip_desc_label.text = "%s\nPrice: %dg  |  Sell Value: %dg" % [str(entry.get("description", "")), buy_price, sell_val]
		tooltip_hint_label.text = "Click: Buy for %dg" % buy_price
	else:
		tooltip_desc_label.text = "%s\nSell Value: %dg" % [str(entry.get("description", "")), sell_val]
		if is_merchant_mode:
			tooltip_hint_label.text = "Click: Sell 1 for +%dg" % sell_val
		elif is_equipped:
			tooltip_hint_label.text = "Click: Unequip to Backpack"
		elif item_type == "consumable":
			tooltip_hint_label.text = "Left-Click: Use  |  Right-Click: Remove"
		else:
			tooltip_hint_label.text = "Left-Click: Equip  |  Right-Click: Remove"

	tooltip_panel.visible = true
	tooltip_panel.reset_size()
	_position_tooltip_at_mouse()


func _hide_item_tooltip() -> void:
	tooltip_panel.visible = false


func _create_merchant_slot_box(entry: Dictionary, bag_idx: int, compact: bool = false) -> Button:
	var item_id: String = str(entry.get("id", ""))
	var def: Dictionary = InventoryComponent.get_item_def(item_id)
	var rarity: String = str(entry.get("rarity", def.get("rarity", "common")))
	var r_col: Color = InventoryComponent.get_rarity_color(rarity)
	var sell_val: int = InventoryComponent.get_sell_value(item_id)
	var qty: int = int(entry.get("qty", 1))

	var card_size: Vector2 = Vector2(170, 158) if compact else Vector2(198, 174)
	var card: Button = Button.new()
	card.text = ""
	card.custom_minimum_size = card_size
	card.pivot_offset = card_size * 0.5
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var bg_norm: Color = Color(0.10, 0.095, 0.17, 0.96)
	var sb_normal: StyleBoxFlat = _make_ornate_card_style(Color(r_col.r, r_col.g, r_col.b, 0.72), bg_norm, 4, 12, 0.14, 10)
	var hover_bg: Color = Color(0.24, 0.19, 0.12, 0.99)
	var sb_hover: StyleBoxFlat = _make_ornate_card_style(Color(1.0, 0.88, 0.36, 1.0), hover_bg, 4, 12, 0.38, 16)
	var sb_pressed: StyleBoxFlat = sb_hover.duplicate()
	sb_pressed.bg_color = sb_hover.bg_color.lightened(0.08)

	card.add_theme_stylebox_override("normal", sb_normal)
	card.add_theme_stylebox_override("hover", sb_hover)
	card.add_theme_stylebox_override("pressed", sb_pressed)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad: int = 8 if compact else 9
	margin.add_theme_constant_override("margin_left", pad)
	margin.add_theme_constant_override("margin_right", pad)
	margin.add_theme_constant_override("margin_top", pad)
	margin.add_theme_constant_override("margin_bottom", pad)
	card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 4 if compact else 5)
	margin.add_child(vbox)

	# Top row: Rarity/Slot pill + Qty/Price badge
	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_row)

	var item_type: String = str(entry.get("type", def.get("type", "item")))
	var slot_tag: String = str(def.get("weapon_class", "weapon")).to_upper() if item_type == "weapon" else item_type.to_upper()
	var cat_pill: PanelContainer = PanelContainer.new()
	cat_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cat_sb: StyleBoxFlat = StyleBoxFlat.new()
	cat_sb.bg_color = Color(r_col.r, r_col.g, r_col.b, 0.18)
	cat_sb.border_width_left = 1
	cat_sb.border_width_top = 1
	cat_sb.border_width_right = 1
	cat_sb.border_width_bottom = 1
	cat_sb.border_color = Color(r_col.r, r_col.g, r_col.b, 0.55)
	cat_sb.corner_radius_top_left = 5
	cat_sb.corner_radius_top_right = 5
	cat_sb.corner_radius_bottom_left = 5
	cat_sb.corner_radius_bottom_right = 5
	cat_sb.content_margin_left = 5
	cat_sb.content_margin_right = 5
	cat_sb.content_margin_top = 1
	cat_sb.content_margin_bottom = 1
	cat_pill.add_theme_stylebox_override("panel", cat_sb)
	top_row.add_child(cat_pill)

	var cat_lbl: Label = Label.new()
	cat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cat_lbl.text = "%s %s" % [rarity.to_upper(), slot_tag]
	cat_lbl.add_theme_font_size_override("font_size", 8 if compact else 9)
	cat_lbl.add_theme_color_override("font_color", r_col.lerp(Color.WHITE, 0.35))
	cat_pill.add_child(cat_lbl)

	var spacer: Control = Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	var qty_lbl: Label = Label.new()
	qty_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qty_lbl.text = ("x%d" % qty) if qty > 1 else ("+%dg" % sell_val)
	qty_lbl.add_theme_font_size_override("font_size", 10)
	qty_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42, 1.0))
	top_row.add_child(qty_lbl)

	# Compact framed item icon medallion
	var icon_center: CenterContainer = CenterContainer.new()
	icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(icon_center)

	var icon_frame: PanelContainer = PanelContainer.new()
	icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var if_sb: StyleBoxFlat = StyleBoxFlat.new()
	if_sb.bg_color = Color(0.07, 0.065, 0.12, 0.96)
	if_sb.border_width_left = 2
	if_sb.border_width_top = 2
	if_sb.border_width_right = 2
	if_sb.border_width_bottom = 2
	if_sb.border_color = r_col.lerp(Color.WHITE, 0.15)
	if_sb.corner_radius_top_left = 8
	if_sb.corner_radius_top_right = 8
	if_sb.corner_radius_bottom_left = 8
	if_sb.corner_radius_bottom_right = 8
	if_sb.content_margin_left = 3
	if_sb.content_margin_right = 3
	if_sb.content_margin_top = 3
	if_sb.content_margin_bottom = 3
	icon_frame.add_theme_stylebox_override("panel", if_sb)
	icon_center.add_child(icon_frame)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.texture = InventoryArt.get_item_icon(item_id)
	icon_rect.custom_minimum_size = Vector2(28, 28) if compact else Vector2(34, 34)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_frame.add_child(icon_rect)

	# Item name
	var title_lbl: Label = Label.new()
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.text = str(entry.get("name", def.get("name", item_id)))
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.clip_text = true
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_lbl.add_theme_font_size_override("font_size", 12 if compact else 13)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86, 1.0))
	vbox.add_child(title_lbl)

	# Compact stat pill
	var stat_pill: PanelContainer = PanelContainer.new()
	stat_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stat_pill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stat_sb: StyleBoxFlat = StyleBoxFlat.new()
	stat_sb.bg_color = Color(r_col.r, r_col.g, r_col.b, 0.12)
	stat_sb.border_width_left = 1
	stat_sb.border_width_top = 1
	stat_sb.border_width_right = 1
	stat_sb.border_width_bottom = 1
	stat_sb.border_color = Color(r_col.r, r_col.g, r_col.b, 0.36)
	stat_sb.corner_radius_top_left = 6
	stat_sb.corner_radius_top_right = 6
	stat_sb.corner_radius_bottom_left = 6
	stat_sb.corner_radius_bottom_right = 6
	stat_sb.content_margin_left = 6
	stat_sb.content_margin_right = 6
	stat_sb.content_margin_top = 2
	stat_sb.content_margin_bottom = 2
	stat_pill.add_theme_stylebox_override("panel", stat_sb)
	vbox.add_child(stat_pill)

	var desc_lbl: Label = Label.new()
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_lbl.text = str(entry.get("description", def.get("description", "")))
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 9 if compact else 10)
	desc_lbl.add_theme_color_override("font_color", r_col.lerp(Color.WHITE, 0.52))
	stat_pill.add_child(desc_lbl)

	# Footer CTA
	var foot_lbl: Label = Label.new()
	foot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot_lbl.text = ("SELL 1  •  +%dg" % sell_val) if qty > 1 else ("SELL  •  +%dg" % sell_val)
	foot_lbl.add_theme_font_size_override("font_size", 10)
	foot_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42, 0.96))
	vbox.add_child(foot_lbl)

	var item_copy: Dictionary = entry.duplicate(true)
	card.mouse_entered.connect(func() -> void:
		if not GameState.is_touch_controls_active():
			_show_item_tooltip(item_copy, false, true)
		card.pivot_offset = card.size * 0.5
		var tw: Tween = create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(card, "scale", Vector2(1.04, 1.04), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	card.mouse_exited.connect(func() -> void:
		_hide_item_tooltip()
		card.pivot_offset = card.size * 0.5
		var tw: Tween = create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(card, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	card.pressed.connect(func() -> void: _on_merchant_item_sell_clicked(bag_idx))
	return card


func _switch_merchant_tab(tab_id: String) -> void:
	_selected_merchant_sell_idx = -1
	_merchant_tab = tab_id
	_refresh_merchant_panel()
	if _merchant_tab == "buy":
		_animate_modal_entrance(null, null, _merchant_card_nodes)
	else:
		_animate_modal_entrance(null, null, _merchant_sell_card_nodes)


func _refresh_merchant_panel() -> void:
	tooltip_panel.visible = false
	merchant_title_label.text = "WANDERING TRADER  —  %s" % _active_merchant_name.to_upper()
	merchant_buy_tab_btn.text = "BUY WARES"
	merchant_sell_tab_btn.text = "SELL GEAR"
	_style_ornate_button(merchant_buy_tab_btn, Color(0.98, 0.78, 0.30, 1.0), _merchant_tab == "buy")
	_style_ornate_button(merchant_sell_tab_btn, Color(0.98, 0.78, 0.30, 1.0), _merchant_tab == "sell")

	var run_gold: int = int(_last_inv_snapshot.get("gold", 0))
	var bag: Array = _last_inv_snapshot.get("bag", [])
	var max_slots: int = int(_last_inv_snapshot.get("max_slots", GameState.get_max_inventory_slots()))
	merchant_stats_label.text = "RUN GOLD: %dg   |   TREASURY: %dg   |   BACKPACK: %d / %d" % [
		run_gold,
		GameState.banked_gold,
		bag.size(),
		max_slots,
	]

	var is_buy: bool = (_merchant_tab == "buy")
	merchant_buy_scroll.visible = is_buy
	var sell_scroll_parent: Node = merchant_bag_center.get_parent() if merchant_bag_center else null
	if sell_scroll_parent is Control and sell_scroll_parent.get_meta("is_sell_scroll", false):
		(sell_scroll_parent as Control).visible = not is_buy
	else:
		merchant_bag_center.visible = not is_buy
	sell_all_gear_button.visible = not is_buy

	if is_buy:
		merchant_hint_label.text = "Choose elemental-warding gear & supplies (auto-equips if slot is open):"
		_refresh_merchant_buy_list()
	else:
		merchant_hint_label.text = "Equipped gear is safe. Click any backpack item card below to sell it for gold:"
		for child in merchant_bag_grid.get_children():
			child.queue_free()
		_merchant_sell_card_nodes.clear()

		var panel_sz: Vector2 = _get_fullscreenish_panel_size()
		var compact: bool = panel_sz.y < 560.0 or panel_sz.x < 960.0
		merchant_bag_grid.columns = 4 if compact else 5
		merchant_bag_grid.add_theme_constant_override("h_separation", 8 if compact else 10)
		merchant_bag_grid.add_theme_constant_override("v_separation", 8 if compact else 10)

		var any_items: bool = false
		for i in range(bag.size()):
			var entry: Dictionary = bag[i]
			if entry.is_empty():
				continue
			any_items = true
			var sell_card: Button = _create_merchant_slot_box(entry, i, compact)
			merchant_bag_grid.add_child(sell_card)
			_merchant_sell_card_nodes.append(sell_card)

		if not any_items:
			merchant_bag_grid.columns = 1
			var empty_card: PanelContainer = PanelContainer.new()
			var e_sb: StyleBoxFlat = _make_ornate_card_style(Color(0.55, 0.58, 0.72, 0.45), Color(0.09, 0.085, 0.15, 0.90), 3, 12, 0.0, 0)
			e_sb.content_margin_left = 28
			e_sb.content_margin_right = 28
			e_sb.content_margin_top = 22
			e_sb.content_margin_bottom = 22
			empty_card.add_theme_stylebox_override("panel", e_sb)
			var empty_lbl: Label = Label.new()
			empty_lbl.text = "Your backpack is empty — all equipped gear is safe!"
			empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			empty_lbl.add_theme_font_size_override("font_size", 13)
			empty_lbl.add_theme_color_override("font_color", Color(0.74, 0.78, 0.88, 0.92))
			empty_card.add_child(empty_lbl)
			merchant_bag_grid.add_child(empty_card)

		var player: Player = _get_local_player()
		var summary: Dictionary = player.inventory.get_extra_gear_sell_summary() if (player and player.inventory) else {"count": 0, "gold": 0}
		var gear_count: int = int(summary["count"])
		var gear_gold: int = int(summary["gold"])
		sell_all_gear_button.disabled = gear_count <= 0
		if gear_count > 0:
			sell_all_gear_button.text = "Sell All Extra Gear (%d items: +%dg)" % [gear_count, gear_gold]
			_style_ornate_button(sell_all_gear_button, Color(1.0, 0.86, 0.36, 1.0), true)
		else:
			sell_all_gear_button.text = "No Extra Gear in Backpack"
			_style_ornate_button(sell_all_gear_button, Color(0.55, 0.58, 0.68, 1.0), false)


func _build_merchant_ware_card(stock_index: int, stock_entry: Dictionary, compact: bool) -> Button:
	var item_id: String = str(stock_entry.get("item_id", ""))
	var def: Dictionary = InventoryComponent.get_item_def(item_id)
	var price: int = int(stock_entry.get("price", InventoryComponent.get_buy_price(item_id)))
	var is_sold: bool = bool(stock_entry.get("sold", false)) and not bool(stock_entry.get("unlimited", false))
	var can_afford: bool = GameState.banked_gold >= price
	var rarity: String = str(def.get("rarity", "common"))
	var r_col: Color = InventoryComponent.get_rarity_color(rarity)
	var accent: Color = Color(0.42, 0.44, 0.52, 0.75) if is_sold else r_col

	var card_size: Vector2 = Vector2(170, 158) if compact else Vector2(198, 174)
	var card: Button = Button.new()
	card.text = ""
	card.custom_minimum_size = card_size
	card.pivot_offset = card_size * 0.5
	card.focus_mode = Control.FOCUS_NONE
	card.disabled = is_sold
	card.mouse_default_cursor_shape = Control.CURSOR_ARROW if is_sold else Control.CURSOR_POINTING_HAND

	var bg_norm: Color = Color(0.08, 0.08, 0.12, 0.72) if is_sold else Color(0.10, 0.095, 0.17, 0.96)
	var border_norm: Color = Color(accent.r, accent.g, accent.b, 0.35 if is_sold else (0.72 if can_afford else 0.45))
	var sb_normal: StyleBoxFlat = _make_ornate_card_style(border_norm, bg_norm, 4, 12, 0.0 if is_sold else 0.14, 10)

	var hover_bg: Color = Color(
		lerpf(0.13, accent.r, 0.15),
		lerpf(0.125, accent.g, 0.15),
		lerpf(0.22, accent.b, 0.15),
		0.99
	)
	var sb_hover: StyleBoxFlat = _make_ornate_card_style(accent.lerp(Color.WHITE, 0.25), hover_bg, 4, 12, 0.38, 16)
	var sb_pressed: StyleBoxFlat = sb_hover.duplicate()
	sb_pressed.bg_color = sb_hover.bg_color.lightened(0.08)
	var sb_dis: StyleBoxFlat = _make_ornate_card_style(Color(0.32, 0.33, 0.40, 0.40), Color(0.075, 0.075, 0.11, 0.65), 3, 12, 0.0, 0)

	card.add_theme_stylebox_override("normal", sb_normal)
	card.add_theme_stylebox_override("hover", sb_hover)
	card.add_theme_stylebox_override("pressed", sb_pressed)
	card.add_theme_stylebox_override("disabled", sb_dis)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad: int = 8 if compact else 9
	margin.add_theme_constant_override("margin_left", pad)
	margin.add_theme_constant_override("margin_right", pad)
	margin.add_theme_constant_override("margin_top", pad)
	margin.add_theme_constant_override("margin_bottom", pad)
	card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 4 if compact else 5)
	margin.add_child(vbox)

	# Top row: Rarity/Slot pill + Price badge
	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_row)

	var slot_tag: String = str(def.get("weapon_class", "weapon")).to_upper() if str(def.get("type", "")) == "weapon" else str(def.get("type", "item")).to_upper()
	var cat_pill: PanelContainer = PanelContainer.new()
	cat_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cat_sb: StyleBoxFlat = StyleBoxFlat.new()
	cat_sb.bg_color = Color(accent.r, accent.g, accent.b, 0.18)
	cat_sb.border_width_left = 1
	cat_sb.border_width_top = 1
	cat_sb.border_width_right = 1
	cat_sb.border_width_bottom = 1
	cat_sb.border_color = Color(accent.r, accent.g, accent.b, 0.55)
	cat_sb.corner_radius_top_left = 5
	cat_sb.corner_radius_top_right = 5
	cat_sb.corner_radius_bottom_left = 5
	cat_sb.corner_radius_bottom_right = 5
	cat_sb.content_margin_left = 5
	cat_sb.content_margin_right = 5
	cat_sb.content_margin_top = 1
	cat_sb.content_margin_bottom = 1
	cat_pill.add_theme_stylebox_override("panel", cat_sb)
	top_row.add_child(cat_pill)

	var cat_lbl: Label = Label.new()
	cat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cat_lbl.text = "%s %s" % [rarity.to_upper(), slot_tag]
	cat_lbl.add_theme_font_size_override("font_size", 8 if compact else 9)
	cat_lbl.add_theme_color_override("font_color", accent.lerp(Color.WHITE, 0.35))
	cat_pill.add_child(cat_lbl)

	var spacer: Control = Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	var price_lbl: Label = Label.new()
	price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	price_lbl.text = "SOLD" if is_sold else ("%dg" % price)
	price_lbl.add_theme_font_size_override("font_size", 10)
	if is_sold:
		price_lbl.add_theme_color_override("font_color", Color(0.55, 0.58, 0.66, 0.85))
	elif can_afford:
		price_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42, 1.0))
	else:
		price_lbl.add_theme_color_override("font_color", Color(1.0, 0.48, 0.44, 0.95))
	top_row.add_child(price_lbl)

	# Compact framed item icon medallion
	var icon_center: CenterContainer = CenterContainer.new()
	icon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(icon_center)

	var icon_frame: PanelContainer = PanelContainer.new()
	icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var if_sb: StyleBoxFlat = StyleBoxFlat.new()
	if_sb.bg_color = Color(0.07, 0.065, 0.12, 0.96)
	if_sb.border_width_left = 2
	if_sb.border_width_top = 2
	if_sb.border_width_right = 2
	if_sb.border_width_bottom = 2
	if_sb.border_color = accent.lerp(Color.WHITE, 0.15)
	if_sb.corner_radius_top_left = 8
	if_sb.corner_radius_top_right = 8
	if_sb.corner_radius_bottom_left = 8
	if_sb.corner_radius_bottom_right = 8
	if_sb.content_margin_left = 3
	if_sb.content_margin_right = 3
	if_sb.content_margin_top = 3
	if_sb.content_margin_bottom = 3
	icon_frame.add_theme_stylebox_override("panel", if_sb)
	icon_center.add_child(icon_frame)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_rect.texture = InventoryArt.get_item_icon(item_id)
	icon_rect.custom_minimum_size = Vector2(28, 28) if compact else Vector2(34, 34)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if is_sold:
		icon_rect.modulate = Color(0.55, 0.55, 0.62, 0.70)
	icon_frame.add_child(icon_rect)

	# Item name
	var title_lbl: Label = Label.new()
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.text = str(def.get("name", item_id))
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.clip_text = true
	title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title_lbl.add_theme_font_size_override("font_size", 12 if compact else 13)
	title_lbl.add_theme_color_override("font_color", Color(0.58, 0.60, 0.68, 0.85) if is_sold else Color(1.0, 0.96, 0.86, 1.0))
	vbox.add_child(title_lbl)

	# Compact stat / effect badge pill
	var stat_pill: PanelContainer = PanelContainer.new()
	stat_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stat_pill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stat_sb: StyleBoxFlat = StyleBoxFlat.new()
	stat_sb.bg_color = Color(accent.r, accent.g, accent.b, 0.13)
	stat_sb.border_width_left = 1
	stat_sb.border_width_top = 1
	stat_sb.border_width_right = 1
	stat_sb.border_width_bottom = 1
	stat_sb.border_color = Color(accent.r, accent.g, accent.b, 0.40)
	stat_sb.corner_radius_top_left = 6
	stat_sb.corner_radius_top_right = 6
	stat_sb.corner_radius_bottom_left = 6
	stat_sb.corner_radius_bottom_right = 6
	stat_sb.content_margin_left = 6
	stat_sb.content_margin_right = 6
	stat_sb.content_margin_top = 2
	stat_sb.content_margin_bottom = 2
	stat_pill.add_theme_stylebox_override("panel", stat_sb)
	vbox.add_child(stat_pill)

	var desc_lbl: Label = Label.new()
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_lbl.text = str(def.get("description", ""))
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 9 if compact else 10)
	desc_lbl.add_theme_color_override("font_color", Color(0.62, 0.64, 0.72, 0.8) if is_sold else accent.lerp(Color.WHITE, 0.52))
	stat_pill.add_child(desc_lbl)

	# Footer action prompt
	var foot_lbl: Label = Label.new()
	foot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot_lbl.add_theme_font_size_override("font_size", 10)
	if is_sold:
		foot_lbl.text = "SOLD OUT"
		foot_lbl.add_theme_color_override("font_color", Color(0.55, 0.58, 0.66, 0.8))
	elif can_afford:
		foot_lbl.text = "PURCHASE  •  %dg" % price
		foot_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.44, 0.96))
	else:
		foot_lbl.text = "NEED %dg MORE" % (price - GameState.banked_gold)
		foot_lbl.add_theme_color_override("font_color", Color(1.0, 0.50, 0.46, 0.92))
	vbox.add_child(foot_lbl)

	var tip_entry: Dictionary = def.duplicate(true)
	tip_entry["qty"] = 1
	var p_copy: int = price
	card.mouse_entered.connect(func() -> void:
		if not GameState.is_touch_controls_active():
			_show_item_tooltip(tip_entry, false, false, p_copy)
		if not is_sold:
			card.pivot_offset = card.size * 0.5
			var tw: Tween = create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_property(card, "scale", Vector2(1.04, 1.04), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	card.mouse_exited.connect(func() -> void:
		_hide_item_tooltip()
		if not is_sold:
			card.pivot_offset = card.size * 0.5
			var tw: Tween = create_tween()
			tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_property(card, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	if not is_sold:
		var idx_copy: int = stock_index
		card.pressed.connect(func() -> void: _on_merchant_item_buy_clicked(idx_copy))
	return card


func _refresh_merchant_buy_list() -> void:
	for child in merchant_buy_list.get_children():
		child.queue_free()
	_merchant_card_nodes.clear()

	var panel_sz: Vector2 = _get_fullscreenish_panel_size()
	var compact: bool = panel_sz.y < 560.0 or panel_sz.x < 960.0

	var center_wrap: CenterContainer = CenterContainer.new()
	center_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	merchant_buy_list.add_child(center_wrap)

	_merchant_buy_grid = GridContainer.new()
	_merchant_buy_grid.columns = 4 if compact else 5
	_merchant_buy_grid.add_theme_constant_override("h_separation", 8 if compact else 10)
	_merchant_buy_grid.add_theme_constant_override("v_separation", 8 if compact else 10)
	center_wrap.add_child(_merchant_buy_grid)

	var stock: Array = GameState.active_merchant_stock
	for i in range(stock.size()):
		var stock_entry: Dictionary = stock[i]
		var item_id: String = str(stock_entry.get("item_id", ""))
		var def: Dictionary = InventoryComponent.get_item_def(item_id)
		if def.is_empty():
			continue
		var card: Button = _build_merchant_ware_card(i, stock_entry, compact)
		_merchant_buy_grid.add_child(card)
		_merchant_card_nodes.append(card)


func _on_merchant_item_buy_clicked(stock_index: int) -> void:
	var player: Player = _get_local_player()
	if player == null:
		return
	var stock: Array = GameState.active_merchant_stock
	if stock_index < 0 or stock_index >= stock.size():
		return
	var entry: Dictionary = stock[stock_index]
	if bool(entry.get("sold", false)) and not bool(entry.get("unlimited", false)):
		return
	var item_id: String = str(entry.get("item_id", ""))
	var price: int = int(entry.get("price", InventoryComponent.get_buy_price(item_id)))
	var res: Dictionary = player.buy_merchant_item(item_id, price)
	if bool(res.get("ok", false)):
		if not bool(entry.get("unlimited", false)):
			entry["sold"] = true
		var eq_txt: String = " (Equipped!)" if bool(res.get("auto_equipped", false)) else " (Added to Bag)"
		merchant_feedback_label.text = "Purchased %s for %dg!%s" % [str(res["name"]), int(res["gold"]), eq_txt]
		merchant_feedback_label.add_theme_color_override("font_color", Color(0.55, 0.98, 0.65, 1.0))
	else:
		merchant_feedback_label.text = str(res.get("message", "Could not buy item."))
		merchant_feedback_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.40, 1.0))
	if player.inventory:
		_last_inv_snapshot = player.inventory.get_snapshot()
	_refresh_merchant_panel()


func _on_merchant_item_sell_clicked(bag_index: int) -> void:
	var player: Player = _get_local_player()
	if player == null:
		return
	var bag: Array = _last_inv_snapshot.get("bag", [])
	if GameState.is_touch_controls_active() and bag_index >= 0 and bag_index < bag.size():
		if _selected_merchant_sell_idx != bag_index:
			_selected_merchant_sell_idx = bag_index
			var entry: Dictionary = bag[bag_index]
			var sell_val: int = InventoryComponent.get_sell_value(str(entry.get("id", "")))
			merchant_feedback_label.text = "%s (%s) — Tap again to sell for +%dg!" % [
				str(entry.get("name", "Item")),
				str(entry.get("description", "")),
				sell_val,
			]
			merchant_feedback_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42, 1.0))
			return
	_selected_merchant_sell_idx = -1
	var res: Dictionary = player.sell_bag_item(bag_index)
	if bool(res.get("ok", false)):
		merchant_feedback_label.text = "Sold %s for +%dg! (Treasury: %dg)" % [str(res["name"]), int(res["gold"]), GameState.banked_gold]
		merchant_feedback_label.add_theme_color_override("font_color", Color(0.55, 0.98, 0.65, 1.0))
	if player.inventory:
		_last_inv_snapshot = player.inventory.get_snapshot()
	_refresh_merchant_panel()


func _on_sell_all_gear_pressed() -> void:
	var player: Player = _get_local_player()
	if player == null:
		return
	_selected_merchant_sell_idx = -1
	var res: Dictionary = player.sell_all_extra_gear()
	if bool(res.get("ok", false)):
		merchant_feedback_label.text = "Sold %d extra gear item(s) for +%dg! (Treasury: %dg)" % [int(res["count"]), int(res["gold"]), GameState.banked_gold]
		merchant_feedback_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.38, 1.0))
	if player.inventory:
		_last_inv_snapshot = player.inventory.get_snapshot()
	_refresh_merchant_panel()


func _clear_touch_inv_selection() -> void:
	_selected_inv_kind = ""
	_selected_inv_slot = ""
	_selected_inv_bag_idx = -1


func _on_touch_inv_slot_tapped(is_equipped: bool, slot_type: String, bag_idx: int) -> void:
	if is_equipped:
		if _selected_inv_kind == "equipped" and _selected_inv_slot == slot_type:
			_clear_touch_inv_selection()
			_on_unequip_clicked(slot_type)
			return
		_selected_inv_kind = "equipped"
		_selected_inv_slot = slot_type
		_selected_inv_bag_idx = -1
	else:
		if _selected_inv_kind == "bag" and _selected_inv_bag_idx == bag_idx:
			_clear_touch_inv_selection()
			_on_bag_item_clicked(bag_idx)
			return
		_selected_inv_kind = "bag"
		_selected_inv_slot = ""
		_selected_inv_bag_idx = bag_idx
	_refresh_inventory_panel()


func _on_touch_inv_primary_pressed() -> void:
	if _selected_inv_kind == "equipped" and not _selected_inv_slot.is_empty():
		var slot_to_unequip: String = _selected_inv_slot
		_clear_touch_inv_selection()
		_on_unequip_clicked(slot_to_unequip)
	elif _selected_inv_kind == "bag" and _selected_inv_bag_idx >= 0:
		var idx: int = _selected_inv_bag_idx
		_clear_touch_inv_selection()
		_on_bag_item_clicked(idx)


func _on_touch_inv_remove_pressed() -> void:
	if _selected_inv_kind == "bag" and _selected_inv_bag_idx >= 0:
		var idx: int = _selected_inv_bag_idx
		_clear_touch_inv_selection()
		_on_remove_bag_item_clicked(idx)


func _refresh_touch_inv_action_bar() -> void:
	if _touch_inv_bar == null:
		return
	var touch_on: bool = GameState.is_touch_controls_active()
	_touch_inv_bar.visible = touch_on
	if not touch_on:
		return

	var entry: Dictionary = {}
	if _selected_inv_kind == "equipped" and not _selected_inv_slot.is_empty():
		entry = _last_inv_snapshot.get(_selected_inv_slot, {})
	elif _selected_inv_kind == "bag" and _selected_inv_bag_idx >= 0:
		var bag: Array = _last_inv_snapshot.get("bag", [])
		if _selected_inv_bag_idx < bag.size():
			entry = bag[_selected_inv_bag_idx]

	if entry.is_empty():
		_clear_touch_inv_selection()
		_touch_inv_info_label.text = "Tap any item slot to inspect its stats, equip/use, or drop."
		_touch_inv_info_label.add_theme_color_override("font_color", Color(0.76, 0.80, 0.88, 1.0))
		_touch_inv_primary_btn.disabled = true
		_touch_inv_primary_btn.text = "Equip"
		_touch_inv_remove_btn.disabled = true
		return

	var rarity: String = str(entry.get("rarity", "common"))
	var r_col: Color = InventoryComponent.get_rarity_color(rarity)
	var item_type: String = str(entry.get("type", "consumable"))
	var sell_val: int = InventoryComponent.get_sell_value(str(entry.get("id", "")))
	_touch_inv_info_label.text = "%s (%s) — %s  |  Sell: %dg" % [
		str(entry.get("name", "Item")),
		rarity.capitalize(),
		str(entry.get("description", "")),
		sell_val,
	]
	_touch_inv_info_label.add_theme_color_override("font_color", r_col.lerp(Color.WHITE, 0.25))
	_touch_inv_primary_btn.disabled = false
	if _selected_inv_kind == "equipped":
		_touch_inv_primary_btn.text = "Unequip"
		_touch_inv_remove_btn.disabled = true
	else:
		_touch_inv_primary_btn.text = "Use" if item_type == "consumable" else "Equip"
		_touch_inv_remove_btn.disabled = false


func _refresh_inventory_panel() -> void:
	tooltip_panel.visible = false
	var player: Player = _get_local_player()
	var run_gold: int = int(_last_inv_snapshot.get("gold", 0))
	if player:
		var res_map: Dictionary = player.get_elemental_resistances()
		var atk_spd_pct: int = int(round((player.get_effective_attack_speed_mult() - 1.0) * 100.0))
		var cm: Dictionary = player.get_combat_mode_summary()
		var bow_ring_tag: String = str(cm.get("bow_ring_tag", ""))
		var melee_ring_tag: String = str(cm.get("melee_ring_tag", ""))
		var focus_stat: String = ("Bow: %s" % bow_ring_tag) if (str(cm["weapon_class"]) == "bow" and not bow_ring_tag.is_empty()) else (("Melee: %s" % melee_ring_tag) if (not (str(cm["weapon_class"]) in ["bow", "staff", "wand"]) and not melee_ring_tag.is_empty()) else ("Spells: Active" if bool(cm["can_cast"]) else "Spells: Need Staff/Wand"))
		inv_stats_label.text = "Run: %dg (Treasury: %dg)  |  ATK: %d  |  Spell: %d  |  MP: %d (+%.0f/s)  |  Def: %d  |  Atk Spd: +%d%%  |  %s\nResistances — Fire: %d%%  |  Frost: %d%%  |  Lightning: %d%%  |  Poison: %d%%" % [
			run_gold,
			GameState.banked_gold,
			player.get_effective_melee_damage(),
			player.get_effective_ranged_damage(),
			int(round(player.get_max_mana())),
			player.get_effective_mana_regen(),
			player.get_effective_defense(),
			atk_spd_pct,
			focus_stat,
			int(res_map["fire"]),
			int(res_map["frost"]),
			int(res_map["lightning"]),
			int(res_map["poison"]),
		]
	else:
		inv_stats_label.text = "Treasury: %dg" % GameState.banked_gold

	var weapon: Dictionary = _last_inv_snapshot.get("weapon", {})
	var armor: Dictionary = _last_inv_snapshot.get("armor", {})
	var ring: Dictionary = _last_inv_snapshot.get("ring", {})
	var necklace: Dictionary = _last_inv_snapshot.get("necklace", {})
	var bracelet: Dictionary = _last_inv_snapshot.get("bracelet", {})
	var relic: Dictionary = _last_inv_snapshot.get("relic", {})

	hero_preview_rect.texture = InventoryArt.get_hero_armor_preview(weapon, armor, relic)
	if armor.is_empty():
		preview_caption_label.text = "Unarmored (0 DEF)"
		preview_caption_label.add_theme_color_override("font_color", Color(0.75, 0.78, 0.84, 1.0))
	else:
		var a_def: Dictionary = InventoryComponent.get_item_def(str(armor["id"]))
		preview_caption_label.text = "%s (%d DEF)" % [str(armor["name"]), int(a_def.get("defense_bonus", 0))]
		preview_caption_label.add_theme_color_override("font_color", InventoryComponent.get_rarity_color(str(armor["rarity"])))

	# Rebuild 6 square Minecraft-style Equipped Gear Slots (3x2 grid: WPN, ARM, RNG, NCK, BRC, RLC)
	for child in equipped_grid.get_children():
		child.queue_free()
	equipped_grid.add_child(_create_item_slot_box(weapon, "WPN", true, -1, "weapon"))
	equipped_grid.add_child(_create_item_slot_box(armor, "ARM", true, -1, "armor"))
	equipped_grid.add_child(_create_item_slot_box(ring, "RNG", true, -1, "ring"))
	equipped_grid.add_child(_create_item_slot_box(necklace, "NCK", true, -1, "necklace"))
	equipped_grid.add_child(_create_item_slot_box(bracelet, "BRC", true, -1, "bracelet"))
	equipped_grid.add_child(_create_item_slot_box(relic, "RLC", true, -1, "relic"))

	# Rebuild square Minecraft-style 6-column Backpack Grid (12 / 18 / 24 slots!)
	for child in bag_grid.get_children():
		child.queue_free()

	var bag: Array = _last_inv_snapshot.get("bag", [])
	var max_slots: int = int(_last_inv_snapshot.get("max_slots", GameState.get_max_inventory_slots()))
	for i in range(max_slots):
		var entry: Dictionary = bag[i] if i < bag.size() else {}
		bag_grid.add_child(_create_item_slot_box(entry, "", false, i, ""))
	_refresh_touch_inv_action_bar()


func _on_bag_item_clicked(bag_index: int) -> void:
	var player: Player = _get_local_player()
	if player:
		player.use_or_equip_bag_item(bag_index)
		if player.inventory:
			_last_inv_snapshot = player.inventory.get_snapshot()
	_refresh_inventory_panel()


func _on_remove_bag_item_clicked(bag_index: int) -> void:
	var player: Player = _get_local_player()
	if player:
		player.remove_bag_item(bag_index)
		if player.inventory:
			_last_inv_snapshot = player.inventory.get_snapshot()
	_refresh_inventory_panel()


func _on_unequip_clicked(slot_type: String) -> void:
	var player: Player = _get_local_player()
	if player:
		player.unequip_gear_slot(slot_type)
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
	if _hp_flair_bar:
		_hp_flair_bar.set_ratio(float(current) / float(maxi(1, max_hp)))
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
	_last_spell_label = label
	_last_spell_color = color
	ranged_label.text = "Spell: %s" % label if GameState.is_touch_controls_active() else "Spell: %s (Q swap)" % label
	ranged_label.add_theme_color_override("font_color", color.lerp(Color.WHITE, 0.25))


func _on_player_inventory_changed(peer_id: int, snapshot: Dictionary) -> void:
	if peer_id != _local_peer_id:
		return
	_last_inv_snapshot = snapshot
	var g_val: int = int(snapshot.get("gold", 0))
	var pot_val: int = int(snapshot.get("potions", 0))
	var mp_pot_val: int = int(snapshot.get("mana_potions", 0))
	var bag_cnt: int = int(snapshot.get("bag_count", 0))
	var max_sl: int = int(snapshot.get("max_slots", GameState.get_max_inventory_slots()))
	if GameState.is_touch_controls_active():
		loot_summary_label.text = "Gold: %dg  |  HP: %d  |  MP: %d  |  Bag: %d/%d" % [g_val, pot_val, mp_pot_val, bag_cnt, max_sl]
	else:
		loot_summary_label.text = "Gold: %dg  |  HP(H): %d  |  MP(M): %d  |  Bag(I): %d/%d" % [g_val, pot_val, mp_pot_val, bag_cnt, max_sl]
	if _mobile_controls:
		_mobile_controls.update_status_summary(bag_cnt, max_sl, pot_val)
	loot_summary_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.45, 1.0))
	_refresh_hp_label()
	if inventory_overlay.visible:
		_refresh_inventory_panel()
	if merchant_overlay.visible:
		_refresh_merchant_panel()


func _on_player_leveled_up(peer_id: int, _new_level: int) -> void:
	if peer_id != _local_peer_id:
		return
	tooltip_panel.visible = false
	_set_inventory_visible(false)
	_set_merchant_visible(false)
	pause_overlay.visible = false
	_open_level_up_menu()


func _on_player_died(peer_id: int) -> void:
	if peer_id != _local_peer_id:
		return
	tooltip_panel.visible = false
	_set_level_up_visible(false)
	_set_inventory_visible(false)
	_set_merchant_visible(false)
	pause_overlay.visible = false
	difficulty_overlay.visible = false
	game_over_overlay.visible = true


func _on_zone_changed(zone_index: int, total_zones: int, zone_name: String, enemies_remaining: int) -> void:
	var diff_info: Dictionary = GameState.get_difficulty_info()
	var diff_name: String = str(diff_info["name"]).to_upper()
	zone_label.text = "ROOM %d / %d — %s  [%s]" % [zone_index, total_zones, zone_name.to_upper(), diff_name]
	zone_label.add_theme_color_override("font_color", (diff_info["color"] as Color).lerp(Color.WHITE, 0.35))
	if GameState.sealed_rooms_remaining > 0:
		objective_label.text = "Sealed Rooms: %d (Open doors with E)" % GameState.sealed_rooms_remaining
	else:
		objective_label.text = "Enemies Remaining: %d" % enemies_remaining
	objective_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.65, 1.0))
	_last_boss_phase = 1
	var banner_col: Color = Color(1.0, 0.45, 0.25, 1.0) if zone_index == total_zones else Color(0.65, 0.92, 1.0, 1.0)
	_show_banner("ROOM %d/%d: %s" % [zone_index, total_zones, zone_name.to_upper()], banner_col, 2.4)


func _on_round_changed(current_round: int, total_rounds: int, enemy_count: int) -> void:
	_current_round_num = current_round
	_total_round_num = total_rounds
	objective_label.text = "ROUND %d / %d  —  Enemies Remaining: %d" % [current_round, total_rounds, enemy_count]
	objective_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0))
	var wave_col: Color = Color(1.0, 0.56, 0.18, 1.0) if current_round >= total_rounds else Color(0.48, 0.94, 1.0, 1.0)
	_show_banner("ROUND %d / %d — %d FOES INCOMING!" % [current_round, total_rounds, enemy_count], wave_col, 2.2)


func _on_boss_cutscene_requested(boss_id: String, boss_name: String, boss_index: int, is_final_boss: bool, dungeon_id: String) -> void:
	if _cutscene_overlay == null:
		return
	var cs_data: Dictionary = StoryData.get_boss_cutscene(boss_id, boss_name, boss_index, is_final_boss, dungeon_id)
	_cutscene_overlay.play_cutscene(cs_data)


func _on_enemies_remaining_changed(remaining: int, total: int) -> void:
	var sealed: int = GameState.sealed_rooms_remaining
	var round_prefix: String = "ROUND %d/%d  |  " % [_current_round_num, _total_round_num]
	if sealed > 0:
		if remaining > 0:
			objective_label.text = "%sActive Threats: %d  |  Sealed Rooms: %d (Press E on doors)" % [round_prefix, remaining, sealed]
			objective_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.65, 1.0))
		else:
			objective_label.text = "%sHall Clear! Open %d Sealed Room Door%s (E)" % [round_prefix, sealed, "s" if sealed != 1 else ""]
			objective_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.42, 1.0))
	elif remaining > 0:
		objective_label.text = "%sEnemies Remaining: %d / %d" % [round_prefix, remaining, total]
		objective_label.add_theme_color_override("font_color", Color(0.95, 0.85, 0.65, 1.0))


func _on_room_cleared(_zone_index: int, _zone_name: String, next_zone_name: String) -> void:
	objective_label.text = "NORTH GATE OPEN — Enter %s" % next_zone_name
	objective_label.add_theme_color_override("font_color", Color(0.4, 1.0, 0.72, 1.0))
	_show_banner("ROOM CLEARED! NORTH GATE OPEN", Color(0.45, 1.0, 0.75, 1.0), 3.0)


func _on_boss_health_changed(boss_name: String, current: int, max_hp: int, phase: int, is_visible: bool, status_note: String = "") -> void:
	boss_panel.visible = is_visible
	if not is_visible:
		return
	var phase_suffix: String = "PHASE 2 — ENRAGED" if phase >= 2 else "PHASE 1"
	if not status_note.is_empty():
		boss_name_label.text = "%s — %s  [%s] (%d / %d)" % [boss_name.to_upper(), phase_suffix, status_note, current, max_hp]
	else:
		boss_name_label.text = "%s — %s (%d / %d)" % [boss_name.to_upper(), phase_suffix, current, max_hp]
	boss_hp_bar.max_value = maxi(1, max_hp)
	boss_hp_bar.value = current
	if phase >= 2 and _last_boss_phase < 2:
		_last_boss_phase = phase
		_show_banner("%s — PHASE 2 ENRAGED!" % boss_name.to_upper(), Color(1.0, 0.35, 0.15, 1.0), 3.2)


func _on_victory_reached(zones_cleared: int) -> void:
	_show_banner("RUN COMPLETE! %d ROOMS CLEARED — OPEN THE REWARD CHEST!" % zones_cleared, Color(1.0, 0.88, 0.35, 1.0), 4.2)


func _setup_level_up_flair_ui() -> void:
	if level_up_overlay == null:
		return
	_level_up_panel = level_up_overlay.get_node_or_null("LevelUpPanel") as PanelContainer
	_level_up_vbox = level_up_overlay.get_node_or_null("LevelUpPanel/LevelUpVBox") as VBoxContainer
	if _level_up_panel == null or _level_up_vbox == null:
		return

	# Atmospheric full-screen dim scrim positioned directly beneath LevelUpOverlay
	_level_up_backdrop = ColorRect.new()
	_level_up_backdrop.name = "LevelUpBackdrop"
	_level_up_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_level_up_backdrop.color = Color(0.03, 0.025, 0.07, 0.78)
	_level_up_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_level_up_backdrop.visible = false
	add_child(_level_up_backdrop)
	move_child(_level_up_backdrop, level_up_overlay.get_index())

	# Hide legacy plain text hint & stacked buttons while preserving @onready refs
	var legacy_hint: Node = _level_up_vbox.get_node_or_null("HintLabel")
	if legacy_hint is Control:
		(legacy_hint as Control).visible = false
	choice_btn_1.visible = false
	choice_btn_2.visible = false
	choice_btn_3.visible = false

	# Ornate obsidian-and-gold showcase frame
	var panel_sb: StyleBoxFlat = StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.07, 0.065, 0.125, 0.96)
	panel_sb.border_width_left = 2
	panel_sb.border_width_top = 3
	panel_sb.border_width_right = 2
	panel_sb.border_width_bottom = 2
	panel_sb.border_color = Color(0.98, 0.78, 0.30, 0.85)
	panel_sb.corner_radius_top_left = 18
	panel_sb.corner_radius_top_right = 18
	panel_sb.corner_radius_bottom_left = 18
	panel_sb.corner_radius_bottom_right = 18
	panel_sb.content_margin_left = 24
	panel_sb.content_margin_right = 24
	panel_sb.content_margin_top = 18
	panel_sb.content_margin_bottom = 18
	panel_sb.shadow_color = Color(0.95, 0.72, 0.20, 0.24)
	panel_sb.shadow_size = 24
	panel_sb.shadow_offset = Vector2(0, 8)
	_level_up_panel.add_theme_stylebox_override("panel", panel_sb)
	_level_up_panel.custom_minimum_size = Vector2(760, 420)
	_level_up_vbox.add_theme_constant_override("separation", 12)

	# Style main header title
	level_up_title.add_theme_font_size_override("font_size", 26)
	level_up_title.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56, 1.0))
	level_up_title.add_theme_color_override("font_shadow_color", Color(0.45, 0.24, 0.02, 0.85))
	level_up_title.add_theme_constant_override("shadow_offset_y", 2)

	# Subtitle / pending badge row directly below TitleLabel
	var sub_row: HBoxContainer = HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sub_row.add_theme_constant_override("separation", 12)
	_level_up_vbox.add_child(sub_row)
	_level_up_vbox.move_child(sub_row, 1)

	_level_up_badge_label = Label.new()
	_level_up_badge_label.text = "CHOOSE A BLESSING TO FORGE YOUR BUILD"
	_level_up_badge_label.add_theme_font_size_override("font_size", 12)
	_level_up_badge_label.add_theme_color_override("font_color", Color(0.76, 0.78, 0.90, 0.92))
	sub_row.add_child(_level_up_badge_label)

	_level_up_pending_label = Label.new()
	_level_up_pending_label.visible = false
	_level_up_pending_label.add_theme_font_size_override("font_size", 12)
	_level_up_pending_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34, 1.0))
	sub_row.add_child(_level_up_pending_label)

	# Golden filigree divider
	var div: ColorRect = ColorRect.new()
	div.custom_minimum_size = Vector2(0, 2)
	div.color = Color(0.98, 0.78, 0.30, 0.32)
	_level_up_vbox.add_child(div)
	_level_up_vbox.move_child(div, 2)

	# 3-Card horizontal showcase row
	_level_up_cards_row = HBoxContainer.new()
	_level_up_cards_row.name = "UpgradeCardsRow"
	_level_up_cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_level_up_cards_row.add_theme_constant_override("separation", 16)
	_level_up_vbox.add_child(_level_up_cards_row)
	_level_up_vbox.move_child(_level_up_cards_row, 3)

	# Bottom bar: Live hero build stats + Reroll button
	var footer_row: HBoxContainer = HBoxContainer.new()
	footer_row.alignment = BoxContainer.ALIGNMENT_CENTER
	footer_row.add_theme_constant_override("separation", 14)
	_level_up_vbox.add_child(footer_row)
	_level_up_vbox.move_child(footer_row, 4)

	var stats_pill: PanelContainer = PanelContainer.new()
	var stats_sb: StyleBoxFlat = StyleBoxFlat.new()
	stats_sb.bg_color = Color(0.11, 0.11, 0.18, 0.88)
	stats_sb.border_width_left = 1
	stats_sb.border_width_top = 1
	stats_sb.border_width_right = 1
	stats_sb.border_width_bottom = 1
	stats_sb.border_color = Color(0.55, 0.58, 0.74, 0.34)
	stats_sb.corner_radius_top_left = 8
	stats_sb.corner_radius_top_right = 8
	stats_sb.corner_radius_bottom_left = 8
	stats_sb.corner_radius_bottom_right = 8
	stats_sb.content_margin_left = 12
	stats_sb.content_margin_right = 12
	stats_sb.content_margin_top = 6
	stats_sb.content_margin_bottom = 6
	stats_pill.add_theme_stylebox_override("panel", stats_sb)
	stats_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_row.add_child(stats_pill)

	_level_up_stats_label = Label.new()
	_level_up_stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_up_stats_label.add_theme_font_size_override("font_size", 12)
	_level_up_stats_label.add_theme_color_override("font_color", Color(0.86, 0.88, 0.96, 1.0))
	stats_pill.add_child(_level_up_stats_label)

	_level_up_reroll_btn = Button.new()
	_level_up_reroll_btn.custom_minimum_size = Vector2(182, 34)
	_level_up_reroll_btn.focus_mode = Control.FOCUS_NONE
	_level_up_reroll_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_level_up_reroll_btn.add_theme_font_size_override("font_size", 12)
	_level_up_reroll_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.58, 1.0))
	var rr_norm: StyleBoxFlat = StyleBoxFlat.new()
	rr_norm.bg_color = Color(0.18, 0.14, 0.28, 0.94)
	rr_norm.border_width_left = 1
	rr_norm.border_width_top = 1
	rr_norm.border_width_right = 1
	rr_norm.border_width_bottom = 1
	rr_norm.border_color = Color(0.95, 0.76, 0.34, 0.72)
	rr_norm.corner_radius_top_left = 8
	rr_norm.corner_radius_top_right = 8
	rr_norm.corner_radius_bottom_left = 8
	rr_norm.corner_radius_bottom_right = 8
	rr_norm.content_margin_left = 12
	rr_norm.content_margin_right = 12
	var rr_hover: StyleBoxFlat = rr_norm.duplicate()
	rr_hover.bg_color = Color(0.28, 0.21, 0.42, 0.98)
	rr_hover.border_color = Color(1.0, 0.88, 0.46, 1.0)
	var rr_dis: StyleBoxFlat = rr_norm.duplicate()
	rr_dis.bg_color = Color(0.11, 0.10, 0.15, 0.55)
	rr_dis.border_color = Color(0.40, 0.40, 0.48, 0.30)
	_level_up_reroll_btn.add_theme_stylebox_override("normal", rr_norm)
	_level_up_reroll_btn.add_theme_stylebox_override("hover", rr_hover)
	_level_up_reroll_btn.add_theme_stylebox_override("pressed", rr_hover)
	_level_up_reroll_btn.add_theme_stylebox_override("disabled", rr_dis)
	_level_up_reroll_btn.pressed.connect(_on_reroll_level_up_pressed)
	footer_row.add_child(_level_up_reroll_btn)


func _set_level_up_visible(vis: bool) -> void:
	if level_up_overlay:
		level_up_overlay.visible = vis
	if _level_up_backdrop:
		_level_up_backdrop.visible = vis


func _update_level_up_stats_strip(player: Player) -> void:
	if _level_up_stats_label == null or player == null:
		return
	var atk: int = player.get_effective_melee_damage()
	var spl: int = player.get_effective_ranged_damage()
	var hp_max: int = player.health.max_health if player.health else 100
	var def_val: int = player.get_effective_defense()
	var crit_pct: int = int(round(player.get_effective_crit_chance() * 100.0))
	var aspd_pct: int = int(round(player.get_effective_attack_speed_mult() * 100.0))
	_level_up_stats_label.text = "ATK %d   |   SPL %d   |   HP %d   |   DEF %d   |   CRIT %d%%   |   ASPD %d%%" % [
		atk, spl, hp_max, def_val, crit_pct, aspd_pct
	]


func _update_reroll_button() -> void:
	if _level_up_reroll_btn == null:
		return
	var touch_on: bool = GameState.is_touch_controls_active()
	if _level_up_rerolls_left > 0:
		_level_up_reroll_btn.disabled = false
		_level_up_reroll_btn.text = ("Reroll Choices (%d)" % _level_up_rerolls_left) if touch_on else ("Reroll [R] (%d left)" % _level_up_rerolls_left)
	else:
		_level_up_reroll_btn.disabled = true
		_level_up_reroll_btn.text = "Reroll Used"


func _build_upgrade_card(index: int, choice: Dictionary, compact: bool, touch_on: bool) -> Button:
	var accent: Color = choice.get("accent", Color(1.0, 0.78, 0.28, 1.0))
	var card_size: Vector2 = Vector2(204, 232) if compact else Vector2(236, 286)

	var card: Button = Button.new()
	card.text = ""
	card.custom_minimum_size = card_size
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.pivot_offset = card_size * 0.5

	var sb_normal: StyleBoxFlat = StyleBoxFlat.new()
	sb_normal.bg_color = Color(0.10, 0.095, 0.17, 0.96)
	sb_normal.border_width_left = 2
	sb_normal.border_width_top = 5
	sb_normal.border_width_right = 2
	sb_normal.border_width_bottom = 2
	sb_normal.border_color = Color(accent.r, accent.g, accent.b, 0.65)
	sb_normal.corner_radius_top_left = 14
	sb_normal.corner_radius_top_right = 14
	sb_normal.corner_radius_bottom_left = 14
	sb_normal.corner_radius_bottom_right = 14
	sb_normal.shadow_color = Color(accent.r, accent.g, accent.b, 0.16)
	sb_normal.shadow_size = 12
	sb_normal.shadow_offset = Vector2(0, 4)

	var sb_hover: StyleBoxFlat = sb_normal.duplicate()
	sb_hover.bg_color = Color(
		lerpf(0.13, accent.r, 0.14),
		lerpf(0.125, accent.g, 0.14),
		lerpf(0.22, accent.b, 0.14),
		0.99
	)
	sb_hover.border_color = accent.lerp(Color.WHITE, 0.25)
	sb_hover.shadow_color = Color(accent.r, accent.g, accent.b, 0.42)
	sb_hover.shadow_size = 20

	var sb_pressed: StyleBoxFlat = sb_hover.duplicate()
	sb_pressed.bg_color = sb_hover.bg_color.lightened(0.08)

	card.add_theme_stylebox_override("normal", sb_normal)
	card.add_theme_stylebox_override("hover", sb_hover)
	card.add_theme_stylebox_override("pressed", sb_pressed)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad: int = 10 if compact else 14
	margin.add_theme_constant_override("margin_left", pad)
	margin.add_theme_constant_override("margin_right", pad)
	margin.add_theme_constant_override("margin_top", pad)
	margin.add_theme_constant_override("margin_bottom", pad)
	card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 6 if compact else 8)
	margin.add_child(vbox)

	# Top row: Category pill + Rank badge
	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(top_row)

	var cat_pill: PanelContainer = PanelContainer.new()
	cat_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cat_sb: StyleBoxFlat = StyleBoxFlat.new()
	cat_sb.bg_color = Color(accent.r, accent.g, accent.b, 0.18)
	cat_sb.border_width_left = 1
	cat_sb.border_width_top = 1
	cat_sb.border_width_right = 1
	cat_sb.border_width_bottom = 1
	cat_sb.border_color = Color(accent.r, accent.g, accent.b, 0.55)
	cat_sb.corner_radius_top_left = 6
	cat_sb.corner_radius_top_right = 6
	cat_sb.corner_radius_bottom_left = 6
	cat_sb.corner_radius_bottom_right = 6
	cat_sb.content_margin_left = 6
	cat_sb.content_margin_right = 6
	cat_sb.content_margin_top = 2
	cat_sb.content_margin_bottom = 2
	cat_pill.add_theme_stylebox_override("panel", cat_sb)
	top_row.add_child(cat_pill)

	var cat_lbl: Label = Label.new()
	cat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cat_lbl.text = str(choice.get("category", "UPGRADE"))
	cat_lbl.add_theme_font_size_override("font_size", 10)
	cat_lbl.add_theme_color_override("font_color", accent.lerp(Color.WHITE, 0.35))
	cat_pill.add_child(cat_lbl)

	var spacer: Control = Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(spacer)

	var rank_lbl: Label = Label.new()
	rank_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rank_lbl.text = str(choice.get("rank_text", "NEW"))
	rank_lbl.add_theme_font_size_override("font_size", 10)
	rank_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54, 0.95))
	top_row.add_child(rank_lbl)

	# Animated procedural emblem centerpiece
	var emblem_center: CenterContainer = CenterContainer.new()
	emblem_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(emblem_center)

	var emblem: UpgradeEmblem = UpgradeEmblem.new()
	var emblem_dim: float = 54.0 if compact else 72.0
	emblem.custom_minimum_size = Vector2(emblem_dim, emblem_dim)
	emblem.configure(str(choice.get("icon", "sword")), accent)
	emblem_center.add_child(emblem)

	# Upgrade title
	var title_lbl: Label = Label.new()
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.text = str(choice.get("title", "Upgrade"))
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 15 if compact else 17)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.86, 1.0))
	vbox.add_child(title_lbl)

	# Stat highlight chip
	var stat_pill: PanelContainer = PanelContainer.new()
	stat_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stat_sb: StyleBoxFlat = StyleBoxFlat.new()
	stat_sb.bg_color = Color(accent.r, accent.g, accent.b, 0.14)
	stat_sb.border_width_left = 1
	stat_sb.border_width_top = 1
	stat_sb.border_width_right = 1
	stat_sb.border_width_bottom = 1
	stat_sb.border_color = Color(accent.r, accent.g, accent.b, 0.45)
	stat_sb.corner_radius_top_left = 7
	stat_sb.corner_radius_top_right = 7
	stat_sb.corner_radius_bottom_left = 7
	stat_sb.corner_radius_bottom_right = 7
	stat_sb.content_margin_left = 8
	stat_sb.content_margin_right = 8
	stat_sb.content_margin_top = 3
	stat_sb.content_margin_bottom = 3
	stat_pill.add_theme_stylebox_override("panel", stat_sb)
	vbox.add_child(stat_pill)

	var stat_lbl: Label = Label.new()
	stat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stat_lbl.text = str(choice.get("stat_badge", ""))
	stat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stat_lbl.add_theme_font_size_override("font_size", 11 if compact else 12)
	stat_lbl.add_theme_color_override("font_color", accent.lerp(Color.WHITE, 0.48))
	stat_pill.add_child(stat_lbl)

	# Description
	var desc_lbl: Label = Label.new()
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_lbl.text = str(choice.get("description", ""))
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_lbl.add_theme_font_size_override("font_size", 11 if compact else 12)
	desc_lbl.add_theme_color_override("font_color", Color(0.80, 0.82, 0.90, 0.94))
	vbox.add_child(desc_lbl)

	# Footer hotkey / tap prompt
	var foot_lbl: Label = Label.new()
	foot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot_lbl.text = "TAP TO CHOOSE" if touch_on else ("[%d]  CHOOSE" % (index + 1))
	foot_lbl.add_theme_font_size_override("font_size", 11)
	foot_lbl.add_theme_color_override("font_color", Color(accent.r, accent.g, accent.b, 0.92))
	vbox.add_child(foot_lbl)

	# Hover lift animation + emblem glow boost (works while paused!)
	card.mouse_entered.connect(func() -> void:
		emblem.hovered = true
		card.pivot_offset = card.size * 0.5
		var tw: Tween = create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(card, "scale", Vector2(1.045, 1.045), 0.11).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	card.mouse_exited.connect(func() -> void:
		emblem.hovered = false
		card.pivot_offset = card.size * 0.5
		var tw: Tween = create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.tween_property(card, "scale", Vector2.ONE, 0.11).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)
	card.pressed.connect(func() -> void:
		_select_choice(index)
	)
	return card


func _populate_level_up_cards() -> void:
	if _level_up_cards_row == null:
		return
	for child in _level_up_cards_row.get_children():
		child.queue_free()
	_level_up_card_nodes.clear()

	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var compact: bool = vp_size.y < 520.0 or vp_size.x < 920.0
	var touch_on: bool = GameState.is_touch_controls_active()
	if _level_up_panel:
		_level_up_panel.custom_minimum_size = Vector2(660, 340) if compact else Vector2(780, 440)
	_level_up_cards_row.add_theme_constant_override("separation", 10 if compact else 16)

	for i in range(mini(3, _current_choices.size())):
		var card: Button = _build_upgrade_card(i, _current_choices[i], compact, touch_on)
		_level_up_cards_row.add_child(card)
		_level_up_card_nodes.append(card)


func _animate_level_up_entrance(include_backdrop: bool = true) -> void:
	if include_backdrop and _level_up_backdrop:
		_level_up_backdrop.modulate.a = 0.0
		var b_tw: Tween = create_tween()
		b_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		b_tw.tween_property(_level_up_backdrop, "modulate:a", 1.0, 0.18)

	if include_backdrop and _level_up_panel:
		_level_up_panel.modulate.a = 0.0
		var p_tw: Tween = create_tween()
		p_tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		p_tw.tween_property(_level_up_panel, "modulate:a", 1.0, 0.18)

	for i in range(_level_up_card_nodes.size()):
		var card: Control = _level_up_card_nodes[i] as Control
		if card == null or not is_instance_valid(card):
			continue
		card.modulate.a = 0.0
		card.scale = Vector2(0.86, 0.86)
		var delay_s: float = float(i) * 0.065
		var tw: Tween = create_tween()
		tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		tw.set_parallel(true)
		tw.tween_property(card, "modulate:a", 1.0, 0.18).set_delay(delay_s)
		tw.tween_property(card, "scale", Vector2.ONE, 0.26).set_delay(delay_s).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_reroll_level_up_pressed() -> void:
	if _level_up_rerolls_left <= 0:
		return
	var player: Player = _get_local_player()
	if player == null or player.progression == null:
		return
	_level_up_rerolls_left -= 1
	var exclude_ids: Array = []
	for ch in _current_choices:
		exclude_ids.append(str(ch.get("id", "")))
	_current_choices = player.progression.get_upgrade_choices(exclude_ids)
	_update_reroll_button()
	_populate_level_up_cards()
	_animate_level_up_entrance(false)
	SoundManager.play_sfx("pickup_item", 0.65, 1.24, 0.04)


func _open_level_up_menu() -> void:
	var player: Player = _get_local_player()
	if player == null or player.progression == null:
		return
	if player.progression.pending_level_ups <= 0:
		_set_level_up_visible(false)
		get_tree().paused = false
		return

	_level_up_rerolls_left = 1
	_current_choices = player.progression.get_upgrade_choices()
	level_up_title.text = "LEVEL UP!  —  REACHED LEVEL %d" % player.progression.level

	var extra_pending: int = player.progression.pending_level_ups - 1
	if _level_up_pending_label:
		_level_up_pending_label.visible = extra_pending > 0
		_level_up_pending_label.text = "(+%d MORE UPGRADE%s WAITING)" % [extra_pending, "S" if extra_pending != 1 else ""]

	_update_level_up_stats_strip(player)
	_update_reroll_button()
	_populate_level_up_cards()

	var was_open: bool = level_up_overlay.visible
	_set_level_up_visible(true)
	get_tree().paused = true
	_animate_level_up_entrance(not was_open)


func _select_choice(index: int) -> void:
	if index < 0 or index >= _current_choices.size():
		return
	var chosen: Dictionary = _current_choices[index]
	SoundManager.play_sfx("pickup_item", 0.82, 1.12, 0.03)
	var player: Player = _get_local_player()
	if player:
		player.apply_upgrade(chosen)

	if player and player.progression and player.progression.pending_level_ups > 0:
		_open_level_up_menu()
	else:
		_set_level_up_visible(false)
		get_tree().paused = false
		var title: String = str(chosen.get("title", "Upgrade")).to_upper()
		var accent: Color = chosen.get("accent", Color(1.0, 0.86, 0.36, 1.0))
		_show_banner("UPGRADE ACQUIRED: %s!" % title, accent.lerp(Color.WHITE, 0.25), 2.4)


func _on_restart_pressed() -> void:
	GameState.current_run_loop = 1
	GameState.runs_won_this_session = 0
	GameState.carried_run_state = {}
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_main_menu_pressed() -> void:
	var was_training: bool = GameState.training_grounds_active
	var p: Player = _get_local_player()
	if not was_training and p and p.inventory:
		GameState.extract_inventory_to_stash(p.inventory)
	GameState.training_grounds_active = false
	if was_training:
		GameState.return_to_cabin_on_menu = true
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if not was_training and GameState.runs_won_this_session > 0:
		GameState.request_victory_menu()
		return
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _setup_training_bench_ui() -> void:
	# Compact top-right quick bar inside the Proving Grounds
	_training_top_bar = HBoxContainer.new()
	_training_top_bar.name = "TrainingQuickBar"
	_training_top_bar.anchor_left = 1.0
	_training_top_bar.anchor_right = 1.0
	_training_top_bar.anchor_top = 0.0
	_training_top_bar.anchor_bottom = 0.0
	_training_top_bar.offset_left = -450.0
	_training_top_bar.offset_right = -16.0
	_training_top_bar.offset_top = 56.0
	_training_top_bar.offset_bottom = 94.0
	_training_top_bar.alignment = BoxContainer.ALIGNMENT_END
	_training_top_bar.add_theme_constant_override("separation", 8)
	add_child(_training_top_bar)

	var bench_btn: Button = Button.new()
	bench_btn.text = "⚔ Weapon & Element Bench [T]"
	bench_btn.custom_minimum_size = Vector2(218, 34)
	bench_btn.pressed.connect(_open_training_bench)
	_style_training_btn(bench_btn, Color(0.84, 0.44, 1.0, 1.0), true)
	_training_top_bar.add_child(bench_btn)

	var reset_quick_btn: Button = Button.new()
	reset_quick_btn.text = "Reset Dummies"
	reset_quick_btn.custom_minimum_size = Vector2(114, 34)
	reset_quick_btn.pressed.connect(_on_training_reset_dummies)
	_style_training_btn(reset_quick_btn, Color(0.42, 0.90, 1.0, 1.0), false)
	_training_top_bar.add_child(reset_quick_btn)

	var exit_btn: Button = Button.new()
	exit_btn.text = "← Cabin"
	exit_btn.custom_minimum_size = Vector2(84, 34)
	exit_btn.pressed.connect(_on_main_menu_pressed)
	_style_training_btn(exit_btn, Color(1.0, 0.78, 0.32, 1.0), false)
	_training_top_bar.add_child(exit_btn)

	# Full interactive Weapon & Element Test Bench modal
	_training_bench_overlay = Control.new()
	_training_bench_overlay.name = "TrainingBenchOverlay"
	_training_bench_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_training_bench_overlay.visible = false
	add_child(_training_bench_overlay)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.025, 0.05, 0.68)
	_training_bench_overlay.add_child(dim)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_training_bench_overlay.add_child(center)

	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 0)
	var p_sb: StyleBoxFlat = StyleBoxFlat.new()
	p_sb.bg_color = Color(0.06, 0.07, 0.12, 0.96)
	p_sb.border_width_left = 2
	p_sb.border_width_top = 2
	p_sb.border_width_right = 2
	p_sb.border_width_bottom = 2
	p_sb.border_color = Color(0.86, 0.68, 0.30, 0.88)
	p_sb.corner_radius_top_left = 12
	p_sb.corner_radius_top_right = 12
	p_sb.corner_radius_bottom_left = 12
	p_sb.corner_radius_bottom_right = 12
	p_sb.content_margin_left = 22
	p_sb.content_margin_right = 22
	p_sb.content_margin_top = 18
	p_sb.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", p_sb)
	center.add_child(panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 11)
	panel.add_child(vb)

	var title_lbl: Label = Label.new()
	title_lbl.text = "⚔ PROVING GROUNDS — WEAPON & ELEMENT TEST BENCH"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.56, 1.0))
	vb.add_child(title_lbl)

	_training_loadout_lbl = Label.new()
	_training_loadout_lbl.text = "Pick any Weapon, Element & Ring to test on the dummies (your Cabin gear stays untouched!)"
	_training_loadout_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_training_loadout_lbl.add_theme_font_size_override("font_size", 12)
	_training_loadout_lbl.add_theme_color_override("font_color", Color(0.78, 0.88, 0.98, 0.95))
	vb.add_child(_training_loadout_lbl)

	# Row 1: Weapon Class
	var w_hdr: Label = Label.new()
	w_hdr.text = "WEAPON CLASS"
	w_hdr.add_theme_font_size_override("font_size", 11)
	w_hdr.add_theme_color_override("font_color", Color(0.96, 0.82, 0.44, 0.92))
	vb.add_child(w_hdr)
	var w_row: HBoxContainer = HBoxContainer.new()
	w_row.add_theme_constant_override("separation", 6)
	vb.add_child(w_row)
	for w_spec in [
		["sword", "Sword"], ["axe", "Axe"], ["dagger", "Dagger"],
		["bow", "Bow"], ["staff", "Staff"], ["wand", "Wand"]
	]:
		var wid: String = str(w_spec[0])
		var b: Button = Button.new()
		b.text = str(w_spec[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34)
		b.pressed.connect(func() -> void:
			_training_bench_weapon = wid
			_apply_training_bench_selection()
		)
		w_row.add_child(b)
		_training_weapon_btns[wid] = b
	var orig_btn: Button = Button.new()
	orig_btn.text = "My Gear"
	orig_btn.custom_minimum_size = Vector2(82, 34)
	orig_btn.pressed.connect(func() -> void:
		var p_local: Player = _get_local_player()
		if p_local:
			p_local.restore_training_original_loadout()
		_refresh_training_bench_ui()
	)
	_style_training_btn(orig_btn, Color(0.60, 0.96, 0.72, 1.0), false)
	w_row.add_child(orig_btn)

	# Row 2: Weapon Element
	var e_hdr: Label = Label.new()
	e_hdr.text = "WEAPON ELEMENT"
	e_hdr.add_theme_font_size_override("font_size", 11)
	e_hdr.add_theme_color_override("font_color", Color(0.96, 0.82, 0.44, 0.92))
	vb.add_child(e_hdr)
	var e_row: HBoxContainer = HBoxContainer.new()
	e_row.add_theme_constant_override("separation", 6)
	vb.add_child(e_row)
	for e_spec in [
		["none", "Plain/Arcane", Color(0.62, 0.84, 1.0, 1.0)],
		["fire", "Fire", Color(1.0, 0.44, 0.14, 1.0)],
		["frost", "Frost", Color(0.48, 0.94, 1.0, 1.0)],
		["lightning", "Lightning", Color(0.68, 0.34, 1.0, 1.0)],
		["poison", "Poison", Color(0.36, 0.98, 0.28, 1.0)],
		["void", "Void", Color(0.84, 0.26, 1.0, 1.0)],
	]:
		var eid: String = str(e_spec[0])
		var b: Button = Button.new()
		b.text = str(e_spec[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34)
		b.pressed.connect(func() -> void:
			_training_bench_elem = eid
			_apply_training_bench_selection()
		)
		e_row.add_child(b)
		_training_elem_btns[eid] = {"btn": b, "col": e_spec[2]}

	# Row 3: Infusing Ring (for Dual-Element Bows & Elemental Melee!)
	var r_hdr: Label = Label.new()
	r_hdr.text = "SPELL RING INFUSION (Combines with Melee & Bow for Dual-Element effects!)"
	r_hdr.add_theme_font_size_override("font_size", 11)
	r_hdr.add_theme_color_override("font_color", Color(0.96, 0.82, 0.44, 0.92))
	vb.add_child(r_hdr)
	var r_row: HBoxContainer = HBoxContainer.new()
	r_row.add_theme_constant_override("separation", 6)
	vb.add_child(r_row)
	for r_spec in [
		["none", "No Ring", Color(0.62, 0.66, 0.74, 1.0)],
		["arcane", "Arcane", Color(0.42, 0.86, 1.0, 1.0)],
		["fire", "Fire", Color(1.0, 0.44, 0.14, 1.0)],
		["frost", "Frost", Color(0.48, 0.94, 1.0, 1.0)],
		["lightning", "Lightning", Color(0.68, 0.34, 1.0, 1.0)],
		["poison", "Poison", Color(0.36, 0.98, 0.28, 1.0)],
		["void", "Void", Color(0.84, 0.26, 1.0, 1.0)],
	]:
		var rid: String = str(r_spec[0])
		var b: Button = Button.new()
		b.text = str(r_spec[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 32)
		b.pressed.connect(func() -> void:
			_training_bench_ring = rid
			_apply_training_bench_selection()
		)
		r_row.add_child(b)
		_training_ring_btns[rid] = {"btn": b, "col": r_spec[2]}

	# Element behavior readout box
	var guide_panel: PanelContainer = PanelContainer.new()
	var g_sb: StyleBoxFlat = StyleBoxFlat.new()
	g_sb.bg_color = Color(0.10, 0.09, 0.18, 0.92)
	g_sb.border_width_left = 1
	g_sb.border_width_top = 1
	g_sb.border_width_right = 1
	g_sb.border_width_bottom = 1
	g_sb.border_color = Color(0.76, 0.42, 1.0, 0.55)
	g_sb.corner_radius_top_left = 8
	g_sb.corner_radius_top_right = 8
	g_sb.corner_radius_bottom_left = 8
	g_sb.corner_radius_bottom_right = 8
	g_sb.content_margin_left = 12
	g_sb.content_margin_right = 12
	g_sb.content_margin_top = 8
	g_sb.content_margin_bottom = 8
	guide_panel.add_theme_stylebox_override("panel", g_sb)
	vb.add_child(guide_panel)

	_training_elem_guide_lbl = Label.new()
	_training_elem_guide_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_training_elem_guide_lbl.add_theme_font_size_override("font_size", 12)
	_training_elem_guide_lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 1.0, 0.96))
	guide_panel.add_child(_training_elem_guide_lbl)

	# Bottom utility row
	var act_row: HBoxContainer = HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	vb.add_child(act_row)

	var rst_b: Button = Button.new()
	rst_b.text = "Reset Dummies"
	rst_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rst_b.custom_minimum_size = Vector2(0, 36)
	rst_b.pressed.connect(_on_training_reset_dummies)
	_style_training_btn(rst_b, Color(0.42, 0.90, 1.0, 1.0), false)
	act_row.add_child(rst_b)

	var ref_b: Button = Button.new()
	ref_b.text = "Refill HP / MP / Stam"
	ref_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ref_b.custom_minimum_size = Vector2(0, 36)
	ref_b.pressed.connect(func() -> void:
		var pl: Player = _get_local_player()
		if pl:
			pl.refill_training_resources()
		SoundManager.play_sfx("potion_drink", 0.70, 1.06, 0.03)
	)
	_style_training_btn(ref_b, Color(0.36, 0.96, 0.62, 1.0), false)
	act_row.add_child(ref_b)

	var ret_b: Button = Button.new()
	ret_b.text = "Return to Cabin"
	ret_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ret_b.custom_minimum_size = Vector2(0, 36)
	ret_b.pressed.connect(_on_main_menu_pressed)
	_style_training_btn(ret_b, Color(1.0, 0.74, 0.30, 1.0), false)
	act_row.add_child(ret_b)

	var cls_b: Button = Button.new()
	cls_b.text = "Resume Testing [T]"
	cls_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cls_b.custom_minimum_size = Vector2(0, 36)
	cls_b.pressed.connect(_close_training_bench)
	_style_training_btn(cls_b, Color(0.96, 0.86, 0.42, 1.0), true)
	act_row.add_child(cls_b)

	_refresh_training_bench_ui()


func _style_training_btn(btn: Button, accent: Color, active: bool) -> void:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = accent.darkened(0.55) if active else Color(0.11, 0.12, 0.19, 0.92)
	sb.border_width_left = 2 if active else 1
	sb.border_width_top = 2 if active else 1
	sb.border_width_right = 2 if active else 1
	sb.border_width_bottom = 2
	sb.border_color = accent if active else Color(accent.r, accent.g, accent.b, 0.48)
	sb.corner_radius_top_left = 7
	sb.corner_radius_top_right = 7
	sb.corner_radius_bottom_left = 7
	sb.corner_radius_bottom_right = 7
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	var hov: StyleBoxFlat = sb.duplicate()
	hov.bg_color = accent.darkened(0.42)
	hov.border_color = accent
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", hov)
	btn.add_theme_color_override("font_color", Color.WHITE if active else accent.lerp(Color.WHITE, 0.45))
	btn.add_theme_font_size_override("font_size", 12)


func _open_training_bench() -> void:
	if _training_bench_overlay == null:
		return
	tooltip_panel.visible = false
	pause_overlay.visible = false
	_training_bench_overlay.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_refresh_training_bench_ui()
	SoundManager.play_sfx("ui_click", 0.68, 1.04, 0.03)


func _close_training_bench() -> void:
	if _training_bench_overlay:
		_training_bench_overlay.visible = false
	if not level_up_overlay.visible and not inventory_overlay.visible and not merchant_overlay.visible and not pause_overlay.visible and not difficulty_overlay.visible:
		get_tree().paused = false
	SoundManager.play_sfx("ui_click", 0.64, 0.94, 0.03)


func _apply_training_bench_selection() -> void:
	var pl: Player = _get_local_player()
	if pl:
		pl.apply_training_loadout(_training_bench_weapon, _training_bench_elem, _training_bench_ring)
	_refresh_training_bench_ui()


func _refresh_training_bench_ui() -> void:
	for wid in _training_weapon_btns.keys():
		var b: Button = _training_weapon_btns[wid] as Button
		_style_training_btn(b, Color(1.0, 0.84, 0.36, 1.0), str(wid) == _training_bench_weapon)
	for eid in _training_elem_btns.keys():
		var entry: Dictionary = _training_elem_btns[eid]
		_style_training_btn(entry["btn"] as Button, entry["col"], str(eid) == _training_bench_elem)
	for rid in _training_ring_btns.keys():
		var entry: Dictionary = _training_ring_btns[rid]
		_style_training_btn(entry["btn"] as Button, entry["col"], str(rid) == _training_bench_ring)

	if _training_loadout_lbl:
		var pl: Player = _get_local_player()
		var w_name: String = str(pl.inventory.equipped_weapon.get("name", "Default Weapon")) if (pl and pl.inventory and not pl.inventory.equipped_weapon.is_empty()) else "Default Weapon"
		var r_name: String = str(pl.inventory.equipped_ring.get("name", "None")) if (pl and pl.inventory and not pl.inventory.equipped_ring.is_empty()) else "None"
		_training_loadout_lbl.text = "Equipped: %s   |   Ring: %s" % [w_name, r_name]

	if _training_elem_guide_lbl:
		var el_key: String = _training_bench_elem if _training_bench_elem != "none" else (_training_bench_ring if _training_bench_ring != "none" else "arcane")
		match el_key:
			"void":
				_training_elem_guide_lbl.text = "VOID: Drifts slowly as a glowing gravitational singularity — continuously pulls nearby targets inward and deals area DPS while passing through crowds. The closer targets get to the center, the higher the damage (~6.7× ramp at core)!"
			"fire":
				_training_elem_guide_lbl.text = "FIRE: High-damage blazing projectiles that detonate on impact for AoE splash damage and ignite targets with Burn DoT."
			"frost":
				_training_elem_guide_lbl.text = "FROST: Fast-moving piercing Ice Lances that Chill targets, cutting movement and recoil speed in half."
			"lightning":
				_training_elem_guide_lbl.text = "LIGHTNING: Ultra-fast surging bolts that Shock targets and arc Chain Lightning onto nearby enemies (try the East Range Line!)."
			"poison":
				_training_elem_guide_lbl.text = "POISON: Corrosive venom globs that inflict long-lasting high-DPS acid damage over time."
			_:
				_training_elem_guide_lbl.text = "PHYSICAL / ARCANE: Fast, low-mana crisp attacks & bolts — great baseline for comparing melee combos, bow draw power, and elemental procs."


func _on_training_reset_dummies() -> void:
	for dm in get_tree().get_nodes_in_group("dungeon_manager"):
		if dm.has_method("reset_training_dummies"):
			dm.reset_training_dummies()
	SoundManager.play_sfx("ui_click", 0.72, 1.12, 0.03)


func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().quit()


func _on_combat_event(message: String) -> void:
	event_label.text = message


func _on_achievement_unlocked(_ach_id: String, title: String, desc: String, color: Color) -> void:
	_show_banner("ACHIEVEMENT UNLOCKED: %s — %s" % [title.to_upper(), desc], color.lerp(Color.WHITE, 0.25), 3.6)
	SoundManager.play_sfx("level_up", 0.72, 1.15, 0.03)
