class_name TrainingDummy
extends CharacterBody3D
## Week 1 combat target for testing melee, ranged bolts, knockback, and damage feedback.

@export var dummy_name: String = "Training Dummy"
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
var _respawn_timer: float = 0.0
var _material: StandardMaterial3D


func _ready() -> void:
	_spawn_position = global_position
	if body_mesh.mesh and body_mesh.mesh.surface_get_material(0) is StandardMaterial3D:
		_material = (body_mesh.mesh.surface_get_material(0) as StandardMaterial3D).duplicate()
		body_mesh.set_surface_override_material(0, _material)

	health.health_changed.connect(_on_health_changed)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_on_health_changed(health.current_health, health.max_health)


func _physics_process(delta: float) -> void:
	if _hit_flash_timer > 0.0:
		_hit_flash_timer = maxf(0.0, _hit_flash_timer - delta)
		if _hit_flash_timer <= 0.0 and _material:
			_material.emission_enabled = false

	if health.is_dead:
		_respawn_timer -= delta
		if _respawn_timer <= 0.0:
			_respawn()
		return

	velocity.x = _knockback_velocity.x
	velocity.z = _knockback_velocity.z
	velocity.y = 0.0 if is_on_floor() else velocity.y - 24.0 * delta
	_knockback_velocity = _knockback_velocity.move_toward(Vector3.ZERO, knockback_friction * delta)
	move_and_slide()


func _on_health_changed(current: int, max_hp: int) -> void:
	hp_label.text = "%d / %d HP" % [current, max_hp]


func _on_damaged(amount: int, knockback: Vector3, _source_id: int) -> void:
	_knockback_velocity = knockback
	_hit_flash_timer = 0.12
	if _material:
		_material.emission_enabled = true
		_material.emission = Color(1.0, 0.9, 0.8)
		_material.emission_energy_multiplier = 2.0
	GameState.log_event("Hit %s for %d damage" % [dummy_name, amount])


func _on_died(_source_id: int) -> void:
	_respawn_timer = respawn_delay
	visual.visible = false
	hp_label.text = "Respawning..."
	hurtbox.set_deferred("monitorable", false)
	$CollisionShape3D.set_deferred("disabled", true)
	GameState.log_event("%s defeated! Respawning in %.0fs." % [dummy_name, respawn_delay])


func _respawn() -> void:
	global_position = _spawn_position
	_knockback_velocity = Vector3.ZERO
	health.reset_health()
	visual.visible = true
	hurtbox.set_deferred("monitorable", true)
	$CollisionShape3D.set_deferred("disabled", false)
