class_name CabinFurnitureBuilder
extends RefCounted
## Procedural low-poly 3D builder for Home Cabin furniture, built-in stations
## (wardrobe mannequin, quest board, Armory Weapon Forge), cabin upgrades,
## the outdoor Oakhaven Outfitter shop stall (Garrick the Carpenter), and the
## Dungeon Waygate. Uses CabinTextures triplanar maps & unique LowPolyMeshes cache keys.

const CABIN_FLOOR_Y: float = 0.30


static func _make_rect(cx: float, cz: float, w: float, d: float) -> Rect2:
	return Rect2(cx - w * 0.5, cz - d * 0.5, w, d)


static func build_furniture_item(
	parent: Node3D,
	furn_id: String,
	has_armory_wing: bool,
	banked_gold: int
) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "Furniture_%s" % furn_id
	parent.add_child(root)

	var colliders: Array = []
	var interactables: Array = []
	var animated: Dictionary = {}

	var wood_dark: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.28, 0.17, 0.10, 1.0), 0.95, 0.04, 0.84, 1.05)
	var wood_warm: StandardMaterial3D = CabinTextures.make_textured_mat("oak_planks", Color(0.46, 0.29, 0.16, 1.0), 0.95, 0.04, 0.78, 0.95)
	var cedar_mat: StandardMaterial3D = CabinTextures.make_textured_mat("oak_planks", Color(0.54, 0.34, 0.19, 1.0), 1.05, 0.04, 0.76, 0.90)
	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.94, 0.76, 0.28, 1.0), 1.6, 0.78, 0.30, 0.65)
	var iron_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.24, 0.24, 0.29, 1.0), 1.6, 0.72, 0.42, 0.75)
	var crimson_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.54, 0.13, 0.17, 1.0), 1.8, 0.02, 0.90, 0.95)
	var cream_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.90, 0.85, 0.76, 1.0), 2.0, 0.02, 0.92, 0.75)
	var leather_mat: StandardMaterial3D = CabinTextures.make_textured_mat("tufted_leather", Color(0.42, 0.21, 0.13, 1.0), 1.9, 0.06, 0.68, 1.05)
	var stone_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.42, 0.42, 0.48, 1.0), 1.4, 0.08, 0.82, 1.05)
	var parchment_mat: StandardMaterial3D = CabinTextures.make_textured_mat("parchment", Color(0.92, 0.85, 0.68, 1.0), 1.8, 0.02, 0.90, 0.65)
	var flame_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.86, 0.45, 1.0), 0.0, 0.25, Color(1.0, 0.66, 0.20, 1.0), 3.0
	)

	match furn_id:
		"furn_hearth_rug":
			var pos: Vector3 = Vector3(7.1, CABIN_FLOOR_Y, 2.2)
			root.position = pos
			LowPolyMeshes.add_detail(
				root, "RugBase",
				LowPolyMeshes.beveled_block("cf_hrug_base_v2", Vector3(3.2, 0.045, 4.2), 0.015),
				crimson_mat, Vector3(0.0, 0.022, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "RugBorder",
				LowPolyMeshes.beveled_block("cf_hrug_trim_v2", Vector3(2.80, 0.052, 3.78), 0.012),
				CabinTextures.make_textured_mat("woven_fabric", Color(0.86, 0.68, 0.26, 1.0), 2.0, 0.04, 0.88, 0.85),
				Vector3(0.0, 0.026, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "RugInner",
				LowPolyMeshes.beveled_block("cf_hrug_inner_v2", Vector3(2.44, 0.058, 3.40), 0.012),
				CabinTextures.make_textured_mat("woven_fabric", Color(0.38, 0.09, 0.14, 1.0), 2.0, 0.02, 0.92, 0.95),
				Vector3(0.0, 0.029, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "RugDiamond",
				LowPolyMeshes.beveled_block("cf_hrug_diamond_v2", Vector3(0.94, 0.064, 0.94), 0.012),
				CabinTextures.make_textured_mat("woven_fabric", Color(0.90, 0.72, 0.28, 1.0), 2.2, 0.04, 0.86, 0.85),
				Vector3(0.0, 0.032, 0.0), Vector3(0.0, 45.0, 0.0)
			)

		"furn_armchair":
			var pos: Vector3 = Vector3(7.0, CABIN_FLOOR_Y, 0.55)
			root.position = pos
			root.rotation_degrees = Vector3(0.0, 56.0, 0.0)
			LowPolyMeshes.add_detail(
				root, "Seat",
				LowPolyMeshes.beveled_block("cf_chair_seat", Vector3(1.06, 0.24, 0.98), 0.06),
				leather_mat, Vector3(0.0, 0.44, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "Cushion",
				LowPolyMeshes.beveled_block("cf_chair_cush", Vector3(0.82, 0.14, 0.78), 0.05),
				crimson_mat, Vector3(0.0, 0.58, 0.04)
			)
			LowPolyMeshes.add_detail(
				root, "Back",
				LowPolyMeshes.beveled_block("cf_chair_back", Vector3(1.06, 0.92, 0.26), 0.07),
				leather_mat, Vector3(0.0, 0.92, -0.38), Vector3(-10.0, 0.0, 0.0)
			)
			for sx in [-0.46, 0.46]:
				LowPolyMeshes.add_detail(
					root, "Arm_%s" % ("L" if sx < 0.0 else "R"),
					LowPolyMeshes.beveled_block("cf_chair_arm", Vector3(0.20, 0.34, 0.92), 0.05),
					leather_mat, Vector3(sx, 0.66, -0.02)
				)
			var leg_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_chair_leg", Vector3(0.14, 0.36, 0.14), 0.02)
			for lx in [-0.38, 0.38]:
				for lz in [-0.34, 0.34]:
					LowPolyMeshes.add_detail(root, "Leg_%s_%s" % [str(lx), str(lz)], leg_m, wood_dark, Vector3(lx, 0.18, lz))
			# Side stool with mug
			LowPolyMeshes.add_detail(
				root, "StoolTop",
				LowPolyMeshes.lathe("cf_stool_top", [Vector3(0.28, 0.0, 0.85), Vector3(0.30, 0.08, 1.04)], 7),
				wood_warm, Vector3(0.84, 0.46, 0.16)
			)
			LowPolyMeshes.add_detail(
				root, "StoolStem",
				LowPolyMeshes.lathe("cf_stool_stem", [Vector3(0.18, 0.0, 0.82), Vector3(0.09, 0.46, 1.0)], 6),
				wood_dark, Vector3(0.84, 0.0, 0.16)
			)
			LowPolyMeshes.add_detail(
				root, "TeaMug",
				LowPolyMeshes.lathe("cf_tea_mug", [Vector3(0.075, 0.0, 0.85), Vector3(0.082, 0.16, 1.04)], 7),
				cream_mat, Vector3(0.82, 0.54, 0.14)
			)
			colliders.append(_make_rect(pos.x, pos.z, 1.35, 1.25))
			interactables.append({
				"id": "furn_armchair",
				"pos": pos + Vector3(0.0, 0.8, 0.0),
				"radius": 2.6,
				"kind": "furn_armchair",
				"title": "Fireside Leather Armchair",
				"prompt": "Sit by the Hearth",
			})

		"furn_oak_table":
			var pos: Vector3 = Vector3(4.6, CABIN_FLOOR_Y, 3.6)
			root.position = pos
			LowPolyMeshes.add_detail(
				root, "TableTop",
				LowPolyMeshes.beveled_block("cf_otab_top", Vector3(1.85, 0.12, 1.15), 0.03),
				wood_warm, Vector3(0.0, 0.82, 0.0)
			)
			var tleg_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_otab_leg", Vector3(0.14, 0.78, 0.14), 0.025)
			for lx in [-0.74, 0.74]:
				for lz in [-0.42, 0.42]:
					LowPolyMeshes.add_detail(root, "TLeg_%s_%s" % [str(lx), str(lz)], tleg_m, wood_dark, Vector3(lx, 0.39, lz))
			LowPolyMeshes.add_detail(
				root, "TableRunner",
				LowPolyMeshes.beveled_block("cf_otab_runner", Vector3(1.42, 0.03, 0.42), 0.008),
				crimson_mat, Vector3(0.0, 0.89, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "Platter",
				LowPolyMeshes.lathe("cf_otab_plat", [Vector3(0.24, 0.0, 0.86), Vector3(0.28, 0.04, 1.04)], 8),
				cream_mat, Vector3(-0.34, 0.89, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "Bread",
				LowPolyMeshes.beveled_block("cf_otab_bread", Vector3(0.32, 0.16, 0.22), 0.06),
				CabinTextures.make_textured_mat("parchment", Color(0.76, 0.50, 0.22, 1.0), 2.2, 0.02, 0.90, 0.95),
				Vector3(-0.34, 0.99, 0.0), Vector3(0.0, 14.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "AleMug",
				LowPolyMeshes.lathe("cf_otab_mug", [Vector3(0.085, 0.0, 0.86), Vector3(0.092, 0.20, 1.06)], 7),
				gold_mat, Vector3(0.42, 0.89, 0.18)
			)
			LowPolyMeshes.add_detail(
				root, "CandleBase",
				LowPolyMeshes.lathe("cf_otab_cbase", [Vector3(0.11, 0.0, 0.85), Vector3(0.05, 0.14, 1.02)], 6),
				gold_mat, Vector3(0.16, 0.89, -0.14)
			)
			LowPolyMeshes.add_detail(
				root, "CandleWax",
				LowPolyMeshes.lathe("cf_otab_cwax", [Vector3(0.04, 0.0, 0.92), Vector3(0.036, 0.22, 1.02)], 6),
				cream_mat, Vector3(0.16, 1.02, -0.14)
			)
			var c_flame: MeshInstance3D = LowPolyMeshes.add_detail(
				root, "CandleFlame",
				LowPolyMeshes.crystal("cf_otab_flame", 0.045, 0.14, 4),
				flame_mat, Vector3(0.16, 1.30, -0.14)
			)
			animated["flames"] = [c_flame]
			var ch_seat_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_ochair_seat", Vector3(0.56, 0.09, 0.52), 0.02)
			var ch_back_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_ochair_back", Vector3(0.56, 0.58, 0.08), 0.02)
			var ch_leg_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_ochair_leg", Vector3(0.08, 0.46, 0.08), 0.015)
			for side_z in [-0.72, 0.72]:
				var ch_root: Node3D = Node3D.new()
				ch_root.position = Vector3(0.0, 0.0, side_z)
				ch_root.rotation_degrees = Vector3(0.0, 180.0 if side_z < 0.0 else 0.0, 0.0)
				root.add_child(ch_root)
				LowPolyMeshes.add_detail(ch_root, "Seat", ch_seat_m, wood_warm, Vector3(0.0, 0.46, 0.0))
				LowPolyMeshes.add_detail(ch_root, "Back", ch_back_m, wood_dark, Vector3(0.0, 0.78, 0.22))
				for clx in [-0.21, 0.21]:
					for clz in [-0.19, 0.19]:
						LowPolyMeshes.add_detail(ch_root, "L_%s_%s" % [str(clx), str(clz)], ch_leg_m, wood_dark, Vector3(clx, 0.23, clz))
			colliders.append(_make_rect(pos.x, pos.z, 2.0, 1.95))
			interactables.append({
				"id": "furn_oak_table",
				"pos": pos + Vector3(0.0, 0.9, 0.0),
				"radius": 2.8,
				"kind": "furn_oak_table",
				"title": "Oak Feast Table",
				"prompt": "Raise a Mug to Victory",
			})

		"furn_bookshelf":
			var pos: Vector3 = Vector3(-7.2, CABIN_FLOOR_Y, -7.75)
			root.position = pos
			LowPolyMeshes.add_detail(
				root, "CaseBack",
				LowPolyMeshes.beveled_block("cf_bk_back", Vector3(2.2, 2.65, 0.14), 0.02),
				wood_dark, Vector3(0.0, 1.32, -0.24)
			)
			for sx in [-1.05, 1.05]:
				LowPolyMeshes.add_detail(
					root, "Side_%s" % ("L" if sx < 0.0 else "R"),
					LowPolyMeshes.beveled_block("cf_bk_side", Vector3(0.14, 2.65, 0.56), 0.02),
					wood_warm, Vector3(sx, 1.32, 0.0)
				)
			var shelf_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_bk_shelf", Vector3(2.24, 0.10, 0.58), 0.02)
			var book_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_bk_book", Vector3(0.14, 0.36, 0.32), 0.02)
			var book_cols: Array = [
				Color(0.68, 0.18, 0.22, 1.0),
				Color(0.20, 0.42, 0.68, 1.0),
				Color(0.24, 0.54, 0.30, 1.0),
				Color(0.66, 0.48, 0.18, 1.0),
				Color(0.46, 0.24, 0.58, 1.0),
			]
			var book_mats: Array = []
			for bc in book_cols:
				book_mats.append(CabinTextures.make_textured_mat("tufted_leather", bc, 2.4, 0.04, 0.72, 0.75))
			for sh in range(5):
				var sy: float = 0.22 + float(sh) * 0.60
				LowPolyMeshes.add_detail(root, "Shelf_%d" % sh, shelf_m, wood_warm, Vector3(0.0, sy, 0.0))
				if sh < 4:
					for bi in range(8):
						if sh == 2 and bi == 4:
							continue
						var b_mat: StandardMaterial3D = book_mats[(sh * 3 + bi) % book_mats.size()] as StandardMaterial3D
						var h_scl: float = 0.85 + float((bi * 7 + sh) % 4) * 0.10
						LowPolyMeshes.add_detail(
							root, "Book_%d_%d" % [sh, bi], book_m, b_mat,
							Vector3(-0.78 + float(bi) * 0.22, sy + 0.05 + 0.18 * h_scl, 0.02),
							Vector3(0.0, 0.0, 4.0 if (bi == 7 and sh == 1) else 0.0),
							Vector3(1.0, h_scl, 1.0)
						)
			var orb_m: StandardMaterial3D = LowPolyMeshes.make_mat(
				Color(0.54, 0.90, 1.0, 1.0), 0.1, 0.2, Color(0.36, 0.84, 1.0, 1.0), 2.8
			)
			LowPolyMeshes.add_detail(
				root, "LoreOrb",
				LowPolyMeshes.crystal("cf_bk_orb", 0.12, 0.28, 6),
				orb_m, Vector3(0.10, 1.66, 0.05)
			)
			colliders.append(_make_rect(pos.x, pos.z, 2.35, 0.80))
			interactables.append({
				"id": "furn_bookshelf",
				"pos": pos + Vector3(0.0, 1.3, 0.35),
				"radius": 2.9,
				"kind": "furn_bookshelf",
				"title": "Scholar's Bookshelf",
				"prompt": "Read Dungeon Lore",
			})

		"furn_cozy_bed":
			var pos: Vector3 = Vector3(-8.1, CABIN_FLOOR_Y, 4.6)
			root.position = pos
			LowPolyMeshes.add_detail(
				root, "Frame",
				LowPolyMeshes.beveled_block("cf_bed_frame", Vector3(2.45, 0.36, 1.50), 0.04),
				wood_dark, Vector3(0.0, 0.26, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "Headboard",
				LowPolyMeshes.beveled_block("cf_bed_head", Vector3(0.18, 1.18, 1.56), 0.04),
				wood_warm, Vector3(-1.18, 0.62, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "Footboard",
				LowPolyMeshes.beveled_block("cf_bed_foot", Vector3(0.16, 0.64, 1.52), 0.03),
				wood_warm, Vector3(1.18, 0.38, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "Mattress",
				LowPolyMeshes.beveled_block("cf_bed_matt", Vector3(2.22, 0.24, 1.32), 0.06),
				cream_mat, Vector3(0.0, 0.50, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "Quilt",
				LowPolyMeshes.beveled_block("cf_bed_quilt", Vector3(1.52, 0.27, 1.38), 0.07),
				crimson_mat, Vector3(0.36, 0.53, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "QuiltStripe",
				LowPolyMeshes.beveled_block("cf_bed_stripe", Vector3(0.24, 0.28, 1.40), 0.02),
				CabinTextures.make_textured_mat("woven_fabric", Color(0.92, 0.74, 0.28, 1.0), 2.2, 0.04, 0.86, 0.85),
				Vector3(-0.22, 0.54, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "Pillow",
				LowPolyMeshes.beveled_block("cf_bed_pill", Vector3(0.46, 0.20, 0.96), 0.07),
				cream_mat, Vector3(-0.82, 0.66, 0.0), Vector3(0.0, 0.0, -10.0)
			)
			LowPolyMeshes.add_detail(
				root, "Nightstand",
				LowPolyMeshes.beveled_block("cf_bed_ns", Vector3(0.56, 0.54, 0.54), 0.03),
				wood_warm, Vector3(-0.96, 0.27, -1.08)
			)
			LowPolyMeshes.add_detail(
				root, "NsCandle",
				LowPolyMeshes.lathe("cf_bed_cwax", [Vector3(0.04, 0.0, 0.92), Vector3(0.035, 0.18, 1.04)], 6),
				cream_mat, Vector3(-0.96, 0.54, -1.08)
			)
			var b_flame: MeshInstance3D = LowPolyMeshes.add_detail(
				root, "NsFlame",
				LowPolyMeshes.crystal("cf_bed_flame", 0.04, 0.12, 4),
				flame_mat, Vector3(-0.96, 0.78, -1.08)
			)
			animated["flames"] = [b_flame]
			colliders.append(_make_rect(pos.x, pos.z, 2.65, 1.75))
			colliders.append(_make_rect(pos.x - 0.96, pos.z - 1.08, 0.70, 0.70))
			interactables.append({
				"id": "furn_cozy_bed",
				"pos": pos + Vector3(0.2, 0.75, 0.0),
				"radius": 2.9,
				"kind": "furn_cozy_bed",
				"title": "Adventurer's Bunk & Quilt",
				"prompt": "Rest by the Warm Quilt",
			})

		"furn_weapon_rack":
			var pos: Vector3 = Vector3(16.8, CABIN_FLOOR_Y, -3.8) if has_armory_wing else Vector3(8.6, CABIN_FLOOR_Y, -7.5)
			root.position = pos
			root.rotation_degrees = Vector3(0.0, -90.0 if has_armory_wing else 0.0, 0.0)
			LowPolyMeshes.add_detail(
				root, "Base",
				LowPolyMeshes.beveled_block("cf_wr_base", Vector3(2.15, 0.18, 0.68), 0.03),
				wood_dark, Vector3(0.0, 0.09, 0.0)
			)
			for sx in [-0.92, 0.92]:
				LowPolyMeshes.add_detail(
					root, "Post_%s" % ("L" if sx < 0.0 else "R"),
					LowPolyMeshes.beveled_block("cf_wr_post", Vector3(0.16, 1.82, 0.20), 0.025),
					wood_warm, Vector3(sx, 0.98, -0.10)
				)
			LowPolyMeshes.add_detail(
				root, "Crossbar",
				LowPolyMeshes.beveled_block("cf_wr_bar", Vector3(2.04, 0.14, 0.18), 0.02),
				wood_warm, Vector3(0.0, 1.38, -0.10)
			)
			# Carved wooden fork cradle brackets supporting all three display weapons
			var prong_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_wr_hook", Vector3(0.05, 0.07, 0.20), 0.01)
			for wx in [-0.56, 0.0, 0.56]:
				var spread: float = 0.105 if wx < -0.2 else 0.07
				LowPolyMeshes.add_detail(root, "HookL_%s" % str(wx), prong_m, wood_dark, Vector3(wx - spread, 1.38, 0.02))
				LowPolyMeshes.add_detail(root, "HookR_%s" % str(wx), prong_m, wood_dark, Vector3(wx + spread, 1.38, 0.02))

			# Display Broadsword (right-side up! Pommel -> Grip -> Guard -> Blade pointing UP)
			var steel_m: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.80, 0.84, 0.92, 1.0), 1.8, 0.82, 0.26, 0.65)
			var fuller_m: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.46, 0.50, 0.58, 1.0), 1.8, 0.78, 0.34, 0.70)
			var grip_m: StandardMaterial3D = CabinTextures.make_textured_mat("tufted_leather", Color(0.28, 0.14, 0.10, 1.0), 2.8, 0.04, 0.74, 1.0)
			var s_gem_m: StandardMaterial3D = LowPolyMeshes.make_mat(
				Color(0.42, 0.86, 1.0, 1.0), 0.12, 0.18, Color(0.28, 0.78, 1.0, 1.0), 2.2
			)
			LowPolyMeshes.add_detail(
				root, "SwordPommel",
				LowPolyMeshes.crystal("cf_wr_spommel", 0.062, 0.12, 6),
				gold_mat, Vector3(-0.56, 0.24, 0.04)
			)
			LowPolyMeshes.add_detail(
				root, "SwordGrip",
				LowPolyMeshes.lathe("cf_wr_sgrip", [Vector3(0.044, -0.14, 0.85), Vector3(0.036, 0.0, 0.96), Vector3(0.046, 0.14, 1.04)], 6),
				grip_m, Vector3(-0.56, 0.42, 0.04)
			)
			LowPolyMeshes.add_detail(
				root, "SwordGuard",
				LowPolyMeshes.beveled_block("cf_wr_sguard_v2", Vector3(0.44, 0.075, 0.10), 0.018),
				gold_mat, Vector3(-0.56, 0.575, 0.04)
			)
			var quillon_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_wr_squil", Vector3(0.11, 0.055, 0.075), 0.012)
			LowPolyMeshes.add_detail(
				root, "SwordQuillonL", quillon_m, gold_mat,
				Vector3(-0.77, 0.60, 0.04), Vector3(0.0, 0.0, -22.0)
			)
			LowPolyMeshes.add_detail(
				root, "SwordQuillonR", quillon_m, gold_mat,
				Vector3(-0.35, 0.60, 0.04), Vector3(0.0, 0.0, 22.0)
			)
			LowPolyMeshes.add_detail(
				root, "SwordGuardGem",
				LowPolyMeshes.crystal("cf_wr_sgem", 0.045, 0.09, 5),
				s_gem_m, Vector3(-0.56, 0.575, 0.095)
			)
			# +90 deg X maps sword_blade z_base (+0.62) -> y=0.60 (guard), z_tip (-0.62) -> y=1.84 (tip UP!)
			LowPolyMeshes.add_detail(
				root, "SwordBlade",
				LowPolyMeshes.sword_blade("cf_wr_sword_v2", 1.24, 0.165, 0.046, 0.23, 0.0, 1.14),
				steel_m, Vector3(-0.56, 1.22, 0.04), Vector3(90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "SwordFuller",
				LowPolyMeshes.beveled_block("cf_wr_sfuller", Vector3(0.036, 0.78, 0.050), 0.008),
				fuller_m, Vector3(-0.56, 1.03, 0.04)
			)

			# Display Double-Bit Battleaxe (flared crescent blades + socket collar + spear spike)
			LowPolyMeshes.add_detail(
				root, "AxeShaft",
				LowPolyMeshes.lathe("cf_wr_ashaft_v2", [Vector3(0.042, 0.0, 0.85), Vector3(0.046, 1.54, 1.02)], 6),
				cedar_mat, Vector3(0.0, 0.18, 0.04)
			)
			LowPolyMeshes.add_detail(
				root, "AxeButtCap",
				LowPolyMeshes.lathe("cf_wr_abutt", [Vector3(0.054, 0.0, 0.85), Vector3(0.052, 0.07, 1.02)], 6),
				iron_mat, Vector3(0.0, 0.18, 0.04)
			)
			LowPolyMeshes.add_detail(
				root, "AxeGripWrap",
				LowPolyMeshes.lathe("cf_wr_agrip", [Vector3(0.050, -0.18, 0.86), Vector3(0.050, 0.18, 1.04)], 6),
				grip_m, Vector3(0.0, 0.66, 0.04)
			)
			LowPolyMeshes.add_detail(
				root, "AxeCollar",
				LowPolyMeshes.beveled_block("cf_wr_acollar", Vector3(0.14, 0.26, 0.14), 0.025),
				iron_mat, Vector3(0.0, 1.52, 0.04)
			)
			LowPolyMeshes.add_detail(
				root, "AxeSpike",
				LowPolyMeshes.crystal("cf_wr_aspike", 0.055, 0.24, 4),
				steel_m, Vector3(0.0, 1.80, 0.04)
			)
			var axe_blade_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_wr_ahead_v2", Vector3(0.44, 0.34, 0.07), 0.018, Vector2(1.24, 1.0), Vector2(0.42, 0.85))
			var axe_edge_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_wr_aedge", Vector3(0.045, 0.54, 0.040), 0.010)
			LowPolyMeshes.add_detail(
				root, "AxeHeadL", axe_blade_m, iron_mat,
				Vector3(-0.21, 1.52, 0.04), Vector3(0.0, 0.0, 90.0)
			)
			LowPolyMeshes.add_detail(root, "AxeEdgeL", axe_edge_m, steel_m, Vector3(-0.38, 1.52, 0.04))
			LowPolyMeshes.add_detail(
				root, "AxeHeadR", axe_blade_m, iron_mat,
				Vector3(0.21, 1.52, 0.04), Vector3(0.0, 0.0, -90.0)
			)
			LowPolyMeshes.add_detail(root, "AxeEdgeR", axe_edge_m, steel_m, Vector3(0.38, 1.52, 0.04))

			# Display Spellstaff (gilded ferrule rings, brazier cup, 4 gold prongs cradling orb)
			var gem_m: StandardMaterial3D = LowPolyMeshes.make_mat(
				Color(0.84, 0.42, 1.0, 1.0), 0.15, 0.22, Color(0.76, 0.30, 1.0, 1.0), 2.8
			)
			LowPolyMeshes.add_detail(
				root, "StaffShaft",
				LowPolyMeshes.lathe("cf_wr_sshaft_v2", [Vector3(0.042, 0.0, 0.85), Vector3(0.046, 1.64, 1.02)], 6),
				wood_dark, Vector3(0.56, 0.18, 0.04)
			)
			for fy in [0.24, 1.70]:
				LowPolyMeshes.add_detail(
					root, "StaffRing_%s" % str(fy),
					LowPolyMeshes.lathe("cf_wr_sring", [Vector3(0.056, -0.03, 0.88), Vector3(0.056, 0.03, 1.06)], 6),
					gold_mat, Vector3(0.56, fy, 0.04)
				)
			LowPolyMeshes.add_detail(
				root, "StaffCup",
				LowPolyMeshes.lathe("cf_wr_scup", [Vector3(0.055, 0.0, 0.86), Vector3(0.14, 0.10, 1.06)], 6),
				gold_mat, Vector3(0.56, 1.75, 0.04)
			)
			var sprong_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_wr_sprong", Vector3(0.034, 0.26, 0.034), 0.008, Vector2(0.55, 0.55), Vector2(1.0, 1.0))
			for ci in range(4):
				var ang: float = float(ci) * (PI * 0.5) + PI * 0.25
				var px: float = 0.56 + cos(ang) * 0.125
				var pz: float = 0.04 + sin(ang) * 0.125
				LowPolyMeshes.add_detail(
					root, "StaffProng_%d" % ci, sprong_m, gold_mat,
					Vector3(px, 1.92, pz),
					Vector3(sin(ang) * -22.0, 0.0, cos(ang) * 22.0)
				)
			LowPolyMeshes.add_detail(
				root, "StaffOrb",
				LowPolyMeshes.crystal("cf_wr_sorb", 0.135, 0.30, 6),
				gem_m, Vector3(0.56, 1.98, 0.04)
			)

			if has_armory_wing:
				colliders.append(_make_rect(pos.x, pos.z, 0.85, 2.25))
			else:
				colliders.append(_make_rect(pos.x, pos.z, 2.25, 0.85))
			interactables.append({
				"id": "furn_weapon_rack",
				"pos": pos + Vector3(0.0, 1.1, 0.0),
				"radius": 2.9,
				"kind": "furn_weapon_rack",
				"title": "Hero's Weapon Rack",
				"prompt": "Inspect Display Arms",
			})

		"furn_alchemy_table":
			var pos: Vector3 = Vector3(-4.0, CABIN_FLOOR_Y, -7.65)
			root.position = pos
			LowPolyMeshes.add_detail(
				root, "BenchTop",
				LowPolyMeshes.beveled_block("cf_alch_top", Vector3(1.80, 0.12, 0.86), 0.03),
				wood_warm, Vector3(0.0, 0.88, 0.0)
			)
			var aleg_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_alch_leg", Vector3(0.14, 0.84, 0.14), 0.02)
			for lx in [-0.74, 0.74]:
				for lz in [-0.30, 0.30]:
					LowPolyMeshes.add_detail(root, "ALeg_%s_%s" % [str(lx), str(lz)], aleg_m, wood_dark, Vector3(lx, 0.42, lz))
			var flask_cols: Array = [
				Color(0.96, 0.24, 0.34, 1.0),
				Color(0.26, 0.86, 0.98, 1.0),
				Color(0.42, 0.96, 0.38, 1.0),
			]
			var flask_m: ArrayMesh = LowPolyMeshes.lathe("cf_alch_flask", [
				Vector3(0.08, 0.0, 0.82),
				Vector3(0.14, 0.12, 1.02),
				Vector3(0.06, 0.26, 1.08),
				Vector3(0.065, 0.34, 1.04),
			], 7)
			var orb_nodes: Array = []
			for fi in range(3):
				var fc: Color = flask_cols[fi]
				var fm: StandardMaterial3D = LowPolyMeshes.make_mat(fc, 0.10, 0.20, fc, 2.2)
				var fmi: MeshInstance3D = LowPolyMeshes.add_detail(
					root, "Flask_%d" % fi, flask_m, fm,
					Vector3(-0.52 + float(fi) * 0.34, 0.94, -0.08 + float(fi % 2) * 0.16)
				)
				orb_nodes.append(fmi)
			LowPolyMeshes.add_detail(
				root, "Mortar",
				LowPolyMeshes.lathe("cf_alch_mortar", [Vector3(0.11, 0.0, 0.82), Vector3(0.16, 0.18, 1.02)], 7),
				stone_mat, Vector3(0.52, 0.94, 0.12)
			)
			LowPolyMeshes.add_detail(
				root, "Scroll",
				LowPolyMeshes.beveled_block("cf_alch_scroll", Vector3(0.44, 0.03, 0.30), 0.008),
				parchment_mat, Vector3(0.46, 0.955, -0.18), Vector3(0.0, -16.0, 0.0)
			)
			animated["potions"] = orb_nodes
			colliders.append(_make_rect(pos.x, pos.z, 1.95, 1.02))
			interactables.append({
				"id": "furn_alchemy_table",
				"pos": pos + Vector3(0.0, 1.0, 0.0),
				"radius": 2.7,
				"kind": "furn_alchemy_table",
				"title": "Alchemist's Brewing Bench",
				"prompt": "Swirl Arcane Tonics",
			})

		"furn_treasure_chest":
			var pos: Vector3 = Vector3(-13.8, CABIN_FLOOR_Y, -4.6)
			root.position = pos
			LowPolyMeshes.add_detail(
				root, "ChestBody",
				LowPolyMeshes.beveled_block("cf_tr_body", Vector3(1.24, 0.64, 0.78), 0.04),
				wood_dark, Vector3(0.0, 0.32, 0.0)
			)
			for bx in [-0.44, 0.44]:
				LowPolyMeshes.add_detail(
					root, "Band_%s" % str(bx),
					LowPolyMeshes.beveled_block("cf_tr_band", Vector3(0.10, 0.67, 0.82), 0.015),
					iron_mat, Vector3(bx, 0.33, 0.0)
				)
			LowPolyMeshes.add_detail(
				root, "Clasp",
				LowPolyMeshes.beveled_block("cf_tr_clasp", Vector3(0.20, 0.22, 0.08), 0.02),
				gold_mat, Vector3(0.0, 0.56, 0.40)
			)
			var gold_scale: float = clampf(0.42 + float(banked_gold) / 1500.0, 0.42, 1.08)
			LowPolyMeshes.add_detail(
				root, "CoinMound",
				LowPolyMeshes.lathe("cf_tr_coins", [Vector3(0.50, 0.0, 0.86), Vector3(0.32, 0.20, 1.08), Vector3(0.0, 0.30, 1.12)], 8, 1.05, 0.68),
				gold_mat, Vector3(0.0, 0.52, 0.0), Vector3.ZERO, Vector3(1.0, gold_scale, 1.0)
			)
			var lid_pivot: Node3D = Node3D.new()
			lid_pivot.name = "ChestLidPivot"
			lid_pivot.position = Vector3(0.0, 0.64, -0.39)
			root.add_child(lid_pivot)
			LowPolyMeshes.add_detail(
				lid_pivot, "ChestLid",
				LowPolyMeshes.chest_lid("cf_tr_lid", 1.28, 0.38, 0.82),
				wood_warm, Vector3(0.0, 0.0, 0.39)
			)
			LowPolyMeshes.add_detail(
				lid_pivot, "LidTrim",
				LowPolyMeshes.beveled_block("cf_tr_ltrim", Vector3(1.30, 0.08, 0.84), 0.015),
				gold_mat, Vector3(0.0, 0.02, 0.39)
			)
			animated["chest_lid"] = lid_pivot
			colliders.append(_make_rect(pos.x, pos.z, 1.40, 0.96))
			interactables.append({
				"id": "furn_treasure_chest",
				"pos": pos + Vector3(0.0, 0.8, 0.0),
				"radius": 2.7,
				"kind": "furn_treasure_chest",
				"title": "Treasury Display Chest",
				"prompt": "Open / Close Hoard Chest",
			})

		"furn_porch_bench":
			var pos: Vector3 = Vector3(-4.4, CABIN_FLOOR_Y, 7.65)
			root.position = pos
			LowPolyMeshes.add_detail(
				root, "BenchSeat",
				LowPolyMeshes.beveled_block("cf_pb_seat", Vector3(1.68, 0.10, 0.54), 0.025),
				cedar_mat, Vector3(0.0, 0.44, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "BenchBack",
				LowPolyMeshes.beveled_block("cf_pb_back", Vector3(1.68, 0.48, 0.09), 0.02),
				cedar_mat, Vector3(0.0, 0.78, -0.22), Vector3(-12.0, 0.0, 0.0)
			)
			for bx in [-0.70, 0.70]:
				LowPolyMeshes.add_detail(
					root, "Leg_%s" % str(bx),
					LowPolyMeshes.beveled_block("cf_pb_leg", Vector3(0.12, 0.44, 0.48), 0.02),
					wood_dark, Vector3(bx, 0.22, 0.0)
				)
			LowPolyMeshes.add_detail(
				root, "Barrel",
				LowPolyMeshes.lathe("cf_pb_barrel", [
					Vector3(0.26, 0.0, 0.80),
					Vector3(0.32, 0.34, 1.02),
					Vector3(0.26, 0.68, 0.92),
				], 8),
				wood_warm, Vector3(1.22, 0.0, -0.08)
			)
			for hy in [0.16, 0.52]:
				LowPolyMeshes.add_detail(
					root, "Hoop_%s" % str(hy),
					LowPolyMeshes.lathe("cf_pb_hoop", [Vector3(0.315, -0.03, 0.88), Vector3(0.315, 0.03, 1.04)], 8),
					iron_mat, Vector3(1.22, hy, -0.08)
				)
			colliders.append(_make_rect(pos.x + 0.18, pos.z, 2.35, 0.85))
			interactables.append({
				"id": "furn_porch_bench",
				"pos": pos + Vector3(0.0, 0.75, 0.0),
				"radius": 2.8,
				"kind": "furn_porch_bench",
				"title": "Porch Rocking Bench & Barrel",
				"prompt": "Enjoy the Evening Air",
			})

		"furn_bard_lute":
			var pos: Vector3 = Vector3(9.0, CABIN_FLOOR_Y, 5.55)
			root.position = pos
			root.rotation_degrees = Vector3(0.0, -42.0, 0.0)
			LowPolyMeshes.add_detail(
				root, "StandBase",
				LowPolyMeshes.lathe("cf_lute_sbase", [Vector3(0.34, 0.0, 0.84), Vector3(0.18, 0.10, 1.02)], 6),
				wood_dark, Vector3(0.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "StandPost",
				LowPolyMeshes.beveled_block("cf_lute_spost", Vector3(0.08, 0.72, 0.08), 0.015),
				wood_dark, Vector3(0.0, 0.42, -0.10)
			)
			var lute_pivot: Node3D = Node3D.new()
			lute_pivot.name = "LutePivot"
			lute_pivot.position = Vector3(0.0, 0.56, 0.04)
			lute_pivot.rotation_degrees = Vector3(-16.0, 0.0, 0.0)
			root.add_child(lute_pivot)
			LowPolyMeshes.add_detail(
				lute_pivot, "LuteBody",
				LowPolyMeshes.lathe("cf_lute_body", [
					Vector3(0.08, -0.34, 0.82),
					Vector3(0.28, -0.12, 1.02),
					Vector3(0.24, 0.16, 1.06),
					Vector3(0.09, 0.30, 0.96),
				], 8, 1.0, 0.62),
				cedar_mat, Vector3.ZERO
			)
			LowPolyMeshes.add_detail(
				lute_pivot, "SoundHole",
				LowPolyMeshes.lathe("cf_lute_hole", [Vector3(0.075, -0.01, 0.9), Vector3(0.075, 0.01, 1.0)], 7),
				wood_dark, Vector3(0.0, 0.0, 0.16), Vector3(90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				lute_pivot, "LuteNeck",
				LowPolyMeshes.beveled_block("cf_lute_neck", Vector3(0.08, 0.68, 0.05), 0.01),
				wood_dark, Vector3(0.0, 0.60, 0.04)
			)
			LowPolyMeshes.add_detail(
				lute_pivot, "PegHead",
				LowPolyMeshes.beveled_block("cf_lute_head", Vector3(0.11, 0.18, 0.06), 0.01),
				gold_mat, Vector3(0.0, 0.96, -0.02), Vector3(-28.0, 0.0, 0.0)
			)
			animated["lute"] = lute_pivot
			colliders.append(_make_rect(pos.x, pos.z, 0.82, 0.82))
			interactables.append({
				"id": "furn_bard_lute",
				"pos": pos + Vector3(0.0, 0.85, 0.0),
				"radius": 2.6,
				"kind": "furn_bard_lute",
				"title": "Bard's Lute",
				"prompt": "Strum a Tavern Chord",
			})

	return {
		"root": root,
		"colliders": colliders,
		"interactables": interactables,
		"animated": animated,
	}


static func build_wardrobe_stand(parent: Node3D, pos: Vector3) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "WardrobeStand"
	root.position = pos
	root.rotation_degrees = Vector3(0.0, -32.0, 0.0)
	parent.add_child(root)

	var cape_def: Dictionary = GameState.get_cape_cosmetic()
	var aura_def: Dictionary = GameState.get_aura_cosmetic()
	var cape_col: Color = cape_def.get("cape_color", Color(0.62, 0.14, 0.18, 1.0))
	var crest_col: Color = cape_def.get("crest_color", Color(0.75, 0.18, 0.22, 1.0))
	var tunic_col: Color = cape_def.get("tunic_color", Color(0.20, 0.40, 0.72, 1.0))
	var visor_col: Color = aura_def.get("visor_color", Color(1.0, 0.90, 0.50, 1.0))

	var wood_mat: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.34, 0.21, 0.12, 1.0), 1.0, 0.04, 0.82, 1.0)
	var steel_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.68, 0.72, 0.82, 1.0), 1.8, 0.78, 0.28, 0.70)
	var tunic_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", tunic_col, 2.2, 0.04, 0.84, 0.90)
	var cape_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", cape_col, 2.2, 0.04, 0.86, 0.95)
	var crest_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", crest_col, 2.4, 0.08, 0.76, 0.85)
	var visor_mat: StandardMaterial3D = LowPolyMeshes.make_mat(visor_col, 0.0, 0.25, visor_col, 2.2)

	LowPolyMeshes.add_detail(
		root, "Base",
		LowPolyMeshes.lathe("cf_wd_base", [Vector3(0.46, 0.0, 0.82), Vector3(0.38, 0.14, 1.02)], 7),
		wood_mat, Vector3.ZERO
	)
	LowPolyMeshes.add_detail(
		root, "StandPole",
		LowPolyMeshes.lathe("cf_wd_pole", [Vector3(0.06, 0.14, 0.84), Vector3(0.05, 1.68, 1.0)], 6),
		wood_mat, Vector3.ZERO
	)
	LowPolyMeshes.add_detail(
		root, "Tunic",
		LowPolyMeshes.beveled_block("cf_wd_tunic", Vector3(0.60, 0.68, 0.36), 0.06, Vector2(1.06, 1.0), Vector2(0.86, 0.90)),
		tunic_mat, Vector3(0.0, 1.18, 0.0)
	)
	LowPolyMeshes.add_detail(
		root, "Cape",
		LowPolyMeshes.cape("cf_wd_cape", 0.52, 0.74, 0.94, 0.05, 0.08, 0.08),
		cape_mat, Vector3(0.0, 1.04, 0.24)
	)
	for sx in [-0.38, 0.38]:
		LowPolyMeshes.add_detail(
			root, "Pauldron_%s" % ("L" if sx < 0.0 else "R"),
			LowPolyMeshes.pauldron("cf_wd_paul", 0.26, 0.20, 0.32, 0.05),
			steel_mat, Vector3(sx, 1.46, 0.0), Vector3(0.0, 180.0 if sx > 0.0 else 0.0, 12.0 if sx < 0.0 else -12.0)
		)
	LowPolyMeshes.add_detail(
		root, "Helm",
		LowPolyMeshes.beveled_block("cf_wd_helm", Vector3(0.38, 0.42, 0.40), 0.09),
		steel_mat, Vector3(0.0, 1.78, 0.0)
	)
	LowPolyMeshes.add_detail(
		root, "Crest",
		LowPolyMeshes.beveled_block("cf_wd_crest", Vector3(0.08, 0.20, 0.42), 0.02),
		crest_mat, Vector3(0.0, 2.02, 0.04)
	)
	LowPolyMeshes.add_detail(
		root, "Visor",
		LowPolyMeshes.beveled_block("cf_wd_visor", Vector3(0.28, 0.07, 0.08), 0.01),
		visor_mat, Vector3(0.0, 1.78, -0.20)
	)

	var lbl: Label3D = Label3D.new()
	lbl.position = Vector3(0.0, 2.38, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 22
	lbl.outline_size = 5
	lbl.text = "WARDROBE\n[E] Cosmetics"
	lbl.modulate = Color(0.86, 0.72, 1.0, 0.96)
	root.add_child(lbl)

	return {
		"root": root,
		"colliders": [_make_rect(pos.x, pos.z, 0.96, 0.96)],
		"interactables": [{
			"id": "wardrobe_stand",
			"pos": pos + Vector3(0.0, 1.25, 0.0),
			"radius": 2.9,
			"kind": "cosmetics",
			"title": "Hero Wardrobe Stand",
			"prompt": "Open Cosmetics Wardrobe",
		}],
	}


static func build_quest_board(parent: Node3D, pos: Vector3) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "QuestBoard"
	root.position = pos
	root.rotation_degrees = Vector3(0.0, -24.0, 0.0)
	parent.add_child(root)

	var wood_dark: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.26, 0.16, 0.10, 1.0), 1.0, 0.04, 0.85, 1.0)
	var wood_warm: StandardMaterial3D = CabinTextures.make_textured_mat("oak_planks", Color(0.44, 0.28, 0.16, 1.0), 1.0, 0.04, 0.80, 0.95)
	var parchment: StandardMaterial3D = CabinTextures.make_textured_mat("parchment", Color(0.92, 0.84, 0.66, 1.0), 1.8, 0.02, 0.90, 0.65)
	var pin_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.95, 0.28, 0.24, 1.0), 0.2, 0.4)

	for sx in [-0.62, 0.62]:
		LowPolyMeshes.add_detail(
			root, "Post_%s" % ("L" if sx < 0.0 else "R"),
			LowPolyMeshes.beveled_block("cf_qb_post", Vector3(0.14, 2.05, 0.14), 0.02),
			wood_dark, Vector3(sx, 1.02, 0.0)
		)
	LowPolyMeshes.add_detail(
		root, "Board",
		LowPolyMeshes.beveled_block("cf_qb_board", Vector3(1.28, 0.98, 0.12), 0.025),
		wood_warm, Vector3(0.0, 1.48, 0.0)
	)
	LowPolyMeshes.add_detail(
		root, "Roof",
		LowPolyMeshes.beveled_block("cf_qb_roof", Vector3(1.52, 0.14, 0.48), 0.025),
		CabinTextures.make_textured_mat("roof_shingles", Color(0.24, 0.15, 0.12, 1.0), 1.4, 0.04, 0.86, 1.1),
		Vector3(0.0, 2.06, 0.04), Vector3(14.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		root, "MapSheet",
		LowPolyMeshes.beveled_block("cf_qb_map", Vector3(0.56, 0.62, 0.03), 0.006),
		parchment, Vector3(-0.22, 1.48, -0.07), Vector3(0.0, 0.0, -4.0)
	)
	LowPolyMeshes.add_detail(
		root, "NoticeSlip",
		LowPolyMeshes.beveled_block("cf_qb_slip", Vector3(0.38, 0.44, 0.03), 0.006),
		parchment, Vector3(0.30, 1.54, -0.07), Vector3(0.0, 0.0, 6.0)
	)
	LowPolyMeshes.add_detail(
		root, "Pin1",
		LowPolyMeshes.crystal("cf_qb_pin", 0.035, 0.08, 4),
		pin_mat, Vector3(-0.22, 1.72, -0.09)
	)
	LowPolyMeshes.add_detail(
		root, "Pin2",
		LowPolyMeshes.crystal("cf_qb_pin", 0.035, 0.08, 4),
		pin_mat, Vector3(0.30, 1.70, -0.09)
	)

	var lbl: Label3D = Label3D.new()
	lbl.position = Vector3(0.0, 2.42, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 22
	lbl.outline_size = 5
	lbl.text = "QUEST BOARD\n[E] Enter Dungeon"
	lbl.modulate = Color(1.0, 0.88, 0.48, 0.96)
	root.add_child(lbl)

	return {
		"root": root,
		"colliders": [_make_rect(pos.x, pos.z, 1.45, 0.60)],
		"interactables": [{
			"id": "quest_board",
			"pos": pos + Vector3(0.0, 1.35, 0.0),
			"radius": 2.9,
			"kind": "quest_board",
			"title": "Adventure Quest Board",
			"prompt": "Select Dungeon & Depart",
		}],
	}


static func build_armory_forge(parent: Node3D, pos: Vector3) -> Dictionary:
	## Authentic Blacksmith's Horned Anvil, oak stump, glowing steel billet, hammer,
	## tongs, and shimmering water quenching barrel.
	var root: Node3D = Node3D.new()
	root.name = "ArmoryWeaponForge"
	root.position = pos
	parent.add_child(root)

	var stump_mat: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.28, 0.17, 0.10, 1.0), 1.0, 0.04, 0.86, 1.2)
	var wood_warm: StandardMaterial3D = CabinTextures.make_textured_mat("oak_planks", Color(0.42, 0.25, 0.14, 1.0), 1.0, 0.04, 0.80, 1.0)
	var iron_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.20, 0.20, 0.24, 1.0), 1.8, 0.80, 0.36, 0.85)
	var steel_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.68, 0.72, 0.78, 1.0), 1.8, 0.82, 0.28, 0.65)
	var hot_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.56, 0.14, 1.0), 0.35, 0.25, Color(1.0, 0.42, 0.08, 1.0), 2.8
	)
	var water_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.20, 0.62, 0.82, 0.78), 0.08, 0.14, Color(0.14, 0.46, 0.68, 1.0), 0.55, true
	)

	# Heavy iron-hooped oak tree stump
	LowPolyMeshes.add_detail(
		root, "AnvilStump",
		LowPolyMeshes.lathe("cf_fg_stump", [Vector3(0.56, 0.0, 0.78), Vector3(0.52, 0.64, 1.02)], 8),
		stump_mat, Vector3(0.0, 0.0, 0.0)
	)
	for hy in [0.14, 0.52]:
		LowPolyMeshes.add_detail(
			root, "StumpHoop_%s" % str(hy),
			LowPolyMeshes.lathe("cf_fg_shoop", [Vector3(0.545, -0.04, 0.88), Vector3(0.545, 0.04, 1.06)], 8),
			iron_mat, Vector3(0.0, hy, 0.0)
		)

	# Sculpted horned forged-iron Blacksmith Anvil
	LowPolyMeshes.add_detail(
		root, "AnvilFoot",
		LowPolyMeshes.beveled_block("cf_fg_afoot", Vector3(0.84, 0.16, 0.54), 0.03),
		iron_mat, Vector3(0.0, 0.72, 0.0)
	)
	LowPolyMeshes.add_detail(
		root, "AnvilWaist",
		LowPolyMeshes.beveled_block("cf_fg_awaist", Vector3(0.52, 0.24, 0.34), 0.03, Vector2(0.86, 0.86), Vector2(1.12, 1.12)),
		iron_mat, Vector3(0.0, 0.90, 0.0)
	)
	LowPolyMeshes.add_detail(
		root, "AnvilFace",
		LowPolyMeshes.beveled_block("cf_fg_aface", Vector3(0.98, 0.22, 0.44), 0.03),
		steel_mat, Vector3(-0.04, 1.10, 0.0)
	)
	LowPolyMeshes.add_detail(
		root, "AnvilHorn",
		LowPolyMeshes.lathe("cf_fg_ahorn", [Vector3(0.16, 0.0, 0.85), Vector3(0.09, 0.26, 0.98), Vector3(0.01, 0.50, 1.06)], 6),
		iron_mat, Vector3(0.42, 1.10, 0.0), Vector3(0.0, 0.0, -90.0)
	)
	# Glowing orange-hot heated steel billet resting on the anvil face
	LowPolyMeshes.add_detail(
		root, "HotBillet",
		LowPolyMeshes.beveled_block("cf_fg_billet", Vector3(0.46, 0.07, 0.12), 0.015),
		hot_mat, Vector3(-0.06, 1.24, 0.0), Vector3(0.0, 18.0, 0.0)
	)
	# Blacksmith Hammer resting against anvil edge
	LowPolyMeshes.add_detail(
		root, "HammerHandle",
		LowPolyMeshes.lathe("cf_fg_hhandle", [Vector3(0.03, -0.24, 0.86), Vector3(0.034, 0.24, 1.0)], 6),
		wood_warm, Vector3(-0.34, 1.25, 0.12), Vector3(14.0, 26.0, 76.0)
	)
	LowPolyMeshes.add_detail(
		root, "HammerHead",
		LowPolyMeshes.beveled_block("cf_fg_hhead", Vector3(0.14, 0.24, 0.12), 0.02),
		iron_mat, Vector3(-0.18, 1.28, 0.16), Vector3(0.0, 26.0, 0.0)
	)
	# Wooden iron-hooped Quenching Water Barrel beside the anvil stump
	LowPolyMeshes.add_detail(
		root, "QuenchBarrel",
		LowPolyMeshes.lathe("cf_fg_qbar", [Vector3(0.32, 0.0, 0.80), Vector3(0.38, 0.42, 1.0), Vector3(0.35, 0.82, 0.94)], 8),
		wood_warm, Vector3(-1.05, 0.0, 0.42)
	)
	for qy in [0.18, 0.66]:
		LowPolyMeshes.add_detail(
			root, "QuenchHoop_%s" % str(qy),
			LowPolyMeshes.lathe("cf_fg_qhoop", [Vector3(0.375, -0.03, 0.88), Vector3(0.375, 0.03, 1.04)], 8),
			iron_mat, Vector3(-1.05, qy, 0.42)
		)
	LowPolyMeshes.add_detail(
		root, "QuenchWater",
		LowPolyMeshes.lathe("cf_fg_qwater", [Vector3(0.31, -0.02, 0.92), Vector3(0.31, 0.02, 1.04)], 8),
		water_mat, Vector3(-1.05, 0.78, 0.42)
	)

	var lbl: Label3D = Label3D.new()
	lbl.position = Vector3(0.0, 2.08, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 24
	lbl.outline_size = 6
	lbl.text = "WEAPONS FORGE ANVIL\n[E] Break Down & Forge Weapons"
	lbl.modulate = Color(1.0, 0.72, 0.34, 1.0)
	root.add_child(lbl)

	return {
		"root": root,
		"colliders": [
			_make_rect(pos.x, pos.z, 1.48, 1.24),
			_make_rect(pos.x - 1.05, pos.z + 0.42, 0.86, 0.86),
		],
		"interactables": [{
			"id": "armory_forge",
			"pos": pos + Vector3(0.0, 1.25, 0.0),
			"radius": 3.4,
			"kind": "armory_forge",
			"title": "Blacksmith Weapons Forge",
			"prompt": "Break Down Gear & Forge Weapons",
		}],
	}


static func build_forge_furnace_and_benches(parent: Node3D) -> Dictionary:
	## Roaring stone smelting furnace, bellows, chimney smoke, ingot/essence workbench,
	## and rotating-style stone grindstone inside the East Weapons Forge Wing.
	var root: Node3D = Node3D.new()
	root.name = "ForgeFurnaceAndBenches"
	parent.add_child(root)

	var stone_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.26, 0.24, 0.27, 1.0), 0.56, 0.08, 0.90, 1.45)
	var wood_dark: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.26, 0.16, 0.10, 1.0), 0.95, 0.04, 0.86, 1.15)
	var leather_mat: StandardMaterial3D = CabinTextures.make_textured_mat("tufted_leather", Color(0.38, 0.20, 0.12, 1.0), 1.8, 0.06, 0.72, 1.05)
	var iron_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.20, 0.20, 0.24, 1.0), 1.8, 0.80, 0.38, 0.85)
	var ingot_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.76, 0.80, 0.88, 1.0), 1.8, 0.84, 0.28, 0.65)
	var coal_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.38, 0.08, 1.0), 0.0, 0.4, Color(1.0, 0.44, 0.08, 1.0), 3.6
	)
	var ess_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.78, 0.42, 1.0, 1.0), 0.15, 0.18, Color(0.72, 0.30, 1.0, 1.0), 2.8
	)

	# 1. Roaring Smelting Furnace against Forge North Wall (x = 14.2, z = -6.75)
	var fn_root: Node3D = Node3D.new()
	fn_root.name = "SmeltingFurnace"
	fn_root.position = Vector3(14.2, CABIN_FLOOR_Y, -6.75)
	root.add_child(fn_root)

	LowPolyMeshes.add_detail(fn_root, "FurnaceBase", LowPolyMeshes.beveled_block("cf_fn_base", Vector3(2.9, 1.0, 1.35), 0.06), stone_mat, Vector3(0.0, 0.50, 0.0))
	for sx in [-1.1, 1.1]:
		LowPolyMeshes.add_detail(fn_root, "FurnacePier_%s" % str(sx), LowPolyMeshes.beveled_block("cf_fn_pier", Vector3(0.68, 1.45, 1.15), 0.06), stone_mat, Vector3(sx, 1.65, -0.05))
	LowPolyMeshes.add_detail(fn_root, "FurnaceHood", LowPolyMeshes.beveled_block("cf_fn_hood", Vector3(3.0, 0.72, 1.32), 0.07, Vector2(0.55, 0.72), Vector2(1.04, 1.04)), stone_mat, Vector3(0.0, 2.70, -0.04))
	LowPolyMeshes.add_detail(fn_root, "FurnaceFlue", LowPolyMeshes.beveled_block("cf_fn_flue", Vector3(1.25, 3.6, 0.95), 0.06), stone_mat, Vector3(0.0, 4.75, -0.18))
	LowPolyMeshes.add_detail(fn_root, "MoltenBed", LowPolyMeshes.lathe("cf_fn_coals", [Vector3(0.68, 0.0, 0.85), Vector3(0.45, 0.22, 1.08)], 7, 1.15, 0.75), coal_mat, Vector3(0.0, 0.98, 0.08))
	LowPolyMeshes.add_detail(fn_root, "HeatBar", LowPolyMeshes.beveled_block("cf_fn_hbar", Vector3(0.10, 0.08, 1.15), 0.015), coal_mat, Vector3(-0.18, 1.14, 0.42), Vector3(-16.0, 12.0, 0.0))

	var forge_fire: Node3D = ElementalVFX.attach_element_vfx(fn_root, "fire", 0.42, false, "ForgeFurnaceFireVFX")
	if forge_fire:
		forge_fire.position = Vector3(0.0, 1.18, 0.08)

	# Exterior furnace chimney smoke
	var smoke: CPUParticles3D = CPUParticles3D.new()
	smoke.name = "ForgeChimneySmoke"
	smoke.position = Vector3(0.0, 6.6, -0.18)
	smoke.amount = 8 if GameState.is_mobile_platform() else 16
	smoke.lifetime = 3.4
	smoke.preprocess = 1.2
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.direction = Vector3(0.14, 1.0, -0.12)
	smoke.spread = 18.0
	smoke.gravity = Vector3(0.10, 0.35, 0.0)
	smoke.initial_velocity_min = 0.65
	smoke.initial_velocity_max = 1.2
	var s_mesh: BoxMesh = BoxMesh.new()
	s_mesh.size = Vector3(0.40, 0.40, 0.40)
	var s_mat: StandardMaterial3D = StandardMaterial3D.new()
	s_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	s_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	s_mat.albedo_color = Color(0.44, 0.44, 0.48, 0.40)
	s_mesh.material = s_mat
	smoke.mesh = s_mesh
	fn_root.add_child(smoke)

	# Blacksmith Bellows on wooden trestle beside the furnace (x = 12.05, z = -6.55)
	var bel_root: Node3D = Node3D.new()
	bel_root.name = "ForgeBellows"
	bel_root.position = Vector3(12.05, CABIN_FLOOR_Y, -6.55)
	bel_root.rotation_degrees = Vector3(0.0, 28.0, 0.0)
	root.add_child(bel_root)
	LowPolyMeshes.add_detail(bel_root, "Trestle", LowPolyMeshes.beveled_block("cf_bl_trest", Vector3(0.86, 0.85, 0.56), 0.03), wood_dark, Vector3(0.0, 0.425, 0.0))
	LowPolyMeshes.add_detail(bel_root, "Bag", LowPolyMeshes.beveled_block("cf_bl_bag", Vector3(0.92, 0.34, 0.62), 0.06, Vector2(0.75, 0.85), Vector2(1.05, 1.0)), leather_mat, Vector3(0.0, 1.0, 0.0))
	LowPolyMeshes.add_detail(bel_root, "Nozzle", LowPolyMeshes.lathe("cf_bl_noz", [Vector3(0.11, 0.0, 0.86), Vector3(0.04, 0.46, 1.04)], 6), iron_mat, Vector3(0.46, 0.98, 0.0), Vector3(0.0, 0.0, -90.0))

	# 2. South Smithing Ingot Workbench (x = 14.0, z = -1.0) + Grindstone Wheel (x = 16.4, z = -1.15)
	var wb_root: Node3D = Node3D.new()
	wb_root.name = "ForgeIngotWorkbench"
	wb_root.position = Vector3(14.0, CABIN_FLOOR_Y, -1.0)
	root.add_child(wb_root)
	LowPolyMeshes.add_detail(wb_root, "BenchTop", LowPolyMeshes.beveled_block("cf_fwb_top", Vector3(2.8, 0.14, 0.96), 0.03), wood_dark, Vector3(0.0, 0.90, 0.0))
	var wleg_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_fwb_leg", Vector3(0.16, 0.86, 0.16), 0.02)
	for lx in [-1.18, 1.18]:
		for lz in [-0.34, 0.34]:
			LowPolyMeshes.add_detail(wb_root, "Leg_%s_%s" % [str(lx), str(lz)], wleg_m, wood_dark, Vector3(lx, 0.43, lz))
	# Stacked gleaming iron/steel ingots
	var ingot_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_fwb_ingot", Vector3(0.38, 0.11, 0.18), 0.02, Vector2(0.76, 0.76), Vector2(1.0, 1.0))
	for row in range(2):
		for col in range(3 - row):
			LowPolyMeshes.add_detail(
				wb_root, "Ingot_%d_%d" % [row, col], ingot_m, ingot_mat,
				Vector3(-0.92 + float(col) * 0.28 + float(row) * 0.14, 1.02 + float(row) * 0.11, -0.10)
			)
	# Arcane essence shards in iron tray
	for si in range(3):
		LowPolyMeshes.add_detail(
			wb_root, "EssenceShard_%d" % si,
			LowPolyMeshes.crystal("cf_fwb_ess", 0.085, 0.26, 5),
			ess_mat, Vector3(0.62 + float(si) * 0.22, 1.10, -0.06 + float(si % 2) * 0.16)
		)
	# Coal hopper box on end of bench
	LowPolyMeshes.add_detail(wb_root, "CoalHopper", LowPolyMeshes.beveled_block("cf_fwb_hop", Vector3(0.56, 0.36, 0.56), 0.03), iron_mat, Vector3(0.0, 1.14, 0.0))

	# Circular Stone Grindstone Wheel on wooden A-frame
	var gs_root: Node3D = Node3D.new()
	gs_root.name = "ForgeGrindstone"
	gs_root.position = Vector3(16.4, CABIN_FLOOR_Y, -1.15)
	root.add_child(gs_root)
	for gz in [-0.28, 0.28]:
		LowPolyMeshes.add_detail(gs_root, "GFrame_%s" % str(gz), LowPolyMeshes.beveled_block("cf_gs_frame", Vector3(0.84, 0.88, 0.12), 0.02), wood_dark, Vector3(0.0, 0.44, gz))
	LowPolyMeshes.add_detail(
		gs_root, "GrindWheel",
		LowPolyMeshes.lathe("cf_gs_wheel", [Vector3(0.46, -0.12, 0.86), Vector3(0.46, 0.12, 1.06)], 10),
		CabinTextures.make_textured_mat("river_stone", Color(0.54, 0.54, 0.56, 1.0), 1.4, 0.06, 0.84, 1.1),
		Vector3(0.0, 0.92, 0.0), Vector3(90.0, 0.0, 0.0)
	)
	LowPolyMeshes.add_detail(gs_root, "GrindAxle", LowPolyMeshes.lathe("cf_gs_axle", [Vector3(0.05, -0.42, 0.86), Vector3(0.05, 0.42, 1.04)], 6), iron_mat, Vector3(0.0, 0.92, 0.0), Vector3(90.0, 0.0, 0.0))

	return {
		"root": root,
		"colliders": [
			Rect2(11.55, -7.45, 4.45, 1.48),
			Rect2(12.35, -1.68, 4.65, 1.32),
		],
	}


static func build_base_stash_station(parent: Node3D, pos: Vector3) -> Dictionary:
	## Main Cabin NE Base Stash locker, open supply trunk, and armor/shield display stand
	## for managing persistent weapons & armor brought into dungeon raids.
	var root: Node3D = Node3D.new()
	root.name = "BaseStashStation"
	root.position = pos
	parent.add_child(root)

	var wood_dark: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.28, 0.17, 0.10, 1.0), 0.95, 0.04, 0.84, 1.05)
	var wood_warm: StandardMaterial3D = CabinTextures.make_textured_mat("oak_planks", Color(0.46, 0.28, 0.15, 1.0), 0.95, 0.04, 0.78, 0.95)
	var iron_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.22, 0.22, 0.27, 1.0), 1.6, 0.74, 0.40, 0.80)
	var steel_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.72, 0.76, 0.84, 1.0), 1.6, 0.80, 0.28, 0.65)
	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.94, 0.76, 0.28, 1.0), 1.6, 0.80, 0.26, 0.65)
	var crimson_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.56, 0.14, 0.18, 1.0), 1.8, 0.02, 0.90, 0.90)

	# Sturdy iron-banded gear locker
	LowPolyMeshes.add_detail(root, "LockerBody", LowPolyMeshes.beveled_block("cf_st_body", Vector3(1.55, 2.05, 0.76), 0.04), wood_dark, Vector3(-0.35, 1.025, 0.0))
	for sx in [-0.72, 0.02]:
		LowPolyMeshes.add_detail(root, "LockerDoor_%s" % str(sx), LowPolyMeshes.beveled_block("cf_st_door", Vector3(0.68, 1.78, 0.10), 0.02), wood_warm, Vector3(sx, 1.05, 0.39))
	for hy in [0.46, 1.64]:
		LowPolyMeshes.add_detail(root, "LockerBand_%s" % str(hy), LowPolyMeshes.beveled_block("cf_st_band", Vector3(1.62, 0.10, 0.82), 0.015), iron_mat, Vector3(-0.35, hy, 0.0))
	LowPolyMeshes.add_detail(root, "Padlock", LowPolyMeshes.beveled_block("cf_st_lock", Vector3(0.18, 0.22, 0.10), 0.02), gold_mat, Vector3(-0.35, 1.06, 0.46))

	# Upright raid gear stand beside locker (shield & display cuirass)
	LowPolyMeshes.add_detail(root, "StandBase", LowPolyMeshes.beveled_block("cf_st_sbase", Vector3(0.92, 0.14, 0.68), 0.03), wood_dark, Vector3(0.92, 0.07, 0.06))
	LowPolyMeshes.add_detail(root, "StandPost", LowPolyMeshes.lathe("cf_st_spole", [Vector3(0.055, 0.14, 0.85), Vector3(0.05, 1.56, 1.0)], 6), wood_warm, Vector3(0.92, 0.0, 0.06))
	LowPolyMeshes.add_detail(root, "DisplayCuirass", LowPolyMeshes.beveled_block("cf_st_cuir", Vector3(0.56, 0.62, 0.30), 0.06, Vector2(1.06, 1.0), Vector2(0.84, 0.88)), steel_mat, Vector3(0.92, 1.18, 0.06))
	LowPolyMeshes.add_detail(root, "DisplayShield", LowPolyMeshes.shield("cf_st_shield", 0.56, 0.72, 0.10), crimson_mat, Vector3(0.92, 0.64, 0.32))
	LowPolyMeshes.add_detail(root, "ShieldRim", LowPolyMeshes.shield("cf_st_srim", 0.62, 0.78, 0.06), gold_mat, Vector3(0.92, 0.64, 0.29))

	var lbl: Label3D = Label3D.new()
	lbl.position = Vector3(0.25, 2.52, 0.15)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 24
	lbl.outline_size = 6
	lbl.text = "RAID BASE STASH\n[E] Weapons & Armor Loadout"
	lbl.modulate = Color(1.0, 0.88, 0.48, 1.0)
	root.add_child(lbl)

	return {
		"root": root,
		"colliders": [_make_rect(pos.x + 0.16, pos.z, 2.65, 1.0)],
		"interactables": [{
			"id": "base_stash",
			"pos": pos + Vector3(0.25, 1.25, 0.25),
			"radius": 3.4,
			"kind": "base_stash",
			"title": "Raid Base Stash",
			"prompt": "Manage Raid Weapons & Armor",
		}],
	}


static func build_treasure_vault_room(parent: Node3D, tier: int, banked_gold: int) -> Dictionary:
	## Expanding West Treasure Vault Wing off x = -10.5, z = -6.2..+0.6.
	## Tier 1: 6m long (-16.5..-10.5)
	## Tier 2: 12m long (-22.5..-10.5) with gilded pillars, gem pedestals & bullion stacks
	## Tier 3: 18m long (-28.5..-10.5) with Royal Hoard Dais & Sovereign Crown stand!
	var t: int = clampi(tier, 1, 3)
	var vault_len: float = 6.0 if t == 1 else (12.0 if t == 2 else 18.0)
	var west_x: float = -10.5 - vault_len
	var cx: float = -10.5 - vault_len * 0.5
	var cz: float = -2.8
	var vault_d: float = 6.8
	var vault_h: float = 4.4

	var root: Node3D = Node3D.new()
	root.name = "TreasureVaultRoom_T%d" % t
	parent.add_child(root)

	var stone_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.28, 0.26, 0.30, 1.0), 0.48, 0.10, 0.86, 1.35)
	var roof_mat: StandardMaterial3D = CabinTextures.make_textured_mat("roof_shingles", Color(0.18, 0.14, 0.13, 1.0), 0.48, 0.06, 0.88, 1.25)
	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.96, 0.78, 0.24, 1.0), 1.6, 0.84, 0.24, 0.55)
	var iron_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.22, 0.21, 0.26, 1.0), 1.6, 0.74, 0.40, 0.80)
	var carpet_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.52, 0.12, 0.16, 1.0), 1.5, 0.02, 0.90, 0.95)
	var glow_amber: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.86, 0.42, 1.0), 0.0, 0.22, Color(1.0, 0.72, 0.22, 1.0), 3.0
	)
	var wood_dark: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.26, 0.16, 0.10, 1.0), 1.0, 0.04, 0.84, 1.05)

	# Foundation, stone floor, crimson-and-gold runner, perimeter walls & shingled roof
	LowPolyMeshes.add_detail(
		root, "VaultFoundation",
		LowPolyMeshes.beveled_block("cf_tv_found_%d" % t, Vector3(vault_len + 0.4, 0.30, vault_d + 0.4), 0.03),
		stone_mat, Vector3(cx, 0.15, cz)
	)
	LowPolyMeshes.add_detail(
		root, "VaultFloor",
		LowPolyMeshes.beveled_block("cf_tv_floor_%d" % t, Vector3(vault_len, 0.06, vault_d), 0.01),
		stone_mat, Vector3(cx, CABIN_FLOOR_Y - 0.02, cz)
	)
	LowPolyMeshes.add_detail(
		root, "VaultRunner",
		LowPolyMeshes.beveled_block("cf_tv_run_%d" % t, Vector3(vault_len - 0.8, 0.04, 2.2), 0.01),
		carpet_mat, Vector3(cx, CABIN_FLOOR_Y + 0.02, cz)
	)
	LowPolyMeshes.add_detail(
		root, "VaultRunnerTrim",
		LowPolyMeshes.beveled_block("cf_tv_rtrim_%d" % t, Vector3(vault_len - 0.65, 0.03, 2.38), 0.01),
		gold_mat, Vector3(cx, CABIN_FLOOR_Y + 0.015, cz)
	)
	LowPolyMeshes.add_detail(
		root, "VaultWallN",
		LowPolyMeshes.beveled_block("cf_tv_wn_%d" % t, Vector3(vault_len + 0.4, vault_h, 0.44), 0.02),
		stone_mat, Vector3(cx, CABIN_FLOOR_Y + vault_h * 0.5, -6.2)
	)
	LowPolyMeshes.add_detail(
		root, "VaultWallS",
		LowPolyMeshes.beveled_block("cf_tv_ws_%d" % t, Vector3(vault_len + 0.4, vault_h, 0.44), 0.02),
		stone_mat, Vector3(cx, CABIN_FLOOR_Y + vault_h * 0.5, 0.6)
	)
	LowPolyMeshes.add_detail(
		root, "VaultWallW",
		LowPolyMeshes.beveled_block("cf_tv_ww", Vector3(0.46, vault_h, vault_d + 0.4), 0.02),
		stone_mat, Vector3(west_x, CABIN_FLOOR_Y + vault_h * 0.5, cz)
	)
	LowPolyMeshes.add_detail(
		root, "VaultRoof",
		LowPolyMeshes.beveled_block("cf_tv_roof_%d" % t, Vector3(vault_len + 0.9, 0.28, vault_d + 1.0), 0.03),
		roof_mat, Vector3(cx, CABIN_FLOOR_Y + vault_h + 0.14, cz), Vector3(0.0, 0.0, 7.0)
	)

	# Emissive golden wall braziers along vault walls (0 extra OmniLights!)
	var braz_x: Array = [-13.5]
	if t >= 2:
		braz_x.append(-19.5)
	if t >= 3:
		braz_x.append(-25.5)
	var braz_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_tv_braz", Vector3(0.28, 0.56, 0.28), 0.04)
	var bflame_m: ArrayMesh = LowPolyMeshes.crystal("cf_tv_bflame", 0.14, 0.34, 5)
	for bx in braz_x:
		for bz in [-5.78, 0.18]:
			LowPolyMeshes.add_detail(root, "Braz_%s_%s" % [str(bx), str(bz)], braz_m, iron_mat, Vector3(bx, CABIN_FLOOR_Y + 2.55, bz))
			LowPolyMeshes.add_detail(root, "BFlame_%s_%s" % [str(bx), str(bz)], bflame_m, glow_amber, Vector3(bx, CABIN_FLOOR_Y + 2.98, bz))

	var colliders: Array = [
		Rect2(west_x - 0.3, -6.45, vault_len + 0.6, 0.50), # North wall
		Rect2(west_x - 0.3, 0.35, vault_len + 0.6, 0.50),  # South wall
		Rect2(west_x - 0.3, -6.45, 0.52, vault_d + 0.5),   # West back wall
	]

	# Dynamic gold coin mounds scaling visually with banked_gold!
	var coin_m: ArrayMesh = LowPolyMeshes.lathe("cf_tv_mound", [Vector3(0.82, 0.0, 0.86), Vector3(0.56, 0.36, 1.04), Vector3(0.0, 0.58, 1.12)], 8)
	var bar_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_tv_gbar", Vector3(0.36, 0.12, 0.18), 0.02, Vector2(0.76, 0.76), Vector2(1.0, 1.0))
	var milestones: Array = [
		{"gold": 50, "pos": Vector3(-12.8, CABIN_FLOOR_Y, -5.05), "scale": 0.68},
		{"gold": 150, "pos": Vector3(-14.9, CABIN_FLOOR_Y, -0.75), "scale": 0.84},
		{"gold": 350, "pos": Vector3(-15.1, CABIN_FLOOR_Y, -5.15), "scale": 1.02},
		{"gold": 700, "pos": Vector3(-18.6, CABIN_FLOOR_Y, -5.15), "scale": 1.16},
		{"gold": 1200, "pos": Vector3(-20.4, CABIN_FLOOR_Y, -0.75), "scale": 1.24},
		{"gold": 2000, "pos": Vector3(-24.2, CABIN_FLOOR_Y, -5.15), "scale": 1.38},
	]
	for mi in range(milestones.size()):
		var ms: Dictionary = milestones[mi]
		var mp: Vector3 = ms["pos"]
		if mp.x < west_x + 1.0:
			continue
		if banked_gold >= int(ms["gold"]):
			var scl: float = float(ms["scale"])
			LowPolyMeshes.add_detail(root, "GoldMound_%d" % mi, coin_m, gold_mat, mp, Vector3.ZERO, Vector3(scl, scl, scl))
			LowPolyMeshes.add_detail(root, "GoldBar_%d" % mi, bar_m, gold_mat, mp + Vector3(0.45, 0.06, 0.35), Vector3(0.0, float(mi * 27), 0.0))

	# Tier II: Gilded pillars, ruby/sapphire/emerald gem pedestals & bullion pallets
	if t >= 2:
		var pil_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_tv_pil", Vector3(0.68, vault_h - 0.1, 0.68), 0.05)
		for pz in [-5.35, -0.25]:
			LowPolyMeshes.add_detail(root, "GoldPillar_%s" % str(pz), pil_m, gold_mat, Vector3(-16.5, CABIN_FLOOR_Y + vault_h * 0.5, pz))
			colliders.append(_make_rect(-16.5, pz, 0.82, 0.82))
		var gem_cols: Array = [Color(1.0, 0.24, 0.34, 1.0), Color(0.28, 0.86, 1.0, 1.0), Color(0.32, 0.96, 0.44, 1.0)]
		for gi in range(3):
			var gx: float = -18.0 - float(gi) * 1.65
			var gz: float = -5.15 if gi != 1 else -0.75
			var gm: StandardMaterial3D = LowPolyMeshes.make_mat(gem_cols[gi], 0.15, 0.16, gem_cols[gi], 2.6)
			LowPolyMeshes.add_detail(root, "GemPed_%d" % gi, LowPolyMeshes.beveled_block("cf_tv_gped", Vector3(0.68, 0.96, 0.68), 0.04), stone_mat, Vector3(gx, CABIN_FLOOR_Y + 0.48, gz))
			LowPolyMeshes.add_detail(root, "GemOrb_%d" % gi, LowPolyMeshes.crystal("cf_tv_gorb", 0.22, 0.52, 6), gm, Vector3(gx, CABIN_FLOOR_Y + 1.32, gz))
			colliders.append(_make_rect(gx, gz, 0.82, 0.82))
		# Bullion stack pallet
		for bi in range(4):
			LowPolyMeshes.add_detail(root, "Bullion_%d" % bi, bar_m, gold_mat, Vector3(-18.2 + float(bi % 2) * 0.42, CABIN_FLOOR_Y + 0.06 + float(bi / 2) * 0.12, -0.82))

	# Tier III: Raised Royal Hoard Dais, Sovereign Crown stand & towering treasure mountain
	if t >= 3:
		LowPolyMeshes.add_detail(
			root, "RoyalHoardDais",
			LowPolyMeshes.beveled_block("cf_tv_rdais", Vector3(3.2, 0.42, 4.4), 0.06),
			stone_mat, Vector3(-26.4, CABIN_FLOOR_Y + 0.21, cz)
		)
		LowPolyMeshes.add_detail(
			root, "RoyalDaisTrim",
			LowPolyMeshes.beveled_block("cf_tv_rtrim", Vector3(3.34, 0.08, 4.54), 0.02),
			gold_mat, Vector3(-26.4, CABIN_FLOOR_Y + 0.42, cz)
		)
		var hoard_scl: float = clampf(0.85 + float(banked_gold) / 1400.0, 0.85, 1.9)
		LowPolyMeshes.add_detail(root, "RoyalMountain", coin_m, gold_mat, Vector3(-26.6, CABIN_FLOOR_Y + 0.42, cz), Vector3.ZERO, Vector3(hoard_scl, hoard_scl * 1.15, hoard_scl))
		LowPolyMeshes.add_detail(root, "CrownStand", LowPolyMeshes.beveled_block("cf_tv_cstand", Vector3(0.72, 1.12, 0.72), 0.04), gold_mat, Vector3(-25.4, CABIN_FLOOR_Y + 0.98, cz))
		LowPolyMeshes.add_detail(root, "RoyalCrown", LowPolyMeshes.lathe("cf_tv_crown", [Vector3(0.26, 0.0, 0.90), Vector3(0.32, 0.22, 1.08), Vector3(0.22, 0.14, 1.0)], 8), gold_mat, Vector3(-25.4, CABIN_FLOOR_Y + 1.56, cz))
		for cz_off in [-1.55, 1.55]:
			LowPolyMeshes.add_detail(root, "RoyalChest_%s" % str(cz_off), LowPolyMeshes.beveled_block("cf_tv_rchest", Vector3(0.95, 0.62, 0.72), 0.04), wood_dark, Vector3(-26.0, CABIN_FLOOR_Y + 0.73, cz + cz_off))
			LowPolyMeshes.add_detail(root, "RoyalChestTrim_%s" % str(cz_off), LowPolyMeshes.beveled_block("cf_tv_rctrim", Vector3(0.99, 0.08, 0.76), 0.02), gold_mat, Vector3(-26.0, CABIN_FLOOR_Y + 1.02, cz + cz_off))
		colliders.append(_make_rect(-26.4, cz, 3.2, 4.4))

	# Interactive Vault Ledger Stand near entrance
	var led_pos: Vector3 = Vector3(-12.6, CABIN_FLOOR_Y, -0.55)
	LowPolyMeshes.add_detail(root, "LedgerPost", LowPolyMeshes.beveled_block("cf_tv_lpost", Vector3(0.24, 1.18, 0.24), 0.02), wood_dark, led_pos + Vector3(0.0, 0.59, 0.0))
	LowPolyMeshes.add_detail(root, "LedgerTop", LowPolyMeshes.beveled_block("cf_tv_ltop", Vector3(0.76, 0.08, 0.58), 0.02), gold_mat, led_pos + Vector3(0.0, 1.18, 0.0), Vector3(-22.0, 0.0, 0.0))
	LowPolyMeshes.add_detail(
		root, "LedgerBook",
		LowPolyMeshes.beveled_block("cf_tv_lbook", Vector3(0.56, 0.07, 0.42), 0.01),
		CabinTextures.make_textured_mat("parchment", Color(0.92, 0.85, 0.66, 1.0), 1.8, 0.02, 0.90, 0.65),
		led_pos + Vector3(0.0, 1.24, 0.0), Vector3(-22.0, 0.0, 0.0)
	)
	colliders.append(_make_rect(led_pos.x, led_pos.z, 0.90, 0.74))

	return {
		"root": root,
		"colliders": colliders,
		"vault_west_x": west_x,
		"interactables": [{
			"id": "vault_ledger",
			"pos": led_pos + Vector3(0.0, 1.2, 0.0),
			"radius": 2.9,
			"kind": "vault_ledger",
			"title": "Treasury Vault Ledger (Tier %d/3)" % t,
			"prompt": "Inspect Treasure Vault",
		}],
	}


static func build_outdoor_shop_stall(parent: Node3D, pos: Vector3, yaw_deg: float) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "OakhavenOutfitterShop"
	root.position = pos
	root.rotation_degrees = Vector3(0.0, yaw_deg, 0.0)
	parent.add_child(root)

	var wood_dark: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.28, 0.17, 0.10, 1.0), 0.85, 0.04, 0.84, 1.05)
	var wood_warm: StandardMaterial3D = CabinTextures.make_textured_mat("oak_planks", Color(0.48, 0.30, 0.17, 1.0), 0.85, 0.04, 0.78, 0.95)
	var awning_green: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.16, 0.44, 0.27, 1.0), 1.6, 0.02, 0.86, 0.90)
	var awning_cream: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.92, 0.84, 0.66, 1.0), 1.6, 0.02, 0.90, 0.80)
	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.94, 0.74, 0.26, 1.0), 1.6, 0.78, 0.30, 0.65)
	var rug_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.56, 0.14, 0.18, 1.0), 2.0, 0.02, 0.90, 0.95)
	var apron_mat: StandardMaterial3D = CabinTextures.make_textured_mat("tufted_leather", Color(0.54, 0.34, 0.18, 1.0), 2.0, 0.05, 0.72, 1.0)
	var shirt_mat: StandardMaterial3D = CabinTextures.make_textured_mat("woven_fabric", Color(0.22, 0.44, 0.32, 1.0), 2.0, 0.02, 0.86, 0.85)
	var hat_mat: StandardMaterial3D = CabinTextures.make_textured_mat("tufted_leather", Color(0.26, 0.18, 0.12, 1.0), 2.0, 0.04, 0.76, 0.95)
	var shadow_mat: StandardMaterial3D = LowPolyMeshes.make_mat(Color(0.10, 0.08, 0.08, 1.0), 0.0, 0.92)
	var eye_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.90, 0.48, 1.0), 0.0, 0.22, Color(1.0, 0.84, 0.32, 1.0), 2.5
	)
	var lantern_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.86, 0.42, 1.0), 0.0, 0.2, Color(1.0, 0.72, 0.22, 1.0), 3.4
	)

	LowPolyMeshes.add_detail(
		root, "Deck",
		LowPolyMeshes.beveled_block("cf_sh_deck", Vector3(4.6, 0.22, 3.0), 0.04),
		wood_dark, Vector3(0.0, 0.11, 0.0)
	)
	var post_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_sh_post", Vector3(0.22, 3.0, 0.22), 0.03)
	for px in [-2.05, 2.05]:
		for pz in [-1.25, 1.25]:
			var h_scl: float = 0.86 if pz > 0.0 else 1.04
			LowPolyMeshes.add_detail(
				root, "Post_%s_%s" % [str(px), str(pz)], post_m, wood_dark,
				Vector3(px, 0.22 + 1.5 * h_scl, pz), Vector3.ZERO, Vector3(1.0, h_scl, 1.0)
			)
	LowPolyMeshes.add_detail(
		root, "BackPanel",
		LowPolyMeshes.beveled_block("cf_sh_back", Vector3(4.2, 2.4, 0.18), 0.03),
		wood_warm, Vector3(0.0, 1.42, -1.28)
	)
	LowPolyMeshes.add_detail(
		root, "Counter",
		LowPolyMeshes.beveled_block("cf_sh_counter", Vector3(3.8, 0.96, 0.82), 0.04),
		wood_warm, Vector3(0.0, 0.70, 0.92)
	)
	LowPolyMeshes.add_detail(
		root, "CounterTop",
		LowPolyMeshes.beveled_block("cf_sh_ctop", Vector3(4.0, 0.10, 0.96), 0.025),
		wood_dark, Vector3(0.0, 1.21, 0.92)
	)

	var stripe_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_sh_stripe", Vector3(0.78, 0.12, 3.65), 0.02)
	for i in range(6):
		var sx: float = -1.96 + float(i) * 0.785
		var s_mat: StandardMaterial3D = awning_green if (i % 2 == 0) else awning_cream
		LowPolyMeshes.add_detail(
			root, "Awning_%d" % i, stripe_m, s_mat,
			Vector3(sx, 3.06, 0.10), Vector3(12.0, 0.0, 0.0)
		)

	LowPolyMeshes.add_detail(
		root, "MiniChairSeat",
		LowPolyMeshes.beveled_block("cf_sh_mchair", Vector3(0.32, 0.24, 0.28), 0.02),
		wood_warm, Vector3(-1.26, 1.38, 0.88)
	)
	LowPolyMeshes.add_detail(
		root, "MiniChairBack",
		LowPolyMeshes.beveled_block("cf_sh_mback", Vector3(0.32, 0.34, 0.07), 0.015),
		wood_dark, Vector3(-1.26, 1.62, 0.76)
	)
	LowPolyMeshes.add_detail(
		root, "RolledRug",
		LowPolyMeshes.lathe("cf_sh_rrug", [Vector3(0.14, -0.46, 0.84), Vector3(0.15, 0.46, 1.04)], 7),
		rug_mat, Vector3(-0.62, 1.40, 0.90), Vector3(0.0, 14.0, 90.0)
	)
	LowPolyMeshes.add_detail(
		root, "Blueprint",
		LowPolyMeshes.beveled_block("cf_sh_bp", Vector3(0.54, 0.03, 0.42), 0.006),
		CabinTextures.make_textured_mat("parchment", Color(0.24, 0.48, 0.80, 1.0), 1.8, 0.04, 0.82, 0.65),
		Vector3(0.92, 1.28, 0.90), Vector3(0.0, -12.0, 0.0)
	)
	LowPolyMeshes.add_detail(
		root, "ToolCrate",
		LowPolyMeshes.beveled_block("cf_sh_crate", Vector3(0.76, 0.56, 0.62), 0.04),
		wood_dark, Vector3(1.52, 0.50, 0.45), Vector3(0.0, 22.0, 0.0)
	)

	LowPolyMeshes.add_detail(
		root, "SignBoard",
		LowPolyMeshes.beveled_block("cf_sh_sign", Vector3(3.15, 0.56, 0.14), 0.025),
		wood_dark, Vector3(0.0, 3.55, 1.25)
	)
	LowPolyMeshes.add_detail(
		root, "SignTrim",
		LowPolyMeshes.beveled_block("cf_sh_strim", Vector3(3.26, 0.64, 0.08), 0.02),
		gold_mat, Vector3(0.0, 3.55, 1.22)
	)
	var sign_lbl: Label3D = Label3D.new()
	sign_lbl.position = Vector3(0.0, 3.55, 1.35)
	sign_lbl.font_size = 34
	sign_lbl.outline_size = 7
	sign_lbl.text = "OAKHAVEN OUTFITTER"
	sign_lbl.modulate = Color(1.0, 0.90, 0.52, 1.0)
	root.add_child(sign_lbl)

	var npc_pivot: Node3D = Node3D.new()
	npc_pivot.name = "GarrickNpcPivot"
	npc_pivot.position = Vector3(0.0, 0.22, -0.18)
	root.add_child(npc_pivot)

	LowPolyMeshes.add_detail(
		npc_pivot, "Torso",
		LowPolyMeshes.lathe("cf_sh_gtorso", [
			Vector3(0.40, 0.22, 0.78),
			Vector3(0.36, 0.78, 0.94),
			Vector3(0.42, 1.24, 1.06),
			Vector3(0.24, 1.38, 1.08),
		], 8),
		shirt_mat, Vector3.ZERO
	)
	LowPolyMeshes.add_detail(
		npc_pivot, "Apron",
		LowPolyMeshes.beveled_block("cf_sh_gapron", Vector3(0.50, 0.86, 0.14), 0.03),
		apron_mat, Vector3(0.0, 0.80, 0.34)
	)
	LowPolyMeshes.add_detail(
		npc_pivot, "Head",
		LowPolyMeshes.lathe("cf_sh_ghead", [
			Vector3(0.20, -0.18, 0.78),
			Vector3(0.26, 0.02, 0.96),
			Vector3(0.20, 0.20, 1.04),
		], 7),
		shadow_mat, Vector3(0.0, 1.56, 0.0)
	)
	for ex in [-0.08, 0.08]:
		LowPolyMeshes.add_detail(
			npc_pivot, "Eye_%s" % ("L" if ex < 0.0 else "R"),
			LowPolyMeshes.crystal("cf_sh_geye", 0.036, 0.072, 4),
			eye_mat, Vector3(ex, 1.56, 0.22)
		)
	LowPolyMeshes.add_detail(
		npc_pivot, "HatBrim",
		LowPolyMeshes.lathe("cf_sh_ghbrim", [Vector3(0.52, -0.02, 0.84), Vector3(0.54, 0.04, 1.04), Vector3(0.24, 0.10, 1.06)], 8),
		hat_mat, Vector3(0.0, 1.74, 0.0)
	)
	LowPolyMeshes.add_detail(
		npc_pivot, "HatCrown",
		LowPolyMeshes.lathe("cf_sh_ghcrown", [Vector3(0.25, 0.0, 0.86), Vector3(0.18, 0.28, 1.06)], 7),
		hat_mat, Vector3(0.0, 1.82, 0.0)
	)

	var lantern_pivot: Node3D = Node3D.new()
	lantern_pivot.name = "ShopLanternPivot"
	lantern_pivot.position = Vector3(1.55, 2.74, 1.32)
	root.add_child(lantern_pivot)
	LowPolyMeshes.add_detail(
		lantern_pivot, "LanternGlow",
		LowPolyMeshes.crystal("cf_sh_lglow", 0.14, 0.30, 6),
		lantern_mat, Vector3(0.0, -0.22, 0.0)
	)
	var l_light: OmniLight3D = OmniLight3D.new()
	l_light.position = Vector3(0.0, -0.35, 0.15)
	l_light.light_color = Color(1.0, 0.78, 0.38, 1.0)
	l_light.light_energy = 3.2
	l_light.omni_range = 11.5
	lantern_pivot.add_child(l_light)

	var prompt_lbl: Label3D = Label3D.new()
	prompt_lbl.position = Vector3(0.0, 2.58, 1.35)
	prompt_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	prompt_lbl.font_size = 24
	prompt_lbl.outline_size = 6
	prompt_lbl.text = "Garrick — [E] Cabin Shop"
	prompt_lbl.modulate = Color(1.0, 0.92, 0.56, 1.0)
	root.add_child(prompt_lbl)

	var fwd: Vector3 = Vector3(sin(deg_to_rad(yaw_deg)), 0.0, cos(deg_to_rad(yaw_deg)))
	var interact_pos: Vector3 = pos + fwd * 1.9 + Vector3(0.0, 1.3, 0.0)

	return {
		"root": root,
		"npc_pivot": npc_pivot,
		"lantern_pivot": lantern_pivot,
		"lantern_light": l_light,
		"prompt_label": prompt_lbl,
		"colliders": [_make_rect(pos.x, pos.z, 4.4, 2.9)],
		"interactables": [{
			"id": "cabin_shop_stall",
			"pos": interact_pos,
			"radius": 4.2,
			"kind": "cabin_shop",
			"title": "Oakhaven Outfitter",
			"prompt": "Browse Furniture & Upgrades",
		}],
	}


static func build_outdoor_waygate(parent: Node3D, pos: Vector3) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "DungeonWaygate"
	root.position = pos
	root.rotation_degrees = Vector3(0.0, 22.0, 0.0)
	parent.add_child(root)

	var stone_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.24, 0.22, 0.30, 1.0), 0.72, 0.10, 0.86, 1.35)
	var dark_stone_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.16, 0.14, 0.22, 1.0), 0.72, 0.14, 0.82, 1.40)
	# Dynamic rune material (starts dormant/dim, flares blazing crimson-violet when player gets close!)
	var rune_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.32, 0.36, 0.52, 1.0), 0.18, 0.24, Color(0.24, 0.20, 0.44, 1.0), 0.35
	)
	var wood_mat: StandardMaterial3D = CabinTextures.make_textured_mat("dark_timber", Color(0.34, 0.21, 0.13, 1.0), 1.0, 0.04, 0.84, 1.0)

	# Stepped stone portal dais base
	LowPolyMeshes.add_detail(
		root, "PortalBase",
		LowPolyMeshes.beveled_block("cf_wg_base", Vector3(4.6, 0.28, 2.2), 0.08, Vector2(0.92, 0.90), Vector2(1.04, 1.04)),
		dark_stone_mat, Vector3(0.0, 0.14, 0.0)
	)

	# Twin imposing weathered stone pillars + embedded glowing rune crystals
	for sx in [-1.55, 1.55]:
		var stag: String = "L" if sx < 0.0 else "R"
		LowPolyMeshes.add_detail(
			root, "Pillar_%s" % stag,
			LowPolyMeshes.beveled_block("cf_wg_pil2", Vector3(0.82, 3.65, 0.86), 0.10, Vector2(0.84, 0.84), Vector2(1.08, 1.08)),
			stone_mat, Vector3(sx, 2.02, 0.0)
		)
		LowPolyMeshes.add_detail(
			root, "RuneCrystalHigh_%s" % stag,
			LowPolyMeshes.crystal("cf_wg_crys", 0.16, 0.56, 5),
			rune_mat, Vector3(sx * 0.74, 2.65, 0.42)
		)
		LowPolyMeshes.add_detail(
			root, "RuneCrystalLow_%s" % stag,
			LowPolyMeshes.crystal("cf_wg_crys_lo", 0.13, 0.44, 5),
			rune_mat, Vector3(sx * 0.74, 1.35, 0.42)
		)
	LowPolyMeshes.add_detail(
		root, "ArchLintel",
		LowPolyMeshes.beveled_block("cf_wg_lintel2", Vector3(4.25, 0.78, 1.02), 0.10),
		stone_mat, Vector3(0.0, 3.92, 0.0)
	)
	LowPolyMeshes.add_detail(
		root, "ArchCurve",
		LowPolyMeshes.arch_ring("cf_wg_archc", 2.95, 0.56, 0.24, 0.90, 10, true),
		dark_stone_mat, Vector3(0.0, 3.35, 0.0)
	)
	LowPolyMeshes.add_detail(
		root, "Keystone",
		LowPolyMeshes.crystal("cf_wg_key2", 0.26, 0.72, 6),
		rune_mat, Vector3(0.0, 4.55, 0.0)
	)

	# ── OMINOUS PROXIMITY-ACTIVATED CENTRAL PORTAL VORTEX (opens from center when near!) ──
	var vortex_root: Node3D = Node3D.new()
	vortex_root.name = "OminousPortalVortex"
	vortex_root.position = Vector3(0.0, 2.02, 0.0)
	vortex_root.scale = Vector3(0.001, 0.001, 0.001)
	vortex_root.visible = false
	root.add_child(vortex_root)

	# Outer jagged dark-violet/crimson swirling energy ring
	var outer_ring: Node3D = Node3D.new()
	outer_ring.name = "VortexOuterRing"
	vortex_root.add_child(outer_ring)
	var outer_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.86, 0.18, 0.96, 0.92), 0.0, 0.1, Color(0.95, 0.14, 0.42, 1.0), 4.2, true
	)
	outer_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for ri in range(12):
		var ra: float = float(ri) * (TAU / 12.0)
		LowPolyMeshes.add_detail(
			outer_ring, "ORing_%d" % ri,
			LowPolyMeshes.crystal("cf_wg_or", 0.14, 0.56, 4),
			outer_mat, Vector3(cos(ra) * 1.12, sin(ra) * 1.48, 0.0),
			Vector3(0.0, 0.0, rad_to_deg(ra) + 75.0)
		)

	# Inner translucent swirling void rift curtain
	var inner_ring: Node3D = Node3D.new()
	inner_ring.name = "VortexInnerRing"
	vortex_root.add_child(inner_ring)
	var inner_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.32, 0.06, 0.54, 0.80), 0.0, 0.15, Color(0.64, 0.10, 0.92, 1.0), 2.8, true
	)
	inner_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rift_cyl: CylinderMesh = CylinderMesh.new()
	rift_cyl.top_radius = 1.16
	rift_cyl.bottom_radius = 1.16
	rift_cyl.height = 0.08
	rift_cyl.radial_segments = 18
	var rift_mi: MeshInstance3D = MeshInstance3D.new()
	rift_mi.mesh = rift_cyl
	rift_mi.material_override = inner_mat
	rift_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	rift_mi.scale = Vector3(0.95, 1.0, 1.28)
	inner_ring.add_child(rift_mi)

	# Pitch-black abyssal event-horizon center core
	var core_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(0.02, 0.01, 0.04, 0.96), 0.0, 0.08, Color(0.18, 0.02, 0.24, 1.0), 1.4, true
	)
	var core_sph: SphereMesh = SphereMesh.new()
	core_sph.radius = 0.62
	core_sph.height = 1.65
	var core_mi: MeshInstance3D = MeshInstance3D.new()
	core_mi.name = "AbyssalCore"
	core_mi.mesh = core_sph
	core_mi.material_override = core_mat
	core_mi.scale = Vector3(0.92, 1.0, 0.22)
	vortex_root.add_child(core_mi)

	# Ominous crimson-violet rift sparks swirling out from the open portal
	var vortex_particles: CPUParticles3D = CPUParticles3D.new()
	vortex_particles.name = "PortalOminousSparks"
	vortex_particles.amount = 12 if GameState.is_mobile_platform() else 26
	vortex_particles.lifetime = 1.6
	vortex_particles.emitting = false
	vortex_particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vortex_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	vortex_particles.emission_ring_radius = 1.15
	vortex_particles.emission_ring_inner_radius = 0.72
	vortex_particles.emission_ring_height = 0.15
	vortex_particles.emission_ring_axis = Vector3(0.0, 0.0, 1.0)
	vortex_particles.direction = Vector3(0.0, 0.0, 1.0)
	vortex_particles.spread = 38.0
	vortex_particles.gravity = Vector3(0.0, 0.35, 0.0)
	vortex_particles.initial_velocity_min = 0.4
	vortex_particles.initial_velocity_max = 1.3
	var pm: BoxMesh = BoxMesh.new()
	pm.size = Vector3(0.09, 0.09, 0.09)
	var pmat: StandardMaterial3D = StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.albedo_color = Color(1.0, 0.28, 0.74, 1.0)
	vortex_particles.mesh = pm
	vortex_particles.material_override = pmat
	vortex_root.add_child(vortex_particles)

	LowPolyMeshes.add_detail(
		root, "SignPost",
		LowPolyMeshes.beveled_block("cf_wg_spost", Vector3(0.16, 1.95, 0.16), 0.02),
		wood_mat, Vector3(2.38, 0.96, 0.48)
	)
	LowPolyMeshes.add_detail(
		root, "SignArrow",
		LowPolyMeshes.beveled_block("cf_wg_sarr", Vector3(1.12, 0.28, 0.08), 0.02),
		wood_mat, Vector3(2.38, 1.62, 0.54), Vector3(0.0, -14.0, 0.0)
	)

	var wg_light: OmniLight3D = OmniLight3D.new()
	wg_light.position = Vector3(0.0, 2.0, 0.95)
	wg_light.light_color = Color(0.45, 0.36, 0.72, 1.0)
	wg_light.light_energy = 0.55
	wg_light.omni_range = 12.5
	root.add_child(wg_light)

	var lbl: Label3D = Label3D.new()
	lbl.position = Vector3(0.0, 5.15, 0.0)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.font_size = 26
	lbl.outline_size = 6
	lbl.text = "ANCIENT DUNGEON ARCH"
	lbl.modulate = Color(0.68, 0.72, 0.88, 0.82)
	root.add_child(lbl)

	return {
		"root": root,
		"pos": pos,
		"light": wg_light,
		"rune_mat": rune_mat,
		"vortex_root": vortex_root,
		"outer_ring": outer_ring,
		"inner_ring": inner_ring,
		"core_node": core_mi,
		"particles": vortex_particles,
		"label": lbl,
		"colliders": [
			_make_rect(pos.x - 1.55, pos.z, 0.92, 0.92),
			_make_rect(pos.x + 1.55, pos.z, 0.92, 0.92),
		],
		"interactables": [{
			"id": "dungeon_waygate",
			"pos": pos + Vector3(0.0, 1.6, 0.4),
			"radius": 4.2,
			"kind": "dungeon_launch",
			"title": "Ominous Dungeon Portal",
			"prompt": "Enter Dungeon",
		}],
	}


static func build_cabin_upgrade_visuals(
	parent: Node3D,
	has_hearth: bool,
	has_chandelier: bool,
	has_timber_loft: bool,
	has_porch_lanterns: bool,
	has_hearth_blessing: bool
) -> Dictionary:
	var root: Node3D = Node3D.new()
	root.name = "CabinUpgradesRoot"
	parent.add_child(root)

	var animated: Dictionary = {}

	var gold_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.94, 0.76, 0.28, 1.0), 1.6, 0.80, 0.28, 0.65)
	var iron_mat: StandardMaterial3D = CabinTextures.make_textured_mat("brushed_metal", Color(0.20, 0.19, 0.24, 1.0), 1.6, 0.74, 0.40, 0.80)
	var cedar_mat: StandardMaterial3D = CabinTextures.make_textured_mat("oak_planks", Color(0.48, 0.30, 0.16, 1.0), 1.0, 0.04, 0.78, 0.95)
	var stone_mat: StandardMaterial3D = CabinTextures.make_textured_mat("river_stone", Color(0.40, 0.38, 0.42, 1.0), 0.56, 0.08, 0.84, 1.30)
	var lantern_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
		Color(1.0, 0.86, 0.44, 1.0), 0.0, 0.20, Color(1.0, 0.72, 0.22, 1.0), 3.4
	)

	# 1. Wrought-Iron Crystal Chandelier (uses scene's central ceiling light — no extra OmniLight!)
	if has_chandelier:
		var ch_root: Node3D = Node3D.new()
		ch_root.name = "Chandelier"
		ch_root.position = Vector3(0.0, 6.2, 0.2)
		root.add_child(ch_root)
		LowPolyMeshes.add_detail(
			ch_root, "Chain",
			LowPolyMeshes.lathe("cf_up_chchain_v2", [Vector3(0.04, 0.0, 0.85), Vector3(0.04, 1.65, 1.0)], 6),
			iron_mat, Vector3(0.0, 0.0, 0.0)
		)
		var seg_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_up_chring", Vector3(0.95, 0.10, 0.12), 0.02)
		var crys_m: ArrayMesh = LowPolyMeshes.crystal("cf_up_chcrys", 0.10, 0.36, 5)
		var glow_crys_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
			Color(1.0, 0.90, 0.56, 1.0), 0.0, 0.20, Color(1.0, 0.78, 0.34, 1.0), 3.2
		)
		for i in range(8):
			var a: float = (TAU / 8.0) * float(i)
			LowPolyMeshes.add_detail(
				ch_root, "Ring_%d" % i, seg_m, iron_mat,
				Vector3(cos(a) * 1.18, -0.04, sin(a) * 1.18),
				Vector3(0.0, -rad_to_deg(a) + 90.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				ch_root, "Candle_%d" % i, crys_m, glow_crys_mat,
				Vector3(cos(a) * 1.18, 0.22, sin(a) * 1.18)
			)
			LowPolyMeshes.add_detail(
				ch_root, "Drop_%d" % i,
				LowPolyMeshes.crystal("cf_up_chdrop", 0.06, 0.28, 4),
				gold_mat, Vector3(cos(a) * 0.92, -0.26, sin(a) * 0.92)
			)
		animated["chandelier"] = ch_root

	# 2. Grand Runic Hearth & Mantle enhancement around East Fireplace (9.85, 0.30, 2.2)
	if has_hearth:
		var hr: Node3D = Node3D.new()
		hr.name = "GrandHearthUpgrade"
		hr.position = Vector3(9.85, CABIN_FLOOR_Y, 2.2)
		root.add_child(hr)
		LowPolyMeshes.add_detail(
			hr, "StoneArchTop",
			LowPolyMeshes.beveled_block("cf_up_hrtop", Vector3(0.86, 0.62, 3.25), 0.08),
			stone_mat, Vector3(0.0, 2.15, 0.0)
		)
		LowPolyMeshes.add_detail(
			hr, "GoldMantle",
			LowPolyMeshes.beveled_block("cf_up_hrmantle", Vector3(1.06, 0.16, 3.48), 0.03),
			gold_mat, Vector3(-0.08, 2.52, 0.0)
		)
		LowPolyMeshes.add_detail(
			hr, "CrestShield",
			LowPolyMeshes.shield("cf_up_hrshield", 0.96, 1.18, 0.12),
			gold_mat, Vector3(-0.34, 3.42, 0.0), Vector3(0.0, 90.0, 0.0)
		)
		for sz in [-1.42, 1.42]:
			LowPolyMeshes.add_detail(
				hr, "Pilaster_%s" % str(sz),
				LowPolyMeshes.beveled_block("cf_up_hrpil", Vector3(0.76, 2.25, 0.42), 0.06),
				stone_mat, Vector3(-0.06, 1.12, sz)
			)

	# 3. Gilded Timber & Stained Glass gable medallions
	if has_timber_loft:
		var glass_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
			Color(0.92, 0.66, 0.28, 1.0), 0.1, 0.18, Color(0.94, 0.64, 0.26, 1.0), 2.2
		)
		var glass_blue: StandardMaterial3D = LowPolyMeshes.make_mat(
			Color(0.36, 0.78, 1.0, 1.0), 0.1, 0.18, Color(0.28, 0.70, 1.0, 1.0), 2.2
		)
		# Split gilded wainscot rails cleanly around North Trophy Hall (x: -1.8..+1.8) & West Treasure Vault (z: -4.2..-1.4) doorways
		LowPolyMeshes.add_detail(
			root, "WainscotNL",
			LowPolyMeshes.beveled_block("cf_up_wnl_v3", Vector3(8.2, 0.14, 0.16), 0.02),
			gold_mat, Vector3(-6.0, CABIN_FLOOR_Y + 1.15, -8.28)
		)
		LowPolyMeshes.add_detail(
			root, "WainscotNR",
			LowPolyMeshes.beveled_block("cf_up_wnr_v3", Vector3(8.2, 0.14, 0.16), 0.02),
			gold_mat, Vector3(6.0, CABIN_FLOOR_Y + 1.15, -8.28)
		)
		LowPolyMeshes.add_detail(
			root, "WainscotWN",
			LowPolyMeshes.beveled_block("cf_up_wwn_v3", Vector3(0.16, 0.14, 3.8), 0.02),
			gold_mat, Vector3(-10.28, CABIN_FLOOR_Y + 1.15, -6.2)
		)
		LowPolyMeshes.add_detail(
			root, "WainscotWS",
			LowPolyMeshes.beveled_block("cf_up_wws_v3", Vector3(0.16, 0.14, 7.4), 0.02),
			gold_mat, Vector3(-10.28, CABIN_FLOOR_Y + 1.15, 2.4)
		)
		for gz in [-8.32, 6.32]:
			var tag: String = "N" if gz < 0.0 else "S"
			LowPolyMeshes.add_detail(
				root, "RoseFrame_%s" % tag,
				LowPolyMeshes.lathe("cf_up_rframe", [Vector3(0.98, -0.08, 0.88), Vector3(1.02, 0.08, 1.06)], 10),
				gold_mat, Vector3(0.0, 6.15, gz), Vector3(90.0, 0.0, 0.0)
			)
			LowPolyMeshes.add_detail(
				root, "RoseGlass_%s" % tag,
				LowPolyMeshes.lathe("cf_up_rglass", [Vector3(0.84, -0.04, 0.94), Vector3(0.84, 0.04, 1.08)], 10),
				glass_blue if tag == "N" else glass_mat, Vector3(0.0, 6.15, gz), Vector3(90.0, 0.0, 0.0)
			)
		for rz in [-5.0, -1.5, 2.0, 5.0]:
			LowPolyMeshes.add_detail(
				root, "GildedTie_%s" % str(rz),
				LowPolyMeshes.beveled_block("cf_up_gtie_v2", Vector3(20.0, 0.10, 0.28), 0.02),
				gold_mat, Vector3(0.0, 5.32, rz)
			)

	# 4. Porch Lanterns, Flower Planter Boxes & Yard Fireflies
	if has_porch_lanterns:
		var post_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_up_lpost", Vector3(0.14, 1.55, 0.14), 0.02)
		var arm_m: ArrayMesh = LowPolyMeshes.beveled_block("cf_up_larm", Vector3(0.42, 0.09, 0.09), 0.015)
		var globe_m: ArrayMesh = LowPolyMeshes.crystal("cf_up_lglobe", 0.13, 0.28, 6)
		var path_pts: Array = [
			Vector3(-2.5, 0.0, 10.8),
			Vector3(2.5, 0.0, 10.8),
			Vector3(-1.8, 0.0, 13.4),
			Vector3(2.8, 0.0, 13.4),
			Vector3(5.0, 0.0, 15.2),
			Vector3(-5.0, 0.0, 14.8),
		]
		for i in range(path_pts.size()):
			var p: Vector3 = path_pts[i]
			LowPolyMeshes.add_detail(root, "PathPost_%d" % i, post_m, cedar_mat, p + Vector3(0.0, 0.77, 0.0))
			LowPolyMeshes.add_detail(root, "PathArm_%d" % i, arm_m, iron_mat, p + Vector3(0.16, 1.48, 0.0))
			LowPolyMeshes.add_detail(root, "PathGlow_%d" % i, globe_m, lantern_mat, p + Vector3(0.30, 1.30, 0.0))
		var leaf_mat: StandardMaterial3D = CabinTextures.make_textured_mat("pine_foliage", Color(0.22, 0.56, 0.24, 1.0), 1.8, 0.02, 0.84, 1.0)
		var bloom_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
			Color(1.0, 0.62, 0.28, 1.0), 0.0, 0.5, Color(1.0, 0.52, 0.20, 1.0), 0.8
		)
		for px in [-4.4, 4.4]:
			LowPolyMeshes.add_detail(
				root, "Planter_%s" % str(px),
				LowPolyMeshes.beveled_block("cf_up_pbox", Vector3(1.5, 0.28, 0.36), 0.03),
				cedar_mat, Vector3(px, CABIN_FLOOR_Y + 0.94, 8.95)
			)
			for fi in range(4):
				var fx: float = px - 0.52 + float(fi) * 0.35
				LowPolyMeshes.add_detail(
					root, "Foliage_%s_%d" % [str(px), fi],
					LowPolyMeshes.crystal("cf_up_leaf", 0.14, 0.26, 5),
					leaf_mat, Vector3(fx, CABIN_FLOOR_Y + 1.15, 8.95)
				)
				LowPolyMeshes.add_detail(
					root, "Bloom_%s_%d" % [str(px), fi],
					LowPolyMeshes.crystal("cf_up_bloom", 0.08, 0.16, 4),
					bloom_mat, Vector3(fx + 0.05, CABIN_FLOOR_Y + 1.28, 8.95)
				)
		var fireflies: CPUParticles3D = CPUParticles3D.new()
		fireflies.name = "YardFireflies"
		fireflies.position = Vector3(0.5, 1.1, 14.2)
		fireflies.amount = 16 if GameState.is_mobile_platform() else 36
		fireflies.lifetime = 4.2
		fireflies.preprocess = 1.5
		fireflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fireflies.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		fireflies.emission_box_extents = Vector3(11.5, 1.2, 5.5)
		fireflies.gravity = Vector3(0.0, 0.05, 0.0)
		fireflies.initial_velocity_min = 0.15
		fireflies.initial_velocity_max = 0.45
		var ff_mesh: BoxMesh = BoxMesh.new()
		ff_mesh.size = Vector3(0.07, 0.07, 0.07)
		var ff_mat: StandardMaterial3D = StandardMaterial3D.new()
		ff_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ff_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ff_mat.albedo_color = Color(1.0, 0.90, 0.46, 0.90)
		ff_mesh.material = ff_mat
		fireflies.mesh = ff_mesh
		root.add_child(fireflies)

	# 5. Enchanted Hearth Blessing Arcane Hearthstone crystal
	if has_hearth_blessing:
		var hs_pivot: Node3D = Node3D.new()
		hs_pivot.name = "ArcaneHearthstonePivot"
		hs_pivot.position = Vector3(9.45, CABIN_FLOOR_Y + 2.86, 2.2)
		root.add_child(hs_pivot)
		var arc_mat: StandardMaterial3D = LowPolyMeshes.make_mat(
			Color(0.46, 0.96, 1.0, 1.0), 0.20, 0.14, Color(0.28, 0.88, 1.0, 1.0), 3.4
		)
		LowPolyMeshes.add_detail(
			hs_pivot, "HearthstoneCrystal",
			LowPolyMeshes.crystal("cf_up_hearthstone", 0.22, 0.62, 6),
			arc_mat, Vector3.ZERO
		)
		LowPolyMeshes.add_detail(
			hs_pivot, "HearthstoneRing",
			LowPolyMeshes.lathe("cf_up_hsring", [Vector3(0.32, -0.04, 0.92), Vector3(0.32, 0.04, 1.08)], 8),
			gold_mat, Vector3.ZERO, Vector3(24.0, 0.0, 18.0)
		)
		animated["hearthstone"] = hs_pivot

	return {
		"root": root,
		"animated": animated,
	}
