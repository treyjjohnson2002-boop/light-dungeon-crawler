extends Node
## Central autoload for combat SFX, UI chimes, and layered dynamic dungeon ambience.
## Uses pooled AudioStreamPlayer nodes with per-key rate limiting, pitch jitter,
## distance-aware attenuation, and dual-channel ambient crossfading so playback stays
## smooth and click-free across Desktop, iOS, and single-threaded Web PWA exports.

const SFX_POOL_SIZE: int = 16
const AMBIENT_POOL_SIZE: int = 3
const MIN_DB: float = -60.0
const CROSSFADE_SPEED: float = 1.15

const SFX_FILES: Dictionary = {
	# Casting & Ranged
	"cast_arcane": "res://assets/audio/sfx/cast_arcane.wav",
	"cast_fire": "res://assets/audio/sfx/cast_fire.wav",
	"cast_frost": "res://assets/audio/sfx/cast_frost.wav",
	"cast_lightning": "res://assets/audio/sfx/cast_lightning.wav",
	"cast_poison": "res://assets/audio/sfx/cast_poison.wav",
	"cast_enemy": "res://assets/audio/sfx/cast_enemy.wav",
	"bow_draw": "res://assets/audio/sfx/bow_draw.wav",
	"bow_release": "res://assets/audio/sfx/bow_release.wav",
	"spell_cycle": "res://assets/audio/sfx/spell_cycle.wav",
	# Melee Swings & Hits
	"swing_sword": "res://assets/audio/sfx/swing_sword.wav",
	"swing_heavy": "res://assets/audio/sfx/swing_heavy.wav",
	"swing_dagger": "res://assets/audio/sfx/swing_dagger.wav",
	"hit_melee": "res://assets/audio/sfx/hit_melee.wav",
	"hit_heavy": "res://assets/audio/sfx/hit_heavy.wav",
	"hit_arrow": "res://assets/audio/sfx/hit_arrow.wav",
	"hit_fire": "res://assets/audio/sfx/hit_fire.wav",
	"hit_frost": "res://assets/audio/sfx/hit_frost.wav",
	"hit_lightning": "res://assets/audio/sfx/hit_lightning.wav",
	"hit_poison": "res://assets/audio/sfx/hit_poison.wav",
	"hit_wall": "res://assets/audio/sfx/hit_wall.wav",
	"player_hurt": "res://assets/audio/sfx/player_hurt.wav",
	"enemy_death": "res://assets/audio/sfx/enemy_death.wav",
	"boss_slam": "res://assets/audio/sfx/boss_slam.wav",
	"boss_roar": "res://assets/audio/sfx/boss_roar.wav",
	# Movement, Loot, Dungeon & UI
	"footstep_stone": "res://assets/audio/sfx/footstep_stone.wav",
	"dash_whoosh": "res://assets/audio/sfx/dash_whoosh.wav",
	"jump_whoosh": "res://assets/audio/sfx/jump_whoosh.wav",
	"pickup_gold": "res://assets/audio/sfx/pickup_gold.wav",
	"pickup_item": "res://assets/audio/sfx/pickup_item.wav",
	"potion_drink": "res://assets/audio/sfx/potion_drink.wav",
	"chest_open": "res://assets/audio/sfx/chest_open.wav",
	"door_open": "res://assets/audio/sfx/door_open.wav",
	"gate_slide": "res://assets/audio/sfx/gate_slide.wav",
	"level_up": "res://assets/audio/sfx/level_up.wav",
	"room_clear": "res://assets/audio/sfx/room_clear.wav",
	"player_death": "res://assets/audio/sfx/player_death.wav",
	"ui_click": "res://assets/audio/sfx/ui_click.wav",
}

const AMBIENT_LOOP_FILES: Dictionary = {
	"cave": "res://assets/audio/ambient/amb_cave.wav",
	"ruins": "res://assets/audio/ambient/amb_ruins.wav",
	"fortress": "res://assets/audio/ambient/amb_fortress.wav",
	"citadel": "res://assets/audio/ambient/amb_citadel.wav",
	"boss": "res://assets/audio/ambient/amb_boss.wav",
	"torch_fire": "res://assets/audio/ambient/amb_torch_fire.wav",
}

const AMBIENT_ACCENT_FILES: Dictionary = {
	"env_drip": "res://assets/audio/ambient/env_drip.wav",
	"env_wind_gust": "res://assets/audio/ambient/env_wind_gust.wav",
	"env_stone_creak": "res://assets/audio/ambient/env_stone_creak.wav",
	"env_void_whisper": "res://assets/audio/ambient/env_void_whisper.wav",
}

var _sfx_streams: Dictionary = {}
var _ambient_streams: Dictionary = {}
var _accent_streams: Dictionary = {}

var _sfx_pool: Array = []
var _sfx_cursor: int = 0
var _accent_pool: Array = []
var _accent_cursor: int = 0
var _last_played_ms: Dictionary = {}

# Dual-channel crossfade for primary biome bed + layered fire & boss tension beds
var _amb_a: AudioStreamPlayer = null
var _amb_b: AudioStreamPlayer = null
var _amb_using_a: bool = true
var _amb_a_level: float = 0.0
var _amb_b_level: float = 0.0
var _current_bed_key: String = ""

var _fire_player: AudioStreamPlayer = null
var _fire_level: float = 0.0
var _fire_target: float = 0.0

var _boss_player: AudioStreamPlayer = null
var _boss_level: float = 0.0
var _boss_target: float = 0.0

var _active_theme: String = "menu_cave"
var _is_boss_active: bool = false
var _accent_timer: float = 3.2
var _pause_duck: float = 1.0
var _web_audio_nudged: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_streams()
	_build_players()
	if GameState.has_signal("audio_settings_changed"):
		GameState.audio_settings_changed.connect(_on_audio_settings_changed)
	_apply_ambient_volumes()


func _load_streams() -> void:
	for key in SFX_FILES.keys():
		var path: String = str(SFX_FILES[key])
		if ResourceLoader.exists(path):
			_sfx_streams[key] = load(path)

	for key in AMBIENT_LOOP_FILES.keys():
		var path: String = str(AMBIENT_LOOP_FILES[key])
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path) as AudioStream
			_ambient_streams[key] = _prepare_looping_stream(stream)

	for key in AMBIENT_ACCENT_FILES.keys():
		var path: String = str(AMBIENT_ACCENT_FILES[key])
		if ResourceLoader.exists(path):
			_accent_streams[key] = load(path)


func _prepare_looping_stream(stream: AudioStream) -> AudioStream:
	if stream is AudioStreamWAV:
		var wav: AudioStreamWAV = (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		var frame_count: int = int(round(wav.get_length() * float(maxi(1, wav.mix_rate))))
		if frame_count > 1:
			wav.loop_end = frame_count
		return wav
	return stream


func _build_players() -> void:
	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		p.bus = "Master"
		add_child(p)
		_sfx_pool.append(p)

	for i in range(AMBIENT_POOL_SIZE):
		var ap := AudioStreamPlayer.new()
		ap.name = "AmbientAccent_%d" % i
		ap.bus = "Master"
		add_child(ap)
		_accent_pool.append(ap)

	_amb_a = AudioStreamPlayer.new()
	_amb_a.name = "AmbientBedA"
	_amb_a.bus = "Master"
	_amb_a.volume_db = MIN_DB
	add_child(_amb_a)

	_amb_b = AudioStreamPlayer.new()
	_amb_b.name = "AmbientBedB"
	_amb_b.bus = "Master"
	_amb_b.volume_db = MIN_DB
	add_child(_amb_b)

	_fire_player = AudioStreamPlayer.new()
	_fire_player.name = "AmbientFireBed"
	_fire_player.bus = "Master"
	_fire_player.volume_db = MIN_DB
	add_child(_fire_player)

	_boss_player = AudioStreamPlayer.new()
	_boss_player.name = "AmbientBossBed"
	_boss_player.bus = "Master"
	_boss_player.volume_db = MIN_DB
	add_child(_boss_player)


func _input(event: InputEvent) -> void:
	# Ensure Web/iOS Safari starts looping ambient beds cleanly after the first user gesture
	if _web_audio_nudged:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey:
		if event.is_pressed():
			_web_audio_nudged = true
			_ensure_active_beds_playing()


func _ensure_active_beds_playing() -> void:
	if GameState.audio_muted or GameState.ambient_volume <= 0.001:
		return
	var active_bed: AudioStreamPlayer = _amb_a if _amb_using_a else _amb_b
	if active_bed and active_bed.stream != null and not active_bed.playing:
		active_bed.play()
	if _fire_target > 0.01 and _fire_player and _fire_player.stream != null and not _fire_player.playing:
		_fire_player.play()
	if _boss_target > 0.01 and _boss_player and _boss_player.stream != null and not _boss_player.playing:
		_boss_player.play()


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.1)
	var target_duck: float = 0.52 if get_tree().paused else 1.0
	_pause_duck = move_toward(_pause_duck, target_duck, dt * 3.0)

	# Smoothly crossfade primary biome bed
	var target_a: float = 1.0 if (_amb_using_a and not _current_bed_key.is_empty()) else 0.0
	var target_b: float = 1.0 if (not _amb_using_a and not _current_bed_key.is_empty()) else 0.0
	_amb_a_level = move_toward(_amb_a_level, target_a, dt * CROSSFADE_SPEED)
	_amb_b_level = move_toward(_amb_b_level, target_b, dt * CROSSFADE_SPEED)
	if _amb_a_level <= 0.001 and _amb_a and _amb_a.playing and target_a <= 0.0:
		_amb_a.stop()
	if _amb_b_level <= 0.001 and _amb_b and _amb_b.playing and target_b <= 0.0:
		_amb_b.stop()

	# Smoothly fade torch fire & boss tension layers
	_fire_level = move_toward(_fire_level, _fire_target, dt * CROSSFADE_SPEED)
	if _fire_level <= 0.001 and _fire_player and _fire_player.playing and _fire_target <= 0.0:
		_fire_player.stop()

	_boss_level = move_toward(_boss_level, _boss_target, dt * 0.9)
	if _boss_level <= 0.001 and _boss_player and _boss_player.playing and _boss_target <= 0.0:
		_boss_player.stop()

	_apply_ambient_volumes()
	_tick_ambient_accents(dt)


func _on_audio_settings_changed() -> void:
	if GameState.audio_muted:
		for p in _sfx_pool:
			if p.playing:
				p.stop()
		for ap in _accent_pool:
			if ap.playing:
				ap.stop()
	else:
		_ensure_active_beds_playing()
	_apply_ambient_volumes()


func _linear_to_safe_db(linear_gain: float) -> float:
	if linear_gain <= 0.0008:
		return MIN_DB
	return clampf(linear_to_db(linear_gain), MIN_DB, 6.0)


func _get_effective_sfx_gain() -> float:
	if GameState.audio_muted:
		return 0.0
	return clampf(GameState.master_volume * GameState.sfx_volume, 0.0, 1.5)


func _get_effective_ambient_gain() -> float:
	if GameState.audio_muted:
		return 0.0
	return clampf(GameState.master_volume * GameState.ambient_volume * _pause_duck, 0.0, 1.5)


func _apply_ambient_volumes() -> void:
	var amb_gain: float = _get_effective_ambient_gain()
	if _amb_a:
		_amb_a.volume_db = _linear_to_safe_db(_amb_a_level * amb_gain * 0.42)
	if _amb_b:
		_amb_b.volume_db = _linear_to_safe_db(_amb_b_level * amb_gain * 0.42)
	if _fire_player:
		_fire_player.volume_db = _linear_to_safe_db(_fire_level * amb_gain * 0.36)
	if _boss_player:
		_boss_player.volume_db = _linear_to_safe_db(_boss_level * amb_gain * 0.40)


# ---------------------------------------------------------------------------
# AMBIENT THEME MANAGEMENT
# ---------------------------------------------------------------------------

func set_ambient_theme(theme_id: String, is_boss: bool = false) -> void:
	_active_theme = theme_id
	_is_boss_active = is_boss

	var bed_key: String = "cave"
	var fire_lvl: float = 0.52
	match theme_id:
		"cave":
			bed_key = "cave"
			fire_lvl = 0.48
		"ruins":
			bed_key = "ruins"
			fire_lvl = 0.55
		"fortress":
			bed_key = "fortress"
			fire_lvl = 0.58
		"citadel":
			bed_key = "citadel"
			fire_lvl = 0.45
		"glacier":
			bed_key = "cave"
			fire_lvl = 0.22
		"volcano":
			bed_key = "citadel"
			fire_lvl = 0.88
		"sanctum":
			bed_key = "ruins"
			fire_lvl = 0.42
		"menu_cave":
			bed_key = "cave"
			fire_lvl = 0.72
		"trophy_hall":
			bed_key = "fortress"
			fire_lvl = 0.34
		"cabin_interior":
			bed_key = "fortress"
			fire_lvl = 0.68
		"cabin_yard":
			bed_key = "cave"
			fire_lvl = 0.24
		"victory_camp":
			bed_key = "cave"
			fire_lvl = 0.92
		_:
			bed_key = "cave"
			fire_lvl = 0.50

	if bed_key != _current_bed_key:
		_current_bed_key = bed_key
		_amb_using_a = not _amb_using_a
		var incoming: AudioStreamPlayer = _amb_a if _amb_using_a else _amb_b
		var stream: AudioStream = _ambient_streams.get(bed_key, null) as AudioStream
		if incoming and stream:
			incoming.stream = stream
			incoming.pitch_scale = 1.0
			if not GameState.audio_muted:
				incoming.play(randf_range(0.0, maxf(0.1, stream.get_length() * 0.5)))
			if _amb_using_a:
				_amb_a_level = maxf(_amb_a_level, 0.02)
			else:
				_amb_b_level = maxf(_amb_b_level, 0.02)
	else:
		_ensure_active_beds_playing()

	_fire_target = fire_lvl
	if _fire_player and _ambient_streams.has("torch_fire"):
		if _fire_player.stream == null:
			_fire_player.stream = _ambient_streams["torch_fire"]
		if _fire_target > 0.01 and not _fire_player.playing and not GameState.audio_muted:
			_fire_player.play(randf_range(0.0, 2.5))

	set_boss_ambience(is_boss)
	_accent_timer = randf_range(2.2, 4.8)


func set_boss_ambience(active: bool) -> void:
	_is_boss_active = active
	_boss_target = 0.85 if active else 0.0
	if active and _boss_player and _ambient_streams.has("boss"):
		if _boss_player.stream == null:
			_boss_player.stream = _ambient_streams["boss"]
		if not _boss_player.playing and not GameState.audio_muted:
			_boss_player.play()


func _tick_ambient_accents(delta: float) -> void:
	if get_tree().paused or GameState.audio_muted or GameState.ambient_volume <= 0.01:
		return
	_accent_timer -= delta
	if _accent_timer > 0.0:
		return

	var choices: Array = []
	match _active_theme:
		"cave":
			choices = ["env_drip", "env_drip", "env_wind_gust"]
			_accent_timer = randf_range(3.6, 7.2)
		"menu_cave":
			choices = ["env_drip", "env_drip", "env_wind_gust"]
			_accent_timer = randf_range(4.2, 8.2)
		"ruins":
			choices = ["env_drip", "env_stone_creak", "env_wind_gust"]
			_accent_timer = randf_range(4.2, 8.0)
		"fortress", "trophy_hall":
			choices = ["env_wind_gust", "env_stone_creak"]
			_accent_timer = randf_range(5.4, 10.5)
		"cabin_interior":
			choices = ["env_stone_creak", "env_wind_gust"]
			_accent_timer = randf_range(7.0, 13.0)
		"cabin_yard":
			choices = ["env_wind_gust"]
			_accent_timer = randf_range(5.5, 10.5)
		"citadel":
			choices = ["env_void_whisper", "env_void_whisper", "env_wind_gust", "env_stone_creak"]
			_accent_timer = randf_range(4.6, 9.2)
		"glacier":
			choices = ["env_wind_gust", "env_drip"]
			_accent_timer = randf_range(3.8, 7.6)
		"volcano":
			choices = ["env_stone_creak", "env_void_whisper"]
			_accent_timer = randf_range(4.4, 8.6)
		"sanctum":
			choices = ["env_drip", "env_wind_gust", "env_stone_creak"]
			_accent_timer = randf_range(4.0, 8.2)
		"victory_camp":
			choices = ["env_wind_gust"]
			_accent_timer = randf_range(6.5, 11.5)
		_:
			choices = ["env_wind_gust"]
			_accent_timer = randf_range(5.5, 9.5)

	if choices.is_empty():
		return
	var pick: String = str(choices[randi() % choices.size()])
	var stream: AudioStream = _accent_streams.get(pick, null) as AudioStream
	if stream == null or _accent_pool.is_empty():
		return

	var player: AudioStreamPlayer = _accent_pool[_accent_cursor] as AudioStreamPlayer
	_accent_cursor = (_accent_cursor + 1) % _accent_pool.size()
	player.stream = stream
	var base_gain: float = 0.28 if pick == "env_drip" else 0.24
	if _active_theme in ["menu_cave", "trophy_hall", "cabin_interior", "cabin_yard", "victory_camp"]:
		base_gain *= 0.85
	player.volume_db = _linear_to_safe_db(base_gain * _get_effective_ambient_gain() * randf_range(0.75, 1.10))
	player.pitch_scale = randf_range(0.84, 1.18) if pick == "env_drip" else randf_range(0.90, 1.10)
	player.play()


# ---------------------------------------------------------------------------
# SFX PLAYBACK API
# ---------------------------------------------------------------------------

func play_sfx(
	key: String,
	volume_mult: float = 1.0,
	pitch_base: float = 1.0,
	pitch_jitter: float = 0.06,
	min_interval_s: float = 0.045
) -> void:
	var sfx_gain: float = _get_effective_sfx_gain()
	if sfx_gain <= 0.001 or _sfx_pool.is_empty():
		return
	var stream: AudioStream = _sfx_streams.get(key, null) as AudioStream
	if stream == null:
		return

	var now_ms: int = Time.get_ticks_msec()
	if min_interval_s > 0.0:
		var last_ms: int = int(_last_played_ms.get(key, -100000))
		if float(now_ms - last_ms) < min_interval_s * 1000.0:
			return
	_last_played_ms[key] = now_ms

	var player: AudioStreamPlayer = _pick_sfx_player()
	player.stream = stream
	player.volume_db = _linear_to_safe_db(clampf(volume_mult * sfx_gain * 0.72, 0.0, 1.8))
	var jitter: float = randf_range(-pitch_jitter, pitch_jitter) if pitch_jitter > 0.0 else 0.0
	player.pitch_scale = clampf(pitch_base + jitter, 0.55, 1.85)
	player.play()


func play_sfx_at(
	key: String,
	world_pos: Vector3,
	volume_mult: float = 1.0,
	pitch_base: float = 1.0,
	pitch_jitter: float = 0.06,
	min_interval_s: float = 0.05
) -> void:
	var listener_pos: Vector3 = _get_listener_position()
	var dist: float = listener_pos.distance_to(world_pos)
	if dist > 34.0:
		return
	var atten: float = clampf(1.0 - maxf(0.0, dist - 5.5) / 26.0, 0.16, 1.0)
	play_sfx(key, volume_mult * atten, pitch_base, pitch_jitter, min_interval_s)


func _pick_sfx_player() -> AudioStreamPlayer:
	# Prefer a non-playing player first; otherwise round-robin
	for i in range(_sfx_pool.size()):
		var idx: int = (_sfx_cursor + i) % _sfx_pool.size()
		var candidate: AudioStreamPlayer = _sfx_pool[idx] as AudioStreamPlayer
		if not candidate.playing:
			_sfx_cursor = (idx + 1) % _sfx_pool.size()
			return candidate
	var fallback: AudioStreamPlayer = _sfx_pool[_sfx_cursor] as AudioStreamPlayer
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	return fallback


func _get_listener_position() -> Vector3:
	var players: Array = GameState.get_all_players()
	if not players.is_empty() and players[0] is Node3D:
		return (players[0] as Node3D).global_position
	var vp: Viewport = get_viewport()
	if vp:
		var cam: Camera3D = vp.get_camera_3d()
		if cam:
			return cam.global_position
	return Vector3.ZERO


# ---------------------------------------------------------------------------
# SEMANTIC GAMEPLAY HELPERS
# ---------------------------------------------------------------------------

func play_melee_swing(weapon_class: String, combo_step: int = 1, is_special: bool = false) -> void:
	var key: String = "swing_sword"
	var pitch: float = 1.0
	var vol: float = 0.85
	match weapon_class:
		"axe":
			key = "swing_heavy"
			pitch = 0.88 if (is_special or combo_step == 3) else (0.96 if combo_step == 1 else 1.04)
			vol = 0.98
		"dagger":
			key = "swing_dagger"
			pitch = 1.08 if is_special else (0.98 + float(combo_step) * 0.06)
			vol = 0.78
		_:
			key = "swing_heavy" if (is_special or combo_step == 3) else "swing_sword"
			pitch = 1.06 if combo_step == 2 else (0.94 if combo_step == 3 else 1.0)
			vol = 0.92 if (is_special or combo_step == 3) else 0.84
	play_sfx(key, vol, pitch, 0.05, 0.04)


func play_spell_cast(element_id: String, focus_kind: String = "ring", is_burst: bool = false) -> void:
	var key: String = "cast_arcane"
	match element_id:
		"fire":
			key = "cast_fire"
		"frost":
			key = "cast_frost"
		"lightning":
			key = "cast_lightning"
		"poison":
			key = "cast_poison"
		_:
			key = "cast_arcane"

	var pitch: float = 1.0
	var vol: float = 0.92
	if focus_kind == "staff":
		pitch = 0.90 if is_burst else 0.94
		vol = 1.05 if is_burst else 0.98
	elif focus_kind == "wand":
		pitch = 1.12 if not is_burst else 1.06
		vol = 0.82
	play_sfx(key, vol, pitch, 0.05, 0.05)


func play_enemy_cast(element_id: String, world_pos: Vector3, is_boss: bool = false) -> void:
	var key: String = "cast_enemy"
	match element_id:
		"fire":
			key = "cast_fire"
		"frost":
			key = "cast_frost"
		"lightning":
			key = "cast_lightning"
		"poison":
			key = "cast_poison"
	var pitch: float = 0.82 if is_boss else 0.94
	var vol: float = 0.95 if is_boss else 0.68
	play_sfx_at(key, world_pos, vol, pitch, 0.06, 0.08)


func play_hit_impact(damage_type: String, is_heavy: bool, world_pos: Vector3, is_arrow: bool = false) -> void:
	var key: String = "hit_melee"
	var vol: float = 0.95
	if is_arrow and damage_type == "arrow":
		key = "hit_arrow"
		vol = 0.88
	else:
		match damage_type:
			"fire":
				key = "hit_fire"
				vol = 1.0
			"frost":
				key = "hit_frost"
				vol = 0.92
			"lightning":
				key = "hit_lightning"
				vol = 0.95
			"poison":
				key = "hit_poison"
				vol = 0.88
			"arrow":
				key = "hit_arrow"
				vol = 0.88
			_:
				key = "hit_heavy" if is_heavy else "hit_melee"
				vol = 1.02 if is_heavy else 0.90
	play_sfx_at(key, world_pos, vol, 0.96 if is_heavy else 1.0, 0.07, 0.045)
