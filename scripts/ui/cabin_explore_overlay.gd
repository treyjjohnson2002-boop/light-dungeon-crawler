class_name CabinExploreOverlay
extends Control
## First-Person Home Cabin Exploration HUD:
## - Centered crosshair (gold highlight ring when targeting an interactable)
## - Top-left zone/gold pill & controls hint, top-right Exit / Resume Walk buttons
## - Bottom-center contextual [E] Interact prompt & sleek inspect toast banner
## - Oakhaven Outfitter Shop modal (Furniture & Cabin Upgrades tabs)
## - Waygate / Quest Board Dungeon Entry confirmation modal
## - Responsive mobile touch thumbstick, drag-to-look, INTERACT & JUMP buttons

signal exit_explore_requested
signal resume_walk_requested
signal shop_closed
signal armory_closed
signal stash_closed
signal waygate_confirmed
signal waygate_cancelled
signal dungeon_launch_confirmed
signal touch_move_changed(vec: Vector2)
signal touch_look_dragged(delta_px: Vector2)
signal touch_interact_pressed
signal touch_jump_pressed
signal pause_requested
signal pause_resumed
signal pause_dungeon_requested
signal pause_stash_requested
signal pause_cosmetics_requested
signal training_grounds_requested
signal quit_requested

var _zone_label: Label
var _gold_label: Label
var _hint_label: Label
var _resume_btn: Button
var _pause_btn: Button
var _prompt_panel: PanelContainer
var _prompt_label: Label
var _toast_panel: PanelContainer
var _toast_title_lbl: Label
var _toast_body_lbl: Label
var _toast_timer: float = 0.0

var _shop_modal: Control
var _shop_gold_lbl: Label
var _shop_furn_tab: Button
var _shop_upg_tab: Button
var _shop_list: VBoxContainer
var _shop_feedback_lbl: Label
var _shop_feedback_timer: float = 0.0
var _shop_active_tab: String = "furniture" # "furniture" or "upgrades"

var _waygate_modal: Control
var _dungeon_list: VBoxContainer
var _dungeon_diff_row: HBoxContainer
var _dungeon_weapon_lbl: Label
var _qb_banner_art: QuestBoardArt = null
var _qb_dossier_title: Label = null
var _qb_dossier_theme: Label = null
var _qb_dossier_desc: Label = null
var _qb_dossier_boss: Label = null
var _qb_dossier_shape: Label = null
var _qb_dossier_rooms_lbl: Label = null
var _qb_dossier_status_lbl: Label = null
var _qb_diff_summary_lbl: Label = null
var _qb_go_btn: Button = null
var _qb_gold_lbl: Label = null

var _armory_modal: Control
var _armory_selected_id: String = "armory_custom_sword"
var _armory_tabs_row: HBoxContainer
var _armory_points_lbl: Label
var _armory_preview_lbl: Label
var _armory_stats_vbox: VBoxContainer
var _armory_elem_row: HBoxContainer
var _armory_equip_btn: Button
var _armory_feedback_lbl: Label
var _armory_feedback_timer: float = 0.0
var _forge_active_tab: String = "craft" # "salvage", "craft", "craft_gear", "starter"
var _forge_class: String = "sword"
var _forge_wearable_slot: String = "armor"
var _forge_tier: String = "tempered"
var _forge_elem: String = "none"
var _forge_temper: String = "balanced"
var _forge_mats_lbl: Label
var _forge_mode_row: HBoxContainer
var _forge_salvage_panel: VBoxContainer
var _forge_salvage_list: VBoxContainer
var _forge_craft_panel: VBoxContainer
var _forge_class_row: HBoxContainer
var _forge_tier_row: HBoxContainer
var _forge_elem_row: HBoxContainer
var _forge_temper_row: HBoxContainer
var _forge_preview_lbl: Label
var _forge_cost_lbl: Label
var _forge_cost_row: HFlowContainer
var _forge_craft_btn: Button
var _forge_starter_panel: VBoxContainer

var _stash_modal: Control
var _stash_count_lbl: Label
var _stash_loadout_box: VBoxContainer
var _stash_filter_row: HBoxContainer
var _stash_list: VBoxContainer
var _stash_feedback_lbl: Label
var _stash_feedback_timer: float = 0.0
var _stash_filter: String = "all" # "all", "weapon", "armor", "accessory"

var _pause_modal: Control
var _pause_status_lbl: Label
var _pause_fov_slider: HSlider
var _pause_fov_val_lbl: Label
var _pause_touch_btn: Button
var _pause_settings_btn: Button
var _pause_quit_btn: Button

var _settings_modal: Control
var _settings_list: VBoxContainer

var _has_target: bool = false
var _mouse_captured: bool = false

# Touch state
var _joy_default_center: Vector2 = Vector2(130.0, 560.0)
var _joy_center: Vector2 = Vector2(130.0, 560.0)
var _joy_knob: Vector2 = Vector2.ZERO
var _joy_active: bool = false
var _joy_touch_id: int = 0
var _look_active: bool = false
var _look_touch_id: int = 0
var _look_prev: Vector2 = Vector2.ZERO
var _interact_btn_center: Vector2 = Vector2(1140.0, 560.0)
var _jump_btn_center: Vector2 = Vector2(1010.0, 610.0)
const JOY_RADIUS: float = 76.0
const JOY_MAX_TRAVEL: float = 60.0
const INTERACT_BTN_R: float = 54.0
const JUMP_BTN_R: float = 40.0


func _ready() -> void:
	name = "CabinExploreOverlay"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_PASS
	_build_hud()
	_build_shop_modal()
	_build_waygate_modal()
	_build_stash_modal()
	_build_armory_modal()
	_build_pause_modal()
	_build_settings_modal()
	GameState.audio_settings_changed.connect(_refresh_pause_audio_label)
	GameState.camera_settings_changed.connect(_refresh_pause_fov_ui)
	GameState.touch_controls_changed.connect(_on_touch_controls_changed)
	GameState.stash_changed.connect(_on_stash_changed)
	resized.connect(_layout_safe_areas)
	_layout_safe_areas()


func _make_panel_style(border_col: Color, bg_alpha: float = 0.88, corner: int = 12) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.055, 0.115, bg_alpha)
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = border_col
	sb.corner_radius_top_left = corner
	sb.corner_radius_top_right = corner
	sb.corner_radius_bottom_left = corner
	sb.corner_radius_bottom_right = corner
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb


func _style_btn(btn: Button, accent: Color, active: bool = false, font_sz: int = 13) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_size_override("font_size", font_sz)
	var sb: StyleBoxFlat = _make_panel_style(accent if active else Color(accent.r, accent.g, accent.b, 0.60), 0.94 if active else 0.86, 9)
	if active:
		sb.bg_color = Color(0.22, 0.16, 0.34, 0.96)
	var sb_h: StyleBoxFlat = sb.duplicate()
	sb_h.bg_color = Color(0.26, 0.19, 0.40, 0.98)
	sb_h.border_color = accent.lerp(Color.WHITE, 0.28)
	var sb_d: StyleBoxFlat = sb.duplicate()
	sb_d.bg_color = Color(0.08, 0.08, 0.12, 0.60)
	sb_d.border_color = Color(0.38, 0.38, 0.46, 0.35)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)
	btn.add_theme_stylebox_override("disabled", sb_d)
	btn.add_theme_color_override("font_color", Color(1.0, 0.94, 0.72, 1.0) if active else Color(0.92, 0.88, 0.80, 1.0))


func _build_hud() -> void:
	# Top-left status card
	var status_panel: PanelContainer = PanelContainer.new()
	status_panel.name = "StatusPanel"
	status_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.95, 0.78, 0.32, 0.72), 0.82, 12))
	status_panel.position = Vector2(18, 16)
	add_child(status_panel)

	var svbox: VBoxContainer = VBoxContainer.new()
	svbox.add_theme_constant_override("separation", 2)
	status_panel.add_child(svbox)

	var top_row: HBoxContainer = HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 14)
	svbox.add_child(top_row)

	_zone_label = Label.new()
	_zone_label.text = "Home Cabin Hall"
	_zone_label.add_theme_font_size_override("font_size", 17)
	_zone_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.62, 1.0))
	top_row.add_child(_zone_label)

	_gold_label = Label.new()
	_gold_label.text = "Gold: 0g"
	_gold_label.add_theme_font_size_override("font_size", 15)
	_gold_label.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34, 1.0))
	top_row.add_child(_gold_label)

	_hint_label = Label.new()
	_hint_label.text = "WASD Move · Hold Shift Sprint · 2× Shift Dash · Space Jump · E / Click Interact · Esc / P Pause"
	_hint_label.add_theme_font_size_override("font_size", 11)
	_hint_label.add_theme_color_override("font_color", Color(0.84, 0.86, 0.92, 0.86))
	svbox.add_child(_hint_label)

	# Top-right buttons
	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.name = "TopRightBtns"
	btn_row.anchor_left = 1.0
	btn_row.anchor_right = 1.0
	btn_row.offset_left = -428.0
	btn_row.offset_top = 16.0
	btn_row.offset_right = -18.0
	btn_row.offset_bottom = 58.0
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 8)
	add_child(btn_row)

	var train_top_btn: Button = Button.new()
	train_top_btn.text = "⚔ Test Dummies"
	train_top_btn.custom_minimum_size = Vector2(146, 38)
	_style_btn(train_top_btn, Color(0.84, 0.44, 1.0, 1.0), false, 13)
	train_top_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click", 0.72, 1.06, 0.03)
		close_all_modals()
		training_grounds_requested.emit()
	)
	btn_row.add_child(train_top_btn)

	_resume_btn = Button.new()
	_resume_btn.text = "Resume Look"
	_resume_btn.custom_minimum_size = Vector2(118, 38)
	_style_btn(_resume_btn, Color(0.54, 0.92, 0.68, 1.0), false, 13)
	_resume_btn.pressed.connect(func() -> void: resume_walk_requested.emit())
	btn_row.add_child(_resume_btn)

	_pause_btn = Button.new()
	_pause_btn.text = "Pause"
	_pause_btn.custom_minimum_size = Vector2(96, 38)
	_style_btn(_pause_btn, Color(0.96, 0.76, 0.30, 1.0), false, 13)
	_pause_btn.pressed.connect(func() -> void: pause_requested.emit())
	btn_row.add_child(_pause_btn)

	# Bottom-center Interact Prompt Pill
	_prompt_panel = PanelContainer.new()
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.anchor_left = 0.5
	_prompt_panel.anchor_right = 0.5
	_prompt_panel.anchor_top = 1.0
	_prompt_panel.anchor_bottom = 1.0
	_prompt_panel.offset_left = -220.0
	_prompt_panel.offset_right = 220.0
	_prompt_panel.offset_top = -96.0
	_prompt_panel.offset_bottom = -48.0
	_prompt_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(1.0, 0.86, 0.38, 0.92), 0.88, 12))
	_prompt_panel.visible = false
	add_child(_prompt_panel)

	_prompt_label = Label.new()
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_label.add_theme_font_size_override("font_size", 15)
	_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.96, 0.82, 1.0))
	_prompt_panel.add_child(_prompt_label)

	# Inspect Toast Banner
	_toast_panel = PanelContainer.new()
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 0.0
	_toast_panel.anchor_bottom = 0.0
	_toast_panel.offset_left = -280.0
	_toast_panel.offset_right = 280.0
	_toast_panel.offset_top = 86.0
	_toast_panel.offset_bottom = 166.0
	_toast_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.95, 0.78, 0.34, 0.88), 0.90, 12))
	_toast_panel.visible = false
	add_child(_toast_panel)

	var tvbox: VBoxContainer = VBoxContainer.new()
	tvbox.add_theme_constant_override("separation", 3)
	_toast_panel.add_child(tvbox)

	_toast_title_lbl = Label.new()
	_toast_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_title_lbl.add_theme_font_size_override("font_size", 15)
	_toast_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52, 1.0))
	tvbox.add_child(_toast_title_lbl)

	_toast_body_lbl = Label.new()
	_toast_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_body_lbl.add_theme_font_size_override("font_size", 13)
	_toast_body_lbl.add_theme_color_override("font_color", Color(0.92, 0.92, 0.96, 0.96))
	tvbox.add_child(_toast_body_lbl)


func _build_shop_modal() -> void:
	_shop_modal = Control.new()
	_shop_modal.name = "OakhavenShopModal"
	_shop_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shop_modal.visible = false
	add_child(_shop_modal)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.05, 0.52)
	_shop_modal.add_child(dim)

	var card: PanelContainer = PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -360.0
	card.offset_right = 360.0
	card.offset_top = -265.0
	card.offset_bottom = 265.0
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.96, 0.78, 0.30, 0.92), 0.95, 16))
	_shop_modal.add_child(card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 10)
	card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	# Header
	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vbox.add_child(hdr)

	var title_v: VBoxContainer = VBoxContainer.new()
	title_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_v.add_theme_constant_override("separation", 2)
	hdr.add_child(title_v)

	var title_lbl: Label = Label.new()
	title_lbl.text = "OAKHAVEN OUTFITTER"
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.54, 1.0))
	title_v.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Garrick the Carpenter — Furnish & expand your Home Cabin"
	sub_lbl.add_theme_font_size_override("font_size", 12)
	sub_lbl.add_theme_color_override("font_color", Color(0.84, 0.86, 0.92, 0.90))
	title_v.add_child(sub_lbl)

	_shop_gold_lbl = Label.new()
	_shop_gold_lbl.text = "Gold: 0g"
	_shop_gold_lbl.add_theme_font_size_override("font_size", 16)
	_shop_gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.32, 1.0))
	hdr.add_child(_shop_gold_lbl)

	var close_btn: Button = Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36, 34)
	_style_btn(close_btn, Color(0.96, 0.78, 0.32, 1.0), false, 15)
	close_btn.pressed.connect(close_shop)
	hdr.add_child(close_btn)

	# Tabs
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	vbox.add_child(tabs)

	_shop_furn_tab = Button.new()
	_shop_furn_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_furn_tab.custom_minimum_size = Vector2(0, 38)
	_shop_furn_tab.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click", 0.62, 1.05, 0.03)
		_shop_active_tab = "furniture"
		refresh_shop()
	)
	tabs.add_child(_shop_furn_tab)

	_shop_upg_tab = Button.new()
	_shop_upg_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_upg_tab.custom_minimum_size = Vector2(0, 38)
	_shop_upg_tab.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click", 0.62, 1.05, 0.03)
		_shop_active_tab = "upgrades"
		refresh_shop()
	)
	tabs.add_child(_shop_upg_tab)

	# Item scroll list
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_shop_list = VBoxContainer.new()
	_shop_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_shop_list)

	# Feedback footer
	_shop_feedback_lbl = Label.new()
	_shop_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shop_feedback_lbl.custom_minimum_size = Vector2(0, 22)
	_shop_feedback_lbl.add_theme_font_size_override("font_size", 13)
	_shop_feedback_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.68, 1.0))
	vbox.add_child(_shop_feedback_lbl)


func _build_waygate_modal() -> void:
	_waygate_modal = Control.new()
	_waygate_modal.name = "QuestBoardDungeonModal"
	_waygate_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_waygate_modal.visible = false
	add_child(_waygate_modal)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.05, 0.56)
	_waygate_modal.add_child(dim)

	var card: PanelContainer = PanelContainer.new()
	card.anchor_left = 0.055
	card.anchor_right = 0.945
	card.anchor_top = 0.055
	card.anchor_bottom = 0.945
	card.offset_left = 0.0
	card.offset_right = 0.0
	card.offset_top = 0.0
	card.offset_bottom = 0.0
	var board_style: StyleBoxFlat = StyleBoxFlat.new()
	board_style.bg_color = Color(0.08, 0.065, 0.055, 0.97)
	board_style.border_color = Color(0.86, 0.68, 0.30, 0.96)
	board_style.set_border_width_all(3)
	board_style.set_corner_radius_all(18)
	board_style.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	board_style.shadow_size = 24
	card.add_theme_stylebox_override("panel", board_style)
	_waygate_modal.add_child(card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 16)
	card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	margin.add_child(vbox)

	# ── Gilded Medieval Guild Quest Board Header Banner ──
	var hdr_panel: PanelContainer = PanelContainer.new()
	var hdr_st: StyleBoxFlat = StyleBoxFlat.new()
	hdr_st.bg_color = Color(0.14, 0.10, 0.075, 0.95)
	hdr_st.border_color = Color(0.92, 0.74, 0.32, 0.85)
	hdr_st.set_border_width_all(2)
	hdr_st.set_corner_radius_all(12)
	hdr_st.content_margin_left = 18.0
	hdr_st.content_margin_right = 14.0
	hdr_st.content_margin_top = 10.0
	hdr_st.content_margin_bottom = 10.0
	hdr_panel.add_theme_stylebox_override("panel", hdr_st)
	vbox.add_child(hdr_panel)

	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 14)
	hdr_panel.add_child(hdr)

	var title_col: VBoxContainer = VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 2)
	hdr.add_child(title_col)

	var t: Label = Label.new()
	t.text = "⚔   GUILD QUEST BOARD  —  EXPEDITION CONTRACTS"
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", Color(1.0, 0.89, 0.54, 1.0))
	title_col.add_child(t)

	var sub_hdr: Label = Label.new()
	sub_hdr.text = "Choose your realm contract, tune your challenge tier, and inspect boss intel before departing."
	sub_hdr.add_theme_font_size_override("font_size", 13)
	sub_hdr.add_theme_color_override("font_color", Color(0.84, 0.79, 0.70, 0.92))
	title_col.add_child(sub_hdr)

	_qb_gold_lbl = Label.new()
	_qb_gold_lbl.text = "Treasury: 0g"
	_qb_gold_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_qb_gold_lbl.add_theme_font_size_override("font_size", 16)
	_qb_gold_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.34, 1.0))
	hdr.add_child(_qb_gold_lbl)

	var x_btn: Button = Button.new()
	x_btn.text = "✕"
	x_btn.custom_minimum_size = Vector2(44, 42)
	_style_btn(x_btn, Color(0.96, 0.74, 0.32, 1.0), false, 18)
	x_btn.pressed.connect(close_dungeon_selector)
	hdr.add_child(x_btn)

	# ── Main Two-Pane Graphical Board (Left: Illustrated Contracts | Right: Live Expedition Dossier) ──
	var split: HBoxContainer = HBoxContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 18)
	vbox.add_child(split)

	# LEFT PANE: Scrollable Illustrated Expedition Contracts
	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.15
	left_col.add_theme_constant_override("separation", 8)
	split.add_child(left_col)

	var contracts_lbl: Label = Label.new()
	contracts_lbl.text = "AVAILABLE EXPEDITION CONTRACTS"
	contracts_lbl.add_theme_font_size_override("font_size", 13)
	contracts_lbl.add_theme_color_override("font_color", Color(0.88, 0.78, 0.56, 0.92))
	left_col.add_child(contracts_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.add_child(scroll)

	_dungeon_list = VBoxContainer.new()
	_dungeon_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dungeon_list.add_theme_constant_override("separation", 10)
	scroll.add_child(_dungeon_list)

	# RIGHT PANE: Panoramic Illustrated Biome Banner & Tactical Expedition Dossier
	var dossier_panel: PanelContainer = PanelContainer.new()
	dossier_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dossier_panel.size_flags_stretch_ratio = 1.0
	var dos_st: StyleBoxFlat = StyleBoxFlat.new()
	dos_st.bg_color = Color(0.11, 0.09, 0.08, 0.95)
	dos_st.border_color = Color(0.72, 0.58, 0.32, 0.80)
	dos_st.set_border_width_all(2)
	dos_st.set_corner_radius_all(14)
	dos_st.content_margin_left = 14.0
	dos_st.content_margin_right = 14.0
	dos_st.content_margin_top = 14.0
	dos_st.content_margin_bottom = 14.0
	dossier_panel.add_theme_stylebox_override("panel", dos_st)
	split.add_child(dossier_panel)

	var dv: VBoxContainer = VBoxContainer.new()
	dv.add_theme_constant_override("separation", 10)
	dossier_panel.add_child(dv)

	# Wide Illustrated Panoramic Biome Banner with Overlaid Title & Seal
	var banner_wrap: Control = Control.new()
	banner_wrap.custom_minimum_size = Vector2(0, 195)
	banner_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dv.add_child(banner_wrap)

	_qb_banner_art = QuestBoardArt.new()
	_qb_banner_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	banner_wrap.add_child(_qb_banner_art)

	var banner_overlay: VBoxContainer = VBoxContainer.new()
	banner_overlay.anchor_left = 0.0
	banner_overlay.anchor_right = 1.0
	banner_overlay.anchor_top = 0.52
	banner_overlay.anchor_bottom = 1.0
	banner_overlay.offset_left = 16.0
	banner_overlay.offset_right = -16.0
	banner_overlay.offset_bottom = -10.0
	banner_overlay.alignment = BoxContainer.ALIGNMENT_END
	banner_overlay.add_theme_constant_override("separation", 2)
	banner_wrap.add_child(banner_overlay)

	_qb_dossier_status_lbl = Label.new()
	_qb_dossier_status_lbl.add_theme_font_size_override("font_size", 12)
	_qb_dossier_status_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 0.96))
	banner_overlay.add_child(_qb_dossier_status_lbl)

	_qb_dossier_title = Label.new()
	_qb_dossier_title.add_theme_font_size_override("font_size", 24)
	_qb_dossier_title.add_theme_color_override("font_color", Color(1.0, 0.97, 0.90, 1.0))
	banner_overlay.add_child(_qb_dossier_title)

	_qb_dossier_theme = Label.new()
	_qb_dossier_theme.add_theme_font_size_override("font_size", 13)
	_qb_dossier_theme.add_theme_color_override("font_color", Color(0.84, 0.92, 1.0, 0.94))
	banner_overlay.add_child(_qb_dossier_theme)

	# Quick Intel Pills Row (Rooms / Layout / Boss Target)
	var intel_box: PanelContainer = PanelContainer.new()
	intel_box.add_theme_stylebox_override("panel", _make_panel_style(Color(0.54, 0.46, 0.34, 0.65), 0.72, 10))
	dv.add_child(intel_box)

	var iv: VBoxContainer = VBoxContainer.new()
	iv.add_theme_constant_override("separation", 6)
	intel_box.add_child(iv)

	_qb_dossier_desc = Label.new()
	_qb_dossier_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_qb_dossier_desc.add_theme_font_size_override("font_size", 14)
	_qb_dossier_desc.add_theme_color_override("font_color", Color(0.93, 0.90, 0.84, 0.96))
	iv.add_child(_qb_dossier_desc)

	var pill_row: HBoxContainer = HBoxContainer.new()
	pill_row.add_theme_constant_override("separation", 12)
	iv.add_child(pill_row)

	_qb_dossier_rooms_lbl = Label.new()
	_qb_dossier_rooms_lbl.add_theme_font_size_override("font_size", 13)
	_qb_dossier_rooms_lbl.add_theme_color_override("font_color", Color(0.64, 0.92, 1.0, 1.0))
	pill_row.add_child(_qb_dossier_rooms_lbl)

	_qb_dossier_shape = Label.new()
	_qb_dossier_shape.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_qb_dossier_shape.add_theme_font_size_override("font_size", 13)
	_qb_dossier_shape.add_theme_color_override("font_color", Color(0.86, 0.84, 0.78, 0.95))
	pill_row.add_child(_qb_dossier_shape)

	_qb_dossier_boss = Label.new()
	_qb_dossier_boss.add_theme_font_size_override("font_size", 14)
	_qb_dossier_boss.add_theme_color_override("font_color", Color(1.0, 0.68, 0.42, 1.0))
	iv.add_child(_qb_dossier_boss)

	# Difficulty Tier Graphical Selector
	var diff_hdr: Label = Label.new()
	diff_hdr.text = "CHALLENGE TIER & REWARD SCALING"
	diff_hdr.add_theme_font_size_override("font_size", 13)
	diff_hdr.add_theme_color_override("font_color", Color(0.94, 0.84, 0.56, 1.0))
	dv.add_child(diff_hdr)

	_dungeon_diff_row = HBoxContainer.new()
	_dungeon_diff_row.add_theme_constant_override("separation", 8)
	dv.add_child(_dungeon_diff_row)

	_qb_diff_summary_lbl = Label.new()
	_qb_diff_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_qb_diff_summary_lbl.add_theme_font_size_override("font_size", 13)
	_qb_diff_summary_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.96, 0.94))
	dv.add_child(_qb_diff_summary_lbl)

	# Active Loadout Readiness Strip
	var loadout_bar: PanelContainer = PanelContainer.new()
	loadout_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.46, 0.84, 1.0, 0.55), 0.74, 10))
	dv.add_child(loadout_bar)

	_dungeon_weapon_lbl = Label.new()
	_dungeon_weapon_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dungeon_weapon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dungeon_weapon_lbl.add_theme_font_size_override("font_size", 13)
	_dungeon_weapon_lbl.add_theme_color_override("font_color", Color(0.68, 0.94, 1.0, 0.98))
	loadout_bar.add_child(_dungeon_weapon_lbl)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(spacer)

	# Prominent Action Row
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	dv.add_child(row)

	_qb_go_btn = Button.new()
	_qb_go_btn.text = "⚔   EMBARK ON EXPEDITION"
	_qb_go_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_qb_go_btn.custom_minimum_size = Vector2(240, 56)
	_style_btn(_qb_go_btn, Color(1.0, 0.82, 0.34, 1.0), true, 18)
	_qb_go_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click", 0.76, 1.05, 0.03)
		_waygate_modal.visible = false
		waygate_confirmed.emit()
		dungeon_launch_confirmed.emit()
	)
	row.add_child(_qb_go_btn)

	var stay_btn: Button = Button.new()
	stay_btn.text = "Stay at Cabin"
	stay_btn.custom_minimum_size = Vector2(156, 56)
	_style_btn(stay_btn, Color(0.68, 0.82, 0.96, 1.0), false, 15)
	stay_btn.pressed.connect(close_dungeon_selector)
	row.add_child(stay_btn)


func _build_stash_modal() -> void:
	_stash_modal = Control.new()
	_stash_modal.name = "BaseStashModal"
	_stash_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stash_modal.visible = false
	add_child(_stash_modal)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.05, 0.56)
	_stash_modal.add_child(dim)

	var card: PanelContainer = PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -410.0
	card.offset_right = 410.0
	card.offset_top = -300.0
	card.offset_bottom = 300.0
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.96, 0.78, 0.30, 0.92), 0.96, 16))
	_stash_modal.add_child(card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 10)
	card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vbox.add_child(hdr)

	var tv: VBoxContainer = VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 2)
	hdr.add_child(tv)

	var title_lbl: Label = Label.new()
	title_lbl.text = "RAID BASE STASH — WEAPONS & ARMOR"
	title_lbl.add_theme_font_size_override("font_size", 20)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.52, 1.0))
	tv.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Loot extracted from raids is stored here. Equip gear to bring it on your next run!"
	sub_lbl.add_theme_font_size_override("font_size", 12)
	sub_lbl.add_theme_color_override("font_color", Color(0.84, 0.86, 0.92, 0.92))
	tv.add_child(sub_lbl)

	_stash_count_lbl = Label.new()
	_stash_count_lbl.text = "0 / %d" % GameState.MAX_STASH_ITEMS
	_stash_count_lbl.add_theme_font_size_override("font_size", 15)
	_stash_count_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.36, 1.0))
	hdr.add_child(_stash_count_lbl)

	var close_btn: Button = Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36, 34)
	_style_btn(close_btn, Color(0.96, 0.78, 0.32, 1.0), false, 15)
	close_btn.pressed.connect(close_stash)
	hdr.add_child(close_btn)

	# Equipped Raid Loadout summary card
	var loadout_panel: PanelContainer = PanelContainer.new()
	loadout_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.46, 0.88, 1.0, 0.55), 0.78, 10))
	vbox.add_child(loadout_panel)

	var loadout_v: VBoxContainer = VBoxContainer.new()
	loadout_v.add_theme_constant_override("separation", 4)
	loadout_panel.add_child(loadout_v)

	var loadout_hdr: Label = Label.new()
	loadout_hdr.text = "Equipped Raid Loadout:"
	loadout_hdr.add_theme_font_size_override("font_size", 12)
	loadout_hdr.add_theme_color_override("font_color", Color(0.62, 0.92, 1.0, 1.0))
	loadout_v.add_child(loadout_hdr)

	_stash_loadout_box = VBoxContainer.new()
	_stash_loadout_box.add_theme_constant_override("separation", 4)
	loadout_v.add_child(_stash_loadout_box)

	# Filter tabs
	_stash_filter_row = HBoxContainer.new()
	_stash_filter_row.add_theme_constant_override("separation", 6)
	vbox.add_child(_stash_filter_row)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	_stash_list = VBoxContainer.new()
	_stash_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stash_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_stash_list)

	_stash_feedback_lbl = Label.new()
	_stash_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stash_feedback_lbl.custom_minimum_size = Vector2(0, 20)
	_stash_feedback_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(_stash_feedback_lbl)


func _build_armory_modal() -> void:
	_armory_modal = Control.new()
	_armory_modal.name = "ArmoryForgeModal"
	_armory_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_armory_modal.visible = false
	add_child(_armory_modal)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.05, 0.58)
	_armory_modal.add_child(dim)

	var card: PanelContainer = PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -410.0
	card.offset_right = 410.0
	card.offset_top = -305.0
	card.offset_bottom = 305.0
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(1.0, 0.56, 0.20, 0.94), 0.96, 16))
	_armory_modal.add_child(card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 10)
	card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var hdr: HBoxContainer = HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	vbox.add_child(hdr)

	var tv: VBoxContainer = VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 2)
	hdr.add_child(tv)

	var title_lbl: Label = Label.new()
	title_lbl.text = "BLACKSMITH WEAPONS FORGE"
	title_lbl.add_theme_font_size_override("font_size", 21)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.72, 0.34, 1.0))
	tv.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Break down looted gear into Ingots & Essence, forge new weapons, or tune your starter."
	sub_lbl.add_theme_font_size_override("font_size", 12)
	sub_lbl.add_theme_color_override("font_color", Color(0.88, 0.84, 0.80, 0.92))
	tv.add_child(sub_lbl)

	_forge_mats_lbl = Label.new()
	_forge_mats_lbl.text = "Ingots: 0  |  Essence: 0  |  Gold: 0g"
	_forge_mats_lbl.add_theme_font_size_override("font_size", 14)
	_forge_mats_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.40, 1.0))
	hdr.add_child(_forge_mats_lbl)

	var close_btn: Button = Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36, 34)
	_style_btn(close_btn, Color(1.0, 0.62, 0.28, 1.0), false, 15)
	close_btn.pressed.connect(close_armory_forge)
	hdr.add_child(close_btn)

	# 3-tab Forge Mode Bar
	_forge_mode_row = HBoxContainer.new()
	_forge_mode_row.add_theme_constant_override("separation", 8)
	vbox.add_child(_forge_mode_row)

	# --- Tab 1: Break Down Gear (Salvage) ---
	_forge_salvage_panel = VBoxContainer.new()
	_forge_salvage_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_forge_salvage_panel.add_theme_constant_override("separation", 6)
	vbox.add_child(_forge_salvage_panel)

	var salv_hint: Label = Label.new()
	salv_hint.text = "Select Base Stash gear to smelt down into Ingots & Arcane Essence (irreversible):"
	salv_hint.add_theme_font_size_override("font_size", 12)
	salv_hint.add_theme_color_override("font_color", Color(0.90, 0.84, 0.78, 0.92))
	_forge_salvage_panel.add_child(salv_hint)

	var salv_scroll: ScrollContainer = ScrollContainer.new()
	salv_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_forge_salvage_panel.add_child(salv_scroll)

	_forge_salvage_list = VBoxContainer.new()
	_forge_salvage_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_forge_salvage_list.add_theme_constant_override("separation", 6)
	salv_scroll.add_child(_forge_salvage_list)

	# --- Tab 2: Forge New Weapon ---
	_forge_craft_panel = VBoxContainer.new()
	_forge_craft_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_forge_craft_panel.add_theme_constant_override("separation", 7)
	vbox.add_child(_forge_craft_panel)

	var cls_lbl: Label = Label.new()
	cls_lbl.text = "Weapon Class:"
	cls_lbl.add_theme_font_size_override("font_size", 12)
	cls_lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.84, 1.0))
	_forge_craft_panel.add_child(cls_lbl)

	_forge_class_row = HBoxContainer.new()
	_forge_class_row.add_theme_constant_override("separation", 6)
	_forge_craft_panel.add_child(_forge_class_row)

	var tier_lbl: Label = Label.new()
	tier_lbl.text = "Forge Tier:"
	tier_lbl.add_theme_font_size_override("font_size", 12)
	tier_lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.84, 1.0))
	_forge_craft_panel.add_child(tier_lbl)

	_forge_tier_row = HBoxContainer.new()
	_forge_tier_row.add_theme_constant_override("separation", 6)
	_forge_craft_panel.add_child(_forge_tier_row)

	var fel_lbl: Label = Label.new()
	fel_lbl.text = "Elemental Infusion (Uses each element's specific Gem — Ruby, Sapphire, Topaz, Emerald, Amethyst):"
	fel_lbl.add_theme_font_size_override("font_size", 12)
	fel_lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.84, 1.0))
	_forge_craft_panel.add_child(fel_lbl)

	_forge_elem_row = HBoxContainer.new()
	_forge_elem_row.add_theme_constant_override("separation", 6)
	_forge_craft_panel.add_child(_forge_elem_row)

	var tmp_lbl: Label = Label.new()
	tmp_lbl.text = "Smith's Temper:"
	tmp_lbl.add_theme_font_size_override("font_size", 12)
	tmp_lbl.add_theme_color_override("font_color", Color(0.92, 0.88, 0.84, 1.0))
	_forge_craft_panel.add_child(tmp_lbl)

	_forge_temper_row = HBoxContainer.new()
	_forge_temper_row.add_theme_constant_override("separation", 6)
	_forge_craft_panel.add_child(_forge_temper_row)

	var craft_prev_panel: PanelContainer = PanelContainer.new()
	craft_prev_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	craft_prev_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(1.0, 0.62, 0.24, 0.65), 0.78, 10))
	_forge_craft_panel.add_child(craft_prev_panel)

	var cp_v: VBoxContainer = VBoxContainer.new()
	cp_v.add_theme_constant_override("separation", 4)
	craft_prev_panel.add_child(cp_v)

	_forge_preview_lbl = Label.new()
	_forge_preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_forge_preview_lbl.add_theme_font_size_override("font_size", 14)
	cp_v.add_child(_forge_preview_lbl)

	_forge_cost_lbl = Label.new()
	_forge_cost_lbl.add_theme_font_size_override("font_size", 12)
	_forge_cost_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42, 1.0))
	cp_v.add_child(_forge_cost_lbl)

	_forge_cost_row = HFlowContainer.new()
	_forge_cost_row.add_theme_constant_override("h_separation", 8)
	_forge_cost_row.add_theme_constant_override("v_separation", 4)
	cp_v.add_child(_forge_cost_row)

	var craft_btn_row: HBoxContainer = HBoxContainer.new()
	craft_btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	craft_btn_row.add_theme_constant_override("separation", 10)
	_forge_craft_panel.add_child(craft_btn_row)

	_forge_craft_btn = Button.new()
	_forge_craft_btn.text = "FORGE WEAPON (Auto-Equip)"
	_forge_craft_btn.custom_minimum_size = Vector2(280, 42)
	_forge_craft_btn.pressed.connect(func() -> void:
		var res: Dictionary
		if _forge_active_tab == "craft_gear":
			res = GameState.craft_forged_wearable(_forge_wearable_slot, _forge_tier, _forge_elem, _forge_temper, true)
		else:
			res = GameState.craft_forged_weapon(_forge_class, _forge_tier, _forge_elem, _forge_temper, true)
		if bool(res["ok"]):
			SoundManager.play_sfx("hit_heavy", 0.78, 1.06, 0.04)
			SoundManager.play_sfx("pickup_item", 0.72, 1.04, 0.03)
		else:
			SoundManager.play_sfx("ui_click", 0.65, 0.88, 0.03)
		_show_armory_feedback(str(res["message"]), bool(res["ok"]))
		refresh_armory_forge()
	)
	craft_btn_row.add_child(_forge_craft_btn)

	# --- Tab 3: Tune Starter Weapon (existing 10-pt system) ---
	_forge_starter_panel = VBoxContainer.new()
	_forge_starter_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_forge_starter_panel.add_theme_constant_override("separation", 7)
	vbox.add_child(_forge_starter_panel)

	var st_hdr: HBoxContainer = HBoxContainer.new()
	_forge_starter_panel.add_child(st_hdr)

	var st_sub: Label = Label.new()
	st_sub.text = "Fallback Rare starter weapon (used if no Base Stash weapon is equipped):"
	st_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_sub.add_theme_font_size_override("font_size", 12)
	st_sub.add_theme_color_override("font_color", Color(0.84, 0.88, 0.94, 0.92))
	st_hdr.add_child(st_sub)

	_armory_points_lbl = Label.new()
	_armory_points_lbl.add_theme_font_size_override("font_size", 14)
	_armory_points_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36, 1.0))
	st_hdr.add_child(_armory_points_lbl)

	_armory_tabs_row = HBoxContainer.new()
	_armory_tabs_row.add_theme_constant_override("separation", 6)
	_forge_starter_panel.add_child(_armory_tabs_row)

	var prev_panel: PanelContainer = PanelContainer.new()
	prev_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.32, 0.72, 1.0, 0.65), 0.76, 10))
	_forge_starter_panel.add_child(prev_panel)
	_armory_preview_lbl = Label.new()
	_armory_preview_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_armory_preview_lbl.add_theme_font_size_override("font_size", 13)
	_armory_preview_lbl.add_theme_color_override("font_color", Color(0.76, 0.92, 1.0, 1.0))
	prev_panel.add_child(_armory_preview_lbl)

	_armory_stats_vbox = VBoxContainer.new()
	_armory_stats_vbox.add_theme_constant_override("separation", 5)
	_forge_starter_panel.add_child(_armory_stats_vbox)

	var el_lbl: Label = Label.new()
	el_lbl.text = "Elemental Infusion (Physical: Weapon Element  |  Staff/Wand: +20% Elemental Res):"
	el_lbl.add_theme_font_size_override("font_size", 12)
	el_lbl.add_theme_color_override("font_color", Color(0.90, 0.90, 0.94, 0.92))
	_forge_starter_panel.add_child(el_lbl)

	_armory_elem_row = HBoxContainer.new()
	_armory_elem_row.add_theme_constant_override("separation", 6)
	_forge_starter_panel.add_child(_armory_elem_row)

	var bot_row: HBoxContainer = HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 10)
	bot_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_forge_starter_panel.add_child(bot_row)

	var reset_btn: Button = Button.new()
	reset_btn.text = "Reset Points"
	reset_btn.custom_minimum_size = Vector2(126, 38)
	_style_btn(reset_btn, Color(1.0, 0.62, 0.40, 1.0), false, 13)
	reset_btn.pressed.connect(func() -> void:
		GameState.reset_armory_weapon_stats(_armory_selected_id)
		SoundManager.play_sfx("ui_click", 0.65, 0.92, 0.03)
		_show_armory_feedback("Reset all 10 stat points for this weapon.", true)
		refresh_armory_forge()
	)
	bot_row.add_child(reset_btn)

	_armory_equip_btn = Button.new()
	_armory_equip_btn.custom_minimum_size = Vector2(220, 38)
	_armory_equip_btn.pressed.connect(func() -> void:
		var target_id: String = "" if GameState.equipped_armory_weapon == _armory_selected_id else _armory_selected_id
		var res: Dictionary = GameState.set_equipped_armory_weapon(target_id)
		SoundManager.play_sfx("pickup_item" if not target_id.is_empty() else "ui_click", 0.74, 1.06, 0.03)
		_show_armory_feedback(str(res["message"]), bool(res["ok"]))
		refresh_armory_forge()
	)
	bot_row.add_child(_armory_equip_btn)

	# Shared footer feedback + Close button
	_armory_feedback_lbl = Label.new()
	_armory_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_armory_feedback_lbl.custom_minimum_size = Vector2(0, 20)
	_armory_feedback_lbl.add_theme_font_size_override("font_size", 12)
	vbox.add_child(_armory_feedback_lbl)

	var done_row: HBoxContainer = HBoxContainer.new()
	done_row.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(done_row)

	var done_btn: Button = Button.new()
	done_btn.text = "Close Forge"
	done_btn.custom_minimum_size = Vector2(140, 36)
	_style_btn(done_btn, Color(0.84, 0.80, 0.76, 1.0), false, 13)
	done_btn.pressed.connect(close_armory_forge)
	done_row.add_child(done_btn)


func _build_pause_modal() -> void:
	_pause_modal = Control.new()
	_pause_modal.name = "CabinPauseModal"
	_pause_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_modal.visible = false
	add_child(_pause_modal)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.05, 0.58)
	_pause_modal.add_child(dim)

	var card: PanelContainer = PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -230.0
	card.offset_right = 230.0
	card.offset_top = -290.0
	card.offset_bottom = 290.0
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.96, 0.78, 0.30, 0.92), 0.95, 16))
	_pause_modal.add_child(card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 12)
	card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	var title_lbl: Label = Label.new()
	title_lbl.text = "CABIN PAUSED"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.60, 1.0))
	vbox.add_child(title_lbl)

	_pause_status_lbl = Label.new()
	_pause_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pause_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pause_status_lbl.add_theme_font_size_override("font_size", 12)
	_pause_status_lbl.add_theme_color_override("font_color", Color(0.84, 0.86, 0.92, 0.92))
	vbox.add_child(_pause_status_lbl)

	var div: ColorRect = ColorRect.new()
	div.custom_minimum_size = Vector2(0, 2)
	div.color = Color(0.98, 0.78, 0.30, 0.32)
	vbox.add_child(div)

	var resume_btn: Button = Button.new()
	resume_btn.text = "Resume Cabin"
	resume_btn.custom_minimum_size = Vector2(0, 40)
	_style_btn(resume_btn, Color(1.0, 0.82, 0.34, 1.0), true, 14)
	resume_btn.pressed.connect(close_pause_menu)
	vbox.add_child(resume_btn)

	var quest_btn: Button = Button.new()
	quest_btn.text = "Quest Board (Enter Dungeon)"
	quest_btn.custom_minimum_size = Vector2(0, 38)
	_style_btn(quest_btn, Color(0.46, 0.88, 1.0, 1.0), false, 13)
	quest_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click", 0.68, 1.04, 0.03)
		_pause_modal.visible = false
		pause_dungeon_requested.emit()
	)
	vbox.add_child(quest_btn)

	var train_btn: Button = Button.new()
	train_btn.text = "⚔ Proving Grounds (Test Dummies)"
	train_btn.custom_minimum_size = Vector2(0, 38)
	_style_btn(train_btn, Color(0.84, 0.44, 1.0, 1.0), false, 13)
	train_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click", 0.72, 1.06, 0.03)
		_pause_modal.visible = false
		training_grounds_requested.emit()
	)
	vbox.add_child(train_btn)

	var stash_btn: Button = Button.new()
	stash_btn.text = "Base Stash (Raid Loadout)"
	stash_btn.custom_minimum_size = Vector2(0, 38)
	_style_btn(stash_btn, Color(0.96, 0.78, 0.30, 1.0), false, 13)
	stash_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click", 0.68, 1.04, 0.03)
		_pause_modal.visible = false
		pause_stash_requested.emit()
	)
	vbox.add_child(stash_btn)

	var wardrobe_btn: Button = Button.new()
	wardrobe_btn.text = "Cosmetics Wardrobe"
	wardrobe_btn.custom_minimum_size = Vector2(0, 38)
	_style_btn(wardrobe_btn, Color(0.78, 0.56, 1.0, 1.0), false, 13)
	wardrobe_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click", 0.68, 1.04, 0.03)
		_pause_modal.visible = false
		pause_cosmetics_requested.emit()
	)
	vbox.add_child(wardrobe_btn)

	# Inline Field of View (FOV) slider card
	var fov_card: PanelContainer = PanelContainer.new()
	fov_card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.55, 0.62, 0.80, 0.45), 0.86, 9))
	var fov_vbox: VBoxContainer = VBoxContainer.new()
	fov_vbox.add_theme_constant_override("separation", 3)
	fov_card.add_child(fov_vbox)

	var fov_top: HBoxContainer = HBoxContainer.new()
	fov_vbox.add_child(fov_top)

	var fov_lbl: Label = Label.new()
	fov_lbl.text = "Field of View (FOV)"
	fov_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fov_lbl.add_theme_font_size_override("font_size", 12)
	fov_lbl.add_theme_color_override("font_color", Color(0.90, 0.92, 0.98, 1.0))
	fov_top.add_child(fov_lbl)

	_pause_fov_val_lbl = Label.new()
	_pause_fov_val_lbl.text = "%d°" % int(round(GameState.camera_fov))
	_pause_fov_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pause_fov_val_lbl.add_theme_font_size_override("font_size", 12)
	_pause_fov_val_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 1.0))
	fov_top.add_child(_pause_fov_val_lbl)

	_pause_fov_slider = HSlider.new()
	_pause_fov_slider.min_value = 50.0
	_pause_fov_slider.max_value = 130.0
	_pause_fov_slider.step = 1.0
	_pause_fov_slider.value = GameState.camera_fov
	_pause_fov_slider.custom_minimum_size = Vector2(0, 22)
	_pause_fov_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pause_fov_slider.value_changed.connect(func(v: float) -> void:
		if _pause_fov_val_lbl:
			_pause_fov_val_lbl.text = "%d°" % int(round(v))
		GameState.set_camera_fov(v, false)
	)
	_pause_fov_slider.drag_ended.connect(func(_changed: bool) -> void:
		GameState.set_camera_fov(_pause_fov_slider.value, true)
	)
	fov_vbox.add_child(_pause_fov_slider)
	vbox.add_child(fov_card)

	_pause_touch_btn = Button.new()
	_pause_touch_btn.custom_minimum_size = Vector2(0, 36)
	_style_btn(_pause_touch_btn, Color(0.68, 0.84, 0.96, 1.0), false, 13)
	_pause_touch_btn.pressed.connect(func() -> void:
		GameState.cycle_touch_controls_mode()
		SoundManager.play_sfx("ui_click", 0.65, 1.0, 0.04)
		_refresh_pause_touch_label()
	)
	vbox.add_child(_pause_touch_btn)

	_pause_settings_btn = Button.new()
	_pause_settings_btn.custom_minimum_size = Vector2(0, 36)
	_style_btn(_pause_settings_btn, Color(0.56, 0.92, 0.72, 1.0), false, 13)
	_pause_settings_btn.pressed.connect(open_settings_from_pause)
	vbox.add_child(_pause_settings_btn)

	var menu_btn: Button = Button.new()
	menu_btn.text = "Return to Main Menu"
	menu_btn.custom_minimum_size = Vector2(0, 36)
	_style_btn(menu_btn, Color(0.92, 0.78, 0.44, 1.0), false, 13)
	menu_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click", 0.65, 0.96, 0.03)
		_pause_modal.visible = false
		exit_explore_requested.emit()
	)
	vbox.add_child(menu_btn)

	_pause_quit_btn = Button.new()
	_pause_quit_btn.text = "Quit Game"
	_pause_quit_btn.custom_minimum_size = Vector2(0, 36)
	_style_btn(_pause_quit_btn, Color(0.96, 0.42, 0.36, 1.0), false, 13)
	_pause_quit_btn.visible = not (GameState.is_mobile_platform() or GameState.is_web_platform())
	_pause_quit_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click", 0.65, 0.90, 0.03)
		quit_requested.emit()
	)
	vbox.add_child(_pause_quit_btn)


func _build_settings_modal() -> void:
	_settings_modal = Control.new()
	_settings_modal.name = "CabinSettingsModal"
	_settings_modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_settings_modal.visible = false
	add_child(_settings_modal)

	var dim: ColorRect = ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.05, 0.60)
	_settings_modal.add_child(dim)

	var card: PanelContainer = PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -240.0
	card.offset_right = 240.0
	card.offset_top = -265.0
	card.offset_bottom = 265.0
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.56, 0.92, 0.72, 0.92), 0.96, 16))
	_settings_modal.add_child(card)

	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 12)
	card.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var title_lbl: Label = Label.new()
	title_lbl.text = "SETTINGS"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 22)
	title_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.68, 1.0))
	vbox.add_child(title_lbl)

	var sub_lbl: Label = Label.new()
	sub_lbl.text = "Audio volumes, camera sensitivity & display brightness:"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 12)
	sub_lbl.add_theme_color_override("font_color", Color(0.82, 0.84, 0.90, 0.90))
	vbox.add_child(sub_lbl)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_settings_list = VBoxContainer.new()
	_settings_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_list.add_theme_constant_override("separation", 8)
	scroll.add_child(_settings_list)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vbox.add_child(btn_row)

	var reset_btn: Button = Button.new()
	reset_btn.custom_minimum_size = Vector2(0, 38)
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.text = "Reset Defaults"
	_style_btn(reset_btn, Color(1.0, 0.78, 0.45, 1.0), false, 13)
	reset_btn.pressed.connect(func() -> void:
		GameState.reset_settings_to_defaults()
		SoundManager.play_sfx("ui_click", 0.72, 1.04, 0.03)
		refresh_settings()
		_refresh_pause_audio_label()
		_refresh_pause_fov_ui()
	)
	btn_row.add_child(reset_btn)

	var back_btn: Button = Button.new()
	back_btn.custom_minimum_size = Vector2(0, 38)
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_btn.text = "Back to Pause"
	_style_btn(back_btn, Color(0.96, 0.78, 0.34, 1.0), false, 13)
	back_btn.pressed.connect(close_settings_to_pause)
	btn_row.add_child(back_btn)


func _add_settings_header(title: String, col: Color) -> void:
	var lbl: Label = Label.new()
	lbl.text = "— %s —" % title
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.add_theme_color_override("font_color", col)
	_settings_list.add_child(lbl)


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
) -> void:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.45, 0.44, 0.58, 0.35), 0.82, 8))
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
	_settings_list.add_child(card)


func refresh_settings() -> void:
	if _settings_list == null:
		return
	for child in _settings_list.get_children():
		child.queue_free()

	_add_settings_header("Audio", Color(0.68, 0.94, 0.78, 1.0))
	var mute_btn: Button = Button.new()
	mute_btn.custom_minimum_size = Vector2(0, 36)
	var update_mute := func() -> void:
		if GameState.audio_muted:
			mute_btn.text = "Audio: MUTED (Tap to Unmute)"
			_style_btn(mute_btn, Color(1.0, 0.48, 0.42, 1.0), false, 13)
		else:
			mute_btn.text = "Audio: ACTIVE (Tap to Mute)"
			_style_btn(mute_btn, Color(0.55, 1.0, 0.68, 1.0), false, 13)
	update_mute.call()
	mute_btn.pressed.connect(func() -> void:
		GameState.set_audio_muted(not GameState.audio_muted, true)
		update_mute.call()
		_refresh_pause_audio_label()
		if not GameState.audio_muted:
			SoundManager.play_sfx("ui_click", 0.72, 1.08, 0.03)
	)
	_settings_list.add_child(mute_btn)

	_add_settings_slider(
		"Master Volume", 0.0, 1.0, 0.05, GameState.master_volume,
		func(v: float) -> void: GameState.set_master_volume(v, false),
		func(v: float) -> void:
			GameState.set_master_volume(v, true)
			_refresh_pause_audio_label()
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
		func(v: float) -> void:
			GameState.set_music_volume(v, true)
			_refresh_pause_audio_label()
	)
	_add_settings_slider(
		"Ambient Environment", 0.0, 1.0, 0.05, GameState.ambient_volume,
		func(v: float) -> void: GameState.set_ambient_volume(v, false),
		func(v: float) -> void:
			GameState.set_ambient_volume(v, true)
			_refresh_pause_audio_label()
	)

	_add_settings_header("Camera Sensitivity", Color(0.66, 0.88, 1.0, 1.0))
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

	_add_settings_header("Display", Color(1.0, 0.88, 0.56, 1.0))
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


func _refresh_pause_fov_ui() -> void:
	if _pause_fov_slider and not is_equal_approx(_pause_fov_slider.value, GameState.camera_fov):
		_pause_fov_slider.set_value_no_signal(GameState.camera_fov)
	if _pause_fov_val_lbl:
		_pause_fov_val_lbl.text = "%d°" % int(round(GameState.camera_fov))


func _refresh_pause_touch_label() -> void:
	if _pause_touch_btn:
		_pause_touch_btn.text = "Touch Controls: %s" % GameState.get_touch_controls_mode_label()


func _refresh_pause_audio_label() -> void:
	if _pause_settings_btn:
		_pause_settings_btn.text = "Settings (Sound: %s)" % GameState.get_audio_mode_label()


func _on_touch_controls_changed(_enabled: bool) -> void:
	_refresh_pause_touch_label()
	queue_redraw()


func _layout_safe_areas() -> void:
	var vp: Vector2 = size if size.x > 10.0 else get_viewport_rect().size
	var insets: Dictionary = GameState.get_safe_area_insets(vp)
	var pad_l: float = maxf(18.0, float(insets["left"]) + 12.0)
	var pad_r: float = maxf(18.0, float(insets["right"]) + 12.0)
	var pad_b: float = maxf(18.0, float(insets["bottom"]) + 12.0)
	_joy_default_center = Vector2(pad_l + 108.0, vp.y - pad_b - 104.0)
	if not _joy_active:
		_joy_center = _joy_default_center
	_interact_btn_center = Vector2(vp.x - pad_r - 92.0, vp.y - pad_b - 96.0)
	_jump_btn_center = Vector2(vp.x - pad_r - 208.0, vp.y - pad_b - 68.0)
	queue_redraw()


func is_any_modal_open() -> bool:
	return (_shop_modal and _shop_modal.visible) or (_waygate_modal and _waygate_modal.visible) or (_armory_modal and _armory_modal.visible) or (_stash_modal and _stash_modal.visible) or (_pause_modal and _pause_modal.visible) or (_settings_modal and _settings_modal.visible)


func is_shop_open() -> bool:
	return _shop_modal != null and _shop_modal.visible


func is_waygate_open() -> bool:
	return _waygate_modal != null and _waygate_modal.visible


func is_dungeon_selector_open() -> bool:
	return is_waygate_open()


func is_armory_forge_open() -> bool:
	return _armory_modal != null and _armory_modal.visible


func is_stash_open() -> bool:
	return _stash_modal != null and _stash_modal.visible


func is_pause_open() -> bool:
	return _pause_modal != null and _pause_modal.visible


func is_settings_open() -> bool:
	return _settings_modal != null and _settings_modal.visible


func _on_stash_changed() -> void:
	if is_stash_open():
		refresh_stash()
	if is_armory_forge_open():
		refresh_armory_forge()
	if is_dungeon_selector_open():
		refresh_dungeon_selector()


func open_pause_menu(zone_name: String = "") -> void:
	if _shop_modal:
		_shop_modal.visible = false
	if _waygate_modal:
		_waygate_modal.visible = false
	if _armory_modal:
		_armory_modal.visible = false
	if _stash_modal:
		_stash_modal.visible = false
	if _settings_modal:
		_settings_modal.visible = false
	if _pause_modal:
		_pause_modal.visible = true
	var diff_info: Dictionary = GameState.get_difficulty_info()
	if _pause_status_lbl:
		var z_txt: String = zone_name if not zone_name.is_empty() else "Home Cabin"
		_pause_status_lbl.text = "%s  ·  Gold: %dg  ·  Furniture: %d/%d  ·  %s" % [
			z_txt,
			GameState.banked_gold,
			GameState.get_placed_furniture_count(),
			GameState.CABIN_FURNITURE.size(),
			str(diff_info["name"]),
		]
	_refresh_pause_fov_ui()
	_refresh_pause_touch_label()
	_refresh_pause_audio_label()
	queue_redraw()


func close_pause_menu() -> void:
	if _pause_modal and _pause_modal.visible:
		_pause_modal.visible = false
		pause_resumed.emit()
		queue_redraw()


func open_settings_from_pause() -> void:
	SoundManager.play_sfx("ui_click", 0.68, 1.04, 0.03)
	if _pause_modal:
		_pause_modal.visible = false
	refresh_settings()
	if _settings_modal:
		_settings_modal.visible = true
	queue_redraw()


func close_settings_to_pause() -> void:
	SoundManager.play_sfx("ui_click", 0.65, 0.96, 0.03)
	if _settings_modal:
		_settings_modal.visible = false
	if _pause_modal:
		_pause_modal.visible = true
	_refresh_pause_fov_ui()
	_refresh_pause_touch_label()
	_refresh_pause_audio_label()
	queue_redraw()


func open_shop() -> void:
	_waygate_modal.visible = false
	_armory_modal.visible = false
	if _stash_modal:
		_stash_modal.visible = false
	if _pause_modal:
		_pause_modal.visible = false
	if _settings_modal:
		_settings_modal.visible = false
	_shop_modal.visible = true
	_shop_feedback_lbl.text = ""
	refresh_shop()
	queue_redraw()


func close_shop() -> void:
	if _shop_modal and _shop_modal.visible:
		_shop_modal.visible = false
		shop_closed.emit()
		queue_redraw()


func open_stash() -> void:
	if _shop_modal:
		_shop_modal.visible = false
	if _waygate_modal:
		_waygate_modal.visible = false
	if _armory_modal:
		_armory_modal.visible = false
	if _pause_modal:
		_pause_modal.visible = false
	if _settings_modal:
		_settings_modal.visible = false
	if _stash_modal:
		_stash_modal.visible = true
	if _stash_feedback_lbl:
		_stash_feedback_lbl.text = ""
	refresh_stash()
	queue_redraw()


func close_stash() -> void:
	if _stash_modal and _stash_modal.visible:
		_stash_modal.visible = false
		stash_closed.emit()
		queue_redraw()


func open_waygate_confirm() -> void:
	open_dungeon_selector()


func open_dungeon_selector() -> void:
	_shop_modal.visible = false
	_armory_modal.visible = false
	if _stash_modal:
		_stash_modal.visible = false
	if _pause_modal:
		_pause_modal.visible = false
	if _settings_modal:
		_settings_modal.visible = false
	_waygate_modal.visible = true
	refresh_dungeon_selector()
	queue_redraw()


func close_waygate_confirm() -> void:
	close_dungeon_selector()


func close_dungeon_selector() -> void:
	if _waygate_modal and _waygate_modal.visible:
		_waygate_modal.visible = false
		waygate_cancelled.emit()
		queue_redraw()


func open_armory_forge() -> void:
	_shop_modal.visible = false
	_waygate_modal.visible = false
	if _stash_modal:
		_stash_modal.visible = false
	if _pause_modal:
		_pause_modal.visible = false
	if _settings_modal:
		_settings_modal.visible = false
	_armory_modal.visible = true
	_armory_feedback_lbl.text = ""
	refresh_armory_forge()
	queue_redraw()


func close_armory_forge() -> void:
	if _armory_modal and _armory_modal.visible:
		_armory_modal.visible = false
		armory_closed.emit()
		queue_redraw()


func close_all_modals() -> void:
	if _shop_modal:
		_shop_modal.visible = false
	if _waygate_modal:
		_waygate_modal.visible = false
	if _armory_modal:
		_armory_modal.visible = false
	if _stash_modal:
		_stash_modal.visible = false
	if _pause_modal:
		_pause_modal.visible = false
	if _settings_modal:
		_settings_modal.visible = false
	queue_redraw()


func refresh_dungeon_selector() -> void:
	if _dungeon_list == null:
		return
	for child in _dungeon_list.get_children():
		child.queue_free()

	if _qb_gold_lbl != null:
		_qb_gold_lbl.text = "✦  Treasury: %dg   |   Total Slain: %d" % [GameState.banked_gold, GameState.get_total_kills()]

	# 1. Highlighted Proving Grounds (Test Dummy Yard) Graphical Card
	var tp: PanelContainer = PanelContainer.new()
	var t_col: Color = Color(0.84, 0.48, 1.0, 1.0)
	var tp_st: StyleBoxFlat = _make_panel_style(t_col, 0.86, 12)
	tp_st.content_margin_left = 10.0
	tp_st.content_margin_right = 12.0
	tp_st.content_margin_top = 8.0
	tp_st.content_margin_bottom = 8.0
	tp.add_theme_stylebox_override("panel", tp_st)
	_dungeon_list.add_child(tp)

	var thb: HBoxContainer = HBoxContainer.new()
	thb.add_theme_constant_override("separation", 12)
	tp.add_child(thb)

	var t_art: QuestBoardArt = QuestBoardArt.new()
	t_art.custom_minimum_size = Vector2(96, 74)
	t_art.configure("proving_grounds", t_col, false, false, false)
	thb.add_child(t_art)

	var ttv: VBoxContainer = VBoxContainer.new()
	ttv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ttv.alignment = BoxContainer.ALIGNMENT_CENTER
	ttv.add_theme_constant_override("separation", 3)
	thb.add_child(ttv)
	var tnl: Label = Label.new()
	tnl.text = "⚔  Proving Grounds — Combat Practice Yard"
	tnl.add_theme_font_size_override("font_size", 16)
	tnl.add_theme_color_override("font_color", Color(0.98, 0.86, 1.0, 1.0))
	ttv.add_child(tnl)
	var tdl: Label = Label.new()
	tdl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tdl.text = "Free practice arena — test weapons, elements & spell rings on armored & cluster dummies with live DPS!"
	tdl.add_theme_font_size_override("font_size", 12)
	tdl.add_theme_color_override("font_color", Color(0.88, 0.86, 0.96, 0.95))
	ttv.add_child(tdl)
	var tbtn: Button = Button.new()
	tbtn.text = "Enter Yard"
	tbtn.custom_minimum_size = Vector2(126, 48)
	tbtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_btn(tbtn, t_col, true, 14)
	tbtn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click", 0.72, 1.08, 0.03)
		close_all_modals()
		training_grounds_requested.emit()
	)
	thb.add_child(tbtn)

	# 2. Graphical Dungeon Expedition Contract Cards
	var active_entry: Dictionary = GameState.DUNGEON_CATALOG[0]
	for entry in GameState.DUNGEON_CATALOG:
		var did: String = str(entry["id"])
		var is_unlocked: bool = GameState.is_dungeon_unlocked(did)
		var selected: bool = (GameState.selected_dungeon_id == did) and is_unlocked
		if selected:
			active_entry = entry
		var col: Color = entry["color"]
		var card_col: Color = col if selected else (Color(col.r, col.g, col.b, 0.42) if is_unlocked else Color(0.32, 0.34, 0.42, 0.45))

		var rp: PanelContainer = PanelContainer.new()
		var rp_st: StyleBoxFlat = _make_panel_style(card_col, 0.94 if selected else (0.78 if is_unlocked else 0.58), 12)
		rp_st.border_width_left = 4 if selected else 2
		rp_st.border_width_right = 3 if selected else 2
		rp_st.border_width_top = 3 if selected else 2
		rp_st.border_width_bottom = 3 if selected else 2
		rp_st.content_margin_left = 10.0
		rp_st.content_margin_right = 12.0
		rp_st.content_margin_top = 8.0
		rp_st.content_margin_bottom = 8.0
		rp.add_theme_stylebox_override("panel", rp_st)
		_dungeon_list.add_child(rp)

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 12)
		rp.add_child(hb)

		var art: QuestBoardArt = QuestBoardArt.new()
		art.custom_minimum_size = Vector2(96, 74)
		art.configure(did, col, not is_unlocked, false, selected)
		hb.add_child(art)

		var tv: VBoxContainer = VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.alignment = BoxContainer.ALIGNMENT_CENTER
		tv.add_theme_constant_override("separation", 3)
		hb.add_child(tv)

		var nl: Label = Label.new()
		if is_unlocked:
			nl.text = "%s%s" % ["★  " if selected else "", str(entry["name"])]
			nl.add_theme_color_override("font_color", col.lerp(Color.WHITE, 0.30))
		else:
			nl.text = "🔒  %s  [LOCKED]" % str(entry["name"])
			nl.add_theme_color_override("font_color", Color(0.64, 0.66, 0.74, 0.92))
		nl.add_theme_font_size_override("font_size", 17)
		tv.add_child(nl)

		var tl: Label = Label.new()
		tl.text = "%d Rooms  •  %s" % [int(entry["rooms"]), str(entry["theme_label"])]
		tl.add_theme_font_size_override("font_size", 12)
		tl.add_theme_color_override("font_color", col.lerp(Color(0.92, 0.92, 0.96, 1.0), 0.55) if is_unlocked else Color(0.56, 0.58, 0.66, 0.85))
		tv.add_child(tl)

		var dl: Label = Label.new()
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if is_unlocked:
			dl.text = str(entry["bosses"])
			dl.add_theme_color_override("font_color", Color(0.88, 0.86, 0.82, 0.92))
		else:
			var prereq_name: String = GameState.get_dungeon_prereq_name(did)
			dl.text = "Complete %s to break the seal" % prereq_name
			dl.add_theme_color_override("font_color", Color(0.98, 0.74, 0.40, 0.94))
		dl.add_theme_font_size_override("font_size", 12)
		tv.add_child(dl)

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(126, 48)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if is_unlocked:
			btn.text = "★ ACTIVE" if selected else "Inspect"
			_style_btn(btn, col, selected, 14)
			var chosen_id: String = did
			btn.pressed.connect(func() -> void:
				SoundManager.play_sfx("ui_click", 0.68, 1.06, 0.03)
				GameState.set_selected_dungeon(chosen_id)
				refresh_dungeon_selector()
			)
		else:
			btn.text = "LOCKED"
			btn.disabled = true
			_style_btn(btn, Color(0.45, 0.47, 0.54, 1.0), false, 13)
		hb.add_child(btn)

	# 3. Populate Right-Hand Panoramic Graphical Expedition Dossier
	var sel_id: String = str(active_entry["id"])
	var sel_col: Color = active_entry["color"]
	if _qb_banner_art != null:
		_qb_banner_art.configure(sel_id, sel_col, false, true, true)
	if _qb_dossier_status_lbl != null:
		_qb_dossier_status_lbl.text = "✦  ACTIVE GUILD CONTRACT  •  SEAL BROKEN"
		_qb_dossier_status_lbl.add_theme_color_override("font_color", sel_col.lerp(Color(1.0, 0.94, 0.72, 1.0), 0.50))
	if _qb_dossier_title != null:
		_qb_dossier_title.text = str(active_entry["name"]).to_upper()
	if _qb_dossier_theme != null:
		_qb_dossier_theme.text = str(active_entry["theme_label"])
	if _qb_dossier_desc != null:
		_qb_dossier_desc.text = str(active_entry.get("description", ""))
	if _qb_dossier_rooms_lbl != null:
		_qb_dossier_rooms_lbl.text = "🏛 %d Chambers" % int(active_entry["rooms"])
	if _qb_dossier_shape != null:
		_qb_dossier_shape.text = "🗺 %s" % str(active_entry["shape"])
	if _qb_dossier_boss != null:
		_qb_dossier_boss.text = "☠ Target: %s" % str(active_entry["bosses"])
	if _qb_go_btn != null:
		_qb_go_btn.text = "⚔   EMBARK — %s" % str(active_entry["name"]).to_upper()

	# 4. Rich Difficulty Tier Selector Cards
	for child in _dungeon_diff_row.get_children():
		child.queue_free()
	var active_tier_info: Dictionary = GameState.get_difficulty_info()
	for tier_info in GameState.DIFFICULTY_TIERS:
		var t_num: int = int(tier_info["tier"])
		var unlocked: bool = t_num <= GameState.highest_unlocked_difficulty
		var is_sel: bool = t_num == GameState.current_difficulty_tier
		var db: Button = Button.new()
		db.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		db.custom_minimum_size = Vector2(0, 52)
		db.disabled = not unlocked
		var skulls: String = ""
		for _sk in range(t_num):
			skulls += "☠"
		if unlocked:
			var r_mult: float = float(tier_info.get("reward_mult", 1.0))
			db.text = "%s %s\n%.2gx Loot" % [skulls, str(tier_info["name"]), r_mult]
		else:
			db.text = "🔒 Tier %d\nLocked" % t_num
		_style_btn(db, tier_info["color"], is_sel, 13)
		var chosen_t: int = t_num
		db.pressed.connect(func() -> void:
			SoundManager.play_sfx("ui_click", 0.64, 1.02, 0.03)
			GameState.set_difficulty(chosen_t)
			refresh_dungeon_selector()
		)
		_dungeon_diff_row.add_child(db)

	if _qb_diff_summary_lbl != null:
		_qb_diff_summary_lbl.text = "%s Tier: %s" % [str(active_tier_info.get("name", "Adventurer")), str(active_tier_info.get("summary", ""))]
		_qb_diff_summary_lbl.add_theme_color_override("font_color", (active_tier_info.get("color", Color.WHITE) as Color).lerp(Color.WHITE, 0.35))

	var st_w: Dictionary = GameState.get_stash_loadout_def("weapon")
	var st_a: Dictionary = GameState.get_stash_loadout_def("armor")
	if not st_w.is_empty() or not st_a.is_empty():
		var parts: Array = []
		if not st_w.is_empty():
			parts.append("⚔ %s" % str(st_w.get("name", "")))
		if not st_a.is_empty():
			parts.append("🛡 %s" % str(st_a.get("name", "")))
		_dungeon_weapon_lbl.text = "Equipped Raid Loadout  —  %s" % "    |    ".join(parts)
	elif GameState.has_cabin_upgrade("cabin_second_wing") and not GameState.equipped_armory_weapon.is_empty():
		var w_def: Dictionary = GameState.get_armory_weapon_def(GameState.equipped_armory_weapon)
		_dungeon_weapon_lbl.text = "⚔ Armory Loadout: %s — %s" % [str(w_def.get("name", "")), str(w_def.get("description", ""))]
	else:
		_dungeon_weapon_lbl.text = "Tip: Visit the Base Stash locker in the cabin to equip Raid Weapons & Armor!"


func _rarity_color(rarity: String) -> Color:
	match rarity:
		"rare":
			return Color(0.46, 0.84, 1.0, 1.0)
		"epic":
			return Color(0.80, 0.48, 1.0, 1.0)
		"legendary":
			return Color(1.0, 0.80, 0.28, 1.0)
		_:
			return Color(0.86, 0.86, 0.90, 1.0)


func refresh_stash() -> void:
	if _stash_list == null:
		return
	_stash_count_lbl.text = "%d / %d" % [GameState.stash_items.size(), GameState.MAX_STASH_ITEMS]

	for child in _stash_loadout_box.get_children():
		child.queue_free()
	var shown_any_slot: bool = false
	for sl in GameState.STASH_SLOTS:
		var sl_s: String = str(sl)
		var def: Dictionary = GameState.get_stash_loadout_def(sl_s)
		if def.is_empty() and not (sl_s in ["weapon", "armor"]):
			continue
		shown_any_slot = true
		var lrow: HBoxContainer = HBoxContainer.new()
		lrow.add_theme_constant_override("separation", 8)
		_stash_loadout_box.add_child(lrow)

		var sl_lbl: Label = Label.new()
		sl_lbl.custom_minimum_size = Vector2(92, 0)
		sl_lbl.text = "%s:" % sl_s.capitalize()
		sl_lbl.add_theme_font_size_override("font_size", 12)
		sl_lbl.add_theme_color_override("font_color", Color(0.76, 0.88, 1.0, 0.92))
		lrow.add_child(sl_lbl)

		var val_lbl: Label = Label.new()
		val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if def.is_empty():
			val_lbl.text = "(Empty)"
			val_lbl.add_theme_color_override("font_color", Color(0.58, 0.60, 0.68, 0.88))
		else:
			val_lbl.text = "%s  —  %s" % [str(def.get("name", "")), str(def.get("description", ""))]
			val_lbl.add_theme_color_override("font_color", _rarity_color(str(def.get("rarity", "common"))))
		val_lbl.add_theme_font_size_override("font_size", 12)
		val_lbl.clip_text = true
		lrow.add_child(val_lbl)

		if not def.is_empty():
			var ubtn: Button = Button.new()
			ubtn.text = "Unequip"
			ubtn.custom_minimum_size = Vector2(82, 26)
			_style_btn(ubtn, Color(0.96, 0.62, 0.36, 1.0), false, 11)
			var chosen_sl: String = sl_s
			ubtn.pressed.connect(func() -> void:
				var res: Dictionary = GameState.unequip_stash_slot(chosen_sl)
				SoundManager.play_sfx("ui_click", 0.62, 0.92, 0.03)
				_show_stash_feedback(str(res["message"]), bool(res["ok"]))
				refresh_stash()
			)
			lrow.add_child(ubtn)
	if not shown_any_slot:
		var empty_l: Label = Label.new()
		empty_l.text = "No raid gear equipped."
		_stash_loadout_box.add_child(empty_l)

	# Filter buttons
	for child in _stash_filter_row.get_children():
		child.queue_free()
	var filters: Array = [
		{"id": "all", "label": "All"},
		{"id": "weapon", "label": "Weapons"},
		{"id": "armor", "label": "Armor"},
		{"id": "accessory", "label": "Accessories"},
		{"id": "materials", "label": "Materials"},
	]
	for flt in filters:
		var fid: String = str(flt["id"])
		var fb: Button = Button.new()
		fb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb.custom_minimum_size = Vector2(0, 32)
		fb.text = str(flt["label"])
		_style_btn(fb, Color(0.46, 0.86, 1.0, 1.0) if fid == "materials" else Color(0.96, 0.78, 0.32, 1.0), _stash_filter == fid, 12)
		var chosen_f: String = fid
		fb.pressed.connect(func() -> void:
			SoundManager.play_sfx("ui_click", 0.60, 1.05, 0.03)
			_stash_filter = chosen_f
			refresh_stash()
		)
		_stash_filter_row.add_child(fb)

	for child in _stash_list.get_children():
		child.queue_free()

	if _stash_filter == "materials":
		_populate_stash_materials_tab()
		return
	var forge_unlocked: bool = GameState.has_cabin_upgrade("cabin_second_wing")
	var matched: int = 0
	for entry_v in GameState.stash_items:
		var entry: Dictionary = entry_v
		var uid: String = str(entry.get("uid", ""))
		var item_id: String = str(entry.get("id", ""))
		var def: Dictionary = InventoryComponent.get_item_def(item_id)
		if def.is_empty():
			continue
		var itype: String = str(def.get("type", ""))
		if _stash_filter == "weapon" and itype != "weapon":
			continue
		if _stash_filter == "armor" and itype != "armor":
			continue
		if _stash_filter == "accessory" and not (itype in ["ring", "necklace", "bracelet", "relic"]):
			continue
		matched += 1
		var rarity: String = str(def.get("rarity", "common"))
		var rcol: Color = _rarity_color(rarity)
		var is_eq: bool = (str(GameState.stash_loadout.get(itype, "")) == uid)

		var rp: PanelContainer = PanelContainer.new()
		rp.add_theme_stylebox_override("panel", _make_panel_style(Color(0.46, 0.98, 0.64, 0.85) if is_eq else Color(rcol.r, rcol.g, rcol.b, 0.42), 0.86 if is_eq else 0.74, 9))
		_stash_list.add_child(rp)

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		rp.add_child(hb)

		var tv: VBoxContainer = VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 2)
		hb.add_child(tv)

		var nl: Label = Label.new()
		nl.text = "%s[%s %s] %s" % ["★ " if is_eq else "", rarity.to_upper(), itype.capitalize(), str(def.get("name", item_id))]
		nl.add_theme_font_size_override("font_size", 14)
		nl.add_theme_color_override("font_color", rcol.lerp(Color.WHITE, 0.22))
		tv.add_child(nl)

		var dl: Label = Label.new()
		dl.text = str(def.get("description", ""))
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 11)
		dl.add_theme_color_override("font_color", Color(0.84, 0.86, 0.92, 0.92))
		tv.add_child(dl)

		var eq_btn: Button = Button.new()
		eq_btn.text = "EQUIPPED ✓" if is_eq else "Equip for Raid"
		eq_btn.custom_minimum_size = Vector2(124, 34)
		_style_btn(eq_btn, Color(0.46, 0.98, 0.64, 1.0) if is_eq else Color(0.96, 0.78, 0.30, 1.0), is_eq, 12)
		var target_uid: String = uid
		var target_slot: String = itype
		eq_btn.pressed.connect(func() -> void:
			var res: Dictionary
			if is_eq:
				res = GameState.unequip_stash_slot(target_slot)
				SoundManager.play_sfx("ui_click", 0.64, 0.92, 0.03)
			else:
				res = GameState.equip_stash_item(target_uid)
				SoundManager.play_sfx("pickup_item", 0.72, 1.06, 0.03)
			_show_stash_feedback(str(res["message"]), bool(res["ok"]))
			refresh_stash()
		)
		hb.add_child(eq_btn)

		if forge_unlocked:
			var yld: Dictionary = GameState.get_salvage_yield(def)
			var s_btn: Button = Button.new()
			s_btn.text = "Break Down"
			s_btn.tooltip_text = "Salvage for +%s" % GameState.format_material_yield(yld)
			s_btn.custom_minimum_size = Vector2(96, 34)
			_style_btn(s_btn, Color(1.0, 0.50, 0.24, 1.0), false, 11)
			s_btn.pressed.connect(func() -> void:
				var res: Dictionary = GameState.salvage_stash_item(target_uid)
				SoundManager.play_sfx("hit_heavy", 0.70, 0.95, 0.04)
				_show_stash_feedback(str(res["message"]), bool(res["ok"]))
				refresh_stash()
			)
			hb.add_child(s_btn)

	if matched == 0:
		var none_l: Label = Label.new()
		none_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none_l.text = "No forged gear in this tab yet. Raid loot auto-converts into Materials — use the Armory Forge to build custom Weapons, Armor & Accessories!"
		none_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none_l.add_theme_font_size_override("font_size", 13)
		none_l.add_theme_color_override("font_color", Color(0.76, 0.78, 0.86, 0.88))
		_stash_list.add_child(none_l)


func _populate_stash_materials_tab() -> void:
	var note_l: Label = Label.new()
	note_l.text = "Raid loot & boss spoils convert into Core Materials, Rare Catalysts, and Elemental Gems for the Forge."
	note_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_l.add_theme_font_size_override("font_size", 12)
	note_l.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98, 0.94))
	_stash_list.add_child(note_l)

	if not GameState.last_extraction_summary.is_empty():
		var last_l: Label = Label.new()
		last_l.text = "Last Raid: %s" % GameState.last_extraction_summary
		last_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		last_l.add_theme_font_size_override("font_size", 11)
		last_l.add_theme_color_override("font_color", Color(0.55, 1.0, 0.68, 0.95))
		_stash_list.add_child(last_l)

	var sections: Array = [
		{"cat": "gem", "title": "ELEMENTAL GEMS (Specific Gem per Element)", "col": Color(1.0, 0.80, 0.36, 1.0)},
		{"cat": "core", "title": "CORE FORGING MATERIALS", "col": Color(0.76, 0.86, 0.98, 1.0)},
		{"cat": "catalyst", "title": "RARE CATALYSTS & ESSENCES", "col": Color(0.76, 0.56, 1.0, 1.0)},
	]
	for sec in sections:
		var cat_id: String = str(sec["cat"])
		var hdr: Label = Label.new()
		hdr.text = str(sec["title"])
		hdr.add_theme_font_size_override("font_size", 12)
		hdr.add_theme_color_override("font_color", sec["col"])
		_stash_list.add_child(hdr)

		for m in GameState.MATERIAL_CATALOG:
			if str(m.get("category", "")) != cat_id:
				continue
			var mid: String = str(m["id"])
			var qty: int = GameState.get_material_count(mid)
			var mcol: Color = m["color"]
			var rp: PanelContainer = PanelContainer.new()
			rp.add_theme_stylebox_override("panel", _make_panel_style(Color(mcol.r, mcol.g, mcol.b, 0.52 if qty > 0 else 0.28), 0.82 if qty > 0 else 0.66, 9))
			_stash_list.add_child(rp)
			var hb: HBoxContainer = HBoxContainer.new()
			hb.add_theme_constant_override("separation", 10)
			rp.add_child(hb)

			var icon_rect: TextureRect = TextureRect.new()
			icon_rect.texture = InventoryArt.get_material_icon(mid)
			icon_rect.custom_minimum_size = Vector2(44, 44)
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			hb.add_child(icon_rect)

			var tv: VBoxContainer = VBoxContainer.new()
			tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tv.add_theme_constant_override("separation", 2)
			hb.add_child(tv)
			var nl: Label = Label.new()
			var el_tag: String = str(m.get("element", ""))
			nl.text = "%s%s" % [str(m["name"]), ("  [%s]" % el_tag.to_upper()) if not el_tag.is_empty() else ""]
			nl.add_theme_font_size_override("font_size", 14)
			nl.add_theme_color_override("font_color", mcol.lerp(Color.WHITE, 0.25))
			tv.add_child(nl)
			var sl: Label = Label.new()
			sl.text = str(m["source"])
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sl.add_theme_font_size_override("font_size", 11)
			sl.add_theme_color_override("font_color", Color(0.80, 0.82, 0.88, 0.90))
			tv.add_child(sl)
			var ql: Label = Label.new()
			ql.text = "x%d" % qty
			ql.custom_minimum_size = Vector2(64, 0)
			ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			ql.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			ql.add_theme_font_size_override("font_size", 18)
			ql.add_theme_color_override("font_color", Color(1.0, 0.92, 0.56, 1.0) if qty > 0 else Color(0.54, 0.56, 0.62, 0.8))
			hb.add_child(ql)


func _show_stash_feedback(msg: String, ok: bool) -> void:
	_stash_feedback_lbl.text = msg
	_stash_feedback_lbl.add_theme_color_override("font_color", Color(0.50, 1.0, 0.66, 1.0) if ok else Color(1.0, 0.48, 0.42, 1.0))
	_stash_feedback_timer = 3.4


func refresh_armory_forge() -> void:
	if _forge_mode_row == null:
		return
	_forge_mats_lbl.text = "Iron:%d | Obs:%d | Silv:%d | Ess:%d | Gems:%d | %dg" % [
		GameState.get_material_count("iron"),
		GameState.get_material_count("obsidian"),
		GameState.get_material_count("silver"),
		GameState.get_material_count("essence"),
		GameState.get_total_gem_count(),
		GameState.banked_gold
	]

	for child in _forge_mode_row.get_children():
		child.queue_free()
	var mode_tabs: Array = [
		{"id": "craft", "label": "Forge Weapon", "col": Color(1.0, 0.76, 0.28, 1.0)},
		{"id": "craft_gear", "label": "Forge Armor & Gear", "col": Color(0.52, 0.92, 0.66, 1.0)},
		{"id": "salvage", "label": "Break Down (%d)" % GameState.stash_items.size(), "col": Color(1.0, 0.52, 0.24, 1.0)},
		{"id": "starter", "label": "Tune Starter", "col": Color(0.46, 0.86, 1.0, 1.0)},
	]
	for mt in mode_tabs:
		var mid: String = str(mt["id"])
		var mb: Button = Button.new()
		mb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mb.custom_minimum_size = Vector2(0, 36)
		mb.text = str(mt["label"])
		_style_btn(mb, mt["col"], _forge_active_tab == mid, 12)
		var chosen_m: String = mid
		mb.pressed.connect(func() -> void:
			SoundManager.play_sfx("ui_click", 0.62, 1.04, 0.03)
			_forge_active_tab = chosen_m
			refresh_armory_forge()
		)
		_forge_mode_row.add_child(mb)

	_forge_salvage_panel.visible = (_forge_active_tab == "salvage")
	_forge_craft_panel.visible = (_forge_active_tab in ["craft", "craft_gear"])
	_forge_starter_panel.visible = (_forge_active_tab == "starter")

	if _forge_active_tab == "salvage":
		_refresh_forge_salvage_tab()
	elif _forge_active_tab in ["craft", "craft_gear"]:
		_refresh_forge_craft_tab()
	else:
		_refresh_forge_starter_tab()


func _refresh_forge_salvage_tab() -> void:
	for child in _forge_salvage_list.get_children():
		child.queue_free()
	if GameState.stash_items.is_empty():
		var empty_l: Label = Label.new()
		empty_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_l.text = "Your Base Stash is empty. Bring gear back from dungeon raids to break down!"
		empty_l.add_theme_font_size_override("font_size", 13)
		empty_l.add_theme_color_override("font_color", Color(0.80, 0.78, 0.84, 0.90))
		_forge_salvage_list.add_child(empty_l)
		return
	for entry_v in GameState.stash_items:
		var entry: Dictionary = entry_v
		var uid: String = str(entry.get("uid", ""))
		var item_id: String = str(entry.get("id", ""))
		var def: Dictionary = InventoryComponent.get_item_def(item_id)
		if def.is_empty():
			continue
		var itype: String = str(def.get("type", ""))
		var rarity: String = str(def.get("rarity", "common"))
		var rcol: Color = _rarity_color(rarity)
		var is_eq: bool = (str(GameState.stash_loadout.get(itype, "")) == uid)
		var yld: Dictionary = GameState.get_salvage_yield(def)

		var rp: PanelContainer = PanelContainer.new()
		rp.add_theme_stylebox_override("panel", _make_panel_style(Color(rcol.r, rcol.g, rcol.b, 0.45), 0.78, 9))
		_forge_salvage_list.add_child(rp)

		var hb: HBoxContainer = HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		rp.add_child(hb)

		var tv: VBoxContainer = VBoxContainer.new()
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_theme_constant_override("separation", 2)
		hb.add_child(tv)

		var nl: Label = Label.new()
		nl.text = "[%s %s] %s%s" % [rarity.to_upper(), itype.capitalize(), str(def.get("name", item_id)), "  [EQUIPPED]" if is_eq else ""]
		nl.add_theme_font_size_override("font_size", 14)
		nl.add_theme_color_override("font_color", Color(1.0, 0.78, 0.36, 1.0) if is_eq else rcol.lerp(Color.WHITE, 0.22))
		tv.add_child(nl)

		var yl: Label = Label.new()
		yl.text = "Salvage Yield: +%s   |   %s" % [GameState.format_material_yield(yld), str(def.get("description", ""))]
		yl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		yl.add_theme_font_size_override("font_size", 11)
		yl.add_theme_color_override("font_color", Color(0.86, 0.84, 0.80, 0.92))
		tv.add_child(yl)

		var b_btn: Button = Button.new()
		b_btn.text = "BREAK DOWN"
		b_btn.custom_minimum_size = Vector2(128, 36)
		_style_btn(b_btn, Color(1.0, 0.48, 0.20, 1.0), false, 12)
		var target_uid: String = uid
		b_btn.pressed.connect(func() -> void:
			var res: Dictionary = GameState.salvage_stash_item(target_uid)
			SoundManager.play_sfx("hit_heavy", 0.74, 0.92, 0.04)
			_show_armory_feedback(str(res["message"]), bool(res["ok"]))
			refresh_armory_forge()
		)
		hb.add_child(b_btn)


func _refresh_forge_craft_tab() -> void:
	var is_gear_mode: bool = (_forge_active_tab == "craft_gear")
	for child in _forge_class_row.get_children():
		child.queue_free()
	if is_gear_mode:
		var slots: Array = ["armor", "ring", "necklace", "bracelet", "relic"]
		for sl in slots:
			var sl_s: String = str(sl)
			var cb: Button = Button.new()
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cb.custom_minimum_size = Vector2(0, 34)
			cb.text = sl_s.capitalize()
			_style_btn(cb, Color(0.52, 0.92, 0.66, 1.0), _forge_wearable_slot == sl_s, 12)
			cb.pressed.connect(func() -> void:
				SoundManager.play_sfx("ui_click", 0.60, 1.05, 0.03)
				_forge_wearable_slot = sl_s
				refresh_armory_forge()
			)
			_forge_class_row.add_child(cb)
	else:
		var classes: Array = ["sword", "axe", "dagger", "bow", "staff", "wand"]
		for wc in classes:
			var wc_s: String = str(wc)
			var cb: Button = Button.new()
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cb.custom_minimum_size = Vector2(0, 34)
			cb.text = wc_s.capitalize()
			_style_btn(cb, Color(1.0, 0.68, 0.28, 1.0), _forge_class == wc_s, 12)
			cb.pressed.connect(func() -> void:
				SoundManager.play_sfx("ui_click", 0.60, 1.05, 0.03)
				_forge_class = wc_s
				refresh_armory_forge()
			)
			_forge_class_row.add_child(cb)

	for child in _forge_tier_row.get_children():
		child.queue_free()
	for t_def in GameState.FORGE_TIERS:
		var tid: String = str(t_def["id"])
		var rcol: Color = _rarity_color(str(t_def["rarity"]))
		var tb: Button = Button.new()
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 36)
		tb.text = "%s  —  %dg" % [str(t_def["label"]), int(t_def["gold"])]
		_style_btn(tb, rcol, _forge_tier == tid, 11)
		var chosen_t: String = tid
		tb.pressed.connect(func() -> void:
			SoundManager.play_sfx("ui_click", 0.60, 1.04, 0.03)
			_forge_tier = chosen_t
			refresh_armory_forge()
		)
		_forge_tier_row.add_child(tb)

	for child in _forge_elem_row.get_children():
		child.queue_free()
	var el_cols: Dictionary = {
		"none": Color(0.76, 0.80, 0.88, 1.0),
		"fire": Color(1.0, 0.44, 0.18, 1.0),
		"frost": Color(0.46, 0.90, 1.0, 1.0),
		"lightning": Color(0.84, 0.54, 1.0, 1.0),
		"poison": Color(0.36, 0.98, 0.42, 1.0),
		"void": Color(0.76, 0.34, 1.0, 1.0),
	}
	for el in GameState.ARMORY_ELEMENTS:
		var el_s: String = str(el)
		var eb: Button = Button.new()
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eb.custom_minimum_size = Vector2(0, 34)
		var gem_id: String = GameState.get_gem_for_element(el_s)
		if not gem_id.is_empty():
			eb.icon = InventoryArt.get_material_icon(gem_id)
			eb.expand_icon = true
			eb.text = "%s (%d)" % [el_s.capitalize(), GameState.get_material_count(gem_id)]
		else:
			eb.text = el_s.capitalize()
		_style_btn(eb, el_cols.get(el_s, Color.WHITE), _forge_elem == el_s, 11)
		eb.pressed.connect(func() -> void:
			SoundManager.play_sfx("spell_cycle", 0.60, 1.05, 0.04)
			_forge_elem = el_s
			refresh_armory_forge()
		)
		_forge_elem_row.add_child(eb)

	for child in _forge_temper_row.get_children():
		child.queue_free()
	for tmp in GameState.FORGE_TEMPERS:
		var tmp_s: String = str(tmp)
		var tmb: Button = Button.new()
		tmb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tmb.custom_minimum_size = Vector2(0, 32)
		tmb.text = tmp_s.capitalize()
		_style_btn(tmb, Color(0.96, 0.78, 0.36, 1.0), _forge_temper == tmp_s, 12)
		tmb.pressed.connect(func() -> void:
			SoundManager.play_sfx("ui_click", 0.60, 1.06, 0.03)
			_forge_temper = tmp_s
			refresh_armory_forge()
		)
		_forge_temper_row.add_child(tmb)

	var prev: Dictionary = GameState.preview_forged_wearable(_forge_wearable_slot, _forge_tier, _forge_elem, _forge_temper) if is_gear_mode else GameState.preview_forged_weapon(_forge_class, _forge_tier, _forge_elem, _forge_temper)
	var prev_col: Color = _rarity_color(str(prev.get("rarity", "rare")))
	_forge_preview_lbl.text = "★ %s  %s\n%s" % [str(prev.get("rarity", "rare")).to_upper(), str(prev.get("name", "")), str(prev.get("description", ""))]
	_forge_preview_lbl.add_theme_color_override("font_color", prev_col.lerp(Color.WHITE, 0.24))

	var recipe_cost: Dictionary = (
		GameState.get_wearable_recipe_cost(_forge_wearable_slot, _forge_tier, _forge_elem)
		if is_gear_mode
		else GameState.get_forge_recipe_cost(_forge_tier, _forge_elem, _forge_class)
	)
	var can_craft: bool = GameState.has_materials(recipe_cost) and GameState.stash_items.size() < GameState.MAX_STASH_ITEMS
	var c_gold: int = int(recipe_cost.get("gold", 0))
	_forge_cost_lbl.text = "Recipe Cost (Gold: %dg / have %dg):" % [c_gold, GameState.banked_gold]
	_forge_cost_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.68, 1.0) if can_craft else Color(1.0, 0.56, 0.42, 1.0))

	if _forge_cost_row:
		for child in _forge_cost_row.get_children():
			child.queue_free()
		for m in GameState.MATERIAL_CATALOG:
			var mid: String = str(m["id"])
			var req: int = int(recipe_cost.get(mid, 0))
			if req <= 0:
				continue
			var have: int = GameState.get_material_count(mid)
			var ok_mat: bool = have >= req
			var chip: HBoxContainer = HBoxContainer.new()
			chip.add_theme_constant_override("separation", 4)
			var ic: TextureRect = TextureRect.new()
			ic.texture = InventoryArt.get_material_icon(mid)
			ic.custom_minimum_size = Vector2(22, 22)
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			chip.add_child(ic)
			var ml: Label = Label.new()
			ml.text = "%s %d/%d" % [str(m["short_name"]), have, req]
			ml.add_theme_font_size_override("font_size", 11)
			ml.add_theme_color_override("font_color", Color(0.55, 1.0, 0.68, 1.0) if ok_mat else Color(1.0, 0.46, 0.38, 1.0))
			chip.add_child(ml)
			_forge_cost_row.add_child(chip)

	_forge_craft_btn.text = ("FORGE %s (Auto-Equip)" % _forge_wearable_slot.to_upper()) if is_gear_mode else "FORGE WEAPON (Auto-Equip)"
	_forge_craft_btn.disabled = not can_craft
	_style_btn(_forge_craft_btn, Color(1.0, 0.64, 0.20, 1.0) if can_craft else Color(0.52, 0.48, 0.46, 1.0), can_craft, 14)


func _refresh_forge_starter_tab() -> void:
	if _armory_tabs_row == null:
		return
	for child in _armory_tabs_row.get_children():
		child.queue_free()
	for tpl in GameState.ARMORY_WEAPON_TEMPLATES:
		var wid: String = str(tpl["id"])
		var active: bool = (wid == _armory_selected_id)
		var is_eq: bool = (GameState.equipped_armory_weapon == wid)
		var tb: Button = Button.new()
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 36)
		tb.text = "%s%s" % ["★ " if is_eq else "", str(tpl["label"])]
		_style_btn(tb, Color(0.42, 0.86, 1.0, 1.0) if not is_eq else Color(0.48, 1.0, 0.64, 1.0), active, 13)
		var chosen_w: String = wid
		tb.pressed.connect(func() -> void:
			SoundManager.play_sfx("ui_click", 0.62, 1.05, 0.03)
			_armory_selected_id = chosen_w
			refresh_armory_forge()
		)
		_armory_tabs_row.add_child(tb)

	var left: int = GameState.get_armory_points_remaining(_armory_selected_id)
	_armory_points_lbl.text = "Points Left: %d / %d" % [left, GameState.ARMORY_STAT_POINTS]

	var def: Dictionary = GameState.get_armory_weapon_def(_armory_selected_id)
	_armory_preview_lbl.text = "★ RARE  %s\n%s" % [str(def.get("name", "")), str(def.get("description", ""))]
	_armory_preview_lbl.add_theme_color_override("font_color", (def.get("color", Color.CYAN) as Color).lerp(Color.WHITE, 0.28))

	for child in _armory_stats_vbox.get_children():
		child.queue_free()
	var cfg: Dictionary = GameState.get_armory_weapon_config(_armory_selected_id)
	var stat_meta: Dictionary = {
		"power": "Power (+2 DMG or Spell / pt)",
		"haste": "Haste (+4% Atk/Cast Spd / pt)",
		"vitality": "Vitality (+8 Max HP / pt)",
		"arcana": "Arcana (+10 MP & +0.6 MP/s / pt)",
		"agility": "Agility (+0.15 Move & +0.5 DEF / pt)",
	}
	for sk in GameState.ARMORY_STAT_KEYS:
		var val: int = int(cfg.get(sk, 0))
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_armory_stats_vbox.add_child(row)

		var lbl: Label = Label.new()
		lbl.text = str(stat_meta.get(sk, sk))
		lbl.custom_minimum_size = Vector2(260, 0)
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.92, 0.92, 0.96, 1.0))
		row.add_child(lbl)

		var minus_btn: Button = Button.new()
		minus_btn.text = "−"
		minus_btn.custom_minimum_size = Vector2(36, 30)
		minus_btn.disabled = (val <= 0)
		_style_btn(minus_btn, Color(1.0, 0.56, 0.42, 1.0), false, 15)
		var sk_m: String = str(sk)
		minus_btn.pressed.connect(func() -> void:
			GameState.adjust_armory_stat(_armory_selected_id, sk_m, -1)
			SoundManager.play_sfx("ui_click", 0.58, 0.92, 0.03)
			refresh_armory_forge()
		)
		row.add_child(minus_btn)

		var pips: Label = Label.new()
		var bar: String = ""
		for p in range(GameState.ARMORY_MAX_PER_STAT):
			bar += "■ " if p < val else "□ "
		pips.text = "%s (%d/%d)" % [bar.strip_edges(), val, GameState.ARMORY_MAX_PER_STAT]
		pips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pips.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pips.add_theme_font_size_override("font_size", 14)
		pips.add_theme_color_override("font_color", Color(0.56, 0.92, 1.0, 1.0))
		row.add_child(pips)

		var plus_btn: Button = Button.new()
		plus_btn.text = "+"
		plus_btn.custom_minimum_size = Vector2(36, 30)
		plus_btn.disabled = (val >= GameState.ARMORY_MAX_PER_STAT or left <= 0)
		_style_btn(plus_btn, Color(0.48, 0.98, 0.64, 1.0), false, 15)
		var sk_p: String = str(sk)
		plus_btn.pressed.connect(func() -> void:
			GameState.adjust_armory_stat(_armory_selected_id, sk_p, 1)
			SoundManager.play_sfx("ui_click", 0.58, 1.12, 0.03)
			refresh_armory_forge()
		)
		row.add_child(plus_btn)

	for child in _armory_elem_row.get_children():
		child.queue_free()
	var cur_el: String = str(cfg.get("element", "none"))
	var el_cols: Dictionary = {
		"none": Color(0.76, 0.80, 0.88, 1.0),
		"fire": Color(1.0, 0.44, 0.18, 1.0),
		"frost": Color(0.46, 0.90, 1.0, 1.0),
		"lightning": Color(0.84, 0.54, 1.0, 1.0),
		"poison": Color(0.36, 0.98, 0.42, 1.0),
		"void": Color(0.76, 0.34, 1.0, 1.0),
	}
	for el in GameState.ARMORY_ELEMENTS:
		var el_s: String = str(el)
		var eb: Button = Button.new()
		eb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eb.custom_minimum_size = Vector2(0, 32)
		eb.text = el_s.capitalize()
		_style_btn(eb, el_cols.get(el_s, Color.WHITE), cur_el == el_s, 12)
		eb.pressed.connect(func() -> void:
			GameState.set_armory_weapon_element(_armory_selected_id, el_s)
			SoundManager.play_sfx("spell_cycle", 0.60, 1.05, 0.04)
			refresh_armory_forge()
		)
		_armory_elem_row.add_child(eb)

	var eq_this: bool = (GameState.equipped_armory_weapon == _armory_selected_id)
	_armory_equip_btn.text = "EQUIPPED ✓ (Unequip)" if eq_this else "EQUIP FOR RUNS"
	_style_btn(_armory_equip_btn, Color(0.46, 0.98, 0.64, 1.0) if eq_this else Color(1.0, 0.84, 0.32, 1.0), eq_this, 14)


func _show_armory_feedback(msg: String, ok: bool) -> void:
	_armory_feedback_lbl.text = msg
	_armory_feedback_lbl.add_theme_color_override("font_color", Color(0.50, 1.0, 0.66, 1.0) if ok else Color(1.0, 0.48, 0.42, 1.0))
	_armory_feedback_timer = 3.4


func show_inspect_toast(title: String, body: String, accent: Color) -> void:
	_toast_title_lbl.text = title
	_toast_title_lbl.add_theme_color_override("font_color", accent.lerp(Color.WHITE, 0.25))
	_toast_body_lbl.text = body
	_toast_panel.add_theme_stylebox_override("panel", _make_panel_style(accent, 0.92, 12))
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	_toast_timer = 4.6


func refresh_shop() -> void:
	if _shop_list == null:
		return
	_shop_gold_lbl.text = "Gold: %dg" % GameState.banked_gold
	_shop_furn_tab.text = "Furniture (%d/%d)" % [GameState.get_placed_furniture_count(), GameState.CABIN_FURNITURE.size()]
	_shop_upg_tab.text = "Cabin Upgrades (%d/%d)" % [GameState.get_owned_cabin_upgrade_count(), GameState.CABIN_UPGRADES.size()]
	_style_btn(_shop_furn_tab, Color(0.96, 0.78, 0.30, 1.0), _shop_active_tab == "furniture", 13)
	_style_btn(_shop_upg_tab, Color(0.48, 0.88, 1.0, 1.0), _shop_active_tab == "upgrades", 13)

	for child in _shop_list.get_children():
		child.queue_free()

	if _shop_active_tab == "furniture":
		for entry in GameState.CABIN_FURNITURE:
			var fid: String = str(entry["id"])
			var owned: bool = GameState.has_cabin_furniture(fid)
			var placed: bool = GameState.is_cabin_furniture_placed(fid)
			var cost: int = int(entry["cost"])
			_add_shop_row(
				str(entry["name"]),
				str(entry["description"]),
				"Placed ✓ (Store)" if placed else ("Stored — Place" if owned else "Buy — %dg" % cost),
				Color(0.46, 0.98, 0.64, 1.0) if placed else (Color(0.68, 0.88, 1.0, 1.0) if owned else (Color(1.0, 0.86, 0.34, 1.0) if GameState.banked_gold >= cost else Color(0.60, 0.58, 0.62, 1.0))),
				not owned and GameState.banked_gold < cost,
				func() -> void:
					var res: Dictionary = GameState.buy_or_toggle_cabin_furniture(fid)
					SoundManager.play_sfx("pickup_item" if bool(res["ok"]) else "ui_click", 0.74, 1.04, 0.03)
					_show_shop_feedback(str(res["message"]), bool(res["ok"]))
					refresh_shop()
			)
	else:
		for entry in GameState.CABIN_UPGRADES:
			var uid: String = str(entry["id"])
			var owned: bool = GameState.has_cabin_upgrade(uid)
			var cost: int = int(entry["cost"])
			_add_shop_row(
				str(entry["name"]),
				str(entry["description"]),
				"BUILT ✓" if owned else "Build — %dg" % cost,
				Color(0.46, 0.98, 0.64, 1.0) if owned else (Color(1.0, 0.86, 0.34, 1.0) if GameState.banked_gold >= cost else Color(0.60, 0.58, 0.62, 1.0)),
				owned or GameState.banked_gold < cost,
				func() -> void:
					var res: Dictionary = GameState.buy_cabin_upgrade(uid)
					SoundManager.play_sfx("chest_open" if bool(res["ok"]) else "ui_click", 0.78, 1.02, 0.03)
					_show_shop_feedback(str(res["message"]), bool(res["ok"]))
					refresh_shop()
			)


func _add_shop_row(
	item_name: String,
	desc: String,
	btn_text: String,
	accent: Color,
	disabled: bool,
	on_click: Callable
) -> void:
	var row_panel: PanelContainer = PanelContainer.new()
	row_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(accent.r, accent.g, accent.b, 0.38), 0.78, 10))
	_shop_list.add_child(row_panel)

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	row_panel.add_child(hbox)

	var tv: VBoxContainer = VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_theme_constant_override("separation", 2)
	hbox.add_child(tv)

	var name_l: Label = Label.new()
	name_l.text = item_name
	name_l.add_theme_font_size_override("font_size", 15)
	name_l.add_theme_color_override("font_color", accent.lerp(Color.WHITE, 0.25))
	tv.add_child(name_l)

	var desc_l: Label = Label.new()
	desc_l.text = desc
	desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_l.add_theme_font_size_override("font_size", 12)
	desc_l.add_theme_color_override("font_color", Color(0.84, 0.86, 0.92, 0.92))
	tv.add_child(desc_l)

	var btn: Button = Button.new()
	btn.text = btn_text
	btn.custom_minimum_size = Vector2(154, 42)
	btn.disabled = disabled
	_style_btn(btn, accent, false, 13)
	btn.pressed.connect(on_click)
	hbox.add_child(btn)


func _show_shop_feedback(msg: String, ok: bool) -> void:
	_shop_feedback_lbl.text = msg
	_shop_feedback_lbl.add_theme_color_override("font_color", Color(0.50, 1.0, 0.66, 1.0) if ok else Color(1.0, 0.48, 0.42, 1.0))
	_shop_feedback_timer = 3.8


func update_hud(state: Dictionary, mouse_captured: bool) -> void:
	_mouse_captured = mouse_captured
	_zone_label.text = str(state.get("zone_name", "Home Cabin"))
	_gold_label.text = "Gold: %dg" % int(state.get("gold", 0))

	var touch_on: bool = GameState.is_touch_controls_active()
	_hint_label.visible = not touch_on
	var modal_open: bool = is_any_modal_open()
	_resume_btn.visible = (not touch_on) and (not mouse_captured) and (not modal_open)
	if _pause_btn:
		_pause_btn.visible = not modal_open

	_has_target = bool(state.get("has_target", false)) and not modal_open
	var prompt: String = str(state.get("prompt", ""))
	if _has_target and not prompt.is_empty():
		_prompt_panel.visible = true
		_prompt_label.text = ("Tap INTERACT — %s" % prompt) if touch_on else ("[E] %s" % prompt)
	else:
		_prompt_panel.visible = false
	queue_redraw()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer < 0.8:
			_toast_panel.modulate.a = clampf(_toast_timer / 0.8, 0.0, 1.0)
		if _toast_timer <= 0.0:
			_toast_panel.visible = false
	if _shop_feedback_timer > 0.0:
		_shop_feedback_timer -= delta
		if _shop_feedback_timer <= 0.0:
			_shop_feedback_lbl.text = ""
	if _armory_feedback_timer > 0.0:
		_armory_feedback_timer -= delta
		if _armory_feedback_timer <= 0.0:
			_armory_feedback_lbl.text = ""
	if _stash_feedback_timer > 0.0:
		_stash_feedback_timer -= delta
		if _stash_feedback_timer <= 0.0:
			_stash_feedback_lbl.text = ""


func _input(event: InputEvent) -> void:
	if not visible or not GameState.is_touch_controls_active() or is_any_modal_open():
		return
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		var p: Vector2 = st.position
		if st.pressed:
			if p.distance_to(_interact_btn_center) <= INTERACT_BTN_R + 14.0:
				touch_interact_pressed.emit()
				return
			if p.distance_to(_jump_btn_center) <= JUMP_BTN_R + 14.0:
				touch_jump_pressed.emit()
				return
			if p.x < size.x * 0.45 and p.y > size.y * 0.28 and not _joy_active:
				_joy_active = true
				_joy_touch_id = st.index
				_joy_center = p
				_joy_knob = Vector2.ZERO
				queue_redraw()
			elif p.x >= size.x * 0.45 and p.y > 74.0 and not _look_active:
				_look_active = true
				_look_touch_id = st.index
				_look_prev = p
		else:
			if _joy_active and st.index == _joy_touch_id:
				_joy_active = false
				_joy_knob = Vector2.ZERO
				_joy_center = _joy_default_center
				touch_move_changed.emit(Vector2.ZERO)
				queue_redraw()
			if _look_active and st.index == _look_touch_id:
				_look_active = false
	elif event is InputEventScreenDrag:
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if _joy_active and sd.index == _joy_touch_id:
			var diff: Vector2 = sd.position - _joy_center
			if diff.length() > JOY_MAX_TRAVEL:
				diff = diff.normalized() * JOY_MAX_TRAVEL
			_joy_knob = diff
			touch_move_changed.emit(diff / JOY_MAX_TRAVEL)
			queue_redraw()
		elif _look_active and sd.index == _look_touch_id:
			var d: Vector2 = sd.position - _look_prev
			_look_prev = sd.position
			touch_look_dragged.emit(d)


func _draw() -> void:
	if is_any_modal_open():
		return
	# Centered reticle crosshair
	var c: Vector2 = size * 0.5
	var dot_col: Color = Color(1.0, 0.90, 0.42, 0.95) if _has_target else Color(0.95, 0.95, 1.0, 0.72)
	draw_circle(c, 3.0 if _has_target else 2.4, dot_col)
	if _has_target:
		draw_arc(c, 12.0, 0.0, TAU, 24, Color(1.0, 0.86, 0.34, 0.85), 2.0)

	# Mobile touch controls overlay
	if GameState.is_touch_controls_active():
		draw_circle(_joy_center, JOY_RADIUS, Color(0.08, 0.08, 0.14, 0.38))
		draw_arc(_joy_center, JOY_RADIUS, 0.0, TAU, 32, Color(0.96, 0.80, 0.36, 0.55), 2.0)
		draw_circle(_joy_center + _joy_knob, 30.0, Color(0.95, 0.82, 0.42, 0.65))

		var i_col: Color = Color(0.98, 0.78, 0.24, 0.85) if _has_target else Color(0.22, 0.22, 0.30, 0.55)
		draw_circle(_interact_btn_center, INTERACT_BTN_R, i_col)
		draw_arc(_interact_btn_center, INTERACT_BTN_R, 0.0, TAU, 28, Color(1.0, 0.94, 0.72, 0.85), 2.0)
		draw_string(ThemeDB.fallback_font, _interact_btn_center + Vector2(-28, 5), "USE", HORIZONTAL_ALIGNMENT_CENTER, 56, 16, Color.WHITE)

		draw_circle(_jump_btn_center, JUMP_BTN_R, Color(0.20, 0.28, 0.42, 0.58))
		draw_arc(_jump_btn_center, JUMP_BTN_R, 0.0, TAU, 24, Color(0.66, 0.88, 1.0, 0.75), 2.0)
		draw_string(ThemeDB.fallback_font, _jump_btn_center + Vector2(-24, 5), "JUMP", HORIZONTAL_ALIGNMENT_CENTER, 48, 13, Color.WHITE)
