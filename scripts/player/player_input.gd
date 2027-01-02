class_name PlayerInput
extends Node
## Isolated input layer supporting both Isometric 3D mouse-ray + elevation aim
## and First-Person camera-relative movement + full 3D crosshair aim.

const MIN_ISO_PITCH := -0.63 # ~ -36 deg
const MAX_ISO_PITCH := 0.84  # ~ +48 deg
const DASH_DOUBLE_TAP_MS := 320

var move_vector: Vector2 = Vector2.ZERO
var aim_direction: Vector3 = Vector3.FORWARD
var aim_direction_3d: Vector3 = Vector3.FORWARD
var aim_pitch: float = 0.0
var melee_pressed: bool = false
var ranged_pressed: bool = false
var sprint_held: bool = false
var dash_pressed: bool = false
var jump_pressed: bool = false
var cycle_spell_pressed: bool = false
var use_potion_pressed: bool = false
var use_mana_potion_pressed: bool = false

var _manual_iso_pitch: float = 0.0
var _prev_mana_key_held: bool = false
var _last_shift_press_ms: int = -10000
var _queued_double_tap_dash: bool = false


func _input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_SHIFT or ke.physical_keycode == KEY_SHIFT):
			var now_ms: int = Time.get_ticks_msec()
			if now_ms - _last_shift_press_ms <= DASH_DOUBLE_TAP_MS:
				_queued_double_tap_dash = true
				_last_shift_press_ms = -10000
			else:
				_last_shift_press_ms = now_ms


func _unhandled_input(event: InputEvent) -> void:
	if GameState.first_person_camera:
		return
	if event is InputEventMouseButton and event.pressed:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_manual_iso_pitch = clampf(_manual_iso_pitch + deg_to_rad(6.0), MIN_ISO_PITCH, MAX_ISO_PITCH)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_manual_iso_pitch = clampf(_manual_iso_pitch - deg_to_rad(6.0), MIN_ISO_PITCH, MAX_ISO_PITCH)
		elif mb.button_index == MOUSE_BUTTON_MIDDLE:
			_manual_iso_pitch = 0.0


func poll_local_input(camera: Camera3D, origin: Vector3) -> void:
	var raw_move: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if GameState.mobile_move_vector.length_squared() > 0.001:
		raw_move = GameState.mobile_move_vector
	if GameState.is_touch_controls_active():
		# Do not poll mouse-bound attack_melee/attack_ranged when touch is active:
		# emulate_mouse_from_touch maps every screen touch to MOUSE_BUTTON_LEFT.
		melee_pressed = GameState.mobile_melee_held or Input.is_key_pressed(KEY_J)
		ranged_pressed = GameState.mobile_ranged_held or Input.is_key_pressed(KEY_K)
	else:
		melee_pressed = Input.is_action_pressed("attack_melee") or GameState.mobile_melee_held
		ranged_pressed = Input.is_action_pressed("attack_ranged") or GameState.mobile_ranged_held
	sprint_held = Input.is_action_pressed("dash") or Input.is_key_pressed(KEY_SHIFT)
	dash_pressed = _queued_double_tap_dash or GameState.mobile_dash_queued
	_queued_double_tap_dash = false
	jump_pressed = Input.is_action_just_pressed("jump") or GameState.mobile_jump_queued
	cycle_spell_pressed = Input.is_action_just_pressed("cycle_spell") or GameState.mobile_cycle_spell_queued
	use_potion_pressed = Input.is_action_just_pressed("use_potion") or GameState.mobile_use_potion_queued
	var mana_key_now: bool = Input.is_key_pressed(KEY_M)
	use_mana_potion_pressed = mana_key_now and not _prev_mana_key_held
	_prev_mana_key_held = mana_key_now
	GameState.mobile_dash_queued = false
	GameState.mobile_jump_queued = false
	GameState.mobile_cycle_spell_queued = false
	GameState.mobile_use_potion_queued = false

	if GameState.first_person_camera and camera != null:
		var cam_dir_3d: Vector3 = (-camera.global_transform.basis.z).normalized()
		if cam_dir_3d.length_squared() < 0.0001:
			cam_dir_3d = Vector3.FORWARD
		var cam_fwd: Vector3 = Vector3(cam_dir_3d.x, 0.0, cam_dir_3d.z)
		if cam_fwd.length_squared() > 0.0001:
			cam_fwd = cam_fwd.normalized()
		else:
			cam_fwd = Vector3.FORWARD
		var cam_right: Vector3 = camera.global_transform.basis.x
		cam_right.y = 0.0
		if cam_right.length_squared() > 0.0001:
			cam_right = cam_right.normalized()
		else:
			cam_right = Vector3.RIGHT

		var world_move: Vector3 = cam_fwd * (-raw_move.y) + cam_right * raw_move.x
		if world_move.length_squared() > 1.0:
			world_move = world_move.normalized()
		move_vector = Vector2(world_move.x, world_move.z)
		aim_direction = cam_fwd
		aim_direction_3d = cam_dir_3d
		aim_pitch = clampf(asin(clampf(cam_dir_3d.y, -0.92, 0.92)), deg_to_rad(-65.0), deg_to_rad(65.0))
		return

	move_vector = raw_move
	if GameState.is_touch_controls_active():
		var touch_aim: Dictionary = _sample_mobile_iso_aim_3d(origin)
		var touch_flat: Vector3 = touch_aim.get("flat", Vector3.ZERO)
		if touch_flat.length_squared() > 0.001:
			aim_direction = touch_flat
			aim_direction_3d = touch_aim.get("dir_3d", touch_flat)
			aim_pitch = float(touch_aim.get("pitch", 0.0))
		elif move_vector.length_squared() > 0.01:
			aim_direction = Vector3(move_vector.x, 0.0, move_vector.y).normalized()
			aim_pitch = 0.0
			aim_direction_3d = aim_direction
		return

	var aim_sample: Dictionary = _sample_mouse_aim_3d(camera, origin)
	var updated_flat: Vector3 = aim_sample.get("flat", Vector3.ZERO)
	if updated_flat.length_squared() > 0.001:
		aim_direction = updated_flat
		aim_direction_3d = aim_sample.get("dir_3d", updated_flat)
		aim_pitch = float(aim_sample.get("pitch", 0.0))
	elif move_vector.length_squared() > 0.01:
		aim_direction = Vector3(move_vector.x, 0.0, move_vector.y).normalized()
		aim_pitch = clampf(_manual_iso_pitch, MIN_ISO_PITCH, MAX_ISO_PITCH)
		aim_direction_3d = (aim_direction * cos(aim_pitch) + Vector3.UP * sin(aim_pitch)).normalized()


func _sample_mobile_iso_aim_3d(origin: Vector3) -> Dictionary:
	var eye_origin: Vector3 = origin + Vector3(0.0, 1.05, 0.0)
	var manual_2d: Vector2 = GameState.mobile_aim_vector

	# 1. Explicit manual twin-stick aim (drag on ATK/SPELL or right aim pad)
	if manual_2d.length_squared() > 0.04:
		var flat: Vector3 = Vector3(manual_2d.x, 0.0, manual_2d.y).normalized()
		var assisted_pitch: float = _find_pitch_for_cone(eye_origin, flat, 0.84, 24.0)
		var dir_3d: Vector3 = (flat * cos(assisted_pitch) + Vector3.UP * sin(assisted_pitch)).normalized()
		return {"flat": flat, "dir_3d": dir_3d, "pitch": assisted_pitch}

	# 2. Smart soft auto-aim onto nearest live enemy within 16m (prioritizing enemies in movement direction)
	var move_flat: Vector3 = Vector3(move_vector.x, 0.0, move_vector.y)
	var has_move: bool = move_flat.length_squared() > 0.04
	if has_move:
		move_flat = move_flat.normalized()

	var best_target_pos: Vector3 = Vector3.ZERO
	var best_score: float = INF
	var found_target: bool = false
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not (enemy is Node3D):
			continue
		var hp = enemy.get_node_or_null("HealthComponent")
		if hp is HealthComponent and hp.is_dead:
			continue
		var target_pos: Vector3 = (enemy as Node3D).global_position + Vector3(0.0, 1.0, 0.0)
		var to_e: Vector3 = target_pos - eye_origin
		var flat_dist: float = Vector2(to_e.x, to_e.z).length()
		if flat_dist < 0.25 or flat_dist > 16.5:
			continue
		var score: float = flat_dist
		if has_move:
			var dir_flat: Vector3 = Vector3(to_e.x, 0.0, to_e.z).normalized()
			var align: float = dir_flat.dot(move_flat)
			score -= align * 2.4
		if score < best_score:
			best_score = score
			best_target_pos = target_pos
			found_target = true

	if found_target:
		var to_best: Vector3 = best_target_pos - eye_origin
		var flat_dir: Vector3 = Vector3(to_best.x, 0.0, to_best.z).normalized()
		var raw_pitch: float = atan2(to_best.y, maxf(0.1, Vector2(to_best.x, to_best.z).length()))
		var clamped_pitch: float = clampf(raw_pitch, MIN_ISO_PITCH, MAX_ISO_PITCH)
		var dir_3d_out: Vector3 = (flat_dir * cos(clamped_pitch) + Vector3.UP * sin(clamped_pitch)).normalized()
		return {"flat": flat_dir, "dir_3d": dir_3d_out, "pitch": clamped_pitch}

	return {}


func _find_pitch_for_cone(eye_origin: Vector3, flat_aim: Vector3, min_dot: float, max_range: float) -> float:
	var best_pitch: float = 0.0
	var best_dist: float = INF
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not (enemy is Node3D):
			continue
		var hp = enemy.get_node_or_null("HealthComponent")
		if hp is HealthComponent and hp.is_dead:
			continue
		var target_pos: Vector3 = (enemy as Node3D).global_position + Vector3(0.0, 1.0, 0.0)
		var to_e: Vector3 = target_pos - eye_origin
		var flat_len: float = Vector2(to_e.x, to_e.z).length()
		if flat_len < 0.3 or flat_len > max_range:
			continue
		var dir_flat: Vector3 = Vector3(to_e.x, 0.0, to_e.z) / flat_len
		if dir_flat.dot(flat_aim) >= min_dot and flat_len < best_dist:
			best_dist = flat_len
			best_pitch = clampf(atan2(to_e.y, flat_len), MIN_ISO_PITCH, MAX_ISO_PITCH)
	return best_pitch


func _sample_mouse_aim_3d(camera: Camera3D, origin: Vector3) -> Dictionary:
	if camera == null:
		return {}
	var viewport: Viewport = camera.get_viewport()
	if viewport == null:
		return {}

	var mouse_pos: Vector2 = viewport.get_mouse_position()
	var ray_origin: Vector3 = camera.project_ray_origin(mouse_pos)
	var ray_dir: Vector3 = camera.project_ray_normal(mouse_pos)
	var eye_origin: Vector3 = origin + Vector3(0.0, 1.05, 0.0)

	# 1. Try 3D physics raycast directly onto hovered enemies (Hurtbox Area or Enemy Body on Layer 4)
	var world_3d: World3D = camera.get_world_3d()
	if world_3d != null and world_3d.direct_space_state != null:
		var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			ray_origin,
			ray_origin + ray_dir * 85.0,
			4
		)
		query.collide_with_areas = true
		query.collide_with_bodies = true
		var hit: Dictionary = world_3d.direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var hit_pos: Vector3 = hit["position"]
			var to_hit: Vector3 = hit_pos - eye_origin
			var flat: Vector3 = Vector3(to_hit.x, 0.0, to_hit.z)
			if flat.length_squared() >= 0.04:
				flat = flat.normalized()
				var raw_pitch: float = atan2(to_hit.y, Vector2(to_hit.x, to_hit.z).length())
				var final_pitch: float = clampf(raw_pitch + _manual_iso_pitch * 0.5, MIN_ISO_PITCH, MAX_ISO_PITCH)
				var dir_3d: Vector3 = (flat * cos(final_pitch) + Vector3.UP * sin(final_pitch)).normalized()
				return {"flat": flat, "dir_3d": dir_3d, "pitch": final_pitch}

	# 2. Fallback to ground plane + optional manual isometric pitch (mouse wheel)
	var ground_plane: Plane = Plane(Vector3.UP, origin.y)
	var hit_point = ground_plane.intersects_ray(ray_origin, ray_dir)
	if hit_point == null:
		return {}

	var to_cursor: Vector3 = hit_point - origin
	to_cursor.y = 0.0
	if to_cursor.length_squared() < 0.04:
		return {}
	var flat_dir: Vector3 = to_cursor.normalized()
	var pitch: float = clampf(_manual_iso_pitch, MIN_ISO_PITCH, MAX_ISO_PITCH)
	var dir_3d_out: Vector3 = (flat_dir * cos(pitch) + Vector3.UP * sin(pitch)).normalized()
	return {"flat": flat_dir, "dir_3d": dir_3d_out, "pitch": pitch}
