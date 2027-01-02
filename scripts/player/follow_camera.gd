class_name FollowCamera
extends Camera3D
## Supports both Isometric follow camera (with adaptive wall framing + cutout patch)
## and optional First-Person eye-level camera with mouse look (toggled with V or menus).

@export var camera_offset: Vector3 = Vector3(0.0, 6.4, 8.6)
@export var follow_speed: float = 7.5
@export var coop_zoom_factor: float = 0.45
@export var max_extra_zoom: float = 7.5
@export var south_wall_lift: float = 2.0
@export var south_wall_pull_in: float = 2.2
@export var side_wall_inward_shift: float = 1.5
@export var mouse_sensitivity: float = 0.0028
@export var touch_look_sensitivity: float = 0.0036
@export var max_touch_rad_per_frame: float = 0.18
@export var fp_eye_height: float = 1.48

var _shake_intensity: float = 0.0
var _shake_time_left: float = 0.0
var _shake_duration: float = 0.01
var _base_position: Vector3 = Vector3.ZERO
var _initialized: bool = false
var _fp_yaw: float = 0.0
var _fp_pitch: float = -0.04


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_base_position = global_position
	_initialized = true
	GameState.camera_shake_requested.connect(_on_camera_shake_requested)
	GameState.camera_mode_changed.connect(_on_camera_mode_changed)
	GameState.camera_settings_changed.connect(_on_camera_settings_changed)
	fov = _get_target_fov()
	_sync_mouse_mode()


func _get_target_fov() -> float:
	var user_fov: float = clampf(GameState.camera_fov, 50.0, 130.0)
	if GameState.first_person_camera:
		return user_fov
	if user_fov >= 74.0:
		return lerpf(54.0, 130.0, (user_fov - 74.0) / (130.0 - 74.0))
	return lerpf(42.0, 54.0, (user_fov - 50.0) / (74.0 - 50.0))


func _on_camera_settings_changed() -> void:
	fov = _get_target_fov()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _input(event: InputEvent) -> void:
	if not GameState.first_person_camera or GameState.is_touch_controls_active():
		return
	if get_tree().paused:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var eff_mouse_sens: float = mouse_sensitivity * GameState.camera_mouse_sensitivity
		_fp_yaw -= mm.relative.x * eff_mouse_sens
		_fp_pitch = clampf(_fp_pitch - mm.relative.y * eff_mouse_sens, deg_to_rad(-38.0), deg_to_rad(54.0))


func _on_camera_mode_changed(is_first_person: bool) -> void:
	GameState.mobile_fp_look_delta = Vector2.ZERO
	if is_first_person:
		_fp_pitch = -0.04
	else:
		# Re-seed isometric base position smoothly from current player spot
		var players: Array = GameState.get_all_players()
		if not players.is_empty():
			_base_position = players[0].global_position + camera_offset
	_sync_mouse_mode()


func _sync_mouse_mode() -> void:
	var local_dead: bool = false
	var players: Array = GameState.get_all_players()
	if not players.is_empty():
		var hp = players[0].get_node_or_null("HealthComponent")
		if hp is HealthComponent and hp.is_dead:
			local_dead = true
	var should_capture: bool = (
		GameState.first_person_camera
		and not GameState.is_touch_controls_active()
		and not get_tree().paused
		and not local_dead
	)
	var desired: Input.MouseMode = Input.MOUSE_MODE_CAPTURED if should_capture else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != desired:
		Input.mouse_mode = desired


func _on_camera_shake_requested(intensity: float, duration: float) -> void:
	if intensity >= _shake_intensity or _shake_time_left <= 0.0:
		_shake_intensity = intensity
		_shake_duration = maxf(0.05, duration)
		_shake_time_left = _shake_duration


func _process(delta: float) -> void:
	_sync_mouse_mode()
	if get_tree().paused:
		GameState.mobile_fp_look_delta = Vector2.ZERO
		return

	var active_players: Array = GameState.get_all_players()
	if active_players.is_empty():
		return

	var shake_offset: Vector3 = Vector3.ZERO
	if _shake_time_left > 0.0:
		_shake_time_left = maxf(0.0, _shake_time_left - delta)
		var falloff: float = _shake_time_left / _shake_duration
		var amp: float = _shake_intensity * falloff
		if GameState.first_person_camera:
			amp *= 0.35
		shake_offset = Vector3(
			randf_range(-amp, amp),
			randf_range(-amp * 0.6, amp * 0.6),
			randf_range(-amp, amp)
		)

	var fov_boost: float = 0.0
	var primary_player: Node = active_players[0]
	if primary_player.has_method("is_dashing") and primary_player.is_dashing():
		fov_boost = 8.5 if GameState.first_person_camera else 3.8
	elif primary_player.has_method("is_sprinting") and primary_player.is_sprinting():
		fov_boost = 5.5 if GameState.first_person_camera else 2.2
	var target_fov_now: float = clampf(_get_target_fov() + fov_boost, 42.0, 136.0)

	if GameState.first_person_camera:
		if GameState.mobile_fp_look_delta.length_squared() > 0.0001:
			var eff_touch_sens: float = touch_look_sensitivity * GameState.camera_touch_sensitivity
			var yaw_step: float = clampf(
				GameState.mobile_fp_look_delta.x * eff_touch_sens,
				-max_touch_rad_per_frame,
				max_touch_rad_per_frame
			)
			var pitch_step: float = clampf(
				GameState.mobile_fp_look_delta.y * eff_touch_sens,
				-max_touch_rad_per_frame,
				max_touch_rad_per_frame
			)
			_fp_yaw -= yaw_step
			_fp_pitch = clampf(_fp_pitch - pitch_step, deg_to_rad(-38.0), deg_to_rad(54.0))
			GameState.mobile_fp_look_delta = Vector2.ZERO
		var local_player: Node3D = active_players[0]
		fov = lerpf(fov, target_fov_now, 10.0 * delta)
		near = 0.14
		global_position = local_player.global_position + Vector3(0.0, fp_eye_height, 0.0) + shake_offset
		rotation = Vector3(_fp_pitch, _fp_yaw, 0.0)
		DungeonTextures.update_cutout_focus(global_position, global_position, false)
		return

	fov = lerpf(fov, target_fov_now, 10.0 * delta)
	near = 0.08
	var focus: Vector3 = Vector3.ZERO
	for player in active_players:
		focus += player.global_position
	focus /= float(active_players.size())

	var extra_zoom: float = 0.0
	if active_players.size() > 1:
		var max_spread: float = 0.0
		for player in active_players:
			max_spread = maxf(max_spread, focus.distance_to(player.global_position))
		extra_zoom = minf(max_extra_zoom, max_spread * coop_zoom_factor)

	var local_focus: Vector3 = focus - GameState.current_room_center
	var half_w: float = maxf(8.0, GameState.current_room_half_size.x)
	var half_d: float = maxf(8.0, GameState.current_room_half_size.y)
	var south_start: float = maxf(1.0, half_d - 10.0)
	var south_t: float = clampf((local_focus.z - south_start) / 8.0, 0.0, 1.0)
	var wall_lift_bonus: float = maxf(0.0, GameState.current_room_height - 6.0) * 0.45
	var side_start: float = maxf(2.0, half_w - 5.2)
	var side_x_bias: float = 0.0
	if absf(local_focus.x) > side_start:
		var side_t: float = clampf((absf(local_focus.x) - side_start) / 4.2, 0.0, 1.0)
		side_x_bias = -signf(local_focus.x) * side_t * side_wall_inward_shift

	var adaptive_offset: Vector3 = camera_offset + Vector3(
		side_x_bias,
		south_t * (south_wall_lift + wall_lift_bonus),
		-south_t * south_wall_pull_in
	)

	var zoom_dir: Vector3 = adaptive_offset.normalized()
	var desired_position: Vector3 = focus + adaptive_offset + zoom_dir * extra_zoom
	if not _initialized:
		_base_position = global_position
		_initialized = true
	_base_position = _base_position.lerp(desired_position, 1.0 - exp(-follow_speed * delta))

	global_position = _base_position + shake_offset
	var look_target: Vector3 = focus + Vector3(0.0, 1.15, -0.55)
	look_at(look_target, Vector3.UP)

	DungeonTextures.update_cutout_focus(global_position, focus + Vector3(0.0, 1.0, 0.0), true)
