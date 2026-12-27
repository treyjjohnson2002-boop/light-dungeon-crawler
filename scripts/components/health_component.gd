class_name HealthComponent
extends Node
## Reusable health, damage, healing, and invulnerability component.

signal health_changed(current: int, max_hp: int)
signal damaged(amount: int, knockback: Vector3, source_id: int)
signal died(source_id: int)

@export var max_health: int = 100
@export var invuln_duration: float = 0.25
@export var damage_reduction: int = 0

var current_health: int = 100
var is_dead: bool = false
var external_invulnerable: bool = false

var _invuln_timer: float = 0.0


func _ready() -> void:
	current_health = max_health
	health_changed.emit(current_health, max_health)


func _process(delta: float) -> void:
	if _invuln_timer > 0.0:
		_invuln_timer = maxf(0.0, _invuln_timer - delta)


func is_invulnerable() -> bool:
	return is_dead or external_invulnerable or _invuln_timer > 0.0


func take_damage(amount: int, knockback: Vector3 = Vector3.ZERO, source_id: int = 0) -> bool:
	if amount <= 0 or is_invulnerable():
		return false

	var final_damage: int = maxi(1, amount - maxi(0, damage_reduction))
	current_health = maxi(0, current_health - final_damage)
	if invuln_duration > 0.0:
		_invuln_timer = invuln_duration

	health_changed.emit(current_health, max_health)
	damaged.emit(final_damage, knockback, source_id)

	if current_health <= 0 and not is_dead:
		is_dead = true
		died.emit(source_id)

	return true


## Applies elemental damage-over-time (Burn / Poison) without triggering i-frames or knockback.
func take_dot_damage(amount: int, source_id: int = 0) -> bool:
	if amount <= 0 or is_dead or external_invulnerable:
		return false

	var final_damage: int = maxi(1, amount - int(maxi(0, damage_reduction) / 3))
	current_health = maxi(0, current_health - final_damage)
	health_changed.emit(current_health, max_health)

	if current_health <= 0 and not is_dead:
		is_dead = true
		died.emit(source_id)

	return true


func heal(amount: int) -> void:
	if amount <= 0 or is_dead:
		return
	current_health = mini(max_health, current_health + amount)
	health_changed.emit(current_health, max_health)


func reset_health() -> void:
	is_dead = false
	_invuln_timer = 0.0
	current_health = max_health
	health_changed.emit(current_health, max_health)
