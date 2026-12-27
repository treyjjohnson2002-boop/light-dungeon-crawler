class_name Projectile
extends Area3D
## Reusable 3D projectile for player bolts and future enemy ranged attacks.

@export var speed: float = 18.0
@export var lifetime: float = 1.8
@export var damage: int = 18
@export var knockback_force: float = 5.5

var direction: Vector3 = Vector3.FORWARD
var team: String = "player"
var owner_id: int = 1

var _age: float = 0.0
var _consumed: bool = false


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)


func setup(spawn_dir: Vector3, proj_team: String, proj_owner_id: int, proj_damage: int = 18) -> void:
	direction = Vector3(spawn_dir.x, 0.0, spawn_dir.z).normalized()
	if direction.length_squared() < 0.001:
		direction = Vector3.FORWARD
	team = proj_team
	owner_id = proj_owner_id
	damage = proj_damage

	# Layer 1 (world = 1) + opposing actor layer (players = 2, enemies = 4)
	if team == "player":
		collision_mask = 1 | 4
	else:
		collision_mask = 1 | 2

	look_at(global_position + direction, Vector3.UP)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	_age += delta
	if _age >= lifetime:
		queue_free()


func _on_area_entered(area: Area3D) -> void:
	if _consumed:
		return
	if not (area is HurtboxComponent):
		return
	var hurtbox: HurtboxComponent = area as HurtboxComponent
	if hurtbox.team == team:
		return

	_consumed = true
	hurtbox.receive_hit(damage, direction * knockback_force, owner_id)
	queue_free()


func _on_body_entered(_body: Node3D) -> void:
	if _consumed:
		return
	_consumed = true
	queue_free()
