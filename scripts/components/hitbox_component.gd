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
@export var damage_type: String = "physical"
@export var status_duration: float = 0.0
@export var status_tick_damage: int = 0
@export var secondary_damage_type: String = ""
@export var secondary_status_duration: float = 0.0
@export var secondary_status_tick_damage: int = 0
var is_crit: bool = false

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

	if hurtbox.receive_hit(damage, knockback_dir * knockback_force, owner_id, damage_type):
		if one_hit_per_activation:
			_hit_targets.append(hurtbox)
		var victim: Node = hurtbox.get_parent()
		if is_crit and hurtbox.team != "player" and victim is Node3D:
			DamageNumber.spawn_text(victim as Node3D, "CRIT!", 2.55, Color(1.0, 0.62, 0.14), 1.15)
			GameState.request_camera_shake(0.08, 0.09)
		if damage_type != "physical":
			if victim and victim.has_method("apply_elemental_effect"):
				victim.apply_elemental_effect(damage_type, status_duration, status_tick_damage)
			var scene_root: Node = get_tree().current_scene
			if scene_root:
				ElementalVFX.spawn_impact_burst(scene_root, hurtbox.global_position, damage_type, 0.72)
			SoundManager.play_hit_impact(damage_type, knockback_force >= 9.0 or is_crit, hurtbox.global_position)
		elif hurtbox.team != "player":
			SoundManager.play_hit_impact("physical", knockback_force >= 9.0 or is_crit, hurtbox.global_position)
		if secondary_damage_type != "" and secondary_damage_type != "physical" and secondary_damage_type != damage_type:
			if victim and victim.has_method("apply_elemental_effect"):
				victim.apply_elemental_effect(secondary_damage_type, secondary_status_duration, secondary_status_tick_damage)
			var sec_root: Node = get_tree().current_scene
			if sec_root:
				ElementalVFX.spawn_impact_burst(sec_root, hurtbox.global_position + Vector3(0.0, 0.12, 0.0), secondary_damage_type, 0.56)
		landed_hit.emit(hurtbox, damage)
