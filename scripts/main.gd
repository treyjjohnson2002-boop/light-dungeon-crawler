extends Node3D
## Main dungeon run scene controller (handles quick reset and scene boot).


func _ready() -> void:
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart_level"):
		get_tree().paused = false
		get_tree().reload_current_scene()
