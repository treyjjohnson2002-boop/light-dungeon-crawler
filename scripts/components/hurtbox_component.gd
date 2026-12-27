class_name HurtboxComponent
extends Area3D
## Receives hits from opposing HitboxComponents and forwards them to HealthComponent.

signal hit_received(amount: int, knockback: Vector3, source_id: int)

@export var team: String = "player"
@export var health_component: HealthComponent


func _ready() -> void:
	monitoring = false
	monitorable = true


func receive_hit(amount: int, knockback: Vector3, source_id: int = 0) -> bool:
	if health_component == null:
		return false
	if health_component.take_damage(amount, knockback, source_id):
		hit_received.emit(amount, knockback, source_id)
		return true
	return false
