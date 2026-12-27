class_name CultistEnemy
extends EnemyBase
## Ranged dark caster that keeps medium distance, charges its staff orb,
## and launches glowing crimson bolts at the nearest player.

enum State { REPOSITION, CHARGE, COOLDOWN }

@export var preferred_min_range: float = 6.2
@export var preferred_max_range: float = 10.5
@export var charge_duration: float = 0.62
@export var attack_cooldown: float = 1.65
@export var bolt_damage: int = 14
@export var bolt_speed: float = 13.0
@export var projectile_scene: PackedScene = preload("res://scenes/combat/projectile.tscn")

@onready var staff_pivot: Node3D = $Visual/StaffPivot
@onready var staff_orb: MeshInstance3D = $Visual/StaffPivot/StaffOrbMesh
@onready var muzzle: Marker3D = $Visual/StaffPivot/Muzzle

var _state: State = State.REPOSITION
var _state_timer: float = 0.75
var _strafe_sign: float = 1.0
var _orb_mat: StandardMaterial3D


func _upgrade_visual_model() -> void:
	LowPolyStylizer.upgrade_cultist(self)


func _on_enemy_ready() -> void:
	_strafe_sign = 1.0 if randf() > 0.5 else -1.0
	_orb_mat = _duplicate_mesh_material(staff_orb)
	_state_timer = randf_range(0.55, 1.15)


func _on_difficulty_scaled(damage_mult: float) -> void:
	bolt_damage = maxi(1, int(round(bolt_damage * damage_mult)))


func _tick_ai(delta: float, target: Node3D) -> void:
	var spd_mult: float = get_speed_multiplier()
	if staff_orb:
		staff_orb.rotation.y += delta * (4.6 if _state == State.CHARGE else 1.8)

	if target == null:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
		staff_orb.scale = staff_orb.scale.lerp(Vector3.ONE, 8.0 * delta)
		return

	var to_target: Vector3 = target.global_position - global_position
	to_target.y = 0.0
	var dist: float = to_target.length()
	var dir: Vector3 = to_target.normalized() if dist > 0.001 else _facing_dir
	_face_direction(dir, delta)

	match _state:
		State.REPOSITION, State.COOLDOWN:
			var move_dir: Vector3 = Vector3.ZERO
			if dist > preferred_max_range:
				move_dir = dir
			elif dist < preferred_min_range:
				move_dir = -dir * 0.85
			else:
				var strafe: Vector3 = Vector3(-dir.z, 0.0, dir.x) * _strafe_sign
				move_dir = strafe * 0.6

			velocity.x = move_dir.x * move_speed * spd_mult
			velocity.z = move_dir.z * move_speed * spd_mult
			staff_orb.scale = staff_orb.scale.lerp(Vector3.ONE, 8.0 * delta)
			staff_pivot.rotation = staff_pivot.rotation.lerp(Vector3.ZERO, 8.0 * delta)

			_state_timer -= delta * spd_mult
			if _state_timer <= 0.0 and dist <= preferred_max_range + 3.5:
				_state = State.CHARGE
				_state_timer = charge_duration

		State.CHARGE:
			velocity.x = move_toward(velocity.x, 0.0, 24.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 24.0 * delta)
			_state_timer -= delta * spd_mult
			var t: float = 1.0 - clampf(_state_timer / maxf(0.01, charge_duration), 0.0, 1.0)
			staff_orb.scale = Vector3.ONE * (1.0 + t * 1.15)
			staff_pivot.rotation = Vector3(-0.35 * t, 0.0, 0.0)
			if _orb_mat:
				_orb_mat.emission_energy_multiplier = 2.0 + t * 3.5
			if _state_timer <= 0.0:
				_fire_bolt(dir)
				_strafe_sign *= -1.0 if randf() > 0.4 else 1.0
				_state = State.COOLDOWN
				_state_timer = attack_cooldown


func _fire_bolt(aim_dir: Vector3) -> void:
	if projectile_scene == null:
		return
	var bolt: Projectile = projectile_scene.instantiate() as Projectile
	get_tree().current_scene.add_child(bolt)
	bolt.global_position = muzzle.global_position
	var spell_cfg: Dictionary = {
		"id": "cultist_bolt",
		"color": Color(0.95, 0.22, 0.48, 1.0),
		"speed": bolt_speed,
		"lifetime": 2.4,
		"knockback": 4.2,
		"scale_mult": 1.25,
	}
	bolt.setup(aim_dir, "enemy", 0, bolt_damage, spell_cfg)
	if _orb_mat:
		_orb_mat.emission_energy_multiplier = 2.0
