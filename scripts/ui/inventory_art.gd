class_name InventoryArt
extends RefCounted
## Generates crisp procedural 2D icons for inventory items and a live
## hero armor paperdoll preview showing the player's currently equipped gear.

static var _icon_cache: Dictionary = {}
static var _preview_cache: Dictionary = {}


static func get_item_icon(item_id: String) -> ImageTexture:
	if _icon_cache.has(item_id):
		return _icon_cache[item_id]

	var def: Dictionary = InventoryComponent.get_item_def(item_id)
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
		# Diagonal blade + hilt
		for i in range(24):
			var px: int = 11 + i
			var py: int = 33 - i
			_fill_rect(img, px - 1, py - 1, 3, 3, primary)
			img.set_pixel(clampi(px, 0, size - 1), clampi(py, 0, size - 1), primary.lightened(0.4))
		# Crossguard & pommel
		_fill_rect(img, 9, 24, 11, 3, trim)
		_fill_rect(img, 7, 32, 6, 6, trim.darkened(0.25))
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
	_icon_cache[item_id] = tex
	return tex


static func get_hero_armor_preview(weapon: Dictionary, armor: Dictionary, relic: Dictionary) -> ImageTexture:
	var w_id: String = str(weapon.get("id", "none"))
	var a_id: String = str(armor.get("id", "none"))
	var r_id: String = str(relic.get("id", "none"))
	var key: String = "%s|%s|%s" % [w_id, a_id, r_id]
	if _preview_cache.has(key):
		return _preview_cache[key]

	var size: int = 128
	var img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)

	# Background gradient (dungeon archway silhouette)
	for y in range(size):
		var t: float = float(y) / float(size)
		var bg_col: Color = Color(0.10, 0.11, 0.16, 1.0).lerp(Color(0.05, 0.05, 0.08, 1.0), t)
		for x in range(size):
			img.set_pixel(x, y, bg_col)

	var armor_def: Dictionary = InventoryComponent.get_item_def(a_id)
	var has_armor: bool = not armor_def.is_empty()
	var armor_col: Color = armor_def.get("color", Color(0.24, 0.46, 0.78, 1.0))
	var trim_col: Color = armor_def.get("trim_color", Color(0.55, 0.68, 0.85, 1.0))
	var frame_col: Color = InventoryComponent.get_rarity_color(str(armor_def.get("rarity", "common"))) if has_armor else Color(0.35, 0.4, 0.5, 1.0)

	# Relic aura glow behind hero
	var relic_def: Dictionary = InventoryComponent.get_item_def(r_id)
	if not relic_def.is_empty():
		var aura: Color = relic_def.get("color", Color(1.0, 0.8, 0.3, 1.0))
		_draw_radial_glow(img, 64, 52, 46, aura, 0.32)

	# Ground pedestal
	_fill_rect(img, 24, 110, 80, 10, Color(0.22, 0.22, 0.28, 1.0))
	_fill_rect(img, 20, 114, 88, 6, Color(0.16, 0.16, 0.21, 1.0))

	# Legs / greaves
	var leg_col: Color = armor_col.darkened(0.22) if has_armor else Color(0.18, 0.24, 0.38, 1.0)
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
		# Layered armor breastplate bands, pauldrons, and chest crest
		_draw_shaded_rect(img, 24, 42, 18, 18, armor_col.lightened(0.08), trim_col)
		_draw_shaded_rect(img, 86, 42, 18, 18, armor_col.lightened(0.08), trim_col)
		_fill_rect(img, 40, 76, 48, 6, trim_col)
		_fill_rect(img, 62, 46, 4, 30, trim_col)
		_fill_rect(img, 55, 54, 18, 12, trim_col.lightened(0.18))
		_fill_rect(img, 58, 57, 12, 6, armor_col.darkened(0.25))
		# Shoulder trim bands
		_fill_rect(img, 24, 55, 18, 3, trim_col)
		_fill_rect(img, 86, 55, 18, 3, trim_col)
	else:
		# Tunic belt when unarmored
		_fill_rect(img, 40, 75, 48, 5, Color(0.45, 0.32, 0.2, 1.0))

	# Helmet / Head + Visor
	var helm_col: Color = armor_col.lightened(0.05) if has_armor else Color(0.24, 0.48, 0.82, 1.0)
	_draw_shaded_rect(img, 48, 18, 32, 26, helm_col, trim_col)
	_fill_rect(img, 53, 27, 22, 6, Color(0.95, 0.86, 0.52, 1.0))
	if has_armor:
		_fill_rect(img, 61, 13, 6, 8, trim_col)

	# Relic crown/gem accent on brow
	if not relic_def.is_empty():
		var r_col: Color = relic_def.get("color", Color(1.0, 0.82, 0.22, 1.0))
		_fill_rect(img, 50, 13, 28, 5, r_col)
		_fill_rect(img, 54, 9, 5, 5, r_col.lightened(0.2))
		_fill_rect(img, 61, 7, 6, 7, r_col.lightened(0.3))
		_fill_rect(img, 69, 9, 5, 5, r_col.lightened(0.2))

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
