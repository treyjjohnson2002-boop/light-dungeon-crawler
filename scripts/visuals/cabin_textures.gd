class_name CabinTextures
extends RefCounted
## Generates and caches seamless procedural albedo, normal, and roughness maps
## tailored for the Home Cabin, furniture, Armory Wing, and outdoor clearing.
## All LowPolyMeshes geometry uses triplanar projection since procedural meshes
## do not emit UV coordinates.

const TEX_SIZE: int = 256

static var _cache: Dictionary = {}


static func make_textured_mat(
	kind: String,
	albedo: Color,
	uv_scale: float = 0.55,
	metallic: float = 0.0,
	roughness_scale: float = 1.0,
	normal_strength: float = 1.0,
	emission_col: Color = Color(0, 0, 0, 0),
	emission_energy: float = 0.0,
	transparent: bool = false
) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	# Grounded photorealistic PC Forward+ PBR calibration (Burley diffuse + GGX specular, zero cartoon rim)
	var pbr_albedo: Color = Color.from_hsv(
		albedo.h,
		clampf(albedo.s * 0.84, 0.0, 0.82),
		clampf(albedo.v * 0.96, 0.04, 0.95),
		albedo.a
	)
	mat.albedo_color = pbr_albedo
	mat.metallic = clampf(metallic, 0.0, 0.94)
	mat.roughness = clampf(roughness_scale, 0.20, 0.94)
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mat.rim_enabled = false
	mat.vertex_color_use_as_albedo = true
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission_col
		mat.emission_energy_multiplier = minf(emission_energy, 2.2)
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	apply_texture(mat, kind, uv_scale, normal_strength)
	return mat


static func apply_texture(
	mat: StandardMaterial3D,
	kind: String,
	uv_scale: float = 0.55,
	normal_strength: float = 1.0
) -> void:
	if mat == null:
		return
	# Prefer 2K photorealistic PBR + packed ORM texture sets on PC for stone, wood, slate, fabric & metal
	var pbr_id: String = ""
	match kind:
		"river_stone", "roof_shingles":
			pbr_id = "dungeon_stone"
		"mossy_stone", "flagstone":
			pbr_id = "mossy_flagstone"
		"oak_planks", "cabin_logs", "dark_timber", "carved_door":
			pbr_id = "aged_wood"
		"brushed_metal":
			pbr_id = "aged_gold" if (mat.albedo_color.h >= 0.05 and mat.albedo_color.h <= 0.19 and mat.albedo_color.s > 0.20) else "forged_steel"
		"woven_fabric":
			pbr_id = "woven_cloth"
		"leather":
			pbr_id = "worn_leather"
	if not pbr_id.is_empty():
		var pbr: Dictionary = RealismPass.get_pbr_set(pbr_id)
		if not pbr.is_empty():
			RealismPass.apply_pbr_set(mat, pbr_id, uv_scale * 1.15, clampf(normal_strength * 0.72, 0.35, 1.15), true)
			return
	var tex: Dictionary = _get_set(kind)
	mat.albedo_texture = tex["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = tex["normal"]
	mat.normal_scale = normal_strength
	mat.roughness_texture = tex["roughness"]
	mat.metallic_specular = 0.52 if mat.metallic > 0.3 else 0.42
	mat.uv1_triplanar = true
	mat.uv1_triplanar_sharpness = 3.2
	mat.uv1_scale = Vector3(uv_scale, uv_scale, uv_scale)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


static func _get_set(kind: String) -> Dictionary:
	if _cache.has(kind):
		return _cache[kind]
	var result: Dictionary = _generate_set(kind)
	_cache[kind] = result
	return result


static func _generate_set(kind: String) -> Dictionary:
	var size: int = TEX_SIZE
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)

	var albedo_img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough_img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var norm_strength: float = 3.0

	match kind:
		"oak_planks":
			norm_strength = 3.2
			var planks: int = 6
			var plank_h: float = float(size) / float(planks)
			for y in range(size):
				var row: int = int(floor(float(y) / plank_h))
				var ly: float = fposmod(float(y), plank_h)
				var offset_x: float = fposmod(float(row) * 0.37, 1.0) * float(size)
				for x in range(size):
					var sx: float = fposmod(float(x) + offset_x, float(size))
					var seg: int = int(floor(sx / 64.0))
					var lx: float = fposmod(sx, 64.0)
					var plank_hash: float = _hash2(row, seg, 29)
					var edge_y: float = minf(ly, plank_h - 1.0 - ly)
					var edge_x: float = minf(lx, 63.0 - lx)
					var seam: float = 1.0 if (edge_y < 1.25 or edge_x < 1.1) else 0.0
					var bevel: float = clampf(minf(edge_y, edge_x) / 3.2, 0.0, 1.0)

					var warp: float = _smooth_noise(x, y, 16, 13) * 0.45
					var grain_wave: float = sin((float(y) * 0.65 + warp * 12.0 + plank_hash * 20.0)) * 0.5 + 0.5
					var fine_grain: float = _smooth_noise(x, y, 4, 47) * 0.14
					var knot_dx: float = (lx - (16.0 + plank_hash * 32.0)) / 9.0
					var knot_dy: float = (ly - plank_h * 0.5) / 3.8
					var knot_d: float = sqrt(knot_dx * knot_dx + knot_dy * knot_dy)
					var knot: float = clampf(1.0 - knot_d, 0.0, 1.0) * 0.32

					var h: float = 0.72 + grain_wave * 0.16 + fine_grain - knot * 0.35
					h = lerpf(0.14, h, bevel)
					var tone: float = 0.80 + (plank_hash - 0.5) * 0.24 + (grain_wave - 0.5) * 0.16 + (fine_grain - 0.07) - knot * 0.45
					if seam > 0.5:
						h = 0.05
						tone = 0.34
					var r: float = clampf(tone * 1.06, 0.18, 1.0)
					var g: float = clampf(tone * 0.96, 0.14, 0.96)
					var b: float = clampf(tone * 0.84, 0.12, 0.90)
					var rough: float = clampf(0.66 + (1.0 - grain_wave) * 0.16 + seam * 0.25 + knot * 0.15, 0.48, 0.96)
					heights[y * size + x] = clampf(h, 0.0, 1.0)
					albedo_img.set_pixel(x, y, Color(r, g, b, 1.0))
					rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

		"cabin_logs":
			norm_strength = 5.4
			var courses: int = 5
			var log_h: float = float(size) / float(courses)
			for y in range(size):
				var row: int = int(floor(float(y) / log_h))
				var ly: float = fposmod(float(y), log_h) / log_h
				var log_hash: float = _hash2(row, 3, 71)
				var round_prof: float = sin(ly * PI)
				var chink: float = 1.0 if (ly < 0.075 or ly > 0.925) else 0.0
				for x in range(size):
					var warp: float = _smooth_noise(x, y, 16, 89) * 0.5
					var bark: float = sin((float(y) * 0.85 + warp * 9.0 + log_hash * 14.0)) * 0.5 + 0.5
					var streaks: float = _smooth_noise(x, y, 8, 107) * 0.22
					var grain: float = (_hash2(x, y, 139) - 0.5) * 0.09
					var h: float = 0.08
					var r: float = 0.72
					var g: float = 0.68
					var b: float = 0.60
					var rough: float = 0.95
					if chink < 0.5:
						h = 0.18 + round_prof * 0.68 + bark * 0.08 + streaks * 0.12
						var shade: float = 0.62 + round_prof * 0.34 + (log_hash - 0.5) * 0.16 + (bark - 0.5) * 0.14 + grain
						r = clampf(shade * 1.05, 0.20, 1.0)
						g = clampf(shade * 0.94, 0.16, 0.95)
						b = clampf(shade * 0.84, 0.12, 0.88)
						rough = clampf(0.76 + (1.0 - round_prof) * 0.16 + absf(grain) * 0.25, 0.58, 0.96)
					heights[y * size + x] = clampf(h, 0.0, 1.0)
					albedo_img.set_pixel(x, y, Color(r, g, b, 1.0))
					rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

		"dark_timber":
			norm_strength = 3.8
			for y in range(size):
				for x in range(size):
					var coarse: float = _smooth_noise(x, y, 16, 151)
					var stretch: float = _smooth_noise(x, int(y / 2), 8, 179)
					var adze: float = sin(float(x) * 0.24 + coarse * 6.0) * 0.08
					var fiber: float = sin(float(y) * 0.95 + stretch * 10.0) * 0.5 + 0.5
					var grain: float = (_hash2(x, y, 211) - 0.5) * 0.10
					var h: float = clampf(0.38 + fiber * 0.28 + stretch * 0.20 + adze, 0.08, 0.96)
					var lum: float = clampf(0.68 + fiber * 0.22 + (coarse - 0.5) * 0.20 + grain, 0.34, 1.0)
					var rough: float = clampf(0.74 + (1.0 - fiber) * 0.16 + absf(grain) * 0.22, 0.55, 0.96)
					heights[y * size + x] = h
					albedo_img.set_pixel(x, y, Color(clampf(lum * 1.04, 0.0, 1.0), clampf(lum * 0.95, 0.0, 1.0), clampf(lum * 0.86, 0.0, 1.0), 1.0))
					rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

		"roof_shingles":
			norm_strength = 4.6
			var rows: int = 6
			var cols: int = 4
			var rh: float = float(size) / float(rows)
			var cw: float = float(size) / float(cols)
			for y in range(size):
				var row: int = int(floor(float(y) / rh))
				var ly: float = fposmod(float(y), rh) / rh
				var ox: float = 0.5 * cw if (row % 2 == 1) else 0.0
				for x in range(size):
					var sx: float = fposmod(float(x) + ox, float(size))
					var col: int = int(floor(sx / cw))
					var lx: float = fposmod(sx, cw)
					var sh_hash: float = _hash2(col, row, 251)
					var side_gap: float = minf(lx, cw - 1.0 - lx)
					var is_gap: float = 1.0 if (side_gap < 1.3 or ly < 0.09) else 0.0
					var lichen: float = clampf((_smooth_noise(x, y, 8, 283) - 0.72) * 3.2, 0.0, 1.0) * 0.35
					var grain: float = (_hash2(x, y, 307) - 0.5) * 0.12
					var h: float = 0.10 if is_gap > 0.5 else clampf(0.32 + (1.0 - ly) * 0.54 + (sh_hash - 0.5) * 0.12 + grain * 0.4, 0.12, 0.98)
					var lum: float = 0.34 if is_gap > 0.5 else clampf(0.68 + (1.0 - ly) * 0.22 + (sh_hash - 0.5) * 0.24 + grain, 0.28, 1.0)
					var r: float = lerpf(lum * 1.02, lum * 0.76, lichen)
					var g: float = lerpf(lum * 0.96, lum * 1.06, lichen)
					var b: float = lerpf(lum * 0.92, lum * 0.78, lichen)
					var rough: float = clampf(0.80 + is_gap * 0.15 + lichen * 0.12, 0.62, 0.98)
					heights[y * size + x] = h
					albedo_img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0))
					rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

		"river_stone":
			norm_strength = 5.0
			var stone_rows: int = 4
			var stone_cols: int = 4
			var cell_h: float = float(size) / float(stone_rows)
			var cell_w: float = float(size) / float(stone_cols)
			for y in range(size):
				for x in range(size):
					var wx: float = float(x) + (_smooth_noise(x, y, 16, 331) - 0.5) * 9.0
					var wy: float = float(y) + (_smooth_noise(x, y, 16, 359) - 0.5) * 9.0
					var row: int = int(floor(wy / cell_h))
					var ox: float = 0.5 * cell_w if (posmod(row, 2) == 1) else 0.0
					var sx: float = fposmod(wx + ox, float(size))
					var sy: float = fposmod(wy, float(size))
					var col: int = posmod(int(floor(sx / cell_w)), stone_cols)
					var r_idx: int = posmod(int(floor(sy / cell_h)), stone_rows)
					var lx: float = (fposmod(sx, cell_w) / cell_w - 0.5) * 2.0
					var ly: float = (fposmod(sy, cell_h) / cell_h - 0.5) * 2.0
					var stone_hash: float = _hash2(col, r_idx, 389)
					var d: float = sqrt(lx * lx * 0.94 + ly * ly * 1.12)
					var mortar: float = smoothstep(0.76, 0.96, d)
					var dome: float = clampf(1.0 - d * d * 0.72, 0.12, 1.0)
					var speck: float = (_hash2(x, y, 409) - 0.5) * 0.12 + (_smooth_noise(x, y, 8, 431) - 0.5) * 0.14
					var h: float = lerpf(dome * (0.78 + stone_hash * 0.20) + speck * 0.2, 0.08, mortar)
					var lum: float = lerpf(0.76 + (stone_hash - 0.5) * 0.28 + speck, 0.30, mortar)
					var r: float = clampf(lum * (1.0 + (stone_hash - 0.5) * 0.08), 0.14, 1.0)
					var g: float = clampf(lum * 0.99, 0.14, 0.98)
					var b: float = clampf(lum * (0.98 - (stone_hash - 0.5) * 0.06), 0.14, 0.98)
					var rough: float = clampf(lerpf(0.68 + stone_hash * 0.14, 0.96, mortar), 0.48, 0.98)
					heights[y * size + x] = clampf(h, 0.0, 1.0)
					albedo_img.set_pixel(x, y, Color(r, g, b, 1.0))
					rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

		"woven_fabric":
			norm_strength = 2.6
			for y in range(size):
				for x in range(size):
					var warp: float = sin(float(x) * PI * 0.5) * 0.5 + 0.5
					var weft: float = sin(float(y) * PI * 0.5) * 0.5 + 0.5
					var checker: int = (int(x / 2) + int(y / 2)) % 2
					var thread: float = warp if checker == 0 else weft
					var brocade_x: float = absf(fposmod(float(x), 32.0) / 32.0 - 0.5)
					var brocade_y: float = absf(fposmod(float(y), 32.0) / 32.0 - 0.5)
					var diamond: float = clampf(1.0 - absf((brocade_x + brocade_y) - 0.34) / 0.055, 0.0, 1.0) * 0.25
					var fuzzy: float = (_hash2(x, y, 461) - 0.5) * 0.07
					var h: float = clampf(0.38 + thread * 0.42 + diamond * 0.22 + fuzzy, 0.15, 0.96)
					var lum: float = clampf(0.78 + thread * 0.16 + diamond * 0.24 + fuzzy, 0.54, 1.0)
					var rough: float = clampf(0.86 + (1.0 - thread) * 0.09 + absf(fuzzy) * 0.2, 0.78, 0.97)
					heights[y * size + x] = h
					albedo_img.set_pixel(x, y, Color(lum, lum, lum, 1.0))
					rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

		"tufted_leather":
			norm_strength = 2.4
			for y in range(size):
				for x in range(size):
					var pebble: float = _smooth_noise(x, y, 4, 499)
					var crease: float = absf(_smooth_noise(x, y, 16, 521) - 0.5)
					var fold: float = clampf(1.0 - crease / 0.06, 0.0, 1.0) * 0.24
					var grain: float = (_hash2(x, y, 547) - 0.5) * 0.06
					var h: float = clampf(0.46 + pebble * 0.38 - fold + grain, 0.14, 0.96)
					var lum: float = clampf(0.78 + pebble * 0.18 - fold * 0.42 + grain, 0.44, 1.0)
					var rough: float = clampf(0.54 + (1.0 - pebble) * 0.14 + fold * 0.24, 0.42, 0.80)
					heights[y * size + x] = h
					albedo_img.set_pixel(x, y, Color(clampf(lum * 1.03, 0.0, 1.0), clampf(lum * 0.98, 0.0, 1.0), clampf(lum * 0.94, 0.0, 1.0), 1.0))
					rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

		"brushed_metal":
			norm_strength = 2.2
			for y in range(size):
				for x in range(size):
					var brush: float = _smooth_noise(x, int(y / 2), 8, 577) * 0.38 + _hash2(x, int(y / 3), 593) * 0.16
					var dimple: float = _smooth_noise(x, y, 16, 617)
					var h: float = clampf(0.48 + brush * 0.22 + (dimple - 0.5) * 0.28, 0.15, 0.95)
					var lum: float = clampf(0.84 + (brush - 0.24) * 0.24 + (dimple - 0.5) * 0.14, 0.62, 1.0)
					var rough: float = clampf(0.24 + (1.0 - brush) * 0.16 + absf(dimple - 0.5) * 0.14, 0.18, 0.50)
					heights[y * size + x] = h
					albedo_img.set_pixel(x, y, Color(lum, lum, lum, 1.0))
					rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

		"parchment":
			norm_strength = 1.6
			for y in range(size):
				var rule_line: float = 1.0 if (y > 16 and y < size - 16 and posmod(y, 12) == 0) else 0.0
				for x in range(size):
					var fiber: float = _smooth_noise(x, y, 8, 643)
					var stain: float = _smooth_noise(x, y, 32, 661)
					var ink_dash: float = 0.0
					if rule_line > 0.5 and x > 14 and x < size - 18 and _smooth_noise(x, y, 4, 683) > 0.32:
						ink_dash = 0.38
					var grain: float = (_hash2(x, y, 701) - 0.5) * 0.07
					var h: float = clampf(0.50 + fiber * 0.26 + grain, 0.25, 0.90)
					var lum: float = clampf(0.86 + (fiber - 0.5) * 0.14 - stain * 0.12 - ink_dash + grain, 0.38, 1.0)
					var rough: float = clampf(0.86 + absf(grain) * 0.2, 0.78, 0.96)
					heights[y * size + x] = h
					albedo_img.set_pixel(x, y, Color(clampf(lum * 1.02, 0.0, 1.0), clampf(lum * 0.98, 0.0, 1.0), clampf(lum * 0.88, 0.0, 1.0), 1.0))
					rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

		"pine_foliage":
			norm_strength = 3.6
			for y in range(size):
				for x in range(size):
					var cluster: float = _smooth_noise(x, y, 8, 733)
					var needle: float = _smooth_noise(x, y, 4, 757)
					var grit: float = (_hash2(x, y, 773) - 0.5) * 0.18
					var h: float = clampf(0.24 + cluster * 0.44 + needle * 0.28 + grit * 0.3, 0.08, 0.98)
					var lum: float = clampf(0.56 + cluster * 0.32 + needle * 0.18 + grit, 0.28, 1.0)
					var r: float = clampf(lum * 0.86, 0.0, 1.0)
					var g: float = clampf(lum * 1.06, 0.0, 1.0)
					var b: float = clampf(lum * 0.82, 0.0, 1.0)
					var rough: float = clampf(0.78 + (1.0 - h) * 0.16, 0.65, 0.96)
					heights[y * size + x] = h
					albedo_img.set_pixel(x, y, Color(r, g, b, 1.0))
					rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

		"meadow_grass":
			norm_strength = 2.8
			for y in range(size):
				for x in range(size):
					var patch: float = _smooth_noise(x, y, 24, 809)
					var tufts: float = _smooth_noise(x, y, 6, 829)
					var blade: float = (_hash2(x, y, 853) - 0.5) * 0.16
					var flower_hit: bool = _hash2(x, y, 877) > 0.992 and patch > 0.48
					var h: float = clampf(0.28 + patch * 0.28 + tufts * 0.34 + blade * 0.25, 0.08, 0.96)
					var lum: float = clampf(0.62 + patch * 0.24 + tufts * 0.20 + blade, 0.30, 1.0)
					var r: float = clampf(lum * 0.88, 0.0, 1.0)
					var g: float = clampf(lum * 1.08, 0.0, 1.0)
					var b: float = clampf(lum * 0.80, 0.0, 1.0)
					if flower_hit:
						r = 0.96
						g = 0.88
						b = 0.54
					var rough: float = clampf(0.84 + (1.0 - h) * 0.12, 0.72, 0.98)
					heights[y * size + x] = h
					albedo_img.set_pixel(x, y, Color(r, g, b, 1.0))
					rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

		"carved_door":
			norm_strength = 3.8
			var d_planks: int = 5
			var dp_w: float = float(size) / float(d_planks)
			for y in range(size):
				var fy: float = float(y) / float(size)
				for x in range(size):
					var fx: float = float(x) / float(size)
					var col: int = int(floor(float(x) / dp_w))
					var lx: float = fposmod(float(x), dp_w)
					var edge_x: float = minf(lx, dp_w - 1.0 - lx)
					var ph: float = _hash2(col, 7, 911)
					var warp: float = _smooth_noise(x, y, 16, 929) * 0.45
					var grain_w: float = sin(float(x) * 0.85 + warp * 10.0 + ph * 16.0) * 0.5 + 0.5
					var fine: float = _smooth_noise(int(x * 2), int(y / 2), 6, 947) * 0.14
					var seam: float = 1.0 if edge_x < 1.25 else 0.0
					var bevel: float = clampf(edge_x / 3.0, 0.0, 1.0)

					# Carved recessed gothic-style panel frame & subtle gilded filigree inlay
					var bx: float = minf(fx, 1.0 - fx)
					var by: float = minf(fy, 1.0 - fy)
					var is_stile: bool = (bx < 0.09 or by < 0.08 or absf(fy - 0.52) < 0.045)
					var px_d: float = absf(fx - 0.5)
					var py_d: float = absf(fposmod(fy, 0.5) - 0.25)
					var is_inlay: bool = (
						(absf(px_d - 0.31) < 0.018 and py_d < 0.145)
						or (absf(py_d - 0.14) < 0.016 and px_d < 0.32)
					)

					var h: float = lerpf(0.14, 0.64 + grain_w * 0.18 + fine, bevel)
					var tone: float = 0.78 + (ph - 0.5) * 0.18 + (grain_w - 0.5) * 0.18 + (fine - 0.07)
					if seam > 0.5:
						h = 0.06
						tone = 0.28
					var r: float = clampf(tone * 1.06, 0.16, 1.0)
					var g: float = clampf(tone * 0.90, 0.12, 0.96)
					var b: float = clampf(tone * 0.74, 0.10, 0.88)
					var rough: float = clampf(0.58 + (1.0 - grain_w) * 0.16 + seam * 0.24, 0.42, 0.94)
					if is_stile:
						h = 0.84 + grain_w * 0.08
						r = clampf(r * 0.84, 0.12, 0.95)
						g = clampf(g * 0.80, 0.10, 0.90)
						b = clampf(b * 0.78, 0.08, 0.86)
						rough = 0.54
					elif is_inlay:
						h = 0.88
						r = 0.98
						g = 0.82
						b = 0.42
						rough = 0.30
					heights[y * size + x] = clampf(h, 0.0, 1.0)
					albedo_img.set_pixel(x, y, Color(r, g, b, 1.0))
					rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

		_:
			for y in range(size):
				for x in range(size):
					heights[y * size + x] = 0.5
					albedo_img.set_pixel(x, y, Color.WHITE)
					rough_img.set_pixel(x, y, Color(0.8, 0.8, 0.8, 1.0))

	albedo_img.generate_mipmaps()
	rough_img.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo_img),
		"roughness": ImageTexture.create_from_image(rough_img),
		"normal": _build_normal_texture(heights, size, norm_strength),
	}


static func _smooth_noise(x: int, y: int, cell: int, seed_val: int) -> float:
	var c: int = maxi(1, cell)
	var gx: int = int(floor(float(x) / float(c)))
	var gy: int = int(floor(float(y) / float(c)))
	var fx: float = float(x - gx * c) / float(c)
	var fy: float = float(y - gy * c) / float(c)
	var sx: float = fx * fx * (3.0 - 2.0 * fx)
	var sy: float = fy * fy * (3.0 - 2.0 * fy)
	var wrap: int = maxi(1, TEX_SIZE / c)
	var x0: int = posmod(gx, wrap)
	var x1: int = posmod(gx + 1, wrap)
	var y0: int = posmod(gy, wrap)
	var y1: int = posmod(gy + 1, wrap)
	var n00: float = _hash2(x0, y0, seed_val)
	var n10: float = _hash2(x1, y0, seed_val)
	var n01: float = _hash2(x0, y1, seed_val)
	var n11: float = _hash2(x1, y1, seed_val)
	var nx0: float = lerpf(n00, n10, sx)
	var nx1: float = lerpf(n01, n11, sx)
	return lerpf(nx0, nx1, sy)


static func _build_normal_texture(heights: PackedFloat32Array, size: int, strength: float) -> ImageTexture:
	var normal_img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		var ym: int = (y - 1 + size) % size
		var yp: int = (y + 1) % size
		for x in range(size):
			var xm: int = (x - 1 + size) % size
			var xp: int = (x + 1) % size
			var dx: float = (heights[y * size + xp] - heights[y * size + xm]) * strength
			var dy: float = (heights[yp * size + x] - heights[ym * size + x]) * strength
			var n: Vector3 = Vector3(-dx, -dy, 1.0).normalized()
			var h_val: float = clampf(heights[y * size + x], 0.0, 1.0)
			normal_img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, h_val))
	normal_img.generate_mipmaps()
	return ImageTexture.create_from_image(normal_img)


static func _hash2(x: int, y: int, seed_val: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_val * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0
