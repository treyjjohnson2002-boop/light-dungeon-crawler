class_name MobileTouchControls
extends Control
## Ergonomic landscape iPhone/mobile touch overlay:
## - Left floating virtual thumbstick for 360° analog movement
## - Right-side drag-to-look (1st-Person) / drag-to-aim (Isometric)
## - Hold & drag ATK / SPELL to continuously auto-attack while steering the camera
## - Contextual Interact button (Doors, Merchants, Boss Chests)
## - Top-right direct-touch utility buttons (BAG / Inventory, ISO/1ST Camera, PAUSE)

signal inventory_requested
signal camera_toggle_requested
signal pause_requested

const JOY_RADIUS: float = 84.0
const JOY_KNOB_RADIUS: float = 34.0
const JOY_MAX_TRAVEL: float = 68.0
const JOY_DEADZONE: float = 0.12
const AIM_DRAG_THRESHOLD: float = 14.0
const AIM_DRAG_MAX: float = 76.0
const MAX_LOOK_STEP_JUMP: float = 85.0
const MAX_LOOK_STEP_CLAMP: float = 48.0

# Use explicit active booleans (never -1 sentinels) because iOS Safari Touch.identifier can be negative
var _joy_default_center: Vector2 = Vector2(140.0, 560.0)
var _joy_center: Vector2 = Vector2(140.0, 560.0)
var _joy_knob_offset: Vector2 = Vector2.ZERO
var _joy_active: bool = false
var _joy_touch_id: int = 0
var _joy_prev_pos: Vector2 = Vector2.ZERO

var _look_active: bool = false
var _look_touch_id: int = 0
var _look_origin: Vector2 = Vector2.ZERO
var _look_current: Vector2 = Vector2.ZERO
var _look_prev_pos: Vector2 = Vector2.ZERO
var _has_seen_screen_touch: bool = false

# Circular combat action buttons (bottom-right + contextual center)
var _buttons: Dictionary = {}
var _btn_active: Dictionary = {}    # button_id -> bool
var _btn_touch_ids: Dictionary = {} # button_id -> int finger id
var _btn_drag_vec: Dictionary = {}  # button_id -> Vector2 normalized aim offset
var _btn_prev_pos: Dictionary = {}  # button_id -> Vector2 last finger position

# Top-right rectangular pill buttons (BAG, CAM, PAUSE) — drawn & hit-tested directly for 100% reliability
var _pill_rects: Dictionary = {}    # pill_id -> Rect2
var _pill_pressed_id: String = ""
var _pill_touch_active: bool = false
var _pill_touch_id: int = 0

var _interact_active: bool = false
var _interact_label: String = "OPEN"
var _interact_release_frames: int = 0
var _pulse_time: float = 0.0

# Cached player telemetry for button visuals
var _weapon_short: String = "SWD"
var _ranged_short: String = "SPELL"
var _spell_color: Color = Color(0.42, 0.84, 1.0, 1.0)
var _bow_draw_ratio: float = 0.0
var _ranged_ready_ratio: float = 1.0
var _can_dash: bool = true
var _can_jump: bool = true
var _potion_count: int = 0
var _bag_count: int = 0
var _bag_max_slots: int = 12
var _can_cast: bool = false
var _spell_cost_primary: int = 8
var _spell_cost_burst: int = 14
var _spell_min_primary: int = 4
var _spell_min_burst: int = 7
var _can_afford_primary: bool = true
var _can_afford_burst: bool = true
var _spell_charging: bool = false
var _spell_charge_ratio: float = 0.0
var _spell_charge_is_burst: bool = false
var _spell_charge_focus: String = ""
var _has_bow_ring: bool = false
var _bow_ring_color: Color = Color(0.96, 0.64, 0.32, 1.0)
var _modal_blocked: bool = false
var _last_vp_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	name = "MobileTouchControls"
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rebuild_layout()
	resized.connect(_rebuild_layout)
	var vp: Viewport = get_viewport()
	if vp:
		vp.size_changed.connect(_rebuild_layout)


func _exit_tree() -> void:
	reset_touches()


func set_modal_blocked(blocked: bool) -> void:
	if _modal_blocked != blocked:
		_modal_blocked = blocked
		if _modal_blocked:
			reset_touches()
		queue_redraw()


func update_status_summary(bag_count: int, max_slots: int, potions: int) -> void:
	_bag_count = bag_count
	_bag_max_slots = max_slots
	_potion_count = potions
	queue_redraw()


func reset_touches() -> void:
	_joy_active = false
	_joy_touch_id = 0
	_joy_knob_offset = Vector2.ZERO
	_joy_center = _joy_default_center
	_joy_prev_pos = Vector2.ZERO
	_look_active = false
	_look_touch_id = 0
	_look_origin = Vector2.ZERO
	_look_current = Vector2.ZERO
	_look_prev_pos = Vector2.ZERO
	_pill_touch_active = false
	_pill_touch_id = 0
	_pill_pressed_id = ""
	for key in _btn_active.keys():
		_btn_active[key] = false
		_btn_touch_ids[key] = 0
		_btn_drag_vec[key] = Vector2.ZERO
		_btn_prev_pos[key] = Vector2.ZERO
	if _interact_release_frames > 0:
		_interact_release_frames = 0
		Input.action_release("interact")
	GameState.clear_mobile_inputs()
	queue_redraw()


func _get_canvas_size() -> Vector2:
	var vp_size: Vector2 = get_viewport_rect().size
	if vp_size.x < 10.0 or vp_size.y < 10.0:
		vp_size = size
	if vp_size.x < 10.0 or vp_size.y < 10.0:
		vp_size = Vector2(1280.0, 720.0)
	return vp_size


func _rebuild_layout() -> void:
	var vp_size: Vector2 = _get_canvas_size()
	_last_vp_size = vp_size
	position = Vector2.ZERO
	size = vp_size

	var insets: Dictionary = GameState.get_safe_area_insets(vp_size)
	var pad_l: float = maxf(22.0, float(insets["left"]) + 14.0)
	var pad_r: float = maxf(22.0, float(insets["right"]) + 14.0)
	var pad_t: float = maxf(14.0, float(insets["top"]) + 10.0)
	var pad_b: float = maxf(22.0, float(insets["bottom"]) + 14.0)

	# Top-right utility pills: [ BAG 0/12 ] [ ISO ] [ || PAUSE ]
	var pill_h: float = 46.0
	var gap: float = 10.0
	var pause_w: float = 96.0
	var cam_w: float = 76.0
	var bag_w: float = 114.0

	var pause_x: float = vp_size.x - pad_r - pause_w
	var cam_x: float = pause_x - gap - cam_w
	var bag_x: float = cam_x - gap - bag_w

	_pill_rects = {
		"bag": Rect2(Vector2(bag_x, pad_t), Vector2(bag_w, pill_h)),
		"cam": Rect2(Vector2(cam_x, pad_t), Vector2(cam_w, pill_h)),
		"pause": Rect2(Vector2(pause_x, pad_t), Vector2(pause_w, pill_h)),
	}

	_joy_default_center = Vector2(pad_l + 114.0, vp_size.y - pad_b - 112.0)
	if not _joy_active:
		_joy_center = _joy_default_center

	var br: Vector2 = Vector2(vp_size.x - pad_r, vp_size.y - pad_b)
	_buttons = {
		"atk": {
			"center": br + Vector2(-92.0, -96.0),
			"radius": 60.0,
			"aimable": true,
		},
		"ranged": {
			"center": br + Vector2(-214.0, -160.0),
			"radius": 44.0,
			"aimable": true,
		},
		"dash": {
			"center": br + Vector2(-226.0, -56.0),
			"radius": 40.0,
			"aimable": false,
		},
		"jump": {
			"center": br + Vector2(-104.0, -216.0),
			"radius": 36.0,
			"aimable": false,
		},
		"potion": {
			"center": br + Vector2(-324.0, -68.0),
			"radius": 34.0,
			"aimable": false,
		},
		"swap": {
			"center": br + Vector2(-314.0, -164.0),
			"radius": 30.0,
			"aimable": false,
		},
		"interact": {
			"center": Vector2(vp_size.x * 0.5, vp_size.y - pad_b - 78.0),
			"radius": 46.0,
			"aimable": false,
		},
	}
	for key in _buttons.keys():
		if not _btn_active.has(key):
			_btn_active[key] = false
			_btn_touch_ids[key] = 0
			_btn_drag_vec[key] = Vector2.ZERO
			_btn_prev_pos[key] = Vector2.ZERO
	queue_redraw()


func _process(delta: float) -> void:
	if _interact_release_frames > 0:
		_interact_release_frames -= 1
		if _interact_release_frames <= 0:
			Input.action_release("interact")

	if not visible:
		return

	var cur_vp: Vector2 = _get_canvas_size()
	if cur_vp.distance_squared_to(_last_vp_size) > 1.0:
		_rebuild_layout()

	_pulse_time += delta
	if _modal_blocked or get_tree().paused:
		return

	_poll_player_telemetry()
	_poll_nearby_interactables()
	_sync_mobile_aim_vector()
	queue_redraw()


func _poll_player_telemetry() -> void:
	var players: Array = GameState.get_all_players()
	if players.is_empty():
		return
	var p = players[0]
	if not is_instance_valid(p) or not (p is Player):
		return
	var player: Player = p as Player
	var cm: Dictionary = player.get_combat_mode_summary()
	var wc: String = str(cm.get("weapon_class", "sword"))
	match wc:
		"axe":
			_weapon_short = "AXE"
		"dagger":
			_weapon_short = "DGR"
		"bow":
			_weapon_short = "BOW"
		"staff":
			_weapon_short = "STF"
		"wand":
			_weapon_short = "WND"
		_:
			_weapon_short = "SWD"

	_can_cast = bool(cm.get("can_cast", false))
	_has_bow_ring = wc == "bow" and not str(cm.get("bow_ring_tag", "")).is_empty()
	_bow_ring_color = cm.get("bow_ring_color", Color(0.96, 0.64, 0.32, 1.0))
	var mp_sum: Dictionary = player.get_active_spell_cost_summary()
	_spell_cost_primary = int(mp_sum.get("primary_cost", 8))
	_spell_cost_burst = int(mp_sum.get("burst_cost", 14))
	_spell_min_primary = int(mp_sum.get("min_primary_cost", 4))
	_spell_min_burst = int(mp_sum.get("min_burst_cost", 7))
	_can_afford_primary = bool(mp_sum.get("can_start_primary", true))
	_can_afford_burst = bool(mp_sum.get("can_start_burst", true))
	_spell_charging = player.is_spell_charging()
	_spell_charge_ratio = player.get_spell_charge_ratio() if _spell_charging else 0.0
	_spell_charge_is_burst = player.is_spell_charge_burst()
	_spell_charge_focus = player.get_spell_charge_focus()
	if wc == "bow":
		_ranged_short = "VOLLEY"
	elif wc == "staff":
		_ranged_short = "BURST"
	elif wc == "wand":
		_ranged_short = "FAN"
	elif _can_cast:
		_ranged_short = "SPELL"
	else:
		_ranged_short = "HEAVY"

	_bow_draw_ratio = player.get_bow_draw_ratio() if player.is_bow_drawing() else 0.0
	_ranged_ready_ratio = player.get_ranged_ready_ratio()
	var stam: float = player.get_stamina()
	_can_dash = stam >= player.dash_stamina_cost
	_can_jump = stam >= player.jump_stamina_cost
	if player.progression:
		var sp: Dictionary = player.progression.get_active_spell_info()
		_spell_color = sp.get("color", Color(0.42, 0.84, 1.0, 1.0))
	if player.inventory:
		var snap: Dictionary = player.inventory.get_snapshot()
		_potion_count = int(snap.get("potions", 0))
		_bag_count = int(snap.get("bag_count", 0))
		_bag_max_slots = int(snap.get("max_slots", GameState.get_max_inventory_slots()))


func _poll_nearby_interactables() -> void:
	_interact_active = false
	var players: Array = GameState.get_all_players()
	if players.is_empty():
		return
	var player: Node3D = players[0]
	if not is_instance_valid(player):
		return
	var best_dist: float = INF
	var best_label: String = "OPEN"
	for node in get_tree().get_nodes_in_group("interactables"):
		if not is_instance_valid(node) or not node.has_method("get_interact_prompt_info"):
			continue
		var info: Dictionary = node.call("get_interact_prompt_info", player.global_position)
		if bool(info.get("available", false)):
			var d: float = float(info.get("distance", INF))
			if d < best_dist:
				best_dist = d
				best_label = str(info.get("label", "OPEN"))
				_interact_active = true
	if _interact_active:
		_interact_label = best_label


func _sync_mobile_aim_vector() -> void:
	var atk_vec: Vector2 = _btn_drag_vec.get("atk", Vector2.ZERO)
	if atk_vec.length_squared() > 0.04:
		GameState.mobile_aim_vector = atk_vec
		return
	var rng_vec: Vector2 = _btn_drag_vec.get("ranged", Vector2.ZERO)
	if rng_vec.length_squared() > 0.04:
		GameState.mobile_aim_vector = rng_vec
		return
	if _look_active and not GameState.first_person_camera:
		var delta_v: Vector2 = _look_current - _look_origin
		if delta_v.length() >= AIM_DRAG_THRESHOLD:
			GameState.mobile_aim_vector = delta_v.normalized()
			return
	GameState.mobile_aim_vector = Vector2.ZERO


func _input(event: InputEvent) -> void:
	if not visible or _modal_blocked or get_tree().paused:
		return

	if event is InputEventScreenTouch:
		_has_seen_screen_touch = true
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed and not st.canceled:
			if _handle_pointer_down(st.index, st.position):
				get_viewport().set_input_as_handled()
		else:
			if _handle_pointer_up(st.index, st.position, st.canceled):
				get_viewport().set_input_as_handled()
		return

	if event is InputEventScreenDrag:
		_has_seen_screen_touch = true
		var sd: InputEventScreenDrag = event as InputEventScreenDrag
		if _handle_pointer_drag(sd.index, sd.position):
			get_viewport().set_input_as_handled()
		return

	# Allow single-pointer mouse testing on desktop only when user explicitly toggles Touch Controls ON
	if not _has_seen_screen_touch and not GameState.is_mobile_platform() and not DisplayServer.is_touchscreen_available():
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					if _handle_pointer_down(99, mb.position):
						get_viewport().set_input_as_handled()
				else:
					if _handle_pointer_up(99, mb.position, false):
						get_viewport().set_input_as_handled()
		elif event is InputEventMouseMotion:
			var mm: InputEventMouseMotion = event as InputEventMouseMotion
			if _is_pointer_tracked(99):
				if _handle_pointer_drag(99, mm.position):
					get_viewport().set_input_as_handled()


func _is_pointer_tracked(pointer_id: int) -> bool:
	if _pill_touch_active and _pill_touch_id == pointer_id:
		return true
	if _joy_active and _joy_touch_id == pointer_id:
		return true
	if _look_active and _look_touch_id == pointer_id:
		return true
	for key in _btn_active.keys():
		if bool(_btn_active[key]) and int(_btn_touch_ids[key]) == pointer_id:
			return true
	return false


func _hit_test_pill(pos: Vector2) -> String:
	for key in _pill_rects.keys():
		var r: Rect2 = (_pill_rects[key] as Rect2).grow(8.0)
		if r.has_point(pos):
			return key
	return ""


func _trigger_pill(pill_id: String) -> void:
	match pill_id:
		"bag":
			reset_touches()
			inventory_requested.emit()
		"cam":
			camera_toggle_requested.emit()
		"pause":
			reset_touches()
			pause_requested.emit()


func _accumulate_fp_look_step(step: Vector2) -> void:
	var step_len: float = step.length()
	# Reject impossible single-frame multi-touch jumps (e.g. Safari/Godot Web touch re-indexing)
	if step_len < 0.05 or step_len > MAX_LOOK_STEP_JUMP:
		return
	if step_len > MAX_LOOK_STEP_CLAMP:
		step = step.normalized() * MAX_LOOK_STEP_CLAMP
	GameState.mobile_fp_look_delta += step


func _handle_pointer_down(pointer_id: int, pos: Vector2) -> bool:
	# Release any stale binding if Safari/Web reused a touch id after a dropped touchend
	if _is_pointer_tracked(pointer_id):
		_handle_pointer_up(pointer_id, pos, true)

	# 1. Top-right utility pills (BAG / CAM / PAUSE) — highest priority!
	var hit_pill: String = _hit_test_pill(pos)
	if not hit_pill.is_empty():
		_pill_touch_active = true
		_pill_touch_id = pointer_id
		_pill_pressed_id = hit_pill
		queue_redraw()
		return true

	# 2. Check circular action buttons (comfortable +10px touch forgiveness)
	var hit_btn: String = _hit_test_button(pos)
	if not hit_btn.is_empty():
		_press_button(hit_btn, pointer_id, pos)
		return true

	var vp_size: Vector2 = _get_canvas_size()

	# 3. Left lower zone -> floating virtual movement joystick
	if not _joy_active and pos.x < vp_size.x * 0.36 and pos.y > vp_size.y * 0.28:
		_joy_active = true
		_joy_touch_id = pointer_id
		_joy_prev_pos = pos
		var insets: Dictionary = GameState.get_safe_area_insets(vp_size)
		var min_x: float = maxf(24.0, float(insets["left"]) + 16.0) + JOY_RADIUS
		var max_x: float = vp_size.x * 0.32
		var min_y: float = vp_size.y * 0.48
		var max_y: float = vp_size.y - maxf(22.0, float(insets["bottom"]) + 14.0) - JOY_RADIUS
		_joy_center = Vector2(clampf(pos.x, min_x, max_x), clampf(pos.y, min_y, max_y))
		_update_joystick(pos)
		queue_redraw()
		return true

	# 4. Center/right open arena zone -> camera look (1st-Person) or drag-to-aim (Isometric)
	if not _look_active and pos.x >= vp_size.x * 0.36 and pos.y > 68.0:
		_look_active = true
		_look_touch_id = pointer_id
		_look_origin = pos
		_look_current = pos
		_look_prev_pos = pos
		queue_redraw()
		return true

	return false


func _handle_pointer_drag(pointer_id: int, pos: Vector2) -> bool:
	if _pill_touch_active and pointer_id == _pill_touch_id:
		return true

	if _joy_active and pointer_id == _joy_touch_id:
		var vp_size: Vector2 = _get_canvas_size()
		var joy_jump: float = pos.distance_to(_joy_prev_pos)
		if joy_jump > 180.0 and pos.x > vp_size.x * 0.60:
			return true
		_joy_prev_pos = pos
		_update_joystick(pos)
		queue_redraw()
		return true

	for key in _btn_active.keys():
		if bool(_btn_active[key]) and int(_btn_touch_ids[key]) == pointer_id:
			var prev_btn_pos: Vector2 = _btn_prev_pos.get(key, pos)
			var btn_step: Vector2 = pos - prev_btn_pos
			_btn_prev_pos[key] = pos
			var cfg: Dictionary = _buttons[key]
			if bool(cfg.get("aimable", false)):
				# Hold ATK/SPELL and drag anywhere to steer 1st-Person camera while auto-attacking!
				if GameState.first_person_camera:
					_accumulate_fp_look_step(btn_step)
				else:
					var delta_v: Vector2 = pos - (cfg["center"] as Vector2)
					if delta_v.length() >= AIM_DRAG_THRESHOLD:
						_btn_drag_vec[key] = delta_v.normalized()
					else:
						_btn_drag_vec[key] = Vector2.ZERO
					_sync_mobile_aim_vector()
				queue_redraw()
			return true

	if _look_active and pointer_id == _look_touch_id:
		var step: Vector2 = pos - _look_prev_pos
		_look_prev_pos = pos
		_look_current = pos
		if GameState.first_person_camera:
			_accumulate_fp_look_step(step)
		else:
			_sync_mobile_aim_vector()
		queue_redraw()
		return true

	return false


func _handle_pointer_up(pointer_id: int, pos: Vector2, canceled: bool) -> bool:
	if _pill_touch_active and pointer_id == _pill_touch_id:
		var target_pill: String = _pill_pressed_id
		_pill_touch_active = false
		_pill_touch_id = 0
		_pill_pressed_id = ""
		queue_redraw()
		if not canceled and not target_pill.is_empty():
			var r: Rect2 = (_pill_rects.get(target_pill, Rect2()) as Rect2).grow(20.0)
			if r.has_point(pos):
				_trigger_pill(target_pill)
		return true

	if _joy_active and pointer_id == _joy_touch_id:
		_joy_active = false
		_joy_touch_id = 0
		_joy_knob_offset = Vector2.ZERO
		_joy_center = _joy_default_center
		_joy_prev_pos = Vector2.ZERO
		GameState.mobile_move_vector = Vector2.ZERO
		queue_redraw()
		return true

	for key in _btn_active.keys():
		if bool(_btn_active[key]) and int(_btn_touch_ids[key]) == pointer_id:
			_release_button(key)
			return true

	if _look_active and pointer_id == _look_touch_id:
		_look_active = false
		_look_touch_id = 0
		_look_origin = Vector2.ZERO
		_look_current = Vector2.ZERO
		_look_prev_pos = Vector2.ZERO
		_sync_mobile_aim_vector()
		queue_redraw()
		return true

	return false


func _hit_test_button(pos: Vector2) -> String:
	var best_key: String = ""
	var best_dist: float = INF
	for key in _buttons.keys():
		if key == "interact" and not _interact_active:
			continue
		if bool(_btn_active.get(key, false)):
			continue
		var cfg: Dictionary = _buttons[key]
		var center: Vector2 = cfg["center"]
		var radius: float = float(cfg["radius"]) + 10.0
		var d: float = pos.distance_to(center)
		if d <= radius and d < best_dist:
			best_dist = d
			best_key = key
	return best_key


func _press_button(key: String, pointer_id: int, pos: Vector2) -> void:
	_btn_active[key] = true
	_btn_touch_ids[key] = pointer_id
	_btn_drag_vec[key] = Vector2.ZERO
	_btn_prev_pos[key] = pos
	match key:
		"atk":
			GameState.mobile_melee_held = true
			if not GameState.first_person_camera:
				var delta_v: Vector2 = pos - (_buttons["atk"]["center"] as Vector2)
				if delta_v.length() >= AIM_DRAG_THRESHOLD:
					_btn_drag_vec["atk"] = delta_v.normalized()
		"ranged":
			GameState.mobile_ranged_held = true
			if not GameState.first_person_camera:
				var delta_v: Vector2 = pos - (_buttons["ranged"]["center"] as Vector2)
				if delta_v.length() >= AIM_DRAG_THRESHOLD:
					_btn_drag_vec["ranged"] = delta_v.normalized()
		"dash":
			GameState.mobile_dash_queued = true
		"jump":
			GameState.mobile_jump_queued = true
		"potion":
			GameState.mobile_use_potion_queued = true
		"swap":
			GameState.mobile_cycle_spell_queued = true
		"interact":
			Input.action_press("interact")
			_interact_release_frames = 2
	_sync_mobile_aim_vector()
	queue_redraw()


func _release_button(key: String) -> void:
	_btn_active[key] = false
	_btn_touch_ids[key] = 0
	_btn_drag_vec[key] = Vector2.ZERO
	_btn_prev_pos[key] = Vector2.ZERO
	match key:
		"atk":
			GameState.mobile_melee_held = false
		"ranged":
			GameState.mobile_ranged_held = false
	_sync_mobile_aim_vector()
	queue_redraw()


func _update_joystick(pos: Vector2) -> void:
	var offset: Vector2 = pos - _joy_center
	var dist: float = offset.length()
	if dist > JOY_MAX_TRAVEL:
		offset = offset.normalized() * JOY_MAX_TRAVEL
	_joy_knob_offset = offset
	var norm_mag: float = clampf(dist / JOY_MAX_TRAVEL, 0.0, 1.0)
	if norm_mag < JOY_DEADZONE:
		GameState.mobile_move_vector = Vector2.ZERO
	else:
		var scaled: float = (norm_mag - JOY_DEADZONE) / (1.0 - JOY_DEADZONE)
		GameState.mobile_move_vector = offset.normalized() * scaled


func _draw() -> void:
	if _modal_blocked or get_tree().paused:
		return

	var font: Font = ThemeDB.fallback_font
	_draw_top_pills(font)
	_draw_joystick()
	_draw_action_buttons(font)
	_draw_isometric_aim_indicator()


func _draw_top_pills(font: Font) -> void:
	var bag_txt: String = "BAG %d/%d" % [_bag_count, _bag_max_slots]
	var cam_txt: String = "1ST" if GameState.first_person_camera else "ISO"
	_draw_pill("bag", bag_txt, Color(1.0, 0.86, 0.42, 1.0), font)
	_draw_pill("cam", cam_txt, Color(0.56, 0.90, 1.0, 1.0), font)
	_draw_pill("pause", "|| PAUSE", Color(0.95, 0.95, 1.0, 1.0), font)


func _draw_pill(key: String, text: String, accent: Color, font: Font) -> void:
	if not _pill_rects.has(key):
		return
	var r: Rect2 = _pill_rects[key]
	var is_pressed: bool = _pill_touch_active and _pill_pressed_id == key

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent.r * 0.30, accent.g * 0.30, accent.b * 0.30, 0.92) if is_pressed else Color(0.06, 0.07, 0.12, 0.84)
	sb.border_color = accent if is_pressed else Color(accent.r, accent.g, accent.b, 0.78)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(11)
	draw_style_box(sb, r)

	if font:
		var fs: int = 14
		var t_size: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		var tx: float = r.position.x + (r.size.x - t_size.x) * 0.5
		var ty: float = r.position.y + (r.size.y + float(fs) * 0.72) * 0.5
		draw_string(font, Vector2(tx, ty), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, accent.lerp(Color.WHITE, 0.25))


func _draw_joystick() -> void:
	var active: bool = _joy_active
	var base_alpha: float = 0.52 if active else 0.30
	var rim_col: Color = Color(0.96, 0.80, 0.38, 0.82 if active else 0.45)

	draw_circle(_joy_center, JOY_RADIUS, Color(0.05, 0.06, 0.10, base_alpha))
	draw_arc(_joy_center, JOY_RADIUS, 0.0, TAU, 48, rim_col, 2.5, true)
	draw_arc(_joy_center, JOY_RADIUS * 0.56, 0.0, TAU, 32, Color(0.85, 0.78, 0.58, 0.22), 1.5, true)

	# Cardinal ticks
	for i in range(4):
		var a: float = float(i) * PI * 0.5
		var p1: Vector2 = _joy_center + Vector2(cos(a), sin(a)) * (JOY_RADIUS - 12.0)
		var p2: Vector2 = _joy_center + Vector2(cos(a), sin(a)) * (JOY_RADIUS - 4.0)
		draw_line(p1, p2, Color(0.95, 0.86, 0.58, 0.45), 2.0, true)

	var knob_pos: Vector2 = _joy_center + _joy_knob_offset
	draw_circle(knob_pos, JOY_KNOB_RADIUS, Color(0.14, 0.16, 0.24, 0.86 if active else 0.62))
	draw_circle(knob_pos, JOY_KNOB_RADIUS - 5.0, Color(0.92, 0.76, 0.36, 0.42 if active else 0.20))
	draw_arc(knob_pos, JOY_KNOB_RADIUS, 0.0, TAU, 36, Color(1.0, 0.88, 0.50, 0.92 if active else 0.55), 2.5, true)


func _draw_action_buttons(font: Font) -> void:
	# Primary Attack / Bow / Staff button (hold to charge bow/spells + drag to steer camera / aim!)
	var is_spell_primary: bool = _weapon_short in ["STF", "WND"]
	var charging_atk: bool = _spell_charging and is_spell_primary and not _spell_charge_is_burst
	var atk_sub: String = "DRAW" if _weapon_short == "BOW" else (("%d%%" % int(round(_spell_charge_ratio * 100.0))) if charging_atk else (("%d-%dMP" % [_spell_min_primary, _spell_cost_primary]) if is_spell_primary else ("DRAG+AIM" if GameState.first_person_camera else "HOLD")))
	var atk_col: Color = (Color(1.0, 0.90, 0.42, 1.0) if (charging_atk and _spell_charge_ratio >= 0.98) else (_spell_color if _can_afford_primary else Color(0.55, 0.36, 0.44, 0.85))) if is_spell_primary else Color(1.0, 0.80, 0.30, 1.0)
	var atk_arc_ratio: float = _bow_draw_ratio if _bow_draw_ratio > 0.01 else (_spell_charge_ratio if charging_atk else 1.0)
	var atk_show_arc: bool = _bow_draw_ratio > 0.01 or charging_atk
	_draw_circle_button(
		"atk",
		_weapon_short,
		atk_sub,
		atk_col,
		atk_arc_ratio,
		atk_show_arc,
		font,
		18
	)

	# Special / Volley / Spell button
	var charging_ranged: bool = _spell_charging and (_spell_charge_is_burst or _spell_charge_focus == "ring")
	var ranged_sub: String = ""
	var ranged_col: Color = Color(0.96, 0.64, 0.32, 1.0)
	if _weapon_short == "BOW":
		ranged_col = _bow_ring_color if _has_bow_ring else Color(0.96, 0.64, 0.32, 1.0)
		ranged_sub = "RING" if _has_bow_ring else "HOLD"
	elif charging_ranged:
		ranged_sub = "%d%%" % int(round(_spell_charge_ratio * 100.0))
		ranged_col = Color(1.0, 0.90, 0.42, 1.0) if _spell_charge_ratio >= 0.98 else _spell_color
	elif _can_cast:
		var use_min: int = _spell_min_burst if is_spell_primary else _spell_min_primary
		var use_cost: int = _spell_cost_burst if is_spell_primary else _spell_cost_primary
		var can_aff: bool = _can_afford_burst if is_spell_primary else _can_afford_primary
		ranged_sub = "%d-%dMP" % [use_min, use_cost]
		ranged_col = _spell_color if can_aff else Color(0.55, 0.36, 0.44, 0.85)
	var rng_arc_ratio: float = _spell_charge_ratio if charging_ranged else _ranged_ready_ratio
	var rng_show_arc: bool = charging_ranged or _ranged_ready_ratio < 0.99
	_draw_circle_button(
		"ranged",
		_ranged_short,
		ranged_sub,
		ranged_col,
		rng_arc_ratio,
		rng_show_arc,
		font,
		13
	)

	# Dash button
	var dash_col: Color = Color(0.32, 0.92, 0.76, 1.0) if _can_dash else Color(0.45, 0.50, 0.54, 0.75)
	_draw_circle_button("dash", "DASH", "", dash_col, 1.0, false, font, 13)

	# Jump button
	var jump_col: Color = Color(0.56, 0.84, 1.0, 1.0) if _can_jump else Color(0.45, 0.50, 0.54, 0.75)
	_draw_circle_button("jump", "JUMP", "", jump_col, 1.0, false, font, 12)

	# Potion button
	var pot_col: Color = Color(0.96, 0.36, 0.42, 1.0) if _potion_count > 0 else Color(0.46, 0.42, 0.46, 0.70)
	_draw_circle_button("potion", "POT", "x%d" % _potion_count, pot_col, 1.0, false, font, 12)

	# Cycle Spell button
	var swap_col: Color = _spell_color.lerp(Color(0.84, 0.66, 1.0, 1.0), 0.35)
	_draw_circle_button("swap", "SWAP", "", swap_col, 1.0, false, font, 11)

	# Contextual Interact button
	if _interact_active:
		var pulse: float = 0.5 + 0.5 * sin(_pulse_time * 5.0)
		var interact_col: Color = Color(1.0, 0.88, 0.32, 1.0).lerp(Color(1.0, 0.98, 0.78, 1.0), pulse * 0.45)
		_draw_circle_button("interact", _interact_label, "TAP", interact_col, 1.0, false, font, 15)


func _draw_circle_button(
	key: String,
	title: String,
	subtitle: String,
	accent: Color,
	arc_ratio: float,
	show_progress_arc: bool,
	font: Font,
	font_size: int
) -> void:
	if not _buttons.has(key):
		return
	var cfg: Dictionary = _buttons[key]
	var center: Vector2 = cfg["center"]
	var radius: float = float(cfg["radius"])
	var is_pressed: bool = bool(_btn_active.get(key, false))

	var bg_col: Color = Color(accent.r * 0.30, accent.g * 0.30, accent.b * 0.30, 0.82) if is_pressed else Color(0.06, 0.07, 0.11, 0.62)
	var border_col: Color = accent if is_pressed else Color(accent.r, accent.g, accent.b, 0.72)

	draw_circle(center, radius, bg_col)
	draw_arc(center, radius, 0.0, TAU, 40, border_col, 3.0 if is_pressed else 2.2, true)
	if is_pressed and (key == "atk" or key == "ranged"):
		draw_arc(center, radius + 7.0, 0.0, TAU, 40, Color(accent.r, accent.g, accent.b, 0.45), 2.5, true)

	if show_progress_arc:
		var clamped: float = clampf(arc_ratio, 0.0, 1.0)
		draw_arc(center, radius + 5.0, -PI * 0.5, -PI * 0.5 + TAU * clamped, 36, Color(1.0, 0.94, 0.46, 0.95), 4.0, true)

	# Twin-stick aim direction indicator while dragging on Attack / Special button in Isometric mode
	var drag_dir: Vector2 = _btn_drag_vec.get(key, Vector2.ZERO)
	if drag_dir.length_squared() > 0.04:
		var tip: Vector2 = center + drag_dir * (radius + 22.0)
		var base_p: Vector2 = center + drag_dir * (radius + 4.0)
		draw_line(base_p, tip, Color(1.0, 0.92, 0.48, 0.95), 4.0, true)
		draw_circle(tip, 6.0, Color(1.0, 0.94, 0.56, 0.95))

	if font:
		var text_y: float = center.y + float(font_size) * 0.34 if subtitle.is_empty() else center.y + float(font_size) * 0.08
		var t_size: Vector2 = font.get_string_size(title, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		draw_string(font, Vector2(center.x - t_size.x * 0.5, text_y), title, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.98, 0.98, 1.0, 0.96))
		if not subtitle.is_empty():
			var sub_fs: int = maxi(9, font_size - 6)
			var s_size: Vector2 = font.get_string_size(subtitle, HORIZONTAL_ALIGNMENT_CENTER, -1, sub_fs)
			draw_string(font, Vector2(center.x - s_size.x * 0.5, center.y + float(sub_fs) + 8.0), subtitle, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_fs, accent.lerp(Color.WHITE, 0.25))


func _draw_isometric_aim_indicator() -> void:
	if not _look_active or GameState.first_person_camera:
		return
	var delta_v: Vector2 = _look_current - _look_origin
	if delta_v.length() < AIM_DRAG_THRESHOLD:
		return
	var clamped_end: Vector2 = _look_origin + delta_v.normalized() * minf(delta_v.length(), AIM_DRAG_MAX)
	draw_circle(_look_origin, 18.0, Color(1.0, 0.88, 0.42, 0.20))
	draw_line(_look_origin, clamped_end, Color(1.0, 0.88, 0.42, 0.80), 3.0, true)
	draw_circle(clamped_end, 8.0, Color(1.0, 0.92, 0.52, 0.92))
