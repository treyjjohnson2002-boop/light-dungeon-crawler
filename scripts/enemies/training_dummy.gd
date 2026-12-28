class_name TrainingDummy
extends CharacterBody3D
## Week 1 combat target for testing melee combos, elemental spells, knockback, and XP drops.

@export var dummy_name: String = "Training Dummy"
@export var xp_reward: int = 40
@export var respawn_delay: float = 3.0
@export var knockback_friction: float = 28.0

@onready var health: HealthComponent = $HealthComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var visual: Node3D = $Visual
@onready var body_mesh: MeshInstance3D = $Visual/BodyMesh
@onready var hp_label: Label3D = $HpLabel

var _spawn_position: Vector3 = Vector3.ZERO
var _knockback_velocity: Vector3 = Vector3.ZERO
var _hit_flash_timer: float = 0.0
var _chill_timer: float = 0.0
var _respawn_timer: float = 0.0
var _material: StandardMaterial3D


func _ready() -> void:
	add_to_group("enemies")
	_spawn_position = global_position
	if body_mesh.mesh and body_mesh.mesh.surface_get_material(0) is StandardMaterial3D:
		_material = (body_mesh.mesh.surface_get_material(0) as StandardMaterial3D).duplicate()
		body_mesh.set_surface_override_material(0, _material)

	health.health_changed.connect(_on_health_changed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_update_label()


func _physics_process(delta: float) -> void:
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if _hit_flash_timer <= 0.0:
			_refresh_status_visual()

	if _chill_timer > 0.0:
		_chill_timer = maxf(0.0, _chill_timer - delta)
		if _chill_timer <= 0.0:
			_refresh_status_visual()
			_update_label()

	if health.is_dead:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_respawn()
		return

	var chill_mult: float = 0.45 if _chill_timer > 0.0 else 1.0
	velocity.x = _knockback_velocity.x * chill_mult
	velocity.z = _knockback_velocity.z * chill_mult
	velocity.y = 0.0 if is_on_floor() else velocity.y - 24.0 * delta
	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, knockback_friction * delta)
	move_and_slide()


func apply_chill(duration: float) -> void:
	if health.is_dead:
		return
	_chill_timer = maxf(_chill_timer, duration)
	_refresh_status_visual()
	_update_label()
	GameState.log_event("%s chilled for %.1fs!" % [dummy_name, duration])


func _refresh_status_visual() -> void:
	if _material == null:
		return
	if _hit_flash_timer > 0.0:
		_material.emission_enabled = true
		_material.emission = Color(1.0, 0.9, 0.8)
		_material.emission_energy_multiplier = 2.0
	elif _chill_timer > 0.0:
		_material.emission_enabled = true
		_material.emission = Color(0.45, 0.88, 1.0)
		_material.emission_energy_multiplier = 1.1
	else:
		_material.emission_enabled = false


func _update_label() -> void:
	if health.is_dead:
		hp_label.text = "Respawning..."
	elif _chill_timer > 0.0:
		hp_label.text = "%d / %d HP [CHILLED]" % [health.current_health, health.max_health]
	else:
		hp_label.text = "%d / %d HP" % [health.current_health, health.max_health]


func _on_health_changed(_current: int, _max_hp: int) -> void:
	_update_label()


func _on_damaged(amount: int, knockback: Vector3, _source_id: int) -> void:
	_knockback_velocity = knockback
	_hit_flash_timer = 0.14
	_refresh_status_visual()
	DamageNumber.spawn(self, amount, 2.0)
	GameState.log_event("Hit %s for %d damage" % [dummy_name, amount])


func _on_died(_source_id: int) -> void:
	_respawn_timer = respawn_delay
	_chill_timer = 0.0
	visual.visible = false
	_update_label()
	hurtbox.set_deferred("monitorable", false)
	$CollisionShape3D.set_deferred("disabled", true)
	GameState.grant_xp(xp_reward)
	GameState.log_event("%s defeated! +%d XP" % [dummy_name, xp_reward])


func _respawn() -> void:
	global_position = _spawn_position
	_knockback_velocity = Vector3.ZERO
	_chill_timer = 0.0
	health.reset_health()
	visual.visible = true
	_refresh_status_visual()
	hurtbox.set_deferred("monitorable", true)
	$CollisionShape3D.set_deferred("disabled", false)
