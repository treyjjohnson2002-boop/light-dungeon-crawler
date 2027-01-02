class_name DungeonTextures
extends RefCounted
## Generates and caches seamless procedural albedo, normal, and roughness maps
## across progressive architectural themes (Cave -> Ruins -> Fortress -> Citadel),
## including custom patterned Ceiling Art (cavern mineral vaults, timber coffers,
## ribbed fortress vaults, and gilded citadel fresco rosettes).

const WALL_CUTOUT_SHADER: Shader = preload("res://scripts/dungeon/wall_cutout.gdshader")
const PROP_CUTOUT_SHADER: Shader = preload("res://scripts/dungeon/prop_cutout.gdshader")

static var _cache: Dictionary = {}
static var _cutout_materials: Array = [] # Array of WeakRef to ShaderMaterial
static var _last_cam_pos: Vector3 = Vector3(0.0, 10.0, 17.0)
static var _last_player_pos: Vector3 = Vector3(0.0, 1.0, 9.0)
static var _last_cutout_enabled: bool = true
static var _has_focus_update: bool = false


static func _register_cutout_material(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("cutout_cam_pos", _last_cam_pos)
	mat.set_shader_parameter("cutout_player_pos", _last_player_pos)
	mat.set_shader_parameter("cutout_enabled", 1.0 if _last_cutout_enabled else 0.0)
	_cutout_materials.append(weakref(mat))


static func create_cutout_wall_material(
	tint: Color,
	scale_factor: float = 0.48,
	metallic: float = 0.0,
	theme_id: String = "fortress",
	cam_near_fade: float = 2.8,
	self_illum: float = 0.0,
	is_ceiling_prop: bool = false
) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WALL_CUTOUT_SHADER
	apply_cutout_wall_theme(mat, tint, theme_id, scale_factor, metallic, cam_near_fade, self_illum, is_ceiling_prop)
	_register_cutout_material(mat)
	return mat


static func apply_cutout_wall_theme(
	mat: ShaderMaterial,
	tint: Color,
	theme_id: String = "fortress",
	scale_factor: float = 0.48,
	metallic: float = 0.0,
	cam_near_fade: float = 2.8,
	self_illum: float = 0.0,
	is_ceiling_prop: bool = false
) -> void:
	if mat == null:
		return
	var tex: Dictionary = _get_texture_set("wall", theme_id)
	mat.set_shader_parameter("albedo_tex", tex["albedo"])
	mat.set_shader_parameter("normal_tex", tex["normal"])
	mat.set_shader_parameter("roughness_tex", tex.get("orm", tex["roughness"]))
	mat.set_shader_parameter("use_orm", 1.0 if tex.has("orm") else 0.0)
	if tex.has("height"):
		mat.set_shader_parameter("height_tex", tex["height"])
		mat.set_shader_parameter("use_height_tex", 1.0)
	else:
		mat.set_shader_parameter("use_height_tex", 0.0)
	mat.set_shader_parameter("wetness", 0.34 if theme_id in ["cave", "ruins"] else 0.20)
	mat.set_shader_parameter("albedo_color", tint)
	mat.set_shader_parameter("uv_scale", scale_factor)
	mat.set_shader_parameter("normal_strength", 0.92 if theme_id == "cave" else 0.84)
	mat.set_shader_parameter("parallax_depth", 0.028 if theme_id != "cave" else 0.024)
	mat.set_shader_parameter("metallic_val", metallic)
	mat.set_shader_parameter("cam_near_fade", cam_near_fade)
	mat.set_shader_parameter("self_illumination", self_illum)
	mat.set_shader_parameter("ceiling_prop", 1.0 if is_ceiling_prop else 0.0)


static func create_cutout_door_material(
	tint: Color,
	scale_factor: float = 0.42,
	metallic: float = 0.18,
	theme_id: String = "fortress",
	cam_near_fade: float = 2.8,
	self_illum: float = 0.0
) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WALL_CUTOUT_SHADER
	apply_cutout_door_theme(mat, tint, theme_id, scale_factor, metallic, cam_near_fade, self_illum)
	_register_cutout_material(mat)
	return mat


static func apply_cutout_door_theme(
	mat: ShaderMaterial,
	tint: Color,
	theme_id: String = "fortress",
	scale_factor: float = 0.42,
	metallic: float = 0.18,
	cam_near_fade: float = 2.8,
	self_illum: float = 0.0
) -> void:
	if mat == null:
		return
	var tex: Dictionary = _get_texture_set("door", theme_id)
	mat.set_shader_parameter("albedo_tex", tex["albedo"])
	mat.set_shader_parameter("normal_tex", tex["normal"])
	mat.set_shader_parameter("roughness_tex", tex.get("orm", tex["roughness"]))
	mat.set_shader_parameter("use_orm", 1.0 if tex.has("orm") else 0.0)
	if tex.has("height"):
		mat.set_shader_parameter("height_tex", tex["height"])
		mat.set_shader_parameter("use_height_tex", 1.0)
	else:
		mat.set_shader_parameter("use_height_tex", 0.0)
	mat.set_shader_parameter("wetness", 0.10)
	mat.set_shader_parameter("albedo_color", tint)
	mat.set_shader_parameter("uv_scale", scale_factor)
	mat.set_shader_parameter("normal_strength", 0.88)
	mat.set_shader_parameter("parallax_depth", 0.022)
	mat.set_shader_parameter("metallic_val", metallic)
	mat.set_shader_parameter("cam_near_fade", cam_near_fade)
	mat.set_shader_parameter("self_illumination", self_illum)
	mat.set_shader_parameter("ceiling_prop", 0.0)


static func create_cutout_prop_material(
	albedo: Color,
	metallic: float = 0.0,
	roughness: float = 0.72,
	emission_col: Color = Color(0.0, 0.0, 0.0, 1.0),
	emission_energy: float = 0.0,
	cam_near_fade: float = 2.8,
	is_ceiling_prop: bool = false
) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = PROP_CUTOUT_SHADER
	mat.set_shader_parameter("albedo_color", albedo)
	mat.set_shader_parameter("metallic_val", metallic)
	mat.set_shader_parameter("roughness_val", roughness)
	mat.set_shader_parameter("emission_color", emission_col)
	mat.set_shader_parameter("emission_energy", emission_energy)
	mat.set_shader_parameter("cam_near_fade", cam_near_fade)
	mat.set_shader_parameter("ceiling_prop", 1.0 if is_ceiling_prop else 0.0)
	_register_cutout_material(mat)
	return mat


static func create_ceiling_art_material(
	tint: Color,
	theme_id: String = "fortress",
	scale_factor: float = 0.22
) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WALL_CUTOUT_SHADER
	apply_ceiling_art_theme(mat, tint, theme_id, scale_factor)
	_register_cutout_material(mat)
	return mat


static func apply_ceiling_art_theme(
	mat: ShaderMaterial,
	tint: Color,
	theme_id: String = "fortress",
	scale_factor: float = 0.22
) -> void:
	if mat == null:
		return
	var tex: Dictionary = _get_texture_set("ceiling", theme_id)
	mat.set_shader_parameter("albedo_tex", tex["albedo"])
	mat.set_shader_parameter("normal_tex", tex["normal"])
	mat.set_shader_parameter("roughness_tex", tex["roughness"])
	mat.set_shader_parameter("albedo_color", tint)
	mat.set_shader_parameter("uv_scale", scale_factor)
	mat.set_shader_parameter("normal_strength", 1.25)
	mat.set_shader_parameter("parallax_depth", 0.022)
	mat.set_shader_parameter("metallic_val", 0.12 if theme_id == "citadel" else 0.04)
	mat.set_shader_parameter("cam_near_fade", 4.5)
	mat.set_shader_parameter("self_illumination", 0.16)
	mat.set_shader_parameter("ceiling_prop", 1.0)


static func set_material_tint(mat: Material, tint: Color) -> void:
	if mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("albedo_color", tint)
	elif mat is StandardMaterial3D:
		(mat as StandardMaterial3D).albedo_color = tint


static func set_material_emission(mat: Material, emission_col: Color, energy: float = -1.0) -> void:
	if mat is ShaderMaterial:
		var sm: ShaderMaterial = mat as ShaderMaterial
		sm.set_shader_parameter("emission_color", emission_col)
		if energy >= 0.0:
			sm.set_shader_parameter("emission_energy", energy)
	elif mat is StandardMaterial3D:
		var std: StandardMaterial3D = mat as StandardMaterial3D
		std.emission = emission_col
		if energy >= 0.0:
			std.emission_energy_multiplier = energy


static func update_cutout_focus(cam_pos: Vector3, player_pos: Vector3, enabled: bool = true) -> void:
	if _has_focus_update and enabled == _last_cutout_enabled:
		if cam_pos.distance_squared_to(_last_cam_pos) < 0.000025 and player_pos.distance_squared_to(_last_player_pos) < 0.000025:
			return
	_last_cam_pos = cam_pos
	_last_player_pos = player_pos
	_last_cutout_enabled = enabled
	_has_focus_update = true

	var en_val: float = 1.0 if enabled else 0.0
	var alive: Array = []
	for wr in _cutout_materials:
		if wr is WeakRef:
			var ref = (wr as WeakRef).get_ref()
			if ref != null and ref is ShaderMaterial:
				var sm: ShaderMaterial = ref as ShaderMaterial
				sm.set_shader_parameter("cutout_cam_pos", cam_pos)
				sm.set_shader_parameter("cutout_player_pos", player_pos)
				sm.set_shader_parameter("cutout_enabled", en_val)
				alive.append(wr)
	_cutout_materials = alive


static func apply_floor_texture(mat: StandardMaterial3D, theme_id: String = "fortress") -> void:
	if mat == null:
		return
	var tex: Dictionary = _get_texture_set("floor", theme_id)
	mat.albedo_texture = tex["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = tex["normal"]
	mat.normal_scale = 0.85 if theme_id == "cave" else 0.92
	if tex.has("orm"):
		mat.ao_enabled = true
		mat.ao_texture = tex["orm"]
		mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.ao_light_affect = 0.78
		mat.roughness = 1.0
		mat.roughness_texture = tex["orm"]
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.metallic = 0.0
		mat.metallic_texture = tex["orm"]
		mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	else:
		mat.roughness = 0.72
		mat.roughness_texture = tex["roughness"]
	# Subtle damp dungeon floor sheen for SSR & brazier specular reflections (PC only)
	if not (GameState.is_mobile_platform() or GameState.is_web_platform()):
		mat.clearcoat_enabled = true
		mat.clearcoat = 0.24 if theme_id in ["cave", "ruins"] else 0.14
		mat.clearcoat_roughness = 0.28
	mat.metallic_specular = 0.54
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mat.uv1_triplanar = true
	mat.uv1_triplanar_sharpness = 3.2
	var scale_val: float = 0.24 if theme_id == "cave" else 0.34
	mat.uv1_scale = Vector3(scale_val, scale_val, scale_val)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


static func apply_wall_texture(mat: StandardMaterial3D, scale_factor: float = 0.48, theme_id: String = "fortress") -> void:
	if mat == null:
		return
	var tex: Dictionary = _get_texture_set("wall", theme_id)
	mat.albedo_texture = tex["albedo"]
	mat.normal_enabled = true
	mat.normal_texture = tex["normal"]
	mat.normal_scale = 0.88
	if tex.has("orm"):
		mat.ao_enabled = true
		mat.ao_texture = tex["orm"]
		mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		mat.ao_light_affect = 0.75
		mat.roughness = 1.0
		mat.roughness_texture = tex["orm"]
		mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		mat.metallic = 0.0
		mat.metallic_texture = tex["orm"]
		mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	else:
		mat.roughness = 0.76
		mat.roughness_texture = tex["roughness"]
	mat.metallic_specular = 0.50
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mat.uv1_triplanar = true
	mat.uv1_triplanar_sharpness = 3.2
	mat.uv1_scale = Vector3(scale_factor, scale_factor, scale_factor)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


const TEX_SIZE: int = 256


static func prewarm_surface(surface: String, theme_id: String = "cave") -> void:
	_get_texture_set(surface, theme_id)


static func _get_texture_set(surface: String, theme_id: String) -> Dictionary:
	var norm_theme: String = theme_id
	if not (norm_theme in ["cave", "ruins", "fortress", "citadel", "glacier", "volcano", "sanctum"]):
		norm_theme = "fortress"
	var key: String = "%s_%s" % [surface, norm_theme]
	if _cache.has(key):
		return _cache[key]

	var result: Dictionary = {}
	# Prefer 2K PBR PNG texture sets (Albedo + Normal + packed ORM + Height) for flagstones, masonry & timber doors
	if surface == "floor" and norm_theme in ["cave", "ruins", "fortress", "citadel", "sanctum"]:
		var floor_pbr: Dictionary = RealismPass.get_pbr_set("mossy_flagstone")
		if floor_pbr.is_empty():
			floor_pbr = RealismPass.get_pbr_set("dungeon_stone")
		if not floor_pbr.is_empty():
			result = {
				"albedo": floor_pbr["albedo"],
				"normal": floor_pbr["normal"],
				"roughness": floor_pbr["orm"],
				"orm": floor_pbr["orm"],
			}
			if floor_pbr.has("height"):
				result["height"] = floor_pbr["height"]
	elif surface == "wall" and norm_theme in ["cave", "ruins", "fortress", "citadel", "sanctum"]:
		var stone_pbr: Dictionary = RealismPass.get_pbr_set("dungeon_stone")
		if not stone_pbr.is_empty():
			result = {
				"albedo": stone_pbr["albedo"],
				"normal": stone_pbr["normal"],
				"roughness": stone_pbr["orm"],
				"orm": stone_pbr["orm"],
			}
			if stone_pbr.has("height"):
				result["height"] = stone_pbr["height"]
	elif surface == "wall" and norm_theme == "volcano":
		var obs_pbr: Dictionary = RealismPass.get_pbr_set("dark_obsidian")
		if not obs_pbr.is_empty():
			result = {
				"albedo": obs_pbr["albedo"],
				"normal": obs_pbr["normal"],
				"roughness": obs_pbr["orm"],
				"orm": obs_pbr["orm"],
			}
			if obs_pbr.has("height"):
				result["height"] = obs_pbr["height"]
	elif surface == "door" and norm_theme in ["cave", "ruins", "fortress", "citadel", "sanctum"]:
		var wood_pbr: Dictionary = RealismPass.get_pbr_set("aged_wood")
		if not wood_pbr.is_empty():
			result = {
				"albedo": wood_pbr["albedo"],
				"normal": wood_pbr["normal"],
				"roughness": wood_pbr["orm"],
				"orm": wood_pbr["orm"],
			}
			if wood_pbr.has("height"):
				result["height"] = wood_pbr["height"]

	if result.is_empty():
		match surface:
			"floor":
				result = _generate_floor_set(norm_theme)
			"ceiling":
				result = _generate_ceiling_art_set(norm_theme)
			"door":
				result = _generate_door_set(norm_theme)
			_:
				result = _generate_wall_set(norm_theme)
	_cache[key] = result
	return result


static func _generate_floor_set(theme_id: String) -> Dictionary:
	var size: int = TEX_SIZE
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)

	var albedo_img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough_img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)

	if theme_id == "glacier":
		for y in range(size):
			for x in range(size):
				var coarse: float = _smooth_noise(x, y, 20, 31)
				var crack: float = absf(_smooth_noise(x, y, 10, 73) - 0.5)
				var seam: float = clampf(1.0 - crack / 0.045, 0.0, 1.0)
				var h: float = clampf(0.45 + coarse * 0.42 - seam * 0.35, 0.08, 0.98)
				var r: float = lerpf(0.68, 0.92, h) - seam * 0.14
				var g: float = lerpf(0.84, 0.98, h) - seam * 0.06
				var b: float = lerpf(0.95, 1.0, h)
				var rough: float = clampf(0.24 + seam * 0.45 + (1.0 - coarse) * 0.18, 0.16, 0.85)
				heights[y * size + x] = h
				albedo_img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0))
				rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))
		albedo_img.generate_mipmaps()
		rough_img.generate_mipmaps()
		return {
			"albedo": ImageTexture.create_from_image(albedo_img),
			"roughness": ImageTexture.create_from_image(rough_img),
			"normal": _build_normal_texture(heights, size, 3.4),
		}
	elif theme_id == "volcano":
		for y in range(size):
			for x in range(size):
				var coarse: float = _smooth_noise(x, y, 18, 59)
				var vein: float = absf(_smooth_noise(x, y, 14, 131) - 0.5)
				var lava: float = clampf(1.0 - vein / 0.042, 0.0, 1.0)
				var h: float = clampf(0.50 + coarse * 0.34 - lava * 0.38, 0.06, 0.98)
				var r: float = lerpf(0.32 + coarse * 0.14, 1.0, lava)
				var g: float = lerpf(0.28 + coarse * 0.12, 0.52, lava)
				var b: float = lerpf(0.28 + coarse * 0.10, 0.14, lava)
				var rough: float = clampf(lerpf(0.82, 0.25, lava), 0.20, 0.96)
				heights[y * size + x] = h
				albedo_img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0))
				rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))
		albedo_img.generate_mipmaps()
		rough_img.generate_mipmaps()
		return {
			"albedo": ImageTexture.create_from_image(albedo_img),
			"roughness": ImageTexture.create_from_image(rough_img),
			"normal": _build_normal_texture(heights, size, 3.6),
		}
	elif theme_id == "sanctum":
		for y in range(size):
			for x in range(size):
				var coarse: float = _smooth_noise(x, y, 16, 47)
				var tile_x: float = fposmod(float(x), 32.0)
				var tile_y: float = fposmod(float(y), 32.0)
				var edge: float = minf(minf(tile_x, 31.0 - tile_x), minf(tile_y, 31.0 - tile_y))
				var moss: float = clampf((3.2 - edge) / 3.2, 0.0, 1.0)
				var h: float = clampf(0.76 + coarse * 0.18 - moss * 0.45, 0.12, 0.98)
				var r: float = lerpf(0.56 + coarse * 0.12, 0.24, moss)
				var g: float = lerpf(0.68 + coarse * 0.12, 0.62, moss)
				var b: float = lerpf(0.54 + coarse * 0.10, 0.26, moss)
				var rough: float = clampf(0.68 + moss * 0.24, 0.42, 0.96)
				heights[y * size + x] = h
				albedo_img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0))
				rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))
		albedo_img.generate_mipmaps()
		rough_img.generate_mipmaps()
		return {
			"albedo": ImageTexture.create_from_image(albedo_img),
			"roughness": ImageTexture.create_from_image(rough_img),
			"normal": _build_normal_texture(heights, size, 3.0),
		}
	if theme_id == "cave":
		# Natural uneven cavern stone floor with mossy earth seams and damp mineral sheen
		for y in range(size):
			for x in range(size):
				var fx: float = float(x) / float(size)
				var fy: float = float(y) / float(size)
				var rock_wave: float = sin(fx * TAU * 3.0 + sin(fy * TAU * 2.0) * 1.4) * 0.5 + 0.5
				var rock_wave2: float = cos(fy * TAU * 4.0 + cos(fx * TAU * 3.0) * 1.1) * 0.5 + 0.5
				var coarse: float = _smooth_noise(x, y, 24, 19)
				var med: float = _smooth_noise(x, y, 8, 67)
				var grain: float = (_hash2(x, y, 103) - 0.5) * 0.14
				var h: float = clampf(0.28 + coarse * 0.42 + med * 0.22 + (rock_wave * rock_wave2) * 0.18 + grain * 0.4, 0.05, 0.98)
				var moss_mask: float = clampf((0.46 - h) * 3.2, 0.0, 1.0)
				var damp_mask: float = clampf((rock_wave * rock_wave2 - 0.58) * 2.4, 0.0, 1.0)

				var base_lum: float = clampf(0.50 + h * 0.46 + grain, 0.22, 0.96)
				var r: float = lerpf(base_lum * 0.96, base_lum * 0.62, moss_mask)
				var g: float = lerpf(base_lum * 0.94, base_lum * 1.04, moss_mask)
				var b: float = lerpf(base_lum * 0.88, base_lum * 0.64, moss_mask)
				var rough: float = clampf(0.88 - damp_mask * 0.34 + moss_mask * 0.1 + absf(grain) * 0.25, 0.45, 0.98)

				heights[y * size + x] = h
				albedo_img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0))
				rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))
	else:
		# Architectural tiles: Ruins (cracked/weathered), Fortress (crisp flagstones), Citadel (inlaid diamond sanctum)
		var tiles: int = 4 if theme_id != "citadel" else 3
		var tile_px: float = float(size) / float(tiles)
		for y in range(size):
			var row: int = int(floor(float(y) / tile_px))
			var row_offset: float = 0.5 if (row % 2 == 1 and theme_id != "citadel") else 0.0
			var local_y: float = fposmod(float(y), tile_px)
			for x in range(size):
				var shifted_x: float = fposmod(float(x) + row_offset * tile_px, float(size))
				var col: int = int(floor(shifted_x / tile_px))
				var local_x: float = fposmod(shifted_x, tile_px)

				var edge_dist: float = minf(
					minf(local_x, tile_px - 1.0 - local_x),
					minf(local_y, tile_px - 1.0 - local_y)
				)
				var tile_hash: float = _hash2(col, row, 17 if theme_id == "fortress" else 41)
				var grain: float = (_hash2(x, y, 53) - 0.5) * 0.09 + (_hash2(x / 2, y / 2, 91) - 0.5) * 0.07

				var crack: float = 0.0
				if theme_id == "ruins":
					var cn: float = absf(_smooth_noise(x, y, 12, 151) - 0.5)
					if cn < 0.045:
						crack = 1.0 - cn / 0.045

				var inlay_gold: float = 0.0
				if theme_id == "citadel":
					var nx: float = absf(local_x / tile_px - 0.5)
					var ny: float = absf(local_y / tile_px - 0.5)
					var diamond_dist: float = absf((nx + ny) - 0.36)
					if diamond_dist < 0.032:
						inlay_gold = 1.0 - diamond_dist / 0.032

				var h: float
				var lum: float
				var rough: float
				if edge_dist < 2.2 or crack > 0.5:
					h = 0.14 + grain * 0.25
					lum = 0.30 + grain * 0.3
					rough = 0.97
				elif edge_dist < 5.0:
					var bevel_t: float = (edge_dist - 2.2) / 2.8
					h = lerpf(0.26, 0.84, bevel_t) + grain * 0.3
					lum = lerpf(0.54, 0.82 + (tile_hash - 0.5) * 0.16, bevel_t) + grain
					rough = lerpf(0.88, 0.65, bevel_t)
				else:
					h = 0.84 + (tile_hash - 0.5) * 0.08 + grain * 0.45
					lum = 0.84 + (tile_hash - 0.5) * 0.18 + grain
					rough = (0.54 if theme_id == "citadel" else 0.64) + tile_hash * 0.14 + absf(grain) * 0.32

				lum = clampf(lum, 0.22, 0.98)
				rough = clampf(rough, 0.38, 0.98)
				heights[y * size + x] = clampf(h + inlay_gold * 0.08, 0.0, 1.0)
				var r: float = lum * (0.98 + (tile_hash - 0.5) * 0.05)
				var g: float = lum * 0.99
				var b: float = lum * (1.01 - (tile_hash - 0.5) * 0.04)
				if theme_id == "ruins" and edge_dist < 3.5:
					g *= 1.12
					r *= 0.85
				if inlay_gold > 0.05:
					r = lerpf(r, 1.0, inlay_gold * 0.68)
					g = lerpf(g, 0.84, inlay_gold * 0.62)
					b = lerpf(b, 0.44, inlay_gold * 0.55)
					rough = lerpf(rough, 0.35, inlay_gold)
				albedo_img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0))
				rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

	albedo_img.generate_mipmaps()
	rough_img.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo_img),
		"roughness": ImageTexture.create_from_image(rough_img),
		"normal": _build_normal_texture(heights, size, 3.0 if theme_id == "cave" else 2.8),
	}


static func _generate_wall_set(theme_id: String) -> Dictionary:
	var size: int = TEX_SIZE
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)

	var albedo_img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough_img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)

	if theme_id == "glacier":
		for y in range(size):
			for x in range(size):
				var coarse: float = _smooth_noise(x, y, 20, 31)
				var crack: float = absf(_smooth_noise(x, y, 10, 73) - 0.5)
				var seam: float = clampf(1.0 - crack / 0.045, 0.0, 1.0)
				var h: float = clampf(0.45 + coarse * 0.42 - seam * 0.35, 0.08, 0.98)
				var r: float = lerpf(0.68, 0.92, h) - seam * 0.14
				var g: float = lerpf(0.84, 0.98, h) - seam * 0.06
				var b: float = lerpf(0.95, 1.0, h)
				var rough: float = clampf(0.24 + seam * 0.45 + (1.0 - coarse) * 0.18, 0.16, 0.85)
				heights[y * size + x] = h
				albedo_img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0))
				rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))
		albedo_img.generate_mipmaps()
		rough_img.generate_mipmaps()
		return {
			"albedo": ImageTexture.create_from_image(albedo_img),
			"roughness": ImageTexture.create_from_image(rough_img),
			"normal": _build_normal_texture(heights, size, 3.4),
		}
	elif theme_id == "volcano":
		for y in range(size):
			for x in range(size):
				var coarse: float = _smooth_noise(x, y, 18, 59)
				var vein: float = absf(_smooth_noise(x, y, 14, 131) - 0.5)
				var lava: float = clampf(1.0 - vein / 0.042, 0.0, 1.0)
				var h: float = clampf(0.50 + coarse * 0.34 - lava * 0.38, 0.06, 0.98)
				var r: float = lerpf(0.32 + coarse * 0.14, 1.0, lava)
				var g: float = lerpf(0.28 + coarse * 0.12, 0.52, lava)
				var b: float = lerpf(0.28 + coarse * 0.10, 0.14, lava)
				var rough: float = clampf(lerpf(0.82, 0.25, lava), 0.20, 0.96)
				heights[y * size + x] = h
				albedo_img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0))
				rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))
		albedo_img.generate_mipmaps()
		rough_img.generate_mipmaps()
		return {
			"albedo": ImageTexture.create_from_image(albedo_img),
			"roughness": ImageTexture.create_from_image(rough_img),
			"normal": _build_normal_texture(heights, size, 3.6),
		}
	elif theme_id == "sanctum":
		for y in range(size):
			for x in range(size):
				var coarse: float = _smooth_noise(x, y, 16, 47)
				var tile_x: float = fposmod(float(x), 32.0)
				var tile_y: float = fposmod(float(y), 32.0)
				var edge: float = minf(minf(tile_x, 31.0 - tile_x), minf(tile_y, 31.0 - tile_y))
				var moss: float = clampf((3.2 - edge) / 3.2, 0.0, 1.0)
				var h: float = clampf(0.76 + coarse * 0.18 - moss * 0.45, 0.12, 0.98)
				var r: float = lerpf(0.56 + coarse * 0.12, 0.24, moss)
				var g: float = lerpf(0.68 + coarse * 0.12, 0.62, moss)
				var b: float = lerpf(0.54 + coarse * 0.10, 0.26, moss)
				var rough: float = clampf(0.68 + moss * 0.24, 0.42, 0.96)
				heights[y * size + x] = h
				albedo_img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0))
				rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))
		albedo_img.generate_mipmaps()
		rough_img.generate_mipmaps()
		return {
			"albedo": ImageTexture.create_from_image(albedo_img),
			"roughness": ImageTexture.create_from_image(rough_img),
			"normal": _build_normal_texture(heights, size, 3.0),
		}
	if theme_id == "cave":
		# Hand-painted Dungeon Defenders stylized warm sandstone/mossy stone blocks (smooth, no harsh stripes)
		var rows_c: int = 4
		var cols_c: int = 3
		var r_px: float = float(size) / float(rows_c)
		var c_px: float = float(size) / float(cols_c)
		for y in range(size):
			var row_c: int = int(floor(float(y) / r_px))
			var off_c: float = 0.5 if (row_c % 2 == 1) else 0.0
			var ly: float = fposmod(float(y), r_px)
			for x in range(size):
				var wob: float = (_smooth_noise(x, y, 14, 223) - 0.5) * 3.0
				var sx: float = fposmod(float(x) + off_c * c_px + wob, float(size))
				var col_c: int = int(floor(sx / c_px))
				var lx: float = fposmod(sx, c_px)
				var ex: float = minf(lx, c_px - 1.0 - lx)
				var ey: float = minf(ly, r_px - 1.0 - ly)
				var ed: float = minf(ex, ey)
				var bh: float = _hash2(col_c, row_c, 137)
				var soft_brush: float = (_smooth_noise(x, y, 18, 311) - 0.5) * 0.10
				var h: float
				var lum: float
				if ed < 2.2:
					h = 0.34
					lum = 0.58
				elif ed < 5.2:
					var bt: float = (ed - 2.2) / 3.0
					h = lerpf(0.45, 0.84, bt)
					lum = lerpf(0.72, 0.90 + (bh - 0.5) * 0.10, bt) + soft_brush
				else:
					h = 0.84 + soft_brush * 0.4
					lum = 0.90 + (bh - 0.5) * 0.10 + soft_brush
				lum = clampf(lum, 0.46, 0.99)
				var r: float = lum * (1.02 + (bh - 0.5) * 0.04)
				var g: float = lum * 0.96
				var b: float = lum * (0.90 - (bh - 0.5) * 0.04)
				var rough: float = clampf(0.58 + (1.0 - h) * 0.22, 0.44, 0.84)
				heights[y * size + x] = clampf(h, 0.0, 1.0)
				albedo_img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0))
				rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))
	else:
		# Running-bond stone masonry (Ruins rough cyclopean, Fortress crisp castle bricks, Citadel grand ashlar)
		var rows: int = 5 if theme_id == "ruins" else (6 if theme_id == "fortress" else 4)
		var cols: int = 3
		var row_px: float = float(size) / float(rows)
		var col_px: float = float(size) / float(cols)

		for y in range(size):
			var row: int = int(floor(float(y) / row_px))
			var row_offset: float = 0.5 if (row % 2 == 1) else 0.0
			var local_y: float = fposmod(float(y), row_px)
			for x in range(size):
				var wobble: float = 0.0
				if theme_id == "ruins":
					wobble = (_smooth_noise(x, y, 8, 409) - 0.5) * 2.6
				var shifted_x: float = fposmod(float(x) + row_offset * col_px + wobble, float(size))
				var col: int = int(floor(shifted_x / col_px))
				var local_x: float = fposmod(shifted_x, col_px)

				var edge_x: float = minf(local_x, col_px - 1.0 - local_x)
				var edge_y: float = minf(local_y, row_px - 1.0 - local_y)
				var edge_dist: float = minf(edge_x, edge_y)

				var brick_hash: float = _hash2(col, row, 131)
				var brick_protrude: float = 0.78 + brick_hash * 0.22
				var grain: float = (_hash2(x, y, 71) - 0.5) * 0.11 + (_hash2(x / 3, y / 3, 211) - 0.5) * 0.09

				var h: float
				var lum: float
				var rough: float
				var mortar_w: float = 2.3 if theme_id == "ruins" else 1.9
				var bevel_w: float = 3.6 if theme_id == "ruins" else 3.2
				if edge_dist < mortar_w:
					# Deeply recessed dark mortar channel
					h = 0.02 + absf(grain) * 0.12
					lum = 0.15 + grain * 0.18
					rough = 0.99
				elif edge_dist < mortar_w + bevel_w:
					# Steep rounded 3D stone shoulder popping out from mortar
					var bevel_t: float = clampf((edge_dist - mortar_w) / bevel_w, 0.0, 1.0)
					var pillow: float = sin(bevel_t * PI * 0.5)
					h = lerpf(0.06, brick_protrude, pillow) + grain * 0.25
					# Top-edge bevel catches warm light; bottom-edge bevel deepens shadow
					var top_lip: float = 0.14 if (local_y > row_px - mortar_w - bevel_w) else (-0.11 if local_y < mortar_w + bevel_w else 0.0)
					lum = lerpf(0.32, 0.88 + (brick_hash - 0.5) * 0.24, pillow) + top_lip * (1.0 - bevel_t * 0.35) + grain
					rough = lerpf(0.95, 0.62, pillow)
				else:
					# Protruding chiseled stone face with subtle dome & per-stone depth
					h = brick_protrude + grain * 0.35
					lum = 0.86 + (brick_hash - 0.5) * 0.24 + grain
					rough = (0.54 if theme_id == "citadel" else 0.64) + brick_hash * 0.14 + absf(grain) * 0.28

				lum = clampf(lum, 0.12, 1.0)
				rough = clampf(rough, 0.40, 0.99)
				heights[y * size + x] = clampf(h, 0.0, 1.0)
				var tint_r: float = lum * (1.0 + (brick_hash - 0.5) * 0.07)
				var tint_g: float = lum * 0.98
				var tint_b: float = lum * (0.99 - (brick_hash - 0.5) * 0.05)
				if theme_id == "citadel" and edge_dist >= mortar_w and edge_dist < mortar_w + 1.3:
					# Subtle gilded trim glint along grand citadel masonry seams
					tint_r = lerpf(tint_r, 0.96, 0.34)
					tint_g = lerpf(tint_g, 0.80, 0.28)
					tint_b = lerpf(tint_b, 0.42, 0.20)
				albedo_img.set_pixel(x, y, Color(clampf(tint_r, 0.0, 1.0), clampf(tint_g, 0.0, 1.0), clampf(tint_b, 0.0, 1.0), 1.0))
				rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

	albedo_img.generate_mipmaps()
	rough_img.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo_img),
		"roughness": ImageTexture.create_from_image(rough_img),
		"normal": _build_normal_texture(heights, size, 6.0 if theme_id == "cave" else 5.6),
	}


static func _generate_ceiling_art_set(theme_id: String) -> Dictionary:
	## Procedural overhead ceiling art tailored to each biome:
	## - cave: vaulted cavern rock dome with mineral crystal veins
	## - ruins: recessed stone coffers crossed by dark timber beams & iron studs
	## - fortress: gothic groin-vault ribs with carved central rosette bosses
	## - citadel: grand fresco rosette & gilded octagonal vault paneling
	var size: int = TEX_SIZE
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)

	var albedo_img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough_img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)

	for y in range(size):
		var fy: float = float(y) / float(size)
		for x in range(size):
			var fx: float = float(x) / float(size)
			var dx: float = fx - 0.5
			var dy: float = fy - 0.5
			var rad: float = sqrt(dx * dx + dy * dy)
			var ang: float = atan2(dy, dx)
			var grain: float = (_hash2(x, y, 503) - 0.5) * 0.10

			var h: float = 0.5
			var r: float = 0.6
			var g: float = 0.6
			var b: float = 0.6
			var rough: float = 0.8

			if theme_id == "cave":
				var coarse: float = _smooth_noise(x, y, 16, 613)
				var detail: float = _smooth_noise(x, y, 6, 709)
				var ridge: float = absf(sin((fx * 2.0 + coarse * 0.65) * TAU) * cos((fy * 2.0 + detail * 0.5) * TAU))
				var vein_noise: float = absf(_smooth_noise(x, y, 10, 811) - 0.5)
				var crystal_vein: float = clampf((0.055 - vein_noise) / 0.055, 0.0, 1.0)
				h = clampf(0.24 + coarse * 0.45 + ridge * 0.25 + detail * 0.12, 0.05, 0.98)
				var lum: float = clampf(0.38 + h * 0.50 + grain, 0.18, 0.95)
				r = lerpf(lum * 0.92, 0.52, crystal_vein * 0.72)
				g = lerpf(lum * 0.94, 0.92, crystal_vein * 0.78)
				b = lerpf(lum * 0.98, 1.0, crystal_vein * 0.82)
				rough = lerpf(0.86, 0.28, crystal_vein)

			elif theme_id == "ruins":
				# Timber beam grid (border + cross beams) framing recessed cracked stone coffers
				var edge_x: float = minf(fx, 1.0 - fx)
				var edge_y: float = minf(fy, 1.0 - fy)
				var mid_x: float = absf(fx - 0.5)
				var mid_y: float = absf(fy - 0.5)
				var is_beam: bool = (edge_x < 0.075 or edge_y < 0.075 or mid_x < 0.045 or mid_y < 0.045)
				var is_rivet: bool = (mid_x < 0.022 and mid_y < 0.022) or (edge_x < 0.03 and edge_y < 0.03)
				if is_rivet:
					h = 0.96
					r = 0.72
					g = 0.64
					b = 0.50
					rough = 0.36
				elif is_beam:
					var wood_grain: float = sin((fx + fy) * 90.0) * 0.06 + grain
					h = 0.84 + wood_grain * 0.3
					r = 0.62 + wood_grain
					g = 0.46 + wood_grain * 0.8
					b = 0.32 + wood_grain * 0.6
					rough = 0.78
				else:
					var coffer_step: float = minf(minf(edge_x - 0.075, edge_y - 0.075), minf(mid_x - 0.045, mid_y - 0.045))
					var bevel: float = clampf(coffer_step / 0.05, 0.0, 1.0)
					var stone_n: float = _smooth_noise(x, y, 8, 919)
					h = lerpf(0.62, 0.32 + stone_n * 0.16, bevel)
					var lum: float = lerpf(0.76, 0.56 + stone_n * 0.22, bevel) + grain
					r = lum * 0.96
					g = lum * 0.95
					b = lum * 0.90
					rough = 0.84

			elif theme_id == "fortress":
				# Medieval groin-vault ceiling: diagonal stone ribs, perimeter frame, carved central boss rosette
				var edge: float = minf(minf(fx, 1.0 - fx), minf(fy, 1.0 - fy))
				var diag1: float = absf(dx - dy)
				var diag2: float = absf(dx + dy)
				var rib_dist: float = minf(minf(diag1, diag2), edge)
				var rosette: float = 0.12 + 0.022 * cos(ang * 8.0)

				if rad < rosette:
					var petal: float = 0.5 + 0.5 * cos(ang * 8.0)
					h = 0.88 + petal * 0.1
					var boss_lum: float = 0.78 + petal * 0.18 + grain * 0.5
					r = boss_lum * 1.06
					g = boss_lum * 0.94
					b = boss_lum * 0.72
					rough = 0.50
				elif rib_dist < 0.055:
					var arch_profile: float = cos((rib_dist / 0.055) * PI * 0.5)
					h = 0.66 + arch_profile * 0.28
					var rib_lum: float = 0.72 + arch_profile * 0.22 + grain * 0.6
					r = rib_lum * 0.98
					g = rib_lum * 0.96
					b = rib_lum * 0.94
					rough = 0.62
				else:
					# Recessed masonry vault webbing
					var web_ring: float = absf(rad - 0.32)
					var trim_line: float = 1.0 if web_ring < 0.015 else 0.0
					var sn: float = _smooth_noise(x, y, 8, 997)
					h = 0.34 + sn * 0.14 + trim_line * 0.22
					var lum: float = 0.56 + sn * 0.20 + trim_line * 0.18 + grain
					r = lum * 0.95
					g = lum * 0.96
					b = lum * 1.02
					rough = 0.76

			else:
				# Citadel grand gilded gothic fresco rosette & octagonal coffer art
				var edge: float = minf(minf(fx, 1.0 - fx), minf(fy, 1.0 - fy))
				var diag1: float = absf(dx - dy)
				var diag2: float = absf(dx + dy)
				var oct_r: float = maxf(maxf(absf(dx), absf(dy)), (absf(dx) + absf(dy)) * 0.7071)
				var star_wave: float = 0.5 + 0.5 * cos(ang * 12.0)
				var is_gold_ring: bool = (absf(rad - 0.16) < 0.018 or absf(oct_r - 0.36) < 0.020 or edge < 0.032)
				var is_rib: bool = (minf(diag1, diag2) < 0.034 or absf(dx) < 0.022 or absf(dy) < 0.022)

				if rad < 0.15:
					# Radiant sun-compass centerpiece medallion
					h = 0.86 + star_wave * 0.12
					var center_t: float = 1.0 - rad / 0.15
					r = lerpf(0.86, 1.0, center_t * 0.7 + star_wave * 0.2)
					g = lerpf(0.64, 0.88, center_t * 0.6 + star_wave * 0.2)
					b = lerpf(0.28, 0.44, center_t * 0.5)
					rough = 0.36
				elif is_gold_ring:
					h = 0.90
					r = 0.96 + grain * 0.4
					g = 0.76 + grain * 0.3
					b = 0.34 + grain * 0.2
					rough = 0.34
				elif is_rib:
					h = 0.78
					var rib_lum: float = 0.66 + grain * 0.6
					r = rib_lum * 0.98
					g = rib_lum * 0.86
					b = rib_lum * 0.94
					rough = 0.52
				else:
					# Deep gothic fresco panels with subtle star-ray mural shading
					var ray_glow: float = star_wave * clampf(1.0 - rad * 2.0, 0.0, 1.0)
					var sn: float = _smooth_noise(x, y, 10, 1117)
					h = 0.32 + sn * 0.12
					var base_l: float = 0.42 + sn * 0.16 + ray_glow * 0.24 + grain
					r = base_l * 1.06
					g = base_l * 0.84
					b = base_l * 0.94
					rough = 0.68

			heights[y * size + x] = clampf(h, 0.0, 1.0)
			albedo_img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0))
			rough_img.set_pixel(x, y, Color(clampf(rough, 0.25, 0.98), clampf(rough, 0.25, 0.98), clampf(rough, 0.25, 0.98), 1.0))

	albedo_img.generate_mipmaps()
	rough_img.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo_img),
		"roughness": ImageTexture.create_from_image(rough_img),
		"normal": _build_normal_texture(heights, size, 3.4),
	}


static func _generate_door_set(theme_id: String) -> Dictionary:
	## Ornate vertical-plank ironwood & carved panel door skin (no brick pattern!).
	## Features vertical timber planks with grain, recessed gothic panel trim,
	## hammered metal cross-rails, corner rivets, and theme-tinted rune filigree.
	var size: int = TEX_SIZE
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)

	var albedo_img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough_img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)

	var planks: int = 6
	var plank_w: float = float(size) / float(planks)

	for y in range(size):
		var fy: float = float(y) / float(size)
		for x in range(size):
			var fx: float = float(x) / float(size)
			var col: int = int(floor(float(x) / plank_w))
			var lx: float = fposmod(float(x), plank_w)
			var edge_x: float = minf(lx, plank_w - 1.0 - lx)
			var plank_hash: float = _hash2(col, 11, 607)

			# Vertical wood grain & subtle knots
			var warp: float = _smooth_noise(x, y, 16, 619) * 0.48
			var grain_wave: float = sin(float(x) * 0.78 + warp * 11.0 + plank_hash * 18.0) * 0.5 + 0.5
			var fine_grain: float = _smooth_noise(int(x * 2), int(y / 2), 6, 641) * 0.16
			var seam: float = 1.0 if edge_x < 1.35 else 0.0
			var bevel: float = clampf(edge_x / 3.2, 0.0, 1.0)

			# Decorative forged iron border frame & center horizontal cross-rail
			var border_x: float = minf(fx, 1.0 - fx)
			var border_y: float = minf(fy, 1.0 - fy)
			var is_iron_frame: bool = (border_x < 0.065 or border_y < 0.065 or absf(fy - 0.5) < 0.042)

			# Recessed inner panel molding line & subtle diamond filigree
			var in_panel_x: float = absf(fx - 0.5)
			var in_panel_y: float = absf(fposmod(fy, 0.5) - 0.25)
			var is_molding: bool = (
				(absf(in_panel_x - 0.34) < 0.020 and in_panel_y < 0.16)
				or (absf(in_panel_y - 0.15) < 0.018 and in_panel_x < 0.35)
			)
			var is_filigree: bool = absf((in_panel_x * 0.72 + in_panel_y * 1.45) - 0.16) < 0.015

			# Forged iron rivets along the rails
			var rivet_x: float = fposmod(fx * 6.0 + 0.5, 1.0) - 0.5
			var rivet_y: float = absf(fy - 0.5)
			var is_rivet: bool = (
				(rivet_y < 0.018 and absf(rivet_x) < 0.12)
				or (border_y < 0.045 and border_y > 0.020 and absf(rivet_x) < 0.12)
			)

			var h: float = 0.62 + grain_wave * 0.18 + fine_grain
			h = lerpf(0.16, h, bevel)
			var tone: float = 0.72 + (plank_hash - 0.5) * 0.20 + (grain_wave - 0.5) * 0.18 + (fine_grain - 0.08)
			if seam > 0.5:
				h = 0.08
				tone = 0.26

			var r: float = tone * 1.05
			var g: float = tone * 0.86
			var b: float = tone * 0.68
			var rough: float = clampf(0.68 + (1.0 - grain_wave) * 0.14 + seam * 0.22, 0.45, 0.96)

			if theme_id == "citadel":
				r = tone * 0.86
				g = tone * 0.74
				b = tone * 0.96
			elif theme_id == "glacier":
				r = tone * 0.78
				g = tone * 0.94
				b = tone * 1.08
			elif theme_id == "volcano":
				r = tone * 0.92
				g = tone * 0.64
				b = tone * 0.56
			elif theme_id == "sanctum":
				r = tone * 0.82
				g = tone * 0.96
				b = tone * 0.74

			if is_rivet:
				h = 0.98
				r = 0.88
				g = 0.76
				b = 0.48
				rough = 0.30
			elif is_iron_frame:
				var hammer: float = _smooth_noise(x, y, 6, 673) * 0.14
				h = 0.84 + hammer
				r = 0.42 + hammer
				g = 0.43 + hammer
				b = 0.48 + hammer
				rough = 0.40
			elif is_molding:
				h = 0.78
				r = lerpf(r, 0.94, 0.45)
				g = lerpf(g, 0.78, 0.40)
				b = lerpf(b, 0.42, 0.35)
				rough = 0.44
			elif is_filigree:
				h = 0.76
				if theme_id == "glacier":
					r = 0.62; g = 0.94; b = 1.0
				elif theme_id == "volcano":
					r = 1.0; g = 0.60; b = 0.26
				elif theme_id == "sanctum":
					r = 0.54; g = 0.98; b = 0.62
				else:
					r = 0.96; g = 0.80; b = 0.42
				rough = 0.34

			heights[y * size + x] = clampf(h, 0.0, 1.0)
			albedo_img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0), 1.0))
			rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

	albedo_img.generate_mipmaps()
	rough_img.generate_mipmaps()
	return {
		"albedo": ImageTexture.create_from_image(albedo_img),
		"roughness": ImageTexture.create_from_image(rough_img),
		"normal": _build_normal_texture(heights, size, 3.8),
	}


static func _smooth_noise(x: int, y: int, cell: int, seed_val: int) -> float:
	var gx: int = int(floor(float(x) / float(cell)))
	var gy: int = int(floor(float(y) / float(cell)))
	var fx: float = float(x - gx * cell) / float(cell)
	var fy: float = float(y - gy * cell) / float(cell)
	var sx: float = fx * fx * (3.0 - 2.0 * fx)
	var sy: float = fy * fy * (3.0 - 2.0 * fy)
	var wrap: int = maxi(1, TEX_SIZE / cell)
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
