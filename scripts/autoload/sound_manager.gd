extends Node
## Central autoload for combat SFX, UI chimes, and layered dynamic dungeon ambience.
## Uses pooled AudioStreamPlayer nodes with per-key rate limiting, pitch jitter,
## distance-aware attenuation, and dual-channel ambient crossfading so playback stays
## smooth and click-free across Desktop, iOS, and single-threaded Web PWA exports.

const SFX_POOL_SIZE: int = 24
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
	"cast_void": "res://assets/audio/sfx/cast_void.wav",
	"charge_arcane": "res://assets/audio/sfx/charge_arcane.wav",
	"charge_fire": "res://assets/audio/sfx/charge_fire.wav",
	"charge_frost": "res://assets/audio/sfx/charge_frost.wav",
	"charge_lightning": "res://assets/audio/sfx/charge_lightning.wav",
	"charge_poison": "res://assets/audio/sfx/charge_poison.wav",
	"charge_void": "res://assets/audio/sfx/charge_void.wav",
	"cast_enemy": "res://assets/audio/sfx/cast_enemy.wav",
	"enemy_windup_melee": "res://assets/audio/sfx/enemy_windup_melee.wav",
	"enemy_windup_heavy": "res://assets/audio/sfx/enemy_windup_heavy.wav",
	"enemy_windup_spell": "res://assets/audio/sfx/enemy_windup_spell.wav",
	"spell_hit_wall": "res://assets/audio/sfx/spell_hit_wall.wav",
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
	"hit_void": "res://assets/audio/sfx/hit_void.wav",
	"hit_wall": "res://assets/audio/sfx/hit_wall.wav",
	"player_hurt": "res://assets/audio/sfx/player_hurt.wav",
	"enemy_death": "res://assets/audio/sfx/enemy_death.wav",
	"enemy_death_bone": "res://assets/audio/sfx/enemy_death_bone.wav",
	"enemy_death_chitin": "res://assets/audio/sfx/enemy_death_chitin.wav",
	"enemy_death_stone": "res://assets/audio/sfx/enemy_death_stone.wav",
	"enemy_death_void": "res://assets/audio/sfx/enemy_death_void.wav",
	"enemy_hurt_bone": "res://assets/audio/sfx/enemy_hurt_bone.wav",
	"enemy_hurt_flesh": "res://assets/audio/sfx/enemy_hurt_flesh.wav",
	"enemy_hurt_chitin": "res://assets/audio/sfx/enemy_hurt_chitin.wav",
	"enemy_hurt_stone": "res://assets/audio/sfx/enemy_hurt_stone.wav",
	"enemy_hurt_void": "res://assets/audio/sfx/enemy_hurt_void.wav",
	"enemy_voice_skeleton": "res://assets/audio/sfx/enemy_voice_skeleton.wav",
	"enemy_voice_spider": "res://assets/audio/sfx/enemy_voice_spider.wav",
	"enemy_voice_goblin": "res://assets/audio/sfx/enemy_voice_goblin.wav",
	"enemy_voice_hound": "res://assets/audio/sfx/enemy_voice_hound.wav",
	"enemy_voice_cultist": "res://assets/audio/sfx/enemy_voice_cultist.wav",
	"enemy_voice_brute": "res://assets/audio/sfx/enemy_voice_brute.wav",
	"enemy_voice_void": "res://assets/audio/sfx/enemy_voice_void.wav",
	"enemy_step_heavy": "res://assets/audio/sfx/enemy_step_heavy.wav",
	"enemy_step_chitin": "res://assets/audio/sfx/enemy_step_chitin.wav",
	"enemy_bite_snap": "res://assets/audio/sfx/enemy_bite_snap.wav",
	"boss_slam": "res://assets/audio/sfx/boss_slam.wav",
	"boss_roar": "res://assets/audio/sfx/boss_roar.wav",
	# Movement, Loot, Dungeon & UI
	"footstep_stone": "res://assets/audio/sfx/footstep_stone.wav",
	"footstep_stone_2": "res://assets/audio/sfx/footstep_stone_2.wav",
	"footstep_wood": "res://assets/audio/sfx/footstep_wood.wav",
	"footstep_wood_2": "res://assets/audio/sfx/footstep_wood_2.wav",
	"footstep_grass": "res://assets/audio/sfx/footstep_grass.wav",
	"footstep_grass_2": "res://assets/audio/sfx/footstep_grass_2.wav",
	"land_stone": "res://assets/audio/sfx/land_stone.wav",
	"land_soft": "res://assets/audio/sfx/land_soft.wav",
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

const MUSIC_LOOP_FILES: Dictionary = {
	"tavern": "res://assets/audio/music/bgm_tavern.wav",
	"dungeon": "res://assets/audio/music/bgm_dungeon.wav",
	"boss": "res://assets/audio/music/bgm_boss.wav",
	"victory": "res://assets/audio/music/bgm_victory.wav",
}

var _sfx_streams: Dictionary = {}
var _ambient_streams: Dictionary = {}
var _accent_streams: Dictionary = {}
var _music_streams: Dictionary = {}

var _sfx_pool: Array = []
var _sfx_cursor: int = 0
var _charge_player: AudioStreamPlayer = null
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

# Dual-channel crossfade for background music tracks
var _music_a: AudioStreamPlayer = null
var _music_b: AudioStreamPlayer = null
var _music_using_a: bool = true
var _music_a_level: float = 0.0
var _music_b_level: float = 0.0
var _current_music_key: String = ""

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
		else:
			var abs_p: String = ProjectSettings.globalize_path(path)
			if FileAccess.file_exists(abs_p):
				var wav: AudioStreamWAV = AudioStreamWAV.load_from_file(abs_p)
				if wav != null:
					_sfx_streams[key] = wav

	for key in AMBIENT_LOOP_FILES.keys():
		var path: String = str(AMBIENT_LOOP_FILES[key])
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path) as AudioStream
			_ambient_streams[key] = _prepare_looping_stream(stream)

	for key in AMBIENT_ACCENT_FILES.keys():
		var path: String = str(AMBIENT_ACCENT_FILES[key])
		if ResourceLoader.exists(path):
			_accent_streams[key] = load(path)

	for key in MUSIC_LOOP_FILES.keys():
		var path: String = str(MUSIC_LOOP_FILES[key])
		var stream: AudioStream = null
		if ResourceLoader.exists(path):
			stream = load(path) as AudioStream
		else:
			var abs_p: String = ProjectSettings.globalize_path(path)
			if FileAccess.file_exists(abs_p):
				stream = AudioStreamWAV.load_from_file(abs_p)
		if stream != null:
			_music_streams[key] = _prepare_looping_stream(stream)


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

	_charge_player = AudioStreamPlayer.new()
	_charge_player.name = "SpellChargePlayer"
	_charge_player.bus = "Master"
	add_child(_charge_player)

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

	_music_a = AudioStreamPlayer.new()
	_music_a.name = "MusicPlayerA"
	_music_a.bus = "Master"
	_music_a.volume_db = MIN_DB
	add_child(_music_a)

	_music_b = AudioStreamPlayer.new()
	_music_b.name = "MusicPlayerB"
	_music_b.bus = "Master"
	_music_b.volume_db = MIN_DB
	add_child(_music_b)


func _input(event: InputEvent) -> void:
	# Ensure Web/iOS Safari starts looping ambient beds cleanly after the first user gesture
	if _web_audio_nudged:
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey:
		if event.is_pressed():
			_web_audio_nudged = true
			_ensure_active_beds_playing()


func _ensure_active_beds_playing() -> void:
	if GameState.audio_muted:
		return
	if GameState.ambient_volume > 0.001:
		var active_bed: AudioStreamPlayer = _amb_a if _amb_using_a else _amb_b
		if active_bed and active_bed.stream != null and not active_bed.playing:
			active_bed.play()
		if _fire_target > 0.01 and _fire_player and _fire_player.stream != null and not _fire_player.playing:
			_fire_player.play()
		if _boss_target > 0.01 and _boss_player and _boss_player.stream != null and not _boss_player.playing:
			_boss_player.play()
	if GameState.music_volume > 0.001:
		var active_mus: AudioStreamPlayer = _music_a if _music_using_a else _music_b
		if active_mus and active_mus.stream != null and not active_mus.playing:
			active_mus.play()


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

	# Smoothly crossfade background music tracks
	var m_target_a: float = 1.0 if (_music_using_a and not _current_music_key.is_empty()) else 0.0
	var m_target_b: float = 1.0 if (not _music_using_a and not _current_music_key.is_empty()) else 0.0
	_music_a_level = move_toward(_music_a_level, m_target_a, dt * 0.85)
	_music_b_level = move_toward(_music_b_level, m_target_b, dt * 0.85)
	if _music_a_level <= 0.001 and _music_a and _music_a.playing and m_target_a <= 0.0:
		_music_a.stop()
	if _music_b_level <= 0.001 and _music_b and _music_b.playing and m_target_b <= 0.0:
		_music_b.stop()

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


func _get_effective_music_gain() -> float:
	if GameState.audio_muted:
		return 0.0
	return clampf(GameState.master_volume * GameState.music_volume * _pause_duck, 0.0, 1.5)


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
	var mus_gain: float = _get_effective_music_gain()
	if _music_a:
		_music_a.volume_db = _linear_to_safe_db(_music_a_level * mus_gain * 0.44)
	if _music_b:
		_music_b.volume_db = _linear_to_safe_db(_music_b_level * mus_gain * 0.44)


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


func _resolve_music_key(theme_id: String, is_boss: bool) -> String:
	if theme_id == "victory_camp":
		return "victory"
	if is_boss:
		return "boss"
	if theme_id in ["menu_cave", "trophy_hall", "cabin_interior", "cabin_yard"]:
		return "tavern"
	return "dungeon"


func set_music_track(track_key: String) -> void:
	if track_key == _current_music_key:
		_ensure_active_beds_playing()
		return
	var stream: AudioStream = _music_streams.get(track_key, null) as AudioStream
	if stream == null:
		return
	_current_music_key = track_key
	_music_using_a = not _music_using_a
	var incoming: AudioStreamPlayer = _music_a if _music_using_a else _music_b
	if incoming:
		incoming.stream = stream
		incoming.pitch_scale = 1.0
		if not GameState.audio_muted:
			incoming.play()
		if _music_using_a:
			_music_a_level = maxf(_music_a_level, 0.02)
		else:
			_music_b_level = maxf(_music_b_level, 0.02)


func set_boss_ambience(active: bool) -> void:
	_is_boss_active = active
	_boss_target = 0.85 if active else 0.0
	if active and _boss_player and _ambient_streams.has("boss"):
		if _boss_player.stream == null:
			_boss_player.stream = _ambient_streams["boss"]
		if not _boss_player.playing and not GameState.audio_muted:
			_boss_player.play()
	set_music_track(_resolve_music_key(_active_theme, active))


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


func play_spell_charge(element_id: String, focus_kind: String = "ring", is_burst: bool = false) -> void:
	if _charge_player == null or GameState.audio_muted:
		return
	var key: String = "charge_arcane"
	match element_id:
		"fire":
			key = "charge_fire"
		"frost":
			key = "charge_frost"
		"lightning":
			key = "charge_lightning"
		"poison":
			key = "charge_poison"
		"void":
			key = "charge_void"
		_:
			key = "charge_arcane"
	var stream: AudioStream = _sfx_streams.get(key, null) as AudioStream
	if stream == null:
		return
	var vol: float = 0.72 if focus_kind == "staff" else (0.62 if focus_kind == "wand" else 0.66)
	if is_burst:
		vol += 0.08
	var eff_vol: float = clampf(vol * GameState.master_volume * GameState.sfx_volume, 0.0, 1.5)
	if eff_vol <= 0.001:
		return
	var pitch: float = (0.92 if is_burst else 1.0) + randf_range(-0.04, 0.04)
	if element_id == "poison":
		pitch -= 0.10
	if focus_kind == "wand":
		pitch += 0.06
	_charge_player.stop()
	_charge_player.stream = stream
	_charge_player.volume_db = linear_to_db(eff_vol)
	_charge_player.pitch_scale = clampf(pitch, 0.70, 1.35)
	_charge_player.play()


func stop_spell_charge() -> void:
	if _charge_player != null and _charge_player.playing:
		_charge_player.stop()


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
		"void":
			key = "cast_void"
		_:
			key = "cast_arcane"

	var pitch: float = 0.90 if element_id == "poison" else 1.0
	var vol: float = 0.92
	if focus_kind == "staff":
		pitch *= (0.90 if is_burst else 0.94)
		vol = 1.05 if is_burst else 0.98
	elif focus_kind == "wand":
		pitch *= (1.06 if not is_burst else 1.02)
		vol = 0.82
	play_sfx(key, vol, pitch, 0.05, 0.05)


func play_enemy_windup(kind: String, world_pos: Vector3, is_boss: bool = false) -> void:
	var key: String = "enemy_windup_melee"
	match kind:
		"heavy", "slam":
			key = "enemy_windup_heavy"
		"spell", "cast":
			key = "enemy_windup_spell"
		_:
			key = "enemy_windup_melee"
	var pitch: float = 0.78 if is_boss else 0.88
	var vol: float = 0.86 if is_boss else 0.66
	play_sfx_at(key, world_pos, vol, pitch, 0.05, 0.12)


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
		"void":
			key = "cast_void"
	var pitch: float = 0.78 if is_boss else 0.86
	var vol: float = 0.95 if is_boss else 0.72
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
			"void":
				key = "hit_void"
				vol = 0.96
			"arrow":
				key = "hit_arrow"
				vol = 0.88
			_:
				key = "hit_heavy" if is_heavy else "hit_melee"
				vol = 1.02 if is_heavy else 0.90
	play_sfx_at(key, world_pos, vol, 0.96 if is_heavy else 1.0, 0.07, 0.045)


func play_footstep(surface: String = "stone", step_alt: bool = false, is_sprinting: bool = false) -> void:
	var key: String = "footstep_stone_2" if step_alt else "footstep_stone"
	var vol: float = 0.54 if is_sprinting else 0.42
	var pitch: float = 1.04 if is_sprinting else 0.98
	match surface:
		"wood":
			key = "footstep_wood_2" if step_alt else "footstep_wood"
			vol = 0.48 if is_sprinting else 0.36
			pitch = 1.05 if is_sprinting else 1.0
		"grass":
			key = "footstep_grass_2" if step_alt else "footstep_grass"
			vol = 0.44 if is_sprinting else 0.34
			pitch = 1.06 if is_sprinting else 1.0
	play_sfx(key, vol, pitch, 0.06, 0.14)


func play_landing(surface: String = "stone", impact_strength: float = 1.0) -> void:
	var s: float = clampf(impact_strength, 0.55, 1.30)
	var key: String = "land_stone"
	var vol: float = 0.64 * s
	var pitch: float = 0.98
	if surface == "wood":
		key = "land_soft"
		vol = 0.56 * s
		pitch = 1.04
	elif surface == "grass":
		key = "land_soft"
		vol = 0.52 * s
		pitch = 0.94
	play_sfx(key, vol, pitch, 0.05, 0.14)


func play_enemy_hurt(profile: String, world_pos: Vector3, is_boss: bool = false) -> void:
	var key: String = "enemy_hurt_flesh"
	var pitch: float = 0.80 if is_boss else 1.0
	match profile:
		"bone":
			key = "enemy_hurt_bone"
			pitch = 0.80 if is_boss else 1.02
		"chitin":
			key = "enemy_hurt_chitin"
			pitch = 0.78 if is_boss else 1.0
		"stone":
			key = "enemy_hurt_stone"
			pitch = 0.82 if is_boss else 1.0
		"void":
			key = "enemy_hurt_void"
			pitch = 0.80 if is_boss else 0.98
		"goblin":
			key = "enemy_hurt_flesh"
			pitch = 1.12
		"hound":
			key = "enemy_hurt_flesh"
			pitch = 0.88
		"brute":
			key = "enemy_hurt_flesh"
			pitch = 0.76
		"cultist":
			key = "enemy_hurt_flesh"
			pitch = 0.96
	var vol: float = 0.72 if is_boss else 0.58
	play_sfx_at(key, world_pos, vol, pitch, 0.08, 0.13)


func play_enemy_death(profile: String, world_pos: Vector3, is_boss: bool = false) -> void:
	var key: String = "enemy_death"
	match profile:
		"bone":
			key = "enemy_death_bone"
		"chitin":
			key = "enemy_death_chitin"
		"stone":
			key = "enemy_death_stone"
		"void":
			key = "enemy_death_void"
	if is_boss:
		play_sfx_at("boss_roar", world_pos, 1.0, 0.76, 0.03, 0.2)
		play_sfx_at(key, world_pos, 1.0, 0.74, 0.04, 0.08)
		return
	play_sfx_at(key, world_pos, 0.86, 1.0, 0.09, 0.06)
	if profile in ["goblin", "hound", "brute"]:
		play_enemy_voice(profile, world_pos, false, 0.58)


func play_enemy_voice(profile: String, world_pos: Vector3, is_boss: bool = false, volume_mult: float = 1.0) -> void:
	var key: String = "enemy_voice_brute"
	match profile:
		"bone":
			key = "enemy_voice_skeleton"
		"chitin":
			key = "enemy_voice_spider"
		"goblin":
			key = "enemy_voice_goblin"
		"hound":
			key = "enemy_voice_hound"
		"cultist":
			key = "enemy_voice_cultist"
		"void":
			key = "enemy_voice_void"
		"stone", "brute":
			key = "enemy_voice_brute"
	var pitch: float = 0.74 if is_boss else 0.98
	var vol: float = (0.86 if is_boss else 0.62) * volume_mult
	play_sfx_at(key, world_pos, vol, pitch, 0.08, 0.42)


func play_enemy_step(profile: String, world_pos: Vector3, is_boss: bool = false) -> void:
	var listener_pos: Vector3 = _get_listener_position()
	var dist: float = listener_pos.distance_to(world_pos)
	if is_boss or profile in ["brute", "stone"]:
		if dist > 26.0:
			return
		var vol: float = 0.56 if is_boss else 0.36
		var pitch: float = 0.82 if is_boss else 0.98
		play_sfx_at("enemy_step_heavy", world_pos, vol, pitch, 0.07, 0.24)
	elif profile == "chitin":
		if dist > 16.0:
			return
		play_sfx_at("enemy_step_chitin", world_pos, 0.34, 1.0, 0.10, 0.22)
	elif profile == "bone":
		if dist > 13.0:
			return
		play_sfx_at("enemy_hurt_bone", world_pos, 0.17, 1.18, 0.10, 0.32)
	elif profile in ["goblin", "hound"]:
		if dist > 13.0:
			return
		play_sfx_at("footstep_stone_2", world_pos, 0.20, 1.12, 0.10, 0.30)
