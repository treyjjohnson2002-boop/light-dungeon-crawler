class_name DungeonCatalogZones
extends RefCounted
## Zone definitions for the 3 selectable side dungeons available at the Cabin Quest Board:
## - Frostpeak Gauntlet (6 rooms, Frozen Glacier canyons -> Glacius, the Frost Sovereign)
## - Obsidian Crucible (8 rooms, Cross-shaped Volcanic Foundry -> Ignis, the Forge Titan)
## - Overgrown Labyrinth (10 rooms, Briar Temple Maze -> Sylvaris, the Briar Archon)


static func build_zones(dungeon_id: String) -> Array:
	match dungeon_id:
		"frostpeak_gauntlet":
			return _build_frostpeak_zones()
		"obsidian_crucible":
			return _build_crucible_zones()
		"verdant_labyrinth":
			return _build_labyrinth_zones()
		_:
			return []


static func _build_frostpeak_zones() -> Array:
	return [
		{
			"name": "Frostpeak: Glacial Causeway",
			"theme": "glacier",
			"layout_style": "glacier_bridge",
			"base_size": Vector2(24.0, 48.0),
			"wall_height": 6.6,
			"floor_color": Color(0.56, 0.78, 0.94, 1.0),
			"wall_color": Color(0.42, 0.64, 0.84, 1.0),
			"torch_color": Color(0.54, 0.94, 1.0, 1.0),
			"torch_energy": 2.8,
			"fog_color": Color(0.14, 0.24, 0.36, 1.0),
			"pillar_color": Color(0.52, 0.76, 0.92, 1.0),
			"pillar_glow": Color(0.46, 0.94, 1.0, 1.0),
			"is_boss": false,
			"pillars": [],
			"hazards": [],
			"enemies": [
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(-3.0, 0.2, -5.0)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(3.0, 0.2, -5.0)},
				{"type": "rusher", "variant": "base", "pos": Vector3(0.0, 0.2, -9.0)},
				{"type": "cultist", "variant": "base", "pos": Vector3(-2.5, 0.2, -13.0)},
			],
		},
		{
			"name": "Frostpeak: Rime-Bound Chasm",
			"theme": "glacier",
			"layout_style": "glacier_bridge",
			"base_size": Vector2(24.0, 48.0),
			"wall_height": 6.8,
			"floor_color": Color(0.52, 0.74, 0.92, 1.0),
			"wall_color": Color(0.38, 0.58, 0.80, 1.0),
			"torch_color": Color(0.48, 0.92, 1.0, 1.0),
			"torch_energy": 2.9,
			"fog_color": Color(0.12, 0.22, 0.34, 1.0),
			"pillar_color": Color(0.48, 0.72, 0.90, 1.0),
			"pillar_glow": Color(0.42, 0.92, 1.0, 1.0),
			"is_boss": false,
			"pillars": [],
			"hazards": [],
			"enemies": [
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(-2.8, 0.2, -4.0)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(2.8, 0.2, -6.0)},
				{"type": "brute", "variant": "glacier", "pos": Vector3(0.0, 0.2, -9.0)},
				{"type": "spider", "variant": "base", "pos": Vector3(-3.0, 0.2, -12.0)},
				{"type": "cultist", "variant": "storm", "pos": Vector3(3.0, 0.2, -14.0)},
			],
		},
		{
			"name": "Frostpeak: Icicle Spire Pass",
			"theme": "glacier",
			"layout_style": "glacier_bridge",
			"base_size": Vector2(25.0, 50.0),
			"wall_height": 7.0,
			"floor_color": Color(0.50, 0.74, 0.94, 1.0),
			"wall_color": Color(0.36, 0.58, 0.82, 1.0),
			"torch_color": Color(0.44, 0.90, 1.0, 1.0),
			"torch_energy": 3.0,
			"fog_color": Color(0.11, 0.21, 0.35, 1.0),
			"pillar_color": Color(0.46, 0.70, 0.90, 1.0),
			"pillar_glow": Color(0.52, 0.96, 1.0, 1.0),
			"is_boss": false,
			"pillars": [],
			"hazards": [
				{"pos": Vector3(-4.0, 0.0, -2.0), "offset": Vector3(8.0, 0.0, 0.0), "speed": 1.65},
			],
			"enemies": [
				{"type": "brute", "variant": "glacier", "pos": Vector3(-2.5, 0.2, -5.0)},
				{"type": "cultist", "variant": "storm", "pos": Vector3(2.8, 0.2, -7.0)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(-3.2, 0.2, -10.0)},
				{"type": "spider_nest", "variant": "normal", "pos": Vector3(2.5, 0.0, -12.0)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(0.0, 0.2, -14.0)},
			],
		},
		{
			"name": "Frostpeak: Aurora Overlook",
			"theme": "glacier",
			"layout_style": "glacier_bridge",
			"base_size": Vector2(25.0, 50.0),
			"wall_height": 7.2,
			"floor_color": Color(0.48, 0.72, 0.92, 1.0),
			"wall_color": Color(0.35, 0.56, 0.80, 1.0),
			"torch_color": Color(0.58, 0.96, 1.0, 1.0),
			"torch_energy": 3.1,
			"fog_color": Color(0.10, 0.20, 0.34, 1.0),
			"pillar_color": Color(0.44, 0.70, 0.88, 1.0),
			"pillar_glow": Color(0.54, 0.98, 1.0, 1.0),
			"is_boss": false,
			"pillars": [],
			"hazards": [
				{"pos": Vector3(0.0, 0.0, -8.0), "offset": Vector3(0.0, 0.0, 14.0), "speed": 1.7},
			],
			"enemies": [
				{"type": "brute", "variant": "glacier", "pos": Vector3(-2.6, 0.2, -4.0)},
				{"type": "brute", "variant": "glacier", "pos": Vector3(2.6, 0.2, -8.0)},
				{"type": "cultist", "variant": "storm", "pos": Vector3(-3.0, 0.2, -11.0)},
				{"type": "cultist", "variant": "base", "pos": Vector3(3.0, 0.2, -11.0)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(0.0, 0.2, -14.0)},
			],
		},
		{
			"name": "Frostpeak: Sovereign's Antechamber",
			"theme": "glacier",
			"layout_style": "glacier_bridge",
			"base_size": Vector2(26.0, 50.0),
			"wall_height": 7.4,
			"floor_color": Color(0.46, 0.70, 0.90, 1.0),
			"wall_color": Color(0.32, 0.54, 0.78, 1.0),
			"torch_color": Color(0.46, 0.94, 1.0, 1.0),
			"torch_energy": 3.2,
			"fog_color": Color(0.09, 0.19, 0.34, 1.0),
			"pillar_color": Color(0.42, 0.68, 0.88, 1.0),
			"pillar_glow": Color(0.48, 0.98, 1.0, 1.0),
			"is_boss": false,
			"pillars": [],
			"hazards": [],
			"enemies": [
				{"type": "brute", "variant": "glacier", "pos": Vector3(-2.5, 0.2, -5.0)},
				{"type": "brute", "variant": "stormforged", "pos": Vector3(2.5, 0.2, -5.0)},
				{"type": "cultist", "variant": "storm", "pos": Vector3(-3.0, 0.2, -10.0)},
				{"type": "cultist", "variant": "plague", "pos": Vector3(3.0, 0.2, -10.0)},
				{"type": "spider", "variant": "cinder", "pos": Vector3(0.0, 0.2, -12.0)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(0.0, 0.2, -14.0)},
			],
		},
		{
			"name": "Glacier Throne Spire",
			"theme": "glacier",
			"boss_theme": "frost_monarch",
			"boss_name": "Glacius, the Frost Sovereign",
			"base_size": Vector2(40.0, 38.0),
			"wall_height": 8.0,
			"floor_color": Color(0.46, 0.72, 0.94, 1.0),
			"wall_color": Color(0.32, 0.56, 0.82, 1.0),
			"torch_color": Color(0.46, 0.94, 1.0, 1.0),
			"torch_energy": 3.4,
			"fog_color": Color(0.09, 0.18, 0.34, 1.0),
			"pillar_color": Color(0.48, 0.78, 0.96, 1.0),
			"pillar_glow": Color(0.42, 0.94, 1.0, 1.0),
			"phase2_torch": Color(0.70, 0.98, 1.0, 1.0),
			"phase2_glow": Color(0.56, 0.96, 1.0, 1.0),
			"is_boss": true,
			"pillars": [
				{"pos": Vector3(-9.5, 0.0, -5.5), "size": Vector3(1.9, 5.2, 1.9)},
				{"pos": Vector3(9.5, 0.0, -5.5), "size": Vector3(1.9, 5.2, 1.9)},
				{"pos": Vector3(-9.5, 0.0, 5.5), "size": Vector3(1.9, 5.2, 1.9)},
				{"pos": Vector3(9.5, 0.0, 5.5), "size": Vector3(1.9, 5.2, 1.9)},
			],
			"phase2_pillars": [
				{"pos": Vector3(-5.8, 0.0, -3.2), "size": Vector3(1.9, 5.4, 1.9)},
				{"pos": Vector3(5.8, 0.0, -3.2), "size": Vector3(1.9, 5.4, 1.9)},
				{"pos": Vector3(0.0, 0.0, 6.2), "size": Vector3(2.0, 5.0, 2.0)},
			],
			"hazards": [],
			"enemies": [
				{"type": "boss_frost_monarch", "pos": Vector3(0.0, 0.2, -7.8)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(-6.2, 0.2, -5.2)},
				{"type": "rusher", "variant": "frostbone", "pos": Vector3(6.2, 0.2, -5.2)},
			],
		},
	]


static func _build_crucible_zones() -> Array:
	var zones: Array = []
	var names: Array = [
		"Crucible: Cinder Gate",
		"Crucible: Slag Foundry",
		"Crucible: Molten Crossing",
		"Crucible: Iron Bellows Hall",
		"Crucible: Basalt Smeltery",
		"Crucible: Ember Concourse",
		"Crucible: Titan's Anvil Approach",
	]
	for i in range(names.size()):
		var hazard_list: Array = []
		if i % 2 == 1:
			hazard_list.append({"pos": Vector3(-5.5, 0.0, 0.0), "offset": Vector3(11.0, 0.0, 0.0), "speed": 1.6 + float(i) * 0.08})
		var e_list: Array = [
			{"type": "rusher", "variant": "ashen", "pos": Vector3(-4.0, 0.2, -5.0)},
			{"type": "rusher", "variant": "ashen", "pos": Vector3(4.0, 0.2, -5.0)},
			{"type": "spider", "variant": "cinder", "pos": Vector3(0.0, 0.2, -6.5)},
			{"type": "cultist", "variant": "base" if i < 3 else "storm", "pos": Vector3(-5.2, 0.2, -8.5)},
			{"type": "brute", "variant": "base" if i < 2 else "stormforged", "pos": Vector3(4.8, 0.2, -8.0)},
		]
		if i >= 2:
			e_list.append({"type": "spider_nest", "variant": "fire", "pos": Vector3(0.0, 0.0, -10.5)})
		if i >= 4:
			e_list.append({"type": "brute", "variant": "glacier", "pos": Vector3(-2.5, 0.2, -10.5)})
		zones.append({
			"name": names[i],
			"theme": "volcano",
			"layout_style": "crucible_cross",
			"base_size": Vector2(38.0, 38.0),
			"wall_height": 7.0,
			"floor_color": Color(0.24, 0.16, 0.14, 1.0),
			"wall_color": Color(0.26, 0.18, 0.16, 1.0),
			"torch_color": Color(1.0, 0.50, 0.18, 1.0),
			"torch_energy": 3.2,
			"fog_color": Color(0.18, 0.08, 0.05, 1.0),
			"pillar_color": Color(0.22, 0.16, 0.16, 1.0),
			"pillar_glow": Color(1.0, 0.44, 0.14, 1.0),
			"is_boss": false,
			"pillars": [],
			"hazards": hazard_list,
			"enemies": e_list,
		})

	zones.append({
		"name": "Molten Crucible Arena",
		"theme": "volcano",
		"boss_theme": "forge_titan",
		"boss_name": "Ignis, the Forge Titan",
		"base_size": Vector2(40.0, 40.0),
		"wall_height": 8.2,
		"floor_color": Color(0.22, 0.14, 0.12, 1.0),
		"wall_color": Color(0.24, 0.16, 0.14, 1.0),
		"torch_color": Color(1.0, 0.48, 0.16, 1.0),
		"torch_energy": 3.6,
		"fog_color": Color(0.18, 0.07, 0.04, 1.0),
		"pillar_color": Color(0.20, 0.14, 0.14, 1.0),
		"pillar_glow": Color(1.0, 0.40, 0.10, 1.0),
		"phase2_torch": Color(1.0, 0.24, 0.08, 1.0),
		"phase2_glow": Color(1.0, 0.30, 0.08, 1.0),
		"is_boss": true,
		"pillars": [
			{"pos": Vector3(-10.0, 0.0, -6.0), "size": Vector3(2.1, 5.2, 2.1)},
			{"pos": Vector3(10.0, 0.0, -6.0), "size": Vector3(2.1, 5.2, 2.1)},
			{"pos": Vector3(-10.0, 0.0, 6.0), "size": Vector3(2.1, 5.2, 2.1)},
			{"pos": Vector3(10.0, 0.0, 6.0), "size": Vector3(2.1, 5.2, 2.1)},
		],
		"phase2_pillars": [
			{"pos": Vector3(-6.0, 0.0, -3.5), "size": Vector3(2.0, 5.4, 2.0)},
			{"pos": Vector3(6.0, 0.0, -3.5), "size": Vector3(2.0, 5.4, 2.0)},
			{"pos": Vector3(0.0, 0.0, 6.5), "size": Vector3(2.2, 5.2, 2.2)},
		],
		"hazards": [],
		"enemies": [
			{"type": "boss_forge_titan", "pos": Vector3(0.0, 0.2, -8.0)},
			{"type": "spider", "variant": "cinder", "pos": Vector3(-6.5, 0.2, -5.0)},
			{"type": "spider", "variant": "cinder", "pos": Vector3(6.5, 0.2, -5.0)},
		],
	})
	return zones


static func _build_labyrinth_zones() -> Array:
	var zones: Array = []
	var names: Array = [
		"Labyrinth: Moss-Stone Threshold",
		"Labyrinth: Tangled Cloister",
		"Labyrinth: Spore-Lit Nave",
		"Labyrinth: Rootbound Galleries",
		"Labyrinth: Jade Reliquary Wing",
		"Labyrinth: Whispering Hedges",
		"Labyrinth: Venom-Dew Courtyard",
		"Labyrinth: Elder Vine Crossing",
		"Labyrinth: Archon's Processional",
	]
	for i in range(names.size()):
		var e_list: Array = [
			{"type": "rusher", "variant": "base" if i < 4 else "frostbone", "pos": Vector3(-2.0, 0.2, -4.0)},
			{"type": "spider", "variant": "venomfang", "pos": Vector3(2.0, 0.2, -5.0)},
			{"type": "cultist", "variant": "plague", "pos": Vector3(-8.0, 0.2, -6.0)},
			{"type": "spider", "variant": "venomfang", "pos": Vector3(8.0, 0.2, -6.0)},
			{"type": "brute", "variant": "base" if i < 5 else "stormforged", "pos": Vector3(0.0, 0.2, -8.0)},
		]
		if i >= 2:
			e_list.append({"type": "spider_nest", "variant": "poison", "pos": Vector3(-9.0, 0.0, -3.0)})
		if i >= 5:
			e_list.append({"type": "cultist_spawner", "variant": "normal", "pos": Vector3(9.0, 0.0, -3.0)})
		zones.append({
			"name": names[i],
			"theme": "sanctum",
			"layout_style": "temple_maze",
			"base_size": Vector2(38.0, 40.0),
			"wall_height": 6.8,
			"floor_color": Color(0.20, 0.30, 0.22, 1.0),
			"wall_color": Color(0.26, 0.36, 0.28, 1.0),
			"torch_color": Color(0.46, 0.98, 0.56, 1.0),
			"torch_energy": 3.0,
			"fog_color": Color(0.06, 0.14, 0.08, 1.0),
			"pillar_color": Color(0.24, 0.34, 0.26, 1.0),
			"pillar_glow": Color(0.38, 0.98, 0.48, 1.0),
			"is_boss": false,
			"pillars": [],
			"hazards": [],
			"enemies": e_list,
		})

	zones.append({
		"name": "Heart of the Briar Sanctum",
		"theme": "sanctum",
		"boss_theme": "briar_archon",
		"boss_name": "Sylvaris, the Briar Archon",
		"base_size": Vector2(40.0, 38.0),
		"wall_height": 8.0,
		"floor_color": Color(0.18, 0.28, 0.20, 1.0),
		"wall_color": Color(0.22, 0.34, 0.24, 1.0),
		"torch_color": Color(0.44, 1.0, 0.50, 1.0),
		"torch_energy": 3.4,
		"fog_color": Color(0.05, 0.13, 0.07, 1.0),
		"pillar_color": Color(0.22, 0.32, 0.24, 1.0),
		"pillar_glow": Color(0.36, 1.0, 0.46, 1.0),
		"phase2_torch": Color(0.62, 1.0, 0.28, 1.0),
		"phase2_glow": Color(0.50, 1.0, 0.26, 1.0),
		"is_boss": true,
		"pillars": [
			{"pos": Vector3(-9.5, 0.0, -5.5), "size": Vector3(2.0, 5.0, 2.0)},
			{"pos": Vector3(9.5, 0.0, -5.5), "size": Vector3(2.0, 5.0, 2.0)},
			{"pos": Vector3(-9.5, 0.0, 5.5), "size": Vector3(2.0, 5.0, 2.0)},
			{"pos": Vector3(9.5, 0.0, 5.5), "size": Vector3(2.0, 5.0, 2.0)},
		],
		"phase2_pillars": [
			{"pos": Vector3(-5.8, 0.0, -3.4), "size": Vector3(1.9, 5.2, 1.9)},
			{"pos": Vector3(5.8, 0.0, -3.4), "size": Vector3(1.9, 5.2, 1.9)},
			{"pos": Vector3(0.0, 0.0, 6.2), "size": Vector3(2.1, 4.8, 2.1)},
		],
		"hazards": [],
		"enemies": [
			{"type": "boss_briar_archon", "pos": Vector3(0.0, 0.2, -7.8)},
			{"type": "spider", "variant": "venomfang", "pos": Vector3(-6.2, 0.2, -5.0)},
			{"type": "spider", "variant": "venomfang", "pos": Vector3(6.2, 0.2, -5.0)},
		],
	})
	return zones
