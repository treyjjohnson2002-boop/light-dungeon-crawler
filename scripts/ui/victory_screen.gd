class_name VictoryScreen
extends Control
## Post-run 3D Victory Screen displaying the Hero dragging their gilded treasure chest
## out of the cave mouth beside a roaring fire pit, with Next Difficulty & Keep Gear options.

@onready var victory_panel: PanelContainer = $PanelRoot/VictoryPanel
@onready var caption_label: Label = $CaptionLabel
@onready var title_label: Label = $PanelRoot/VictoryPanel/Margin/VBox/TitleLabel
@onready var subtitle_label: Label = $PanelRoot/VictoryPanel/Margin/VBox/SubtitleLabel
@onready var stats_label: Label = $PanelRoot/VictoryPanel/Margin/VBox/StatsLabel
@onready var unlock_label: Label = $PanelRoot/VictoryPanel/Margin/VBox/UnlockLabel
@onready var diff_buttons_vbox: VBoxContainer = $PanelRoot/VictoryPanel/Margin/VBox/DiffButtonsVBox
@onready var keep_gear_check: CheckBox = $PanelRoot/VictoryPanel/Margin/VBox/KeepGearCheck
@onready var next_run_button: Button = $PanelRoot/VictoryPanel/Margin/VBox/NextRunButton
@onready var main_menu_button: Button = $PanelRoot/VictoryPanel/Margin/VBox/MainMenuButton

var _selected_tier: int = 1


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.clear_mobile_inputs()
	if GameState.is_mobile_platform():
		var vvp: SubViewport = get_node_or_null("VictoryViewportContainer/VictoryViewport") as SubViewport
		if vvp:
			vvp.msaa_3d = SubViewport.MSAA_DISABLED
			vvp.screen_space_aa = SubViewport.SCREEN_SPACE_AA_DISABLED
			vvp.use_hdr_2d = false

	var summary: Dictionary = GameState.last_victory_summary
	var cleared_name: String = str(summary.get("cleared_tier_name", GameState.get_difficulty_info()["name"]))
	var newly_unlocked: int = int(summary.get("newly_unlocked_tier", 0))
	var zones_cleared: int = int(summary.get("zones_cleared", GameState.get_active_run_rooms()))
	var runs_streak: int = maxi(1, int(summary.get("runs_in_streak", 1)))
	var d_name: String = str(summary.get("dungeon_name", GameState.get_selected_dungeon_def().get("name", "Whispering Depths")))
	var f_boss: String = str(summary.get("final_boss_name", "Azaroth"))

	title_label.text = "VICTORY — %s CONQUERED!" % d_name.to_upper()
	if runs_streak > 1:
		subtitle_label.text = "You conquered %d consecutive %s runs (%d rooms cleared) and vanquished %s!" % [runs_streak, cleared_name, zones_cleared, f_boss]
	else:
		subtitle_label.text = "You vanquished %s and hauled the hoard out of the %s %s (%d rooms cleared)!" % [f_boss, cleared_name, d_name, zones_cleared]
	var extracted: int = int(summary.get("extracted_count", 0))
	stats_label.text = "Treasury Gold: %dg   |   Boss Trophies: %d/%d   |   Runs Won: %d   |   Tiers: %d/%d%s" % [
		GameState.banked_gold,
		GameState.get_unique_bosses_slain(),
		GameState.get_total_boss_types(),
		GameState.runs_completed,
		GameState.highest_unlocked_difficulty,
		GameState.DIFFICULTY_TIERS.size(),
		("   |   Stashed: +%d Gear" % extracted) if extracted > 0 else "",
	]

	var newly_unlocked_map_id: String = str(summary.get("newly_unlocked_dungeon_id", ""))
	var unlock_lines: Array = []
	var unlock_col: Color = Color(0.46, 0.94, 1.0, 1.0)
	if not newly_unlocked_map_id.is_empty():
		var m_def: Dictionary = GameState.get_dungeon_def(newly_unlocked_map_id)
		unlock_lines.append("NEW MAP UNLOCKED: %s!" % str(m_def.get("name", newly_unlocked_map_id)))
		unlock_col = m_def.get("color", unlock_col)
	if newly_unlocked > 0:
		var u_info: Dictionary = GameState.get_difficulty_info(newly_unlocked)
		unlock_lines.append("NEW DIFFICULTY UNLOCKED: Tier %d — %s!" % [newly_unlocked, str(u_info["name"])])
		unlock_col = u_info["color"]
		_selected_tier = newly_unlocked
	else:
		_selected_tier = GameState.current_difficulty_tier

	if not unlock_lines.is_empty():
		unlock_label.visible = true
		unlock_label.text = "   |   ".join(unlock_lines)
		unlock_label.add_theme_color_override("font_color", unlock_col)
	else:
		unlock_label.visible = false

	keep_gear_check.visible = false
	keep_gear_check.button_pressed = false

	next_run_button.pressed.connect(_on_next_run_pressed)
	main_menu_button.pressed.connect(_on_main_menu_pressed)
	resized.connect(_apply_mobile_safe_areas)
	_apply_mobile_safe_areas()
	_refresh_difficulty_buttons()
	SoundManager.set_ambient_theme("victory_camp", false)
	SoundManager.play_sfx("room_clear", 0.85, 1.06, 0.02)


func _apply_mobile_safe_areas() -> void:
	var vp_size: Vector2 = size if size.x > 10.0 else get_viewport_rect().size
	var insets: Dictionary = GameState.get_safe_area_insets(vp_size)
	var pad_l: float = maxf(24.0, float(insets["left"]) + 16.0)
	var pad_r: float = float(insets["right"])
	var pad_b: float = maxf(14.0, float(insets["bottom"]) + 10.0)
	if caption_label:
		caption_label.offset_left = pad_l
		caption_label.offset_bottom = -pad_b
		caption_label.offset_top = -pad_b - 28.0
	if victory_panel:
		victory_panel.offset_right = -pad_r


func _refresh_difficulty_buttons() -> void:
	for child in diff_buttons_vbox.get_children():
		child.queue_free()

	for tier_info in GameState.DIFFICULTY_TIERS:
		var t_num: int = int(tier_info["tier"])
		var t_name: String = str(tier_info["name"])
		var is_unlocked: bool = t_num <= GameState.highest_unlocked_difficulty
		var is_selected: bool = t_num == _selected_tier

		var btn: Button = Button.new()
		btn.custom_minimum_size = Vector2(0, 44)
		btn.disabled = not is_unlocked
		if is_unlocked:
			var tag: String = "[SELECTED] " if is_selected else ""
			btn.text = "%sTier %d: %s — %s" % [tag, t_num, t_name, str(tier_info["summary"])]
			btn.add_theme_color_override("font_color", tier_info["color"])
			var chosen: int = t_num
			btn.pressed.connect(func() -> void:
				SoundManager.play_sfx("ui_click", 0.65, 1.0, 0.04)
				_selected_tier = chosen
				_refresh_difficulty_buttons()
			)
		else:
			btn.text = "Tier %d: %s [LOCKED — Beat Tier %d]" % [t_num, t_name, t_num - 1]
		diff_buttons_vbox.add_child(btn)

	var sel_name: String = str(GameState.get_difficulty_info(_selected_tier)["name"])
	next_run_button.text = "START ANOTHER RUN (%s)" % sel_name


func _on_next_run_pressed() -> void:
	SoundManager.play_sfx("ui_click", 0.72, 1.05, 0.03)
	GameState.runs_won_this_session = 0
	GameState.current_run_loop = 1
	GameState.set_difficulty(_selected_tier)
	GameState.carried_run_state = {}
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _on_main_menu_pressed() -> void:
	SoundManager.play_sfx("ui_click", 0.68, 0.96, 0.03)
	GameState.runs_won_this_session = 0
	GameState.current_run_loop = 1
	GameState.carried_run_state = {}
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
