class_name CultistEnemy
extends EnemyBase
## Ranged dark caster that keeps medium distance, charges its staff orb,
## and launches glowing bolts at the nearest player.
## Variants:
## - "base": Crimson Cultist (Arcane crimson bolts)
## - "storm": Storm Warlock (Lightning — horned storm cowl, crackling Lightning Bolts with tendrils)
## - "plague": Plague Acolyte (Poison — beaked plague mask, dripping acid Poison Bolts)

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


func _apply_variant_config() -> void:
	trophy_category = "cultist"
	if variant_id == "storm":
		enemy_name = "Storm Warlock"
		element_type = "lightning"
		bolt_speed = 17.5
		xp_reward = 55
	elif variant_id == "plague":
		enemy_name = "Plague Acolyte"
		element_type = "poison"
		bolt_speed = 13.8
		xp_reward = 55


func _upgrade_visual_model() -> void:
	LowPolyStylizer.upgrade_cultist(self, variant_id)
	HumanoidEnemies.humanize_cultist(self, variant_id)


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
			var move_scale: float = 1.0
			if dist > preferred_max_range:
				move_dir = dir
			elif dist < preferred_min_range:
				move_dir = -dir
				move_scale = 0.85
			else:
				var strafe: Vector3 = Vector3(-dir.z, 0.0, dir.x) * _strafe_sign
				move_dir = strafe
				move_scale = 0.6

			var steer: Vector3 = compute_avoidance_direction(move_dir, delta, 2.3, 0.42)
			velocity.x = steer.x * move_speed * move_scale * spd_mult
			velocity.z = steer.z * move_speed * move_scale * spd_mult
			staff_orb.scale = staff_orb.scale.lerp(Vector3.ONE, 8.0 * delta)
			staff_pivot.rotation = staff_pivot.rotation.lerp(Vector3.ZERO, 8.0 * delta)

			_state_timer -= delta * spd_mult
			if _state_timer <= 0.0 and dist <= preferred_max_range + 3.5:
				_state = State.CHARGE
				_state_timer = charge_duration
				SoundManager.play_enemy_windup("spell", global_position, false)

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
	if variant_id == "storm":
		spell_cfg = {
			"id": "lightning",
			"color": Color(0.62, 0.24, 1.0, 1.0),
			"speed": bolt_speed,
			"lifetime": 2.2,
			"knockback": 4.5,
			"shock_duration": 1.6,
		}
	elif variant_id == "plague":
		spell_cfg = {
			"id": "poison",
			"color": Color(0.36, 0.98, 0.24, 1.0),
			"speed": bolt_speed,
			"lifetime": 2.5,
			"knockback": 3.8,
			"poison_duration": 4.2,
			"poison_dps": 4,
		}
	bolt.setup(aim_dir, "enemy", 0, bolt_damage, spell_cfg)
	SoundManager.play_enemy_cast(str(spell_cfg.get("id", "cultist_bolt")), global_position, false)
	if _orb_mat:
		_orb_mat.emission_energy_multiplier = 2.0
