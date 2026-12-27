class_name HitboxComponent
extends Area3D
## Deals damage and knockback to HurtboxComponents on opposing teams.

signal landed_hit(target: HurtboxComponent, amount: int)

@export var damage: int = 20
@export var knockback_force: float = 8.0
@export var team: String = "player"
@export var owner_id: int = 1
@export var one_hit_per_activation: bool = true
@export var active_on_ready: bool = false

var _hit_targets: Array = []


func _ready() -> void:
	monitorable = false
	monitoring = active_on_ready
	area_entered.connect(_on_area_entered)


func activate() -> void:
	_hit_targets.clear()
	set_deferred("monitoring", true)


func deactivate() -> void:
	set_deferred("monitoring", false)
	_hit_targets.clear()


func reset_hits() -> void:
	_hit_targets.clear()


func _on_area_entered(area: Area3D) -> void:
	if not (area is HurtboxComponent):
		return

	var hurtbox: HurtboxComponent = area as HurtboxComponent
	if hurtbox.team == team:
		return
	if one_hit_per_activation and _hit_targets.has(hurtbox):
		return

	var knockback_dir: Vector3 = hurtbox.global_position - global_position
	knockback_dir.y = 0.0
	if knockback_dir.length_squared() > 0.0001:
		knockback_dir = knockback_dir.normalized()
	else:
		knockback_dir = -global_transform.basis.z

	if hurtbox.receive_hit(damage, knockback_dir * knockback_force, owner_id):
		if one_hit_per_activation:
			_hit_targets.append(hurtbox)
		landed_hit.emit(hurtbox, damage)
