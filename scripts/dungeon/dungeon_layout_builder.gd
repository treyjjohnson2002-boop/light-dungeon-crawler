class_name DungeonLayoutBuilder
extends RefCounted
## Generates randomized, theme-authentic dungeon floorplans inside each zone:
## - Cave: Long winding subterranean caverns with 2-3 randomized branching grotto pockets
## - Ruins: Crumbling ancient halls with 1-2 intact gated side chambers behind ChamberDoors
## - Fortress / Citadel: Multi-room castle wings (2-3 enclosed rooms) with partition walls
##   and interactive ChamberDoors whose enemies only spawn once their door is opened!
## - Boss Keep: Grand open vaulted citadel sanctum with corner obsidian buttresses.

const WALL_THICK: float = 0.92
const DOOR_WIDTH: float = 3.6
const DOOR_HEIGHT: float = 3.2


static func generate_layout(zone: Dictionary, zone_idx: int) -> Dictionary:
	var theme_id: String = str(zone.get("theme", "fortress"))
	var is_boss: bool = bool(zone.get("is_boss", false))
	var wall_h: float = float(zone.get("wall_height", 6.6))
	var enemy_list: Array = zone.get("enemies", [])

	if is_boss:
		return _build_boss_layout(zone, wall_h)
	if str(zone.get("layout_style", "")) == "training_grounds":
		return _build_training_grounds_layout(zone, wall_h)

	if theme_id == "cave":
		return _build_cave_layout(zone, zone_idx, wall_h, enemy_list)
	elif theme_id == "ruins":
		return _build_ruins_layout(zone, zone_idx, wall_h, enemy_list)
	elif str(zone.get("layout_style", "")) == "glacier_bridge":
		return _build_glacier_bridge_layout(zone, zone_idx, wall_h, enemy_list)
	elif str(zone.get("layout_style", "")) == "crucible_cross":
		return _build_crucible_cross_layout(zone, zone_idx, wall_h, enemy_list)
	elif str(zone.get("layout_style", "")) == "temple_maze":
		return _build_temple_maze_layout(zone, zone_idx, wall_h, enemy_list)
	else:
		return _build_fortress_layout(zone, zone_idx, theme_id, wall_h, enemy_list)


static func _build_boss_layout(zone: Dictionary, wall_h: float) -> Dictionary:
	var base_size: Vector2 = zone.get("base_size", Vector2(40.0, 38.0))
	var half_w: float = base_size.x * 0.5
	var half_d: float = base_size.y * 0.5
	var walls: Array = []

	# Corner obsidian architectural buttresses for silhouette richness without obstructing boss fights
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			walls.append({
				"pos": Vector3(sx * (half_w - 1.6), wall_h * 0.5, sz * (half_d - 1.6)),
				"size": Vector3(2.8, wall_h, 2.8),
				"style": "wall",
				"has_collision": true,
			})

	var boss_theme: String = str(zone.get("boss_theme", ""))
	var boss_layout_name: String = "Grand Boss Sanctum"
	match boss_theme:
		"spider":
			boss_layout_name = "Webbed Brood Hollow"
		"serpent":
			boss_layout_name = "Sunken Serpent Basin"
		"skeleton":
			boss_layout_name = "Ossuary Throne Chamber"
		"warden":
			boss_layout_name = "Obsidian Warden's Keep"
		"cultist_god":
			boss_layout_name = "The Void Altar Sanctum"
		"frost_monarch":
			boss_layout_name = "Glacier Throne Spire"
		"forge_titan":
			boss_layout_name = "Molten Crucible Arena"
		"briar_archon":
			boss_layout_name = "Heart of the Briar Sanctum"

	return {
		"room_size": base_size,
		"wall_height": wall_h,
		"layout_name": boss_layout_name,
		"wall_rects": walls,
		"doors": [],
		"sub_rooms": {},
		"hall_enemies": (zone.get("enemies", []) as Array).duplicate(true),
		"pillars": (zone.get("pillars", []) as Array).duplicate(true),
		"hazards": [],
		"extra_lights": [],
		"avoid_points": [],
	}


static func _build_training_grounds_layout(zone: Dictionary, wall_h: float) -> Dictionary:
	var base_size: Vector2 = zone.get("base_size", Vector2(36.0, 36.0))
	var half_w: float = base_size.x * 0.5
	var half_d: float = base_size.y * 0.5
	var walls: Array = []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			walls.append({
				"pos": Vector3(sx * (half_w - 1.4), wall_h * 0.5, sz * (half_d - 1.4)),
				"size": Vector3(2.2, wall_h, 2.2),
				"style": "wall",
				"has_collision": true,
			})
	return {
		"room_size": base_size,
		"wall_height": wall_h,
		"layout_name": "Proving Grounds Courtyard",
		"wall_rects": walls,
		"doors": [],
		"sub_rooms": {},
		"hall_enemies": [],
		"pillars": [],
		"hazards": [],
		"extra_lights": [],
		"avoid_points": [],
	}


static func _build_cave_layout(zone: Dictionary, zone_idx: int, wall_h: float, enemy_list: Array) -> Dictionary:
	# Caves are noticeably longer and meander with 2-3 randomized side branches!
	var room_w: float = randf_range(31.0, 36.0)
	var room_d: float = randf_range(44.0, 50.0)
	var half_w: float = room_w * 0.5
	var half_d: float = room_d * 0.5

	var band_count: int = 5
	var usable_d: float = room_d - 1.6
	var band_d: float = usable_d / float(band_count)

	# Randomly choose 2 or 3 middle bands to carve deep branching cave alcoves
	var branch_sides: Array = [0, 0, 0, 0, 0] # -1 = West branch, +1 = East branch, 0 = winding tunnel only
	var middle_indices: Array = [1, 2, 3]
	middle_indices.shuffle()
	var num_branches: int = 2 if zone_idx == 0 else randi_range(2, 3)
	var first_side: int = -1 if randf() < 0.5 else 1
	for b in range(mini(num_branches, middle_indices.size())):
		var idx: int = middle_indices[b]
		branch_sides[idx] = first_side if (b % 2 == 0) else -first_side

	# Randomize gentle winding meander for the main cavern path (guarantees >= 5.0u corridor overlap)
	var meander_sign: float = -1.0 if randf() < 0.5 else 1.0
	var band_centers: Array = [
		0.0,
		meander_sign * randf_range(1.6, 2.8),
		-meander_sign * randf_range(1.6, 2.8),
		meander_sign * randf_range(1.6, 2.6),
		0.0,
	]

	var walls: Array = []
	var extra_lights: Array = []
	var tunnel_spots: Array = []
	var branch_spots: Array = []
	var pillars: Array = []
	var avoid_pts: Array = []
	var torch_col: Color = zone.get("torch_color", Color(0.55, 0.92, 0.72, 1.0))

	for i in range(band_count):
		# Band 0 is North (-half_d), Band 4 is South (+half_d) — keep South entrance & North gate centered!
		var z0: float = -half_d + 0.8 + float(i) * band_d
		var z1: float = z0 + band_d
		var z_mid: float = (z0 + z1) * 0.5
		var cx: float = band_centers[i]
		var tunnel_hw: float = 5.8 if (i == 0 or i == band_count - 1) else randf_range(5.0, 5.8)

		var open_left: float = cx - tunnel_hw
		var open_right: float = cx + tunnel_hw
		var b_side: int = branch_sides[i]

		if b_side == -1:
			open_left = -half_w + 1.0
			var br_x: float = lerpf(open_left + 2.2, cx - tunnel_hw + 0.4, 0.48)
			branch_spots.append(Vector3(br_x, 0.2, z_mid))
			extra_lights.append({"pos": Vector3(br_x, 2.4, z_mid), "color": torch_col, "energy": 2.3})
			avoid_pts.append(Vector3(br_x, 0.0, z_mid))
		elif b_side == 1:
			open_right = half_w - 1.0
			var br_x: float = lerpf(cx + tunnel_hw - 0.4, open_right - 2.2, 0.52)
			branch_spots.append(Vector3(br_x, 0.2, z_mid))
			extra_lights.append({"pos": Vector3(br_x, 2.4, z_mid), "color": torch_col, "energy": 2.3})
			avoid_pts.append(Vector3(br_x, 0.0, z_mid))

		# Carve solid rock mass on West side if not open
		var west_w: float = open_left - (-half_w + 0.4)
		if west_w > 1.0:
			var rx: float = (-half_w + 0.4) + west_w * 0.5
			walls.append({
				"pos": Vector3(rx, wall_h * 0.5, z_mid),
				"size": Vector3(west_w, wall_h, band_d + 0.12),
				"style": "cave_rock",
				"has_collision": true,
			})

		# Carve solid rock mass on East side if not open
		var east_w: float = (half_w - 0.4) - open_right
		if east_w > 1.0:
			var rx: float = open_right + east_w * 0.5
			walls.append({
				"pos": Vector3(rx, wall_h * 0.5, z_mid),
				"size": Vector3(east_w, wall_h, band_d + 0.12),
				"style": "cave_rock",
				"has_collision": true,
			})

		# Record navigable spots in North & middle bands for enemies (skip South entrance band 4)
		if i < band_count - 1:
			tunnel_spots.append(Vector3(cx, 0.2, z_mid))
			avoid_pts.append(Vector3(cx, 0.0, z_mid))
			if i == 2 and b_side != 0:
				# Optional stalagmite pillar at a wide branch junction for combat cover
				var p_x: float = cx + (1.6 if b_side == 1 else -1.6)
				pillars.append({"pos": Vector3(p_x, 0.0, z_mid), "size": Vector3(1.5, 3.6, 1.5)})

	# Distribute enemies across branches (especially Spider Nests!) and the winding tunnel
	var placed_enemies: Array = []
	var br_idx: int = 0
	var tun_idx: int = 0
	for e_spec in enemy_list:
		var e_type: String = str(e_spec["type"])
		var spawn_pos: Vector3
		if (e_type == "spider_nest" or e_type == "spider" or e_type == "cultist") and br_idx < branch_spots.size():
			spawn_pos = branch_spots[br_idx]
			br_idx += 1
		elif not tunnel_spots.is_empty():
			var base_p: Vector3 = tunnel_spots[tun_idx % tunnel_spots.size()]
			var jitter_x: float = randf_range(-1.4, 1.4)
			var jitter_z: float = randf_range(-1.1, 1.1)
			spawn_pos = Vector3(base_p.x + jitter_x, 0.2, base_p.z + jitter_z)
			tun_idx += 1
		else:
			spawn_pos = Vector3(0.0, 0.2, -4.0)

		if e_type == "spider_nest":
			spawn_pos.y = 0.0
		var e_variant: String = str(e_spec.get("variant", "normal" if e_type == "spider_nest" else "base"))
		placed_enemies.append({"type": e_type, "variant": e_variant, "pos": spawn_pos})
		avoid_pts.append(spawn_pos)

	return {
		"room_size": Vector2(room_w, room_d),
		"wall_height": wall_h,
		"layout_name": "Winding Cavern (%d Branches)" % num_branches,
		"wall_rects": walls,
		"doors": [],
		"sub_rooms": {},
		"hall_enemies": placed_enemies,
		"pillars": pillars,
		"hazards": [],
		"extra_lights": extra_lights,
		"avoid_points": avoid_pts,
	}


static func _build_ruins_layout(zone: Dictionary, _zone_idx: int, wall_h: float, enemy_list: Array) -> Dictionary:
	# Ruins mix open crumbling halls with 1-2 intact gated side chambers behind ChamberDoors!
	var variant: int = randi() % 2
	var mirror: float = -1.0 if randf() < 0.5 else 1.0
	var room_w: float = randf_range(34.0, 38.0)
	var room_d: float = randf_range(34.0, 39.0)
	var half_w: float = room_w * 0.5
	var half_d: float = room_d * 0.5

	var walls: Array = []
	var doors: Array = []
	var sub_rooms: Dictionary = {}
	var extra_lights: Array = []
	var avoid_pts: Array = []
	var pillars: Array = []
	var torch_col: Color = zone.get("torch_color", Color(1.0, 0.62, 0.24, 1.0))

	if variant == 0:
		# Twin intact side crypts flanking a central ruined nave
		var corr_hw: float = 6.6
		var z_top: float = -half_d + 6.0
		var z_bot: float = half_d - 6.8
		var z_mid: float = (z_top + z_bot) * 0.5

		# West Crypt & East Reliquary
		var specs: Array = [
			{"id": "ruins_west", "title": "West Crypt", "side": -1.0},
			{"id": "ruins_east", "title": "East Reliquary", "side": 1.0},
		]
		for sp in specs:
			var s: float = float(sp["side"])
			var wall_x: float = s * corr_hw
			var outer_x: float = s * (half_w - 0.45)
			var rx_min: float = minf(wall_x, outer_x)
			var rx_max: float = maxf(wall_x, outer_x)
			var r_center_x: float = (rx_min + rx_max) * 0.5
			var door_z: float = z_mid + randf_range(-1.8, 1.8)

			# Partition wall along X = wall_x with a doorway at door_z
			_add_ns_wall_with_door(walls, wall_x, z_top, z_bot, door_z, wall_h)
			# North & South enclosing walls of the side crypt
			var wing_w: float = absf(outer_x - wall_x)
			walls.append({"pos": Vector3(r_center_x, wall_h * 0.5, z_top), "size": Vector3(wing_w + WALL_THICK, wall_h, WALL_THICK), "style": "wall", "has_collision": true})
			walls.append({"pos": Vector3(r_center_x, wall_h * 0.5, z_bot), "size": Vector3(wing_w + WALL_THICK, wall_h, WALL_THICK), "style": "wall", "has_collision": true})

			doors.append({
				"room_id": str(sp["id"]),
				"title": str(sp["title"]),
				"pos": Vector3(wall_x, 0.0, door_z),
				"rot_y": PI * 0.5,
				"width": DOOR_WIDTH,
				"height": DOOR_HEIGHT,
				"swing_sign": s,
			})
			sub_rooms[str(sp["id"])] = {
				"title": str(sp["title"]),
				"center": Vector3(r_center_x, 0.2, z_mid),
				"min_x": rx_min + 2.0,
				"max_x": rx_max - 2.0,
				"min_z": z_top + 2.0,
				"max_z": z_bot - 2.0,
				"enemies": [],
			}
			extra_lights.append({"pos": Vector3(r_center_x, 2.8, z_mid), "color": torch_col, "energy": 2.4})
			avoid_pts.append(Vector3(wall_x, 0.0, door_z))
			avoid_pts.append(Vector3(r_center_x, 0.0, z_mid))

		pillars.append({"pos": Vector3(0.0, 0.0, z_mid), "size": Vector3(1.9, 4.0, 1.9)})
	else:
		# Asymmetric large gated Cloister Wing on one side + crumbling open ruins on the other
		var s: float = mirror
		var wall_x: float = s * 5.8
		var outer_x: float = s * (half_w - 0.45)
		var rx_min: float = minf(wall_x, outer_x)
		var rx_max: float = maxf(wall_x, outer_x)
		var r_center_x: float = (rx_min + rx_max) * 0.5
		var z_top: float = -half_d + 5.6
		var z_bot: float = half_d - 6.4
		var z_mid: float = (z_top + z_bot) * 0.5
		var door_z: float = z_mid + randf_range(-1.8, 1.8)
		var title: String = "East Cloister" if s > 0.0 else "West Cloister"

		_add_ns_wall_with_door(walls, wall_x, z_top, z_bot, door_z, wall_h)
		var wing_w: float = absf(outer_x - wall_x)
		walls.append({"pos": Vector3(r_center_x, wall_h * 0.5, z_top), "size": Vector3(wing_w + WALL_THICK, wall_h, WALL_THICK), "style": "wall", "has_collision": true})
		walls.append({"pos": Vector3(r_center_x, wall_h * 0.5, z_bot), "size": Vector3(wing_w + WALL_THICK, wall_h, WALL_THICK), "style": "wall", "has_collision": true})

		doors.append({
			"room_id": "ruins_cloister",
			"title": title,
			"pos": Vector3(wall_x, 0.0, door_z),
			"rot_y": PI * 0.5,
			"width": DOOR_WIDTH,
			"height": DOOR_HEIGHT,
			"swing_sign": s,
		})
		sub_rooms["ruins_cloister"] = {
			"title": title,
			"center": Vector3(r_center_x, 0.2, z_mid),
			"min_x": rx_min + 2.2,
			"max_x": rx_max - 2.2,
			"min_z": z_top + 2.2,
			"max_z": z_bot - 2.2,
			"enemies": [],
		}
		extra_lights.append({"pos": Vector3(r_center_x, 2.8, z_mid), "color": torch_col, "energy": 2.6})
		avoid_pts.append(Vector3(wall_x, 0.0, door_z))

		# Opposite side: crumbling partial ruined wall stub for cover & silhouette
		var opp_x: float = -s * 7.2
		walls.append({"pos": Vector3(opp_x, wall_h * 0.34, -2.8), "size": Vector3(WALL_THICK, wall_h * 0.68, 6.0), "style": "wall", "has_collision": true})
		pillars.append({"pos": Vector3(-s * 8.6, 0.0, 5.2), "size": Vector3(1.9, 3.8, 1.9)})

	var hall_enemies: Array = _distribute_enemies_to_hall_and_rooms(enemy_list, sub_rooms, half_w, half_d, 5.4, true)
	for he in hall_enemies:
		avoid_pts.append(he["pos"])

	return {
		"room_size": Vector2(room_w, room_d),
		"wall_height": wall_h,
		"layout_name": "Ruined Hall (%d Gated Chamber%s)" % [sub_rooms.size(), "s" if sub_rooms.size() != 1 else ""],
		"wall_rects": walls,
		"doors": doors,
		"sub_rooms": sub_rooms,
		"hall_enemies": hall_enemies,
		"pillars": pillars,
		"hazards": [],
		"extra_lights": extra_lights,
		"avoid_points": avoid_pts,
	}


static func _build_fortress_layout(zone: Dictionary, _zone_idx: int, theme_id: String, wall_h: float, enemy_list: Array) -> Dictionary:
	# Fortress & Citadel rooms have real multi-room wings with doors!
	# Randomly chooses between 3 distinct architectural layouts (and optional mirror flip).
	var variant: int = randi() % 3
	var mirror: float = -1.0 if randf() < 0.5 else 1.0
	var room_w: float = randf_range(36.0, 41.0)
	var room_d: float = randf_range(36.0, 42.0)
	var half_w: float = room_w * 0.5
	var half_d: float = room_d * 0.5

	var walls: Array = []
	var doors: Array = []
	var sub_rooms: Dictionary = {}
	var extra_lights: Array = []
	var avoid_pts: Array = []
	var pillars: Array = []
	var torch_col: Color = zone.get("torch_color", Color(0.55, 0.85, 1.0, 1.0))

	var room_titles: Array = (
		["Obsidian Vault", "Blood Sanctum", "Warden's Garrison"]
		if theme_id == "citadel"
		else ["West Barracks", "Iron Armory", "Captain's Guardroom"]
	)

	if variant == 0:
		# Layout 0: Central Corridor + 3 Enclosed Wing Rooms (2 stacked rooms on one wing, 1 large room on opposite wing)
		var corr_hw: float = 6.8
		var z_north: float = -half_d + 5.2
		var z_south: float = half_d - 6.0
		var z_split: float = (z_north + z_south) * 0.5

		# Split Wing (2 stacked rooms on side = mirror)
		var s_split: float = mirror
		var wx_s: float = s_split * corr_hw
		var ox_s: float = s_split * (half_w - 0.45)
		var rx0_s: float = minf(wx_s, ox_s)
		var rx1_s: float = maxf(wx_s, ox_s)
		var cx_s: float = (rx0_s + rx1_s) * 0.5
		var wing_w_s: float = absf(ox_s - wx_s)

		# Horizontal enclosing walls: north cap, middle divider, south cap
		for hz in [z_north, z_split, z_south]:
			walls.append({"pos": Vector3(cx_s, wall_h * 0.5, hz), "size": Vector3(wing_w_s + WALL_THICK, wall_h, WALL_THICK), "style": "wall", "has_collision": true})

		# North-half room on split wing
		var door_z_n: float = (z_north + z_split) * 0.5
		_add_ns_wall_with_door(walls, wx_s, z_north, z_split, door_z_n, wall_h)
		doors.append({
			"room_id": "wing_north",
			"title": room_titles[0],
			"pos": Vector3(wx_s, 0.0, door_z_n),
			"rot_y": PI * 0.5,
			"width": DOOR_WIDTH,
			"height": DOOR_HEIGHT,
			"swing_sign": s_split,
		})
		sub_rooms["wing_north"] = {
			"title": room_titles[0],
			"center": Vector3(cx_s, 0.2, door_z_n),
			"min_x": rx0_s + 2.0, "max_x": rx1_s - 2.0,
			"min_z": z_north + 2.0, "max_z": z_split - 2.0,
			"enemies": [],
		}
		extra_lights.append({"pos": Vector3(cx_s, 2.9, door_z_n), "color": torch_col, "energy": 2.4})

		# South-half room on split wing
		var door_z_s: float = (z_split + z_south) * 0.5
		_add_ns_wall_with_door(walls, wx_s, z_split, z_south, door_z_s, wall_h)
		doors.append({
			"room_id": "wing_south",
			"title": room_titles[1],
			"pos": Vector3(wx_s, 0.0, door_z_s),
			"rot_y": PI * 0.5,
			"width": DOOR_WIDTH,
			"height": DOOR_HEIGHT,
			"swing_sign": s_split,
		})
		sub_rooms["wing_south"] = {
			"title": room_titles[1],
			"center": Vector3(cx_s, 0.2, door_z_s),
			"min_x": rx0_s + 2.0, "max_x": rx1_s - 2.0,
			"min_z": z_split + 2.0, "max_z": z_south - 2.0,
			"enemies": [],
		}
		extra_lights.append({"pos": Vector3(cx_s, 2.9, door_z_s), "color": torch_col, "energy": 2.4})

		# Opposite large hall wing (1 grand room on side = -mirror)
		var s_opp: float = -mirror
		var wx_o: float = s_opp * corr_hw
		var ox_o: float = s_opp * (half_w - 0.45)
		var rx0_o: float = minf(wx_o, ox_o)
		var rx1_o: float = maxf(wx_o, ox_o)
		var cx_o: float = (rx0_o + rx1_o) * 0.5
		var wing_w_o: float = absf(ox_o - wx_o)
		var z_o_n: float = z_north + 1.2
		var z_o_s: float = z_south - 1.2
		var door_z_o: float = (z_o_n + z_o_s) * 0.5

		_add_ns_wall_with_door(walls, wx_o, z_o_n, z_o_s, door_z_o, wall_h)
		walls.append({"pos": Vector3(cx_o, wall_h * 0.5, z_o_n), "size": Vector3(wing_w_o + WALL_THICK, wall_h, WALL_THICK), "style": "wall", "has_collision": true})
		walls.append({"pos": Vector3(cx_o, wall_h * 0.5, z_o_s), "size": Vector3(wing_w_o + WALL_THICK, wall_h, WALL_THICK), "style": "wall", "has_collision": true})

		doors.append({
			"room_id": "wing_grand",
			"title": room_titles[2],
			"pos": Vector3(wx_o, 0.0, door_z_o),
			"rot_y": PI * 0.5,
			"width": DOOR_WIDTH,
			"height": DOOR_HEIGHT,
			"swing_sign": s_opp,
		})
		sub_rooms["wing_grand"] = {
			"title": room_titles[2],
			"center": Vector3(cx_o, 0.2, door_z_o),
			"min_x": rx0_o + 2.0, "max_x": rx1_o - 2.0,
			"min_z": z_o_n + 2.0, "max_z": z_o_s - 2.0,
			"enemies": [],
		}
		extra_lights.append({"pos": Vector3(cx_o, 2.9, door_z_o), "color": torch_col, "energy": 2.6})

	elif variant == 1:
		# Layout 1: South Entry Courtyard + Two Large Northern Sanctums with South-Facing Doors!
		var corr_hw: float = 6.2
		var z_div: float = 3.2
		var z_top: float = -half_d + 5.6
		var z_mid: float = (z_top + z_div) * 0.5

		for idx_s in range(2):
			var s: float = -1.0 if idx_s == 0 else 1.0
			var wx: float = s * corr_hw
			var ox: float = s * (half_w - 0.45)
			var rx0: float = minf(wx, ox)
			var rx1: float = maxf(wx, ox)
			var cx: float = (rx0 + rx1) * 0.5
			var wing_w: float = absf(ox - wx)
			var wing_d: float = z_div - z_top
			var rid: String = "north_chamber_%d" % idx_s
			var rtitle: String = room_titles[idx_s]

			# Inner vertical wall + North wall (solid)
			walls.append({"pos": Vector3(wx, wall_h * 0.5, z_mid), "size": Vector3(WALL_THICK, wall_h, wing_d + WALL_THICK), "style": "wall", "has_collision": true})
			walls.append({"pos": Vector3(cx, wall_h * 0.5, z_top), "size": Vector3(wing_w + WALL_THICK, wall_h, WALL_THICK), "style": "wall", "has_collision": true})
			# South-facing partition wall with East-West doorway!
			_add_ew_wall_with_door(walls, z_div, rx0, rx1, cx, wall_h)

			doors.append({
				"room_id": rid,
				"title": rtitle,
				"pos": Vector3(cx, 0.0, z_div),
				"rot_y": 0.0,
				"width": DOOR_WIDTH,
				"height": DOOR_HEIGHT,
				"swing_sign": -1.0,
			})
			sub_rooms[rid] = {
				"title": rtitle,
				"center": Vector3(cx, 0.2, z_mid),
				"min_x": rx0 + 2.0, "max_x": rx1 - 2.0,
				"min_z": z_top + 2.0, "max_z": z_div - 2.0,
				"enemies": [],
			}
			extra_lights.append({"pos": Vector3(cx, 2.9, z_mid), "color": torch_col, "energy": 2.5})

		# Flanking courtyard pillars in the open South hall
		pillars.append({"pos": Vector3(-6.6, 0.0, half_d - 7.8), "size": Vector3(1.9, 4.2, 1.9)})
		pillars.append({"pos": Vector3(6.6, 0.0, half_d - 7.8), "size": Vector3(1.9, 4.2, 1.9)})

	else:
		# Layout 2: Grand Cross-Keep with Twin Symmetrical Side Guardrooms + Central Fortified Pillars
		var corr_hw: float = 7.0
		var z_top: float = -half_d + 5.6
		var z_bot: float = half_d - 6.6
		var z_mid: float = (z_top + z_bot) * 0.5

		for idx_s in range(2):
			var s: float = -1.0 if idx_s == 0 else 1.0
			var wx: float = s * corr_hw
			var ox: float = s * (half_w - 0.45)
			var rx0: float = minf(wx, ox)
			var rx1: float = maxf(wx, ox)
			var cx: float = (rx0 + rx1) * 0.5
			var wing_w: float = absf(ox - wx)
			var door_z: float = z_mid + (1.4 if (idx_s == 0) else -1.4) * mirror
			var rid: String = "keep_wing_%d" % idx_s
			var rtitle: String = room_titles[idx_s]

			_add_ns_wall_with_door(walls, wx, z_top, z_bot, door_z, wall_h)
			walls.append({"pos": Vector3(cx, wall_h * 0.5, z_top), "size": Vector3(wing_w + WALL_THICK, wall_h, WALL_THICK), "style": "wall", "has_collision": true})
			walls.append({"pos": Vector3(cx, wall_h * 0.5, z_bot), "size": Vector3(wing_w + WALL_THICK, wall_h, WALL_THICK), "style": "wall", "has_collision": true})

			doors.append({
				"room_id": rid,
				"title": rtitle,
				"pos": Vector3(wx, 0.0, door_z),
				"rot_y": PI * 0.5,
				"width": DOOR_WIDTH,
				"height": DOOR_HEIGHT,
				"swing_sign": s,
			})
			sub_rooms[rid] = {
				"title": rtitle,
				"center": Vector3(cx, 0.2, z_mid),
				"min_x": rx0 + 1.8, "max_x": rx1 - 1.8,
				"min_z": z_top + 1.8, "max_z": z_bot - 1.8,
				"enemies": [],
			}
			extra_lights.append({"pos": Vector3(cx, 2.9, z_mid), "color": torch_col, "energy": 2.6})

		pillars.append({"pos": Vector3(0.0, 0.0, -3.5), "size": Vector3(1.8, 4.2, 1.8)})
		pillars.append({"pos": Vector3(0.0, 0.0, 3.8), "size": Vector3(1.8, 4.2, 1.8)})

	for d in doors:
		avoid_pts.append(d["pos"])
	for rid in sub_rooms.keys():
		avoid_pts.append(sub_rooms[rid]["center"])

	var hall_enemies: Array = _distribute_enemies_to_hall_and_rooms(enemy_list, sub_rooms, half_w, half_d, 3.8, false)
	for he in hall_enemies:
		avoid_pts.append(he["pos"])

	var label_prefix: String = "Citadel Keep" if theme_id == "citadel" else "Fortress Keep"
	return {
		"room_size": Vector2(room_w, room_d),
		"wall_height": wall_h,
		"layout_name": "%s (%d Sealed Rooms)" % [label_prefix, sub_rooms.size()],
		"wall_rects": walls,
		"doors": doors,
		"sub_rooms": sub_rooms,
		"hall_enemies": hall_enemies,
		"pillars": pillars,
		"hazards": [],
		"extra_lights": extra_lights,
		"avoid_points": avoid_pts,
	}


static func _add_ns_wall_with_door(walls: Array, wall_x: float, z_min: float, z_max: float, door_z: float, wall_h: float) -> void:
	var half_d: float = DOOR_WIDTH * 0.5
	var n_len: float = (door_z - half_d) - z_min
	if n_len > 0.15:
		walls.append({
			"pos": Vector3(wall_x, wall_h * 0.5, z_min + n_len * 0.5),
			"size": Vector3(WALL_THICK, wall_h, n_len),
			"style": "wall",
			"has_collision": true,
		})
	var s_start: float = door_z + half_d
	var s_len: float = z_max - s_start
	if s_len > 0.15:
		walls.append({
			"pos": Vector3(wall_x, wall_h * 0.5, s_start + s_len * 0.5),
			"size": Vector3(WALL_THICK, wall_h, s_len),
			"style": "wall",
			"has_collision": true,
		})
	var head_h: float = maxf(0.4, wall_h - DOOR_HEIGHT)
	walls.append({
		"pos": Vector3(wall_x, DOOR_HEIGHT + head_h * 0.5, door_z),
		"size": Vector3(WALL_THICK, head_h, DOOR_WIDTH + 0.16),
		"style": "header",
		"has_collision": true,
	})


static func _add_ew_wall_with_door(walls: Array, wall_z: float, x_min: float, x_max: float, door_x: float, wall_h: float) -> void:
	var half_d: float = DOOR_WIDTH * 0.5
	var w_len: float = (door_x - half_d) - x_min
	if w_len > 0.15:
		walls.append({
			"pos": Vector3(x_min + w_len * 0.5, wall_h * 0.5, wall_z),
			"size": Vector3(w_len, wall_h, WALL_THICK),
			"style": "wall",
			"has_collision": true,
		})
	var e_start: float = door_x + half_d
	var e_len: float = x_max - e_start
	if e_len > 0.15:
		walls.append({
			"pos": Vector3(e_start + e_len * 0.5, wall_h * 0.5, wall_z),
			"size": Vector3(e_len, wall_h, WALL_THICK),
			"style": "wall",
			"has_collision": true,
		})
	var head_h: float = maxf(0.4, wall_h - DOOR_HEIGHT)
	walls.append({
		"pos": Vector3(door_x, DOOR_HEIGHT + head_h * 0.5, wall_z),
		"size": Vector3(DOOR_WIDTH + 0.16, head_h, WALL_THICK),
		"style": "header",
		"has_collision": true,
	})


## Splits the zone's enemies cleanly between the open main hall (spawned immediately)
## and the enclosed sub-rooms (deferred until each room's ChamberDoor is opened!).
static func _distribute_enemies_to_hall_and_rooms(
	enemy_list: Array,
	sub_rooms: Dictionary,
	_half_w: float,
	half_d: float,
	hall_half_x: float,
	is_ruins: bool
) -> Array:
	var hall_enemies: Array = []
	var room_ids: Array = sub_rooms.keys()
	if room_ids.is_empty():
		return enemy_list.duplicate(true)

	# Keep ~2 enemies patrolling the open central hall, and place the rest inside sealed rooms
	var hall_quota: int = mini(2, maxi(1, enemy_list.size() - room_ids.size()))
	if is_ruins and room_ids.size() == 1:
		hall_quota = maxi(2, enemy_list.size() - 2)

	var hall_z_slots: Array = [-half_d + 6.0, -2.0, 2.2]
	var room_cursor: int = 0
	var hall_count: int = 0

	for i in range(enemy_list.size()):
		var e_type: String = str(enemy_list[i]["type"])
		var is_spawner: bool = (e_type == "spider_nest" or e_type == "cultist_spawner")
		var e_variant: String = str(enemy_list[i].get("variant", "normal" if e_type == "spider_nest" else "base"))
		# Always put Spawners inside sealed rooms when rooms exist so they don't summon before the door opens!
		var assign_to_room: bool = is_spawner or (hall_count >= hall_quota)
		if not assign_to_room:
			var hz: float = hall_z_slots[hall_count % hall_z_slots.size()]
			var hx: float = (-1.8 if (hall_count % 2 == 0) else 1.8)
			hx = clampf(hx, -hall_half_x + 1.2, hall_half_x - 1.2)
			hall_enemies.append({"type": e_type, "variant": e_variant, "pos": Vector3(hx, 0.2, hz)})
			hall_count += 1
		else:
			var rid: String = str(room_ids[room_cursor % room_ids.size()])
			room_cursor += 1
			var r_info: Dictionary = sub_rooms[rid]
			var existing_n: int = (r_info["enemies"] as Array).size()
			var r_pos: Vector3 = _pick_point_in_subroom(r_info, existing_n, is_spawner)
			(r_info["enemies"] as Array).append({"type": e_type, "variant": e_variant, "pos": r_pos})

	# Guarantee every sealed room has at least 1 enemy so opening a door is always exciting!
	for rid in room_ids:
		var r_info: Dictionary = sub_rooms[rid]
		if (r_info["enemies"] as Array).is_empty():
			var fallback_pos: Vector3 = _pick_point_in_subroom(r_info, 0, false)
			var fallback_var: String = "ashen" if randf() < 0.5 else "frostbone"
			(r_info["enemies"] as Array).append({"type": "rusher", "variant": fallback_var, "pos": fallback_pos})

	return hall_enemies


static func _pick_point_in_subroom(r_info: Dictionary, slot_idx: int, is_nest: bool) -> Vector3:
	var c: Vector3 = r_info["center"]
	var min_x: float = float(r_info["min_x"])
	var max_x: float = float(r_info["max_x"])
	var min_z: float = float(r_info["min_z"])
	var max_z: float = float(r_info["max_z"])
	var offsets: Array = [
		Vector2(0.0, 0.0),
		Vector2(-1.4, -1.3),
		Vector2(1.4, 1.3),
		Vector2(1.4, -1.3),
		Vector2(-1.4, 1.3),
	]
	var off: Vector2 = Vector2.ZERO if is_nest else offsets[slot_idx % offsets.size()]
	var px: float = clampf(c.x + off.x, minf(min_x, max_x), maxf(min_x, max_x))
	var pz: float = clampf(c.z + off.y, minf(min_z, max_z), maxf(min_z, max_z))
	return Vector3(px, 0.0 if is_nest else 0.2, pz)


static func _build_glacier_bridge_layout(zone: Dictionary, _zone_idx: int, wall_h: float, enemy_list: Array) -> Dictionary:
	# Narrow glacial canyon with staggered ice walls forming choke corridors & a central diamond clearing
	var room_w: float = randf_range(23.0, 26.0)
	var room_d: float = randf_range(46.0, 52.0)
	var half_w: float = room_w * 0.5
	var half_d: float = room_d * 0.5
	var walls: Array = []
	var pillars: Array = []
	var avoid_pts: Array = []
	var extra_lights: Array = []
	var torch_col: Color = zone.get("torch_color", Color(0.45, 0.92, 1.0, 1.0))

	# Inward staggered glacier shelves leaving >= 6.8m navigable zig-zag lane
	for band in [
		{"z": -half_d + 11.0, "side": -1.0, "w": 6.2},
		{"z": 0.0, "side": 0.0, "w": 0.0},
		{"z": half_d - 12.0, "side": 1.0, "w": 6.2},
	]:
		var s: float = float(band["side"])
		var bz: float = float(band["z"])
		if s != 0.0:
			var bw: float = float(band["w"])
			walls.append({
				"pos": Vector3(s * (half_w - bw * 0.5 - 0.35), wall_h * 0.5, bz),
				"size": Vector3(bw, wall_h, 6.2),
				"style": "cave_rock",
				"has_collision": true,
			})
		else:
			# Diamond flanking ice pillars around the center widening
			for sx in [-4.6, 4.6]:
				pillars.append({"pos": Vector3(sx, 0.0, bz), "size": Vector3(1.8, 4.6, 1.8)})
			extra_lights.append({"pos": Vector3(0.0, 3.0, bz), "color": torch_col, "energy": 2.8})

	var placed: Array = []
	for i in range(enemy_list.size()):
		var spec: Dictionary = enemy_list[i]
		var e_type: String = str(spec["type"])
		var e_var: String = str(spec.get("variant", "normal" if e_type == "spider_nest" else "base"))
		var frac: float = float(i + 1) / float(maxi(2, enemy_list.size() + 1))
		var ez: float = lerpf(-half_d + 6.5, half_d - 10.5, frac)
		var ex: float = (-2.6 if (i % 2 == 0) else 2.6)
		var ep: Vector3 = Vector3(ex, 0.0 if e_type == "spider_nest" else 0.2, ez)
		placed.append({"type": e_type, "variant": e_var, "pos": ep})
		avoid_pts.append(ep)

	return {
		"room_size": Vector2(room_w, room_d),
		"wall_height": wall_h,
		"layout_name": "Glacial Canyon Choke",
		"wall_rects": walls,
		"doors": [],
		"sub_rooms": {},
		"hall_enemies": placed,
		"pillars": pillars,
		"hazards": (zone.get("hazards", []) as Array).duplicate(true),
		"extra_lights": extra_lights,
		"avoid_points": avoid_pts,
	}


static func _build_crucible_cross_layout(zone: Dictionary, _zone_idx: int, wall_h: float, enemy_list: Array) -> Dictionary:
	# Cross-shaped (+) / Octagonal volcanic forge arena carved by massive 4-corner basalt bulwarks
	var room_w: float = randf_range(36.0, 40.0)
	var room_d: float = randf_range(36.0, 40.0)
	var half_w: float = room_w * 0.5
	var half_d: float = room_d * 0.5
	var walls: Array = []
	var pillars: Array = []
	var avoid_pts: Array = []
	var extra_lights: Array = []
	var torch_col: Color = zone.get("torch_color", Color(1.0, 0.48, 0.16, 1.0))

	# 4 corner basalt blocks creating a dramatic cross-shaped arena
	var corner_w: float = half_w * 0.48
	var corner_d: float = half_d * 0.48
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			walls.append({
				"pos": Vector3(sx * (half_w - corner_w * 0.5 - 0.35), wall_h * 0.5, sz * (half_d - corner_d * 0.5 - 0.35)),
				"size": Vector3(corner_w, wall_h, corner_d),
				"style": "wall",
				"has_collision": true,
			})

	# Central smelter pillar ring
	for p_off in [Vector3(-4.2, 0.0, -4.2), Vector3(4.2, 0.0, -4.2), Vector3(-4.2, 0.0, 4.2), Vector3(4.2, 0.0, 4.2)]:
		pillars.append({"pos": p_off, "size": Vector3(1.9, 4.4, 1.9)})
	extra_lights.append({"pos": Vector3(0.0, 3.2, 0.0), "color": torch_col, "energy": 3.0})

	var arm_spots: Array = [
		Vector3(0.0, 0.2, -half_d + 5.8),
		Vector3(-half_w + 5.8, 0.2, 0.0),
		Vector3(half_w - 5.8, 0.2, 0.0),
		Vector3(0.0, 0.2, -3.6),
		Vector3(-3.0, 0.2, -6.4),
		Vector3(3.0, 0.2, -6.4),
	]
	var placed: Array = []
	for i in range(enemy_list.size()):
		var spec: Dictionary = enemy_list[i]
		var e_type: String = str(spec["type"])
		var e_var: String = str(spec.get("variant", "normal" if e_type == "spider_nest" else "base"))
		var base_p: Vector3 = arm_spots[i % arm_spots.size()]
		var ep: Vector3 = base_p + Vector3(randf_range(-1.4, 1.4), 0.0, randf_range(-1.2, 1.2))
		ep.y = 0.0 if e_type == "spider_nest" else 0.2
		placed.append({"type": e_type, "variant": e_var, "pos": ep})
		avoid_pts.append(ep)

	return {
		"room_size": Vector2(room_w, room_d),
		"wall_height": wall_h,
		"layout_name": "Crucible Cross Forge",
		"wall_rects": walls,
		"doors": [],
		"sub_rooms": {},
		"hall_enemies": placed,
		"pillars": pillars,
		"hazards": (zone.get("hazards", []) as Array).duplicate(true),
		"extra_lights": extra_lights,
		"avoid_points": avoid_pts,
	}


static func _build_temple_maze_layout(zone: Dictionary, _zone_idx: int, wall_h: float, enemy_list: Array) -> Dictionary:
	# Reworked Overgrown Labyrinth: completely open, doorless moss-stone temple maze!
	# Flowing open archways, staggered hedge/stone baffles, and open side shrines — ZERO doors.
	var room_w: float = randf_range(38.0, 42.0)
	var room_d: float = randf_range(38.0, 42.0)
	var half_w: float = room_w * 0.5
	var half_d: float = room_d * 0.5
	var walls: Array = []
	var pillars: Array = []
	var extra_lights: Array = []
	var avoid_pts: Array = []
	var torch_col: Color = zone.get("torch_color", Color(0.42, 0.96, 0.56, 1.0))

	# Open staggered moss-stone labyrinth walls with wide doorless passages (4.5m+ clearance)
	var flip: float = -1.0 if randf() < 0.5 else 1.0
	var baffle_specs: Array = [
		{"pos": Vector3(-7.5 * flip, wall_h * 0.5, -7.5), "size": Vector3(WALL_THICK, wall_h, 8.2)},
		{"pos": Vector3(7.5 * flip, wall_h * 0.5, 6.5), "size": Vector3(WALL_THICK, wall_h, 8.2)},
		{"pos": Vector3(9.8 * flip, wall_h * 0.5, -6.2), "size": Vector3(7.6, wall_h, WALL_THICK)},
		{"pos": Vector3(-9.8 * flip, wall_h * 0.5, 5.8), "size": Vector3(7.6, wall_h, WALL_THICK)},
	]
	for b in baffle_specs:
		walls.append({
			"pos": b["pos"],
			"size": b["size"],
			"style": "wall",
			"has_collision": true,
		})

	# Vine-draped sanctuary pillars & glowing emerald shrine lights in open alcoves
	for p_pos in [
		Vector3(0.0, 0.0, -5.2),
		Vector3(0.0, 0.0, 5.2),
		Vector3(-12.2, 0.0, 0.0),
		Vector3(12.2, 0.0, 0.0),
	]:
		pillars.append({"pos": p_pos, "size": Vector3(1.8, 4.2, 1.8)})

	for l_pos in [
		Vector3(-12.5, 2.8, -8.0),
		Vector3(12.5, 2.8, -8.0),
		Vector3(-12.5, 2.8, 8.0),
		Vector3(12.5, 2.8, 8.0),
		Vector3(0.0, 3.0, 0.0),
	]:
		extra_lights.append({"pos": l_pos, "color": torch_col, "energy": 2.7})
		avoid_pts.append(Vector3(l_pos.x, 0.0, l_pos.z))

	# Distribute all enemies openly across the doorless labyrinth corridors & shrines
	var open_spots: Array = [
		Vector3(-4.0, 0.2, -9.5),
		Vector3(4.0, 0.2, -9.5),
		Vector3(-12.5, 0.2, -4.5),
		Vector3(12.5, 0.2, -4.5),
		Vector3(-4.2, 0.2, -1.5),
		Vector3(4.2, 0.2, -1.5),
		Vector3(-12.0, 0.2, 3.5),
		Vector3(12.0, 0.2, 3.5),
		Vector3(0.0, 0.2, -11.5),
	]
	var hall_enemies: Array = []
	for i in range(enemy_list.size()):
		var spec: Dictionary = enemy_list[i]
		var e_type: String = str(spec["type"])
		var e_var: String = str(spec.get("variant", "normal" if e_type == "spider_nest" else "base"))
		var base_p: Vector3 = open_spots[i % open_spots.size()]
		var ep: Vector3 = base_p + Vector3(randf_range(-1.2, 1.2), 0.0, randf_range(-1.2, 1.2))
		ep.y = 0.0 if (e_type == "spider_nest" or e_type == "cultist_spawner") else 0.2
		hall_enemies.append({"type": e_type, "variant": e_var, "pos": ep})
		avoid_pts.append(ep)

	return {
		"room_size": Vector2(room_w, room_d),
		"wall_height": wall_h,
		"layout_name": "Open Briar Labyrinth",
		"wall_rects": walls,
		"doors": [],
		"sub_rooms": {},
		"hall_enemies": hall_enemies,
		"pillars": pillars,
		"hazards": (zone.get("hazards", []) as Array).duplicate(true),
		"extra_lights": extra_lights,
		"avoid_points": avoid_pts,
	}
