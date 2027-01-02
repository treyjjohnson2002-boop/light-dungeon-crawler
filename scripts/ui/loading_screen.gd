class_name LoadingScreen
extends Control
## Atmospheric animated dungeon loading screen shown while prewarming procedural
## textures/shaders and loading the main dungeon scene asynchronously.

const TARGET_SCENE_PATH: String = "res://scenes/main.tscn"

const DUNGEON_TIPS: Array = [
	"Tip: Press V (or tap 1ST/ISO) anytime to toggle between First-Person and Isometric cameras.",
	"Tip: Every level-up offers specialized upgrades — mix offense, defense, speed, and elemental spells!",
	"Tip: Destroy Spider Nests and Cultist Obelisks quickly to stop enemy reinforcements.",
	"Tip: Open sealed side doors (E) in Ruins and Fortress rooms to uncover hidden chambers and loot.",
	"Tip: Visit Bram the Peddler beside the North Gate after clearing a room to buy gear and sell extras.",
	"Tip: Hold LMB with a Bow to draw heavier, faster, higher-damage arrows — RMB always fires your Volley!",
	"Tip: Equip a Spell Ring with melee for RMB Spells, or with a Bow to blend a dual-element visual mixture & bonus DMG.",
	"Tip: Hold cast to charge spells like a bow — tap for cheap quick bolts or hold to channel more Mana for heavier hits (M = Mana Potion).",
	"Tip: Hold Shift to Sprint, or double-tap Shift to Dash with brief invulnerability frames to dodge boss attacks.",
]

var _emblem_ctrl: Control = null
var _title_label: Label = null
var _diff_badge: Label = null
var _status_label: Label = null
var _pct_label: Label = null
var _tip_label: Label = null
var _progress_fill: ColorRect = null
var _progress_track: Control = null

var _stage: int = 0
var _display_progress: float = 0.04
var _target_progress: float = 0.12
var _time: float = 0.0
var _tip_index: int = 0
var _tip_timer: float = 0.0
var _scene_requested: bool = false
var _transitioning: bool = false
var _frame_gate: int = 0


func _ready() -> void:
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tip_index = randi() % DUNGEON_TIPS.size()
	_build_ui()


func _build_ui() -> void:
	# Deep cavern obsidian backdrop
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.035, 0.038, 0.062, 1.0)
	add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(540, 0)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.06, 0.065, 0.105, 0.92)
	card_style.border_width_left = 2
	card_style.border_width_top = 2
	card_style.border_width_right = 2
	card_style.border_width_bottom = 2
	card_style.border_color = Color(0.88, 0.70, 0.30, 0.78)
	card_style.corner_radius_top_left = 14
	card_style.corner_radius_top_right = 14
	card_style.corner_radius_bottom_right = 14
	card_style.corner_radius_bottom_left = 14
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	card_style.shadow_size = 18
	card_style.content_margin_left = 28
	card_style.content_margin_right = 28
	card_style.content_margin_top = 24
	card_style.content_margin_bottom = 24
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	card.add_child(vbox)

	# Spacer for the animated rune sigil rendered above card center
	var sigil_spacer := Control.new()
	sigil_spacer.custom_minimum_size = Vector2(0, 76)
	vbox.add_child(sigil_spacer)

	_title_label = Label.new()
	_title_label.text = "ENTERING PROVING GROUNDS" if GameState.training_grounds_active else "DESCENDING INTO THE DUNGEON"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.add_theme_color_override("font_color", Color(1.0, 0.90, 0.62, 1.0))
	vbox.add_child(_title_label)

	var diff_info: Dictionary = GameState.get_difficulty_info()
	var d_info: Dictionary = GameState.get_selected_dungeon_def()
	var diff_col: Color = diff_info.get("color", Color(0.55, 0.92, 1.0, 1.0))
	_diff_badge = Label.new()
	if GameState.training_grounds_active:
		_diff_badge.text = "Weapon & Element Testing Yard   •   Free Loadout Swapping"
	else:
		_diff_badge.text = "%s (%d Rooms)   •   %s Difficulty" % [str(d_info.get("name", "Whispering Depths")), int(d_info.get("rooms", 13)), str(diff_info.get("name", "Adventurer"))]
	_diff_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_diff_badge.add_theme_font_size_override("font_size", 13)
	_diff_badge.add_theme_color_override("font_color", diff_col.lerp(Color.WHITE, 0.25))
	vbox.add_child(_diff_badge)

	# Progress track with inner golden fill bar
	var track_panel := PanelContainer.new()
	track_panel.custom_minimum_size = Vector2(460, 18)
	var track_style := StyleBoxFlat.new()
	track_style.bg_color = Color(0.03, 0.035, 0.06, 0.95)
	track_style.border_width_left = 1
	track_style.border_width_top = 1
	track_style.border_width_right = 1
	track_style.border_width_bottom = 1
	track_style.border_color = Color(0.92, 0.74, 0.32, 0.65)
	track_style.corner_radius_top_left = 9
	track_style.corner_radius_top_right = 9
	track_style.corner_radius_bottom_right = 9
	track_style.corner_radius_bottom_left = 9
	track_style.content_margin_left = 2
	track_style.content_margin_right = 2
	track_style.content_margin_top = 2
	track_style.content_margin_bottom = 2
	track_panel.add_theme_stylebox_override("panel", track_style)
	vbox.add_child(track_panel)

	_progress_track = Control.new()
	_progress_track.custom_minimum_size = Vector2(0, 12)
	_progress_track.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_track.clip_contents = true
	track_panel.add_child(_progress_track)

	_progress_fill = ColorRect.new()
	_progress_fill.color = Color(0.96, 0.76, 0.26, 1.0)
	_progress_fill.anchor_top = 0.0
	_progress_fill.anchor_bottom = 1.0
	_progress_fill.anchor_left = 0.0
	_progress_fill.anchor_right = 0.06
	_progress_track.add_child(_progress_fill)

	var status_row := HBoxContainer.new()
	vbox.add_child(status_row)

	_status_label = Label.new()
	_status_label.text = "Preparing cavern stone..."
	_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_label.add_theme_font_size_override("font_size", 13)
	_status_label.add_theme_color_override("font_color", Color(0.84, 0.82, 0.76, 1.0))
	status_row.add_child(_status_label)

	_pct_label = Label.new()
	_pct_label.text = "5%"
	_pct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pct_label.add_theme_font_size_override("font_size", 13)
	_pct_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.48, 1.0))
	status_row.add_child(_pct_label)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0, 1)
	divider.color = Color(0.88, 0.70, 0.30, 0.28)
	vbox.add_child(divider)

	_tip_label = Label.new()
	_tip_label.text = str(DUNGEON_TIPS[_tip_index])
	_tip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tip_label.add_theme_font_size_override("font_size", 12)
	_tip_label.add_theme_color_override("font_color", Color(0.72, 0.78, 0.88, 0.92))
	vbox.add_child(_tip_label)

	# Fullscreen custom-drawn animated rune emblem overlay (drawn crisp above card)
	_emblem_ctrl = _LoadingCanvas.new()
	_emblem_ctrl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_emblem_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_emblem_ctrl.set("sigil_anchor", sigil_spacer)
	add_child(_emblem_ctrl)


func _process(delta: float) -> void:
	_time += delta
	_tip_timer += delta
	if _tip_timer >= 3.2:
		_tip_timer = 0.0
		_tip_index = (_tip_index + 1) % DUNGEON_TIPS.size()
		if _tip_label:
			_tip_label.text = str(DUNGEON_TIPS[_tip_index])

	if _emblem_ctrl:
		_emblem_ctrl.set("anim_time", _time)
		_emblem_ctrl.queue_redraw()

	# Smoothly advance visual bar
	_display_progress = move_toward(_display_progress, _target_progress, maxf(0.45, (_target_progress - _display_progress) * 5.0) * delta)
	if _progress_fill:
		_progress_fill.anchor_right = clampf(_display_progress, 0.04, 1.0)
	if _pct_label:
		_pct_label.text = "%d%%" % int(round(_display_progress * 100.0))

	if _transitioning:
		return

	# Yield 1 frame between heavy prewarm steps so the loading UI paints & animates smoothly
	_frame_gate += 1
	if _frame_gate < 2:
		return
	_frame_gate = 0

	match _stage:
		0:
			_status_label.text = "Carving cavern stone floors..."
			_target_progress = 0.24
			_stage = 1
		1:
			DungeonTextures.prewarm_surface("floor", "cave")
			_status_label.text = "Sculpting dungeon walls & relief..."
			_target_progress = 0.44
			_stage = 2
		2:
			DungeonTextures.prewarm_surface("wall", "cave")
			_status_label.text = "Painting vaulted ceiling chambers..."
			_target_progress = 0.64
			_stage = 3
		3:
			DungeonTextures.prewarm_surface("ceiling", "cave")
			_status_label.text = "Awakening guardians & kindling braziers..."
			_target_progress = 0.78
			if not _scene_requested:
				_scene_requested = true
				var req_err: Error = ResourceLoader.load_threaded_request(TARGET_SCENE_PATH)
				if req_err != OK:
					_transitioning = true
					get_tree().change_scene_to_file(TARGET_SCENE_PATH)
					return
			_stage = 4
		4:
			var prog: Array = []
			var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(TARGET_SCENE_PATH, prog)
			if not prog.is_empty():
				_target_progress = maxf(_target_progress, 0.78 + float(prog[0]) * 0.20)
			if status == ResourceLoader.THREAD_LOAD_LOADED:
				_target_progress = 1.0
				_display_progress = 1.0
				if _progress_fill:
					_progress_fill.anchor_right = 1.0
				if _pct_label:
					_pct_label.text = "100%"
				_status_label.text = "Unsealing the Whispering Mouth..."
				_transitioning = true
				var packed: PackedScene = ResourceLoader.load_threaded_get(TARGET_SCENE_PATH) as PackedScene
				if packed != null:
					get_tree().change_scene_to_packed(packed)
				else:
					get_tree().change_scene_to_file(TARGET_SCENE_PATH)
			elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				_transitioning = true
				get_tree().change_scene_to_file(TARGET_SCENE_PATH)


class _LoadingCanvas extends Control:
	var anim_time: float = 0.0
	var sigil_anchor: Control = null

	func _draw() -> void:
		var sz: Vector2 = size
		var center: Vector2 = sz * 0.5
		if sigil_anchor != null and is_instance_valid(sigil_anchor):
			var r: Rect2 = sigil_anchor.get_global_rect()
			center = r.position + r.size * 0.5

		# Soft warm ambient torch glow behind the card
		var pulse: float = 0.5 + 0.5 * sin(anim_time * 3.0)
		draw_circle(sz * 0.5, minf(sz.x, sz.y) * 0.46, Color(0.95, 0.58, 0.16, 0.055 + pulse * 0.025))
		draw_circle(center, 66.0, Color(0.98, 0.72, 0.24, 0.10 + pulse * 0.05))

		# Rotating dual arcane rune rings
		var r_outer: float = 31.0
		var r_inner: float = 21.0
		draw_arc(center, r_outer, anim_time * 1.4, anim_time * 1.4 + TAU * 0.72, 32, Color(1.0, 0.82, 0.36, 0.92), 2.6, true)
		draw_arc(center, r_inner, -anim_time * 2.1, -anim_time * 2.1 + TAU * 0.65, 28, Color(0.42, 0.90, 1.0, 0.85), 2.0, true)

		# Orbiting rune sparks
		for i in range(4):
			var ang: float = anim_time * 1.8 + (TAU * 0.25) * float(i)
			var p: Vector2 = center + Vector2(cos(ang), sin(ang)) * (r_outer + 5.0)
			draw_circle(p, 2.8, Color(1.0, 0.90, 0.52, 0.75 + pulse * 0.25))

		# Center glowing diamond crystal
		var d: float = 9.0 + pulse * 2.0
		var pts := PackedVector2Array([
			center + Vector2(0.0, -d),
			center + Vector2(d * 0.72, 0.0),
			center + Vector2(0.0, d),
			center + Vector2(-d * 0.72, 0.0),
		])
		draw_colored_polygon(pts, Color(1.0, 0.84, 0.38, 0.95))
