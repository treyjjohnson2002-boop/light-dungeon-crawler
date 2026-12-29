extends Node3D
## Main dungeon run scene controller (handles quick reset and scene boot).


func _ready() -> void:
	get_tree().paused = false
	if GameState.is_mobile_platform():
		# iOS Safari WebGL2 (Metal ANGLE) can flood the viewport with a full-screen colored
		# wash when GL Compatibility RGBA16F bloom/glow combines with MSAA 3D and high-emission
		# rooms (e.g. Room 2's teal crystals). Disabling MSAA + bloom on mobile eliminates the
		# artifact and also improves iPhone frame rate significantly.
		var vp: Viewport = get_viewport()
		if vp:
			vp.msaa_3d = Viewport.MSAA_DISABLED
		var world_env: WorldEnvironment = get_node_or_null("WorldEnvironment") as WorldEnvironment
		if world_env and world_env.environment:
			world_env.environment.glow_enabled = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart_level"):
		GameState.current_run_loop = 1
		GameState.runs_won_this_session = 0
		GameState.carried_run_state = {}
		get_tree().paused = false
		get_tree().reload_current_scene()
