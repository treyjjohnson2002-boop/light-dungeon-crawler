class_name CutsceneOverlay
extends Control
## Cinematic letterboxed post-boss 3D video & dialogue overlay.
## Renders a live, high-detail 3D SubViewport cinematic (BossSlay3DScene) of the
## player's actual hero killing the specific boss with Pause/Replay controls,
## shot counter, timeline bar, and non-repetitive story dialogue.

signal cutscene_finished

var _slides: Array = []
var _slide_idx: int = 0
var _accent_col: Color = Color(0.48, 0.92, 1.0, 1.0)
var _chapter_title: String = ""
var _full_text: String = ""
var _shown_chars: float = 0.0
var _was_paused: bool = false
var _prev_mouse_mode: Input.MouseMode = Input.MOUSE_MODE_VISIBLE

var _sub_vp: SubViewport = null
var _scene_3d: BossSlay3DScene = null
var _timeline_bar: ProgressBar = null
var _play_pause_btn: Button = null
var _replay_btn: Button = null
var _time_lbl: Label = null
var _shot_lbl: Label = null
var _chapter_lbl: Label = null
var _speaker_lbl: Label = null
var _role_lbl: Label = null
var _body_lbl: Label = null
var _progress_lbl: Label = null
var _next_btn: Button = null
var _skip_btn: Button = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 95
	_build_ui()


func _build_ui() -> void:
	var scrim: ColorRect = ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.02, 0.015, 0.04, 0.90)
	add_child(scrim)

	var top_bar: ColorRect = ColorRect.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_bottom = 38.0
	top_bar.color = Color(0.01, 0.01, 0.02, 0.98)
	add_child(top_bar)

	var bot_bar: ColorRect = ColorRect.new()
	bot_bar.anchor_left = 0.0
	bot_bar.anchor_right = 1.0
	bot_bar.anchor_top = 1.0
	bot_bar.anchor_bottom = 1.0
	bot_bar.offset_top = -38.0
	bot_bar.color = Color(0.01, 0.01, 0.02, 0.98)
	add_child(bot_bar)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(880, 588)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.05, 0.10, 0.97)
	sb.border_width_left = 2
	sb.border_width_top = 3
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.border_color = Color(0.96, 0.78, 0.30, 0.88)
	sb.corner_radius_top_left = 14
	sb.corner_radius_top_right = 14
	sb.corner_radius_bottom_left = 14
	sb.corner_radius_bottom_right = 14
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", sb)
	center.add_child(card)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	_chapter_lbl = Label.new()
	_chapter_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_chapter_lbl.add_theme_font_size_override("font_size", 21)
	_chapter_lbl.add_theme_color_override("font_color", Color(1.0, 0.90, 0.50, 1.0))
	vbox.add_child(_chapter_lbl)

	# High-detail widescreen 3D SubViewport cinema frame
	var art_frame: PanelContainer = PanelContainer.new()
	art_frame.custom_minimum_size = Vector2(0, 312)
	var art_sb: StyleBoxFlat = StyleBoxFlat.new()
	art_sb.bg_color = Color(0.02, 0.02, 0.05, 1.0)
	art_sb.border_width_left = 2
	art_sb.border_width_top = 2
	art_sb.border_width_right = 2
	art_sb.border_width_bottom = 2
	art_sb.border_color = Color(0.46, 0.76, 1.0, 0.55)
	art_sb.corner_radius_top_left = 8
	art_sb.corner_radius_top_right = 8
	art_sb.corner_radius_bottom_left = 8
	art_sb.corner_radius_bottom_right = 8
	art_frame.add_theme_stylebox_override("panel", art_sb)
	vbox.add_child(art_frame)

	var vp_container: SubViewportContainer = SubViewportContainer.new()
	vp_container.process_mode = Node.PROCESS_MODE_ALWAYS
	vp_container.stretch = true
	vp_container.custom_minimum_size = Vector2(832, 306)
	art_frame.add_child(vp_container)

	_sub_vp = SubViewport.new()
	_sub_vp.process_mode = Node.PROCESS_MODE_ALWAYS
	_sub_vp.own_world_3d = true
	_sub_vp.handle_input_locally = false
	if GameState.is_mobile_platform():
		_sub_vp.msaa_3d = SubViewport.MSAA_DISABLED
		_sub_vp.screen_space_aa = SubViewport.SCREEN_SPACE_AA_DISABLED
		_sub_vp.use_hdr_2d = false
	else:
		_sub_vp.msaa_3d = SubViewport.MSAA_2X
		_sub_vp.screen_space_aa = SubViewport.SCREEN_SPACE_AA_FXAA
	_sub_vp.size = Vector2i(832, 306)
	_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp_container.add_child(_sub_vp)

	_scene_3d = BossSlay3DScene.new()
	_sub_vp.add_child(_scene_3d)

	# Video timeline bar
	_timeline_bar = ProgressBar.new()
	_timeline_bar.min_value = 0.0
	_timeline_bar.max_value = BossSlay3DScene.VIDEO_DURATION
	_timeline_bar.value = 0.0
	_timeline_bar.show_percentage = false
	_timeline_bar.custom_minimum_size = Vector2(0, 6)
	vbox.add_child(_timeline_bar)

	# Video player controls strip
	var ctrl_row: HBoxContainer = HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 10)
	vbox.add_child(ctrl_row)

	_play_pause_btn = Button.new()
	_play_pause_btn.text = "⏸ Pause"
	_play_pause_btn.custom_minimum_size = Vector2(92, 28)
	_play_pause_btn.focus_mode = Control.FOCUS_NONE
	_play_pause_btn.pressed.connect(_on_toggle_video_pause)
	ctrl_row.add_child(_play_pause_btn)

	_replay_btn = Button.new()
	_replay_btn.text = "↺ Replay Kill"
	_replay_btn.custom_minimum_size = Vector2(114, 28)
	_replay_btn.focus_mode = Control.FOCUS_NONE
	_replay_btn.pressed.connect(_on_replay_video)
	ctrl_row.add_child(_replay_btn)

	_shot_lbl = Label.new()
	_shot_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shot_lbl.add_theme_font_size_override("font_size", 12)
	_shot_lbl.add_theme_color_override("font_color", Color(0.88, 0.90, 0.98, 0.92))
	ctrl_row.add_child(_shot_lbl)

	_time_lbl = Label.new()
	_time_lbl.add_theme_font_size_override("font_size", 12)
	_time_lbl.add_theme_color_override("font_color", Color(0.74, 0.82, 0.96, 0.88))
	ctrl_row.add_child(_time_lbl)

	# Speaker row
	var sp_row: HBoxContainer = HBoxContainer.new()
	sp_row.add_theme_constant_override("separation", 12)
	vbox.add_child(sp_row)

	_speaker_lbl = Label.new()
	_speaker_lbl.add_theme_font_size_override("font_size", 17)
	_speaker_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.46, 1.0))
	sp_row.add_child(_speaker_lbl)

	_role_lbl = Label.new()
	_role_lbl.add_theme_font_size_override("font_size", 13)
	_role_lbl.add_theme_color_override("font_color", Color(0.70, 0.78, 0.92, 0.88))
	sp_row.add_child(_role_lbl)

	# Dialogue body
	_body_lbl = Label.new()
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.custom_minimum_size = Vector2(0, 66)
	_body_lbl.add_theme_font_size_override("font_size", 15)
	_body_lbl.add_theme_color_override("font_color", Color(0.95, 0.95, 0.98, 1.0))
	vbox.add_child(_body_lbl)

	# Footer controls
	var foot: HBoxContainer = HBoxContainer.new()
	foot.add_theme_constant_override("separation", 12)
	vbox.add_child(foot)

	_progress_lbl = Label.new()
	_progress_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_lbl.add_theme_font_size_override("font_size", 12)
	_progress_lbl.add_theme_color_override("font_color", Color(0.74, 0.80, 0.92, 0.82))
	foot.add_child(_progress_lbl)

	_skip_btn = Button.new()
	_skip_btn.text = "Skip Cutscene"
	_skip_btn.custom_minimum_size = Vector2(128, 36)
	_skip_btn.focus_mode = Control.FOCUS_NONE
	_skip_btn.pressed.connect(_finish_cutscene)
	foot.add_child(_skip_btn)

	_next_btn = Button.new()
	_next_btn.text = "Continue ▶"
	_next_btn.custom_minimum_size = Vector2(150, 36)
	_next_btn.focus_mode = Control.FOCUS_NONE
	_next_btn.pressed.connect(_on_next_pressed)
	foot.add_child(_next_btn)


func play_cutscene(data: Dictionary) -> void:
	_slides = data.get("slides", [])
	if _slides.is_empty():
		cutscene_finished.emit()
		return
	_slide_idx = 0
	_chapter_title = str(data.get("chapter_title", "BOSS VANQUISHED"))
	_accent_col = data.get("color", Color(0.48, 0.92, 1.0, 1.0))
	GameState.mark_story_chapter_seen(str(data.get("chapter_id", "")))

	if _sub_vp:
		_sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if _scene_3d:
		_scene_3d.configure(str(data.get("boss_id", "boss_warden")), _accent_col)
	if _play_pause_btn:
		_play_pause_btn.text = "⏸ Pause"

	_was_paused = get_tree().paused
	_prev_mouse_mode = Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	visible = true
	_show_slide(0)


func _on_toggle_video_pause() -> void:
	if _scene_3d == null:
		return
	SoundManager.play_sfx("ui_click", 0.60, 1.02, 0.03)
	if _scene_3d.finished:
		_scene_3d.restart()
		_play_pause_btn.text = "⏸ Pause"
		return
	_scene_3d.playing = not _scene_3d.playing
	_play_pause_btn.text = "⏸ Pause" if _scene_3d.playing else "▶ Play"


func _on_replay_video() -> void:
	if _scene_3d == null:
		return
	SoundManager.play_sfx("ui_click", 0.62, 1.08, 0.03)
	_scene_3d.restart()
	_play_pause_btn.text = "⏸ Pause"


func _show_slide(idx: int) -> void:
	_slide_idx = idx
	var slide: Dictionary = _slides[idx]
	var col: Color = slide.get("accent", _accent_col)
	_chapter_lbl.text = _chapter_title
	_chapter_lbl.add_theme_color_override("font_color", _accent_col.lerp(Color.WHITE, 0.35))
	_speaker_lbl.text = str(slide.get("speaker", ""))
	_speaker_lbl.add_theme_color_override("font_color", col.lerp(Color.WHITE, 0.25))
	_role_lbl.text = "— " + str(slide.get("role", ""))
	_full_text = str(slide.get("text", ""))
	_shown_chars = 0.0
	_body_lbl.text = ""
	_progress_lbl.text = "Line %d / %d   |   SPACE / ENTER to continue" % [idx + 1, _slides.size()]
	_next_btn.text = "Finish ▶" if (idx >= _slides.size() - 1) else "Continue ▶"


func _process(delta: float) -> void:
	if not visible:
		return
	if _shown_chars < float(_full_text.length()):
		_shown_chars = minf(float(_full_text.length()), _shown_chars + delta * 76.0)
		_body_lbl.text = _full_text.left(int(_shown_chars))
	if _scene_3d:
		var cur_s: int = int(_scene_3d.t)
		var tot_s: int = int(BossSlay3DScene.VIDEO_DURATION)
		_time_lbl.text = "00:%02d / 00:%02d" % [cur_s, tot_s]
		_shot_lbl.text = _scene_3d.get_shot_label()
		if _timeline_bar:
			_timeline_bar.value = _scene_3d.t
		if _scene_3d.finished and _play_pause_btn.text != "▶ Play":
			_play_pause_btn.text = "▶ Play"


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: Key = (event as InputEventKey).keycode
		if kc == KEY_SPACE or kc == KEY_ENTER or kc == KEY_KP_ENTER:
			get_viewport().set_input_as_handled()
			_on_next_pressed()
		elif kc == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_finish_cutscene()


func _on_next_pressed() -> void:
	SoundManager.play_sfx("ui_click", 0.65, 1.06, 0.03)
	if _shown_chars < float(_full_text.length()) - 1.0:
		_shown_chars = float(_full_text.length())
		_body_lbl.text = _full_text
		return
	if _slide_idx + 1 < _slides.size():
		_show_slide(_slide_idx + 1)
	else:
		_finish_cutscene()


func _finish_cutscene() -> void:
	visible = false
	if _sub_vp:
		_sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	get_tree().paused = _was_paused
	Input.mouse_mode = _prev_mouse_mode
	cutscene_finished.emit()
