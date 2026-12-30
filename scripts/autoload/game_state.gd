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
signal cabin_progress_changed
signal armory_weapons_changed
signal stash_changed
signal selected_dungeon_changed(dungeon_id: String)
signal trophy_kill_recorded(category_id: String, new_count: int)
signal achievement_unlocked(ach_id: String, title: String, desc: String, color: Color)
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
		"id": "boss_frost_monarch",
		"name": "Glacius, the Frost Sovereign",
		"trophy_name": "Glacial Crown of Rime",
		"act": "Frostpeak Gauntlet",
		"is_boss": true,
		"color": Color(0.44, 0.92, 1.0, 1.0),
		"description": "Crystalline ice monarch commanding frost lances and freezing shockwaves.",
	},
	{
		"id": "boss_forge_titan",
		"name": "Ignis, the Forge Titan",
		"trophy_name": "Molten Crucible Helm",
		"act": "Obsidian Crucible",
		"is_boss": true,
		"color": Color(1.0, 0.42, 0.14, 1.0),
		"description": "Volcanic basalt colossus wielding a blazing twin-headed forge hammer.",
	},
	{
		"id": "boss_briar_archon",
		"name": "Sylvaris, the Briar Archon",
		"trophy_name": "Emerald Briar Antlers",
		"act": "Overgrown Labyrinth",
		"is_boss": true,
		"color": Color(0.34, 0.96, 0.48, 1.0),
		"description": "Ancient jade-armored treant archon commanding toxic thorns and spore pods.",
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

const ACHIEVEMENT_CATALOG: Array = [
	{
		"id": "first_blood",
		"title": "First Blood",
		"description": "Slay your first dungeon foe",
		"color": Color(0.96, 0.34, 0.32, 1.0),
	},
	{
		"id": "boss_hunter",
		"title": "Boss Slayer",
		"description": "Defeat any Dungeon Boss",
		"color": Color(0.36, 0.96, 0.56, 1.0),
	},
	{
		"id": "slayer_50",
		"title": "Dungeon Reaper",
		"description": "Slay 50 total enemies",
		"color": Color(1.0, 0.48, 0.22, 1.0),
	},
	{
		"id": "gold_hoarder",
		"title": "Gilded Hoard",
		"description": "Amass 250+ Treasury Gold",
		"color": Color(1.0, 0.86, 0.30, 1.0),
	},
	{
		"id": "shop_patron",
		"title": "Well Equipped",
		"description": "Unlock any Starter item or Cosmetic",
		"color": Color(0.45, 0.88, 1.0, 1.0),
	},
	{
		"id": "dungeon_victor",
		"title": "Conqueror",
		"description": "Complete a full 13-room run",
		"color": Color(1.0, 0.80, 0.24, 1.0),
	},
	{
		"id": "pantheon_bane",
		"title": "Bane of the Five",
		"description": "Claim 5+ unique Boss Trophies",
		"color": Color(0.84, 0.40, 1.0, 1.0),
	},
	{
		"id": "high_tier_champ",
		"title": "Ascendant",
		"description": "Unlock Tier 3 (Nightmare) or higher",
		"color": Color(1.0, 0.58, 0.20, 1.0),
	},
]

const CABIN_FURNITURE: Array = [
	{
		"id": "furn_hearth_rug",
		"name": "Hearthside Woven Rug",
		"cost": 60,
		"category": "decor",
		"description": "Plush crimson-and-gold woven rug laid in front of the fireplace.",
	},
	{
		"id": "furn_porch_bench",
		"name": "Porch Rocking Bench & Barrel",
		"cost": 75,
		"category": "porch",
		"description": "Hand-carved cedar bench & cider barrel on the covered front porch.",
	},
	{
		"id": "furn_armchair",
		"name": "Fireside Leather Armchair",
		"cost": 85,
		"category": "seating",
		"description": "Tufted warm leather armchair & side stool angled toward the hearth.",
	},
	{
		"id": "furn_bookshelf",
		"name": "Scholar's Bookshelf",
		"cost": 95,
		"category": "study",
		"description": "Tall timber bookcase packed with dungeon lore tomes & lantern orb.",
	},
	{
		"id": "furn_oak_table",
		"name": "Oak Feast Table & Chairs",
		"cost": 110,
		"category": "seating",
		"description": "Sturdy oak table with two chairs, ale mug, candle & bread platter.",
	},
	{
		"id": "furn_bard_lute",
		"name": "Bard's Lute & Music Stand",
		"cost": 120,
		"category": "decor",
		"description": "Carved wooden lute resting on an oak stand beside the hearth.",
	},
	{
		"id": "furn_weapon_rack",
		"name": "Hero's Weapon Rack",
		"cost": 130,
		"category": "armory",
		"description": "Timber-and-iron stand displaying a broadsword, battleaxe & spellstaff.",
	},
	{
		"id": "furn_cozy_bed",
		"name": "Adventurer's Bunk & Quilt",
		"cost": 140,
		"category": "living",
		"description": "Timber-frame bed with red-gold quilt, pillow & bedside candle.",
	},
	{
		"id": "furn_treasure_chest",
		"name": "Treasury Display Chest",
		"cost": 150,
		"category": "decor",
		"description": "Iron-bound chest brimming with gold coins that grow with your hoard.",
	},
	{
		"id": "furn_alchemy_table",
		"name": "Alchemist's Brewing Bench",
		"cost": 165,
		"category": "study",
		"description": "Workbench fitted with glowing potion flasks, mortar & recipe scroll.",
	},
]

const CABIN_UPGRADES: Array = [
	{
		"id": "cabin_porch_lanterns",
		"name": "Lantern Walk & Garden Path",
		"cost": 150,
		"description": "Adds swinging path lanterns to the shop, porch flower boxes & fireflies.",
	},
	{
		"id": "cabin_chandelier",
		"name": "Wrought-Iron Crystal Chandelier",
		"cost": 180,
		"description": "Suspends a glowing iron-and-crystal chandelier from the cabin rafters.",
	},
	{
		"id": "cabin_stone_hearth",
		"name": "Grand Runic Hearth & Mantle",
		"cost": 240,
		"description": "Upgrades the fireplace into a towering river-stone hearth with crest shield.",
	},
	{
		"id": "cabin_timber_loft",
		"name": "Gilded Timber & Stained Glass",
		"cost": 260,
		"description": "Adds cedar wainscoting, gilded rafter ties & stained-glass gable windows.",
	},
	{
		"id": "cabin_second_wing",
		"name": "East Weapons Forge Wing",
		"cost": 220,
		"description": "Opens an arched east doorway into the Blacksmith's Weapons Forge — break down looted gear into ingots & essence and forge custom weapons!",
	},
	{
		"id": "cabin_vault_tier2",
		"name": "Expanded Treasure Vault (Tier II)",
		"cost": 200,
		"description": "Doubles the West Treasure Vault with gilded pillars, gem pedestals & gold bullion stacks.",
	},
	{
		"id": "cabin_vault_tier3",
		"name": "Royal Sovereign Treasury (Tier III)",
		"cost": 450,
		"description": "Expands the West Vault into a massive gilded Royal Treasury with a raised Hoard Dais & crown stands. (Requires Tier II)",
	},
	{
		"id": "cabin_rest_bonus",
		"name": "Enchanted Hearth Blessing",
		"cost": 400,
		"description": "Places an Arcane Hearthstone on the mantle: +10 Max HP & +10 Max Mana per run!",
	},
]

const DUNGEON_CATALOG: Array = [
	{
		"id": "whispering_depths",
		"name": "Whispering Depths",
		"rooms": 13,
		"shape": "Winding Caverns & Multi-Room Keeps",
		"theme_label": "Cave → Ruins → Fortress → Citadel",
		"bosses": "5 Bosses (Final: Azaroth)",
		"final_boss_id": "boss_cultist_god",
		"color": Color(0.84, 0.48, 1.0, 1.0),
		"description": "The classic 5-Act 13-room descent ending at the Void Altar.",
	},
	{
		"id": "frostpeak_gauntlet",
		"name": "Frostpeak Gauntlet",
		"rooms": 6,
		"shape": "Narrow Glacial Canyons & Ice Spires",
		"theme_label": "Frozen Glacier",
		"bosses": "Final: Glacius, the Frost Sovereign",
		"final_boss_id": "boss_frost_monarch",
		"color": Color(0.42, 0.90, 1.0, 1.0),
		"description": "A crisp 6-room glacial chasm push through frozen choke points to Glacius's throne.",
	},
	{
		"id": "obsidian_crucible",
		"name": "Obsidian Crucible",
		"rooms": 8,
		"shape": "Cross-Shaped & Octagonal Forge Arenas",
		"theme_label": "Volcanic Foundry",
		"bosses": "Final: Ignis, the Forge Titan",
		"final_boss_id": "boss_forge_titan",
		"color": Color(1.0, 0.48, 0.18, 1.0),
		"description": "An 8-room molten basalt foundry with cross-shaped smelter arenas and magma hazards.",
	},
	{
		"id": "verdant_labyrinth",
		"name": "Overgrown Labyrinth",
		"rooms": 10,
		"shape": "Interlocking Moss-Stone Temple Maze",
		"theme_label": "Ancient Briar Sanctum",
		"bosses": "Final: Sylvaris, the Briar Archon",
		"final_boss_id": "boss_briar_archon",
		"color": Color(0.36, 0.96, 0.52, 1.0),
		"description": "A 10-room ancient jungle temple maze full of hidden corridors, spore pods & shrines.",
	},
]

const ARMORY_STAT_POINTS: int = 10
const ARMORY_MAX_PER_STAT: int = 6
const ARMORY_STAT_KEYS: Array = ["power", "haste", "vitality", "arcana", "agility"]
const ARMORY_ELEMENTS: Array = ["none", "fire", "frost", "lightning", "poison"]

const ARMORY_WEAPON_TEMPLATES: Array = [
	{
		"id": "armory_custom_sword",
		"name": "Armory Runeblade",
		"label": "Sword",
		"weapon_class": "sword",
		"base_melee": 8,
		"base_spell": 0,
		"base_atk_spd": 0.0,
		"base_speed": 0.0,
		"base_mana": 0,
		"base_mana_regen": 0.0,
		"enables_spells": false,
		"color": Color(0.36, 0.76, 1.0, 1.0),
		"trim_color": Color(0.96, 0.80, 0.34, 1.0),
	},
	{
		"id": "armory_custom_axe",
		"name": "Armory Warcleaver",
		"label": "Axe",
		"weapon_class": "axe",
		"base_melee": 11,
		"base_spell": 0,
		"base_atk_spd": 0.0,
		"base_speed": 0.0,
		"base_mana": 0,
		"base_mana_regen": 0.0,
		"enables_spells": false,
		"color": Color(0.42, 0.78, 0.98, 1.0),
		"trim_color": Color(0.94, 0.72, 0.28, 1.0),
	},
	{
		"id": "armory_custom_dagger",
		"name": "Armory Twinfang",
		"label": "Dagger",
		"weapon_class": "dagger",
		"base_melee": 5,
		"base_spell": 0,
		"base_atk_spd": 0.12,
		"base_speed": 0.35,
		"base_mana": 0,
		"base_mana_regen": 0.0,
		"enables_spells": false,
		"color": Color(0.38, 0.82, 1.0, 1.0),
		"trim_color": Color(0.82, 0.88, 0.98, 1.0),
	},
	{
		"id": "armory_custom_bow",
		"name": "Armory Recurve Bow",
		"label": "Bow",
		"weapon_class": "bow",
		"base_melee": 8,
		"base_spell": 0,
		"base_atk_spd": 0.0,
		"base_speed": 0.0,
		"base_mana": 0,
		"base_mana_regen": 0.0,
		"enables_spells": false,
		"color": Color(0.34, 0.78, 0.94, 1.0),
		"trim_color": Color(0.96, 0.82, 0.36, 1.0),
	},
	{
		"id": "armory_custom_staff",
		"name": "Armory Archstaff",
		"label": "Staff",
		"weapon_class": "staff",
		"base_melee": 0,
		"base_spell": 8,
		"base_atk_spd": 0.0,
		"base_speed": 0.0,
		"base_mana": 25,
		"base_mana_regen": 2.0,
		"enables_spells": true,
		"color": Color(0.40, 0.76, 1.0, 1.0),
		"trim_color": Color(0.98, 0.84, 0.38, 1.0),
	},
	{
		"id": "armory_custom_wand",
		"name": "Armory Spellwand",
		"label": "Wand",
		"weapon_class": "wand",
		"base_melee": 0,
		"base_spell": 5,
		"base_atk_spd": 0.14,
		"base_speed": 0.0,
		"base_mana": 20,
		"base_mana_regen": 2.5,
		"enables_spells": true,
		"color": Color(0.46, 0.84, 1.0, 1.0),
		"trim_color": Color(1.0, 0.86, 0.38, 1.0),
	},
]

const MAX_STASH_ITEMS: int = 60
const STASH_SLOTS: Array = ["weapon", "armor", "ring", "necklace", "bracelet", "relic"]
const FORGE_TIERS: Array = [
	{"id": "tempered", "label": "Tempered (Rare)", "rarity": "rare", "iron": 8, "essence": 2, "gold": 40, "dmg_mult": 1.0, "stat_bonus": 1},
	{"id": "masterwork", "label": "Masterwork (Epic)", "rarity": "epic", "iron": 16, "essence": 6, "gold": 110, "dmg_mult": 1.48, "stat_bonus": 2},
	{"id": "mythic", "label": "Mythic (Legendary)", "rarity": "legendary", "iron": 28, "essence": 14, "gold": 240, "dmg_mult": 1.95, "stat_bonus": 3},
]
const FORGE_TEMPERS: Array = ["balanced", "swift", "arcane", "fortified"]

var unlocked_achievements: Array = []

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
var owned_cabin_furniture: Array = []
var placed_cabin_furniture: Array = []
var owned_cabin_upgrades: Array = []
var selected_dungeon_id: String = "whispering_depths"
var armory_weapon_configs: Dictionary = {}
var equipped_armory_weapon: String = ""
var stash_items: Array = []
var stash_loadout: Dictionary = {"weapon": "", "armor": "", "ring": "", "necklace": "", "bracelet": "", "relic": ""}
var stash_initialized: bool = false
var _next_stash_uid: int = 1
var forge_iron: int = 0
var forge_essence: int = 0
var forged_weapons_db: Dictionary = {}
var kill_counts: Dictionary = {}
var touch_controls_mode: String = "auto" # "auto", "on", "off"
var master_volume: float = 0.85
var sfx_volume: float = 1.0
var ambient_volume: float = 0.85
var audio_muted: bool = false
var camera_mouse_sensitivity: float = 1.0
var camera_touch_sensitivity: float = 1.0
var camera_fov: float = 74.0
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
	_ensure_starter_stash()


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


func set_camera_fov(value: float, save_now: bool = true) -> void:
	camera_fov = clampf(value, 50.0, 130.0)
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
	camera_fov = 74.0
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
	check_achievements(true)
	meta_progress_changed.emit()
	return newly_unlocked


func add_banked_gold(amount: int) -> void:
	if amount <= 0:
		return
	banked_gold += amount
	_mark_progress_dirty()
	check_achievements(true)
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
	owned_cabin_furniture = []
	placed_cabin_furniture = []
	owned_cabin_upgrades = []
	armory_weapon_configs = {}
	equipped_armory_weapon = ""
	forge_iron = 0
	forge_essence = 0
	forged_weapons_db = {}
	stash_items = []
	stash_loadout = {"weapon": "", "armor": "", "ring": "", "necklace": "", "bracelet": "", "relic": ""}
	stash_initialized = false
	_next_stash_uid = 1
	unlocked_achievements.clear()
	_ensure_starter_stash()
	_save_progress()
	cabin_progress_changed.emit()
	armory_weapons_changed.emit()
	stash_changed.emit()
	meta_progress_changed.emit()


func get_dungeon_def(dungeon_id: String = "") -> Dictionary:
	var target: String = selected_dungeon_id if dungeon_id.is_empty() else dungeon_id
	for entry in DUNGEON_CATALOG:
		if str(entry["id"]) == target:
			return entry
	return DUNGEON_CATALOG[0]


func get_selected_dungeon_def() -> Dictionary:
	return get_dungeon_def(selected_dungeon_id)


func get_active_run_rooms() -> int:
	return int(get_selected_dungeon_def().get("rooms", TOTAL_RUN_ROOMS))


func set_selected_dungeon(dungeon_id: String) -> Dictionary:
	var found: Dictionary = {}
	for entry in DUNGEON_CATALOG:
		if str(entry["id"]) == dungeon_id:
			found = entry
			break
	if found.is_empty():
		return get_selected_dungeon_def()
	selected_dungeon_id = dungeon_id
	_save_progress()
	selected_dungeon_changed.emit(selected_dungeon_id)
	meta_progress_changed.emit()
	return found


func get_armory_template(weapon_id: String) -> Dictionary:
	for tpl in ARMORY_WEAPON_TEMPLATES:
		if str(tpl["id"]) == weapon_id:
			return tpl
	return {}


func _default_armory_config() -> Dictionary:
	return {
		"power": 4,
		"haste": 2,
		"vitality": 2,
		"arcana": 1,
		"agility": 1,
		"element": "none",
	}


func _sanitize_armory_config(raw: Dictionary) -> Dictionary:
	var cfg: Dictionary = {}
	var spent: int = 0
	for k in ARMORY_STAT_KEYS:
		var val: int = clampi(int(raw.get(k, 0)), 0, ARMORY_MAX_PER_STAT)
		var allow: int = mini(val, ARMORY_STAT_POINTS - spent)
		cfg[k] = allow
		spent += allow
	var el: String = str(raw.get("element", "none"))
	cfg["element"] = el if el in ARMORY_ELEMENTS else "none"
	return cfg


func get_armory_weapon_config(weapon_id: String) -> Dictionary:
	if not armory_weapon_configs.has(weapon_id):
		return _default_armory_config()
	var raw = armory_weapon_configs[weapon_id]
	if raw is Dictionary:
		return _sanitize_armory_config(raw)
	return _default_armory_config()


func get_armory_points_spent(weapon_id: String) -> int:
	var cfg: Dictionary = get_armory_weapon_config(weapon_id)
	var total: int = 0
	for k in ARMORY_STAT_KEYS:
		total += int(cfg.get(k, 0))
	return total


func get_armory_points_remaining(weapon_id: String) -> int:
	return maxi(0, ARMORY_STAT_POINTS - get_armory_points_spent(weapon_id))


func adjust_armory_stat(weapon_id: String, stat_key: String, delta: int) -> Dictionary:
	if get_armory_template(weapon_id).is_empty():
		return {"ok": false, "message": "Unknown Armory weapon."}
	if not (stat_key in ARMORY_STAT_KEYS):
		return {"ok": false, "message": "Unknown stat."}
	var cfg: Dictionary = get_armory_weapon_config(weapon_id)
	var cur: int = int(cfg.get(stat_key, 0))
	var spent: int = 0
	for k in ARMORY_STAT_KEYS:
		spent += int(cfg.get(k, 0))
	if delta > 0:
		if cur >= ARMORY_MAX_PER_STAT:
			return {"ok": false, "message": "Stat is already maxed (%d)." % ARMORY_MAX_PER_STAT}
		if spent >= ARMORY_STAT_POINTS:
			return {"ok": false, "message": "No points left! Lower another stat first."}
		cfg[stat_key] = cur + 1
	elif delta < 0:
		if cur <= 0:
			return {"ok": false, "message": "Stat is already at 0."}
		cfg[stat_key] = cur - 1
	else:
		return {"ok": false, "message": ""}
	armory_weapon_configs[weapon_id] = cfg
	_save_progress()
	armory_weapons_changed.emit()
	meta_progress_changed.emit()
	return {"ok": true, "config": cfg}


func set_armory_weapon_element(weapon_id: String, elem: String) -> Dictionary:
	if get_armory_template(weapon_id).is_empty():
		return {"ok": false, "message": "Unknown Armory weapon."}
	var norm: String = elem if elem in ARMORY_ELEMENTS else "none"
	var cfg: Dictionary = get_armory_weapon_config(weapon_id)
	cfg["element"] = norm
	armory_weapon_configs[weapon_id] = cfg
	_save_progress()
	armory_weapons_changed.emit()
	meta_progress_changed.emit()
	return {"ok": true, "config": cfg}


func reset_armory_weapon_stats(weapon_id: String) -> void:
	if get_armory_template(weapon_id).is_empty():
		return
	var cfg: Dictionary = get_armory_weapon_config(weapon_id)
	for k in ARMORY_STAT_KEYS:
		cfg[k] = 0
	armory_weapon_configs[weapon_id] = cfg
	_save_progress()
	armory_weapons_changed.emit()
	meta_progress_changed.emit()


func set_equipped_armory_weapon(weapon_id: String) -> Dictionary:
	if weapon_id.is_empty():
		equipped_armory_weapon = ""
		_save_progress()
		armory_weapons_changed.emit()
		meta_progress_changed.emit()
		return {"ok": true, "message": "Unequipped custom Armory starter weapon."}
	var tpl: Dictionary = get_armory_template(weapon_id)
	if tpl.is_empty():
		return {"ok": false, "message": "Unknown Armory weapon."}
	equipped_armory_weapon = weapon_id
	_save_progress()
	armory_weapons_changed.emit()
	meta_progress_changed.emit()
	return {"ok": true, "message": "Equipped %s for your next dungeon run!" % str(tpl["name"])}


func get_armory_weapon_def(weapon_id: String) -> Dictionary:
	var tpl: Dictionary = get_armory_template(weapon_id)
	if tpl.is_empty():
		return {}
	var cfg: Dictionary = get_armory_weapon_config(weapon_id)
	var power: int = int(cfg.get("power", 0))
	var haste: int = int(cfg.get("haste", 0))
	var vitality: int = int(cfg.get("vitality", 0))
	var arcana: int = int(cfg.get("arcana", 0))
	var agility: int = int(cfg.get("agility", 0))
	var elem: String = str(cfg.get("element", "none"))

	var w_class: String = str(tpl["weapon_class"])
	var is_caster: bool = bool(tpl.get("enables_spells", false))
	var melee_b: int = int(tpl.get("base_melee", 0)) + (0 if is_caster else int(round(float(power) * 1.6)))
	var spell_b: int = int(tpl.get("base_spell", 0)) + (int(round(float(power) * 1.6)) if is_caster else 0)
	var atk_spd_b: float = float(tpl.get("base_atk_spd", 0.0)) + float(haste) * 0.04
	var hp_b: int = vitality * 8
	var mana_b: int = int(tpl.get("base_mana", 0)) + arcana * 10
	var mana_reg_b: float = float(tpl.get("base_mana_regen", 0.0)) + float(arcana) * 0.6
	var spd_b: float = float(tpl.get("base_speed", 0.0)) + float(agility) * 0.15
	var def_b: int = int(agility / 2)

	var col: Color = tpl["color"]
	var elem_tint: Dictionary = {
		"fire": Color(1.0, 0.44, 0.18, 1.0),
		"frost": Color(0.46, 0.90, 1.0, 1.0),
		"lightning": Color(0.84, 0.56, 1.0, 1.0),
		"poison": Color(0.36, 0.98, 0.42, 1.0),
	}
	if elem_tint.has(elem):
		col = col.lerp(elem_tint[elem], 0.62)

	var parts: Array = []
	if melee_b > 0:
		parts.append("+%d DMG" % melee_b)
	if spell_b > 0:
		parts.append("+%d Spell" % spell_b)
	if atk_spd_b > 0.001:
		parts.append("+%d%% Spd" % int(round(atk_spd_b * 100.0)))
	if hp_b > 0:
		parts.append("+%d HP" % hp_b)
	if mana_b > 0:
		parts.append("+%d MP" % mana_b)
	if spd_b > 0.01:
		parts.append("+%.2f Move" % spd_b)
	if def_b > 0:
		parts.append("+%d DEF" % def_b)
	if elem != "none":
		if is_caster:
			parts.append("+20%% %s Res" % elem.capitalize())
		else:
			parts.append("%s Infused" % elem.capitalize())

	var out: Dictionary = {
		"id": weapon_id,
		"name": str(tpl["name"]),
		"type": "weapon",
		"weapon_class": w_class,
		"enables_spells": is_caster,
		"rarity": "rare",
		"color": col,
		"trim_color": tpl["trim_color"],
		"description": "[%s • Custom] %s" % [w_class.capitalize(), ", ".join(parts)],
		"melee_bonus": melee_b,
		"spell_bonus": spell_b,
		"attack_speed_bonus": atk_spd_b,
		"max_hp_bonus": hp_b,
		"max_mana_bonus": mana_b,
		"mana_regen_bonus": mana_reg_b,
		"speed_bonus": spd_b,
		"defense_bonus": def_b,
		"buy_price": 0,
		"sell_value": 0,
	}
	if elem != "none":
		if is_caster:
			out["%s_res" % elem] = 20
		else:
			out["weapon_element"] = elem
	return out


func get_cabin_furniture_def(furn_id: String) -> Dictionary:
	for entry in CABIN_FURNITURE:
		if str(entry["id"]) == furn_id:
			return entry
	return {}


func get_cabin_upgrade_def(upgrade_id: String) -> Dictionary:
	for entry in CABIN_UPGRADES:
		if str(entry["id"]) == upgrade_id:
			return entry
	return {}


func has_cabin_furniture(furn_id: String) -> bool:
	return owned_cabin_furniture.has(furn_id)


func is_cabin_furniture_placed(furn_id: String) -> bool:
	return owned_cabin_furniture.has(furn_id) and placed_cabin_furniture.has(furn_id)


func has_cabin_upgrade(upgrade_id: String) -> bool:
	return owned_cabin_upgrades.has(upgrade_id)


func get_placed_furniture_count() -> int:
	var count: int = 0
	for entry in CABIN_FURNITURE:
		if is_cabin_furniture_placed(str(entry["id"])):
			count += 1
	return count


func get_owned_cabin_upgrade_count() -> int:
	var count: int = 0
	for entry in CABIN_UPGRADES:
		if has_cabin_upgrade(str(entry["id"])):
			count += 1
	return count


func get_cabin_hearth_bonus() -> Dictionary:
	if has_cabin_upgrade("cabin_rest_bonus"):
		return {"hp": 10, "mana": 10}
	return {"hp": 0, "mana": 0}


func buy_or_toggle_cabin_furniture(furn_id: String) -> Dictionary:
	var entry: Dictionary = get_cabin_furniture_def(furn_id)
	if entry.is_empty():
		return {"ok": false, "message": "Unknown furniture item."}

	if owned_cabin_furniture.has(furn_id):
		if placed_cabin_furniture.has(furn_id):
			placed_cabin_furniture.erase(furn_id)
		else:
			placed_cabin_furniture.append(furn_id)
		_save_progress()
		cabin_progress_changed.emit()
		meta_progress_changed.emit()
		var state_txt: String = "placed in your cabin" if placed_cabin_furniture.has(furn_id) else "stored away"
		return {"ok": true, "message": "%s %s." % [str(entry["name"]), state_txt]}

	var cost: int = int(entry["cost"])
	if banked_gold < cost:
		return {"ok": false, "message": "Need %dg (have %dg)." % [cost, banked_gold]}

	banked_gold -= cost
	owned_cabin_furniture.append(furn_id)
	if not placed_cabin_furniture.has(furn_id):
		placed_cabin_furniture.append(furn_id)
	_save_progress()
	check_achievements(true)
	cabin_progress_changed.emit()
	meta_progress_changed.emit()
	return {"ok": true, "message": "Purchased & placed %s!" % str(entry["name"])}


func get_treasure_vault_tier() -> int:
	if has_cabin_upgrade("cabin_vault_tier3"):
		return 3
	if has_cabin_upgrade("cabin_vault_tier2"):
		return 2
	return 1


func _ensure_starter_stash() -> void:
	if stash_initialized:
		return
	stash_initialized = true
	var sword_uid: String = add_to_stash("iron_shortsword", false)
	add_to_stash("hunters_shortbow", false)
	add_to_stash("oak_spellstaff", false)
	var armor_uid: String = add_to_stash("crypt_brigandine", false)
	if str(stash_loadout.get("weapon", "")).is_empty() and not sword_uid.is_empty():
		stash_loadout["weapon"] = sword_uid
	if str(stash_loadout.get("armor", "")).is_empty() and not armor_uid.is_empty():
		stash_loadout["armor"] = armor_uid
	_save_progress()


func add_to_stash(item_id: String, save_now: bool = true) -> String:
	if stash_items.size() >= MAX_STASH_ITEMS:
		return ""
	var def: Dictionary = InventoryComponent.get_item_def(item_id)
	if def.is_empty():
		return ""
	var item_type: String = str(def.get("type", "consumable"))
	if not (item_type in STASH_SLOTS):
		return ""
	var uid: String = "st_%d" % _next_stash_uid
	_next_stash_uid += 1
	stash_items.append({"uid": uid, "id": item_id})
	if save_now:
		_save_progress()
		stash_changed.emit()
		meta_progress_changed.emit()
	return uid


func get_stash_entry(uid: String) -> Dictionary:
	for entry in stash_items:
		if str(entry.get("uid", "")) == uid:
			return entry
	return {}


func get_stash_item_def(uid: String) -> Dictionary:
	var entry: Dictionary = get_stash_entry(uid)
	if entry.is_empty():
		return {}
	return InventoryComponent.get_item_def(str(entry.get("id", "")))


func get_stash_loadout_def(slot: String) -> Dictionary:
	var uid: String = str(stash_loadout.get(slot, ""))
	if uid.is_empty():
		return {}
	return get_stash_item_def(uid)


func equip_stash_item(uid: String) -> Dictionary:
	var def: Dictionary = get_stash_item_def(uid)
	if def.is_empty():
		return {"ok": false, "message": "Item not found in Base Stash."}
	var slot: String = str(def.get("type", ""))
	if not (slot in STASH_SLOTS):
		return {"ok": false, "message": "Only weapons, armor & accessories can be equipped."}
	stash_loadout[slot] = uid
	_save_progress()
	stash_changed.emit()
	meta_progress_changed.emit()
	return {"ok": true, "message": "Equipped %s for raids!" % str(def.get("name", "Gear"))}


func unequip_stash_slot(slot: String) -> Dictionary:
	if not (slot in STASH_SLOTS):
		return {"ok": false, "message": "Unknown slot."}
	stash_loadout[slot] = ""
	_save_progress()
	stash_changed.emit()
	meta_progress_changed.emit()
	return {"ok": true, "message": "Unequipped %s slot." % slot.capitalize()}


func extract_inventory_to_stash(inv: Node) -> int:
	if inv == null or not (inv is InventoryComponent):
		return 0
	var ic: InventoryComponent = inv as InventoryComponent
	var added_count: int = 0
	var sources: Array = [
		ic.equipped_weapon,
		ic.equipped_armor,
		ic.equipped_ring,
		ic.equipped_necklace,
		ic.equipped_bracelet,
		ic.equipped_relic,
	]
	for entry in ic.bag:
		sources.append(entry)
	for entry_v in sources:
		if not (entry_v is Dictionary):
			continue
		var entry: Dictionary = entry_v
		if entry.is_empty():
			continue
		if bool(entry.get("non_extractable", false)) or bool(entry.get("extracted", false)):
			continue
		var item_type: String = str(entry.get("type", ""))
		if not (item_type in STASH_SLOTS):
			continue
		var item_id: String = str(entry.get("id", ""))
		if item_id.is_empty():
			continue
		var uid: String = add_to_stash(item_id, false)
		if not uid.is_empty():
			entry["extracted"] = true
			added_count += 1
	if added_count > 0:
		_save_progress()
		stash_changed.emit()
		meta_progress_changed.emit()
	return added_count


func get_salvage_yield(def: Dictionary) -> Dictionary:
	match str(def.get("rarity", "common")):
		"rare":
			return {"iron": 6, "essence": 2}
		"epic":
			return {"iron": 11, "essence": 5}
		"legendary":
			return {"iron": 18, "essence": 10}
		_:
			return {"iron": 3, "essence": 0}


func salvage_stash_item(uid: String) -> Dictionary:
	var idx: int = -1
	for i in range(stash_items.size()):
		if str(stash_items[i].get("uid", "")) == uid:
			idx = i
			break
	if idx < 0:
		return {"ok": false, "message": "Item not found in Base Stash."}
	var entry: Dictionary = stash_items[idx]
	var item_id: String = str(entry.get("id", ""))
	var def: Dictionary = InventoryComponent.get_item_def(item_id)
	var item_name: String = str(def.get("name", item_id))
	var yield_d: Dictionary = get_salvage_yield(def)
	var iron_gain: int = int(yield_d["iron"])
	var ess_gain: int = int(yield_d["essence"])

	stash_items.remove_at(idx)
	for sl in STASH_SLOTS:
		if str(stash_loadout.get(sl, "")) == uid:
			stash_loadout[sl] = ""
	if item_id.begins_with("forged_w_") and forged_weapons_db.has(item_id):
		var still_used: bool = false
		for rem in stash_items:
			if str(rem.get("id", "")) == item_id:
				still_used = true
				break
		if not still_used:
			forged_weapons_db.erase(item_id)

	forge_iron += iron_gain
	forge_essence += ess_gain
	_save_progress()
	stash_changed.emit()
	cabin_progress_changed.emit()
	meta_progress_changed.emit()
	return {
		"ok": true,
		"iron": iron_gain,
		"essence": ess_gain,
		"message": "Broke down %s: +%d Ingots, +%d Essence!" % [item_name, iron_gain, ess_gain],
	}


func get_forge_tier_def(tier_id: String) -> Dictionary:
	for t in FORGE_TIERS:
		if str(t["id"]) == tier_id:
			return t
	return FORGE_TIERS[0]


func get_forge_recipe_cost(tier_id: String, element: String) -> Dictionary:
	var t: Dictionary = get_forge_tier_def(tier_id)
	var extra_ess: int = 2 if (element != "none" and not element.is_empty()) else 0
	return {
		"iron": int(t.get("iron", 8)),
		"essence": int(t.get("essence", 2)) + extra_ess,
		"gold": int(t.get("gold", 40)),
	}


func build_forged_weapon_raw(
	weapon_id: String,
	weapon_class: String,
	tier_id: String,
	element: String,
	temper: String
) -> Dictionary:
	var t_def: Dictionary = get_forge_tier_def(tier_id)
	var rarity: String = str(t_def.get("rarity", "rare"))
	var dmg_mult: float = float(t_def.get("dmg_mult", 1.0))
	var tier_stat: int = int(t_def.get("stat_bonus", 1))
	var wc: String = weapon_class if weapon_class in ["sword", "axe", "dagger", "bow", "staff", "wand"] else "sword"
	var el: String = element if element in ARMORY_ELEMENTS else "none"
	var tmp: String = temper if temper in FORGE_TEMPERS else "balanced"
	var is_caster: bool = wc in ["staff", "wand"]

	var base_dmg: int = 11
	var base_atk_spd: float = 0.04
	var base_spd: float = 0.0
	var base_mana: int = 0
	var base_regen: float = 0.0
	var noun: String = "Runeblade"
	match wc:
		"axe":
			base_dmg = 15
			base_atk_spd = 0.0
			noun = "Warcleaver"
		"dagger":
			base_dmg = 8
			base_atk_spd = 0.16
			base_spd = 0.45
			noun = "Twinblade"
		"bow":
			base_dmg = 11
			base_atk_spd = 0.08
			noun = "Warbow"
		"staff":
			base_dmg = 13
			base_atk_spd = 0.0
			base_mana = 28
			base_regen = 2.5
			noun = "Archstaff"
		"wand":
			base_dmg = 9
			base_atk_spd = 0.18
			base_mana = 20
			base_regen = 3.0
			noun = "Spellwand"

	var dmg_val: int = maxi(3, int(round(float(base_dmg) * dmg_mult)))
	var melee_b: int = 0 if is_caster else dmg_val
	var spell_b: int = dmg_val if is_caster else 0
	var atk_spd_b: float = base_atk_spd + float(tier_stat - 1) * 0.03
	var hp_b: int = 0
	var mana_b: int = base_mana + (tier_stat - 1) * (12 if is_caster else 0)
	var mana_reg_b: float = base_regen + (float(tier_stat - 1) * 0.9 if is_caster else 0.0)
	var spd_b: float = base_spd
	var def_b: int = 0

	match tmp:
		"swift":
			atk_spd_b += 0.08 + float(tier_stat) * 0.02
			spd_b += 0.30
		"arcane":
			mana_b += 18 + tier_stat * 6
			mana_reg_b += 1.6
			if not is_caster:
				spell_b += 3 * tier_stat
		"fortified":
			hp_b += 18 + tier_stat * 10
			def_b += 1 + tier_stat
		_:
			if is_caster:
				spell_b += 2 * tier_stat
			else:
				melee_b += 2 * tier_stat
			hp_b += 8 * tier_stat

	var tier_prefix: String = "Tempered" if tier_id == "tempered" else ("Masterwork" if tier_id == "masterwork" else "Mythic")
	var el_prefix: String = "" if el == "none" else (el.capitalize() + " ")
	var w_name: String = "%s %s%s" % [tier_prefix, el_prefix, noun]

	var base_col: Color = Color(0.54, 0.78, 0.96, 1.0)
	var trim_col: Color = Color(0.96, 0.78, 0.30, 1.0)
	if rarity == "epic":
		base_col = Color(0.76, 0.42, 1.0, 1.0)
	elif rarity == "legendary":
		base_col = Color(1.0, 0.76, 0.24, 1.0)
	var el_tint: Dictionary = {
		"fire": Color(1.0, 0.42, 0.18, 1.0),
		"frost": Color(0.46, 0.92, 1.0, 1.0),
		"lightning": Color(0.84, 0.48, 1.0, 1.0),
		"poison": Color(0.36, 0.96, 0.42, 1.0),
	}
	if el_tint.has(el):
		base_col = base_col.lerp(el_tint[el], 0.65)

	var parts: Array = []
	if melee_b > 0:
		parts.append("+%d DMG" % melee_b)
	if spell_b > 0:
		parts.append("+%d Spell" % spell_b)
	if atk_spd_b > 0.001:
		parts.append("+%d%% Spd" % int(round(atk_spd_b * 100.0)))
	if hp_b > 0:
		parts.append("+%d HP" % hp_b)
	if mana_b > 0:
		parts.append("+%d MP" % mana_b)
	if spd_b > 0.01:
		parts.append("+%.2f Move" % spd_b)
	if def_b > 0:
		parts.append("+%d DEF" % def_b)
	if el != "none":
		if is_caster:
			parts.append("+20%% %s Res" % el.capitalize())
		else:
			parts.append("%s Infused" % el.capitalize())

	var raw: Dictionary = {
		"id": weapon_id,
		"name": w_name,
		"type": "weapon",
		"weapon_class": wc,
		"enables_spells": is_caster,
		"rarity": rarity,
		"color_html": base_col.to_html(false),
		"trim_html": trim_col.to_html(false),
		"description": "[%s • Forged] %s" % [wc.capitalize(), ", ".join(parts)],
		"melee_bonus": melee_b,
		"spell_bonus": spell_b,
		"attack_speed_bonus": atk_spd_b,
		"max_hp_bonus": hp_b,
		"max_mana_bonus": mana_b,
		"mana_regen_bonus": mana_reg_b,
		"speed_bonus": spd_b,
		"defense_bonus": def_b,
		"buy_price": 0,
		"sell_value": 40 * tier_stat,
	}
	if el != "none":
		if is_caster:
			raw["%s_res" % el] = 20
		else:
			raw["weapon_element"] = el
	return raw


func get_forged_weapon_def(weapon_id: String) -> Dictionary:
	if not forged_weapons_db.has(weapon_id):
		return {}
	var raw: Dictionary = (forged_weapons_db[weapon_id] as Dictionary).duplicate(true)
	raw["color"] = Color.html(str(raw.get("color_html", "66b8ff")))
	raw["trim_color"] = Color.html(str(raw.get("trim_html", "f5c94d")))
	return raw


func preview_forged_weapon(weapon_class: String, tier_id: String, element: String, temper: String) -> Dictionary:
	var raw: Dictionary = build_forged_weapon_raw("forged_preview", weapon_class, tier_id, element, temper)
	raw["color"] = Color.html(str(raw.get("color_html", "66b8ff")))
	raw["trim_color"] = Color.html(str(raw.get("trim_html", "f5c94d")))
	return raw


func craft_forged_weapon(
	weapon_class: String,
	tier_id: String,
	element: String,
	temper: String,
	auto_equip: bool = true
) -> Dictionary:
	if stash_items.size() >= MAX_STASH_ITEMS:
		return {"ok": false, "message": "Base Stash is full (%d/%d)! Break down old gear first." % [stash_items.size(), MAX_STASH_ITEMS]}
	var cost: Dictionary = get_forge_recipe_cost(tier_id, element)
	var c_iron: int = int(cost["iron"])
	var c_ess: int = int(cost["essence"])
	var c_gold: int = int(cost["gold"])
	if forge_iron < c_iron:
		return {"ok": false, "message": "Need %d Ingots (have %d)." % [c_iron, forge_iron]}
	if forge_essence < c_ess:
		return {"ok": false, "message": "Need %d Essence (have %d)." % [c_ess, forge_essence]}
	if banked_gold < c_gold:
		return {"ok": false, "message": "Need %dg Gold (have %dg)." % [c_gold, banked_gold]}

	forge_iron -= c_iron
	forge_essence -= c_ess
	banked_gold -= c_gold

	var wid: String = "forged_w_%d" % _next_stash_uid
	var raw: Dictionary = build_forged_weapon_raw(wid, weapon_class, tier_id, element, temper)
	forged_weapons_db[wid] = raw
	var uid: String = add_to_stash(wid, false)
	if auto_equip and not uid.is_empty():
		stash_loadout["weapon"] = uid

	_save_progress()
	check_achievements(true)
	stash_changed.emit()
	cabin_progress_changed.emit()
	meta_progress_changed.emit()
	return {
		"ok": true,
		"uid": uid,
		"id": wid,
		"message": "Forged %s%s!" % [str(raw["name"]), " (Equipped for Raids)" if auto_equip else ""],
	}


func buy_cabin_upgrade(upgrade_id: String) -> Dictionary:
	var entry: Dictionary = get_cabin_upgrade_def(upgrade_id)
	if entry.is_empty():
		return {"ok": false, "message": "Unknown cabin upgrade."}

	if owned_cabin_upgrades.has(upgrade_id):
		return {"ok": false, "message": "%s is already built!" % str(entry["name"])}

	if upgrade_id == "cabin_vault_tier3" and not has_cabin_upgrade("cabin_vault_tier2"):
		return {"ok": false, "message": "Build Expanded Treasure Vault (Tier II) first!"}

	var cost: int = int(entry["cost"])
	if banked_gold < cost:
		return {"ok": false, "message": "Need %dg (have %dg)." % [cost, banked_gold]}

	banked_gold -= cost
	owned_cabin_upgrades.append(upgrade_id)
	_save_progress()
	check_achievements(true)
	cabin_progress_changed.emit()
	meta_progress_changed.emit()
	return {"ok": true, "message": "Built %s! Your cabin has been upgraded." % str(entry["name"])}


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
	check_achievements(true)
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
	check_achievements(true)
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
	check_achievements(true)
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
	check_achievements(true)
	meta_progress_changed.emit()


func is_achievement_unlocked(ach_id: String) -> bool:
	return unlocked_achievements.has(ach_id)


func get_unlocked_achievement_count() -> int:
	return unlocked_achievements.size()


func get_total_achievement_count() -> int:
	return ACHIEVEMENT_CATALOG.size()


func check_achievements(notify: bool = true) -> void:
	var total_kills: int = get_total_kills()
	var unique_bosses: int = get_unique_bosses_slain()
	var has_shop_unlock: bool = (not owned_starters.is_empty()) or (owned_capes.size() > 1) or (owned_auras.size() > 1) or (not owned_cabin_furniture.is_empty()) or (not owned_cabin_upgrades.is_empty())
	var conditions: Dictionary = {
		"first_blood": total_kills >= 1,
		"boss_hunter": unique_bosses >= 1,
		"slayer_50": total_kills >= 50,
		"gold_hoarder": banked_gold >= 250,
		"shop_patron": has_shop_unlock,
		"dungeon_victor": runs_completed >= 1,
		"pantheon_bane": unique_bosses >= 5,
		"high_tier_champ": highest_unlocked_difficulty >= 3,
	}
	var unlocked_any: bool = false
	for entry in ACHIEVEMENT_CATALOG:
		var aid: String = str(entry["id"])
		if unlocked_achievements.has(aid):
			continue
		if bool(conditions.get(aid, false)):
			unlocked_achievements.append(aid)
			unlocked_any = true
			if notify:
				achievement_unlocked.emit(aid, str(entry["title"]), str(entry["description"]), entry["color"])
	if unlocked_any:
		_save_progress()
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
		"owned_cabin_furniture": owned_cabin_furniture,
		"placed_cabin_furniture": placed_cabin_furniture,
		"owned_cabin_upgrades": owned_cabin_upgrades,
		"selected_dungeon_id": selected_dungeon_id,
		"armory_weapon_configs": armory_weapon_configs,
		"equipped_armory_weapon": equipped_armory_weapon,
		"stash_items": stash_items,
		"stash_loadout": stash_loadout,
		"stash_initialized": stash_initialized,
		"next_stash_uid": _next_stash_uid,
		"forge_iron": forge_iron,
		"forge_essence": forge_essence,
		"forged_weapons_db": forged_weapons_db,
		"kill_counts": kill_counts,
		"unlocked_achievements": unlocked_achievements,
		"touch_controls_mode": touch_controls_mode,
		"master_volume": master_volume,
		"sfx_volume": sfx_volume,
		"ambient_volume": ambient_volume,
		"audio_muted": audio_muted,
		"camera_mouse_sensitivity": camera_mouse_sensitivity,
		"camera_touch_sensitivity": camera_touch_sensitivity,
		"camera_fov": camera_fov,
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
		camera_fov = clampf(float(parsed.get("camera_fov", 74.0)), 50.0, 130.0)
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
		owned_cabin_furniture = []
		if parsed.get("owned_cabin_furniture") is Array:
			for fid in parsed["owned_cabin_furniture"]:
				var fid_s: String = str(fid)
				if not get_cabin_furniture_def(fid_s).is_empty() and not owned_cabin_furniture.has(fid_s):
					owned_cabin_furniture.append(fid_s)
		placed_cabin_furniture = []
		if parsed.get("placed_cabin_furniture") is Array:
			for fid in parsed["placed_cabin_furniture"]:
				var fid_s: String = str(fid)
				if owned_cabin_furniture.has(fid_s) and not placed_cabin_furniture.has(fid_s):
					placed_cabin_furniture.append(fid_s)
		owned_cabin_upgrades = []
		if parsed.get("owned_cabin_upgrades") is Array:
			for uid in parsed["owned_cabin_upgrades"]:
				var uid_s: String = str(uid)
				if not get_cabin_upgrade_def(uid_s).is_empty() and not owned_cabin_upgrades.has(uid_s):
					owned_cabin_upgrades.append(uid_s)
		var saved_dungeon: String = str(parsed.get("selected_dungeon_id", "whispering_depths"))
		selected_dungeon_id = saved_dungeon if not get_dungeon_def(saved_dungeon).is_empty() and str(get_dungeon_def(saved_dungeon)["id"]) == saved_dungeon else "whispering_depths"
		armory_weapon_configs = {}
		if parsed.get("armory_weapon_configs") is Dictionary:
			var raw_arm: Dictionary = parsed["armory_weapon_configs"]
			for wid in raw_arm.keys():
				var wid_s: String = str(wid)
				if not get_armory_template(wid_s).is_empty() and raw_arm[wid] is Dictionary:
					armory_weapon_configs[wid_s] = _sanitize_armory_config(raw_arm[wid])
		var saved_eq_arm: String = str(parsed.get("equipped_armory_weapon", ""))
		equipped_armory_weapon = saved_eq_arm if not get_armory_template(saved_eq_arm).is_empty() else ""
		stash_initialized = bool(parsed.get("stash_initialized", false))
		_next_stash_uid = maxi(1, int(parsed.get("next_stash_uid", 1)))
		forge_iron = maxi(0, int(parsed.get("forge_iron", 0)))
		forge_essence = maxi(0, int(parsed.get("forge_essence", 0)))
		forged_weapons_db = {}
		if parsed.get("forged_weapons_db") is Dictionary:
			var raw_fw: Dictionary = parsed["forged_weapons_db"]
			for fw_id in raw_fw.keys():
				if raw_fw[fw_id] is Dictionary:
					forged_weapons_db[str(fw_id)] = (raw_fw[fw_id] as Dictionary).duplicate(true)
		stash_items = []
		if parsed.get("stash_items") is Array:
			for s_ent in parsed["stash_items"]:
				if s_ent is Dictionary:
					var s_uid: String = str(s_ent.get("uid", ""))
					var s_id: String = str(s_ent.get("id", ""))
					if not s_uid.is_empty() and not s_id.is_empty() and not InventoryComponent.get_item_def(s_id).is_empty():
						stash_items.append({"uid": s_uid, "id": s_id})
		stash_loadout = {"weapon": "", "armor": "", "ring": "", "necklace": "", "bracelet": "", "relic": ""}
		if parsed.get("stash_loadout") is Dictionary:
			var raw_lo: Dictionary = parsed["stash_loadout"]
			for sl in STASH_SLOTS:
				var eq_uid: String = str(raw_lo.get(sl, ""))
				if not eq_uid.is_empty() and not get_stash_entry(eq_uid).is_empty():
					stash_loadout[sl] = eq_uid
		if parsed.get("kill_counts") is Dictionary:
			kill_counts = {}
			var loaded_kills: Dictionary = parsed["kill_counts"]
			for k in loaded_kills.keys():
				kill_counts[str(k)] = maxi(0, int(loaded_kills[k]))
		if parsed.get("unlocked_achievements") is Array:
			unlocked_achievements = []
			for aid in parsed["unlocked_achievements"]:
				var aid_str: String = str(aid)
				if not aid_str.is_empty() and not unlocked_achievements.has(aid_str):
					unlocked_achievements.append(aid_str)
		check_achievements(false)
