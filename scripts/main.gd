extends Node3D
## Main dungeon run scene controller (handles quick reset and scene boot).


func _ready() -> void:
	get_tree().paused = false
	add_child(SurrealPost.new())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart_level"):
		GameState.current_run_loop = 1
		GameState.runs_won_this_session = 0
		GameState.carried_run_state = {}
		get_tree().paused = false
		get_tree().reload_current_scene()
