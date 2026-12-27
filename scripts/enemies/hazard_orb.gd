class_name HazardOrb
extends Node3D
## Patrolling dungeon hazard for testing player damage, knockback, and dash i-frames.

@export var patrol_offset: Vector3 = Vector3(8.0, 0.0, 0.0)
@export var patrol_speed: float = 1.6

var _origin: Vector3 = Vector3.ZERO
var _phase: float = 0.0


@onready var visual: MeshInstance3D = $Visual


func _ready() -> void:
	_origin = global_position
	LowPolyStylizer.upgrade_hazard_orb(self)


func _process(delta: float) -> void:
	_phase += delta * patrol_speed
	var t: float = (sin(_phase) + 1.0) * 0.5
	global_position = _origin.lerp(_origin + patrol_offset, t)
	if visual:
		visual.rotation.y += delta * 2.8
		visual.rotation.x = sin(_phase * 1.3) * 0.22
