extends Node3D
## Week 1 combat arena controller (handles quick reset and future level-loader hook).


func _ready() -> void:
	get_tree().paused = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart_level"):
		get_tree().paused = false
		get_tree().reload_current_scene()
