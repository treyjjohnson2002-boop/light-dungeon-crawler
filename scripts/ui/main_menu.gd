class_name MainMenu
extends Control
## Sleek, unobtrusive Main Menu hub:
## - Floating header & compact bottom-left launch dock keep 90%+ of the live 3D Cave / Trophy Hall open.
## - Slim translucent right-side drawer opens on demand for Starter Shop, Cosmetics, and Trophies.

@onready var cave_viewport_container: SubViewportContainer = $CaveViewportContainer
@onready var cave_scene: MenuCaveScene = $CaveViewportContainer/CaveViewport/MenuCaveScene
@onready var trophy_viewport_container: SubViewportContainer = $TrophyViewportContainer
@onready var trophy_hall_scene: MenuTrophyHallScene = $TrophyViewportContainer/TrophyViewport/MenuTrophyHallScene

@onready var treasury_label: Label = $TopBar/HeaderVBox/TreasuryLabel
@onready var scene_caption_label: Label = $TopBar/HeaderVBox/SceneCaption
@onready var feedback_label: Label = $FeedbackLabel

@onready var starter_tab_btn: Button = $TopBar/ShopTabsRow/StarterTabButton
@onready var cosmetics_tab_btn: Button = $TopBar/ShopTabsRow/CosmeticsTabButton
@onready var trophy_tab_btn: Button = $TopBar/ShopTabsRow/TrophyTabButton
@onready var settings_tab_btn: Button = $TopBar/ShopTabsRow/SettingsTabButton
@onready var toggle_drawer_btn: Button = $TopBar/ShopTabsRow/ToggleDrawerButton

@onready var top_bar: Control = $TopBar
@onready var launch_dock: PanelContainer = $LaunchDock
@onready var quick_actions_row: HBoxContainer = $LaunchDock/DockMargin/DockVBox/QuickActionsRow
@onready var play_button: Button = $LaunchDock/DockMargin/DockVBox/PlayButton
@onready var difficulty_box: HBoxContainer = $LaunchDock/DockMargin/DockVBox/DifficultyBox
@onready var camera_mode_button: Button = $LaunchDock/DockMargin/DockVBox/QuickActionsRow/CameraModeButton
@onready var reset_progress_button: Button = $LaunchDock/DockMargin/DockVBox/QuickActionsRow/ResetProgressButton
@onready var quit_button: Button = $LaunchDock/DockMargin/DockVBox/QuickActionsRow/QuitButton
@onready var loadout_summary_label: Label = $LaunchDock/DockMargin/DockVBox/LoadoutSummaryLabel

@onready var side_drawer: PanelContainer = $SideDrawer
@onready var hero_preview_rect: TextureRect = $SideDrawer/DrawerMargin/DrawerVBox/DrawerHeaderRow/HeroPreviewRect
@onready var drawer_title_label: Label = $SideDrawer/DrawerMargin/DrawerVBox/DrawerHeaderRow/DrawerHeaderVBox/DrawerTitleLabel
@onready var shop_hint_label: Label = $SideDrawer/DrawerMargin/DrawerVBox/DrawerHeaderRow/DrawerHeaderVBox/ShopHintLabel
@onready var close_drawer_btn: Button = $SideDrawer/DrawerMargin/DrawerVBox/DrawerHeaderRow/CloseDrawerButton
@onready var shop_list: VBoxContainer = $SideDrawer/DrawerMargin/DrawerVBox/ShopScroll/ShopList

var _touch_mode_button: Button = null
var _audio_mode_button: Button = null
var _active_tab: String = "" # "", "starters", "cosmetics", "trophies", "settings"
var _showing_trophy_bg: bool = false
var _focused_trophy_id: String = ""
var _reset_confirm_timer: float = 0.0
var _feedback_timer: float = 0.0


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.clear_mobile_inputs()
	GameState.carried_run_state = {}

	_setup_mobile_menu_controls()

	camera_mode_button.pressed.connect(_on_camera_mode_clicked)
	play_button.pressed.connect(_on_play_pressed)
	reset_progress_button.pressed.connect(_on_reset_progress_clicked)
	quit_button.pressed.connect(_on_quit_pressed)
	starter_tab_btn.pressed.connect(func() -> void: _on_tab_button_pressed("starters"))
	cosmetics_tab_btn.pressed.connect(func() -> void: _on_tab_button_pressed("cosmetics"))
	trophy_tab_btn.pressed.connect(func() -> void: _on_tab_button_pressed("trophies"))
	settings_tab_btn.pressed.connect(func() -> void: _on_tab_button_pressed("settings"))
	toggle_drawer_btn.pressed.connect(_on_scene_toggle_pressed)
	close_drawer_btn.pressed.connect(_close_drawer)

	GameState.meta_progress_changed.connect(_refresh_all)
	GameState.audio_settings_changed.connect(_refresh_quick_audio_button)
	resized.connect(_apply_mobile_safe_areas)
	_apply_background_mode(false)
	side_drawer.visible = false
	_apply_mobile_safe_areas()
	_refresh_all()


func _setup_mobile_menu_controls() -> void:
	_touch_mode_button = Button.new()
	_touch_mode_button.custom_minimum_size = Vector2(82, 28)
	_touch_mode_button.add_theme_font_size_override("font_size", 11)
	_touch_mode_button.pressed.connect(_on_touch_mode_clicked)
	quick_actions_row.add_child(_touch_mode_button)
	quick_actions_row.move_child(_touch_mode_button, reset_progress_button.get_index())

	_audio_mode_button = Button.new()
	_audio_mode_button.custom_minimum_size = Vector2(84, 28)
	_audio_mode_button.add_theme_font_size_override("font_size", 11)
	_audio_mode_button.pressed.connect(_on_audio_mode_clicked)
	quick_actions_row.add_child(_audio_mode_button)
	quick_actions_row.move_child(_audio_mode_button, reset_progress_button.get_index())

	if GameState.is_mobile_platform() or GameState.is_web_platform():
		quit_button.visible = false


func _apply_mobile_safe_areas() -> void:
	var vp_size: Vector2 = size if size.x > 10.0 else get_viewport_rect().size
	var insets: Dictionary = GameState.get_safe_area_insets(vp_size)
	var pad_l: float = maxf(18.0, float(insets["left"]) + 14.0)
	var pad_r: float = maxf(18.0, float(insets["right"]) + 14.0)
	var pad_t: float = maxf(14.0, float(insets["top"]) + 10.0)
	var pad_b: float = maxf(16.0, float(insets["bottom"]) + 12.0)

	if top_bar:
		top_bar.offset_left = pad_l
		top_bar.offset_right = -pad_r
		top_bar.offset_top = pad_t
		top_bar.offset_bottom = pad_t + 78.0
	if launch_dock:
		launch_dock.offset_left = pad_l
		launch_dock.offset_right = pad_l + 448.0
		launch_dock.offset_bottom = -pad_b
		launch_dock.offset_top = -pad_b - 170.0
	if feedback_label:
		feedback_label.offset_left = pad_l + 464.0
		feedback_label.offset_bottom = -pad_b
		feedback_label.offset_top = -pad_b - 34.0
	if side_drawer:
		side_drawer.offset_right = -pad_r + 18.0
		side_drawer.offset_bottom = -pad_b + 16.0


func _on_touch_mode_clicked() -> void:
	GameState.cycle_touch_controls_mode()
	SoundManager.play_sfx("ui_click", 0.65, 1.0, 0.04)
	_show_feedback("Touch Controls: %s" % GameState.get_touch_controls_mode_label(), Color(0.55, 0.94, 1.0, 1.0))


func _refresh_quick_audio_button() -> void:
	if _audio_mode_button:
		_audio_mode_button.text = "Sfx: %s" % GameState.get_audio_mode_label()


func _on_audio_mode_clicked() -> void:
	var mode_lbl: String = GameState.cycle_audio_mode()
	if not GameState.audio_muted:
		SoundManager.play_sfx("ui_click", 0.72, 1.08, 0.03)
	_show_feedback("Audio: %s" % mode_lbl, Color(0.75, 0.96, 0.72, 1.0))


func _process(delta: float) -> void:
	if _reset_confirm_timer > 0.0:
		_reset_confirm_timer -= delta
		if _reset_confirm_timer <= 0.0:
			_reset_confirm_timer = 0.0
			_refresh_reset_button()
	if _feedback_timer > 0.0:
		_feedback_timer -= delta
		if _feedback_timer <= 0.0:
			feedback_label.text = ""


func _show_feedback(msg: String, col: Color, duration: float = 4.2) -> void:
	feedback_label.text = msg
	feedback_label.add_theme_color_override("font_color", col)
	_feedback_timer = duration


func _refresh_reset_button() -> void:
	if reset_progress_button == null:
		return
	if _reset_confirm_timer > 0.0:
		reset_progress_button.text = "Confirm!"
		reset_progress_button.add_theme_color_override("font_color", Color(1.0, 0.28, 0.24, 1.0))
	else:
		reset_progress_button.text = "Reset"
		reset_progress_button.add_theme_color_override("font_color", Color(1.0, 0.56, 0.48, 1.0))


func _on_tab_button_pressed(tab_id: String) -> void:
	SoundManager.play_sfx("ui_click", 0.62, 1.04, 0.03)
	if _active_tab == tab_id and side_drawer.visible:
		_close_drawer()
		return
	_switch_tab(tab_id)


func _switch_tab(tab_id: String) -> void:
	_active_tab = tab_id
	var is_open: bool = not _active_tab.is_empty()
	side_drawer.visible = is_open
	if _active_tab == "trophies":
		_apply_background_mode(true)
	elif is_open and _active_tab != "settings":
		_apply_background_mode(false)
	_refresh_shop()


func _close_drawer() -> void:
	_active_tab = ""
	side_drawer.visible = false
	_refresh_tab_buttons()


func _on_scene_toggle_pressed() -> void:
	if side_drawer.visible:
		_close_drawer()
		return
	_apply_background_mode(not _showing_trophy_bg)
	_refresh_tab_buttons()


func _apply_background_mode(show_trophies: bool) -> void:
	_showing_trophy_bg = show_trophies
	if cave_viewport_container:
		cave_viewport_container.visible = not show_trophies
	if trophy_viewport_container:
		trophy_viewport_container.visible = show_trophies
	if show_trophies and trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		trophy_hall_scene.refresh_trophies()
		trophy_hall_scene.focus_trophy(_focused_trophy_id)
	SoundManager.set_ambient_theme("trophy_hall" if show_trophies else "menu_cave", false)
	_update_scene_caption()


func _update_scene_caption() -> void:
	if scene_caption_label == null:
		return
	if _showing_trophy_bg:
		scene_caption_label.text = "Hall of Trophies — %d/%d Bosses Claimed  |  %d Total Kills" % [
			GameState.get_unique_bosses_slain(),
			GameState.get_total_boss_types(),
			GameState.get_total_kills(),
		]
	else:
		scene_caption_label.text = "Preparing at the Whispering Cave Mouth..."


func _refresh_all() -> void:
	var diff_info: Dictionary = GameState.get_difficulty_info()
	treasury_label.text = "Gold: %dg   |   Bag: %d   |   Runs: %d   |   Bosses: %d/%d   |   %s" % [
		GameState.banked_gold,
		GameState.get_max_inventory_slots(),
		GameState.runs_completed,
		GameState.get_unique_bosses_slain(),
		GameState.get_total_boss_types(),
		str(diff_info["name"]),
	]

	var cam_txt: String = "1st-Person" if GameState.first_person_camera else "Isometric"
	camera_mode_button.text = ("Cam: %s" % cam_txt) if GameState.is_touch_controls_active() else ("Cam: %s (V)" % cam_txt)
	if _touch_mode_button:
		var t_short: String = "On" if GameState.touch_controls_mode == "on" else ("Off" if GameState.touch_controls_mode == "off" else "Auto")
		_touch_mode_button.text = "Touch: %s" % t_short
	if _audio_mode_button:
		_audio_mode_button.text = "Sfx: %s" % GameState.get_audio_mode_label()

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

	if hero_preview_rect:
		hero_preview_rect.texture = InventoryArt.get_hero_armor_preview(
			preview_weapon,
			preview_armor,
			preview_relic,
			GameState.equipped_cape,
			GameState.equipped_aura
		)

	var cape_name: String = str(GameState.get_cape_cosmetic()["name"])
	var aura_name: String = str(GameState.get_aura_cosmetic()["name"])
	var starters_txt: String = "%d Pot" % (1 + extra_potions)
	if has_elixir:
		starters_txt += ", Elixir"
	if not preview_weapon.is_empty():
		starters_txt += ", " + str(preview_weapon["name"])
	if not preview_armor.is_empty():
		starters_txt += ", " + str(preview_armor["name"])
	if not preview_relic.is_empty():
		starters_txt += ", " + str(preview_relic["name"])

	loadout_summary_label.text = "%s  |  %s  |  %s" % [cape_name, aura_name, starters_txt]


func _refresh_difficulty_buttons() -> void:
	for child in difficulty_box.get_children():
		child.queue_free()

	for tier_info in GameState.DIFFICULTY_TIERS:
		var t_num: int = int(tier_info["tier"])
		var t_name: String = str(tier_info["name"])
		var is_unlocked: bool = t_num <= GameState.highest_unlocked_difficulty
		var is_selected: bool = t_num == GameState.current_difficulty_tier

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 28)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 11)
		btn.disabled = not is_unlocked
		btn.tooltip_text = "Tier %d: %s — %s" % [t_num, t_name, str(tier_info["summary"])]
		if is_unlocked:
			var short_name: String = t_name.left(4) if t_name.length() > 7 else t_name
			btn.text = ("★ " + short_name) if is_selected else short_name
			btn.add_theme_color_override("font_color", tier_info["color"])
			var chosen: int = t_num
			btn.pressed.connect(func() -> void: _on_difficulty_clicked(chosen))
		else:
			btn.text = "T%d 🔒" % t_num
		difficulty_box.add_child(btn)


func _refresh_tab_buttons() -> void:
	starter_tab_btn.text = "[ Shop ]" if _active_tab == "starters" else "Shop"
	cosmetics_tab_btn.text = "[ Cosmetics ]" if _active_tab == "cosmetics" else "Cosmetics"
	trophy_tab_btn.text = "[ Trophies ]" if _active_tab == "trophies" else "Trophies"
	if settings_tab_btn:
		settings_tab_btn.text = "[ Settings ]" if _active_tab == "settings" else "Settings"
	if toggle_drawer_btn:
		if side_drawer.visible:
			toggle_drawer_btn.text = "Hide"
			toggle_drawer_btn.tooltip_text = "Hide side panel to admire the full 3D scene"
		else:
			toggle_drawer_btn.text = "Cave" if _showing_trophy_bg else "Hall"
			toggle_drawer_btn.tooltip_text = "Switch full-screen 3D background between Campfire Cave and Trophy Hall"


func _refresh_shop() -> void:
	_refresh_tab_buttons()

	for child in shop_list.get_children():
		child.queue_free()

	if _active_tab.is_empty():
		return

	if hero_preview_rect:
		hero_preview_rect.visible = (_active_tab != "trophies" and _active_tab != "settings")

	if _active_tab == "starters":
		drawer_title_label.text = "Starter Shop"
		shop_hint_label.text = "Permanent bag upgrades & run starter gear:"
		_populate_starter_shop()
	elif _active_tab == "cosmetics":
		drawer_title_label.text = "Hero Cosmetics"
		shop_hint_label.text = "Customize your knight's cloak, crest & aura:"
		_populate_cosmetics_shop()
	elif _active_tab == "settings":
		drawer_title_label.text = "Settings"
		shop_hint_label.text = "Audio volumes, camera sensitivity & brightness:"
		_populate_settings_tab()
	else:
		drawer_title_label.text = "Hall of Trophies"
		shop_hint_label.text = "Click any Boss Trophy to focus its 3D pedestal:"
		_populate_trophy_tab()


func _add_settings_section_header(title: String, col: Color) -> void:
	var lbl: Label = Label.new()
	lbl.text = "— %s —" % title
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", col)
	shop_list.add_child(lbl)


func _add_settings_slider(
	label_text: String,
	min_val: float,
	max_val: float,
	step_val: float,
	initial_val: float,
	on_live_change: Callable,
	on_commit: Callable
) -> HSlider:
	var card: PanelContainer = PanelContainer.new()
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.09, 0.14, 0.72)
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.border_color = Color(0.45, 0.42, 0.56, 0.35)
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_right = 6
	sb.corner_radius_bottom_left = 6
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	card.add_theme_stylebox_override("panel", sb)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	card.add_child(vbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	vbox.add_child(top_row)

	var name_lbl: Label = Label.new()
	name_lbl.text = label_text
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.add_theme_font_size_override("font_size", 12)
	name_lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84, 1.0))
	top_row.add_child(name_lbl)

	var val_lbl: Label = Label.new()
	val_lbl.text = "%d%%" % int(round(initial_val * 100.0))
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
		val_lbl.text = "%d%%" % int(round(v * 100.0))
		on_live_change.call(v)
	)
	slider.drag_ended.connect(func(_changed: bool) -> void:
		on_commit.call(slider.value)
	)
	vbox.add_child(slider)
	shop_list.add_child(card)
	return slider


func _populate_settings_tab() -> void:
	_add_settings_section_header("Audio", Color(0.68, 0.94, 0.78, 1.0))

	var mute_btn: Button = _make_drawer_button(38)
	mute_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var update_mute_btn := func() -> void:
		if GameState.audio_muted:
			mute_btn.text = "Audio: MUTED (Tap to Unmute)"
			mute_btn.add_theme_color_override("font_color", Color(1.0, 0.48, 0.42, 1.0))
		else:
			mute_btn.text = "Audio: ACTIVE (Tap to Mute)"
			mute_btn.add_theme_color_override("font_color", Color(0.55, 1.0, 0.68, 1.0))
	update_mute_btn.call()
	mute_btn.pressed.connect(func() -> void:
		GameState.set_audio_muted(not GameState.audio_muted, true)
		update_mute_btn.call()
		if not GameState.audio_muted:
			SoundManager.play_sfx("ui_click", 0.72, 1.08, 0.03)
	)
	shop_list.add_child(mute_btn)

	_add_settings_slider(
		"Master Volume", 0.0, 1.0, 0.05, GameState.master_volume,
		func(v: float) -> void: GameState.set_master_volume(v, false),
		func(v: float) -> void:
			GameState.set_master_volume(v, true)
			if not GameState.audio_muted:
				SoundManager.play_sfx("ui_click", 0.7, 1.0, 0.02)
	)
	_add_settings_slider(
		"Sound Effects (SFX)", 0.0, 1.0, 0.05, GameState.sfx_volume,
		func(v: float) -> void: GameState.set_sfx_volume(v, false),
		func(v: float) -> void:
			GameState.set_sfx_volume(v, true)
			if not GameState.audio_muted:
				SoundManager.play_sfx("ui_click", 0.75, 1.06, 0.03)
	)
	_add_settings_slider(
		"Ambient Environment", 0.0, 1.0, 0.05, GameState.ambient_volume,
		func(v: float) -> void: GameState.set_ambient_volume(v, false),
		func(v: float) -> void: GameState.set_ambient_volume(v, true)
	)

	_add_settings_section_header("Camera Sensitivity", Color(0.66, 0.88, 1.0, 1.0))
	_add_settings_slider(
		"Mouse Look Sensitivity", 0.25, 2.5, 0.05, GameState.camera_mouse_sensitivity,
		func(v: float) -> void: GameState.set_camera_mouse_sensitivity(v, false),
		func(v: float) -> void: GameState.set_camera_mouse_sensitivity(v, true)
	)
	_add_settings_slider(
		"Touch Look Sensitivity", 0.25, 2.5, 0.05, GameState.camera_touch_sensitivity,
		func(v: float) -> void: GameState.set_camera_touch_sensitivity(v, false),
		func(v: float) -> void: GameState.set_camera_touch_sensitivity(v, true)
	)

	_add_settings_section_header("Display", Color(1.0, 0.88, 0.56, 1.0))
	_add_settings_slider(
		"Brightness", 0.6, 1.6, 0.05, GameState.brightness_level,
		func(v: float) -> void: GameState.set_brightness_level(v, false),
		func(v: float) -> void: GameState.set_brightness_level(v, true)
	)

	var reset_btn: Button = _make_drawer_button(38)
	reset_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	reset_btn.text = "Reset Settings to Defaults"
	reset_btn.add_theme_color_override("font_color", Color(1.0, 0.78, 0.45, 1.0))
	reset_btn.pressed.connect(func() -> void:
		GameState.reset_settings_to_defaults()
		SoundManager.play_sfx("ui_click", 0.72, 1.04, 0.03)
		_refresh_shop()
		_show_feedback("Settings reset to defaults.", Color(0.68, 0.94, 1.0, 1.0))
	)
	shop_list.add_child(reset_btn)


func _make_drawer_button(min_h: int = 48) -> Button:
	var btn: Button = Button.new()
	btn.custom_minimum_size = Vector2(0, min_h)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.clip_text = true
	btn.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	btn.add_theme_font_size_override("font_size", 12)
	return btn


func _populate_starter_shop() -> void:
	var bp_btn: Button = _make_drawer_button(50)
	bp_btn.icon = InventoryArt.get_backpack_icon()
	var next_cost: int = GameState.get_next_backpack_cost()
	var cur_slots: int = GameState.get_max_inventory_slots()
	if next_cost < 0:
		bp_btn.text = "[MAX ✓] Backpack (%d slots)" % cur_slots
		bp_btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65, 1.0))
	else:
		var next_slots: int = cur_slots + GameState.BACKPACK_SLOTS_PER_LEVEL
		bp_btn.text = "[%dg] Backpack +%d Slots (%d → %d)" % [next_cost, GameState.BACKPACK_SLOTS_PER_LEVEL, cur_slots, next_slots]
		bp_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0) if GameState.banked_gold >= next_cost else Color(0.65, 0.62, 0.62, 1.0))
	bp_btn.pressed.connect(_on_backpack_clicked)
	shop_list.add_child(bp_btn)

	for entry in GameState.STARTER_SHOP:
		var s_id: String = str(entry["id"])
		var item_id: String = str(entry["item_id"])
		var cost: int = int(entry["cost"])
		var is_owned: bool = GameState.owned_starters.has(s_id)
		var is_enabled: bool = GameState.enabled_starters.has(s_id)

		var btn: Button = _make_drawer_button(52)
		btn.icon = InventoryArt.get_item_icon(item_id)

		if is_owned:
			var tag: String = "[ON ✓]" if is_enabled else "[OFF]"
			btn.text = "%s %s\n%s" % [tag, str(entry["name"]), str(entry["description"])]
			btn.add_theme_color_override("font_color", Color(0.45, 1.0, 0.65, 1.0) if is_enabled else Color(0.7, 0.72, 0.78, 1.0))
		else:
			btn.text = "[%dg] %s\n%s" % [cost, str(entry["name"]), str(entry["description"])]
			btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0) if GameState.banked_gold >= cost else Color(0.65, 0.62, 0.62, 1.0))

		var chosen_id: String = s_id
		btn.pressed.connect(func() -> void: _on_starter_clicked(chosen_id))
		shop_list.add_child(btn)


func _populate_cosmetics_shop() -> void:
	var cape_hdr: Label = Label.new()
	cape_hdr.text = "— Cloaks & Crests —"
	cape_hdr.add_theme_font_size_override("font_size", 12)
	cape_hdr.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0, 1.0))
	shop_list.add_child(cape_hdr)

	for entry in GameState.CAPE_COSMETICS:
		var c_id: String = str(entry["id"])
		var cost: int = int(entry["cost"])
		var is_owned: bool = GameState.owned_capes.has(c_id)
		var is_equipped: bool = GameState.equipped_cape == c_id

		var btn: Button = _make_drawer_button(40)
		if is_equipped:
			btn.text = "[EQUIPPED ✓] %s\n%s" % [str(entry["name"]), str(entry["description"])]
			btn.add_theme_color_override("font_color", (entry["crest_color"] as Color).lerp(Color.WHITE, 0.25))
		elif is_owned:
			btn.text = "[EQUIP] %s\n%s" % [str(entry["name"]), str(entry["description"])]
			btn.add_theme_color_override("font_color", Color(0.86, 0.9, 0.96, 1.0))
		else:
			btn.text = "[%dg] %s\n%s" % [cost, str(entry["name"]), str(entry["description"])]
			btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0) if GameState.banked_gold >= cost else Color(0.65, 0.62, 0.62, 1.0))

		var chosen_id: String = c_id
		btn.pressed.connect(func() -> void: _on_cape_clicked(chosen_id))
		shop_list.add_child(btn)

	var aura_hdr: Label = Label.new()
	aura_hdr.text = "— Hero Auras —"
	aura_hdr.add_theme_font_size_override("font_size", 12)
	aura_hdr.add_theme_color_override("font_color", Color(0.75, 0.88, 1.0, 1.0))
	shop_list.add_child(aura_hdr)

	for entry in GameState.AURA_COSMETICS:
		var a_id: String = str(entry["id"])
		var cost: int = int(entry["cost"])
		var is_owned: bool = GameState.owned_auras.has(a_id)
		var is_equipped: bool = GameState.equipped_aura == a_id

		var btn: Button = _make_drawer_button(40)
		if is_equipped:
			btn.text = "[EQUIPPED ✓] %s\n%s" % [str(entry["name"]), str(entry["description"])]
			btn.add_theme_color_override("font_color", (entry["light_color"] as Color).lerp(Color.WHITE, 0.2))
		elif is_owned:
			btn.text = "[EQUIP] %s\n%s" % [str(entry["name"]), str(entry["description"])]
			btn.add_theme_color_override("font_color", Color(0.86, 0.9, 0.96, 1.0))
		else:
			btn.text = "[%dg] %s\n%s" % [cost, str(entry["name"]), str(entry["description"])]
			btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0) if GameState.banked_gold >= cost else Color(0.65, 0.62, 0.62, 1.0))

		var chosen_id: String = a_id
		btn.pressed.connect(func() -> void: _on_aura_clicked(chosen_id))
		shop_list.add_child(btn)


func _populate_trophy_tab() -> void:
	var summary_btn: Button = _make_drawer_button(36)
	summary_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	summary_btn.text = "[ OVERVIEW ]  Bosses: %d/%d  |  Kills: %d" % [
		GameState.get_unique_bosses_slain(),
		GameState.get_total_boss_types(),
		GameState.get_total_kills(),
	]
	summary_btn.add_theme_color_override("font_color", Color(1.0, 0.90, 0.45, 1.0))
	summary_btn.pressed.connect(func() -> void: _on_trophy_card_clicked(""))
	shop_list.add_child(summary_btn)

	var boss_hdr: Label = Label.new()
	boss_hdr.text = "— Boss Pedestals —"
	boss_hdr.add_theme_font_size_override("font_size", 12)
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

		var btn: Button = _make_drawer_button(54)
		btn.icon = InventoryArt.get_trophy_icon(tid, unlocked)

		var focus_tag: String = " 👁" if is_focused else ""
		if unlocked:
			btn.text = "[★ x%d]%s %s\n%s (%s)" % [
				kills,
				focus_tag,
				str(entry["trophy_name"]),
				str(entry["name"]),
				str(entry["act"]),
			]
			btn.add_theme_color_override("font_color", accent.lerp(Color.WHITE, 0.25))
		else:
			btn.text = "[LOCKED]%s %s\n%s" % [
				focus_tag,
				str(entry["name"]),
				str(entry["act"]),
			]
			btn.add_theme_color_override("font_color", Color(0.62, 0.64, 0.72, 1.0))

		var chosen_tid: String = tid
		btn.pressed.connect(func() -> void: _on_trophy_card_clicked(chosen_tid))
		shop_list.add_child(btn)

	var foe_hdr: Label = Label.new()
	foe_hdr.text = "— Kill Tallies —"
	foe_hdr.add_theme_font_size_override("font_size", 12)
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

		var btn: Button = _make_drawer_button(48)
		btn.icon = InventoryArt.get_trophy_icon(tid, unlocked)
		btn.text = "[%s | %d] %s\n%s" % [
			rank_str,
			kills,
			str(entry["name"]),
			str(entry["trophy_name"]),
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
		_show_feedback("Viewing full Hall of Trophies.", Color(1.0, 0.88, 0.45, 1.0))
	else:
		var def: Dictionary = GameState.get_trophy_def(_focused_trophy_id)
		var kills: int = GameState.get_kill_count(_focused_trophy_id)
		_show_feedback(
			"Inspecting %s (%s) — Slain %d time(s)." % [
				str(def.get("trophy_name", "Trophy")),
				str(def.get("name", "")),
				kills,
			],
			(def.get("color", Color.GOLD) as Color).lerp(Color.WHITE, 0.25)
		)
	_refresh_shop()


func _on_difficulty_clicked(tier: int) -> void:
	SoundManager.play_sfx("ui_click", 0.68, 1.0, 0.04)
	var info: Dictionary = GameState.set_difficulty(tier)
	_show_feedback("Difficulty: %s — %s" % [str(info["name"]), str(info["summary"])], info["color"])


func _on_backpack_clicked() -> void:
	var res: Dictionary = GameState.buy_backpack_upgrade()
	SoundManager.play_sfx("pickup_item" if bool(res["ok"]) else "ui_click", 0.72, 1.02, 0.04)
	_show_feedback(str(res["message"]), Color(0.5, 1.0, 0.68, 1.0) if bool(res["ok"]) else Color(1.0, 0.45, 0.4, 1.0))


func _on_camera_mode_clicked() -> void:
	SoundManager.play_sfx("ui_click", 0.65, 1.0, 0.04)
	var is_fp: bool = GameState.toggle_camera_mode()
	var mode_txt: String = "First-Person" if is_fp else "Isometric"
	_show_feedback("Camera set to %s (press V in-game)." % mode_txt, Color(0.62, 0.92, 1.0, 1.0))


func _on_starter_clicked(starter_id: String) -> void:
	var res: Dictionary = GameState.buy_or_toggle_starter(starter_id)
	SoundManager.play_sfx("pickup_item" if bool(res["ok"]) else "ui_click", 0.72, 1.04, 0.04)
	_show_feedback(str(res["message"]), Color(0.5, 1.0, 0.68, 1.0) if bool(res["ok"]) else Color(1.0, 0.45, 0.4, 1.0))


func _on_cape_clicked(cape_id: String) -> void:
	var res: Dictionary = GameState.buy_or_equip_cape(cape_id)
	SoundManager.play_sfx("pickup_item" if bool(res["ok"]) else "ui_click", 0.72, 1.04, 0.04)
	_show_feedback(str(res["message"]), Color(0.5, 1.0, 0.68, 1.0) if bool(res["ok"]) else Color(1.0, 0.45, 0.4, 1.0))


func _on_aura_clicked(aura_id: String) -> void:
	var res: Dictionary = GameState.buy_or_equip_aura(aura_id)
	SoundManager.play_sfx("pickup_item" if bool(res["ok"]) else "ui_click", 0.72, 1.06, 0.04)
	_show_feedback(str(res["message"]), Color(0.5, 1.0, 0.68, 1.0) if bool(res["ok"]) else Color(1.0, 0.45, 0.4, 1.0))


func _on_reset_progress_clicked() -> void:
	SoundManager.play_sfx("ui_click", 0.68, 0.88, 0.03)
	if _reset_confirm_timer <= 0.0:
		_reset_confirm_timer = 4.5
		_refresh_reset_button()
		_show_feedback("Click Reset again within 4s to clear Treasury Gold & Shop items!", Color(1.0, 0.45, 0.35, 1.0), 4.5)
		return
	_reset_confirm_timer = 0.0
	GameState.reset_gold_and_shop()
	_refresh_reset_button()
	_show_feedback("Treasury Gold & Shop items reset to 0g!", Color(0.55, 0.96, 1.0, 1.0))


func _on_play_pressed() -> void:
	SoundManager.play_sfx("ui_click", 0.76, 1.08, 0.02)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/loading_screen.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
