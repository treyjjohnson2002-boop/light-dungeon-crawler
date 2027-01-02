class_name TitleScreen
extends Control
## Real 3D Cinematic Title Screen:
## Plays a detailed, non-looping 3D intro of the four Boss Sovereigns destroying
## the Castle of Elderguard and raising their four elemental Fortresses, then
## stays permanently on the final ruined-castle + raised-fortresses panorama.

var _time: float = 0.0
var _starting: bool = false
var _intro_scene: TitleIntro3DScene = null
var _start_btn: Button = null
var _start_style: StyleBoxFlat = null
var _title_lbl: Label = null
var _prompt_lbl: Label = null
var _caption_lbl: Label = null
var _replay_btn: Button = null
var _fade_rect: ColorRect = null


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	GameState.clear_mobile_inputs()
	SoundManager.set_ambient_theme("menu_cave", false)

	# Fullscreen live 3D SubViewport rendering the detailed non-looping intro cinematic
	var vp_container: SubViewportContainer = SubViewportContainer.new()
	vp_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp_container.stretch = true
	vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vp_container)

	var vp: SubViewport = SubViewport.new()
	vp.own_world_3d = true
	vp.handle_input_locally = false
	if GameState.is_mobile_platform():
		vp.msaa_3d = SubViewport.MSAA_DISABLED
		vp.screen_space_aa = SubViewport.SCREEN_SPACE_AA_DISABLED
		vp.use_hdr_2d = false
	else:
		vp.msaa_3d = SubViewport.MSAA_2X
		vp.screen_space_aa = SubViewport.SCREEN_SPACE_AA_FXAA
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp_container.add_child(vp)

	_intro_scene = TitleIntro3DScene.new()
	vp.add_child(_intro_scene)

	# Subtle cinematic top & bottom letterbox vignette framing the 3D vista
	var top_bar: ColorRect = ColorRect.new()
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_bottom = 32.0
	top_bar.color = Color(0.01, 0.01, 0.02, 0.84)
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_bar)

	var bot_bar: ColorRect = ColorRect.new()
	bot_bar.anchor_left = 0.0
	bot_bar.anchor_right = 1.0
	bot_bar.anchor_top = 1.0
	bot_bar.anchor_bottom = 1.0
	bot_bar.offset_top = -34.0
	bot_bar.color = Color(0.01, 0.01, 0.02, 0.86)
	bot_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bot_bar)

	# Top Title Crest (kept high so the 3D castle & rising fortresses stay completely unobstructed!)
	var top_stack: VBoxContainer = VBoxContainer.new()
	top_stack.anchor_left = 0.0
	top_stack.anchor_right = 1.0
	top_stack.anchor_top = 0.0
	top_stack.anchor_bottom = 0.0
	top_stack.offset_top = 42.0
	top_stack.offset_bottom = 160.0
	top_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	top_stack.add_theme_constant_override("separation", 4)
	top_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_stack)

	var subtitle_top: Label = Label.new()
	subtitle_top.text = "FALL OF ELDERGUARD  •  RISE OF THE FOUR FORTRESSES"
	subtitle_top.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle_top.add_theme_font_size_override("font_size", 13)
	subtitle_top.add_theme_color_override("font_color", Color(1.0, 0.88, 0.58, 0.96))
	subtitle_top.add_theme_color_override("font_shadow_color", Color(0.02, 0.02, 0.05, 0.95))
	subtitle_top.add_theme_constant_override("shadow_offset_y", 2)
	top_stack.add_child(subtitle_top)

	_title_lbl = Label.new()
	_title_lbl.text = "TINY DUNGEON"
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_font_size_override("font_size", 64)
	_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.93, 0.62, 1.0))
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.14, 0.06, 0.20, 1.0))
	_title_lbl.add_theme_constant_override("outline_size", 9)
	_title_lbl.add_theme_color_override("font_shadow_color", Color(0.04, 0.02, 0.08, 0.95))
	_title_lbl.add_theme_constant_override("shadow_offset_x", 4)
	_title_lbl.add_theme_constant_override("shadow_offset_y", 6)
	top_stack.add_child(_title_lbl)

	# Bottom CTA stack (keeps middle of the 3D viewport wide open!)
	var bot_stack: VBoxContainer = VBoxContainer.new()
	bot_stack.anchor_left = 0.0
	bot_stack.anchor_right = 1.0
	bot_stack.anchor_top = 1.0
	bot_stack.anchor_bottom = 1.0
	bot_stack.offset_top = -152.0
	bot_stack.offset_bottom = -44.0
	bot_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	bot_stack.add_theme_constant_override("separation", 8)
	add_child(bot_stack)

	var btn_center: CenterContainer = CenterContainer.new()
	bot_stack.add_child(btn_center)

	_start_btn = Button.new()
	_start_btn.text = "PUSH TO START"
	_start_btn.custom_minimum_size = Vector2(300, 62)
	_start_btn.focus_mode = Control.FOCUS_NONE
	_start_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_start_btn.add_theme_font_size_override("font_size", 24)
	_start_btn.add_theme_color_override("font_color", Color(1.0, 0.97, 0.84, 1.0))
	_start_btn.add_theme_color_override("font_outline_color", Color(0.24, 0.10, 0.04, 1.0))
	_start_btn.add_theme_constant_override("outline_size", 4)

	_start_style = StyleBoxFlat.new()
	_start_style.bg_color = Color(0.62, 0.30, 0.08, 0.94)
	_start_style.border_width_left = 3
	_start_style.border_width_top = 3
	_start_style.border_width_right = 3
	_start_style.border_width_bottom = 3
	_start_style.border_color = Color(1.0, 0.88, 0.42, 0.98)
	_start_style.corner_radius_top_left = 14
	_start_style.corner_radius_top_right = 14
	_start_style.corner_radius_bottom_left = 14
	_start_style.corner_radius_bottom_right = 14
	_start_style.shadow_color = Color(1.0, 0.56, 0.16, 0.52)
	_start_style.shadow_size = 18
	_start_style.shadow_offset = Vector2(0, 4)

	var hover_sb: StyleBoxFlat = _start_style.duplicate()
	hover_sb.bg_color = Color(0.80, 0.42, 0.12, 1.0)
	hover_sb.border_color = Color(1.0, 0.97, 0.72, 1.0)
	hover_sb.shadow_size = 26

	_start_btn.add_theme_stylebox_override("normal", _start_style)
	_start_btn.add_theme_stylebox_override("hover", hover_sb)
	_start_btn.add_theme_stylebox_override("pressed", hover_sb)
	_start_btn.pressed.connect(_on_start_pressed)
	btn_center.add_child(_start_btn)

	_prompt_lbl = Label.new()
	_prompt_lbl.text = "Click PUSH TO START or press ENTER / SPACE"
	_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_lbl.add_theme_font_size_override("font_size", 13)
	_prompt_lbl.add_theme_color_override("font_color", Color(0.90, 0.92, 0.98, 0.88))
	_prompt_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.90))
	_prompt_lbl.add_theme_constant_override("shadow_offset_y", 1)
	bot_stack.add_child(_prompt_lbl)

	# Bottom cinematic act caption
	_caption_lbl = Label.new()
	_caption_lbl.anchor_left = 0.0
	_caption_lbl.anchor_right = 1.0
	_caption_lbl.anchor_top = 1.0
	_caption_lbl.anchor_bottom = 1.0
	_caption_lbl.offset_top = -28.0
	_caption_lbl.offset_bottom = -6.0
	_caption_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_lbl.add_theme_font_size_override("font_size", 12)
	_caption_lbl.add_theme_color_override("font_color", Color(0.94, 0.86, 0.70, 0.92))
	add_child(_caption_lbl)

	# Subtle optional Replay Intro button (visible once intro settles on the fortresses!)
	_replay_btn = Button.new()
	_replay_btn.text = "↺ Replay Intro"
	_replay_btn.anchor_left = 1.0
	_replay_btn.anchor_right = 1.0
	_replay_btn.anchor_top = 1.0
	_replay_btn.anchor_bottom = 1.0
	_replay_btn.offset_left = -132.0
	_replay_btn.offset_right = -12.0
	_replay_btn.offset_top = -31.0
	_replay_btn.offset_bottom = -4.0
	_replay_btn.focus_mode = Control.FOCUS_NONE
	_replay_btn.visible = false
	_replay_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click", 0.65, 1.02, 0.03)
		if _intro_scene:
			_intro_scene.restart_intro()
		_replay_btn.visible = false
	)
	add_child(_replay_btn)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.02, 0.015, 0.04, 1.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)
	var tw: Tween = create_tween()
	tw.tween_property(_fade_rect, "color:a", 0.0, 0.55)


func _process(delta: float) -> void:
	_time += delta
	var pulse: float = 0.5 + 0.5 * sin(_time * 3.0)
	if _start_style:
		_start_style.shadow_size = int(round(lerpf(14.0, 26.0, pulse)))
		_start_style.border_color = Color(1.0, lerpf(0.76, 0.96, pulse), lerpf(0.32, 0.64, pulse), 1.0)
	if _start_btn:
		_start_btn.pivot_offset = _start_btn.size * 0.5
		var s: float = lerpf(1.0, 1.035, pulse)
		_start_btn.scale = Vector2(s, s)
	if _prompt_lbl:
		_prompt_lbl.modulate.a = lerpf(0.50, 0.96, pulse)
	if _intro_scene:
		if _caption_lbl:
			_caption_lbl.text = _intro_scene.get_caption()
		if _replay_btn and _intro_scene.finished and not _replay_btn.visible:
			_replay_btn.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if _starting:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kc: Key = (event as InputEventKey).keycode
		if kc == KEY_ENTER or kc == KEY_KP_ENTER or kc == KEY_SPACE:
			_on_start_pressed()


func _on_start_pressed() -> void:
	if _starting:
		return
	_starting = true
	SoundManager.play_sfx("room_clear", 0.85, 1.08, 0.02)
	var tw: Tween = create_tween()
	tw.tween_property(_fade_rect, "color:a", 1.0, 0.35)
	tw.tween_callback(func() -> void:
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
