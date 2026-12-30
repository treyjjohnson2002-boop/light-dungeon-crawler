class_name LowPolyMeshes
extends RefCounted
## Runehaven-inspired flat-shaded low-poly mesh generator & caching factory.
## Builds crisp faceted ArrayMeshes using clockwise front-face winding,
## explicit per-face flat normals, and subtle baked vertex shading that
## multiplies cleanly with StandardMaterial3D.albedo_color.

static var _mesh_cache: Dictionary = {}


static func clear_cache() -> void:
	_mesh_cache.clear()


static func make_mat(
	albedo: Color,
	metallic: float = 0.0,
	roughness: float = 0.72,
	emission_col: Color = Color(0, 0, 0, 0),
	emission_energy: float = 0.0,
	transparent: bool = false
) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = albedo
	mat.metallic = metallic
	mat.roughness = roughness
	mat.vertex_color_use_as_albedo = true
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission_col
		mat.emission_energy_multiplier = emission_energy
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return mat


static func swap_mesh(
	node: MeshInstance3D,
	new_mesh: ArrayMesh,
	override_mat: StandardMaterial3D = null
) -> StandardMaterial3D:
	if node == null or new_mesh == null:
		return null
	var mat: StandardMaterial3D = override_mat
	if mat == null:
		var existing: Material = node.get_surface_override_material(0)
		if existing == null and node.mesh != null and node.mesh.get_surface_count() > 0:
			existing = node.mesh.surface_get_material(0)
		if existing is StandardMaterial3D:
			mat = (existing as StandardMaterial3D).duplicate()
		else:
			mat = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	node.mesh = new_mesh
	node.set_surface_override_material(0, mat)
	return mat


static func add_detail(
	parent: Node3D,
	node_name: String,
	mesh: ArrayMesh,
	mat: Material,
	pos: Vector3 = Vector3.ZERO,
	rot_deg: Vector3 = Vector3.ZERO,
	scl: Vector3 = Vector3.ONE
) -> MeshInstance3D:
	if parent == null or mesh == null:
		return null
	var existing: Node = parent.get_node_or_null(node_name)
	if existing != null:
		existing.queue_free()
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	if mat != null:
		mi.set_surface_override_material(0, mat)
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = scl
	parent.add_child(mi)
	return mi


## Adds a single flat-shaded triangle with guaranteed clockwise front-face winding
## facing in the general direction of out_hint.
static func _add_tri(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	out_hint: Vector3,
	shade_a: float = 1.0,
	shade_b: float = 1.0,
	shade_c: float = 1.0
) -> void:
	# In Godot right-handed coordinates, CW triangle (a, b, c) has outward normal (c - a) x (b - a).
	var n: Vector3 = (c - a).cross(b - a)
	if n.length_squared() < 1e-10:
		return
	if out_hint.length_squared() > 1e-8 and n.dot(out_hint) < 0.0:
		var tmp_v: Vector3 = b
		b = c
		c = tmp_v
		var tmp_s: float = shade_b
		shade_b = shade_c
		shade_c = tmp_s
		n = -n
	n = n.normalized()

	# Stylized Runehaven facet light response: top facets bright, undersides subtly shaded.
	var facet_light: float = clampf(0.87 + n.y * 0.16 + absf(n.x) * 0.03, 0.68, 1.08)
	var ca: float = clampf(shade_a * facet_light, 0.52, 1.12)
	var cb: float = clampf(shade_b * facet_light, 0.52, 1.12)
	var cc: float = clampf(shade_c * facet_light, 0.52, 1.12)

	st.set_normal(n)
	st.set_color(Color(ca, ca, ca, 1.0))
	st.add_vertex(a)

	st.set_normal(n)
	st.set_color(Color(cb, cb, cb, 1.0))
	st.add_vertex(b)

	st.set_normal(n)
	st.set_color(Color(cc, cc, cc, 1.0))
	st.add_vertex(c)


static func _add_quad(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
	out_hint: Vector3,
	sa: float = 1.0,
	sb: float = 1.0,
	sc: float = 1.0,
	sd: float = 1.0
) -> void:
	_add_tri(st, a, b, c, out_hint, sa, sb, sc)
	_add_tri(st, a, c, d, out_hint, sa, sc, sd)


## Builds a faceted radial lathe mesh from an array of rings:
## each ring is Vector3(radius, y, shade) or Vector2(radius, y).
static func lathe(
	cache_key: String,
	rings: Array,
	sides: int = 8,
	scale_x: float = 1.0,
	scale_z: float = 1.0,
	cap_top: bool = true,
	cap_bottom: bool = true,
	twist_per_ring: float = 0.0,
	phase_offset: float = 0.0
) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key]

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var ring_pts: Array = []
	var ring_shades: Array = []
	var ring_ys: Array = []
	var ring_rads: Array = []

	for r_idx in range(rings.size()):
		var item = rings[r_idx]
		var rad: float = 0.1
		var yy: float = 0.0
		var sh: float = 1.0
		if item is Vector3:
			rad = (item as Vector3).x
			yy = (item as Vector3).y
			sh = (item as Vector3).z
		elif item is Vector2:
			rad = (item as Vector2).x
			yy = (item as Vector2).y
		ring_rads.append(rad)
		ring_ys.append(yy)
		ring_shades.append(sh)

		var pts: Array = []
		var twist: float = phase_offset + float(r_idx) * twist_per_ring
		for s in range(sides):
			var ang: float = (TAU * float(s) / float(sides)) + twist
			pts.append(Vector3(cos(ang) * rad * scale_x, yy, sin(ang) * rad * scale_z))
		ring_pts.append(pts)

	for r_idx in range(rings.size() - 1):
		var bot: Array = ring_pts[r_idx]
		var top: Array = ring_pts[r_idx + 1]
		var s_bot: float = ring_shades[r_idx]
		var s_top: float = ring_shades[r_idx + 1]
		var y_mid: float = (ring_ys[r_idx] + ring_ys[r_idx + 1]) * 0.5
		var r_bot: float = ring_rads[r_idx]
		var r_top: float = ring_rads[r_idx + 1]

		for s in range(sides):
			var sn: int = (s + 1) % sides
			var b0: Vector3 = bot[s]
			var b1: Vector3 = bot[sn]
			var t0: Vector3 = top[s]
			var t1: Vector3 = top[sn]
			var center_mid: Vector3 = Vector3(0.0, y_mid, 0.0)
			var quad_mid: Vector3 = (b0 + b1 + t0 + t1) * 0.25
			var out_dir: Vector3 = quad_mid - center_mid
			if out_dir.length_squared() < 1e-6:
				out_dir = Vector3.UP if r_top < r_bot else Vector3.DOWN

			if r_bot < 0.0005 and r_top >= 0.0005:
				_add_tri(st, b0, t1, t0, out_dir, s_bot, s_top, s_top)
			elif r_top < 0.0005 and r_bot >= 0.0005:
				_add_tri(st, b0, b1, t0, out_dir, s_bot, s_bot, s_top)
			else:
				_add_quad(st, b0, b1, t1, t0, out_dir, s_bot, s_bot, s_top, s_top)

	if cap_bottom and rings.size() > 0 and ring_rads[0] > 0.001:
		var c_bot: Vector3 = Vector3(0.0, ring_ys[0], 0.0)
		var pts_b: Array = ring_pts[0]
		var sh_b: float = ring_shades[0]
		for s in range(sides):
			var sn: int = (s + 1) % sides
			_add_tri(st, c_bot, pts_b[s], pts_b[sn], Vector3.DOWN, sh_b * 0.85, sh_b, sh_b)

	if cap_top and rings.size() > 0 and ring_rads[rings.size() - 1] > 0.001:
		var last: int = rings.size() - 1
		var c_top: Vector3 = Vector3(0.0, ring_ys[last], 0.0)
		var pts_t: Array = ring_pts[last]
		var sh_t: float = ring_shades[last]
		for s in range(sides):
			var sn: int = (s + 1) % sides
			_add_tri(st, c_top, pts_t[sn], pts_t[s], Vector3.UP, sh_t * 1.04, sh_t, sh_t)

	var mesh: ArrayMesh = st.commit()
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds a chamfered/beveled tapered low-poly armor block (ideal for chestplates,
## helmets, monolith golems, boots, crossguards, chests, and architectural props).
static func beveled_block(
	cache_key: String,
	size: Vector3,
	bevel: float = 0.06,
	top_scale: Vector2 = Vector2(1.0, 1.0),
	bot_scale: Vector2 = Vector2(1.0, 1.0),
	top_shade: float = 1.04,
	bot_shade: float = 0.84
) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key]

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var b: float = clampf(bevel, 0.005, minf(hx, minf(hy, hz)) * 0.45)

	# 4 vertical cross-section rectangles: bottom cap, lower rim, upper rim, top cap
	var layers: Array = [
		{"y": -hy, "sx": maxf(0.01, hx * bot_scale.x - b), "sz": maxf(0.01, hz * bot_scale.y - b), "sh": bot_shade * 0.9},
		{"y": -hy + b, "sx": hx * bot_scale.x, "sz": hz * bot_scale.y, "sh": bot_shade},
		{"y": hy - b, "sx": hx * top_scale.x, "sz": hz * top_scale.y, "sh": top_shade},
		{"y": hy, "sx": maxf(0.01, hx * top_scale.x - b), "sz": maxf(0.01, hz * top_scale.y - b), "sh": top_shade * 1.04},
	]

	var rings: Array = []
	for layer in layers:
		var sx: float = float(layer["sx"])
		var sz: float = float(layer["sz"])
		var yy: float = float(layer["y"])
		# 8-point chamfered octagon per layer for crisp corner bevels
		var cx: float = maxf(0.005, sx - b * 0.55)
		var cz: float = maxf(0.005, sz - b * 0.55)
		rings.append([
			Vector3(cx, yy, sz),
			Vector3(sx, yy, cz),
			Vector3(sx, yy, -cz),
			Vector3(cx, yy, -sz),
			Vector3(-cx, yy, -sz),
			Vector3(-sx, yy, -cz),
			Vector3(-sx, yy, cz),
			Vector3(-cx, yy, sz),
		])

	for li in range(layers.size() - 1):
		var r0: Array = rings[li]
		var r1: Array = rings[li + 1]
		var sh0: float = float(layers[li]["sh"])
		var sh1: float = float(layers[li + 1]["sh"])
		var y_mid: float = (float(layers[li]["y"]) + float(layers[li + 1]["y"])) * 0.5
		for i in range(8):
			var j: int = (i + 1) % 8
			var p0: Vector3 = r0[i]
			var p1: Vector3 = r0[j]
			var q0: Vector3 = r1[i]
			var q1: Vector3 = r1[j]
			var out_v: Vector3 = (p0 + p1 + q0 + q1) * 0.25 - Vector3(0.0, y_mid, 0.0)
			_add_quad(st, p0, p1, q1, q0, out_v, sh0, sh0, sh1, sh1)

	# Bottom & top octagonal caps
	var bot_c: Vector3 = Vector3(0.0, -hy, 0.0)
	var top_c: Vector3 = Vector3(0.0, hy, 0.0)
	var bot_sh: float = float(layers[0]["sh"])
	var top_sh: float = float(layers[3]["sh"])
	for i in range(8):
		var j: int = (i + 1) % 8
		_add_tri(st, bot_c, rings[0][i], rings[0][j], Vector3.DOWN, bot_sh, bot_sh, bot_sh)
		_add_tri(st, top_c, rings[3][j], rings[3][i], Vector3.UP, top_sh, top_sh, top_sh)

	var mesh: ArrayMesh = st.commit()
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds a faceted diamond-cross-section sword / falchion / greatsword blade pointing along -Z
## centered around Z=0 so existing WeaponPivot offsets stay aligned.
static func sword_blade(
	cache_key: String,
	length: float,
	width: float,
	thickness: float,
	tip_ratio: float = 0.24,
	curve_x: float = 0.0,
	base_flare: float = 1.15
) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key]

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_l: float = length * 0.5
	var z_base: float = half_l
	var z_mid: float = half_l - length * (1.0 - tip_ratio)
	var z_tip: float = -half_l

	var w0: float = width * 0.5 * base_flare
	var t0: float = thickness * 0.5 * 1.15
	var w1: float = width * 0.5 * 0.86
	var t1: float = thickness * 0.5 * 0.85

	var mid_x: float = curve_x * 0.45
	var tip_x: float = curve_x

	# 4-point diamond cross section at base and shoulder
	var b_pts: Array = [
		Vector3(0.0, t0, z_base),
		Vector3(w0, 0.0, z_base),
		Vector3(0.0, -t0, z_base),
		Vector3(-w0, 0.0, z_base),
	]
	var m_pts: Array = [
		Vector3(mid_x, t1, z_mid),
		Vector3(mid_x + w1, 0.0, z_mid),
		Vector3(mid_x, -t1, z_mid),
		Vector3(mid_x - w1, 0.0, z_mid),
	]
	var tip_pt: Vector3 = Vector3(tip_x, 0.0, z_tip)

	# Blade body facets
	for i in range(4):
		var j: int = (i + 1) % 4
		var p0: Vector3 = b_pts[i]
		var p1: Vector3 = b_pts[j]
		var q0: Vector3 = m_pts[i]
		var q1: Vector3 = m_pts[j]
		var mid_axis: Vector3 = Vector3(mid_x * 0.5, 0.0, (z_base + z_mid) * 0.5)
		var out_v: Vector3 = (p0 + p1 + q0 + q1) * 0.25 - mid_axis
		_add_quad(st, p0, p1, q1, q0, out_v, 0.90, 0.90, 1.04, 1.04)

		# Tapered sharp faceted tip
		var tip_axis: Vector3 = Vector3((mid_x + tip_x) * 0.5, 0.0, (z_mid + z_tip) * 0.5)
		var out_tip: Vector3 = (q0 + q1 + tip_pt) / 3.0 - tip_axis
		_add_tri(st, q0, q1, tip_pt, out_tip, 1.02, 1.02, 1.12)

	# Base cap
	var b_center: Vector3 = Vector3(0.0, 0.0, z_base)
	for i in range(4):
		var j: int = (i + 1) % 4
		_add_tri(st, b_center, b_pts[i], b_pts[j], Vector3.BACK, 0.8, 0.85, 0.85)

	var mesh: ArrayMesh = st.commit()
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds an arched low-poly knight/boss shoulder pauldron.
static func pauldron(
	cache_key: String,
	width: float,
	height: float,
	depth: float,
	arch_drop: float = 0.08
) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key]

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hw: float = width * 0.5
	var hh: float = height * 0.5
	var hd: float = depth * 0.5

	# Sculpted arched shell: 3 cross-sections along X (inner, crown, outer rim)
	var xs: Array = [-hw, 0.0, hw]
	var top_ys: Array = [hh * 0.72, hh, hh * 0.35 - arch_drop]
	var bot_ys: Array = [-hh * 0.45, -hh * 0.12, -hh * 0.85]
	var z_scales: Array = [0.82, 1.0, 0.92]

	var rings: Array = []
	for k in range(3):
		var xk: float = xs[k]
		var ty: float = top_ys[k]
		var by: float = bot_ys[k]
		var my: float = (ty + by) * 0.5 + hh * 0.14
		var zd: float = hd * z_scales[k]
		var zc: float = zd * 0.55
		rings.append([
			Vector3(xk, ty, zc),
			Vector3(xk, my, zd),
			Vector3(xk, by, zc),
			Vector3(xk, by, -zc),
			Vector3(xk, my, -zd),
			Vector3(xk, ty, -zc),
		])

	for k in range(2):
		var r0: Array = rings[k]
		var r1: Array = rings[k + 1]
		var sh0: float = 1.04 if k == 0 else 1.06
		var sh1: float = 1.06 if k == 0 else 0.88
		var mid_x: float = (xs[k] + xs[k + 1]) * 0.5
		for i in range(6):
			var j: int = (i + 1) % 6
			var out_v: Vector3 = (r0[i] + r0[j] + r1[i] + r1[j]) * 0.25 - Vector3(mid_x, -hh * 0.2, 0.0)
			_add_quad(st, r0[i], r0[j], r1[j], r1[i], out_v, sh0, sh0, sh1, sh1)

	# End caps
	var c0: Vector3 = Vector3(xs[0], 0.0, 0.0)
	var c2: Vector3 = Vector3(xs[2], -hh * 0.25, 0.0)
	for i in range(6):
		var j: int = (i + 1) % 6
		_add_tri(st, c0, rings[0][i], rings[0][j], Vector3.LEFT, 0.88, 0.92, 0.92)
		_add_tri(st, c2, rings[2][j], rings[2][i], Vector3.RIGHT, 0.84, 0.88, 0.88)

	var mesh: ArrayMesh = st.commit()
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds a flared, subtly curved, hem-notched low-poly cape centered around Y=0.
static func cape(
	cache_key: String,
	top_w: float,
	bottom_w: float,
	length: float,
	thickness: float = 0.055,
	billow_z: float = 0.08,
	notch_depth: float = 0.09
) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key]

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_l: float = length * 0.5
	var ht: float = thickness * 0.5
	# 4 rows top-to-bottom, 3 columns left-center-right
	var rows: int = 4
	var front_grid: Array = []
	var back_grid: Array = []

	for r in range(rows):
		var t: float = float(r) / float(rows - 1)
		var yy: float = lerpf(half_l, -half_l, t)
		var hw: float = lerpf(top_w * 0.5, bottom_w * 0.5, t)
		var zb: float = sin(t * PI * 0.85) * billow_z
		var center_y: float = yy + (notch_depth if r == rows - 1 else 0.0)
		var f_row: Array = [
			Vector3(-hw, yy, zb - ht),
			Vector3(0.0, center_y, zb + 0.04 - ht),
			Vector3(hw, yy, zb - ht),
		]
		var b_row: Array = [
			Vector3(-hw, yy, zb + ht),
			Vector3(0.0, center_y, zb + 0.04 + ht),
			Vector3(hw, yy, zb + ht),
		]
		front_grid.append(f_row)
		back_grid.append(b_row)

	for r in range(rows - 1):
		var sh0: float = lerpf(1.04, 0.82, float(r) / float(rows - 1))
		var sh1: float = lerpf(1.04, 0.82, float(r + 1) / float(rows - 1))
		for c in range(2):
			# Back face (+Z outward)
			_add_quad(
				st,
				back_grid[r][c], back_grid[r][c + 1],
				back_grid[r + 1][c + 1], back_grid[r + 1][c],
				Vector3.BACK, sh0, sh0, sh1, sh1
			)
			# Front/inner face (-Z outward)
			_add_quad(
				st,
				front_grid[r][c + 1], front_grid[r][c],
				front_grid[r + 1][c], front_grid[r + 1][c + 1],
				Vector3.FORWARD, sh0 * 0.88, sh0 * 0.88, sh1 * 0.88, sh1 * 0.88
			)
		# Left & right rim edges
		_add_quad(
			st,
			front_grid[r][0], back_grid[r][0],
			back_grid[r + 1][0], front_grid[r + 1][0],
			Vector3.LEFT, sh0, sh0, sh1, sh1
		)
		_add_quad(
			st,
			back_grid[r][2], front_grid[r][2],
			front_grid[r + 1][2], back_grid[r + 1][2],
			Vector3.RIGHT, sh0, sh0, sh1, sh1
		)

	# Top & bottom rim caps
	for c in range(2):
		_add_quad(st, front_grid[0][c], front_grid[0][c + 1], back_grid[0][c + 1], back_grid[0][c], Vector3.UP, 1.05, 1.05, 1.05, 1.05)
		var lr: int = rows - 1
		_add_quad(st, back_grid[lr][c], back_grid[lr][c + 1], front_grid[lr][c + 1], front_grid[lr][c], Vector3.DOWN, 0.8, 0.8, 0.8, 0.8)

	var mesh: ArrayMesh = st.commit()
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds a faceted gem/crystal bipyramid.
static func crystal(cache_key: String, radius: float, height: float, sides: int = 6) -> ArrayMesh:
	var hh: float = height * 0.5
	return lathe(
		cache_key,
		[
			Vector3(0.0, -hh, 0.84),
			Vector3(radius * 0.78, -hh * 0.36, 0.94),
			Vector3(radius, hh * 0.14, 1.08),
			Vector3(0.0, hh, 1.12),
		],
		sides,
		1.0,
		1.0,
		false,
		false
	)


## Builds a curved tapered low-poly horn, fang, spire, or staff prong extending from origin toward +Y / curve_dir.
static func curved_horn(
	cache_key: String,
	length: float,
	base_r: float,
	tip_r: float,
	curve_offset: Vector3,
	segments: int = 4,
	sides: int = 5
) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key]

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var centers: Array = []
	var rings: Array = []
	for s in range(segments + 1):
		var t: float = float(s) / float(segments)
		var center: Vector3 = Vector3(0.0, t * length, 0.0) + curve_offset * (t * t)
		centers.append(center)

	for s in range(segments + 1):
		var t: float = float(s) / float(segments)
		var rad: float = lerpf(base_r, tip_r, t)
		var tangent: Vector3
		if s == 0:
			tangent = (centers[1] - centers[0]).normalized()
		elif s == segments:
			tangent = (centers[s] - centers[s - 1]).normalized()
		else:
			tangent = (centers[s + 1] - centers[s - 1]).normalized()

		var ref_up: Vector3 = Vector3.RIGHT if absf(tangent.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
		var u: Vector3 = tangent.cross(ref_up).normalized()
		var v: Vector3 = tangent.cross(u).normalized()

		var pts: Array = []
		for i in range(sides):
			var ang: float = TAU * float(i) / float(sides)
			pts.append(centers[s] + (u * cos(ang) + v * sin(ang)) * rad)
		rings.append(pts)

	for s in range(segments):
		var r0: Array = rings[s]
		var r1: Array = rings[s + 1]
		var c_mid: Vector3 = (centers[s] + centers[s + 1]) * 0.5
		var sh0: float = lerpf(0.86, 1.06, float(s) / float(segments))
		var sh1: float = lerpf(0.86, 1.06, float(s + 1) / float(segments))
		for i in range(sides):
			var j: int = (i + 1) % sides
			var out_v: Vector3 = (r0[i] + r0[j] + r1[i] + r1[j]) * 0.25 - c_mid
			_add_quad(st, r0[i], r0[j], r1[j], r1[i], out_v, sh0, sh0, sh1, sh1)

	# Tip & base caps
	var last_c: Vector3 = centers[segments]
	var tip_dir: Vector3 = (centers[segments] - centers[segments - 1]).normalized()
	for i in range(sides):
		var j: int = (i + 1) % sides
		_add_tri(st, centers[0], rings[0][i], rings[0][j], Vector3.DOWN, 0.8, 0.85, 0.85)
		_add_tri(st, last_c + tip_dir * (tip_r * 1.1), rings[segments][j], rings[segments][i], tip_dir, 1.08, 1.02, 1.02)

	var mesh: ArrayMesh = st.commit()
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds a faceted medieval kite shield facing -Z.
static func shield(cache_key: String, width: float, height: float, thickness: float = 0.08) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key]

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hw: float = width * 0.5
	var hh: float = height * 0.5
	var ht: float = thickness * 0.5

	var rim_2d: Array = [
		Vector2(0.0, hh),
		Vector2(hw * 0.92, hh * 0.78),
		Vector2(hw, hh * 0.12),
		Vector2(hw * 0.68, -hh * 0.52),
		Vector2(0.0, -hh),
		Vector2(-hw * 0.68, -hh * 0.52),
		Vector2(-hw, hh * 0.12),
		Vector2(-hw * 0.92, hh * 0.78),
	]

	var front_rim: Array = []
	var back_rim: Array = []
	for p in rim_2d:
		front_rim.append(Vector3(p.x, p.y, -ht))
		back_rim.append(Vector3(p.x, p.y, ht))

	var boss_front: Vector3 = Vector3(0.0, hh * 0.08, -ht - thickness * 0.85)
	var boss_back: Vector3 = Vector3(0.0, hh * 0.08, ht + thickness * 0.25)

	var n_pts: int = rim_2d.size()
	for i in range(n_pts):
		var j: int = (i + 1) % n_pts
		_add_tri(st, boss_front, front_rim[i], front_rim[j], Vector3.FORWARD, 1.08, 0.94, 0.94)
		_add_tri(st, boss_back, back_rim[j], back_rim[i], Vector3.BACK, 0.82, 0.78, 0.78)
		var out_edge: Vector3 = Vector3(rim_2d[i].x + rim_2d[j].x, rim_2d[i].y + rim_2d[j].y, 0.0)
		_add_quad(st, front_rim[i], front_rim[j], back_rim[j], back_rim[i], out_edge, 0.92, 0.92, 0.84, 0.84)

	var mesh: ArrayMesh = st.commit()
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds a domed faceted treasure chest lid centered at Y=0.
static func chest_lid(cache_key: String, width: float, height: float, depth: float) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key]

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var hw: float = width * 0.5
	var hd: float = depth * 0.5
	# Arch profile in YZ extruded along X
	var prof: Array = [
		Vector2(-hd, 0.0),
		Vector2(-hd * 0.94, height * 0.62),
		Vector2(-hd * 0.48, height),
		Vector2(hd * 0.48, height),
		Vector2(hd * 0.94, height * 0.62),
		Vector2(hd, 0.0),
	]

	var left_pts: Array = []
	var right_pts: Array = []
	for p in prof:
		left_pts.append(Vector3(-hw, p.y, p.x))
		right_pts.append(Vector3(hw, p.y, p.x))

	for i in range(prof.size() - 1):
		var out_v: Vector3 = Vector3(0.0, (prof[i].y + prof[i + 1].y) * 0.5, (prof[i].x + prof[i + 1].x) * 0.5)
		_add_quad(st, left_pts[i], right_pts[i], right_pts[i + 1], left_pts[i + 1], out_v, 0.95, 0.95, 1.05, 1.05)

	# Bottom flat seal
	_add_quad(st, left_pts[0], left_pts[prof.size() - 1], right_pts[prof.size() - 1], right_pts[0], Vector3.DOWN, 0.75, 0.75, 0.75, 0.75)

	# Left and right end caps
	var lc: Vector3 = Vector3(-hw, height * 0.35, 0.0)
	var rc: Vector3 = Vector3(hw, height * 0.35, 0.0)
	for i in range(prof.size() - 1):
		_add_tri(st, lc, left_pts[i], left_pts[i + 1], Vector3.LEFT, 0.92, 0.95, 0.95)
		_add_tri(st, rc, right_pts[i + 1], right_pts[i], Vector3.RIGHT, 0.92, 0.95, 0.95)
	_add_tri(st, lc, left_pts[prof.size() - 1], left_pts[0], Vector3.LEFT, 0.85, 0.85, 0.85)
	_add_tri(st, rc, right_pts[0], right_pts[prof.size() - 1], Vector3.RIGHT, 0.85, 0.85, 0.85)

	var mesh: ArrayMesh = st.commit()
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds a curved or gently pointed Gothic/storybook arch ring in the XY plane
## spanning [-span*0.5 .. +span*0.5] with springline at Y=0 and crown at Y=rise.
static func arch_ring(
	cache_key: String,
	span: float,
	rise: float,
	thickness: float = 0.22,
	depth: float = 0.42,
	segments: int = 8,
	pointed: bool = false
) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key]

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_w: float = span * 0.5
	var hd: float = depth * 0.5
	var segs: int = maxi(4, segments)

	var in_f: Array = []
	var in_b: Array = []
	var out_f: Array = []
	var out_b: Array = []
	var dirs: Array = []

	for i in range(segs + 1):
		var u: float = float(i) / float(segs)
		var ang: float = PI * (1.0 - u)
		var ca: float = cos(ang)
		var sa: float = sin(ang)
		var ix: float = ca * half_w
		var iy: float = sa * rise
		if pointed:
			var peak: float = 1.0 - absf(u * 2.0 - 1.0)
			iy += peak * peak * rise * 0.30
		var d2: Vector2 = Vector2(ca, sa).normalized()
		var ox: float = ix + d2.x * thickness
		var oy: float = iy + d2.y * thickness
		dirs.append(Vector3(d2.x, d2.y, 0.0))
		in_f.append(Vector3(ix, iy, hd))
		in_b.append(Vector3(ix, iy, -hd))
		out_f.append(Vector3(ox, oy, hd))
		out_b.append(Vector3(ox, oy, -hd))

	for i in range(segs):
		var sh0: float = 0.90 + sin(PI * float(i) / float(segs)) * 0.16
		var sh1: float = 0.90 + sin(PI * float(i + 1) / float(segs)) * 0.16
		var out_dir: Vector3 = ((dirs[i] as Vector3) + (dirs[i + 1] as Vector3)).normalized()
		# Front face (+Z)
		_add_quad(st, in_f[i], out_f[i], out_f[i + 1], in_f[i + 1], Vector3.BACK, sh0, sh0, sh1, sh1)
		# Back face (-Z)
		_add_quad(st, in_b[i + 1], out_b[i + 1], out_b[i], in_b[i], Vector3.FORWARD, sh1 * 0.92, sh1 * 0.92, sh0 * 0.92, sh0 * 0.92)
		# Outer rim
		_add_quad(st, out_f[i], out_b[i], out_b[i + 1], out_f[i + 1], out_dir, sh0 * 1.04, sh0 * 1.04, sh1 * 1.04, sh1 * 1.04)
		# Inner soffit
		_add_quad(st, in_b[i], in_f[i], in_f[i + 1], in_b[i + 1], -out_dir, sh0 * 0.84, sh0 * 0.84, sh1 * 0.84, sh1 * 0.84)

	# Bottom springline end caps
	_add_quad(st, in_b[0], out_b[0], out_f[0], in_f[0], Vector3.DOWN, 0.82, 0.82, 0.82, 0.82)
	_add_quad(st, in_f[segs], out_f[segs], out_b[segs], in_b[segs], Vector3.DOWN, 0.82, 0.82, 0.82, 0.82)

	var mesh: ArrayMesh = st.commit()
	_mesh_cache[cache_key] = mesh
	return mesh
