class_name ProgressionComponent
extends Node
## Tracks continuous player XP, slowed level-up progression, stat upgrades,
## and weapon-determined elemental casting + Elemental Boost XP upgrades.
## Spells are determined by the equipped weapon (not unlocked on level up).

signal xp_changed(current_xp: int, xp_to_next: int, level: int)
signal leveled_up(new_level: int)
signal element_changed(element_id: String, spell_info: Dictionary)

const BASE_XP_TO_NEXT: int = 450
const XP_GAIN_MULTIPLIER: float = 0.45

const SPELL_DATA: Dictionary = {
	"arcane": {
		"id": "arcane",
		"label": "Arcane Bolt",
		"color": Color(0.35, 0.85, 1.0, 1.0),
		"intensity": 1,
		"intensity_label": "Pure",
		"intensity_mult": 1.00,
		"mana_cost": 8,
		"speed": 18.5,
		"bonus_damage": 0,
		"splash_radius": 0.0,
		"slow_duration": 0.0,
		"chain_radius": 0.0,
		"burn_duration": 0.0,
		"burn_dps": 0,
		"poison_duration": 0.0,
		"poison_dps": 0,
		"shock_duration": 0.0,
		"void_duration": 0.0,
		"void_dps": 0,
		"void_pull_radius": 0.0,
	},
	"fire": {
		"id": "fire",
		"label": "Fireball",
		"color": Color(1.0, 0.42, 0.12, 1.0),
		"intensity": 5,
		"intensity_label": "Blaze",
		"intensity_mult": 1.36,
		"mana_cost": 24,
		"speed": 15.5,
		"bonus_damage": 12,
		"splash_radius": 2.1,
		"slow_duration": 0.0,
		"chain_radius": 0.0,
		"burn_duration": 3.0,
		"burn_dps": 5,
		"poison_duration": 0.0,
		"poison_dps": 0,
		"shock_duration": 0.0,
		"void_duration": 0.0,
		"void_dps": 0,
		"void_pull_radius": 0.0,
	},
	"frost": {
		"id": "frost",
		"label": "Ice Lance",
		"color": Color(0.55, 0.94, 1.0, 1.0),
		"intensity": 2,
		"intensity_label": "Glacial",
		"intensity_mult": 1.14,
		"mana_cost": 14,
		"speed": 21.0,
		"bonus_damage": 6,
		"splash_radius": 0.0,
		"slow_duration": 2.8,
		"chain_radius": 0.0,
		"burn_duration": 0.0,
		"burn_dps": 0,
		"poison_duration": 0.0,
		"poison_dps": 0,
		"shock_duration": 0.0,
		"void_duration": 0.0,
		"void_dps": 0,
		"void_pull_radius": 0.0,
	},
	"lightning": {
		"id": "lightning",
		"label": "Lightning Bolt",
		"color": Color(0.62, 0.24, 1.0, 1.0),
		"intensity": 4,
		"intensity_label": "Surge",
		"intensity_mult": 1.28,
		"mana_cost": 22,
		"speed": 26.0,
		"bonus_damage": 8,
		"splash_radius": 0.0,
		"slow_duration": 0.0,
		"chain_radius": 6.8,
		"burn_duration": 0.0,
		"burn_dps": 0,
		"poison_duration": 0.0,
		"poison_dps": 0,
		"shock_duration": 1.6,
		"void_duration": 0.0,
		"void_dps": 0,
		"void_pull_radius": 0.0,
	},
	"poison": {
		"id": "poison",
		"label": "Poison Bolt",
		"color": Color(0.36, 0.98, 0.24, 1.0),
		"intensity": 3,
		"intensity_label": "Venom",
		"intensity_mult": 1.20,
		"mana_cost": 18,
		"speed": 17.5,
		"bonus_damage": 6,
		"splash_radius": 0.0,
		"slow_duration": 0.0,
		"chain_radius": 0.0,
		"burn_duration": 0.0,
		"burn_dps": 0,
		"poison_duration": 4.5,
		"poison_dps": 6,
		"shock_duration": 0.0,
		"void_duration": 0.0,
		"void_dps": 0,
		"void_pull_radius": 0.0,
	},
	"void": {
		"id": "void",
		"label": "Void Rift",
		"color": Color(0.72, 0.16, 0.98, 1.0),
		"intensity": 5,
		"intensity_label": "Abyssal",
		"intensity_mult": 1.38,
		"mana_cost": 26,
		"speed": 6.4,
		"lifetime": 3.8,
		"bonus_damage": 12,
		"splash_radius": 0.0,
		"slow_duration": 0.0,
		"chain_radius": 0.0,
		"burn_duration": 0.0,
		"burn_dps": 0,
		"poison_duration": 0.0,
		"poison_dps": 0,
		"shock_duration": 0.0,
		"void_duration": 3.8,
		"void_dps": 8,
		"void_pull_radius": 5.8,
		"void_pull_strength": 11.5,
		"void_aura_tick_interval": 0.24,
	},
}

const ELEMENT_ORDER: Array = ["fire", "frost", "lightning", "poison", "void"]

const UPGRADE_CATALOG: Dictionary = {
	"damage": {
		"id": "damage",
		"title": "Sharpened Blade",
		"category": "OFFENSE",
		"icon": "sword",
		"stat_badge": "+8 ATK  /  +4 SPL",
		"description": "Hone weapon edge & focus for +8 Weapon Damage and +4 Spell Power.",
		"accent": Color(1.0, 0.78, 0.28, 1.0),
		"max_rank": 0,
	},
	"health": {
		"id": "health",
		"title": "Titan Vitality",
		"category": "VITALITY",
		"icon": "heart",
		"stat_badge": "+30 MAX HP  &  HEAL 45",
		"description": "Fortify your body with +30 Max HP and immediately restore 45 HP.",
		"accent": Color(0.30, 0.94, 0.56, 1.0),
		"max_rank": 0,
	},
	"haste": {
		"id": "haste",
		"title": "Bladedancer's Haste",
		"category": "OFFENSE",
		"icon": "haste",
		"stat_badge": "+12% ATTACK SPEED",
		"description": "Strike and cast 12% faster across melee combos, bow draws, and spells.",
		"accent": Color(0.36, 0.88, 1.0, 1.0),
		"max_rank": 6,
	},
	"crit": {
		"id": "crit",
		"title": "Executioner's Focus",
		"category": "OFFENSE",
		"icon": "crit",
		"stat_badge": "+10% CRIT CHANCE",
		"description": "Gain +10% Critical Hit Chance to unleash devastating 1.65x burst strikes.",
		"accent": Color(1.0, 0.44, 0.24, 1.0),
		"max_rank": 6,
	},
	"vampiric": {
		"id": "vampiric",
		"title": "Sanguine Reaver",
		"category": "SUSTAIN",
		"icon": "vampiric",
		"stat_badge": "+6 HP ON KILL",
		"description": "Siphon +6 HP every time you slay an enemy, plus +10 Max HP.",
		"accent": Color(0.98, 0.26, 0.44, 1.0),
		"max_rank": 6,
	},
	"fortress": {
		"id": "fortress",
		"title": "Ironclad Bulwark",
		"category": "DEFENSE",
		"icon": "shield",
		"stat_badge": "+4 DEF  /  +10% RES",
		"description": "Harden defenses with +4 Armor Defense and +10% All Elemental Resist.",
		"accent": Color(0.50, 0.76, 1.0, 1.0),
		"max_rank": 6,
	},
	"swiftness": {
		"id": "swiftness",
		"title": "Windstrider Boots",
		"category": "MOBILITY",
		"icon": "boots",
		"stat_badge": "+0.8 SPD  /  +20 STA",
		"description": "Gain +0.8 Move Speed, +20 Max Stamina, and +6 Stamina Regen/s.",
		"accent": Color(0.32, 0.96, 0.82, 1.0),
		"max_rank": 5,
	},
	"elemental_boost": {
		"id": "elemental_boost",
		"title": "Elemental Resonance",
		"category": "ELEMENTAL",
		"icon": "elemental_boost",
		"stat_badge": "+12% ELEM DMG  /  +15% STATUS",
		"description": "Boost all Fire, Frost, Lightning, Poison & Void weapon damage by +12% and elemental DoT/status power by +15%.",
		"accent": Color(0.84, 0.44, 1.0, 1.0),
		"max_rank": 0,
	},
	"cleave": {
		"id": "cleave",
		"title": "Titan's Reach",
		"category": "OFFENSE",
		"icon": "cleave",
		"stat_badge": "+16% REACH  /  +5 ATK",
		"description": "Extend melee reach by +16%, boost knockback +15%, and add +5 Weapon DMG.",
		"accent": Color(1.0, 0.58, 0.20, 1.0),
		"max_rank": 5,
	},
}

var level: int = 1
var current_xp: int = 0
var xp_to_next: int = BASE_XP_TO_NEXT
var pending_level_ups: int = 0

var unlocked_elements: Array = ["arcane"]
var active_element: String = "arcane"
var element_levels: Dictionary = {"arcane": 1}
var elemental_boost_rank: int = 0
var upgrade_counts: Dictionary = {}


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	var scaled: int = maxi(1, int(round(float(amount) * XP_GAIN_MULTIPLIER)))
	current_xp += scaled
	while current_xp >= xp_to_next:
		current_xp -= xp_to_next
		level += 1
		pending_level_ups += 1
		xp_to_next = int(round(float(xp_to_next) * 1.55)) + 150
		leveled_up.emit(level)
	xp_changed.emit(current_xp, xp_to_next, level)


func get_elemental_damage_mult() -> float:
	return 1.0 + float(elemental_boost_rank) * 0.12


func get_elemental_status_mult() -> float:
	return 1.0 + float(elemental_boost_rank) * 0.15


func set_weapon_element(weapon_elem: String) -> Dictionary:
	var resolved: String = weapon_elem if weapon_elem in ELEMENT_ORDER else "arcane"
	active_element = resolved
	if not unlocked_elements.has(resolved):
		unlocked_elements.append(resolved)
	var info: Dictionary = get_active_spell_info()
	element_changed.emit(active_element, info)
	return info


func get_active_spell_info() -> Dictionary:
	var base: Dictionary = SPELL_DATA.get(active_element, SPELL_DATA["arcane"]).duplicate()
	var boost_lvl: int = 1 + elemental_boost_rank
	var dmg_mult: float = get_elemental_damage_mult()
	var status_mult: float = get_elemental_status_mult()
	base["spell_level"] = boost_lvl
	base["bonus_damage"] = int(round(float(base["bonus_damage"]) * dmg_mult))
	base["intensity_mult"] = float(base.get("intensity_mult", 1.0)) * dmg_mult
	if int(base.get("burn_dps", 0)) > 0:
		base["burn_dps"] = maxi(1, int(round(float(base["burn_dps"]) * status_mult)))
	if int(base.get("poison_dps", 0)) > 0:
		base["poison_dps"] = maxi(1, int(round(float(base["poison_dps"]) * status_mult)))
	if int(base.get("void_dps", 0)) > 0:
		base["void_dps"] = maxi(1, int(round(float(base["void_dps"]) * status_mult)))
	return base


func cycle_element() -> Dictionary:
	# Active element is determined by the equipped weapon; emit current info for HUD clarity
	var info: Dictionary = get_active_spell_info()
	element_changed.emit(active_element, info)
	return info


func apply_elemental_boost() -> int:
	elemental_boost_rank += 1
	var info: Dictionary = get_active_spell_info()
	element_changed.emit(active_element, info)
	return elemental_boost_rank


func get_upgrade_rank(upgrade_id: String) -> int:
	return int(upgrade_counts.get(upgrade_id, 0))


func record_upgrade_taken(choice: Dictionary) -> void:
	var uid: String = str(choice.get("id", ""))
	if uid.is_empty():
		return
	upgrade_counts[uid] = int(upgrade_counts.get(uid, 0)) + 1


func _is_upgrade_eligible(upgrade_id: String) -> bool:
	if not UPGRADE_CATALOG.has(upgrade_id):
		return false
	var max_r: int = int(UPGRADE_CATALOG[upgrade_id].get("max_rank", 0))
	if max_r <= 0:
		return true
	return get_upgrade_rank(upgrade_id) < max_r


func _make_standard_choice(upgrade_id: String) -> Dictionary:
	var def: Dictionary = UPGRADE_CATALOG[upgrade_id]
	var cur_rank: int = get_upgrade_rank(upgrade_id)
	var max_r: int = int(def.get("max_rank", 0))
	var rank_text: String = "NEW" if cur_rank == 0 else ("RANK %d -> %d" % [cur_rank, cur_rank + 1])
	if max_r > 0 and cur_rank + 1 >= max_r:
		rank_text = "MAX RANK (%d/%d)" % [max_r, max_r]
	return {
		"id": upgrade_id,
		"title": str(def["title"]),
		"category": str(def["category"]),
		"icon": str(def["icon"]),
		"stat_badge": str(def["stat_badge"]),
		"description": str(def["description"]),
		"accent": def["accent"],
		"rank_text": rank_text,
	}


func _pick_from_bucket(bucket: Array, chosen_ids: Array, exclude_ids: Array) -> String:
	var preferred: Array = []
	var fallback: Array = []
	for uid in bucket:
		if chosen_ids.has(uid) or not _is_upgrade_eligible(uid):
			continue
		if exclude_ids.has(uid):
			fallback.append(uid)
		else:
			preferred.append(uid)
	if not preferred.is_empty():
		return str(preferred[randi() % preferred.size()])
	if not fallback.is_empty():
		return str(fallback[randi() % fallback.size()])
	return ""


func get_upgrade_choices(exclude_ids: Array = []) -> Array:
	var chosen_ids: Array = []
	var choices: Array = []

	# Slot 1: Offensive stat upgrade
	var offense_pick: String = _pick_from_bucket(["damage", "haste", "crit", "cleave"], chosen_ids, exclude_ids)
	if not offense_pick.is_empty():
		chosen_ids.append(offense_pick)
		choices.append(_make_standard_choice(offense_pick))

	# Slot 2: Survival, Defense, Sustain, or Mobility
	var utility_pick: String = _pick_from_bucket(["health", "vampiric", "fortress", "swiftness"], chosen_ids, exclude_ids)
	if not utility_pick.is_empty():
		chosen_ids.append(utility_pick)
		choices.append(_make_standard_choice(utility_pick))

	# Slot 3: Elemental Boost XP upgrade (no spells unlocked on level up!)
	if not exclude_ids.has("elemental_boost"):
		chosen_ids.append("elemental_boost")
		choices.append(_make_standard_choice("elemental_boost"))
	else:
		var alt_pick: String = _pick_from_bucket(["crit", "haste", "vampiric", "cleave", "swiftness", "fortress", "damage", "health"], chosen_ids, exclude_ids)
		if not alt_pick.is_empty():
			chosen_ids.append(alt_pick)
			choices.append(_make_standard_choice(alt_pick))
		else:
			chosen_ids.append("elemental_boost")
			choices.append(_make_standard_choice("elemental_boost"))

	var all_ids: Array = ["elemental_boost", "damage", "health", "haste", "crit", "vampiric", "fortress", "swiftness", "cleave"]
	while choices.size() < 3:
		var extra: String = _pick_from_bucket(all_ids, chosen_ids, exclude_ids)
		if extra.is_empty():
			break
		chosen_ids.append(extra)
		choices.append(_make_standard_choice(extra))

	return choices


func consume_level_up() -> void:
	pending_level_ups = maxi(0, pending_level_ups - 1)


func export_state() -> Dictionary:
	return {
		"level": level,
		"current_xp": current_xp,
		"xp_to_next": xp_to_next,
		"elemental_boost_rank": elemental_boost_rank,
		"active_element": active_element,
		"upgrade_counts": upgrade_counts.duplicate(true),
	}


func import_state(data: Dictionary) -> void:
	if data.is_empty():
		return
	level = maxi(1, int(data.get("level", 1)))
	current_xp = maxi(0, int(data.get("current_xp", 0)))
	xp_to_next = maxi(BASE_XP_TO_NEXT, int(data.get("xp_to_next", BASE_XP_TO_NEXT)))
	elemental_boost_rank = maxi(0, int(data.get("elemental_boost_rank", 0)))
	active_element = str(data.get("active_element", "arcane"))
	upgrade_counts = (data.get("upgrade_counts", {}) as Dictionary).duplicate(true)
	pending_level_ups = 0
	xp_changed.emit(current_xp, xp_to_next, level)
	element_changed.emit(active_element, get_active_spell_info())
