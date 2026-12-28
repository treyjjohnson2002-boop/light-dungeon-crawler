class_name PlayerInput
extends Node
## Isolated input layer supporting both Isometric mouse-ray aim
## and First-Person camera-relative movement + crosshair aim.

var move_vector: Vector2 = Vector2.ZERO
var aim_direction: Vector3 = Vector3.FORWARD
var melee_pressed: bool = false
var ranged_pressed: bool = false
var dash_pressed: bool = false
var jump_pressed: bool = false
var cycle_spell_pressed: bool = false
var use_potion_pressed: bool = false


func poll_local_input(camera: Camera3D, origin: Vector3) -> void:
	var raw_move: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	melee_pressed = Input.is_action_pressed("attack_melee")
	ranged_pressed = Input.is_action_pressed("attack_ranged")
	dash_pressed = Input.is_action_just_pressed("dash")
	jump_pressed = Input.is_action_just_pressed("jump")
	cycle_spell_pressed = Input.is_action_just_pressed("cycle_spell")
	use_potion_pressed = Input.is_action_just_pressed("use_potion")

	if GameState.first_person_camera and camera != null:
		var cam_fwd: Vector3 = -camera.global_transform.basis.z
		cam_fwd.y = 0.0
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
		return

	move_vector = raw_move
	var updated_aim: Vector3 = _sample_mouse_aim(camera, origin)
	if updated_aim.length_squared() > 0.001:
		aim_direction = updated_aim
	elif move_vector.length_squared() > 0.01:
		aim_direction = Vector3(move_vector.x, 0.0, move_vector.y).normalized()


func _sample_mouse_aim(camera: Camera3D, origin: Vector3) -> Vector3:
	if camera == null:
		return Vector3.ZERO
	var viewport: Viewport = camera.get_viewport()
	if viewport == null:
		return Vector3.ZERO

	var mouse_pos: Vector2 = viewport.get_mouse_position()
	var ray_origin: Vector3 = camera.project_ray_origin(mouse_pos)
	var ray_dir: Vector3 = camera.project_ray_normal(mouse_pos)
	var ground_plane: Plane = Plane(Vector3.UP, origin.y)
	var hit_point = ground_plane.intersects_ray(ray_origin, ray_dir)
	if hit_point == null:
		return Vector3.ZERO

	var to_cursor: Vector3 = hit_point - origin
	to_cursor.y = 0.0
	if to_cursor.length_squared() < 0.04:
		return Vector3.ZERO
	return to_cursor.normalized()
