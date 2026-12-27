class_name DungeonTextures
extends RefCounted
## Generates and caches seamless procedural stone flagstone (floor) and
## running-bond masonry brick (walls/pillars/doorway) albedo + normal maps.

const WALL_CUTOUT_SHADER: Shader = preload("res://scripts/dungeon/wall_cutout.gdshader")

static var _floor_albedo: ImageTexture
static var _floor_normal: ImageTexture
static var _floor_roughness: ImageTexture
static var _wall_albedo: ImageTexture
static var _wall_normal: ImageTexture
static var _wall_roughness: ImageTexture
static var _cutout_materials: Array = []


static func create_cutout_wall_material(tint: Color, scale_factor: float = 0.48, metallic: float = 0.0) -> ShaderMaterial:
	_ensure_wall_textures()
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = WALL_CUTOUT_SHADER
	mat.set_shader_parameter("albedo_tex", _wall_albedo)
	mat.set_shader_parameter("normal_tex", _wall_normal)
	mat.set_shader_parameter("roughness_tex", _wall_roughness)
	mat.set_shader_parameter("albedo_color", tint)
	mat.set_shader_parameter("uv_scale", scale_factor)
	mat.set_shader_parameter("normal_strength", 0.95)
	mat.set_shader_parameter("metallic_val", metallic)
	_cutout_materials.append(mat)
	return mat


static func set_material_tint(mat: Material, tint: Color) -> void:
	if mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("albedo_color", tint)
	elif mat is StandardMaterial3D:
		(mat as StandardMaterial3D).albedo_color = tint


static func update_cutout_focus(cam_pos: Vector3, player_pos: Vector3, enabled: bool = true) -> void:
	var alive: Array = []
	for mat in _cutout_materials:
		if is_instance_valid(mat) and mat is ShaderMaterial:
			var sm: ShaderMaterial = mat as ShaderMaterial
			sm.set_shader_parameter("cutout_cam_pos", cam_pos)
			sm.set_shader_parameter("cutout_player_pos", player_pos)
			sm.set_shader_parameter("cutout_enabled", 1.0 if enabled else 0.0)
			alive.append(sm)
	_cutout_materials = alive


static func apply_floor_texture(mat: StandardMaterial3D) -> void:
	if mat == null:
		return
	_ensure_floor_textures()
	mat.albedo_texture = _floor_albedo
	mat.normal_enabled = true
	mat.normal_texture = _floor_normal
	mat.normal_scale = 0.95
	mat.roughness = 1.0
	mat.roughness_texture = _floor_roughness
	mat.metallic_specular = 0.55
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.36, 0.36, 0.36)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func apply_wall_texture(mat: StandardMaterial3D, scale_factor: float = 0.48) -> void:
	if mat == null:
		return
	_ensure_wall_textures()
	mat.albedo_texture = _wall_albedo
	mat.normal_enabled = true
	mat.normal_texture = _wall_normal
	mat.normal_scale = 1.05
	mat.roughness = 1.0
	mat.roughness_texture = _wall_roughness
	mat.metallic_specular = 0.48
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(scale_factor, scale_factor, scale_factor)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


static func _ensure_floor_textures() -> void:
	if _floor_albedo != null and _floor_normal != null and _floor_roughness != null:
		return
	var size: int = 256
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)

	var albedo_img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough_img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var tiles: int = 4
	var tile_px: float = float(size) / float(tiles)

	for y in range(size):
		var row: int = int(floor(float(y) / tile_px))
		var row_offset: float = 0.5 if (row % 2 == 1) else 0.0
		var local_y: float = fposmod(float(y), tile_px)
		for x in range(size):
			var shifted_x: float = fposmod(float(x) + row_offset * tile_px, float(size))
			var col: int = int(floor(shifted_x / tile_px))
			var local_x: float = fposmod(shifted_x, tile_px)

			var edge_dist: float = minf(
				minf(local_x, tile_px - 1.0 - local_x),
				minf(local_y, tile_px - 1.0 - local_y)
			)

			var tile_hash: float = _hash2(col, row, 17)
			var grain: float = (_hash2(x, y, 53) - 0.5) * 0.09 + (_hash2(x / 2, y / 2, 91) - 0.5) * 0.07

			var h: float
			var lum: float
			var rough: float
			if edge_dist < 2.2:
				h = 0.14 + grain * 0.25
				lum = 0.32 + grain * 0.3
				rough = 0.97
			elif edge_dist < 5.5:
				var bevel_t: float = (edge_dist - 2.2) / 3.3
				h = lerpf(0.25, 0.84, bevel_t) + grain * 0.3
				lum = lerpf(0.55, 0.82 + (tile_hash - 0.5) * 0.16, bevel_t) + grain
				rough = lerpf(0.88, 0.68, bevel_t)
			else:
				h = 0.84 + (tile_hash - 0.5) * 0.08 + grain * 0.45
				lum = 0.84 + (tile_hash - 0.5) * 0.18 + grain
				rough = 0.62 + tile_hash * 0.14 + absf(grain) * 0.35

			lum = clampf(lum, 0.24, 0.98)
			rough = clampf(rough, 0.48, 0.98)
			heights[y * size + x] = clampf(h, 0.0, 1.0)
			var tint_r: float = clampf(lum * (0.98 + (tile_hash - 0.5) * 0.05), 0.0, 1.0)
			var tint_g: float = clampf(lum * 0.99, 0.0, 1.0)
			var tint_b: float = clampf(lum * (1.01 - (tile_hash - 0.5) * 0.04), 0.0, 1.0)
			albedo_img.set_pixel(x, y, Color(tint_r, tint_g, tint_b, 1.0))
			rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

	albedo_img.generate_mipmaps()
	rough_img.generate_mipmaps()
	_floor_albedo = ImageTexture.create_from_image(albedo_img)
	_floor_roughness = ImageTexture.create_from_image(rough_img)
	_floor_normal = _build_normal_texture(heights, size, 2.8)


static func _ensure_wall_textures() -> void:
	if _wall_albedo != null and _wall_normal != null and _wall_roughness != null:
		return
	var size: int = 256
	var heights: PackedFloat32Array = PackedFloat32Array()
	heights.resize(size * size)

	var albedo_img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rough_img: Image = Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rows: int = 6
	var cols: int = 3
	var row_px: float = float(size) / float(rows)
	var col_px: float = float(size) / float(cols)

	for y in range(size):
		var row: int = int(floor(float(y) / row_px))
		var row_offset: float = 0.5 if (row % 2 == 1) else 0.0
		var local_y: float = fposmod(float(y), row_px)
		for x in range(size):
			var shifted_x: float = fposmod(float(x) + row_offset * col_px, float(size))
			var col: int = int(floor(shifted_x / col_px))
			var local_x: float = fposmod(shifted_x, col_px)

			var edge_x: float = minf(local_x, col_px - 1.0 - local_x)
			var edge_y: float = minf(local_y, row_px - 1.0 - local_y)
			var edge_dist: float = minf(edge_x, edge_y)

			var brick_hash: float = _hash2(col, row, 131)
			var grain: float = (_hash2(x, y, 71) - 0.5) * 0.11 + (_hash2(x / 3, y / 3, 211) - 0.5) * 0.08

			var h: float
			var lum: float
			var rough: float
			if edge_dist < 2.4:
				h = 0.12 + grain * 0.2
				lum = 0.30 + grain * 0.25
				rough = 0.98
			elif edge_dist < 5.6:
				var bevel_t: float = (edge_dist - 2.4) / 3.2
				h = lerpf(0.24, 0.86, bevel_t) + grain * 0.35
				lum = lerpf(0.54, 0.82 + (brick_hash - 0.5) * 0.2, bevel_t) + grain
				rough = lerpf(0.92, 0.72, bevel_t)
			else:
				h = 0.86 + (brick_hash - 0.5) * 0.1 + grain * 0.5
				lum = 0.83 + (brick_hash - 0.5) * 0.22 + grain
				rough = 0.68 + brick_hash * 0.14 + absf(grain) * 0.3

			lum = clampf(lum, 0.22, 0.98)
			rough = clampf(rough, 0.52, 0.98)
			heights[y * size + x] = clampf(h, 0.0, 1.0)
			var tint_r: float = clampf(lum * (1.0 + (brick_hash - 0.5) * 0.06), 0.0, 1.0)
			var tint_g: float = clampf(lum * 0.98, 0.0, 1.0)
			var tint_b: float = clampf(lum * (0.99 - (brick_hash - 0.5) * 0.05), 0.0, 1.0)
			albedo_img.set_pixel(x, y, Color(tint_r, tint_g, tint_b, 1.0))
			rough_img.set_pixel(x, y, Color(rough, rough, rough, 1.0))

	albedo_img.generate_mipmaps()
	rough_img.generate_mipmaps()
	_wall_albedo = ImageTexture.create_from_image(albedo_img)
	_wall_roughness = ImageTexture.create_from_image(rough_img)
	_wall_normal = _build_normal_texture(heights, size, 3.2)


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
			normal_img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5, 1.0))
	normal_img.generate_mipmaps()
	return ImageTexture.create_from_image(normal_img)


static func _hash2(x: int, y: int, seed_val: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_val * 1442695041) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return float((n ^ (n >> 16)) & 0xffff) / 65535.0
