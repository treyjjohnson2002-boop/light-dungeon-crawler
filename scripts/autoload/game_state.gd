extends Node
## Central registry for active players, difficulty tiers, persistent gold treasury,
## starter item unlocks, cosmetics, and run signals.
## Uses a peer_id dictionary from day 1 so co-op can plug in cleanly later.

signal player_registered(peer_id: int, player: Node3D)
signal player_unregistered(peer_id: int)
signal player_health_changed(peer_id: int, current: int, max_hp: int)
signal player_died(peer_id: int)
signal player_xp_changed(peer_id: int, current_xp: int, xp_to_next: int, level: int)
signal player_leveled_up(peer_id: int, new_level: int)
signal player_element_changed(peer_id: int, element_id: String, label: String, color: Color)
signal combat_event(message: String)
signal zone_changed(zone_index: int, total_zones: int, zone_name: String, enemies_remaining: int)
signal enemies_remaining_changed(remaining: int, total: int)
signal room_cleared(zone_index: int, zone_name: String, next_zone_name: String)
signal boss_health_changed(boss_name: String, current: int, max_hp: int, phase: int, is_visible: bool, status_note: String)
signal camera_shake_requested(intensity: float, duration: float)
signal victory_reached(zones_cleared: int)
signal player_inventory_changed(peer_id: int, snapshot: Dictionary)
signal difficulty_changed(tier: int, info: Dictionary)
signal difficulty_select_requested(newly_unlocked_tier: int, can_continue_gear: bool)
signal run_next_difficulty_chosen(tier: int, keep_gear: bool)
signal meta_progress_changed
signal trophy_kill_recorded(category_id: String, new_count: int)
signal camera_mode_changed(is_first_person: bool)
signal merchant_open_requested(merchant_name: String)
signal victory_menu_requested
signal touch_controls_changed(enabled: bool)
signal audio_settings_changed
signal camera_settings_changed
signal visual_settings_changed

const PROGRESS_PATH: String = "user://dungeon_progress.json"
const TOTAL_RUN_ROOMS: int = 13
const BASE_INVENTORY_SLOTS: int = 12
const BACKPACK_SLOTS_PER_LEVEL: int = 6
const BACKPACK_UPGRADE_COSTS: Array = [350, 750]

const DIFFICULTY_TIERS: Array = [
	{
		"tier": 1,
		"name": "Adventurer",
		"color": Color(0.62, 0.92, 1.0, 1.0),
		"hp_mult": 1.0,
		"damage_mult": 1.0,
		"speed_mult": 1.0,
		"reward_mult": 1.0,
		"gear_bonus": 0.0,
		"summary": "Standard dungeon challenge (1.0x Enemy HP & DMG)",
	},
	{
		"tier": 2,
		"name": "Veteran",
		"color": Color(0.45, 0.95, 0.55, 1.0),
		"hp_mult": 1.45,
		"damage_mult": 1.25,
		"speed_mult": 1.1,
		"reward_mult": 1.35,
		"gear_bonus": 0.12,
		"summary": "1.45x HP, 1.25x DMG, +10% Speed | +35% Gold/XP & better gear",
	},
	{
		"tier": 3,
		"name": "Nightmare",
		"color": Color(0.86, 0.48, 1.0, 1.0),
		"hp_mult": 2.0,
		"damage_mult": 1.55,
		"speed_mult": 1.18,
		"reward_mult": 1.75,
		"gear_bonus": 0.24,
		"summary": "2.0x HP, 1.55x DMG, +18% Speed | +75% Gold/XP & Epic drops",
	},
	{
		"tier": 4,
		"name": "Torment",
		"color": Color(1.0, 0.42, 0.22, 1.0),
		"hp_mult": 2.75,
		"damage_mult": 1.95,
		"speed_mult": 1.25,
		"reward_mult": 2.25,
		"gear_bonus": 0.35,
		"summary": "2.75x HP, 1.95x DMG, +25% Speed | 2.25x Gold/XP & max loot",
	},
]

const STARTER_SHOP: Array = [
	{
		"id": "starter_potions",
		"name": "Alchemist's Satchel",
		"item_id": "health_potion",
		"qty": 2,
		"cost": 250,
		"description": "Start every run with +2 extra Health Potions",
	},
	{
		"id": "starter_elixir",
		"name": "Fury Flask",
		"item_id": "fury_elixir",
		"qty": 1,
		"cost": 340,
		"description": "Start every run with 1 Fury Elixir (+45% DMG)",
	},
	{
		"id": "starter_blade",
		"name": "Tempered Blade",
		"item_id": "tempered_blade",
		"qty": 1,
		"cost": 480,
		"description": "Start every run with Tempered Blade (+6 Sword DMG)",
	},
	{
		"id": "starter_armor",
		"name": "Crypt Brigandine",
		"item_id": "crypt_brigandine",
		"qty": 1,
		"cost": 620,
		"description": "Start every run wearing Crypt Brigandine (+3 DEF, +15 HP)",
	},
	{
		"id": "starter_relic",
		"name": "Ember Signet",
		"item_id": "ember_signet",
		"qty": 1,
		"cost": 850,
		"description": "Start every run with Ember Signet (Melee RMB Spells, Bow Fire Infusion +7 DMG, +25 MP)",
	},
	{
		"id": "starter_axe",
		"name": "Cleaver Hatchet",
		"item_id": "cleaver_hatchet",
		"qty": 1,
		"cost": 220,
		"description": "Start every run wielding a heavy-cleaving Hatchet (+10 Melee)",
	},
	{
		"id": "starter_dagger",
		"name": "Shadow Dirk",
		"item_id": "shadow_dirk",
		"qty": 1,
		"cost": 220,
		"description": "Start every run with a rapid-flurry Dagger (+5 Melee, +18% Spd)",
	},
	{
		"id": "starter_bow",
		"name": "Hunter's Shortbow",
		"item_id": "hunters_shortbow",
		"qty": 1,
		"cost": 260,
		"description": "Start every run with a 3D-aimed Bow (+8 Arrow DMG & Fan Volley)",
	},
	{
		"id": "starter_staff",
		"name": "Oak Spellstaff",
		"item_id": "oak_spellstaff",
		"qty": 1,
		"cost": 260,
		"description": "Start every run with an Empowered Spellstaff (+10 Spell, +20 MP, Tri-Burst)",
	},
	{
		"id": "starter_ring",
		"name": "Apprentice Spell Ring",
		"item_id": "apprentice_ring",
		"qty": 1,
		"cost": 300,
		"description": "Start every run with a Spell Ring (Melee RMB Spells, Bow Element/Bonus, +15 MP)",
	},
	{
		"id": "starter_bracers",
		"name": "Iron Vanguard Bracers",
		"item_id": "iron_bracers",
		"qty": 1,
		"cost": 360,
		"description": "Start every run with Bracers (+3 Melee, +3 DEF, +8% Atk Spd)",
	},
	{
		"id": "starter_hearthstone",
		"name": "Hearthstone Amulet",
		"item_id": "hearthstone_amulet",
		"qty": 1,
		"cost": 540,
		"description": "Start every run with Necklace (+30 HP, +30% Fire & Frost Res)",
	},
	{
		"id": "starter_talisman",
		"name": "Grounded Talisman",
		"item_id": "grounded_talisman",
		"qty": 1,
		"cost": 580,
		"description": "Start every run with Charm (+6 Spell, +30% Lightning & Poison Res)",
	},
]

const CAPE_COSMETICS: Array = [
	{
		"id": "crimson_royal",
		"name": "Royal Crimson",
		"cost": 0,
		"cape_color": Color(0.62, 0.14, 0.18, 1.0),
		"crest_color": Color(0.75, 0.18, 0.22, 1.0),
		"tunic_color": Color(0.20, 0.40, 0.72, 1.0),
		"description": "Classic crimson cape & crest",
	},
	{
		"id": "sapphire_guard",
		"name": "Sapphire Vanguard",
		"cost": 280,
		"cape_color": Color(0.14, 0.36, 0.78, 1.0),
		"crest_color": Color(0.32, 0.82, 1.0, 1.0),
		"tunic_color": Color(0.16, 0.26, 0.52, 1.0),
		"description": "Arcane sapphire cape & cyan helm crest",
	},
	{
		"id": "emerald_warden",
		"name": "Emerald Warden",
		"cost": 420,
		"cape_color": Color(0.12, 0.52, 0.30, 1.0),
		"crest_color": Color(0.35, 0.92, 0.58, 1.0),
		"tunic_color": Color(0.16, 0.34, 0.26, 1.0),
		"description": "Deep forest cape & jade plume",
	},
	{
		"id": "shadow_phantom",
		"name": "Shadow Phantom",
		"cost": 650,
		"cape_color": Color(0.26, 0.12, 0.42, 1.0),
		"crest_color": Color(0.78, 0.36, 1.0, 1.0),
		"tunic_color": Color(0.14, 0.12, 0.22, 1.0),
		"description": "Obsidian violet cloak & amethyst crest",
	},
	{
		"id": "solar_paladin",
		"name": "Solar Paladin",
		"cost": 950,
		"cape_color": Color(0.92, 0.72, 0.20, 1.0),
		"crest_color": Color(1.0, 0.88, 0.35, 1.0),
		"tunic_color": Color(0.84, 0.84, 0.90, 1.0),
		"description": "Radiant gold cape & ivory paladin tunic",
	},
]

const AURA_COSMETICS: Array = [
	{
		"id": "none",
		"name": "Torchlit Steel",
		"cost": 0,
		"light_color": Color(0.82, 0.90, 1.0, 1.0),
		"light_energy": 1.05,
		"visor_color": Color(1.0, 0.90, 0.50, 1.0),
		"description": "Default warm knight rim light",
	},
	{
		"id": "frost_aura",
		"name": "Frostfire Aura",
		"cost": 450,
		"light_color": Color(0.42, 0.92, 1.0, 1.0),
		"light_energy": 1.75,
		"visor_color": Color(0.55, 0.96, 1.0, 1.0),
		"description": "Glacial cyan hero glow & frost visor",
	},
	{
		"id": "ember_aura",
		"name": "Inferno Aura",
		"cost": 680,
		"light_color": Color(1.0, 0.45, 0.16, 1.0),
		"light_energy": 1.85,
		"visor_color": Color(1.0, 0.58, 0.18, 1.0),
		"description": "Blazing molten hero glow & ember eyes",
	},
	{
		"id": "astral_aura",
		"name": "Astral Sovereign",
		"cost": 1100,
		"light_color": Color(0.86, 0.52, 1.0, 1.0),
		"light_energy": 2.0,
		"visor_color": Color(1.0, 0.86, 0.32, 1.0),
		"description": "Radiant violet-gold hero aura & crown gleam",
	},
]

const TROPHY_CATALOG: Array = [
	{
		"id": "boss_spider",
		"name": "Broodmother Arachna",
		"trophy_name": "Venomfang Brood Crown",
		"act": "Act I — Brood Hollow",
		"is_boss": true,
		"color": Color(0.36, 0.98, 0.42, 1.0),
		"description": "Colossal venom-queen of the webbed caverns.",
	},
	{
		"id": "boss_serpent",
		"name": "Ophidius the Abyssal Serpent",
		"trophy_name": "Jade Hooded Crest",
		"act": "Act II — Serpent's Basin",
		"is_boss": true,
		"color": Color(0.24, 0.92, 0.78, 1.0),
		"description": "Coiled sovereign of the sunken ruins.",
	},
	{
		"id": "boss_skeleton",
		"name": "Lord Marrow, Bone Colossus",
		"trophy_name": "Soulfire Horned Skull",
		"act": "Act III — The Ossuary",
		"is_boss": true,
		"color": Color(0.55, 0.86, 1.0, 1.0),
		"description": "Towering bone juggernaut wielding a glacial greataxe.",
	},
	{
		"id": "boss_warden",
		"name": "The Pillar Warden",
		"trophy_name": "Molten Obsidian Greathelm",
		"act": "Act IV — The Warden's Keep",
		"is_boss": true,
		"color": Color(1.0, 0.46, 0.22, 1.0),
		"description": "Armored keeper of the Inner Citadel's shifting obelisks.",
	},
	{
		"id": "boss_cultist_god",
		"name": "Azaroth, the Cultist God",
		"trophy_name": "Astral Void Halo",
		"act": "Finale — The Void Altar",
		"is_boss": true,
		"color": Color(0.84, 0.42, 1.0, 1.0),
		"description": "Eldritch deity shielded by Void Ritual Obelisks & acolytes.",
	},
	{
		"id": "rusher",
		"name": "Skeletons & Stalkers",
		"trophy_name": "Shattered Skulls",
		"act": "Dungeon Foe",
		"is_boss": false,
		"color": Color(0.86, 0.84, 0.76, 1.0),
		"description": "Bone rushers, Ashen skeletons & Frostbone stalkers slain.",
	},
	{
		"id": "spider",
		"name": "Crypt Weavers",
		"trophy_name": "Venomous Fangs",
		"act": "Dungeon Foe",
		"is_boss": false,
		"color": Color(0.46, 0.94, 0.50, 1.0),
		"description": "Crypt weavers, Venomfang spiders & Cinder widows slain.",
	},
	{
		"id": "cultist",
		"name": "Cultists & Warlocks",
		"trophy_name": "Broken Ritual Masks",
		"act": "Dungeon Foe",
		"is_boss": false,
		"color": Color(0.95, 0.36, 0.68, 1.0),
		"description": "Crimson cultists, Storm warlocks & Plague acolytes slain.",
	},
	{
		"id": "brute",
		"name": "Dungeon Brutes",
		"trophy_name": "Cracked Horned Helms",
		"act": "Dungeon Foe",
		"is_boss": false,
		"color": Color(1.0, 0.64, 0.34, 1.0),
		"description": "Armored brutes, Glacier & Stormforged juggernauts slain.",
	},
	{
		"id": "spawner",
		"name": "Nests & Void Obelisks",
		"trophy_name": "Purged Spawner Shards",
		"act": "Spawner Destroyed",
		"is_boss": false,
		"color": Color(0.72, 0.52, 1.0, 1.0),
		"description": "Spider brood nests & Cultist Void Ritual Obelisks destroyed.",
	},
]

var players: Dictionary = {}
var current_level_index: int = 1
var current_zone_name: String = ""
var current_room_center: Vector3 = Vector3.ZERO
var current_room_half_size: Vector2 = Vector2(13.0, 13.0)
var current_room_height: float = 5.6
var current_wall_rects: Array = []
var sealed_rooms_remaining: int = 0
var current_difficulty_tier: int = 1
var highest_unlocked_difficulty: int = 1
var runs_completed: int = 0
var current_run_loop: int = 1
var runs_won_this_session: int = 0
var carried_run_state: Dictionary = {}
var last_victory_summary: Dictionary = {}

# Persistent Main Menu Treasury, Starters, Backpack, Cosmetics & Kill Trophies
var banked_gold: int = 0
var backpack_level: int = 0
var first_person_camera: bool = false
var owned_starters: Array = []
var enabled_starters: Array = []
var owned_capes: Array = ["crimson_royal"]
var owned_auras: Array = ["none"]
var equipped_cape: String = "crimson_royal"
var equipped_aura: String = "none"
var kill_counts: Dictionary = {}
var touch_controls_mode: String = "auto" # "auto", "on", "off"
var master_volume: float = 0.85
var sfx_volume: float = 1.0
var ambient_volume: float = 0.85
var audio_muted: bool = false
var camera_mouse_sensitivity: float = 1.0
var camera_touch_sensitivity: float = 1.0
var brightness_level: float = 1.0

# Runtime mobile / iPhone touch input state (populated by MobileTouchControls)
var mobile_move_vector: Vector2 = Vector2.ZERO
var mobile_aim_vector: Vector2 = Vector2.ZERO
var mobile_melee_held: bool = false
var mobile_ranged_held: bool = false
var mobile_dash_queued: bool = false
var mobile_jump_queued: bool = false
var mobile_cycle_spell_queued: bool = false
var mobile_use_potion_queued: bool = false
var mobile_fp_look_delta: Vector2 = Vector2.ZERO
var _cached_web_touch_checked: bool = false
var _cached_web_touch_result: bool = false
var _save_dirty: bool = false
var _save_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_load_progress()


func _process(delta: float) -> void:
	if _save_dirty:
		_save_timer -= delta
		if _save_timer <= 0.0:
			flush_progress_save()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		flush_progress_save()


func _mark_progress_dirty(delay: float = 1.6) -> void:
	_save_dirty = true
	if _save_timer <= 0.0:
		_save_timer = delay


func flush_progress_save() -> void:
	if not _save_dirty:
		return
	_save_dirty = false
	_save_timer = 0.0
	_save_progress()


func is_web_platform() -> bool:
	return OS.has_feature("web")


func is_mobile_platform() -> bool:
	if OS.has_feature("ios") or OS.has_feature("android") or OS.has_feature("mobile"):
		return true
	if OS.has_feature("web_ios") or OS.has_feature("web_android"):
		return true
	if OS.has_feature("web"):
		if not _cached_web_touch_checked:
			_cached_web_touch_checked = true
			if Engine.has_singleton("JavaScriptBridge"):
				var js_bridge = Engine.get_singleton("JavaScriptBridge")
				var res = js_bridge.call("eval", "Boolean(('ontouchstart' in window) || (navigator.maxTouchPoints > 0) || /iPhone|iPad|iPod|Android/i.test(navigator.userAgent))", true)
				_cached_web_touch_result = bool(res)
		if _cached_web_touch_result:
			return true
	return false


func is_touch_controls_active() -> bool:
	if touch_controls_mode == "on":
		return true
	if touch_controls_mode == "off":
		return false
	return is_mobile_platform() or DisplayServer.is_touchscreen_available()


func set_touch_controls_mode(mode: String) -> void:
	var normalized: String = mode if mode in ["auto", "on", "off"] else "auto"
	if touch_controls_mode == normalized:
		return
	touch_controls_mode = normalized
	clear_mobile_inputs()
	_save_progress()
	touch_controls_changed.emit(is_touch_controls_active())
	meta_progress_changed.emit()


func cycle_touch_controls_mode() -> String:
	var order: Array = ["auto", "on", "off"]
	var idx: int = order.find(touch_controls_mode)
	var next_mode: String = str(order[(idx + 1) % order.size()])
	set_touch_controls_mode(next_mode)
	return next_mode


func get_touch_controls_mode_label() -> String:
	match touch_controls_mode:
		"on":
			return "On"
		"off":
			return "Off"
		_:
			return "Auto (%s)" % ("Touch" if is_touch_controls_active() else "Desk")


func set_audio_settings(p_master: float, p_sfx: float, p_ambient: float, p_muted: bool) -> void:
	master_volume = clampf(p_master, 0.0, 1.0)
	sfx_volume = clampf(p_sfx, 0.0, 1.0)
	ambient_volume = clampf(p_ambient, 0.0, 1.0)
	audio_muted = p_muted
	_save_progress()
	audio_settings_changed.emit()
	meta_progress_changed.emit()


func cycle_audio_mode() -> String:
	# Cycles cleanly through: High (100%) -> Medium (55%) -> SFX Only -> Muted -> High
	if audio_muted:
		set_audio_settings(0.85, 1.0, 0.85, false)
	elif ambient_volume > 0.1 and master_volume > 0.7:
		set_audio_settings(0.55, 0.85, 0.65, false)
	elif ambient_volume > 0.1:
		set_audio_settings(0.85, 1.0, 0.0, false)
	else:
		set_audio_settings(0.85, 1.0, 0.85, true)
	return get_audio_mode_label()


func get_audio_mode_label() -> String:
	if audio_muted or master_volume <= 0.01:
		return "Muted"
	if ambient_volume <= 0.01:
		return "SFX Only"
	if master_volume <= 0.65:
		return "Quiet"
	return "On"


func set_master_volume(value: float, save_now: bool = true) -> void:
	master_volume = clampf(value, 0.0, 1.0)
	if save_now:
		_save_progress()
	audio_settings_changed.emit()


func set_sfx_volume(value: float, save_now: bool = true) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	if save_now:
		_save_progress()
	audio_settings_changed.emit()


func set_ambient_volume(value: float, save_now: bool = true) -> void:
	ambient_volume = clampf(value, 0.0, 1.0)
	if save_now:
		_save_progress()
	audio_settings_changed.emit()


func set_audio_muted(muted: bool, save_now: bool = true) -> void:
	audio_muted = muted
	if save_now:
		_save_progress()
	audio_settings_changed.emit()


func set_camera_mouse_sensitivity(value: float, save_now: bool = true) -> void:
	camera_mouse_sensitivity = clampf(value, 0.25, 2.5)
	if save_now:
		_save_progress()
	camera_settings_changed.emit()


func set_camera_touch_sensitivity(value: float, save_now: bool = true) -> void:
	camera_touch_sensitivity = clampf(value, 0.25, 2.5)
	if save_now:
		_save_progress()
	camera_settings_changed.emit()


func set_brightness_level(value: float, save_now: bool = true) -> void:
	brightness_level = clampf(value, 0.6, 1.6)
	if save_now:
		_save_progress()
	visual_settings_changed.emit()


func apply_brightness_to_environment(env: Environment, base_exposure: float, base_ambient_energy: float) -> void:
	if env == null:
		return
	var b: float = clampf(brightness_level, 0.6, 1.6)
	var t: float = clampf((b - 0.6) / 1.0, 0.0, 1.0)
	if is_mobile_platform():
		# Keep GL Compatibility rendering 3D directly into the default WebGL2 framebuffer
		# on mobile/iOS (no offscreen RGBA16F HDR FBO or CopyEffects post-process blit).
		env.glow_enabled = false
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.tonemap_exposure = 1.0
		env.adjustment_enabled = false
		env.ambient_light_energy = base_ambient_energy * clampf(base_exposure, 0.9, 1.25) * lerpf(0.68, 1.62, t)
	else:
		env.tonemap_exposure = base_exposure * b
		env.ambient_light_energy = base_ambient_energy * lerpf(0.62, 1.55, t)


func reset_settings_to_defaults() -> void:
	master_volume = 0.85
	sfx_volume = 1.0
	ambient_volume = 0.85
	audio_muted = false
	camera_mouse_sensitivity = 1.0
	camera_touch_sensitivity = 1.0
	brightness_level = 1.0
	_save_progress()
	audio_settings_changed.emit()
	camera_settings_changed.emit()
	visual_settings_changed.emit()


func clear_mobile_inputs() -> void:
	mobile_move_vector = Vector2.ZERO
	mobile_aim_vector = Vector2.ZERO
	mobile_melee_held = false
	mobile_ranged_held = false
	mobile_dash_queued = false
	mobile_jump_queued = false
	mobile_cycle_spell_queued = false
	mobile_use_potion_queued = false
	mobile_fp_look_delta = Vector2.ZERO


func get_safe_area_insets(viewport_size: Vector2) -> Dictionary:
	var insets: Dictionary = {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	if viewport_size.x <= 1.0 or viewport_size.y <= 1.0:
		return insets
	if OS.has_feature("ios") or OS.has_feature("android"):
		var screen_size: Vector2i = DisplayServer.screen_get_size()
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		if screen_size.x > 0 and screen_size.y > 0 and safe.size.x > 0 and safe.size.y > 0:
			var sx: float = viewport_size.x / float(screen_size.x)
			var sy: float = viewport_size.y / float(screen_size.y)
			insets["left"] = maxf(0.0, float(safe.position.x) * sx)
			insets["top"] = maxf(0.0, float(safe.position.y) * sy)
			insets["right"] = maxf(0.0, float(screen_size.x - (safe.position.x + safe.size.x)) * sx)
			insets["bottom"] = maxf(0.0, float(screen_size.y - (safe.position.y + safe.size.y)) * sy)
	elif OS.has_feature("web") and Engine.has_singleton("JavaScriptBridge"):
		var js_bridge = Engine.get_singleton("JavaScriptBridge")
		var raw = js_bridge.call("eval", "(function(){var s=window.__LDC_SAFE_INSETS__; if(!s) return ''; var w=Math.max(1,window.innerWidth); var h=Math.max(1,window.innerHeight); return [s.left/w,s.top/h,s.right/w,s.bottom/h].join(',');})()", true)
		var raw_str: String = str(raw)
		if not raw_str.is_empty():
			var parts: PackedStringArray = raw_str.split(",")
			if parts.size() == 4:
				insets["left"] = clampf(float(parts[0]) * viewport_size.x, 0.0, viewport_size.x * 0.14)
				insets["top"] = clampf(float(parts[1]) * viewport_size.y, 0.0, viewport_size.y * 0.14)
				insets["right"] = clampf(float(parts[2]) * viewport_size.x, 0.0, viewport_size.x * 0.14)
				insets["bottom"] = clampf(float(parts[3]) * viewport_size.y, 0.0, viewport_size.y * 0.14)
	return insets


func get_max_inventory_slots() -> int:
	return BASE_INVENTORY_SLOTS + backpack_level * BACKPACK_SLOTS_PER_LEVEL


func get_next_backpack_cost() -> int:
	if backpack_level >= BACKPACK_UPGRADE_COSTS.size():
		return -1
	return int(BACKPACK_UPGRADE_COSTS[backpack_level])


func buy_backpack_upgrade() -> Dictionary:
	var cost: int = get_next_backpack_cost()
	if cost < 0:
		return {"ok": false, "message": "Backpack is already at max size (%d slots)!" % get_max_inventory_slots()}
	if banked_gold < cost:
		return {"ok": false, "message": "Need %dg (have %dg)." % [cost, banked_gold]}
	banked_gold -= cost
	backpack_level += 1
	_save_progress()
	meta_progress_changed.emit()
	return {"ok": true, "message": "Upgraded Backpack! Inventory now holds %d items." % get_max_inventory_slots()}


func set_first_person_camera(enabled: bool) -> void:
	if first_person_camera == enabled:
		return
	first_person_camera = enabled
	_save_progress()
	camera_mode_changed.emit(first_person_camera)
	meta_progress_changed.emit()


func toggle_camera_mode() -> bool:
	set_first_person_camera(not first_person_camera)
	return first_person_camera


func get_difficulty_info(tier: int = -1) -> Dictionary:
	var t: int = current_difficulty_tier if tier <= 0 else tier
	var idx: int = clampi(t - 1, 0, DIFFICULTY_TIERS.size() - 1)
	return DIFFICULTY_TIERS[idx]


func set_difficulty(tier: int) -> Dictionary:
	var clamped: int = clampi(tier, 1, highest_unlocked_difficulty)
	current_difficulty_tier = clamped
	var info: Dictionary = get_difficulty_info(clamped)
	_save_progress()
	difficulty_changed.emit(clamped, info)
	meta_progress_changed.emit()
	return info


func record_run_completed() -> int:
	runs_completed += 1
	var newly_unlocked: int = 0
	var next_tier: int = current_difficulty_tier + 1
	if next_tier <= DIFFICULTY_TIERS.size() and next_tier > highest_unlocked_difficulty:
		highest_unlocked_difficulty = next_tier
		newly_unlocked = next_tier
	_save_progress()
	meta_progress_changed.emit()
	return newly_unlocked


func add_banked_gold(amount: int) -> void:
	if amount <= 0:
		return
	banked_gold += amount
	_mark_progress_dirty()
	meta_progress_changed.emit()


func spend_banked_gold(amount: int) -> bool:
	if amount <= 0:
		return true
	if banked_gold < amount:
		return false
	banked_gold -= amount
	_save_progress()
	meta_progress_changed.emit()
	return true


func reset_gold_and_shop() -> void:
	banked_gold = 0
	backpack_level = 0
	runs_completed = 0
	owned_starters = []
	enabled_starters = []
	owned_capes = ["crimson_royal"]
	owned_auras = ["none"]
	equipped_cape = "crimson_royal"
	equipped_aura = "none"
	_save_progress()
	meta_progress_changed.emit()


func get_cape_cosmetic(cape_id: String = "") -> Dictionary:
	var target: String = equipped_cape if cape_id.is_empty() else cape_id
	for entry in CAPE_COSMETICS:
		if str(entry["id"]) == target:
			return entry
	return CAPE_COSMETICS[0]


func get_aura_cosmetic(aura_id: String = "") -> Dictionary:
	var target: String = equipped_aura if aura_id.is_empty() else aura_id
	for entry in AURA_COSMETICS:
		if str(entry["id"]) == target:
			return entry
	return AURA_COSMETICS[0]


func buy_or_toggle_starter(starter_id: String) -> Dictionary:
	var entry: Dictionary = {}
	for s in STARTER_SHOP:
		if str(s["id"]) == starter_id:
			entry = s
			break
	if entry.is_empty():
		return {"ok": false, "message": "Unknown starter item."}

	if owned_starters.has(starter_id):
		if enabled_starters.has(starter_id):
			enabled_starters.erase(starter_id)
		else:
			enabled_starters.append(starter_id)
		_save_progress()
		meta_progress_changed.emit()
		var state_txt: String = "enabled" if enabled_starters.has(starter_id) else "disabled"
		return {"ok": true, "message": "%s %s for runs." % [str(entry["name"]), state_txt]}

	var cost: int = int(entry["cost"])
	if banked_gold < cost:
		return {"ok": false, "message": "Need %dg (have %dg)." % [cost, banked_gold]}

	banked_gold -= cost
	owned_starters.append(starter_id)
	enabled_starters.append(starter_id)
	_save_progress()
	meta_progress_changed.emit()
	return {"ok": true, "message": "Purchased %s! Active on every run." % str(entry["name"])}


func buy_or_equip_cape(cape_id: String) -> Dictionary:
	var entry: Dictionary = {}
	for c in CAPE_COSMETICS:
		if str(c["id"]) == cape_id:
			entry = c
			break
	if entry.is_empty():
		return {"ok": false, "message": "Unknown cape."}

	if owned_capes.has(cape_id):
		equipped_cape = cape_id
		_save_progress()
		meta_progress_changed.emit()
		return {"ok": true, "message": "Equipped %s!" % str(entry["name"])}

	var cost: int = int(entry["cost"])
	if banked_gold < cost:
		return {"ok": false, "message": "Need %dg (have %dg)." % [cost, banked_gold]}

	banked_gold -= cost
	owned_capes.append(cape_id)
	equipped_cape = cape_id
	_save_progress()
	meta_progress_changed.emit()
	return {"ok": true, "message": "Unlocked & equipped %s!" % str(entry["name"])}


func buy_or_equip_aura(aura_id: String) -> Dictionary:
	var entry: Dictionary = {}
	for a in AURA_COSMETICS:
		if str(a["id"]) == aura_id:
			entry = a
			break
	if entry.is_empty():
		return {"ok": false, "message": "Unknown aura."}

	if owned_auras.has(aura_id):
		equipped_aura = aura_id
		_save_progress()
		meta_progress_changed.emit()
		return {"ok": true, "message": "Equipped %s!" % str(entry["name"])}

	var cost: int = int(entry["cost"])
	if banked_gold < cost:
		return {"ok": false, "message": "Need %dg (have %dg)." % [cost, banked_gold]}

	banked_gold -= cost
	owned_auras.append(aura_id)
	equipped_aura = aura_id
	_save_progress()
	meta_progress_changed.emit()
	return {"ok": true, "message": "Unlocked & equipped %s!" % str(entry["name"])}


func get_active_starter_entries() -> Array:
	var active: Array = []
	for s in STARTER_SHOP:
		if enabled_starters.has(str(s["id"])):
			active.append(s)
	return active


func request_difficulty_select(newly_unlocked_tier: int = 0, can_continue_gear: bool = true) -> void:
	difficulty_select_requested.emit(newly_unlocked_tier, can_continue_gear)


func choose_next_difficulty(tier: int, keep_gear: bool = true) -> void:
	set_difficulty(tier)
	run_next_difficulty_chosen.emit(current_difficulty_tier, keep_gear)


func request_victory_menu() -> void:
	victory_menu_requested.emit()


var active_merchant_stock: Array = []


func request_merchant_open(merchant_name: String = "Bram the Peddler", stock_items: Array = []) -> void:
	if not stock_items.is_empty():
		active_merchant_stock = stock_items
	merchant_open_requested.emit(merchant_name)


func register_player(peer_id: int, player: Node3D) -> void:
	players[peer_id] = player
	player_registered.emit(peer_id, player)


func unregister_player(peer_id: int) -> void:
	if players.has(peer_id):
		players.erase(peer_id)
		player_unregistered.emit(peer_id)


func get_all_players() -> Array:
	var valid_nodes: Array = []
	for peer_id in players.keys():
		var node = players[peer_id]
		if is_instance_valid(node):
			valid_nodes.append(node)
	return valid_nodes


func get_alive_players() -> Array:
	var alive_nodes: Array = []
	for player in get_all_players():
		var hp = player.get_node_or_null("HealthComponent")
		if hp is HealthComponent and hp.is_dead:
			continue
		alive_nodes.append(player)
	return alive_nodes


func get_nearest_player(from_position: Vector3) -> Node3D:
	var candidates: Array = get_alive_players()
	if candidates.is_empty():
		return null
	var nearest: Node3D = null
	var nearest_dist_sq: float = INF
	for player in candidates:
		var dist_sq: float = from_position.distance_squared_to(player.global_position)
		if dist_sq < nearest_dist_sq:
			nearest_dist_sq = dist_sq
			nearest = player
	return nearest


func report_player_health(peer_id: int, current: int, max_hp: int) -> void:
	player_health_changed.emit(peer_id, current, max_hp)


func report_player_died(peer_id: int) -> void:
	player_died.emit(peer_id)


func report_player_xp(peer_id: int, current_xp: int, xp_to_next: int, level: int) -> void:
	player_xp_changed.emit(peer_id, current_xp, xp_to_next, level)


func report_player_leveled_up(peer_id: int, new_level: int) -> void:
	player_leveled_up.emit(peer_id, new_level)


func report_player_element(peer_id: int, element_id: String, label: String, color: Color) -> void:
	player_element_changed.emit(peer_id, element_id, label, color)


func report_zone_changed(zone_index: int, total_zones: int, zone_name: String, enemies_remaining: int) -> void:
	current_level_index = zone_index
	current_zone_name = zone_name
	zone_changed.emit(zone_index, total_zones, zone_name, enemies_remaining)


func report_enemies_remaining(remaining: int, total: int) -> void:
	enemies_remaining_changed.emit(remaining, total)


func report_room_cleared(zone_index: int, zone_name: String, next_zone_name: String) -> void:
	flush_progress_save()
	room_cleared.emit(zone_index, zone_name, next_zone_name)


func report_boss_health(
	boss_name: String,
	current: int,
	max_hp: int,
	phase: int = 1,
	is_visible: bool = true,
	status_note: String = ""
) -> void:
	boss_health_changed.emit(boss_name, current, max_hp, phase, is_visible, status_note)


func record_kill(category_id: String, amount: int = 1) -> void:
	if category_id.is_empty() or amount <= 0:
		return
	var next_val: int = maxi(0, int(kill_counts.get(category_id, 0))) + amount
	kill_counts[category_id] = next_val
	_mark_progress_dirty()
	trophy_kill_recorded.emit(category_id, next_val)
	meta_progress_changed.emit()


func get_kill_count(category_id: String) -> int:
	return maxi(0, int(kill_counts.get(category_id, 0)))


func get_trophy_def(category_id: String) -> Dictionary:
	for entry in TROPHY_CATALOG:
		if str(entry["id"]) == category_id:
			return entry
	return {}


func get_total_kills() -> int:
	var total: int = 0
	for k in kill_counts.keys():
		total += maxi(0, int(kill_counts[k]))
	return total


func get_boss_kills_total() -> int:
	var total: int = 0
	for entry in TROPHY_CATALOG:
		if bool(entry.get("is_boss", false)):
			total += get_kill_count(str(entry["id"]))
	return total


func get_unique_bosses_slain() -> int:
	var count: int = 0
	for entry in TROPHY_CATALOG:
		if bool(entry.get("is_boss", false)) and get_kill_count(str(entry["id"])) > 0:
			count += 1
	return count


func get_total_boss_types() -> int:
	var count: int = 0
	for entry in TROPHY_CATALOG:
		if bool(entry.get("is_boss", false)):
			count += 1
	return count


func request_camera_shake(intensity: float = 0.35, duration: float = 0.25) -> void:
	camera_shake_requested.emit(intensity, duration)


func report_victory(zones_cleared: int) -> void:
	flush_progress_save()
	victory_reached.emit(zones_cleared)


func report_player_inventory(peer_id: int, snapshot: Dictionary) -> void:
	player_inventory_changed.emit(peer_id, snapshot)


func grant_xp(amount: int) -> void:
	var reward_mult: float = float(get_difficulty_info()["reward_mult"])
	var scaled: int = maxi(1, int(round(amount * reward_mult)))
	for player in get_all_players():
		if player.has_method("gain_xp"):
			player.gain_xp(scaled)


func heal_all_players(amount: int) -> void:
	if amount <= 0:
		return
	for player in get_alive_players():
		var hp = player.get_node_or_null("HealthComponent")
		if hp is HealthComponent:
			hp.heal(amount)


func log_event(message: String) -> void:
	combat_event.emit(message)


func _save_progress() -> void:
	_save_dirty = false
	_save_timer = 0.0
	var data: Dictionary = {
		"highest_unlocked_difficulty": highest_unlocked_difficulty,
		"current_difficulty_tier": current_difficulty_tier,
		"runs_completed": runs_completed,
		"banked_gold": banked_gold,
		"backpack_level": backpack_level,
		"first_person_camera": first_person_camera,
		"owned_starters": owned_starters,
		"enabled_starters": enabled_starters,
		"owned_capes": owned_capes,
		"owned_auras": owned_auras,
		"equipped_cape": equipped_cape,
		"equipped_aura": equipped_aura,
		"kill_counts": kill_counts,
		"touch_controls_mode": touch_controls_mode,
		"master_volume": master_volume,
		"sfx_volume": sfx_volume,
		"ambient_volume": ambient_volume,
		"audio_muted": audio_muted,
		"camera_mouse_sensitivity": camera_mouse_sensitivity,
		"camera_touch_sensitivity": camera_touch_sensitivity,
		"brightness_level": brightness_level,
	}
	var f: FileAccess = FileAccess.open(PROGRESS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()


func _load_progress() -> void:
	if not FileAccess.file_exists(PROGRESS_PATH):
		return
	var f: FileAccess = FileAccess.open(PROGRESS_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		highest_unlocked_difficulty = clampi(int(parsed.get("highest_unlocked_difficulty", 1)), 1, DIFFICULTY_TIERS.size())
		current_difficulty_tier = clampi(int(parsed.get("current_difficulty_tier", 1)), 1, highest_unlocked_difficulty)
		runs_completed = maxi(0, int(parsed.get("runs_completed", 0)))
		banked_gold = maxi(0, int(parsed.get("banked_gold", 0)))
		backpack_level = clampi(int(parsed.get("backpack_level", 0)), 0, BACKPACK_UPGRADE_COSTS.size())
		first_person_camera = bool(parsed.get("first_person_camera", false))
		var saved_touch_mode: String = str(parsed.get("touch_controls_mode", "auto"))
		touch_controls_mode = saved_touch_mode if saved_touch_mode in ["auto", "on", "off"] else "auto"
		master_volume = clampf(float(parsed.get("master_volume", 0.85)), 0.0, 1.0)
		sfx_volume = clampf(float(parsed.get("sfx_volume", 1.0)), 0.0, 1.0)
		ambient_volume = clampf(float(parsed.get("ambient_volume", 0.85)), 0.0, 1.0)
		audio_muted = bool(parsed.get("audio_muted", false))
		camera_mouse_sensitivity = clampf(float(parsed.get("camera_mouse_sensitivity", 1.0)), 0.25, 2.5)
		camera_touch_sensitivity = clampf(float(parsed.get("camera_touch_sensitivity", 1.0)), 0.25, 2.5)
		brightness_level = clampf(float(parsed.get("brightness_level", 1.0)), 0.6, 1.6)
		if parsed.get("owned_starters") is Array:
			owned_starters = parsed["owned_starters"]
		if parsed.get("enabled_starters") is Array:
			enabled_starters = parsed["enabled_starters"]
		if parsed.get("owned_capes") is Array and not (parsed["owned_capes"] as Array).is_empty():
			owned_capes = parsed["owned_capes"]
		if parsed.get("owned_auras") is Array and not (parsed["owned_auras"] as Array).is_empty():
			owned_auras = parsed["owned_auras"]
		equipped_cape = str(parsed.get("equipped_cape", "crimson_royal"))
		if not owned_capes.has(equipped_cape):
			equipped_cape = "crimson_royal"
		equipped_aura = str(parsed.get("equipped_aura", "none"))
		if not owned_auras.has(equipped_aura):
			equipped_aura = "none"
		if parsed.get("kill_counts") is Dictionary:
			kill_counts = {}
			var loaded_kills: Dictionary = parsed["kill_counts"]
			for k in loaded_kills.keys():
				kill_counts[str(k)] = maxi(0, int(loaded_kills[k]))
