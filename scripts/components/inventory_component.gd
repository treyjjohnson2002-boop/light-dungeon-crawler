class_name InventoryComponent
extends Node
## Per-player gold, consumable bag, and 6 Equipment Slots:
## Weapon (Sword / Axe / Dagger / Bow / Staff / Wand), Armor, Ring, Necklace, Bracelet, and Relic.
## Keeps item catalog, spellcasting focus checks, and stat bonuses centralized and co-op friendly.

signal inventory_changed(snapshot: Dictionary)

const MAX_BAG_SLOTS: int = 14
const GEAR_TYPES: Array = ["weapon", "armor", "ring", "necklace", "bracelet", "relic"]

const RARITY_COLORS: Dictionary = {
	"common": Color(0.86, 0.88, 0.92, 1.0),
	"rare": Color(0.32, 0.72, 1.0, 1.0),
	"epic": Color(0.78, 0.42, 1.0, 1.0),
	"legendary": Color(1.0, 0.78, 0.22, 1.0),
}

const ITEM_DB: Dictionary = {
	# === CONSUMABLES ===
	"health_potion": {
		"id": "health_potion",
		"name": "Health Potion",
		"type": "consumable",
		"rarity": "common",
		"color": Color(0.95, 0.22, 0.3, 1.0),
		"trim_color": Color(1.0, 0.72, 0.72, 1.0),
		"description": "Restore 50 HP",
		"heal": 50,
		"buy_price": 25,
		"sell_value": 8,
	},
	"mana_potion": {
		"id": "mana_potion",
		"name": "Mana Potion",
		"type": "consumable",
		"rarity": "common",
		"color": Color(0.24, 0.56, 1.0, 1.0),
		"trim_color": Color(0.68, 0.90, 1.0, 1.0),
		"description": "Restore 65 Mana",
		"mana_restore": 65,
		"buy_price": 25,
		"sell_value": 8,
	},
	"fury_elixir": {
		"id": "fury_elixir",
		"name": "Fury Elixir",
		"type": "consumable",
		"rarity": "rare",
		"color": Color(1.0, 0.56, 0.14, 1.0),
		"trim_color": Color(1.0, 0.88, 0.45, 1.0),
		"description": "+45% Weapon & Spell damage for 15s",
		"buff_mult": 1.45,
		"buff_duration": 15.0,
		"buy_price": 55,
		"sell_value": 18,
	},

	# === SWORDS (Balanced 3-hit melee combo) ===
	"iron_shortsword": {
		"id": "iron_shortsword",
		"name": "Iron Shortsword",
		"type": "weapon",
		"weapon_class": "sword",
		"rarity": "common",
		"color": Color(0.76, 0.80, 0.86, 1.0),
		"trim_color": Color(0.55, 0.48, 0.34, 1.0),
		"description": "[Sword] Balanced melee blade (+2 Melee DMG)",
		"melee_bonus": 2,
		"buy_price": 30,
		"sell_value": 9,
	},
	"tempered_blade": {
		"id": "tempered_blade",
		"name": "Tempered Blade",
		"type": "weapon",
		"weapon_class": "sword",
		"rarity": "common",
		"color": Color(0.82, 0.88, 0.95, 1.0),
		"trim_color": Color(0.55, 0.62, 0.72, 1.0),
		"description": "[Sword] +6 Melee DMG",
		"melee_bonus": 6,
		"buy_price": 58,
		"sell_value": 18,
	},
	"crimson_fang": {
		"id": "crimson_fang",
		"name": "Crimson Fang",
		"type": "weapon",
		"weapon_class": "sword",
		"rarity": "rare",
		"color": Color(0.95, 0.28, 0.38, 1.0),
		"trim_color": Color(1.0, 0.72, 0.35, 1.0),
		"description": "[Sword] +11 Melee DMG, +6% Atk Speed",
		"melee_bonus": 11,
		"attack_speed_bonus": 0.06,
		"buy_price": 125,
		"sell_value": 38,
	},
	"obsidian_reaver": {
		"id": "obsidian_reaver",
		"name": "Obsidian Reaver",
		"type": "weapon",
		"weapon_class": "sword",
		"rarity": "epic",
		"color": Color(0.82, 0.36, 1.0, 1.0),
		"trim_color": Color(1.0, 0.55, 0.18, 1.0),
		"description": "[Sword · Void] +19 Melee DMG, +10% Atk Speed",
		"melee_bonus": 19,
		"attack_speed_bonus": 0.10,
		"weapon_element": "void",
		"buy_price": 245,
		"sell_value": 74,
	},
	# Additional Swords across all 4 tiers (Elementless + Fire/Frost/Lightning/Poison/Void)
	"bronze_gladius": {
		"id": "bronze_gladius",
		"name": "Bronze Gladius",
		"type": "weapon",
		"weapon_class": "sword",
		"rarity": "common",
		"color": Color(0.82, 0.62, 0.36, 1.0),
		"trim_color": Color(0.46, 0.30, 0.18, 1.0),
		"description": "[Sword · Physical] Sturdy legion blade (+4 Melee DMG, +1 DEF)",
		"melee_bonus": 4,
		"defense_bonus": 1,
		"buy_price": 44,
		"sell_value": 14,
	},
	"ember_broadsword": {
		"id": "ember_broadsword",
		"name": "Ember Broadsword",
		"type": "weapon",
		"weapon_class": "sword",
		"rarity": "common",
		"color": Color(0.96, 0.44, 0.16, 1.0),
		"trim_color": Color(1.0, 0.80, 0.30, 1.0),
		"description": "[Sword · Fire] Scorching iron edge (+5 Melee DMG)",
		"melee_bonus": 5,
		"weapon_element": "fire",
		"buy_price": 62,
		"sell_value": 19,
	},
	"glacier_saber": {
		"id": "glacier_saber",
		"name": "Glacier Saber",
		"type": "weapon",
		"weapon_class": "sword",
		"rarity": "rare",
		"color": Color(0.52, 0.92, 1.0, 1.0),
		"trim_color": Color(0.88, 0.96, 1.0, 1.0),
		"description": "[Sword · Frost] Chilling curved blade (+12 Melee DMG, +8% Atk Speed)",
		"melee_bonus": 12,
		"attack_speed_bonus": 0.08,
		"weapon_element": "frost",
		"buy_price": 135,
		"sell_value": 41,
	},
	"knight_greatsword": {
		"id": "knight_greatsword",
		"name": "Vanguard Claymore",
		"type": "weapon",
		"weapon_class": "sword",
		"rarity": "rare",
		"color": Color(0.78, 0.84, 0.92, 1.0),
		"trim_color": Color(0.96, 0.80, 0.32, 1.0),
		"description": "[Sword · Physical] Heavy pure-steel claymore (+14 Melee DMG, +15 HP)",
		"melee_bonus": 14,
		"max_hp_bonus": 15,
		"buy_price": 142,
		"sell_value": 43,
	},
	"stormcaller_blade": {
		"id": "stormcaller_blade",
		"name": "Stormcaller Blade",
		"type": "weapon",
		"weapon_class": "sword",
		"rarity": "epic",
		"color": Color(0.66, 0.32, 1.0, 1.0),
		"trim_color": Color(0.55, 0.92, 1.0, 1.0),
		"description": "[Sword · Lightning] Crackling arc saber (+18 Melee DMG, +14% Atk Speed)",
		"melee_bonus": 18,
		"attack_speed_bonus": 0.14,
		"weapon_element": "lightning",
		"buy_price": 240,
		"sell_value": 72,
	},
	"venomspine_rapier": {
		"id": "venomspine_rapier",
		"name": "Venomspine Rapier",
		"type": "weapon",
		"weapon_class": "sword",
		"rarity": "epic",
		"color": Color(0.34, 0.96, 0.30, 1.0),
		"trim_color": Color(0.18, 0.36, 0.22, 1.0),
		"description": "[Sword · Poison] Acid-etched duelist blade (+17 Melee DMG, +16% Atk Speed)",
		"melee_bonus": 17,
		"attack_speed_bonus": 0.16,
		"weapon_element": "poison",
		"buy_price": 238,
		"sell_value": 71,
	},
	"sunforge_excalibur": {
		"id": "sunforge_excalibur",
		"name": "Sunforge Excalibur",
		"type": "weapon",
		"weapon_class": "sword",
		"rarity": "legendary",
		"color": Color(1.0, 0.78, 0.22, 1.0),
		"trim_color": Color(1.0, 0.42, 0.12, 1.0),
		"description": "[Sword · Fire] Blazing royal relic blade (+27 Melee DMG, +12% Atk Speed, +25 HP)",
		"melee_bonus": 27,
		"attack_speed_bonus": 0.12,
		"max_hp_bonus": 25,
		"weapon_element": "fire",
		"buy_price": 355,
		"sell_value": 108,
	},
	"eclipse_voidblade": {
		"id": "eclipse_voidblade",
		"name": "Eclipse Voidblade",
		"type": "weapon",
		"weapon_class": "sword",
		"rarity": "legendary",
		"color": Color(0.62, 0.14, 0.98, 1.0),
		"trim_color": Color(0.96, 0.42, 1.0, 1.0),
		"description": "[Sword · Void] Rift-cleaving dark blade (+28 Melee DMG, +15% Atk Speed, +20 MP)",
		"melee_bonus": 28,
		"attack_speed_bonus": 0.15,
		"max_mana_bonus": 20,
		"weapon_element": "void",
		"buy_price": 370,
		"sell_value": 112,
	},
	"adamant_kingblade": {
		"id": "adamant_kingblade",
		"name": "Adamant Kingblade",
		"type": "weapon",
		"weapon_class": "sword",
		"rarity": "legendary",
		"color": Color(0.90, 0.94, 1.0, 1.0),
		"trim_color": Color(1.0, 0.84, 0.30, 1.0),
		"description": "[Sword · Physical] Unbreakable pure-steel greatsword (+31 Melee DMG, +4 DEF, +30 HP)",
		"melee_bonus": 31,
		"defense_bonus": 4,
		"max_hp_bonus": 30,
		"buy_price": 365,
		"sell_value": 110,
	},

	# === AXES (Heavy high-damage wide cleave + knockback) ===
	"cleaver_hatchet": {
		"id": "cleaver_hatchet",
		"name": "Cleaver Hatchet",
		"type": "weapon",
		"weapon_class": "axe",
		"rarity": "common",
		"color": Color(0.72, 0.74, 0.78, 1.0),
		"trim_color": Color(0.56, 0.34, 0.18, 1.0),
		"description": "[Axe] Heavy wide cleave (+9 Melee DMG)",
		"melee_bonus": 9,
		"buy_price": 68,
		"sell_value": 20,
	},
	"frostbone_battleaxe": {
		"id": "frostbone_battleaxe",
		"name": "Frostbone Battleaxe",
		"type": "weapon",
		"weapon_class": "axe",
		"rarity": "rare",
		"color": Color(0.48, 0.88, 1.0, 1.0),
		"trim_color": Color(0.86, 0.84, 0.74, 1.0),
		"description": "[Axe] Chilling heavy cleave (+15 Melee DMG, +15% Frost Res)",
		"melee_bonus": 15,
		"frost_res": 15,
		"weapon_element": "frost",
		"buy_price": 145,
		"sell_value": 44,
	},
	"obsidian_waraxe": {
		"id": "obsidian_waraxe",
		"name": "Marrow's Waraxe",
		"type": "weapon",
		"weapon_class": "axe",
		"rarity": "legendary",
		"color": Color(1.0, 0.44, 0.18, 1.0),
		"trim_color": Color(1.0, 0.84, 0.28, 1.0),
		"description": "[Axe · Fire] Colossal flaming cleave (+26 Melee DMG, +20 HP)",
		"melee_bonus": 26,
		"max_hp_bonus": 20,
		"weapon_element": "fire",
		"buy_price": 320,
		"sell_value": 98,
	},
	# Additional Axes across all 4 tiers
	"woodsman_broadaxe": {
		"id": "woodsman_broadaxe",
		"name": "Ironwood Broadaxe",
		"type": "weapon",
		"weapon_class": "axe",
		"rarity": "common",
		"color": Color(0.66, 0.70, 0.76, 1.0),
		"trim_color": Color(0.48, 0.30, 0.16, 1.0),
		"description": "[Axe · Physical] Heavy timber splitter (+11 Melee DMG)",
		"melee_bonus": 11,
		"buy_price": 74,
		"sell_value": 22,
	},
	"briar_chopper": {
		"id": "briar_chopper",
		"name": "Briarwood Chopper",
		"type": "weapon",
		"weapon_class": "axe",
		"rarity": "common",
		"color": Color(0.32, 0.82, 0.36, 1.0),
		"trim_color": Color(0.42, 0.28, 0.16, 1.0),
		"description": "[Axe · Poison] Thorn-sap hatchet (+8 Melee DMG)",
		"melee_bonus": 8,
		"weapon_element": "poison",
		"buy_price": 72,
		"sell_value": 22,
	},
	"volcanic_cleaver": {
		"id": "volcanic_cleaver",
		"name": "Volcanic Cleaver",
		"type": "weapon",
		"weapon_class": "axe",
		"rarity": "rare",
		"color": Color(1.0, 0.46, 0.14, 1.0),
		"trim_color": Color(0.28, 0.20, 0.18, 1.0),
		"description": "[Axe · Fire] Magma-rimmed waraxe (+16 Melee DMG, +15% Fire Res)",
		"melee_bonus": 16,
		"fire_res": 15,
		"weapon_element": "fire",
		"buy_price": 152,
		"sell_value": 46,
	},
	"thunder_halberd": {
		"id": "thunder_halberd",
		"name": "Thunder Halberd",
		"type": "weapon",
		"weapon_class": "axe",
		"rarity": "epic",
		"color": Color(0.62, 0.28, 1.0, 1.0),
		"trim_color": Color(0.95, 0.82, 0.30, 1.0),
		"description": "[Axe · Lightning] Storm-forged poleaxe (+22 Melee DMG, +8% Atk Speed)",
		"melee_bonus": 22,
		"attack_speed_bonus": 0.08,
		"weapon_element": "lightning",
		"buy_price": 252,
		"sell_value": 76,
	},
	"abyssal_executioner": {
		"id": "abyssal_executioner",
		"name": "Abyssal Executioner",
		"type": "weapon",
		"weapon_class": "axe",
		"rarity": "epic",
		"color": Color(0.58, 0.14, 0.94, 1.0),
		"trim_color": Color(0.88, 0.40, 1.0, 1.0),
		"description": "[Axe · Void] Gravity-rending greataxe (+23 Melee DMG, +15 HP)",
		"melee_bonus": 23,
		"max_hp_bonus": 15,
		"weapon_element": "void",
		"buy_price": 264,
		"sell_value": 80,
	},
	"titan_ironbreaker": {
		"id": "titan_ironbreaker",
		"name": "Titan Ironbreaker",
		"type": "weapon",
		"weapon_class": "axe",
		"rarity": "epic",
		"color": Color(0.82, 0.84, 0.88, 1.0),
		"trim_color": Color(0.92, 0.72, 0.24, 1.0),
		"description": "[Axe · Physical] Massive pure-iron greataxe (+25 Melee DMG, +3 DEF)",
		"melee_bonus": 25,
		"defense_bonus": 3,
		"buy_price": 258,
		"sell_value": 78,
	},
	"glacius_frostcleaver": {
		"id": "glacius_frostcleaver",
		"name": "Glacius Frostcleaver",
		"type": "weapon",
		"weapon_class": "axe",
		"rarity": "legendary",
		"color": Color(0.46, 0.92, 1.0, 1.0),
		"trim_color": Color(0.92, 0.98, 1.0, 1.0),
		"description": "[Axe · Frost] Sovereign glacier battleaxe (+29 Melee DMG, +25% Frost Res, +25 HP)",
		"melee_bonus": 29,
		"frost_res": 25,
		"max_hp_bonus": 25,
		"weapon_element": "frost",
		"buy_price": 355,
		"sell_value": 108,
	},
	"singularity_reaper_axe": {
		"id": "singularity_reaper_axe",
		"name": "Singularity Greataxe",
		"type": "weapon",
		"weapon_class": "axe",
		"rarity": "legendary",
		"color": Color(0.68, 0.14, 1.0, 1.0),
		"trim_color": Color(1.0, 0.45, 0.92, 1.0),
		"description": "[Axe · Void] Void-forged colossus axe (+32 Melee DMG, +30 HP)",
		"melee_bonus": 32,
		"max_hp_bonus": 30,
		"weapon_element": "void",
		"buy_price": 380,
		"sell_value": 116,
	},

	# === DAGGERS (Blistering rapid flurry strikes + move speed) ===
	"shadow_dirk": {
		"id": "shadow_dirk",
		"name": "Shadow Dirk",
		"type": "weapon",
		"weapon_class": "dagger",
		"rarity": "common",
		"color": Color(0.62, 0.66, 0.78, 1.0),
		"trim_color": Color(0.32, 0.28, 0.42, 1.0),
		"description": "[Dagger] Rapid twin slashes (+3 Melee, +15% Atk Spd, +0.4 Spd)",
		"melee_bonus": 3,
		"attack_speed_bonus": 0.15,
		"speed_bonus": 0.4,
		"buy_price": 62,
		"sell_value": 18,
	},
	"venomfang_daggers": {
		"id": "venomfang_daggers",
		"name": "Venomfang Daggers",
		"type": "weapon",
		"weapon_class": "dagger",
		"rarity": "rare",
		"color": Color(0.36, 0.98, 0.34, 1.0),
		"trim_color": Color(0.16, 0.34, 0.18, 1.0),
		"description": "[Dagger] Poisons foes (+8 Melee, +20% Atk Spd, +0.6 Spd)",
		"melee_bonus": 8,
		"attack_speed_bonus": 0.20,
		"speed_bonus": 0.6,
		"weapon_element": "poison",
		"buy_price": 140,
		"sell_value": 42,
	},
	"voidglass_twinblade": {
		"id": "voidglass_twinblade",
		"name": "Voidglass Twinblades",
		"type": "weapon",
		"weapon_class": "dagger",
		"rarity": "epic",
		"color": Color(0.84, 0.38, 1.0, 1.0),
		"trim_color": Color(1.0, 0.90, 0.36, 1.0),
		"description": "[Dagger · Lightning] Shocking flurry (+14 Melee, +28% Atk Spd, +0.8 Spd)",
		"melee_bonus": 14,
		"attack_speed_bonus": 0.28,
		"speed_bonus": 0.8,
		"weapon_element": "lightning",
		"buy_price": 240,
		"sell_value": 72,
	},
	# Additional Daggers across all 4 tiers
	"steel_stiletto": {
		"id": "steel_stiletto",
		"name": "Steel Stiletto",
		"type": "weapon",
		"weapon_class": "dagger",
		"rarity": "common",
		"color": Color(0.78, 0.82, 0.88, 1.0),
		"trim_color": Color(0.55, 0.48, 0.36, 1.0),
		"description": "[Dagger · Physical] Balanced assassin dirk (+5 Melee, +16% Atk Spd, +0.4 Spd)",
		"melee_bonus": 5,
		"attack_speed_bonus": 0.16,
		"speed_bonus": 0.4,
		"buy_price": 68,
		"sell_value": 20,
	},
	"frostbite_shiv": {
		"id": "frostbite_shiv",
		"name": "Frostbite Shiv",
		"type": "weapon",
		"weapon_class": "dagger",
		"rarity": "common",
		"color": Color(0.52, 0.92, 1.0, 1.0),
		"trim_color": Color(0.32, 0.56, 0.78, 1.0),
		"description": "[Dagger · Frost] Chilling ice-shard knife (+4 Melee, +18% Atk Spd, +0.4 Spd)",
		"melee_bonus": 4,
		"attack_speed_bonus": 0.18,
		"speed_bonus": 0.4,
		"weapon_element": "frost",
		"buy_price": 72,
		"sell_value": 22,
	},
	"cinder_kris": {
		"id": "cinder_kris",
		"name": "Cinder Kris",
		"type": "weapon",
		"weapon_class": "dagger",
		"rarity": "rare",
		"color": Color(1.0, 0.46, 0.14, 1.0),
		"trim_color": Color(1.0, 0.82, 0.28, 1.0),
		"description": "[Dagger · Fire] Blazing wavy dagger (+10 Melee, +22% Atk Spd, +0.6 Spd)",
		"melee_bonus": 10,
		"attack_speed_bonus": 0.22,
		"speed_bonus": 0.6,
		"weapon_element": "fire",
		"buy_price": 148,
		"sell_value": 45,
	},
	"nightstalker_fangs": {
		"id": "nightstalker_fangs",
		"name": "Nightstalker Fangs",
		"type": "weapon",
		"weapon_class": "dagger",
		"rarity": "rare",
		"color": Color(0.64, 0.18, 0.96, 1.0),
		"trim_color": Color(0.34, 0.10, 0.52, 1.0),
		"description": "[Dagger · Void] Shadow-infused twin daggers (+9 Melee, +24% Atk Spd, +0.7 Spd)",
		"melee_bonus": 9,
		"attack_speed_bonus": 0.24,
		"speed_bonus": 0.7,
		"weapon_element": "void",
		"buy_price": 156,
		"sell_value": 47,
	},
	"phantom_razors": {
		"id": "phantom_razors",
		"name": "Phantom Razors",
		"type": "weapon",
		"weapon_class": "dagger",
		"rarity": "epic",
		"color": Color(0.84, 0.88, 0.96, 1.0),
		"trim_color": Color(0.38, 0.42, 0.54, 1.0),
		"description": "[Dagger · Physical] Featherlight pure-steel blades (+17 Melee, +30% Atk Spd, +0.9 Spd)",
		"melee_bonus": 17,
		"attack_speed_bonus": 0.30,
		"speed_bonus": 0.9,
		"buy_price": 248,
		"sell_value": 74,
	},
	"malakor_riftfangs": {
		"id": "malakor_riftfangs",
		"name": "Malakor's Riftfangs",
		"type": "weapon",
		"weapon_class": "dagger",
		"rarity": "legendary",
		"color": Color(0.72, 0.14, 1.0, 1.0),
		"trim_color": Color(1.0, 0.54, 0.96, 1.0),
		"description": "[Dagger · Void] Abyssal twin blades (+22 Melee, +36% Atk Spd, +1.1 Spd)",
		"melee_bonus": 22,
		"attack_speed_bonus": 0.36,
		"speed_bonus": 1.1,
		"weapon_element": "void",
		"buy_price": 360,
		"sell_value": 110,
	},
	"seraph_sunblades": {
		"id": "seraph_sunblades",
		"name": "Seraph Sunblades",
		"type": "weapon",
		"weapon_class": "dagger",
		"rarity": "legendary",
		"color": Color(1.0, 0.72, 0.22, 1.0),
		"trim_color": Color(1.0, 0.38, 0.12, 1.0),
		"description": "[Dagger · Fire] Blazing twin scimitars (+21 Melee, +34% Atk Spd, +1.0 Spd, +20 HP)",
		"melee_bonus": 21,
		"attack_speed_bonus": 0.34,
		"speed_bonus": 1.0,
		"max_hp_bonus": 20,
		"weapon_element": "fire",
		"buy_price": 350,
		"sell_value": 106,
	},

	# === BOWS (Physical ranged arrows + 3-arrow RMB volley!) ===
	"hunters_shortbow": {
		"id": "hunters_shortbow",
		"name": "Hunter's Shortbow",
		"type": "weapon",
		"weapon_class": "bow",
		"rarity": "common",
		"color": Color(0.68, 0.44, 0.24, 1.0),
		"trim_color": Color(0.88, 0.84, 0.74, 1.0),
		"description": "[Bow] Fires 3D-aimed Arrows + RMB Triple Volley (+5 DMG)",
		"melee_bonus": 5,
		"buy_price": 70,
		"sell_value": 22,
	},
	"serpentwood_longbow": {
		"id": "serpentwood_longbow",
		"name": "Serpentwood Longbow",
		"type": "weapon",
		"weapon_class": "bow",
		"rarity": "rare",
		"color": Color(0.24, 0.88, 0.68, 1.0),
		"trim_color": Color(0.92, 0.74, 0.26, 1.0),
		"description": "[Bow] Venom-tipped arrows + RMB Volley (+11 DMG, +10% Atk Spd)",
		"melee_bonus": 11,
		"attack_speed_bonus": 0.10,
		"weapon_element": "poison",
		"buy_price": 155,
		"sell_value": 46,
	},
	"astral_warbow": {
		"id": "astral_warbow",
		"name": "Astral Warbow",
		"type": "weapon",
		"weapon_class": "bow",
		"rarity": "legendary",
		"color": Color(0.55, 0.90, 1.0, 1.0),
		"trim_color": Color(1.0, 0.82, 0.28, 1.0),
		"description": "[Bow · Lightning] Storm-charged arrows + 5-Arrow Volley (+21 DMG, +16% Spd)",
		"melee_bonus": 21,
		"attack_speed_bonus": 0.16,
		"speed_bonus": 0.5,
		"weapon_element": "lightning",
		"buy_price": 330,
		"sell_value": 100,
	},
	# Additional Bows across all 4 tiers
	"yew_recurve_bow": {
		"id": "yew_recurve_bow",
		"name": "Yew Recurve Bow",
		"type": "weapon",
		"weapon_class": "bow",
		"rarity": "common",
		"color": Color(0.76, 0.52, 0.26, 1.0),
		"trim_color": Color(0.92, 0.86, 0.72, 1.0),
		"description": "[Bow · Physical] Crisp long-draw recurve (+7 DMG, +6% Atk Spd)",
		"melee_bonus": 7,
		"attack_speed_bonus": 0.06,
		"buy_price": 78,
		"sell_value": 24,
	},
	"ember_shortbow": {
		"id": "ember_shortbow",
		"name": "Ember Shortbow",
		"type": "weapon",
		"weapon_class": "bow",
		"rarity": "common",
		"color": Color(0.98, 0.44, 0.16, 1.0),
		"trim_color": Color(1.0, 0.80, 0.30, 1.0),
		"description": "[Bow · Fire] Flame-tipped hunting bow (+6 DMG)",
		"melee_bonus": 6,
		"weapon_element": "fire",
		"buy_price": 82,
		"sell_value": 25,
	},
	"frostwind_longbow": {
		"id": "frostwind_longbow",
		"name": "Frostwind Longbow",
		"type": "weapon",
		"weapon_class": "bow",
		"rarity": "rare",
		"color": Color(0.48, 0.92, 1.0, 1.0),
		"trim_color": Color(0.88, 0.96, 1.0, 1.0),
		"description": "[Bow · Frost] Glacial piercing arrows (+12 DMG, +12% Atk Spd)",
		"melee_bonus": 12,
		"attack_speed_bonus": 0.12,
		"weapon_element": "frost",
		"buy_price": 160,
		"sell_value": 48,
	},
	"voidstrider_bow": {
		"id": "voidstrider_bow",
		"name": "Voidstrider Bow",
		"type": "weapon",
		"weapon_class": "bow",
		"rarity": "epic",
		"color": Color(0.68, 0.16, 0.98, 1.0),
		"trim_color": Color(0.96, 0.48, 1.0, 1.0),
		"description": "[Bow · Void] Rift-arrow warbow (+17 DMG, +14% Atk Spd, +0.4 Spd)",
		"melee_bonus": 17,
		"attack_speed_bonus": 0.14,
		"speed_bonus": 0.4,
		"weapon_element": "void",
		"buy_price": 255,
		"sell_value": 76,
	},
	"dragonbone_greatbow": {
		"id": "dragonbone_greatbow",
		"name": "Dragonbone Greatbow",
		"type": "weapon",
		"weapon_class": "bow",
		"rarity": "epic",
		"color": Color(0.88, 0.84, 0.72, 1.0),
		"trim_color": Color(0.96, 0.74, 0.28, 1.0),
		"description": "[Bow · Physical] High-tension bone greatbow (+20 DMG, +10% Atk Spd)",
		"melee_bonus": 20,
		"attack_speed_bonus": 0.10,
		"buy_price": 250,
		"sell_value": 75,
	},
	"phoenix_sunbow": {
		"id": "phoenix_sunbow",
		"name": "Phoenix Sunbow",
		"type": "weapon",
		"weapon_class": "bow",
		"rarity": "legendary",
		"color": Color(1.0, 0.50, 0.14, 1.0),
		"trim_color": Color(1.0, 0.88, 0.32, 1.0),
		"description": "[Bow · Fire] Solar flame arrows + 5-Arrow Volley (+23 DMG, +18% Spd)",
		"melee_bonus": 23,
		"attack_speed_bonus": 0.18,
		"speed_bonus": 0.5,
		"weapon_element": "fire",
		"buy_price": 350,
		"sell_value": 106,
	},
	"eclipse_starbow": {
		"id": "eclipse_starbow",
		"name": "Eclipse Starbow",
		"type": "weapon",
		"weapon_class": "bow",
		"rarity": "legendary",
		"color": Color(0.74, 0.18, 1.0, 1.0),
		"trim_color": Color(0.42, 0.92, 1.0, 1.0),
		"description": "[Bow · Void] Singularity arrows + 5-Arrow Volley (+25 DMG, +20% Spd, +20 MP)",
		"melee_bonus": 25,
		"attack_speed_bonus": 0.20,
		"speed_bonus": 0.6,
		"max_mana_bonus": 20,
		"weapon_element": "void",
		"buy_price": 375,
		"sell_value": 114,
	},

	# === STAVES (Heavy empowered elemental spellcasting + RMB Tri-Burst) ===
	"oak_spellstaff": {
		"id": "oak_spellstaff",
		"name": "Oak Spellstaff",
		"type": "weapon",
		"weapon_class": "staff",
		"enables_spells": true,
		"rarity": "common",
		"color": Color(0.48, 0.78, 1.0, 1.0),
		"trim_color": Color(0.52, 0.34, 0.18, 1.0),
		"description": "[Staff] Heavy spells + RMB Tri-Burst (+6 Spell, +20 MP, +2 MP/s)",
		"spell_bonus": 6,
		"max_mana_bonus": 20,
		"mana_regen_bonus": 2.0,
		"buy_price": 75,
		"sell_value": 24,
	},
	"pyre_conduit_staff": {
		"id": "pyre_conduit_staff",
		"name": "Pyre Conduit Staff",
		"type": "weapon",
		"weapon_class": "staff",
		"enables_spells": true,
		"weapon_element": "fire",
		"rarity": "rare",
		"color": Color(1.0, 0.44, 0.14, 1.0),
		"trim_color": Color(1.0, 0.82, 0.28, 1.0),
		"description": "[Staff · Fire] Fireball + Tri-Burst (+13 Spell, +35 MP, +3 MP/s, +15% Fire Res)",
		"spell_bonus": 13,
		"max_mana_bonus": 35,
		"mana_regen_bonus": 3.0,
		"fire_res": 15,
		"buy_price": 165,
		"sell_value": 50,
	},
	"voidlord_archstaff": {
		"id": "voidlord_archstaff",
		"name": "Voidlord's Archstaff",
		"type": "weapon",
		"weapon_class": "staff",
		"enables_spells": true,
		"weapon_element": "void",
		"rarity": "legendary",
		"color": Color(0.86, 0.34, 1.0, 1.0),
		"trim_color": Color(1.0, 0.84, 0.26, 1.0),
		"description": "[Staff · Void] Void Rift + 5-Bolt Nova (+24 Spell, +60 MP, +5 MP/s, +25 HP)",
		"spell_bonus": 24,
		"max_mana_bonus": 60,
		"mana_regen_bonus": 5.0,
		"max_hp_bonus": 25,
		"buy_price": 345,
		"sell_value": 106,
	},
	# Additional Staves across all 4 tiers
	"frostspire_staff": {
		"id": "frostspire_staff",
		"name": "Frostspire Staff",
		"type": "weapon",
		"weapon_class": "staff",
		"enables_spells": true,
		"weapon_element": "frost",
		"rarity": "common",
		"color": Color(0.50, 0.92, 1.0, 1.0),
		"trim_color": Color(0.86, 0.96, 1.0, 1.0),
		"description": "[Staff · Frost] Ice Lance + Tri-Burst (+7 Spell, +22 MP, +2.2 MP/s)",
		"spell_bonus": 7,
		"max_mana_bonus": 22,
		"mana_regen_bonus": 2.2,
		"buy_price": 82,
		"sell_value": 25,
	},
	"briar_venom_staff": {
		"id": "briar_venom_staff",
		"name": "Briar Venom Staff",
		"type": "weapon",
		"weapon_class": "staff",
		"enables_spells": true,
		"weapon_element": "poison",
		"rarity": "rare",
		"color": Color(0.36, 0.98, 0.32, 1.0),
		"trim_color": Color(0.46, 0.32, 0.16, 1.0),
		"description": "[Staff · Poison] Poison Bolt + Tri-Burst (+13 Spell, +35 MP, +3.2 MP/s)",
		"spell_bonus": 13,
		"max_mana_bonus": 35,
		"mana_regen_bonus": 3.2,
		"buy_price": 162,
		"sell_value": 49,
	},
	"tempest_archstaff": {
		"id": "tempest_archstaff",
		"name": "Tempest Archstaff",
		"type": "weapon",
		"weapon_class": "staff",
		"enables_spells": true,
		"weapon_element": "lightning",
		"rarity": "epic",
		"color": Color(0.64, 0.28, 1.0, 1.0),
		"trim_color": Color(0.52, 0.92, 1.0, 1.0),
		"description": "[Staff · Lightning] Lightning Bolt + Tri-Burst (+19 Spell, +48 MP, +4.2 MP/s)",
		"spell_bonus": 19,
		"max_mana_bonus": 48,
		"mana_regen_bonus": 4.2,
		"buy_price": 265,
		"sell_value": 80,
	},
	"aether_monolith_staff": {
		"id": "aether_monolith_staff",
		"name": "Aether Monolith Staff",
		"type": "weapon",
		"weapon_class": "staff",
		"enables_spells": true,
		"rarity": "epic",
		"color": Color(0.44, 0.86, 1.0, 1.0),
		"trim_color": Color(1.0, 0.84, 0.32, 1.0),
		"description": "[Staff · Pure Arcane] Empowered Arcane Bolt + Tri-Burst (+21 Spell, +52 MP, +4.5 MP/s)",
		"spell_bonus": 21,
		"max_mana_bonus": 52,
		"mana_regen_bonus": 4.5,
		"buy_price": 260,
		"sell_value": 78,
	},
	"solaris_inferno_staff": {
		"id": "solaris_inferno_staff",
		"name": "Solaris Inferno Staff",
		"type": "weapon",
		"weapon_class": "staff",
		"enables_spells": true,
		"weapon_element": "fire",
		"rarity": "legendary",
		"color": Color(1.0, 0.48, 0.14, 1.0),
		"trim_color": Color(1.0, 0.90, 0.36, 1.0),
		"description": "[Staff · Fire] Blazing Fireball + 5-Bolt Nova (+25 Spell, +58 MP, +5 MP/s, +20% Fire Res)",
		"spell_bonus": 25,
		"max_mana_bonus": 58,
		"mana_regen_bonus": 5.0,
		"fire_res": 20,
		"buy_price": 360,
		"sell_value": 110,
	},

	# === WANDS (Rapid-fire crisp elemental spellcasting!) ===
	"sparkwood_wand": {
		"id": "sparkwood_wand",
		"name": "Sparkwood Wand",
		"type": "weapon",
		"weapon_class": "wand",
		"enables_spells": true,
		"rarity": "common",
		"color": Color(0.98, 0.88, 0.36, 1.0),
		"trim_color": Color(0.52, 0.36, 0.20, 1.0),
		"description": "[Wand] Rapid low-cost bolts (+3 Spell, +18% Cast Spd, +15 MP, +2.5 MP/s)",
		"spell_bonus": 3,
		"attack_speed_bonus": 0.18,
		"max_mana_bonus": 15,
		"mana_regen_bonus": 2.5,
		"buy_price": 65,
		"sell_value": 20,
	},
	"glacier_wand": {
		"id": "glacier_wand",
		"name": "Glacier Wand",
		"type": "weapon",
		"weapon_class": "wand",
		"enables_spells": true,
		"weapon_element": "frost",
		"rarity": "rare",
		"color": Color(0.45, 0.94, 1.0, 1.0),
		"trim_color": Color(0.82, 0.94, 1.0, 1.0),
		"description": "[Wand · Frost] Swift Ice Lances (+9 Spell, +22% Spd, +25 MP, +3.5 MP/s, +15% Frost Res)",
		"spell_bonus": 9,
		"attack_speed_bonus": 0.22,
		"max_mana_bonus": 25,
		"mana_regen_bonus": 3.5,
		"frost_res": 15,
		"buy_price": 148,
		"sell_value": 45,
	},
	"elder_rift_wand": {
		"id": "elder_rift_wand",
		"name": "Elder Rift Wand",
		"type": "weapon",
		"weapon_class": "wand",
		"enables_spells": true,
		"weapon_element": "void",
		"rarity": "epic",
		"color": Color(0.92, 0.42, 1.0, 1.0),
		"trim_color": Color(0.48, 0.92, 1.0, 1.0),
		"description": "[Wand · Void] Blistering Void Rift barrage (+16 Spell, +30% Spd, +45 MP, +5 MP/s)",
		"spell_bonus": 16,
		"attack_speed_bonus": 0.30,
		"max_mana_bonus": 45,
		"mana_regen_bonus": 5.0,
		"buy_price": 255,
		"sell_value": 78,
	},
	# Additional Wands across all 4 tiers
	"embertwig_wand": {
		"id": "embertwig_wand",
		"name": "Embertwig Wand",
		"type": "weapon",
		"weapon_class": "wand",
		"enables_spells": true,
		"weapon_element": "fire",
		"rarity": "common",
		"color": Color(1.0, 0.46, 0.16, 1.0),
		"trim_color": Color(1.0, 0.82, 0.30, 1.0),
		"description": "[Wand · Fire] Rapid fire bolts (+4 Spell, +18% Cast Spd, +16 MP, +2.5 MP/s)",
		"spell_bonus": 4,
		"attack_speed_bonus": 0.18,
		"max_mana_bonus": 16,
		"mana_regen_bonus": 2.5,
		"buy_price": 72,
		"sell_value": 22,
	},
	"venomquill_wand": {
		"id": "venomquill_wand",
		"name": "Venomquill Wand",
		"type": "weapon",
		"weapon_class": "wand",
		"enables_spells": true,
		"weapon_element": "poison",
		"rarity": "rare",
		"color": Color(0.36, 0.98, 0.28, 1.0),
		"trim_color": Color(0.24, 0.46, 0.20, 1.0),
		"description": "[Wand · Poison] Rapid acid bolts (+10 Spell, +24% Spd, +28 MP, +3.5 MP/s)",
		"spell_bonus": 10,
		"attack_speed_bonus": 0.24,
		"max_mana_bonus": 28,
		"mana_regen_bonus": 3.5,
		"buy_price": 154,
		"sell_value": 46,
	},
	"stormspark_wand": {
		"id": "stormspark_wand",
		"name": "Stormspark Wand",
		"type": "weapon",
		"weapon_class": "wand",
		"enables_spells": true,
		"weapon_element": "lightning",
		"rarity": "epic",
		"color": Color(0.66, 0.30, 1.0, 1.0),
		"trim_color": Color(0.98, 0.88, 0.36, 1.0),
		"description": "[Wand · Lightning] Rapid chain bolts (+15 Spell, +32% Spd, +42 MP, +4.8 MP/s)",
		"spell_bonus": 15,
		"attack_speed_bonus": 0.32,
		"max_mana_bonus": 42,
		"mana_regen_bonus": 4.8,
		"buy_price": 252,
		"sell_value": 76,
	},
	"astral_scepter_wand": {
		"id": "astral_scepter_wand",
		"name": "Astral Scepter Wand",
		"type": "weapon",
		"weapon_class": "wand",
		"enables_spells": true,
		"rarity": "legendary",
		"color": Color(0.56, 0.94, 1.0, 1.0),
		"trim_color": Color(1.0, 0.86, 0.30, 1.0),
		"description": "[Wand · Pure Arcane] Hyper-speed arcane barrage (+22 Spell, +36% Spd, +55 MP, +6 MP/s)",
		"spell_bonus": 22,
		"attack_speed_bonus": 0.36,
		"max_mana_bonus": 55,
		"mana_regen_bonus": 6.0,
		"buy_price": 355,
		"sell_value": 108,
	},
	"singularity_wand": {
		"id": "singularity_wand",
		"name": "Singularity Wand",
		"type": "weapon",
		"weapon_class": "wand",
		"enables_spells": true,
		"weapon_element": "void",
		"rarity": "legendary",
		"color": Color(0.74, 0.16, 1.0, 1.0),
		"trim_color": Color(1.0, 0.44, 0.92, 1.0),
		"description": "[Wand · Void] Rapid abyssal rift bolts (+21 Spell, +38% Spd, +60 MP, +6.2 MP/s)",
		"spell_bonus": 21,
		"attack_speed_bonus": 0.38,
		"max_mana_bonus": 60,
		"mana_regen_bonus": 6.2,
		"buy_price": 370,
		"sell_value": 112,
	},

	# === ARMOR ===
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
		"sell_value": 16,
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
		"sell_value": 38,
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
		"buy_price": 100,
		"sell_value": 30,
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
		"buy_price": 110,
		"sell_value": 34,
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
		"sell_value": 66,
	},
	"storm_hauberk": {
		"id": "storm_hauberk",
		"name": "Stormbound Hauberk",
		"type": "armor",
		"rarity": "epic",
		"color": Color(0.16, 0.14, 0.32, 1.0),
		"trim_color": Color(0.64, 0.26, 1.0, 1.0),
		"description": "+8 Defense, +40 Max HP, +40% Lightning Res",
		"defense_bonus": 8,
		"max_hp_bonus": 40,
		"lightning_res": 40,
		"buy_price": 170,
		"sell_value": 52,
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
		"buy_price": 170,
		"sell_value": 52,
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
		"buy_price": 295,
		"sell_value": 94,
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
		"buy_price": 350,
		"sell_value": 112,
	},

	# === RINGS (Elemental Infusion for Melee & Bows — Not Spell Weapons!) ===
	"apprentice_ring": {
		"id": "apprentice_ring",
		"name": "Apprentice Spell Ring",
		"type": "ring",
		"ring_element": "active",
		"melee_element": "frost",
		"bow_bonus_damage": 3,
		"rarity": "common",
		"color": Color(0.46, 0.74, 1.0, 1.0),
		"trim_color": Color(0.86, 0.88, 0.94, 1.0),
		"description": "[Ring] Melee: Frost Infusion | Bow: +3 DMG & Active Element (+4 Spell, +15 MP)",
		"spell_bonus": 4,
		"max_mana_bonus": 15,
		"mana_regen_bonus": 1.5,
		"buy_price": 55,
		"sell_value": 17,
	},
	"ember_signet": {
		"id": "ember_signet",
		"name": "Ember Signet",
		"type": "ring",
		"ring_element": "fire",
		"bow_bonus_damage": 7,
		"rarity": "rare",
		"color": Color(1.0, 0.45, 0.18, 1.0),
		"trim_color": Color(1.0, 0.82, 0.35, 1.0),
		"description": "[Ring] Melee & Bow: Fire Infusion & +7 DMG (+10 Spell, +25 MP, +15% Fire Res)",
		"spell_bonus": 10,
		"max_mana_bonus": 25,
		"mana_regen_bonus": 2.5,
		"fire_res": 15,
		"buy_price": 115,
		"sell_value": 34,
	},
	"stormcoil_ring": {
		"id": "stormcoil_ring",
		"name": "Stormcoil Ring",
		"type": "ring",
		"ring_element": "lightning",
		"bow_bonus_damage": 6,
		"rarity": "rare",
		"color": Color(0.58, 0.22, 1.0, 1.0),
		"trim_color": Color(0.84, 0.56, 1.0, 1.0),
		"description": "[Ring] Melee & Bow: Shock Infusion & +6 DMG (+9 Spell, +25 MP, +10% Spd)",
		"spell_bonus": 9,
		"attack_speed_bonus": 0.10,
		"max_mana_bonus": 25,
		"mana_regen_bonus": 2.5,
		"lightning_res": 20,
		"buy_price": 125,
		"sell_value": 38,
	},
	"venomloop_ring": {
		"id": "venomloop_ring",
		"name": "Venomloop Ring",
		"type": "ring",
		"ring_element": "poison",
		"bow_bonus_damage": 5,
		"rarity": "rare",
		"color": Color(0.36, 0.98, 0.30, 1.0),
		"trim_color": Color(0.84, 0.70, 0.24, 1.0),
		"description": "[Ring] Melee & Bow: Poison Infusion & +5 DMG (+8 Spell, +4 Melee, +20 MP)",
		"spell_bonus": 8,
		"melee_bonus": 4,
		"max_mana_bonus": 20,
		"mana_regen_bonus": 2.0,
		"poison_res": 25,
		"buy_price": 120,
		"sell_value": 36,
	},
	"elemental_ward_ring": {
		"id": "elemental_ward_ring",
		"name": "Ring of the Elements",
		"type": "ring",
		"ring_element": "active",
		"melee_element": "frost",
		"bow_bonus_damage": 7,
		"rarity": "epic",
		"color": Color(0.45, 0.88, 1.0, 1.0),
		"trim_color": Color(1.0, 0.78, 0.26, 1.0),
		"description": "[Ring] Melee: Frost Infusion | Bow: Active Element & +7 DMG (+10 Spell, +40 MP, +25% All Res)",
		"spell_bonus": 10,
		"max_hp_bonus": 25,
		"max_mana_bonus": 40,
		"mana_regen_bonus": 4.0,
		"fire_res": 25,
		"frost_res": 25,
		"lightning_res": 25,
		"poison_res": 25,
		"buy_price": 200,
		"sell_value": 62,
	},
	"azaroth_void_band": {
		"id": "azaroth_void_band",
		"name": "Azaroth's Void Band",
		"type": "ring",
		"ring_element": "active",
		"melee_element": "lightning",
		"bow_bonus_damage": 12,
		"rarity": "legendary",
		"color": Color(0.88, 0.32, 1.0, 1.0),
		"trim_color": Color(1.0, 0.84, 0.26, 1.0),
		"description": "[Ring] Melee: Shock Infusion | Bow: Active Element & +12 DMG (+18 Spell, +8 Melee, +55 MP)",
		"spell_bonus": 18,
		"melee_bonus": 8,
		"attack_speed_bonus": 0.12,
		"max_mana_bonus": 55,
		"mana_regen_bonus": 5.0,
		"buy_price": 340,
		"sell_value": 104,
	},

	# === NECKLACES (Amulets, Pendants, Lockets & Torcs) ===
	"fang_pendant": {
		"id": "fang_pendant",
		"name": "Venom Fang Pendant",
		"type": "necklace",
		"rarity": "common",
		"color": Color(0.42, 0.94, 0.44, 1.0),
		"trim_color": Color(0.86, 0.80, 0.62, 1.0),
		"description": "[Necklace] +4 Melee DMG, +15 Max HP, +20% Poison Res",
		"melee_bonus": 4,
		"max_hp_bonus": 15,
		"poison_res": 20,
		"buy_price": 68,
		"sell_value": 20,
	},
	"hearthstone_amulet": {
		"id": "hearthstone_amulet",
		"name": "Hearthstone Amulet",
		"type": "necklace",
		"rarity": "rare",
		"color": Color(1.0, 0.56, 0.24, 1.0),
		"trim_color": Color(0.52, 0.94, 1.0, 1.0),
		"description": "[Necklace] +30 Max HP, +30% Fire Res, +30% Frost Res",
		"max_hp_bonus": 30,
		"fire_res": 30,
		"frost_res": 30,
		"buy_price": 115,
		"sell_value": 35,
	},
	"serpent_torc": {
		"id": "serpent_torc",
		"name": "Jade Serpent Torc",
		"type": "necklace",
		"rarity": "rare",
		"color": Color(0.24, 0.94, 0.76, 1.0),
		"trim_color": Color(0.95, 0.78, 0.24, 1.0),
		"description": "[Necklace] +8 Spell DMG, +25 HP, +20 MP, +0.6 Move Speed",
		"spell_bonus": 8,
		"max_hp_bonus": 25,
		"max_mana_bonus": 20,
		"mana_regen_bonus": 2.0,
		"speed_bonus": 0.6,
		"buy_price": 140,
		"sell_value": 42,
	},
	"soulfire_locket": {
		"id": "soulfire_locket",
		"name": "Soulfire Locket",
		"type": "necklace",
		"rarity": "epic",
		"color": Color(0.48, 0.90, 1.0, 1.0),
		"trim_color": Color(0.92, 0.88, 0.78, 1.0),
		"description": "[Necklace] +5 Defense, +45 Max HP, +25% Frost & Shock Res",
		"defense_bonus": 5,
		"max_hp_bonus": 45,
		"frost_res": 25,
		"lightning_res": 25,
		"buy_price": 210,
		"sell_value": 64,
	},
	"astral_pendant": {
		"id": "astral_pendant",
		"name": "Astral Sovereign Pendant",
		"type": "necklace",
		"rarity": "legendary",
		"color": Color(1.0, 0.82, 0.28, 1.0),
		"trim_color": Color(0.86, 0.40, 1.0, 1.0),
		"description": "[Necklace] +12 Melee, +12 Spell, +50 HP, +35 MP, +20% All Res",
		"melee_bonus": 12,
		"spell_bonus": 12,
		"max_hp_bonus": 50,
		"max_mana_bonus": 35,
		"mana_regen_bonus": 3.0,
		"fire_res": 20,
		"frost_res": 20,
		"lightning_res": 20,
		"poison_res": 20,
		"buy_price": 340,
		"sell_value": 105,
	},

	# === BRACELETS (Bracers, Bangles, Cuffs & Armbands) ===
	"iron_bracers": {
		"id": "iron_bracers",
		"name": "Iron Vanguard Bracers",
		"type": "bracelet",
		"rarity": "common",
		"color": Color(0.68, 0.72, 0.78, 1.0),
		"trim_color": Color(0.84, 0.70, 0.36, 1.0),
		"description": "[Bracelet] +4 Melee DMG, +2 Defense, +8% Atk Speed",
		"melee_bonus": 4,
		"defense_bonus": 2,
		"attack_speed_bonus": 0.08,
		"buy_price": 64,
		"sell_value": 19,
	},
	"venom_bangle": {
		"id": "venom_bangle",
		"name": "Broodsilk Bangle",
		"type": "bracelet",
		"rarity": "rare",
		"color": Color(0.36, 0.96, 0.42, 1.0),
		"trim_color": Color(0.76, 0.84, 0.74, 1.0),
		"description": "[Bracelet] +12% Atk Speed, +0.7 Move Speed, +20% Poison Res",
		"attack_speed_bonus": 0.12,
		"speed_bonus": 0.7,
		"poison_res": 20,
		"buy_price": 120,
		"sell_value": 36,
	},
	"storm_cuffs": {
		"id": "storm_cuffs",
		"name": "Stormweaver Cuffs",
		"type": "bracelet",
		"rarity": "rare",
		"color": Color(0.60, 0.24, 1.0, 1.0),
		"trim_color": Color(0.84, 0.56, 1.0, 1.0),
		"description": "[Bracelet] +10 Spell, +25 MP, +12% Cast/Atk Speed, +25% Shock Res",
		"spell_bonus": 10,
		"attack_speed_bonus": 0.12,
		"max_mana_bonus": 25,
		"mana_regen_bonus": 2.5,
		"lightning_res": 25,
		"buy_price": 135,
		"sell_value": 40,
	},
	"berserker_armband": {
		"id": "berserker_armband",
		"name": "Berserker Armband",
		"type": "bracelet",
		"rarity": "epic",
		"color": Color(0.96, 0.28, 0.24, 1.0),
		"trim_color": Color(1.0, 0.78, 0.26, 1.0),
		"description": "[Bracelet] +14 Melee DMG, +16% Atk Speed, +20 Max HP",
		"melee_bonus": 14,
		"attack_speed_bonus": 0.16,
		"max_hp_bonus": 20,
		"buy_price": 215,
		"sell_value": 65,
	},
	"celestial_manacles": {
		"id": "celestial_manacles",
		"name": "Celestial Manacles",
		"type": "bracelet",
		"rarity": "legendary",
		"color": Color(0.56, 0.88, 1.0, 1.0),
		"trim_color": Color(1.0, 0.84, 0.30, 1.0),
		"description": "[Bracelet] +14 Spell, +10 Melee, +40 MP, +22% Atk/Cast Spd, +0.8 Spd",
		"spell_bonus": 14,
		"melee_bonus": 10,
		"attack_speed_bonus": 0.22,
		"max_mana_bonus": 40,
		"mana_regen_bonus": 4.0,
		"speed_bonus": 0.8,
		"buy_price": 335,
		"sell_value": 102,
	},

	# === RELICS & CHARMS ===
	"guardian_charm": {
		"id": "guardian_charm",
		"name": "Guardian Charm",
		"type": "relic",
		"rarity": "rare",
		"color": Color(0.32, 0.88, 0.65, 1.0),
		"trim_color": Color(0.8, 1.0, 0.9, 1.0),
		"description": "[Charm] +35 Max HP, +3 Defense",
		"max_hp_bonus": 35,
		"defense_bonus": 3,
		"buy_price": 120,
		"sell_value": 36,
	},
	"grounded_talisman": {
		"id": "grounded_talisman",
		"name": "Grounded Talisman",
		"type": "relic",
		"rarity": "rare",
		"color": Color(0.58, 0.22, 0.96, 1.0),
		"trim_color": Color(0.38, 0.98, 0.24, 1.0),
		"description": "[Charm] +6 Spell, +20 MP, +30% Lightning & Poison Res",
		"spell_bonus": 6,
		"max_mana_bonus": 20,
		"mana_regen_bonus": 2.0,
		"lightning_res": 30,
		"poison_res": 30,
		"buy_price": 115,
		"sell_value": 35,
	},
	"arachna_charm": {
		"id": "arachna_charm",
		"name": "Arachna's Brood Charm",
		"type": "relic",
		"rarity": "epic",
		"color": Color(0.38, 1.0, 0.32, 1.0),
		"trim_color": Color(0.64, 0.28, 0.82, 1.0),
		"description": "[Charm] +8 Melee, +8 Spell, +12% Atk Speed, +30% Poison Res",
		"melee_bonus": 8,
		"spell_bonus": 8,
		"attack_speed_bonus": 0.12,
		"poison_res": 30,
		"buy_price": 210,
		"sell_value": 64,
	},
	"marrow_sigil": {
		"id": "marrow_sigil",
		"name": "Lord Marrow's Sigil",
		"type": "relic",
		"rarity": "epic",
		"color": Color(0.50, 0.90, 1.0, 1.0),
		"trim_color": Color(0.86, 0.82, 0.72, 1.0),
		"description": "[Charm] +12 Melee, +40 Max HP, +4 Defense, +25% Frost Res",
		"melee_bonus": 12,
		"max_hp_bonus": 40,
		"defense_bonus": 4,
		"frost_res": 25,
		"buy_price": 230,
		"sell_value": 70,
	},
	"warden_crown": {
		"id": "warden_crown",
		"name": "Warden's Crown",
		"type": "relic",
		"rarity": "legendary",
		"color": Color(1.0, 0.82, 0.22, 1.0),
		"trim_color": Color(1.0, 0.45, 0.15, 1.0),
		"description": "[Relic] +16 Spell, +10 Melee, +45 HP, +45 MP, +1.0 Speed",
		"spell_bonus": 16,
		"melee_bonus": 10,
		"max_hp_bonus": 45,
		"max_mana_bonus": 45,
		"mana_regen_bonus": 4.0,
		"speed_bonus": 1.0,
		"buy_price": 360,
		"sell_value": 114,
	},
}

var gold: int = 0
var bag: Array = []
var equipped_weapon: Dictionary = {}
var equipped_armor: Dictionary = {}
var equipped_ring: Dictionary = {}
var equipped_necklace: Dictionary = {}
var equipped_bracelet: Dictionary = {}
var equipped_relic: Dictionary = {}


func _ready() -> void:
	# Give the player 1 starting Health Potion + 1 Mana Potion plus enabled Starter Shop purchases
	add_item("health_potion", 1, false)
	add_item("mana_potion", 1, false)
	for starter in GameState.get_active_starter_entries():
		add_item(str(starter["item_id"]), int(starter.get("qty", 1)), true)
	# Tag all Starter Shop gear so it cannot be duplicated back into the Base Stash
	for sl in GEAR_TYPES:
		var s_entry: Dictionary = _get_slot_dict(sl)
		if not s_entry.is_empty():
			s_entry["non_extractable"] = true
	for b_entry in bag:
		if str(b_entry.get("type", "")) in GEAR_TYPES:
			b_entry["non_extractable"] = true

	# Equip Base Stash raid loadout (anti-duplication tagged!)
	for sl in GameState.STASH_SLOTS:
		var uid: String = str(GameState.stash_loadout.get(sl, ""))
		if uid.is_empty():
			continue
		var st_def: Dictionary = GameState.get_stash_item_def(uid)
		if st_def.is_empty():
			continue
		var prev_slot: Dictionary = _get_slot_dict(sl)
		if not prev_slot.is_empty() and bag.size() < get_max_slots():
			prev_slot["non_extractable"] = true
			bag.append(prev_slot)
		var st_entry: Dictionary = _make_entry(st_def, 1)
		st_entry["non_extractable"] = true
		st_entry["from_stash_uid"] = uid
		_set_slot_dict(sl, st_entry)

	# If no Stash weapon is equipped and the East Weapons Forge Wing is unlocked, bring custom starter
	if equipped_weapon.is_empty() and GameState.has_cabin_upgrade("cabin_second_wing") and not GameState.equipped_armory_weapon.is_empty():
		var arm_def: Dictionary = get_item_def(GameState.equipped_armory_weapon)
		if not arm_def.is_empty():
			var arm_entry: Dictionary = _make_entry(arm_def, 1)
			arm_entry["non_extractable"] = true
			equipped_weapon = arm_entry

	# Equip the selected Hero Class's starting weapon if no Stash/Armory/Starter weapon took the slot.
	if equipped_weapon.is_empty():
		var cls_def: Dictionary = GameState.get_hero_class_def()
		var starter_wid: String = str(cls_def.get("starter_weapon", "iron_shortsword"))
		var def_sw: Dictionary = get_item_def(starter_wid)
		if def_sw.is_empty():
			def_sw = get_item_def("iron_shortsword")
		if not def_sw.is_empty():
			var fallback_entry: Dictionary = _make_entry(def_sw, 1)
			fallback_entry["non_extractable"] = true
			equipped_weapon = fallback_entry
	_emit_snapshot()


static func get_item_def(item_id: String) -> Dictionary:
	if item_id.begins_with("training_"):
		return _build_training_item_def(item_id)
	if item_id.begins_with("armory_custom_"):
		return GameState.get_armory_weapon_def(item_id)
	if item_id.begins_with("forged_w_"):
		return GameState.get_forged_weapon_def(item_id)
	if item_id.begins_with("forged_g_"):
		return GameState.get_forged_wearable_def(item_id)
	return ITEM_DB.get(item_id, {})


static func _build_training_item_def(item_id: String) -> Dictionary:
	var elem_colors: Dictionary = {
		"none": Color(0.76, 0.80, 0.86, 1.0),
		"arcane": Color(0.38, 0.86, 1.0, 1.0),
		"fire": Color(1.0, 0.44, 0.14, 1.0),
		"frost": Color(0.52, 0.94, 1.0, 1.0),
		"lightning": Color(0.62, 0.24, 1.0, 1.0),
		"poison": Color(0.36, 0.98, 0.24, 1.0),
		"void": Color(0.76, 0.22, 1.0, 1.0),
	}
	var elem_labels: Dictionary = {
		"none": "Iron",
		"arcane": "Arcane",
		"fire": "Blaze",
		"frost": "Glacial",
		"lightning": "Storm",
		"poison": "Venom",
		"void": "Void",
	}
	if item_id.begins_with("training_r_"):
		var r_el: String = item_id.substr("training_r_".length())
		var r_col: Color = elem_colors.get(r_el, elem_colors["arcane"])
		var r_lbl: String = str(elem_labels.get(r_el, "Arcane"))
		return {
			"id": item_id,
			"name": "Proving %s Ring" % r_lbl,
			"type": "ring",
			"ring_element": r_el,
			"melee_element": r_el if r_el in ["fire", "frost", "lightning", "poison", "void"] else "",
			"bow_bonus_damage": 8,
			"rarity": "epic",
			"color": r_col,
			"trim_color": Color(0.96, 0.82, 0.34, 1.0),
			"description": "[Test Ring · %s] Infuses Melee & Bow +8 DMG (+12 Spell, +40 MP)" % r_lbl,
			"spell_bonus": 12,
			"max_mana_bonus": 40,
			"mana_regen_bonus": 4.0,
			"buy_price": 0,
			"sell_value": 0,
		}
	if item_id.begins_with("training_w_"):
		var rest: String = item_id.substr("training_w_".length())
		var parts: PackedStringArray = rest.split("_")
		if parts.size() >= 2:
			var w_cls: String = parts[0]
			var w_el: String = parts[1]
			var w_col: Color = elem_colors.get(w_el, elem_colors["none"])
			var w_lbl: String = str(elem_labels.get(w_el, "Iron"))
			var cls_title: String = w_cls.capitalize()
			var is_caster: bool = w_cls in ["staff", "wand"]
			var resolved_el: String = w_el if w_el in ["fire", "frost", "lightning", "poison", "void"] else ("arcane" if is_caster else "")
			var d: Dictionary = {
				"id": item_id,
				"name": "Proving %s %s" % [w_lbl, cls_title],
				"type": "weapon",
				"weapon_class": w_cls,
				"rarity": "epic",
				"color": w_col,
				"trim_color": Color(0.95, 0.80, 0.32, 1.0),
				"description": "[Training %s · %s] Balanced practice weapon for testing combos & elements." % [cls_title, w_lbl],
				"buy_price": 0,
				"sell_value": 0,
			}
			if not resolved_el.is_empty():
				d["weapon_element"] = resolved_el
			match w_cls:
				"sword":
					d["melee_bonus"] = 14
					d["attack_speed_bonus"] = 0.08
				"axe":
					d["melee_bonus"] = 20
					d["max_hp_bonus"] = 20
				"dagger":
					d["melee_bonus"] = 11
					d["attack_speed_bonus"] = 0.28
					d["speed_bonus"] = 0.5
				"bow":
					d["melee_bonus"] = 14
					d["attack_speed_bonus"] = 0.10
					d["max_mana_bonus"] = 30
					d["mana_regen_bonus"] = 3.0
				"staff":
					d["enables_spells"] = true
					d["spell_bonus"] = 18
					d["max_mana_bonus"] = 55
					d["mana_regen_bonus"] = 5.0
				"wand":
					d["enables_spells"] = true
					d["spell_bonus"] = 13
					d["attack_speed_bonus"] = 0.24
					d["max_mana_bonus"] = 45
					d["mana_regen_bonus"] = 4.5
			return d
	return {}


static func get_weapons_by_rarity(rarity: String) -> Array:
	var out: Array = []
	for item_id in ITEM_DB.keys():
		var def: Dictionary = ITEM_DB[item_id]
		if str(def.get("type", "")) == "weapon" and str(def.get("rarity", "")) == rarity:
			out.append(str(item_id))
	return out


static func get_all_weapon_ids() -> Array:
	var out: Array = []
	for item_id in ITEM_DB.keys():
		var def: Dictionary = ITEM_DB[item_id]
		if str(def.get("type", "")) == "weapon":
			out.append(str(item_id))
	return out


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


func get_equipped_weapon_class() -> String:
	if equipped_weapon.is_empty():
		return "sword"
	var def: Dictionary = get_item_def(str(equipped_weapon.get("id", "")))
	return str(def.get("weapon_class", "sword"))


func get_equipped_weapon_element() -> String:
	if equipped_weapon.is_empty():
		return ""
	var def: Dictionary = get_item_def(str(equipped_weapon.get("id", "")))
	return str(def.get("weapon_element", ""))


func get_equipped_ring_def() -> Dictionary:
	if equipped_ring.is_empty():
		return {}
	return get_item_def(str(equipped_ring.get("id", "")))


func get_equipped_ring_element() -> String:
	var def: Dictionary = get_equipped_ring_def()
	if def.is_empty():
		return ""
	return str(def.get("ring_element", ""))


func get_equipped_ring_melee_element() -> String:
	var def: Dictionary = get_equipped_ring_def()
	if def.is_empty():
		return ""
	var el: String = str(def.get("melee_element", def.get("ring_element", "")))
	if el in ["fire", "frost", "lightning", "poison", "void"]:
		return el
	return ""


func get_equipped_ring_bow_bonus() -> int:
	var def: Dictionary = get_equipped_ring_def()
	if def.is_empty():
		return 0
	if def.has("bow_bonus_damage"):
		return int(def["bow_bonus_damage"])
	var sp: int = int(def.get("spell_bonus", 0))
	return maxi(2, int(round(float(sp) * 0.65))) if sp > 0 else 0


func has_spell_weapon() -> bool:
	var wc: String = get_equipped_weapon_class()
	return wc == "staff" or wc == "wand"


func has_spell_ring() -> bool:
	if equipped_ring.is_empty():
		return false
	var def: Dictionary = get_item_def(str(equipped_ring.get("id", "")))
	return bool(def.get("enables_spells", false))


func can_cast_spells() -> bool:
	# Only Staves and Wands cast spells; rings infuse melee weapons and bows with elements
	return has_spell_weapon()


func _get_slot_dict(slot_type: String) -> Dictionary:
	match slot_type:
		"weapon":
			return equipped_weapon
		"armor":
			return equipped_armor
		"ring":
			return equipped_ring
		"necklace":
			return equipped_necklace
		"bracelet":
			return equipped_bracelet
		"relic":
			return equipped_relic
		_:
			return {}


func _set_slot_dict(slot_type: String, val: Dictionary) -> void:
	match slot_type:
		"weapon":
			equipped_weapon = val
		"armor":
			equipped_armor = val
		"ring":
			equipped_ring = val
		"necklace":
			equipped_necklace = val
		"bracelet":
			equipped_bracelet = val
		"relic":
			equipped_relic = val


func buy_item(item_id: String, price_override: int = -1) -> Dictionary:
	var def: Dictionary = get_item_def(item_id)
	if def.is_empty():
		return {"ok": false, "reason": "unknown", "message": "Unknown item."}
	var price: int = price_override if price_override > 0 else get_buy_price(item_id)
	if GameState.banked_gold < price:
		return {"ok": false, "reason": "gold", "message": "Need %dg (Treasury: %dg)." % [price, GameState.banked_gold]}

	var item_type: String = str(def.get("type", "consumable"))
	var can_fit: bool = bag.size() < get_max_slots()
	if not can_fit:
		if item_type in GEAR_TYPES and _get_slot_dict(item_type).is_empty():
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

	# Auto-equip into any empty gear slot on pickup
	if allow_auto_equip and item_type in GEAR_TYPES and _get_slot_dict(item_type).is_empty():
		_set_slot_dict(item_type, _make_entry(def, 1))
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
		if item_type in GEAR_TYPES:
			count += 1
			total_gold += get_sell_value(str(entry.get("id", "")))
	return {"count": count, "gold": total_gold}


func sell_all_extra_gear() -> Dictionary:
	var remaining: Array = []
	var sold_count: int = 0
	var total_gold: int = 0
	for entry in bag:
		var item_type: String = str(entry.get("type", ""))
		if item_type in GEAR_TYPES:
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
	if not (slot_type in GEAR_TYPES):
		return {"ok": false, "reason": "empty"}
	var target: Dictionary = _get_slot_dict(slot_type)
	if target.is_empty():
		return {"ok": false, "reason": "empty"}
	if bag.size() >= get_max_slots():
		return {"ok": false, "reason": "bag_full", "item": target}

	bag.append(target)
	_set_slot_dict(slot_type, {})
	_emit_snapshot()
	return {"ok": true, "item": target}


func equip_from_bag(bag_index: int) -> Dictionary:
	if bag_index < 0 or bag_index >= bag.size():
		return {}
	var entry: Dictionary = bag[bag_index]
	var item_type: String = str(entry.get("type", ""))
	if item_type in GEAR_TYPES:
		var previous: Dictionary = _get_slot_dict(item_type)
		_set_slot_dict(item_type, entry)
		bag.remove_at(bag_index)
		if not previous.is_empty():
			bag.insert(bag_index, previous)
		_emit_snapshot()
		return entry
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
	for slot in [equipped_weapon, equipped_armor, equipped_ring, equipped_necklace, equipped_bracelet, equipped_relic]:
		if str(slot.get("id", "")) == item_id:
			return true
	for entry in bag:
		if str(entry["id"]) == item_id:
			return true
	return false


func get_stat_bonuses() -> Dictionary:
	var melee_b: int = 0
	var spell_b: int = 0
	var hp_b: int = 0
	var mana_b: int = 0
	var mana_reg_b: float = 0.0
	var def_b: int = 0
	var spd_b: float = 0.0
	var atk_spd_b: float = 0.0
	var fire_r: int = 0
	var frost_r: int = 0
	var lightning_r: int = 0
	var poison_r: int = 0

	for slot in [equipped_weapon, equipped_armor, equipped_ring, equipped_necklace, equipped_bracelet, equipped_relic]:
		if slot.is_empty():
			continue
		var def: Dictionary = get_item_def(str(slot["id"]))
		melee_b += int(def.get("melee_bonus", 0))
		spell_b += int(def.get("spell_bonus", 0))
		hp_b += int(def.get("max_hp_bonus", 0))
		mana_b += int(def.get("max_mana_bonus", 0))
		mana_reg_b += float(def.get("mana_regen_bonus", 0.0))
		def_b += int(def.get("defense_bonus", 0))
		spd_b += float(def.get("speed_bonus", 0.0))
		atk_spd_b += float(def.get("attack_speed_bonus", 0.0))
		fire_r += int(def.get("fire_res", 0))
		frost_r += int(def.get("frost_res", 0))
		lightning_r += int(def.get("lightning_res", 0))
		poison_r += int(def.get("poison_res", 0))

	return {
		"melee_bonus": melee_b,
		"spell_bonus": spell_b,
		"max_hp_bonus": hp_b,
		"max_mana_bonus": mana_b,
		"mana_regen_bonus": mana_reg_b,
		"defense_bonus": def_b,
		"speed_bonus": spd_b,
		"attack_speed_bonus": clampf(atk_spd_b, 0.0, 0.65),
		"fire_res": clampi(fire_r, 0, 75),
		"frost_res": clampi(frost_r, 0, 75),
		"lightning_res": clampi(lightning_r, 0, 75),
		"poison_res": clampi(poison_r, 0, 75),
	}


func get_snapshot() -> Dictionary:
	return {
		"gold": gold,
		"potions": get_item_count("health_potion"),
		"mana_potions": get_item_count("mana_potion"),
		"bag_count": bag.size(),
		"max_slots": get_max_slots(),
		"bag": bag.duplicate(true),
		"weapon": equipped_weapon.duplicate(true),
		"armor": equipped_armor.duplicate(true),
		"ring": equipped_ring.duplicate(true),
		"necklace": equipped_necklace.duplicate(true),
		"bracelet": equipped_bracelet.duplicate(true),
		"relic": equipped_relic.duplicate(true),
		"weapon_class": get_equipped_weapon_class(),
		"can_cast_spells": can_cast_spells(),
		"bonuses": get_stat_bonuses(),
	}


func import_snapshot(snap: Dictionary) -> void:
	if snap.is_empty():
		return
	gold = int(snap.get("gold", 0))
	bag = (snap.get("bag", []) as Array).duplicate(true)
	equipped_weapon = (snap.get("weapon", {}) as Dictionary).duplicate(true)
	equipped_armor = (snap.get("armor", {}) as Dictionary).duplicate(true)
	equipped_ring = (snap.get("ring", {}) as Dictionary).duplicate(true)
	equipped_necklace = (snap.get("necklace", {}) as Dictionary).duplicate(true)
	equipped_bracelet = (snap.get("bracelet", {}) as Dictionary).duplicate(true)
	equipped_relic = (snap.get("relic", {}) as Dictionary).duplicate(true)
	_emit_snapshot()


func _make_entry(def: Dictionary, qty: int) -> Dictionary:
	return {
		"id": str(def["id"]),
		"name": str(def["name"]),
		"type": str(def["type"]),
		"weapon_class": str(def.get("weapon_class", "")),
		"rarity": str(def["rarity"]),
		"description": str(def["description"]),
		"qty": qty,
	}


func _emit_snapshot() -> void:
	inventory_changed.emit(get_snapshot())
