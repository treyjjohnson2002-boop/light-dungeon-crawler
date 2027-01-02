class_name MainMenu
extends Control
## Sleek, unobtrusive Main Menu hub:
## - Floating header & compact bottom-left launch dock keep 90%+ of the live 3D Cave / Trophy Hall open.
## - Slim translucent right-side drawer opens on demand for Starter Shop, Cosmetics, and Trophies.

@onready var cave_viewport_container: SubViewportContainer = $CaveViewportContainer
@onready var cave_viewport: SubViewport = $CaveViewportContainer/CaveViewport
@onready var cave_scene: MenuCaveScene = $CaveViewportContainer/CaveViewport/MenuCaveScene
@onready var trophy_viewport_container: SubViewportContainer = $TrophyViewportContainer
@onready var trophy_viewport: SubViewport = $TrophyViewportContainer/TrophyViewport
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
var _ui_pulse_time: float = 0.0
var _title_label: Label = null
var _play_btn_style: StyleBoxFlat = null
var _viewing_achievements_wall: bool = false
var _explore_cabin_btn: Button = null
var _cabin_overlay: CabinExploreOverlay = null
var _in_cabin_explore: bool = false


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.clear_mobile_inputs()
	GameState.carried_run_state = {}

	if GameState.is_mobile_platform():
		# iOS Safari WebGL2 (Metal ANGLE) can black out SubViewports when 4x MSAA + FXAA
		# offscreen FBOs are active alongside dense cabin furniture & upgrades.
		var root_vp: Viewport = get_viewport()
		if root_vp:
			root_vp.msaa_3d = Viewport.MSAA_DISABLED
			root_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			root_vp.use_hdr_2d = false
		for svp in [cave_viewport, trophy_viewport]:
			if svp:
				svp.msaa_3d = SubViewport.MSAA_DISABLED
				svp.screen_space_aa = SubViewport.SCREEN_SPACE_AA_DISABLED
				svp.use_hdr_2d = false

	_setup_mobile_menu_controls()
	_setup_menu_spunk_ui()
	_setup_cabin_explore_ui()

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
	GameState.cabin_progress_changed.connect(_on_cabin_progress_changed)
	GameState.armory_weapons_changed.connect(_refresh_all)
	GameState.stash_changed.connect(_refresh_all)
	GameState.audio_settings_changed.connect(_refresh_quick_audio_button)
	if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		trophy_hall_scene.cabin_shop_requested.connect(_on_cabin_shop_requested)
		trophy_hall_scene.cabin_cosmetics_requested.connect(_on_cabin_cosmetics_requested)
		trophy_hall_scene.cabin_dungeon_launch_requested.connect(_on_cabin_dungeon_launch_requested)
		trophy_hall_scene.cabin_armory_requested.connect(_on_cabin_armory_requested)
		trophy_hall_scene.cabin_stash_requested.connect(_on_cabin_stash_requested)
		trophy_hall_scene.cabin_inspect_message.connect(_on_cabin_inspect_message)
	resized.connect(_apply_mobile_safe_areas)
	_apply_background_mode(false)
	side_drawer.visible = false
	_apply_mobile_safe_areas()
	_refresh_all()
	if GameState.return_to_cabin_on_menu:
		GameState.return_to_cabin_on_menu = false
		call_deferred("_enter_cabin_explore_mode")


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _setup_cabin_explore_ui() -> void:
	_cabin_overlay = CabinExploreOverlay.new()
	_cabin_overlay.visible = false
	add_child(_cabin_overlay)
	_cabin_overlay.exit_explore_requested.connect(_exit_cabin_explore_mode)
	_cabin_overlay.resume_walk_requested.connect(_resume_cabin_walk)
	_cabin_overlay.pause_requested.connect(_open_cabin_pause_menu)
	_cabin_overlay.pause_resumed.connect(_resume_cabin_walk)
	_cabin_overlay.pause_dungeon_requested.connect(_on_cabin_dungeon_launch_requested)
	_cabin_overlay.pause_stash_requested.connect(_on_cabin_stash_requested)
	_cabin_overlay.pause_cosmetics_requested.connect(_on_cabin_cosmetics_requested)
	_cabin_overlay.training_grounds_requested.connect(func() -> void:
		_exit_cabin_explore_mode()
		_launch_training_grounds()
	)
	_cabin_overlay.quit_requested.connect(_on_quit_pressed)
	_cabin_overlay.shop_closed.connect(_on_cabin_modal_closed)
	_cabin_overlay.armory_closed.connect(_on_cabin_modal_closed)
	_cabin_overlay.stash_closed.connect(_on_cabin_modal_closed)
	_cabin_overlay.dungeon_launch_confirmed.connect(func() -> void:
		_exit_cabin_explore_mode()
		_launch_selected_dungeon()
	)
	_cabin_overlay.waygate_cancelled.connect(_on_cabin_modal_closed)
	_cabin_overlay.touch_move_changed.connect(func(v: Vector2) -> void:
		if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
			trophy_hall_scene.set_touch_move_vector(v)
	)
	_cabin_overlay.touch_look_dragged.connect(func(d: Vector2) -> void:
		if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
			trophy_hall_scene.handle_explore_touch_look(d)
	)
	_cabin_overlay.touch_interact_pressed.connect(func() -> void:
		if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
			trophy_hall_scene.trigger_explore_interact()
	)
	_cabin_overlay.touch_jump_pressed.connect(func() -> void:
		if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
			trophy_hall_scene.trigger_explore_jump()
	)


func _on_cabin_progress_changed() -> void:
	if _cabin_overlay != null and _cabin_overlay.is_shop_open():
		_cabin_overlay.refresh_shop()
	_update_scene_caption()


func _on_cabin_shop_requested() -> void:
	if not _in_cabin_explore or _cabin_overlay == null:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		trophy_hall_scene.set_explore_input_paused(true)
	_cabin_overlay.open_shop()


func _on_cabin_cosmetics_requested() -> void:
	_exit_cabin_explore_mode()
	_switch_tab("cosmetics")


func _on_cabin_dungeon_launch_requested() -> void:
	if not _in_cabin_explore or _cabin_overlay == null:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		trophy_hall_scene.set_explore_input_paused(true)
	_cabin_overlay.open_dungeon_selector()


func _on_cabin_armory_requested() -> void:
	if not _in_cabin_explore or _cabin_overlay == null:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		trophy_hall_scene.set_explore_input_paused(true)
	_cabin_overlay.open_armory_forge()


func _on_cabin_stash_requested() -> void:
	if not _in_cabin_explore or _cabin_overlay == null:
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		trophy_hall_scene.set_explore_input_paused(true)
	_cabin_overlay.open_stash()


func _open_cabin_pause_menu() -> void:
	if not _in_cabin_explore or _cabin_overlay == null:
		return
	SoundManager.play_sfx("ui_click", 0.68, 1.0, 0.03)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var z_name: String = "Home Cabin"
	if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		trophy_hall_scene.set_explore_input_paused(true)
		z_name = trophy_hall_scene.get_zone_label()
	_cabin_overlay.open_pause_menu(z_name)


func _on_cabin_inspect_message(title: String, body: String, accent: Color) -> void:
	if _cabin_overlay != null:
		_cabin_overlay.show_inspect_toast(title, body, accent)


func _on_cabin_modal_closed() -> void:
	_resume_cabin_walk()


func _enter_cabin_explore_mode() -> void:
	_in_cabin_explore = true
	_close_drawer()
	_apply_background_mode(true)
	if top_bar:
		top_bar.visible = false
	if launch_dock:
		launch_dock.visible = false
	if feedback_label:
		feedback_label.visible = false
	if _cabin_overlay:
		_cabin_overlay.close_all_modals()
		_cabin_overlay.visible = true
	if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		trophy_hall_scene.set_explore_mode(true)
	_resume_cabin_walk()


func _exit_cabin_explore_mode() -> void:
	_in_cabin_explore = false
	if _cabin_overlay:
		_cabin_overlay.close_all_modals()
		_cabin_overlay.visible = false
	if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		trophy_hall_scene.set_explore_mode(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if top_bar:
		top_bar.visible = true
	if launch_dock:
		launch_dock.visible = true
	if feedback_label:
		feedback_label.visible = true
	_refresh_all()


func _resume_cabin_walk() -> void:
	if not _in_cabin_explore:
		return
	if _cabin_overlay and _cabin_overlay.is_any_modal_open():
		return
	if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		trophy_hall_scene.set_explore_input_paused(false)
	if not GameState.is_touch_controls_active():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if not _in_cabin_explore:
		return
	if event.is_action_pressed("pause_game") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE):
		get_viewport().set_input_as_handled()
		if _cabin_overlay and _cabin_overlay.is_shop_open():
			_cabin_overlay.close_shop()
		elif _cabin_overlay and _cabin_overlay.is_stash_open():
			_cabin_overlay.close_stash()
		elif _cabin_overlay and _cabin_overlay.is_armory_forge_open():
			_cabin_overlay.close_armory_forge()
		elif _cabin_overlay and _cabin_overlay.is_dungeon_selector_open():
			_cabin_overlay.close_dungeon_selector()
		elif _cabin_overlay and _cabin_overlay.is_settings_open():
			_cabin_overlay.close_settings_to_pause()
		elif _cabin_overlay and _cabin_overlay.is_pause_open():
			_cabin_overlay.close_pause_menu()
		else:
			_open_cabin_pause_menu()
		return

	if _cabin_overlay and _cabin_overlay.is_any_modal_open():
		return
	if GameState.is_touch_controls_active():
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
			trophy_hall_scene.handle_explore_mouse_motion((event as InputEventMouseMotion).relative)
	elif event is InputEventMouseButton and event.pressed and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
				trophy_hall_scene.trigger_explore_interact()
		else:
			# Avoid hijacking clicks on top-right Resume/Exit buttons
			var mpos: Vector2 = (event as InputEventMouseButton).position
			if mpos.y > 72.0:
				_resume_cabin_walk()
	elif event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_E):
		if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
			trophy_hall_scene.trigger_explore_interact()
	elif event.is_action_pressed("jump") or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_SPACE):
		if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
			trophy_hall_scene.trigger_explore_jump()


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
	if _in_cabin_explore and _cabin_overlay != null and trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		var captured: bool = (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
		_cabin_overlay.update_hud(trophy_hall_scene.get_explore_hud_state(), captured)
	_ui_pulse_time += delta
	if _play_btn_style:
		var pulse: float = 0.5 + 0.5 * sin(_ui_pulse_time * 3.1)
		_play_btn_style.shadow_size = int(round(lerpf(12.0, 22.0, pulse)))
		_play_btn_style.border_color = Color(1.0, lerpf(0.76, 0.94, pulse), lerpf(0.28, 0.54, pulse), 0.96)
	if _title_label:
		var t_pulse: float = 0.5 + 0.5 * sin(_ui_pulse_time * 1.9)
		_title_label.add_theme_color_override("font_color", Color(1.0, lerpf(0.88, 0.96, t_pulse), lerpf(0.54, 0.72, t_pulse), 1.0))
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


func _style_menu_button(btn: Button, accent: Color = Color(0.95, 0.76, 0.34, 1.0), active: bool = false, font_sz: int = 12) -> void:
	if btn == null:
		return
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", font_sz)
	var sb_norm: StyleBoxFlat = StyleBoxFlat.new()
	sb_norm.bg_color = Color(0.22, 0.16, 0.34, 0.95) if active else Color(0.08, 0.075, 0.15, 0.88)
	sb_norm.border_width_left = 1
	sb_norm.border_width_top = 3 if active else 2
	sb_norm.border_width_right = 1
	sb_norm.border_width_bottom = 1
	sb_norm.border_color = accent if active else Color(accent.r, accent.g, accent.b, 0.58)
	sb_norm.corner_radius_top_left = 10
	sb_norm.corner_radius_top_right = 10
	sb_norm.corner_radius_bottom_left = 10
	sb_norm.corner_radius_bottom_right = 10
	sb_norm.content_margin_left = 10
	sb_norm.content_margin_right = 10
	sb_norm.content_margin_top = 5
	sb_norm.content_margin_bottom = 5
	if active:
		sb_norm.shadow_color = Color(accent.r, accent.g, accent.b, 0.34)
		sb_norm.shadow_size = 12
		sb_norm.shadow_offset = Vector2(0, 3)
	var sb_hover: StyleBoxFlat = sb_norm.duplicate()
	sb_hover.bg_color = Color(0.26, 0.19, 0.40, 0.98)
	sb_hover.border_color = accent.lerp(Color.WHITE, 0.25)
	sb_hover.shadow_color = Color(accent.r, accent.g, accent.b, 0.36)
	sb_hover.shadow_size = 12
	var sb_dis: StyleBoxFlat = sb_norm.duplicate()
	sb_dis.bg_color = Color(0.07, 0.07, 0.11, 0.55)
	sb_dis.border_color = Color(0.36, 0.36, 0.44, 0.30)
	sb_dis.shadow_size = 0
	btn.add_theme_stylebox_override("normal", sb_norm)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb_hover)
	btn.add_theme_stylebox_override("disabled", sb_dis)
	btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.68, 1.0) if active else Color(0.92, 0.88, 0.78, 1.0))


func _attach_hover_lift(btn: Button, lift_scale: float = 1.04) -> void:
	if btn == null:
		return
	btn.mouse_entered.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = create_tween()
		tw.tween_property(btn, "scale", Vector2(lift_scale, lift_scale), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_exited.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.10).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	)


func _setup_menu_spunk_ui() -> void:
	# 1. Wrap HeaderVBox in an ornate obsidian-and-gold Title Crest Card
	var header_vbox: VBoxContainer = top_bar.get_node_or_null("HeaderVBox") as VBoxContainer if top_bar else null
	if header_vbox:
		_title_label = header_vbox.get_node_or_null("TitleLabel") as Label
		var crest_card: PanelContainer = PanelContainer.new()
		crest_card.name = "TitleCrestCard"
		crest_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		crest_card.anchor_top = 0.5
		crest_card.anchor_bottom = 0.5
		crest_card.offset_left = 0.0
		crest_card.offset_top = -46.0
		crest_card.offset_right = 590.0
		crest_card.offset_bottom = 46.0
		var c_sb: StyleBoxFlat = StyleBoxFlat.new()
		c_sb.bg_color = Color(0.06, 0.055, 0.115, 0.84)
		c_sb.border_width_left = 2
		c_sb.border_width_top = 3
		c_sb.border_width_right = 2
		c_sb.border_width_bottom = 1
		c_sb.border_color = Color(0.96, 0.78, 0.30, 0.78)
		c_sb.corner_radius_top_left = 14
		c_sb.corner_radius_top_right = 14
		c_sb.corner_radius_bottom_left = 14
		c_sb.corner_radius_bottom_right = 14
		c_sb.content_margin_left = 18
		c_sb.content_margin_right = 18
		c_sb.content_margin_top = 8
		c_sb.content_margin_bottom = 8
		c_sb.shadow_color = Color(0.95, 0.72, 0.20, 0.22)
		c_sb.shadow_size = 16
		c_sb.shadow_offset = Vector2(0, 4)
		crest_card.add_theme_stylebox_override("panel", c_sb)

		top_bar.remove_child(header_vbox)
		header_vbox.anchor_top = 0.0
		header_vbox.anchor_bottom = 0.0
		header_vbox.offset_left = 0.0
		header_vbox.offset_top = 0.0
		header_vbox.offset_right = 0.0
		header_vbox.offset_bottom = 0.0
		header_vbox.add_theme_constant_override("separation", 3)
		crest_card.add_child(header_vbox)
		top_bar.add_child(crest_card)

		if _title_label:
			_title_label.add_theme_font_size_override("font_size", 34)
			_title_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62, 1.0))
			_title_label.add_theme_color_override("font_shadow_color", Color(0.55, 0.26, 0.04, 0.92))
			_title_label.add_theme_constant_override("shadow_offset_x", 2)
			_title_label.add_theme_constant_override("shadow_offset_y", 3)
			var div: ColorRect = ColorRect.new()
			div.custom_minimum_size = Vector2(0, 2)
			div.color = Color(0.98, 0.78, 0.30, 0.42)
			header_vbox.add_child(div)
			header_vbox.move_child(div, 1)
		if treasury_label:
			treasury_label.add_theme_font_size_override("font_size", 13)
		if scene_caption_label:
			scene_caption_label.add_theme_font_size_override("font_size", 11)

	# 2. Gold-trimmed top nav pills with hover lift
	for nav_btn in [starter_tab_btn, cosmetics_tab_btn, trophy_tab_btn, settings_tab_btn, toggle_drawer_btn]:
		_style_menu_button(nav_btn, Color(0.96, 0.78, 0.32, 1.0), false, 12)
		_attach_hover_lift(nav_btn, 1.04)

	# 3. Ornate Launch Dock & pulsing gilded Play CTA
	if launch_dock:
		var d_sb: StyleBoxFlat = StyleBoxFlat.new()
		d_sb.bg_color = Color(0.06, 0.055, 0.115, 0.86)
		d_sb.border_width_left = 2
		d_sb.border_width_top = 3
		d_sb.border_width_right = 2
		d_sb.border_width_bottom = 2
		d_sb.border_color = Color(0.96, 0.78, 0.30, 0.76)
		d_sb.corner_radius_top_left = 16
		d_sb.corner_radius_top_right = 16
		d_sb.corner_radius_bottom_left = 16
		d_sb.corner_radius_bottom_right = 16
		d_sb.shadow_color = Color(0.95, 0.72, 0.20, 0.22)
		d_sb.shadow_size = 20
		d_sb.shadow_offset = Vector2(0, 6)
		launch_dock.add_theme_stylebox_override("panel", d_sb)

	if play_button:
		play_button.text = "ENTER HOME CABIN"
		play_button.focus_mode = Control.FOCUS_NONE
		play_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		play_button.add_theme_font_size_override("font_size", 18)
		_play_btn_style = StyleBoxFlat.new()
		_play_btn_style.bg_color = Color(0.62, 0.34, 0.08, 0.96)
		_play_btn_style.border_width_left = 2
		_play_btn_style.border_width_top = 3
		_play_btn_style.border_width_right = 2
		_play_btn_style.border_width_bottom = 2
		_play_btn_style.border_color = Color(1.0, 0.88, 0.42, 0.96)
		_play_btn_style.corner_radius_top_left = 12
		_play_btn_style.corner_radius_top_right = 12
		_play_btn_style.corner_radius_bottom_left = 12
		_play_btn_style.corner_radius_bottom_right = 12
		_play_btn_style.shadow_color = Color(1.0, 0.62, 0.16, 0.42)
		_play_btn_style.shadow_size = 16
		_play_btn_style.shadow_offset = Vector2(0, 3)
		var play_hover: StyleBoxFlat = _play_btn_style.duplicate()
		play_hover.bg_color = Color(0.76, 0.42, 0.10, 1.0)
		play_hover.border_color = Color(1.0, 0.96, 0.68, 1.0)
		play_hover.shadow_size = 24
		play_button.add_theme_stylebox_override("normal", _play_btn_style)
		play_button.add_theme_stylebox_override("hover", play_hover)
		play_button.add_theme_stylebox_override("pressed", play_hover)
		play_button.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82, 1.0))
		play_button.add_theme_color_override("font_shadow_color", Color(0.28, 0.12, 0.02, 0.9))
		play_button.add_theme_constant_override("shadow_offset_y", 2)
		_attach_hover_lift(play_button, 1.03)

	for q_btn in [camera_mode_button, _touch_mode_button, _audio_mode_button, quit_button]:
		if q_btn:
			_style_menu_button(q_btn, Color(0.78, 0.68, 0.44, 0.85), false, 11)
	if quick_actions_row and quick_actions_row.get_node_or_null("TrainingGroundsBtn") == null:
		var tg_btn: Button = Button.new()
		tg_btn.name = "TrainingGroundsBtn"
		tg_btn.text = "⚔ Dummies"
		tg_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tg_btn.custom_minimum_size = Vector2(0, 34)
		tg_btn.pressed.connect(_launch_training_grounds)
		_style_menu_button(tg_btn, Color(0.84, 0.44, 1.0, 0.92), false, 11)
		quick_actions_row.add_child(tg_btn)
		quick_actions_row.move_child(tg_btn, 0)
	if reset_progress_button:
		_style_menu_button(reset_progress_button, Color(0.96, 0.42, 0.36, 0.85), false, 11)

	# 4. Ornate SideDrawer matching Level-Up / Inventory / Trader theme
	if side_drawer:
		var s_sb: StyleBoxFlat = StyleBoxFlat.new()
		s_sb.bg_color = Color(0.065, 0.06, 0.12, 0.92)
		s_sb.border_width_left = 2
		s_sb.border_width_top = 3
		s_sb.border_width_right = 2
		s_sb.border_width_bottom = 2
		s_sb.border_color = Color(0.96, 0.78, 0.30, 0.80)
		s_sb.corner_radius_top_left = 16
		s_sb.corner_radius_top_right = 16
		s_sb.corner_radius_bottom_left = 16
		s_sb.corner_radius_bottom_right = 16
		s_sb.shadow_color = Color(0.95, 0.72, 0.20, 0.22)
		s_sb.shadow_size = 20
		s_sb.shadow_offset = Vector2(0, 6)
		side_drawer.add_theme_stylebox_override("panel", s_sb)
	if close_drawer_btn:
		_style_menu_button(close_drawer_btn, Color(0.96, 0.78, 0.32, 1.0), false, 13)

	# 5. Subtle entrance fade-in on TopBar & LaunchDock
	if top_bar:
		top_bar.modulate.a = 0.0
		var t_tw: Tween = create_tween()
		t_tw.tween_property(top_bar, "modulate:a", 1.0, 0.32)
	if launch_dock:
		launch_dock.modulate.a = 0.0
		var d_tw: Tween = create_tween()
		d_tw.tween_property(launch_dock, "modulate:a", 1.0, 0.36).set_delay(0.06)


func _switch_tab(tab_id: String) -> void:
	var was_open: bool = side_drawer.visible
	_active_tab = tab_id
	var is_open: bool = not _active_tab.is_empty()
	side_drawer.visible = is_open
	if is_open and not was_open:
		side_drawer.modulate.a = 0.0
		var tw: Tween = create_tween()
		tw.tween_property(side_drawer, "modulate:a", 1.0, 0.18)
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
	if cave_viewport:
		cave_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if show_trophies else SubViewport.UPDATE_ALWAYS
	if trophy_viewport_container:
		trophy_viewport_container.visible = show_trophies
	if trophy_viewport:
		trophy_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if show_trophies else SubViewport.UPDATE_DISABLED
	if show_trophies and trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		trophy_hall_scene.refresh_trophies()
		trophy_hall_scene.request_refresh_cabin_visuals()
		trophy_hall_scene.focus_trophy(_focused_trophy_id)
	SoundManager.set_ambient_theme(("cabin_interior" if show_trophies else "menu_cave"), false)
	_update_scene_caption()


func _update_scene_caption() -> void:
	if scene_caption_label == null:
		return
	if _showing_trophy_bg:
		scene_caption_label.text = "Home Cabin — %d/%d Bosses  |  ★ %d/%d Achievements  |  %d Furniture" % [
			GameState.get_unique_bosses_slain(),
			GameState.get_total_boss_types(),
			GameState.get_unlocked_achievement_count(),
			GameState.get_total_achievement_count(),
			GameState.get_placed_furniture_count(),
		]
	else:
		scene_caption_label.text = "Camped in the Ruined Castle Alley — The Four Fortresses Loom Ahead..."


func _refresh_all() -> void:
	var diff_info: Dictionary = GameState.get_difficulty_info()
	treasury_label.text = "Gold: %dg   |   Bag: %d   |   Bosses: %d/%d   |   ★ %d/%d   |   %s" % [
		GameState.banked_gold,
		GameState.get_max_inventory_slots(),
		GameState.get_unique_bosses_slain(),
		GameState.get_total_boss_types(),
		GameState.get_unlocked_achievement_count(),
		GameState.get_total_achievement_count(),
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

	if GameState.has_cabin_upgrade("cabin_second_wing") and not GameState.equipped_armory_weapon.is_empty():
		var arm_def: Dictionary = GameState.get_armory_weapon_def(GameState.equipped_armory_weapon)
		if not arm_def.is_empty():
			preview_weapon = arm_def

	var st_weapon: Dictionary = GameState.get_stash_loadout_def("weapon")
	if not st_weapon.is_empty():
		preview_weapon = st_weapon
	var st_armor: Dictionary = GameState.get_stash_loadout_def("armor")
	if not st_armor.is_empty():
		preview_armor = st_armor
	var st_relic: Dictionary = GameState.get_stash_loadout_def("relic")
	if not st_relic.is_empty():
		preview_relic = st_relic

	if hero_preview_rect:
		hero_preview_rect.texture = InventoryArt.get_hero_armor_preview(
			preview_weapon,
			preview_armor,
			preview_relic,
			GameState.equipped_cape,
			GameState.equipped_aura
		)

	var cls_name: String = str(GameState.get_hero_class_def()["name"])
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

	loadout_summary_label.text = "%s  |  %s  |  %s  |  %s" % [cls_name, cape_name, aura_name, starters_txt]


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
			btn.text = ("★ " + t_name) if is_selected else t_name
			btn.add_theme_color_override("font_color", tier_info["color"])
			var chosen: int = t_num
			btn.pressed.connect(func() -> void: _on_difficulty_clicked(chosen))
		else:
			btn.text = "T%d 🔒" % t_num
		difficulty_box.add_child(btn)


func _refresh_tab_buttons() -> void:
	starter_tab_btn.text = "Shop"
	cosmetics_tab_btn.text = "Hero & Class"
	trophy_tab_btn.text = "Trophies"
	if settings_tab_btn:
		settings_tab_btn.text = "Settings"
	_style_menu_button(starter_tab_btn, Color(0.96, 0.78, 0.32, 1.0), _active_tab == "starters", 12)
	_style_menu_button(cosmetics_tab_btn, Color(0.76, 0.56, 1.0, 1.0), _active_tab == "cosmetics", 12)
	_style_menu_button(trophy_tab_btn, Color(1.0, 0.84, 0.36, 1.0), _active_tab == "trophies", 12)
	if settings_tab_btn:
		_style_menu_button(settings_tab_btn, Color(0.56, 0.86, 1.0, 1.0), _active_tab == "settings", 12)
	if toggle_drawer_btn:
		if side_drawer.visible:
			toggle_drawer_btn.text = "Hide"
			toggle_drawer_btn.tooltip_text = "Hide side panel to admire the full 3D scene"
		else:
			toggle_drawer_btn.text = "Cave" if _showing_trophy_bg else "Cabin"
			toggle_drawer_btn.tooltip_text = "Switch full-screen 3D background between Campfire Cave and Home Cabin"
		_style_menu_button(toggle_drawer_btn, Color(0.86, 0.76, 0.52, 1.0), false, 12)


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
		drawer_title_label.text = "Hero & Class"
		shop_hint_label.text = "Pick your class, eyes, hair, headgear, cloak & aura:"
		_populate_cosmetics_shop()
	elif _active_tab == "settings":
		drawer_title_label.text = "Settings"
		shop_hint_label.text = "Audio volumes, camera sensitivity & brightness:"
		_populate_settings_tab()
	else:
		drawer_title_label.text = "Home Cabin"
		shop_hint_label.text = "Walk around in 1st-Person or inspect trophies:"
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
	on_commit: Callable,
	value_scale: float = 100.0,
	value_suffix: String = "%"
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
		"Background Music", 0.0, 1.0, 0.05, GameState.music_volume,
		func(v: float) -> void: GameState.set_music_volume(v, false),
		func(v: float) -> void: GameState.set_music_volume(v, true)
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
		"Field of View (FOV)", 50.0, 130.0, 1.0, GameState.camera_fov,
		func(v: float) -> void: GameState.set_camera_fov(v, false),
		func(v: float) -> void: GameState.set_camera_fov(v, true),
		1.0, "°"
	)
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
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", 12)
	var sb_norm: StyleBoxFlat = StyleBoxFlat.new()
	sb_norm.bg_color = Color(0.10, 0.095, 0.17, 0.92)
	sb_norm.border_width_left = 1
	sb_norm.border_width_top = 2
	sb_norm.border_width_right = 1
	sb_norm.border_width_bottom = 1
	sb_norm.border_color = Color(0.58, 0.56, 0.76, 0.42)
	sb_norm.corner_radius_top_left = 10
	sb_norm.corner_radius_top_right = 10
	sb_norm.corner_radius_bottom_left = 10
	sb_norm.corner_radius_bottom_right = 10
	sb_norm.content_margin_left = 10
	sb_norm.content_margin_right = 10
	sb_norm.content_margin_top = 6
	sb_norm.content_margin_bottom = 6
	var sb_hover: StyleBoxFlat = sb_norm.duplicate()
	sb_hover.bg_color = Color(0.18, 0.15, 0.28, 0.98)
	sb_hover.border_color = Color(0.98, 0.80, 0.34, 0.92)
	sb_hover.shadow_color = Color(0.95, 0.72, 0.20, 0.22)
	sb_hover.shadow_size = 8
	btn.add_theme_stylebox_override("normal", sb_norm)
	btn.add_theme_stylebox_override("hover", sb_hover)
	btn.add_theme_stylebox_override("pressed", sb_hover)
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


func _add_option_pill_grid(title: String, items: Array, active_id: String, on_select: Callable) -> void:
	_add_settings_section_header(title, Color(0.95, 0.86, 0.56, 1.0))
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	shop_list.add_child(grid)
	for entry in items:
		var oid: String = str(entry["id"])
		var is_sel: bool = (oid == active_id)
		var b: Button = Button.new()
		b.text = str(entry["name"])
		b.custom_minimum_size = Vector2(0, 30)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_menu_button(b, Color(1.0, 0.84, 0.36, 1.0), is_sel, 11)
		var chosen: String = oid
		b.pressed.connect(func() -> void:
			SoundManager.play_sfx("ui_click", 0.68, 1.06, 0.03)
			on_select.call(chosen)
		)
		grid.add_child(b)


func _add_color_swatch_row(title: String, items: Array, active_id: String, on_select: Callable) -> void:
	_add_settings_section_header(title, Color(0.78, 0.88, 1.0, 1.0))
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	shop_list.add_child(row)
	for entry in items:
		var cid: String = str(entry["id"])
		var col: Color = entry["color"]
		var is_sel: bool = (cid == active_id)
		var b: Button = Button.new()
		b.custom_minimum_size = Vector2(34, 30)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.tooltip_text = str(entry["name"])
		b.text = "✓" if is_sel else ""
		b.add_theme_font_size_override("font_size", 13)
		b.add_theme_color_override("font_color", Color(0.08, 0.08, 0.12, 1.0) if col.get_luminance() > 0.55 else Color(1.0, 1.0, 1.0, 1.0))
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = col
		sb.border_width_left = 3 if is_sel else 1
		sb.border_width_top = 3 if is_sel else 1
		sb.border_width_right = 3 if is_sel else 1
		sb.border_width_bottom = 3 if is_sel else 1
		sb.border_color = Color(1.0, 0.90, 0.38, 1.0) if is_sel else Color(0.15, 0.14, 0.22, 0.85)
		sb.corner_radius_top_left = 8
		sb.corner_radius_top_right = 8
		sb.corner_radius_bottom_left = 8
		sb.corner_radius_bottom_right = 8
		var sb_hov: StyleBoxFlat = sb.duplicate()
		sb_hov.border_color = Color(1.0, 1.0, 1.0, 0.95)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb_hov)
		b.add_theme_stylebox_override("pressed", sb_hov)
		var chosen: String = cid
		b.pressed.connect(func() -> void:
			SoundManager.play_sfx("ui_click", 0.68, 1.08, 0.03)
			on_select.call(chosen)
		)
		row.add_child(b)


func _populate_cosmetics_shop() -> void:
	# 1. Hero Class selector
	_add_settings_section_header("Hero Class", Color(1.0, 0.84, 0.42, 1.0))
	for cls_entry in GameState.HERO_CLASSES:
		var cls_id: String = str(cls_entry["id"])
		var is_active: bool = (GameState.hero_class == cls_id)
		var accent: Color = cls_entry["accent"]
		var btn: Button = _make_drawer_button(46)
		var tag: String = "[ACTIVE ✓]" if is_active else "[SELECT]"
		btn.text = "%s %s — %s\n%s" % [tag, str(cls_entry["name"]), str(cls_entry["title"]), str(cls_entry["summary"])]
		btn.add_theme_color_override("font_color", accent.lerp(Color.WHITE, 0.32) if is_active else Color(0.88, 0.90, 0.96, 1.0))
		if is_active:
			_style_menu_button(btn, accent, true, 12)
		var chosen_cls: String = cls_id
		btn.pressed.connect(func() -> void:
			var res: Dictionary = GameState.set_hero_class(chosen_cls)
			SoundManager.play_sfx("ui_click", 0.72, 1.06, 0.03)
			_show_feedback(str(res.get("message", "")), accent.lerp(Color.WHITE, 0.25))
		)
		shop_list.add_child(btn)

	# 2. Customizable Look: Headgear, Hair Style, Skin Tone, Hair Color, Eye Color
	_add_option_pill_grid("Headgear", GameState.HERO_HEADGEAR_STYLES, GameState.hero_headgear, GameState.set_hero_headgear)
	_add_option_pill_grid("Hair Style", GameState.HERO_HAIR_STYLES, GameState.hero_hair_style, GameState.set_hero_hair_style)
	_add_color_swatch_row("Eye Color", GameState.HERO_EYE_COLORS, GameState.hero_eye_color, GameState.set_hero_eye_color)
	_add_color_swatch_row("Hair Color", GameState.HERO_HAIR_COLORS, GameState.hero_hair_color, GameState.set_hero_hair_color)
	_add_color_swatch_row("Skin Tone", GameState.HERO_SKIN_TONES, GameState.hero_skin_tone, GameState.set_hero_skin_tone)

	# 3. Cloaks & Crests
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
	var walk_btn: Button = _make_drawer_button(42)
	walk_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	walk_btn.text = "Walk Around Home Cabin (1st-Person)"
	walk_btn.add_theme_color_override("font_color", Color(0.50, 1.0, 0.68, 1.0))
	walk_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click", 0.72, 1.06, 0.03)
		_enter_cabin_explore_mode()
	)
	shop_list.add_child(walk_btn)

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

	var ach_wall_btn: Button = _make_drawer_button(38)
	ach_wall_btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
	var ach_prefix: String = "★ VIEWING " if _viewing_achievements_wall else ""
	ach_wall_btn.text = "[ %sACHIEVEMENTS WALL (%d/%d) ]" % [
		ach_prefix,
		GameState.get_unlocked_achievement_count(),
		GameState.get_total_achievement_count(),
	]
	ach_wall_btn.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0))
	ach_wall_btn.pressed.connect(_on_achievements_wall_clicked)
	shop_list.add_child(ach_wall_btn)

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

	var ach_hdr: Label = Label.new()
	ach_hdr.text = "— Achievements (%d/%d) —" % [
		GameState.get_unlocked_achievement_count(),
		GameState.get_total_achievement_count(),
	]
	ach_hdr.add_theme_font_size_override("font_size", 12)
	ach_hdr.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42, 1.0))
	shop_list.add_child(ach_hdr)

	for ach in GameState.ACHIEVEMENT_CATALOG:
		var aid: String = str(ach["id"])
		var a_unlocked: bool = GameState.is_achievement_unlocked(aid)
		var a_accent: Color = ach["color"]
		var a_btn: Button = _make_drawer_button(46)
		var a_badge: String = "★" if a_unlocked else "LOCKED"
		a_btn.text = "[%s] %s\n%s" % [a_badge, str(ach["title"]), str(ach["description"])]
		a_btn.add_theme_color_override("font_color", a_accent.lerp(Color.WHITE, 0.25) if a_unlocked else Color(0.58, 0.60, 0.68, 1.0))
		a_btn.pressed.connect(_on_achievements_wall_clicked)
		shop_list.add_child(a_btn)


func _on_achievements_wall_clicked() -> void:
	_focused_trophy_id = ""
	_viewing_achievements_wall = true
	if trophy_hall_scene != null and is_instance_valid(trophy_hall_scene):
		trophy_hall_scene.focus_achievements_wall()
	_show_feedback(
		"Viewing Wall of Achievements (%d/%d unlocked)." % [
			GameState.get_unlocked_achievement_count(),
			GameState.get_total_achievement_count(),
		],
		Color(1.0, 0.88, 0.45, 1.0)
	)
	_refresh_shop()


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
	_viewing_achievements_wall = false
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
	_enter_cabin_explore_mode()


func _launch_selected_dungeon() -> void:
	GameState.training_grounds_active = false
	SoundManager.play_sfx("ui_click", 0.76, 1.08, 0.02)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/loading_screen.tscn")


func _launch_training_grounds() -> void:
	GameState.training_grounds_active = true
	SoundManager.play_sfx("ui_click", 0.76, 1.08, 0.02)
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/loading_screen.tscn")


func _on_quit_pressed() -> void:
	get_tree().quit()
