extends Node3D
## Main dungeon run scene controller (handles quick reset and scene boot).


func _ready() -> void:
	get_tree().paused = false
	if GameState.is_mobile_platform():
		# iOS Safari WebGL2 (Metal ANGLE) can intermittently black out or tint-flood the
		# 3D viewport when GL Compatibility allocates an offscreen RGBA16F HDR FBO / MSAA
		# resolve buffer or heavy directional shadow FBO alongside high-VFX rooms (e.g. Room 2).
		# Disabling MSAA, bloom, ACES tonemap, color adjustments, and directional shadow FBO
		# keeps 3D rendering directly in the default WebGL2 framebuffer (preserving contact
		# shadows) and improves iPhone frame rate significantly.
		var vp: Viewport = get_viewport()
		if vp:
			vp.msaa_3d = Viewport.MSAA_DISABLED
			vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			vp.use_hdr_2d = false
		var world_env: WorldEnvironment = get_node_or_null("WorldEnvironment") as WorldEnvironment
		if world_env and world_env.environment:
			GameState.apply_brightness_to_environment(world_env.environment, 1.08, 0.52)
		var dir_light: DirectionalLight3D = get_node_or_null("DirectionalLight3D") as DirectionalLight3D
		if dir_light:
			dir_light.shadow_enabled = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("restart_level"):
		GameState.current_run_loop = 1
		GameState.runs_won_this_session = 0
		GameState.carried_run_state = {}
		get_tree().paused = false
		get_tree().reload_current_scene()
