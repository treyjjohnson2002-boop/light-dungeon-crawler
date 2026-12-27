class_name PlayerInput
extends Node
## Isolated input layer so local keyboard/mouse can later be swapped
## for gamepad or MultiplayerSynchronizer network input.

var move_vector: Vector2 = Vector2.ZERO
var aim_direction: Vector3 = Vector3.FORWARD
var melee_pressed: bool = false
var ranged_pressed: bool = false
var dash_pressed: bool = false
var cycle_spell_pressed: bool = false
var use_potion_pressed: bool = false


func poll_local_input(camera: Camera3D, origin: Vector3) -> void:
	move_vector = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	melee_pressed = Input.is_action_pressed("attack_melee")
	ranged_pressed = Input.is_action_pressed("attack_ranged")
	dash_pressed = Input.is_action_just_pressed("dash")
	cycle_spell_pressed = Input.is_action_just_pressed("cycle_spell")
	use_potion_pressed = Input.is_action_just_pressed("use_potion")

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
