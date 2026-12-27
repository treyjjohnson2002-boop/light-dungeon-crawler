class_name HurtboxComponent
extends Area3D
## Receives hits from opposing HitboxComponents and forwards them to HealthComponent.

signal hit_received(amount: int, knockback: Vector3, source_id: int)

@export var team: String = "player"
@export var health_component: HealthComponent


func _ready() -> void:
	monitoring = false
	monitorable = true


func receive_hit(amount: int, knockback: Vector3, source_id: int = 0, damage_type: String = "physical") -> bool:
	if health_component == null:
		return false
	var adjusted: int = amount
	if damage_type != "physical":
		var owner_actor: Node = get_parent()
		if owner_actor != null and owner_actor.has_method("get_elemental_resistance"):
			var res: float = clampf(float(owner_actor.get_elemental_resistance(damage_type)), 0.0, 0.75)
			if res > 0.0:
				adjusted = maxi(1, int(round(float(amount) * (1.0 - res))))
	if health_component.take_damage(adjusted, knockback, source_id):
		hit_received.emit(adjusted, knockback, source_id)
		return true
	return false
