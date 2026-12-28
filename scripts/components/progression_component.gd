class_name ProgressionComponent
extends Node
## Tracks player XP, level ups, stat upgrades, and unlocked elemental spells.

signal xp_changed(current_xp: int, xp_to_next: int, level: int)
signal leveled_up(new_level: int)
signal element_changed(element_id: String, spell_info: Dictionary)

const SPELL_DATA: Dictionary = {
	"arcane": {
		"id": "arcane",
		"label": "Arcane Bolt",
		"color": Color(0.35, 0.85, 1.0, 1.0),
		"speed": 18.0,
		"bonus_damage": 0,
		"splash_radius": 0.0,
		"slow_duration": 0.0,
		"chain_radius": 0.0,
		"burn_duration": 0.0,
		"burn_dps": 0,
		"poison_duration": 0.0,
		"poison_dps": 0,
		"shock_duration": 0.0,
	},
	"fire": {
		"id": "fire",
		"label": "Fireball",
		"color": Color(1.0, 0.42, 0.12, 1.0),
		"speed": 15.0,
		"bonus_damage": 12,
		"splash_radius": 3.5,
		"slow_duration": 0.0,
		"chain_radius": 0.0,
		"burn_duration": 3.2,
		"burn_dps": 5,
		"poison_duration": 0.0,
		"poison_dps": 0,
		"shock_duration": 0.0,
	},
	"frost": {
		"id": "frost",
		"label": "Ice Lance",
		"color": Color(0.55, 0.94, 1.0, 1.0),
		"speed": 20.5,
		"bonus_damage": 5,
		"splash_radius": 0.0,
		"slow_duration": 2.8,
		"chain_radius": 0.0,
		"burn_duration": 0.0,
		"burn_dps": 0,
		"poison_duration": 0.0,
		"poison_dps": 0,
		"shock_duration": 0.0,
	},
	"lightning": {
		"id": "lightning",
		"label": "Lightning Bolt",
		"color": Color(1.0, 0.92, 0.28, 1.0),
		"speed": 26.0,
		"bonus_damage": 7,
		"splash_radius": 0.0,
		"slow_duration": 0.0,
		"chain_radius": 7.0,
		"burn_duration": 0.0,
		"burn_dps": 0,
		"poison_duration": 0.0,
		"poison_dps": 0,
		"shock_duration": 1.6,
	},
	"poison": {
		"id": "poison",
		"label": "Poison Bolt",
		"color": Color(0.36, 0.98, 0.24, 1.0),
		"speed": 17.0,
		"bonus_damage": 6,
		"splash_radius": 0.0,
		"slow_duration": 0.0,
		"chain_radius": 0.0,
		"burn_duration": 0.0,
		"burn_dps": 0,
		"poison_duration": 4.5,
		"poison_dps": 6,
		"shock_duration": 0.0,
	},
}

const ELEMENT_ORDER: Array = ["fire", "frost", "lightning", "poison"]

var level: int = 1
var current_xp: int = 0
var xp_to_next: int = 100
var pending_level_ups: int = 0

var unlocked_elements: Array = ["arcane"]
var active_element: String = "arcane"
var element_levels: Dictionary = {"arcane": 1}


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	current_xp += amount
	while current_xp >= xp_to_next:
		current_xp -= xp_to_next
		level += 1
		pending_level_ups += 1
		xp_to_next = int(round(xp_to_next * 1.45))
		leveled_up.emit(level)
	xp_changed.emit(current_xp, xp_to_next, level)


func get_active_spell_info() -> Dictionary:
	var base: Dictionary = SPELL_DATA.get(active_element, SPELL_DATA["arcane"]).duplicate()
	var spell_lvl: int = int(element_levels.get(active_element, 1))
	base["spell_level"] = spell_lvl
	base["bonus_damage"] = int(base["bonus_damage"]) + (spell_lvl - 1) * 8
	if int(base.get("burn_dps", 0)) > 0:
		base["burn_dps"] = int(base["burn_dps"]) + (spell_lvl - 1) * 2
	if int(base.get("poison_dps", 0)) > 0:
		base["poison_dps"] = int(base["poison_dps"]) + (spell_lvl - 1) * 2
	return base


func cycle_element() -> Dictionary:
	if unlocked_elements.size() > 1:
		var idx: int = unlocked_elements.find(active_element)
		idx = (idx + 1) % unlocked_elements.size()
		active_element = unlocked_elements[idx]
	var info: Dictionary = get_active_spell_info()
	element_changed.emit(active_element, info)
	return info


func unlock_or_upgrade_element(element_id: String) -> Dictionary:
	if not unlocked_elements.has(element_id):
		unlocked_elements.append(element_id)
		element_levels[element_id] = 1
	else:
		element_levels[element_id] = int(element_levels.get(element_id, 1)) + 1
	active_element = element_id
	var info: Dictionary = get_active_spell_info()
	element_changed.emit(active_element, info)
	return info


func get_upgrade_choices() -> Array:
	var next_elem: String = _pick_element_upgrade()
	var is_new_elem: bool = not unlocked_elements.has(next_elem)
	var elem_label: String = SPELL_DATA[next_elem]["label"]
	var elem_desc: String = ""
	if next_elem == "fire":
		elem_desc = "Explosive flame & smoke bolt that burns (+12 dmg)" if is_new_elem else "Upgrade Fireball (+8 dmg, +2 burn/s)"
	elif next_elem == "frost":
		elem_desc = "Snow-trailing lance that chills & slows (+5 dmg)" if is_new_elem else "Upgrade Ice Lance (+8 spell dmg)"
	elif next_elem == "lightning":
		elem_desc = "Crackling bolt that chains & shocks nearby (+7 dmg)" if is_new_elem else "Upgrade Lightning (+8 spell dmg)"
	else:
		elem_desc = "Dripping acid bolt that poisons over time (+6 dmg)" if is_new_elem else "Upgrade Poison Bolt (+8 dmg, +2 poison/s)"

	return [
		{
			"id": "damage",
			"title": "Sharpened Blade",
			"description": "+8 Sword Combo & +4 Spell Damage",
		},
		{
			"id": "health",
			"title": "Dungeon Vitality",
			"description": "+25 Max HP & Restore 40 HP",
		},
		{
			"id": "element",
			"element_id": next_elem,
			"title": ("Unlock " if is_new_elem else "Power Up ") + elem_label,
			"description": elem_desc,
		},
	]


func consume_level_up() -> void:
	pending_level_ups = maxi(0, pending_level_ups - 1)


func _pick_element_upgrade() -> String:
	for elem in ELEMENT_ORDER:
		if not unlocked_elements.has(elem):
			return elem
	return ELEMENT_ORDER[level % ELEMENT_ORDER.size()]


func export_state() -> Dictionary:
	return {
		"level": level,
		"current_xp": current_xp,
		"xp_to_next": xp_to_next,
		"unlocked_elements": unlocked_elements.duplicate(true),
		"active_element": active_element,
		"element_levels": element_levels.duplicate(true),
	}


func import_state(data: Dictionary) -> void:
	if data.is_empty():
		return
	level = int(data.get("level", 1))
	current_xp = int(data.get("current_xp", 0))
	xp_to_next = int(data.get("xp_to_next", 100))
	unlocked_elements = (data.get("unlocked_elements", ["arcane"]) as Array).duplicate(true)
	active_element = str(data.get("active_element", "arcane"))
	element_levels = (data.get("element_levels", {"arcane": 1}) as Dictionary).duplicate(true)
	pending_level_ups = 0
	xp_changed.emit(current_xp, xp_to_next, level)
	element_changed.emit(active_element, get_active_spell_info())
