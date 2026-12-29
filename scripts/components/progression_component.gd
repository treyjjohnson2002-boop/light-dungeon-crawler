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
		"intensity": 1,
		"intensity_label": "Light",
		"intensity_mult": 1.00,
		"mana_cost": 8,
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
		"intensity": 5,
		"intensity_label": "Extreme",
		"intensity_mult": 1.42,
		"mana_cost": 28,
		"speed": 15.0,
		"bonus_damage": 14,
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
		"intensity": 2,
		"intensity_label": "Moderate",
		"intensity_mult": 1.12,
		"mana_cost": 14,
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
		"color": Color(0.62, 0.24, 1.0, 1.0),
		"intensity": 4,
		"intensity_label": "Surge",
		"intensity_mult": 1.30,
		"mana_cost": 24,
		"speed": 26.0,
		"bonus_damage": 8,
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
		"intensity": 3,
		"intensity_label": "Potent",
		"intensity_mult": 1.20,
		"mana_cost": 18,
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
		"max_rank": 5,
	},
	"crit": {
		"id": "crit",
		"title": "Executioner's Focus",
		"category": "OFFENSE",
		"icon": "crit",
		"stat_badge": "+10% CRIT CHANCE",
		"description": "Gain +10% Critical Hit Chance to unleash devastating 1.65x burst strikes.",
		"accent": Color(1.0, 0.44, 0.24, 1.0),
		"max_rank": 5,
	},
	"vampiric": {
		"id": "vampiric",
		"title": "Sanguine Reaver",
		"category": "SUSTAIN",
		"icon": "vampiric",
		"stat_badge": "+6 HP ON KILL",
		"description": "Siphon +6 HP every time you slay an enemy, plus +10 Max HP.",
		"accent": Color(0.98, 0.26, 0.44, 1.0),
		"max_rank": 5,
	},
	"fortress": {
		"id": "fortress",
		"title": "Ironclad Bulwark",
		"category": "DEFENSE",
		"icon": "shield",
		"stat_badge": "+4 DEF  /  +10% RES",
		"description": "Harden defenses with +4 Armor Defense and +10% All Elemental Resist.",
		"accent": Color(0.50, 0.76, 1.0, 1.0),
		"max_rank": 5,
	},
	"swiftness": {
		"id": "swiftness",
		"title": "Windstrider Boots",
		"category": "MOBILITY",
		"icon": "boots",
		"stat_badge": "+0.8 SPD  /  +20 STA",
		"description": "Gain +0.8 Move Speed, +20 Max Stamina, and +6 Stamina Regen/s.",
		"accent": Color(0.32, 0.96, 0.82, 1.0),
		"max_rank": 4,
	},
	"arcane_surge": {
		"id": "arcane_surge",
		"title": "Arcane Overcharge",
		"category": "ARCANE",
		"icon": "arcane",
		"stat_badge": "+10 SPL  /  +25 MP",
		"description": "Surge spell power by +10, gain +25 Max Mana & +3 Mana/s, and cut spell CD by 12%.",
		"accent": Color(0.76, 0.48, 1.0, 1.0),
		"max_rank": 5,
	},
	"cleave": {
		"id": "cleave",
		"title": "Titan's Reach",
		"category": "OFFENSE",
		"icon": "cleave",
		"stat_badge": "+16% REACH  /  +5 ATK",
		"description": "Extend melee reach by +16%, boost knockback +15%, and add +5 Weapon DMG.",
		"accent": Color(1.0, 0.58, 0.20, 1.0),
		"max_rank": 4,
	},
}

var level: int = 1
var current_xp: int = 0
var xp_to_next: int = 100
var pending_level_ups: int = 0

var unlocked_elements: Array = ["arcane"]
var active_element: String = "arcane"
var element_levels: Dictionary = {"arcane": 1}
var upgrade_counts: Dictionary = {}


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
	base["mana_cost"] = int(base.get("mana_cost", 10)) + (spell_lvl - 1) * 2
	base["intensity_mult"] = float(base.get("intensity_mult", 1.0)) + float(spell_lvl - 1) * 0.05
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


func get_upgrade_rank(upgrade_id: String) -> int:
	return int(upgrade_counts.get(upgrade_id, 0))


func record_upgrade_taken(choice: Dictionary) -> void:
	var uid: String = str(choice.get("id", ""))
	if uid.is_empty() or uid == "element":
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


func _make_element_choice(elem_id: String) -> Dictionary:
	var is_new_elem: bool = not unlocked_elements.has(elem_id)
	var elem_info: Dictionary = SPELL_DATA.get(elem_id, SPELL_DATA["fire"])
	var elem_label: String = str(elem_info["label"])
	var elem_color: Color = elem_info["color"]
	var cur_lvl: int = int(element_levels.get(elem_id, 0))
	var int_lbl: String = str(elem_info.get("intensity_label", "Moderate"))
	var next_cost: int = int(elem_info.get("mana_cost", 12)) + (0 if is_new_elem else cur_lvl * 2)
	var elem_desc: String = ""
	var badge: String = ""
	if elem_id == "fire":
		elem_desc = "Explosive flame bolt (%s Intensity, %d MP) that splashes and burns foes." % [int_lbl, next_cost] if is_new_elem else "Empower Fireball (+8 Spell DMG, +2 Burn DPS, %s · %d MP)." % [int_lbl, next_cost]
		badge = "%s  ·  %d MP" % [int_lbl.to_upper(), next_cost] if is_new_elem else "+8 DMG  ·  %d MP" % next_cost
	elif elem_id == "frost":
		elem_desc = "Crystalline ice spear (%s Intensity, %d MP) that pierces and chills enemies." % [int_lbl, next_cost] if is_new_elem else "Empower Ice Lance (+8 Spell DMG, sharper chill, %s · %d MP)." % [int_lbl, next_cost]
		badge = "%s  ·  %d MP" % [int_lbl.to_upper(), next_cost] if is_new_elem else "+8 ICE  ·  %d MP" % next_cost
	elif elem_id == "lightning":
		elem_desc = "Crackling arc bolt (%s Intensity, %d MP) that chains between nearby foes & shocks." % [int_lbl, next_cost] if is_new_elem else "Empower Lightning Bolt (+8 Chain DMG, %s · %d MP)." % [int_lbl, next_cost]
		badge = "%s  ·  %d MP" % [int_lbl.to_upper(), next_cost] if is_new_elem else "+8 ARC  ·  %d MP" % next_cost
	else:
		elem_desc = "Corrosive acid glob (%s Intensity, %d MP) that dissolves enemies with Poison DoT." % [int_lbl, next_cost] if is_new_elem else "Empower Poison Bolt (+8 Spell DMG, +2 Poison DPS, %s · %d MP)." % [int_lbl, next_cost]
		badge = "%s  ·  %d MP" % [int_lbl.to_upper(), next_cost] if is_new_elem else "+8 PSN  ·  %d MP" % next_cost

	return {
		"id": "element",
		"element_id": elem_id,
		"title": ("Unlock " if is_new_elem else "Power Up ") + elem_label,
		"category": "ARCANE",
		"icon": "element_" + elem_id,
		"stat_badge": badge,
		"description": elem_desc,
		"accent": elem_color,
		"rank_text": "NEW SPELL!" if is_new_elem else ("LV %d -> %d" % [cur_lvl, cur_lvl + 1]),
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

	# Slot 1: Offensive power-up (Sharpened Blade, Haste, Crit, or Titan's Reach)
	var offense_pick: String = _pick_from_bucket(["damage", "haste", "crit", "cleave"], chosen_ids, exclude_ids)
	if not offense_pick.is_empty():
		chosen_ids.append(offense_pick)
		choices.append(_make_standard_choice(offense_pick))

	# Slot 2: Survival, Defense, Sustain, or Mobility
	var utility_pick: String = _pick_from_bucket(["health", "vampiric", "fortress", "swiftness"], chosen_ids, exclude_ids)
	if not utility_pick.is_empty():
		chosen_ids.append(utility_pick)
		choices.append(_make_standard_choice(utility_pick))

	# Slot 3: Elemental Spell unlock/upgrade or Arcane Overcharge / Wildcard
	var has_locked_elem: bool = false
	for elem in ELEMENT_ORDER:
		if not unlocked_elements.has(elem):
			has_locked_elem = true
			break

	var want_elem: bool = (has_locked_elem and not exclude_ids.has("element")) or (randf() < 0.52 and not exclude_ids.has("element"))
	if want_elem:
		var next_elem: String = _pick_element_upgrade()
		chosen_ids.append("element")
		choices.append(_make_element_choice(next_elem))
	else:
		var arcane_pick: String = _pick_from_bucket(["arcane_surge", "crit", "haste", "vampiric", "cleave", "swiftness", "fortress"], chosen_ids, exclude_ids)
		if not arcane_pick.is_empty():
			chosen_ids.append(arcane_pick)
			choices.append(_make_standard_choice(arcane_pick))
		else:
			choices.append(_make_element_choice(_pick_element_upgrade()))

	# Guarantee 3 cards even if many capped upgrades are maxed out
	var all_ids: Array = ["damage", "health", "arcane_surge", "haste", "crit", "vampiric", "fortress", "swiftness", "cleave"]
	while choices.size() < 3:
		var extra: String = _pick_from_bucket(all_ids, chosen_ids, exclude_ids)
		if extra.is_empty():
			choices.append(_make_element_choice(_pick_element_upgrade()))
			break
		chosen_ids.append(extra)
		choices.append(_make_standard_choice(extra))

	return choices


func consume_level_up() -> void:
	pending_level_ups = maxi(0, pending_level_ups - 1)


func _pick_element_upgrade() -> String:
	var locked: Array = []
	for elem in ELEMENT_ORDER:
		if not unlocked_elements.has(elem):
			locked.append(elem)
	if not locked.is_empty():
		return str(locked[0])
	return str(ELEMENT_ORDER[randi() % ELEMENT_ORDER.size()])


func export_state() -> Dictionary:
	return {
		"level": level,
		"current_xp": current_xp,
		"xp_to_next": xp_to_next,
		"unlocked_elements": unlocked_elements.duplicate(true),
		"active_element": active_element,
		"element_levels": element_levels.duplicate(true),
		"upgrade_counts": upgrade_counts.duplicate(true),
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
	upgrade_counts = (data.get("upgrade_counts", {}) as Dictionary).duplicate(true)
	pending_level_ups = 0
	xp_changed.emit(current_xp, xp_to_next, level)
	element_changed.emit(active_element, get_active_spell_info())
