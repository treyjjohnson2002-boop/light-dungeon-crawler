class_name InventoryComponent
extends Node
## Per-player gold, consumable bag, and Weapon / Armor / Relic equipment slots.
## Keeps item catalog and stat bonuses centralized and co-op friendly.

signal inventory_changed(snapshot: Dictionary)

const MAX_BAG_SLOTS: int = 14

const RARITY_COLORS: Dictionary = {
	"common": Color(0.86, 0.88, 0.92, 1.0),
	"rare": Color(0.32, 0.72, 1.0, 1.0),
	"epic": Color(0.78, 0.42, 1.0, 1.0),
	"legendary": Color(1.0, 0.78, 0.22, 1.0),
}

const ITEM_DB: Dictionary = {
	"health_potion": {
		"id": "health_potion",
		"name": "Health Potion",
		"type": "consumable",
		"rarity": "common",
		"color": Color(0.95, 0.22, 0.3, 1.0),
		"trim_color": Color(1.0, 0.72, 0.72, 1.0),
		"description": "Restore 45 HP",
		"heal": 45,
		"buy_price": 25,
		"sell_value": 7,
	},
	"fury_elixir": {
		"id": "fury_elixir",
		"name": "Fury Elixir",
		"type": "consumable",
		"rarity": "rare",
		"color": Color(1.0, 0.56, 0.14, 1.0),
		"trim_color": Color(1.0, 0.88, 0.45, 1.0),
		"description": "+45% Sword & Spell damage for 15s",
		"buff_mult": 1.45,
		"buff_duration": 15.0,
		"buy_price": 60,
		"sell_value": 16,
	},
	"tempered_blade": {
		"id": "tempered_blade",
		"name": "Tempered Blade",
		"type": "weapon",
		"rarity": "common",
		"color": Color(0.82, 0.88, 0.95, 1.0),
		"trim_color": Color(0.55, 0.62, 0.72, 1.0),
		"description": "+6 Sword Damage",
		"melee_bonus": 6,
		"buy_price": 52,
		"sell_value": 13,
	},
	"crimson_fang": {
		"id": "crimson_fang",
		"name": "Crimson Fang",
		"type": "weapon",
		"rarity": "rare",
		"color": Color(0.95, 0.28, 0.38, 1.0),
		"trim_color": Color(1.0, 0.72, 0.35, 1.0),
		"description": "+12 Sword Dmg, +4 Spell Dmg",
		"melee_bonus": 12,
		"spell_bonus": 4,
		"buy_price": 120,
		"sell_value": 32,
	},
	"obsidian_reaver": {
		"id": "obsidian_reaver",
		"name": "Obsidian Reaver",
		"type": "weapon",
		"rarity": "epic",
		"color": Color(0.82, 0.36, 1.0, 1.0),
		"trim_color": Color(1.0, 0.55, 0.18, 1.0),
		"description": "+22 Sword Dmg, +8 Spell Dmg",
		"melee_bonus": 22,
		"spell_bonus": 8,
		"buy_price": 240,
		"sell_value": 68,
	},
	"crypt_brigandine": {
		"id": "crypt_brigandine",
		"name": "Crypt Brigandine",
		"type": "armor",
		"rarity": "common",
		"color": Color(0.56, 0.36, 0.24, 1.0),
		"trim_color": Color(0.82, 0.66, 0.42, 1.0),
		"description": "+3 Defense, +15 Max HP",
		"defense_bonus": 3,
		"max_hp_bonus": 15,
		"buy_price": 55,
		"sell_value": 14,
	},
	"knight_plate": {
		"id": "knight_plate",
		"name": "Knight's Plate",
		"type": "armor",
		"rarity": "rare",
		"color": Color(0.66, 0.74, 0.84, 1.0),
		"trim_color": Color(0.32, 0.68, 1.0, 1.0),
		"description": "+6 Defense, +30 Max HP",
		"defense_bonus": 6,
		"max_hp_bonus": 30,
		"buy_price": 125,
		"sell_value": 35,
	},
	"cinder_mail": {
		"id": "cinder_mail",
		"name": "Cinderweave Mail",
		"type": "armor",
		"rarity": "rare",
		"color": Color(0.36, 0.16, 0.14, 1.0),
		"trim_color": Color(1.0, 0.46, 0.14, 1.0),
		"description": "+5 Defense, +25 Max HP, +35% Fire Res",
		"defense_bonus": 5,
		"max_hp_bonus": 25,
		"fire_res": 35,
		"buy_price": 95,
		"sell_value": 28,
	},
	"glacier_plate": {
		"id": "glacier_plate",
		"name": "Glacierguard Plate",
		"type": "armor",
		"rarity": "rare",
		"color": Color(0.38, 0.62, 0.78, 1.0),
		"trim_color": Color(0.62, 0.96, 1.0, 1.0),
		"description": "+6 Defense, +30 Max HP, +35% Frost Res",
		"defense_bonus": 6,
		"max_hp_bonus": 30,
		"frost_res": 35,
		"buy_price": 105,
		"sell_value": 32,
	},
	"ember_cuirass": {
		"id": "ember_cuirass",
		"name": "Ember Cuirass",
		"type": "armor",
		"rarity": "epic",
		"color": Color(0.42, 0.18, 0.22, 1.0),
		"trim_color": Color(1.0, 0.48, 0.14, 1.0),
		"description": "+9 Defense, +45 Max HP, +25% Fire Res",
		"defense_bonus": 9,
		"max_hp_bonus": 45,
		"fire_res": 25,
		"buy_price": 220,
		"sell_value": 64,
	},
	"storm_hauberk": {
		"id": "storm_hauberk",
		"name": "Stormbound Hauberk",
		"type": "armor",
		"rarity": "epic",
		"color": Color(0.18, 0.24, 0.42, 1.0),
		"trim_color": Color(1.0, 0.92, 0.30, 1.0),
		"description": "+8 Defense, +40 Max HP, +40% Lightning Res",
		"defense_bonus": 8,
		"max_hp_bonus": 40,
		"lightning_res": 40,
		"buy_price": 165,
		"sell_value": 50,
	},
	"plague_carapace": {
		"id": "plague_carapace",
		"name": "Plagueward Carapace",
		"type": "armor",
		"rarity": "epic",
		"color": Color(0.16, 0.30, 0.18, 1.0),
		"trim_color": Color(0.40, 0.98, 0.24, 1.0),
		"description": "+8 Defense, +40 Max HP, +40% Poison Res",
		"defense_bonus": 8,
		"max_hp_bonus": 40,
		"poison_res": 40,
		"buy_price": 165,
		"sell_value": 50,
	},
	"prismatic_mantle": {
		"id": "prismatic_mantle",
		"name": "Prismatic Aegis",
		"type": "armor",
		"rarity": "legendary",
		"color": Color(0.32, 0.42, 0.62, 1.0),
		"trim_color": Color(0.65, 0.96, 1.0, 1.0),
		"description": "+11 Defense, +55 Max HP, +25% All Elemental Res",
		"defense_bonus": 11,
		"max_hp_bonus": 55,
		"fire_res": 25,
		"frost_res": 25,
		"lightning_res": 25,
		"poison_res": 25,
		"buy_price": 290,
		"sell_value": 92,
	},
	"warden_aegis": {
		"id": "warden_aegis",
		"name": "Warden's Aegis",
		"type": "armor",
		"rarity": "legendary",
		"color": Color(0.2, 0.18, 0.26, 1.0),
		"trim_color": Color(1.0, 0.82, 0.22, 1.0),
		"description": "+13 Defense, +70 Max HP, +15% All Elemental Res",
		"defense_bonus": 13,
		"max_hp_bonus": 70,
		"fire_res": 15,
		"frost_res": 15,
		"lightning_res": 15,
		"poison_res": 15,
		"buy_price": 360,
		"sell_value": 112,
	},
	"ember_signet": {
		"id": "ember_signet",
		"name": "Ember Signet",
		"type": "relic",
		"rarity": "rare",
		"color": Color(1.0, 0.45, 0.18, 1.0),
		"trim_color": Color(1.0, 0.82, 0.35, 1.0),
		"description": "+10 Spell Damage, +15% Fire Res",
		"spell_bonus": 10,
		"fire_res": 15,
		"buy_price": 110,
		"sell_value": 30,
	},
	"guardian_charm": {
		"id": "guardian_charm",
		"name": "Guardian Charm",
		"type": "relic",
		"rarity": "rare",
		"color": Color(0.32, 0.88, 0.65, 1.0),
		"trim_color": Color(0.8, 1.0, 0.9, 1.0),
		"description": "+35 Max HP, +2 Defense",
		"max_hp_bonus": 35,
		"defense_bonus": 2,
		"buy_price": 120,
		"sell_value": 34,
	},
	"hearthstone_amulet": {
		"id": "hearthstone_amulet",
		"name": "Hearthstone Amulet",
		"type": "relic",
		"rarity": "rare",
		"color": Color(1.0, 0.56, 0.24, 1.0),
		"trim_color": Color(0.52, 0.94, 1.0, 1.0),
		"description": "+25 Max HP, +30% Fire Res, +30% Frost Res",
		"max_hp_bonus": 25,
		"fire_res": 30,
		"frost_res": 30,
		"buy_price": 110,
		"sell_value": 32,
	},
	"grounded_talisman": {
		"id": "grounded_talisman",
		"name": "Grounded Talisman",
		"type": "relic",
		"rarity": "rare",
		"color": Color(0.95, 0.90, 0.30, 1.0),
		"trim_color": Color(0.38, 0.98, 0.24, 1.0),
		"description": "+6 Spell Dmg, +30% Lightning Res, +30% Poison Res",
		"spell_bonus": 6,
		"lightning_res": 30,
		"poison_res": 30,
		"buy_price": 115,
		"sell_value": 34,
	},
	"elemental_ward_ring": {
		"id": "elemental_ward_ring",
		"name": "Ring of the Elements",
		"type": "relic",
		"rarity": "epic",
		"color": Color(0.45, 0.88, 1.0, 1.0),
		"trim_color": Color(1.0, 0.78, 0.26, 1.0),
		"description": "+8 Spell Dmg, +25 Max HP, +25% All Elemental Res",
		"spell_bonus": 8,
		"max_hp_bonus": 25,
		"fire_res": 25,
		"frost_res": 25,
		"lightning_res": 25,
		"poison_res": 25,
		"buy_price": 195,
		"sell_value": 58,
	},
	"warden_crown": {
		"id": "warden_crown",
		"name": "Warden's Crown",
		"type": "relic",
		"rarity": "legendary",
		"color": Color(1.0, 0.82, 0.22, 1.0),
		"trim_color": Color(1.0, 0.45, 0.15, 1.0),
		"description": "+16 Spell Dmg, +45 Max HP, +1.0 Speed",
		"spell_bonus": 16,
		"max_hp_bonus": 45,
		"speed_bonus": 1.0,
		"buy_price": 380,
		"sell_value": 118,
	},
}

var gold: int = 0
var bag: Array = []
var equipped_weapon: Dictionary = {}
var equipped_armor: Dictionary = {}
var equipped_relic: Dictionary = {}


func _ready() -> void:
	# Give the player 1 starting Health Potion plus any enabled Starter Shop purchases
	add_item("health_potion", 1, false)
	for starter in GameState.get_active_starter_entries():
		add_item(str(starter["item_id"]), int(starter.get("qty", 1)), true)


static func get_item_def(item_id: String) -> Dictionary:
	return ITEM_DB.get(item_id, {})


static func get_rarity_color(rarity: String) -> Color:
	return RARITY_COLORS.get(rarity, Color.WHITE)


static func get_sell_value(item_id: String) -> int:
	var def: Dictionary = get_item_def(item_id)
	if def.is_empty():
		return 0
	if def.has("sell_value"):
		return maxi(1, int(def["sell_value"]))
	match str(def.get("rarity", "common")):
		"rare":
			return 50
		"epic":
			return 110
		"legendary":
			return 185
		_:
			return 20


static func get_buy_price(item_id: String) -> int:
	var def: Dictionary = get_item_def(item_id)
	if def.is_empty():
		return 0
	if def.has("buy_price"):
		return maxi(1, int(def["buy_price"]))
	return maxi(10, get_sell_value(item_id) * 2)


func buy_item(item_id: String, price_override: int = -1) -> Dictionary:
	var def: Dictionary = get_item_def(item_id)
	if def.is_empty():
		return {"ok": false, "reason": "unknown", "message": "Unknown item."}
	var price: int = price_override if price_override > 0 else get_buy_price(item_id)
	if GameState.banked_gold < price:
		return {"ok": false, "reason": "gold", "message": "Need %dg (Treasury: %dg)." % [price, GameState.banked_gold]}

	# Check whether the item can fit before deducting gold
	var item_type: String = str(def.get("type", "consumable"))
	var can_fit: bool = bag.size() < get_max_slots()
	if not can_fit:
		if item_type == "weapon" and equipped_weapon.is_empty():
			can_fit = true
		elif item_type == "armor" and equipped_armor.is_empty():
			can_fit = true
		elif item_type == "relic" and equipped_relic.is_empty():
			can_fit = true
		elif item_type == "consumable" and get_item_count(item_id) > 0:
			can_fit = true
	if not can_fit:
		return {"ok": false, "reason": "bag_full", "message": "Backpack full! Sell an item before buying."}

	if not GameState.spend_banked_gold(price):
		return {"ok": false, "reason": "gold", "message": "Not enough gold."}
	gold = maxi(0, gold - price)
	var res: Dictionary = add_item(item_id, 1, true)
	return {
		"ok": true,
		"id": item_id,
		"name": str(def["name"]),
		"gold": price,
		"auto_equipped": bool(res.get("auto_equipped", false)),
	}


func add_gold(amount: int) -> void:
	if amount <= 0:
		return
	gold += amount
	GameState.add_banked_gold(amount)
	_emit_snapshot()


func add_item(item_id: String, qty: int = 1, allow_auto_equip: bool = true) -> Dictionary:
	var def: Dictionary = get_item_def(item_id)
	if def.is_empty() or qty <= 0:
		return {"added": false, "auto_equipped": false}

	var item_type: String = str(def.get("type", "consumable"))

	# Auto-equip into an empty weapon, armor, or relic slot on pickup
	if allow_auto_equip and item_type == "weapon" and equipped_weapon.is_empty():
		equipped_weapon = _make_entry(def, 1)
		_emit_snapshot()
		return {"added": true, "auto_equipped": true, "def": def}
	if allow_auto_equip and item_type == "armor" and equipped_armor.is_empty():
		equipped_armor = _make_entry(def, 1)
		_emit_snapshot()
		return {"added": true, "auto_equipped": true, "def": def}
	if allow_auto_equip and item_type == "relic" and equipped_relic.is_empty():
		equipped_relic = _make_entry(def, 1)
		_emit_snapshot()
		return {"added": true, "auto_equipped": true, "def": def}

	# Stack consumables by item_id
	if item_type == "consumable":
		for entry in bag:
			if str(entry["id"]) == item_id:
				entry["qty"] = int(entry["qty"]) + qty
				_emit_snapshot()
				return {"added": true, "auto_equipped": false, "def": def}

	if bag.size() >= get_max_slots():
		return {"added": false, "auto_equipped": false, "bag_full": true, "def": def}

	bag.append(_make_entry(def, qty))
	_emit_snapshot()
	return {"added": true, "auto_equipped": false, "def": def}


func get_max_slots() -> int:
	return GameState.get_max_inventory_slots()


func remove_from_bag(bag_index: int) -> Dictionary:
	if bag_index < 0 or bag_index >= bag.size():
		return {}
	var entry: Dictionary = bag[bag_index].duplicate(true)
	if str(entry.get("type", "")) == "consumable" and int(bag[bag_index]["qty"]) > 1:
		bag[bag_index]["qty"] = int(bag[bag_index]["qty"]) - 1
		entry["qty"] = 1
	else:
		bag.remove_at(bag_index)
	_emit_snapshot()
	return entry


func sell_from_bag(bag_index: int) -> Dictionary:
	if bag_index < 0 or bag_index >= bag.size():
		return {"ok": false}
	var entry: Dictionary = bag[bag_index].duplicate(true)
	var item_id: String = str(entry.get("id", ""))
	var price: int = get_sell_value(item_id)
	if price <= 0:
		return {"ok": false}
	if str(entry.get("type", "")) == "consumable" and int(bag[bag_index]["qty"]) > 1:
		bag[bag_index]["qty"] = int(bag[bag_index]["qty"]) - 1
	else:
		bag.remove_at(bag_index)
	add_gold(price)
	return {
		"ok": true,
		"id": item_id,
		"name": str(entry.get("name", item_id)),
		"gold": price,
	}


func get_extra_gear_sell_summary() -> Dictionary:
	var count: int = 0
	var total_gold: int = 0
	for entry in bag:
		var item_type: String = str(entry.get("type", ""))
		if item_type in ["weapon", "armor", "relic"]:
			count += 1
			total_gold += get_sell_value(str(entry.get("id", "")))
	return {"count": count, "gold": total_gold}


func sell_all_extra_gear() -> Dictionary:
	var remaining: Array = []
	var sold_count: int = 0
	var total_gold: int = 0
	for entry in bag:
		var item_type: String = str(entry.get("type", ""))
		if item_type in ["weapon", "armor", "relic"]:
			sold_count += 1
			total_gold += get_sell_value(str(entry.get("id", "")))
		else:
			remaining.append(entry)
	if sold_count <= 0:
		return {"ok": false, "count": 0, "gold": 0}
	bag = remaining
	add_gold(total_gold)
	return {"ok": true, "count": sold_count, "gold": total_gold}


func unequip_slot(slot_type: String) -> Dictionary:
	var target: Dictionary = {}
	if slot_type == "weapon":
		target = equipped_weapon
	elif slot_type == "armor":
		target = equipped_armor
	elif slot_type == "relic":
		target = equipped_relic
	if target.is_empty():
		return {"ok": false, "reason": "empty"}
	if bag.size() >= get_max_slots():
		return {"ok": false, "reason": "bag_full", "item": target}

	bag.append(target)
	if slot_type == "weapon":
		equipped_weapon = {}
	elif slot_type == "armor":
		equipped_armor = {}
	elif slot_type == "relic":
		equipped_relic = {}
	_emit_snapshot()
	return {"ok": true, "item": target}


func equip_from_bag(bag_index: int) -> Dictionary:
	if bag_index < 0 or bag_index >= bag.size():
		return {}
	var entry: Dictionary = bag[bag_index]
	var item_type: String = str(entry.get("type", ""))
	if item_type == "weapon":
		var previous: Dictionary = equipped_weapon
		equipped_weapon = entry
		bag.remove_at(bag_index)
		if not previous.is_empty():
			bag.insert(bag_index, previous)
		_emit_snapshot()
		return equipped_weapon
	elif item_type == "armor":
		var previous: Dictionary = equipped_armor
		equipped_armor = entry
		bag.remove_at(bag_index)
		if not previous.is_empty():
			bag.insert(bag_index, previous)
		_emit_snapshot()
		return equipped_armor
	elif item_type == "relic":
		var previous: Dictionary = equipped_relic
		equipped_relic = entry
		bag.remove_at(bag_index)
		if not previous.is_empty():
			bag.insert(bag_index, previous)
		_emit_snapshot()
		return equipped_relic
	return {}


func consume_from_bag(bag_index: int) -> Dictionary:
	if bag_index < 0 or bag_index >= bag.size():
		return {}
	var entry: Dictionary = bag[bag_index]
	if str(entry.get("type", "")) != "consumable":
		return {}
	var def: Dictionary = get_item_def(str(entry["id"]))
	entry["qty"] = int(entry["qty"]) - 1
	if int(entry["qty"]) <= 0:
		bag.remove_at(bag_index)
	_emit_snapshot()
	return def


func consume_by_id(item_id: String) -> Dictionary:
	for i in range(bag.size()):
		if str(bag[i]["id"]) == item_id:
			return consume_from_bag(i)
	return {}


func get_item_count(item_id: String) -> int:
	var total: int = 0
	for entry in bag:
		if str(entry["id"]) == item_id:
			total += int(entry["qty"])
	return total


func has_item_anywhere(item_id: String) -> bool:
	if str(equipped_weapon.get("id", "")) == item_id:
		return true
	if str(equipped_armor.get("id", "")) == item_id:
		return true
	if str(equipped_relic.get("id", "")) == item_id:
		return true
	for entry in bag:
		if str(entry["id"]) == item_id:
			return true
	return false


func get_stat_bonuses() -> Dictionary:
	var melee_b: int = 0
	var spell_b: int = 0
	var hp_b: int = 0
	var def_b: int = 0
	var spd_b: float = 0.0
	var fire_r: int = 0
	var frost_r: int = 0
	var lightning_r: int = 0
	var poison_r: int = 0

	for slot in [equipped_weapon, equipped_armor, equipped_relic]:
		if slot.is_empty():
			continue
		var def: Dictionary = get_item_def(str(slot["id"]))
		melee_b += int(def.get("melee_bonus", 0))
		spell_b += int(def.get("spell_bonus", 0))
		hp_b += int(def.get("max_hp_bonus", 0))
		def_b += int(def.get("defense_bonus", 0))
		spd_b += float(def.get("speed_bonus", 0.0))
		fire_r += int(def.get("fire_res", 0))
		frost_r += int(def.get("frost_res", 0))
		lightning_r += int(def.get("lightning_res", 0))
		poison_r += int(def.get("poison_res", 0))

	return {
		"melee_bonus": melee_b,
		"spell_bonus": spell_b,
		"max_hp_bonus": hp_b,
		"defense_bonus": def_b,
		"speed_bonus": spd_b,
		"fire_res": clampi(fire_r, 0, 75),
		"frost_res": clampi(frost_r, 0, 75),
		"lightning_res": clampi(lightning_r, 0, 75),
		"poison_res": clampi(poison_r, 0, 75),
	}


func get_snapshot() -> Dictionary:
	return {
		"gold": gold,
		"potions": get_item_count("health_potion"),
		"bag_count": bag.size(),
		"max_slots": get_max_slots(),
		"bag": bag.duplicate(true),
		"weapon": equipped_weapon.duplicate(true),
		"armor": equipped_armor.duplicate(true),
		"relic": equipped_relic.duplicate(true),
		"bonuses": get_stat_bonuses(),
	}


func import_snapshot(snap: Dictionary) -> void:
	if snap.is_empty():
		return
	gold = int(snap.get("gold", 0))
	bag = (snap.get("bag", []) as Array).duplicate(true)
	equipped_weapon = (snap.get("weapon", {}) as Dictionary).duplicate(true)
	equipped_armor = (snap.get("armor", {}) as Dictionary).duplicate(true)
	equipped_relic = (snap.get("relic", {}) as Dictionary).duplicate(true)
	_emit_snapshot()


func _make_entry(def: Dictionary, qty: int) -> Dictionary:
	return {
		"id": str(def["id"]),
		"name": str(def["name"]),
		"type": str(def["type"]),
		"rarity": str(def["rarity"]),
		"description": str(def["description"]),
		"qty": qty,
	}


func _emit_snapshot() -> void:
	inventory_changed.emit(get_snapshot())
