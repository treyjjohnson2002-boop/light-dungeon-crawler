class_name PlayerInput
extends Node
## Isolated input layer supporting both Isometric 3D mouse-ray + elevation aim
## and First-Person camera-relative movement + full 3D crosshair aim.

const MIN_ISO_PITCH := -0.63 # ~ -36 deg
const MAX_ISO_PITCH := 0.84  # ~ +48 deg

var move_vector: Vector2 = Vector2.ZERO
var aim_direction: Vector3 = Vector3.FORWARD
var aim_direction_3d: Vector3 = Vector3.FORWARD
var aim_pitch: float = 0.0
var melee_pressed: bool = false
var ranged_pressed: bool = false
var dash_pressed: bool = false
var jump_pressed: bool = false
var cycle_spell_pressed: bool = false
var use_potion_pressed: bool = false

var _manual_iso_pitch: float = 0.0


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
	melee_pressed = Input.is_action_pressed("attack_melee")
	ranged_pressed = Input.is_action_pressed("attack_ranged")
	dash_pressed = Input.is_action_just_pressed("dash")
	jump_pressed = Input.is_action_just_pressed("jump")
	cycle_spell_pressed = Input.is_action_just_pressed("cycle_spell")
	use_potion_pressed = Input.is_action_just_pressed("use_potion")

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
