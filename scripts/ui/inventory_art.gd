class_name InventoryArt
extends RefCounted
## Generates crisp procedural 2D icons for inventory items and a live
## hero armor paperdoll preview showing the player's currently equipped gear.

static var _icon_cache: Dictionary = {}
static var _preview_cache: Dictionary = {}


static func get_item_icon(item_id: String) -> ImageTexture:
	var def: Dictionary = InventoryComponent.get_item_def(item_id)
	var cache_key: String = item_id
	if item_id.begins_with("armory_custom_"):
		cache_key = "%s_%s" % [item_id, (def.get("color", Color.WHITE) as Color).to_html(false)]
	if _icon_cache.has(cache_key):
		return _icon_cache[cache_key]

	var rarity: String = str(def.get("rarity", "common"))
	var item_type: String = str(def.get("type", "consumable"))
	var primary: Color = def.get("color", Color(0.75, 0.78, 0.85, 1.0))
	var trim: Color = def.get("trim_color", primary.lightened(0.35))
	var border: Color = InventoryComponent.get_rarity_color(rarity)

	var size: int = 44
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var bg: Color = Color(0.11, 0.11, 0.15, 1.0)
	img.fill(bg)

	# Rarity border + subtle inner sheen
	_draw_rect_outline(img, 0, 0, size, size, border, 2)
	_draw_rect_outline(img, 2, 2, size - 4, size - 4, border.darkened(0.55), 1)

	var weapon_class: String = str(def.get("weapon_class", "sword"))
	if item_type == "armor":
		# Pauldrons
		_draw_shaded_rect(img, 5, 11, 10, 10, primary, trim)
		_draw_shaded_rect(img, 29, 11, 10, 10, primary, trim)
		# Chestplate torso
		_draw_shaded_rect(img, 12, 10, 20, 22, primary, trim)
		# Collar cutout
		_fill_rect(img, 18, 10, 8, 4, bg)
		# Center ridge & belt trim
		_fill_rect(img, 21, 15, 2, 16, trim)
		_fill_rect(img, 12, 27, 20, 3, trim)
		# Chest sigil
		_fill_rect(img, 19, 18, 6, 5, trim.lightened(0.2))
	elif item_type == "weapon":
		match weapon_class:
			"axe":
				var haft: Color = Color(0.78, 0.76, 0.68, 1.0) if item_id == "frostbone_battleaxe" else (Color(0.20, 0.16, 0.22, 1.0) if item_id == "obsidian_waraxe" else Color(0.52, 0.34, 0.18, 1.0))
				if item_id == "obsidian_waraxe":
					_draw_radial_glow(img, 26, 17, 15, primary, 0.50)
				for i in range(26):
					var px: int = 10 + i
					var py: int = 34 - i
					_fill_rect(img, px - 1, py - 1, 3, 3, haft)
				if item_id == "cleaver_hatchet":
					# Compact single-bit hatchet
					_draw_shaded_rect(img, 22, 11, 12, 11, primary, trim)
					_fill_rect(img, 32, 12, 2, 9, primary.lightened(0.4))
				elif item_id == "frostbone_battleaxe":
					# Jagged frost battleaxe + rear ice pick
					_draw_shaded_rect(img, 19, 8, 16, 14, primary, trim)
					_fill_rect(img, 32, 9, 3, 12, primary.lightened(0.45))
					_fill_rect(img, 15, 16, 6, 4, primary.lightened(0.35))
				else:
					# Colossal double-headed executioner's waraxe
					_draw_shaded_rect(img, 20, 7, 16, 15, primary, trim)
					_draw_shaded_rect(img, 12, 14, 14, 14, primary, trim)
					_fill_rect(img, 22, 16, 5, 5, trim.lightened(0.35))
			"dagger":
				if item_id == "voidglass_twinblade":
					_draw_radial_glow(img, 25, 19, 13, primary, 0.45)
					# Twin parallel crystal prongs + golden core
					for i in range(19):
						var px: int = 14 + i
						var py: int = 29 - i
						_fill_rect(img, px - 2, py - 2, 2, 2, primary)
						_fill_rect(img, px + 2, py + 1, 2, 2, primary.lightened(0.2))
					_fill_rect(img, 18, 20, 4, 4, trim.lightened(0.35))
					_fill_rect(img, 10, 24, 11, 3, trim)
				elif item_id == "venomfang_daggers":
					# Curved serpent fang dagger with bright green venom streak
					for i in range(19):
						var curve: int = int(round(sin(float(i) / 18.0 * PI) * 3.0))
						var px: int = 14 + i
						var py: int = 30 - i - curve
						_fill_rect(img, px - 1, py - 1, 3, 3, primary)
						img.set_pixel(clampi(px, 0, size - 1), clampi(py, 0, size - 1), primary.lightened(0.45))
					_fill_rect(img, 11, 25, 10, 3, trim)
					_fill_rect(img, 9, 30, 5, 5, trim.darkened(0.2))
				else:
					# Compact iron dirk
					for i in range(16):
						var px: int = 15 + i
						var py: int = 29 - i
						_fill_rect(img, px - 1, py - 1, 2, 2, primary)
					_fill_rect(img, 12, 25, 8, 3, trim)
					_fill_rect(img, 10, 30, 4, 4, trim.darkened(0.25))
			"bow":
				if item_id == "astral_warbow":
					_draw_radial_glow(img, 24, 22, 14, primary, 0.48)
				var wood: Color = primary
				var span: int = 20 if item_id == "hunters_shortbow" else 25
				var top_y: int = 12 if item_id == "hunters_shortbow" else 9
				for t in range(span):
					var frac: float = float(t) / float(span - 1)
					var py: int = top_y + t
					var curve: int = int(round(sin(frac * PI) * (10.0 if item_id == "hunters_shortbow" else 13.0)))
					_fill_rect(img, 13 + curve, py, 3, 2, wood)
				_fill_rect(img, 14, top_y + 1, 1, span - 1, Color(0.88, 0.90, 0.96, 1.0))
				_fill_rect(img, 11, 21, 24, 2, trim)
				_fill_rect(img, 32, 19, 4, 6, trim.lightened(0.35))
				if item_id == "astral_warbow":
					_fill_rect(img, 24, 15, 3, 14, trim)
			"staff":
				_draw_radial_glow(img, 30, 13, 13 if item_id == "voidlord_archstaff" else 10, trim, 0.62)
				for i in range(24):
					var px: int = 10 + i
					var py: int = 35 - i
					_fill_rect(img, px - 1, py - 1, 3, 3, primary)
				if item_id == "voidlord_archstaff":
					_draw_rect_outline(img, 21, 5, 17, 17, trim, 2)
					_draw_shaded_rect(img, 25, 9, 9, 9, primary.lightened(0.2), trim.lightened(0.35))
				elif item_id == "pyre_conduit_staff":
					_draw_shaded_rect(img, 23, 7, 13, 13, primary, trim)
					_fill_rect(img, 27, 11, 5, 5, Color(1.0, 0.96, 0.72, 1.0))
				else:
					_draw_shaded_rect(img, 26, 10, 8, 8, trim, trim.lightened(0.35))
			"wand":
				_draw_radial_glow(img, 32, 12, 12, trim, 0.65)
				for i in range(20):
					var px: int = 12 + i
					var py: int = 33 - i
					_fill_rect(img, px, py, 2, 2, primary)
				if item_id == "elder_rift_wand":
					_fill_rect(img, 28, 8, 8, 8, primary.lightened(0.2))
					_fill_rect(img, 24, 11, 3, 3, trim)
					_fill_rect(img, 36, 11, 3, 3, trim)
				elif item_id == "glacier_wand":
					_fill_rect(img, 29, 9, 7, 7, primary)
					_fill_rect(img, 31, 5, 3, 15, trim)
					_fill_rect(img, 25, 11, 15, 3, trim)
				else:
					_fill_rect(img, 30, 10, 5, 5, trim)
			_:
				# Distinct sword silhouettes per tier!
				if item_id == "iron_shortsword":
					# Short, stubby starter iron shortsword + plain bar guard
					for i in range(17):
						var px: int = 15 + i
						var py: int = 29 - i
						_fill_rect(img, px - 1, py - 1, 3, 3, primary)
					_fill_rect(img, 11, 25, 10, 3, trim)
					_fill_rect(img, 10, 30, 4, 4, trim.darkened(0.25))
				elif item_id == "crimson_fang":
					# Curved serrated crimson sabre with horned golden guard & ruby gem
					_draw_radial_glow(img, 26, 18, 12, primary, 0.35)
					for i in range(24):
						var curve: int = int(round(sin(float(i) / 23.0 * PI) * 4.0))
						var px: int = 12 + i
						var py: int = 33 - i - curve
						_fill_rect(img, px - 1, py - 1, 4, 3, primary)
						if i % 6 == 3 and i < 20:
							_fill_rect(img, px - 2, py - 3, 2, 2, trim)
					_fill_rect(img, 8, 24, 13, 4, trim)
					_fill_rect(img, 13, 25, 3, 3, Color(1.0, 0.25, 0.35, 1.0))
					_fill_rect(img, 7, 32, 6, 5, trim)
				elif item_id == "obsidian_reaver":
					# Massive broad glowing obsidian greatsword with bat-wing guard & molten runes!
					_draw_radial_glow(img, 24, 18, 16, primary, 0.52)
					for i in range(26):
						var px: int = 11 + i
						var py: int = 33 - i
						_fill_rect(img, px - 2, py - 2, 5, 5, primary)
						if i in [7, 14, 20]:
							_fill_rect(img, px, py, 2, 2, trim.lightened(0.35))
					# Wide winged guard + ember crown pommel
					_fill_rect(img, 7, 23, 15, 4, trim)
					_fill_rect(img, 6, 20, 3, 4, trim)
					_fill_rect(img, 20, 26, 3, 4, trim)
					_fill_rect(img, 6, 32, 6, 6, trim.lightened(0.2))
				else:
					# Tempered Blade: sleek, longer knight's steel longsword with fuller highlight
					for i in range(24):
						var px: int = 11 + i
						var py: int = 33 - i
						_fill_rect(img, px - 1, py - 1, 3, 3, primary)
						img.set_pixel(clampi(px, 0, size - 1), clampi(py, 0, size - 1), primary.lightened(0.45))
					_fill_rect(img, 8, 24, 13, 3, trim)
					_fill_rect(img, 7, 32, 5, 5, trim.lightened(0.15))
	elif item_type == "ring":
		# Metallic band + glowing signet gem
		_draw_radial_glow(img, 22, 14, 11, trim, 0.50)
		_draw_rect_outline(img, 12, 16, 20, 18, primary, 4)
		_draw_rect_outline(img, 13, 17, 18, 16, primary.lightened(0.28), 1)
		_draw_shaded_rect(img, 17, 10, 10, 9, trim, trim.lightened(0.35))
		_fill_rect(img, 20, 12, 3, 3, Color(1.0, 1.0, 1.0, 0.85))
	elif item_type == "necklace":
		# Chain arc + central glowing amulet pendant
		_draw_radial_glow(img, 22, 27, 11, primary, 0.42)
		for t in range(21):
			var frac: float = float(t) / 20.0
			var px: int = 10 + int(round(frac * 24.0))
			var py: int = 10 + int(round(sin(frac * PI) * 14.0))
			_fill_rect(img, px, py, 2, 2, trim)
		_draw_shaded_rect(img, 16, 22, 12, 13, primary, trim)
		_fill_rect(img, 19, 25, 6, 6, primary.lightened(0.42))
	elif item_type == "bracelet":
		# Thick armored wrist cuff / bangle with gem studs
		_draw_radial_glow(img, 22, 22, 12, trim, 0.32)
		_draw_shaded_rect(img, 9, 15, 26, 15, primary, trim)
		_fill_rect(img, 15, 19, 14, 7, bg)
		_draw_rect_outline(img, 9, 15, 26, 15, trim, 2)
		_fill_rect(img, 19, 15, 6, 4, trim.lightened(0.38))
		_fill_rect(img, 19, 26, 6, 4, trim.lightened(0.38))
	elif item_type == "relic":
		# Glowing emblem / crown
		_draw_shaded_rect(img, 11, 16, 22, 14, primary, trim)
		_fill_rect(img, 11, 11, 5, 6, primary)
		_fill_rect(img, 19, 9, 6, 8, primary.lightened(0.15))
		_fill_rect(img, 28, 11, 5, 6, primary)
		_fill_rect(img, 19, 19, 6, 6, trim.lightened(0.3))
	else:
		# Potion / Elixir glass flask
		_fill_rect(img, 18, 7, 8, 4, Color(0.62, 0.44, 0.28, 1.0))
		_fill_rect(img, 17, 11, 10, 5, Color(0.82, 0.88, 0.95, 1.0))
		_draw_shaded_rect(img, 12, 16, 20, 20, primary, trim)
		_fill_rect(img, 15, 19, 4, 8, Color(1.0, 1.0, 1.0, 0.55))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_icon_cache[cache_key] = tex
	return tex


static func get_backpack_icon() -> ImageTexture:
	if _icon_cache.has("__backpack__"):
		return _icon_cache["__backpack__"]
	var size: int = 44
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.11, 0.11, 0.15, 1.0))
	var gold: Color = Color(1.0, 0.82, 0.25, 1.0)
	var leather: Color = Color(0.54, 0.32, 0.18, 1.0)
	_draw_rect_outline(img, 0, 0, size, size, gold, 2)
	_draw_shaded_rect(img, 10, 12, 24, 24, leather, gold)
	_draw_shaded_rect(img, 12, 10, 20, 10, leather.lightened(0.12), gold)
	_fill_rect(img, 19, 18, 6, 6, gold)
	_fill_rect(img, 10, 24, 24, 3, leather.darkened(0.3))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_icon_cache["__backpack__"] = tex
	return tex


static func get_trophy_icon(trophy_id: String, unlocked: bool) -> ImageTexture:
	var key: String = "__trophy_%s_%s" % [trophy_id, "1" if unlocked else "0"]
	if _icon_cache.has(key):
		return _icon_cache[key]

	var def: Dictionary = GameState.get_trophy_def(trophy_id)
	var accent: Color = def.get("color", Color(1.0, 0.84, 0.35, 1.0))
	var is_boss: bool = bool(def.get("is_boss", false))
	var size: int = 44
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var bg: Color = Color(0.10, 0.09, 0.14, 1.0) if unlocked else Color(0.08, 0.08, 0.11, 1.0)
	img.fill(bg)

	var primary: Color = accent if unlocked else Color(0.32, 0.34, 0.40, 1.0)
	var trim: Color = Color(1.0, 0.84, 0.32, 1.0) if (unlocked and is_boss) else primary.lightened(0.25)
	var border: Color = Color(1.0, 0.82, 0.28, 1.0) if (unlocked and is_boss) else (primary if unlocked else Color(0.24, 0.25, 0.30, 1.0))

	if unlocked:
		_draw_radial_glow(img, 22, 22, 19, accent, 0.36)
	_draw_rect_outline(img, 0, 0, size, size, border, 2)
	_draw_rect_outline(img, 2, 2, size - 4, size - 4, border.darkened(0.5), 1)

	match trophy_id:
		"boss_spider", "spider":
			_draw_shaded_rect(img, 14, 14, 16, 14, primary.darkened(0.35), primary)
			for ly in [15, 20, 25]:
				_fill_rect(img, 6, ly, 8, 2, primary)
				_fill_rect(img, 30, ly, 8, 2, primary)
			_fill_rect(img, 17, 17, 3, 3, trim)
			_fill_rect(img, 24, 17, 3, 3, trim)
			_fill_rect(img, 17, 28, 3, 7, trim)
			_fill_rect(img, 24, 28, 3, 7, trim)
		"boss_serpent":
			_draw_shaded_rect(img, 10, 11, 24, 18, primary.darkened(0.25), trim)
			_draw_shaded_rect(img, 16, 13, 12, 18, primary, trim)
			_fill_rect(img, 18, 16, 3, 3, Color(1.0, 0.88, 0.22, 1.0) if unlocked else trim)
			_fill_rect(img, 23, 16, 3, 3, Color(1.0, 0.88, 0.22, 1.0) if unlocked else trim)
			_fill_rect(img, 19, 31, 6, 6, primary.darkened(0.15))
		"boss_skeleton", "rusher":
			var bone: Color = Color(0.90, 0.86, 0.76, 1.0) if unlocked else primary
			_draw_shaded_rect(img, 13, 11, 18, 17, bone, trim)
			_draw_shaded_rect(img, 16, 27, 12, 7, bone.darkened(0.15), trim)
			_fill_rect(img, 16, 17, 4, 4, primary if unlocked else bg)
			_fill_rect(img, 24, 17, 4, 4, primary if unlocked else bg)
			if trophy_id == "boss_skeleton":
				_fill_rect(img, 8, 7, 5, 8, trim)
				_fill_rect(img, 31, 7, 5, 8, trim)
		"boss_warden", "brute":
			_draw_shaded_rect(img, 12, 13, 20, 20, Color(0.24, 0.20, 0.28, 1.0) if unlocked else primary.darkened(0.2), trim)
			_fill_rect(img, 15, 20, 14, 4, primary)
			_fill_rect(img, 8, 8, 5, 10, trim)
			_fill_rect(img, 31, 8, 5, 10, trim)
		"boss_cultist_god":
			_draw_rect_outline(img, 7, 7, 30, 30, trim, 2)
			_draw_shaded_rect(img, 14, 13, 16, 20, Color(0.20, 0.08, 0.28, 1.0) if unlocked else primary.darkened(0.25), trim)
			_fill_rect(img, 17, 19, 3, 3, primary)
			_fill_rect(img, 24, 19, 3, 3, primary)
			_fill_rect(img, 20, 14, 4, 4, trim)
		"cultist":
			_draw_shaded_rect(img, 13, 10, 18, 24, primary.darkened(0.28), trim)
			_fill_rect(img, 17, 18, 3, 3, trim)
			_fill_rect(img, 24, 18, 3, 3, trim)
		_:
			# Spawner obelisk crystal
			_draw_shaded_rect(img, 16, 8, 12, 24, primary, trim)
			_fill_rect(img, 11, 30, 22, 6, primary.darkened(0.4))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_icon_cache[key] = tex
	return tex


static func get_hero_armor_preview(weapon: Dictionary, armor: Dictionary, relic: Dictionary, cape_id: String = "", aura_id: String = "") -> ImageTexture:
	var w_id: String = str(weapon.get("id", "none"))
	var a_id: String = str(armor.get("id", "none"))
	var r_id: String = str(relic.get("id", "none"))
	var c_id: String = GameState.equipped_cape if cape_id.is_empty() else cape_id
	var au_id: String = GameState.equipped_aura if aura_id.is_empty() else aura_id
	var key: String = "%s|%s|%s|%s|%s" % [w_id, a_id, r_id, c_id, au_id]
	if _preview_cache.has(key):
		return _preview_cache[key]

	var size: int = 128
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)

	# Background gradient
	for y in range(size):
		var t: float = float(y) / float(size)
		var bg_col: Color = Color(0.10, 0.11, 0.16, 1.0).lerp(Color(0.05, 0.05, 0.08, 1.0), t)
		for x in range(size):
			img.set_pixel(x, y, bg_col)

	var cape_cfg: Dictionary = GameState.get_cape_cosmetic(c_id)
	var aura_cfg: Dictionary = GameState.get_aura_cosmetic(au_id)
	var cape_col: Color = cape_cfg["cape_color"]
	var crest_col: Color = cape_cfg["crest_color"]
	var tunic_col: Color = cape_cfg["tunic_color"]
	var visor_col: Color = aura_cfg["visor_color"]

	var armor_def: Dictionary = InventoryComponent.get_item_def(a_id)
	var has_armor: bool = not armor_def.is_empty()
	var armor_col: Color = armor_def.get("color", tunic_col)
	var trim_col: Color = armor_def.get("trim_color", Color(0.75, 0.8, 0.9, 1.0))
	var frame_col: Color = InventoryComponent.get_rarity_color(str(armor_def.get("rarity", "common"))) if has_armor else cape_col.lightened(0.25)

	# Cosmetic hero aura glow behind knight
	if au_id != "none":
		_draw_radial_glow(img, 64, 58, 56, aura_cfg["light_color"], 0.42)

	# Relic aura glow behind hero
	var relic_def: Dictionary = InventoryComponent.get_item_def(r_id)
	if not relic_def.is_empty():
		var aura: Color = relic_def.get("color", Color(1.0, 0.8, 0.3, 1.0))
		_draw_radial_glow(img, 64, 48, 42, aura, 0.30)

	# Flowing cosmetic cape hanging downward behind the shoulders
	_draw_shaded_rect(img, 32, 46, 64, 58, cape_col, cape_col.darkened(0.3))

	# Ground pedestal
	_fill_rect(img, 24, 110, 80, 10, Color(0.22, 0.22, 0.28, 1.0))
	_fill_rect(img, 20, 114, 88, 6, Color(0.16, 0.16, 0.21, 1.0))

	# Legs / greaves
	var leg_col: Color = armor_col.darkened(0.22) if has_armor else Color(0.18, 0.20, 0.28, 1.0)
	_draw_shaded_rect(img, 45, 84, 14, 26, leg_col, trim_col)
	_draw_shaded_rect(img, 69, 84, 14, 26, leg_col, trim_col)

	# Weapon held at right side
	var weapon_def: Dictionary = InventoryComponent.get_item_def(w_id)
	var blade_col: Color = weapon_def.get("color", Color(0.82, 0.86, 0.92, 1.0))
	var hilt_col: Color = weapon_def.get("trim_color", Color(0.75, 0.65, 0.35, 1.0))
	_draw_shaded_rect(img, 98, 22, 7, 56, blade_col, blade_col.lightened(0.35))
	_fill_rect(img, 92, 76, 19, 5, hilt_col)
	_fill_rect(img, 99, 81, 5, 12, hilt_col.darkened(0.3))

	# Arms
	_draw_shaded_rect(img, 28, 48, 12, 34, armor_col.darkened(0.15), trim_col)
	_draw_shaded_rect(img, 88, 48, 12, 34, armor_col.darkened(0.15), trim_col)

	# Torso / Chestplate
	_draw_shaded_rect(img, 40, 44, 48, 42, armor_col, trim_col)
	if has_armor:
		_draw_shaded_rect(img, 24, 42, 18, 18, armor_col.lightened(0.08), trim_col)
		_draw_shaded_rect(img, 86, 42, 18, 18, armor_col.lightened(0.08), trim_col)
		_fill_rect(img, 40, 76, 48, 6, trim_col)
		_fill_rect(img, 62, 46, 4, 30, trim_col)
		_fill_rect(img, 55, 54, 18, 12, trim_col.lightened(0.18))
		_fill_rect(img, 58, 57, 12, 6, armor_col.darkened(0.25))
		_fill_rect(img, 24, 55, 18, 3, trim_col)
		_fill_rect(img, 86, 55, 18, 3, trim_col)
	else:
		_fill_rect(img, 40, 75, 48, 5, Color(0.45, 0.32, 0.2, 1.0))

	# Helmet / Head + Cosmetic Crest + Visor
	var helm_col: Color = armor_col.lightened(0.05) if has_armor else Color(0.56, 0.62, 0.74, 1.0)
	_draw_shaded_rect(img, 48, 18, 32, 26, helm_col, trim_col)
	_fill_rect(img, 52, 26, 24, 8, Color(0.07, 0.08, 0.12, 1.0))
	_fill_rect(img, 54, 28, 20, 4, visor_col)
	_fill_rect(img, 61, 10, 6, 10, crest_col)

	# Relic crown/gem accent on brow
	if not relic_def.is_empty():
		var r_col: Color = relic_def.get("color", Color(1.0, 0.82, 0.22, 1.0))
		_fill_rect(img, 50, 14, 28, 4, r_col)
		_fill_rect(img, 54, 10, 4, 4, r_col.lightened(0.2))
		_fill_rect(img, 62, 8, 4, 6, r_col.lightened(0.3))
		_fill_rect(img, 70, 10, 4, 4, r_col.lightened(0.2))

	_draw_rect_outline(img, 0, 0, size, size, frame_col, 3)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_preview_cache[key] = tex
	return tex


static func _fill_rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	var iw: int = img.get_width()
	var ih: int = img.get_height()
	for y in range(maxi(0, y0), mini(ih, y0 + h)):
		for x in range(maxi(0, x0), mini(iw, x0 + w)):
			if col.a >= 0.99:
				img.set_pixel(x, y, col)
			else:
				var dst: Color = img.get_pixel(x, y)
				img.set_pixel(x, y, dst.lerp(Color(col.r, col.g, col.b, 1.0), col.a))


static func _draw_shaded_rect(img: Image, x0: int, y0: int, w: int, h: int, base: Color, trim: Color) -> void:
	var iw: int = img.get_width()
	var ih: int = img.get_height()
	for y in range(maxi(0, y0), mini(ih, y0 + h)):
		var fy: float = float(y - y0) / float(maxi(1, h - 1))
		for x in range(maxi(0, x0), mini(iw, x0 + w)):
			var fx: float = float(x - x0) / float(maxi(1, w - 1))
			if x == x0 or x == x0 + w - 1 or y == y0 or y == y0 + h - 1:
				img.set_pixel(x, y, trim.darkened(0.35))
			else:
				var highlight: float = (1.0 - absf(fx - 0.35)) * 0.25 + (1.0 - fy) * 0.18
				var c: Color = base.lightened(highlight).darkened(fy * 0.24)
				img.set_pixel(x, y, c)


static func _draw_rect_outline(img: Image, x0: int, y0: int, w: int, h: int, col: Color, thickness: int) -> void:
	_fill_rect(img, x0, y0, w, thickness, col)
	_fill_rect(img, x0, y0 + h - thickness, w, thickness, col)
	_fill_rect(img, x0, y0, thickness, h, col)
	_fill_rect(img, x0 + w - thickness, y0, thickness, h, col)


static func _draw_radial_glow(img: Image, cx: int, cy: int, radius: int, col: Color, strength: float) -> void:
	var iw: int = img.get_width()
	var ih: int = img.get_height()
	var r_sq: float = float(radius * radius)
	for y in range(maxi(0, cy - radius), mini(ih, cy + radius)):
		for x in range(maxi(0, cx - radius), mini(iw, cx + radius)):
			var dx: float = float(x - cx)
			var dy: float = float(y - cy)
			var d_sq: float = dx * dx + dy * dy
			if d_sq >= r_sq:
				continue
			var falloff: float = pow(1.0 - sqrt(d_sq) / float(radius), 2.0) * strength
			var dst: Color = img.get_pixel(x, y)
			img.set_pixel(x, y, dst.lerp(col, falloff))
