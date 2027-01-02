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
	roughness: float = 0.58,
	emission_col: Color = Color(0, 0, 0, 0),
	emission_energy: float = 0.0,
	transparent: bool = false
) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	# Grounded realistic PBR material (Burley diffuse + GGX specular, natural saturation)
	var pbr_albedo: Color = Color.from_hsv(
		albedo.h,
		clampf(albedo.s * 0.86, 0.0, 0.84),
		clampf(albedo.v * 0.96, 0.04, 0.96),
		albedo.a
	)
	mat.albedo_color = pbr_albedo
	mat.metallic = clampf(metallic, 0.0, 0.94)
	mat.roughness = clampf(roughness, 0.22, 0.90)
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mat.rim_enabled = false
	mat.vertex_color_use_as_albedo = true
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission_col
		mat.emission_energy_multiplier = minf(emission_energy, 1.85)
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


static func _uv_for(p: Vector3, n: Vector3) -> Vector2:
	var ax: float = absf(n.x)
	var ay: float = absf(n.y)
	var az: float = absf(n.z)
	if ay >= ax and ay >= az:
		return Vector2(p.x, p.z)
	if ax >= az:
		return Vector2(p.z, p.y)
	return Vector2(p.x, p.y)


static func _commit_mesh(st: SurfaceTool) -> ArrayMesh:
	st.generate_tangents()
	return st.commit()


## Adds a single flat-shaded triangle with guaranteed clockwise front-face winding
## facing in the general direction of out_hint, with clean UVs for tangent generation.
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

	# Subtle neutral PBR ambient-occlusion vertex shading (let real PBR lights & normals shape form)
	var ao_bias: float = clampf(0.95 + n.y * 0.07, 0.86, 1.04)
	var ca: float = clampf(lerpf(1.0, shade_a, 0.48) * ao_bias, 0.78, 1.04)
	var cb: float = clampf(lerpf(1.0, shade_b, 0.48) * ao_bias, 0.78, 1.04)
	var cc: float = clampf(lerpf(1.0, shade_c, 0.48) * ao_bias, 0.78, 1.04)

	st.set_normal(n)
	st.set_uv(_uv_for(a, n))
	st.set_color(Color(ca, ca, ca, 1.0))
	st.add_vertex(a)

	st.set_normal(n)
	st.set_uv(_uv_for(b, n))
	st.set_color(Color(cb, cb, cb, 1.0))
	st.add_vertex(b)

	st.set_normal(n)
	st.set_uv(_uv_for(c, n))
	st.set_color(Color(cc, cc, cc, 1.0))
	st.add_vertex(c)


static func _add_smooth_tri(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	na: Vector3,
	nb: Vector3,
	nc: Vector3,
	out_hint: Vector3,
	shade_a: float = 1.0,
	shade_b: float = 1.0,
	shade_c: float = 1.0
) -> void:
	var fn: Vector3 = (c - a).cross(b - a)
	if fn.length_squared() < 1e-10:
		return
	if fn.dot(out_hint) < 0.0:
		var tmp_v: Vector3 = b
		b = c
		c = tmp_v
		var tmp_n: Vector3 = nb
		nb = nc
		nc = tmp_n
		var tmp_s: float = shade_b
		shade_b = shade_c
		shade_c = tmp_s

	var uv_n: Vector3 = fn.normalized()
	var verts: Array = [a, b, c]
	var norms: Array = [na.normalized(), nb.normalized(), nc.normalized()]
	var shades: Array = [shade_a, shade_b, shade_c]
	for vi in range(3):
		var vn: Vector3 = norms[vi]
		var fl: float = clampf(0.95 + vn.y * 0.06, 0.86, 1.03)
		var cv: float = clampf(lerpf(1.0, float(shades[vi]), 0.48) * fl, 0.80, 1.04)
		st.set_normal(vn)
		st.set_uv(_uv_for(verts[vi], uv_n))
		st.set_color(Color(cv, cv, cv, 1.0))
		st.add_vertex(verts[vi])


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

	var is_mob: bool = GameState.is_mobile_platform()
	var eff_sides: int = (clampi(sides * 2, 10, 16) if is_mob else clampi(sides * 4, 28, 44)) if sides >= 5 else sides
	var use_smooth: bool = sides >= 5

	var ring_pts: Array = []
	var ring_norms: Array = []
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
		for s in range(eff_sides):
			var ang: float = (TAU * float(s) / float(eff_sides)) + twist
			pts.append(Vector3(cos(ang) * rad * scale_x, yy, sin(ang) * rad * scale_z))
		ring_pts.append(pts)

	# Precompute smooth radial+slope normals for curved lathe surfaces
	var inv_sx: float = 1.0 / maxf(scale_x, 0.05)
	var inv_sz: float = 1.0 / maxf(scale_z, 0.05)
	for r_idx in range(rings.size()):
		var i_prev: int = maxi(0, r_idx - 1)
		var i_next: int = mini(rings.size() - 1, r_idx + 1)
		var dr: float = float(ring_rads[i_next]) - float(ring_rads[i_prev])
		var dy: float = float(ring_ys[i_next]) - float(ring_ys[i_prev])
		var slope_len: float = maxf(sqrt(dr * dr + dy * dy), 0.0001)
		var nr: float = dy / slope_len
		var ny: float = -dr / slope_len
		if nr < 0.0:
			nr = -nr
			ny = -ny
		var twist: float = phase_offset + float(r_idx) * twist_per_ring
		var n_arr: Array = []
		for s in range(eff_sides):
			var ang: float = (TAU * float(s) / float(eff_sides)) + twist
			var vn: Vector3 = Vector3(cos(ang) * nr * inv_sx, ny, sin(ang) * nr * inv_sz)
			n_arr.append(vn.normalized() if vn.length_squared() > 1e-6 else Vector3.UP)
		ring_norms.append(n_arr)

	for r_idx in range(rings.size() - 1):
		var bot: Array = ring_pts[r_idx]
		var top: Array = ring_pts[r_idx + 1]
		var nb_arr: Array = ring_norms[r_idx]
		var nt_arr: Array = ring_norms[r_idx + 1]
		var s_bot: float = ring_shades[r_idx]
		var s_top: float = ring_shades[r_idx + 1]
		var y_mid: float = (ring_ys[r_idx] + ring_ys[r_idx + 1]) * 0.5
		var r_bot: float = ring_rads[r_idx]
		var r_top: float = ring_rads[r_idx + 1]

		for s in range(eff_sides):
			var sn: int = (s + 1) % eff_sides
			var b0: Vector3 = bot[s]
			var b1: Vector3 = bot[sn]
			var t0: Vector3 = top[s]
			var t1: Vector3 = top[sn]
			var center_mid: Vector3 = Vector3(0.0, y_mid, 0.0)
			var quad_mid: Vector3 = (b0 + b1 + t0 + t1) * 0.25
			var out_dir: Vector3 = quad_mid - center_mid
			if out_dir.length_squared() < 1e-6:
				out_dir = Vector3.UP if r_top < r_bot else Vector3.DOWN

			if use_smooth:
				var nb0: Vector3 = nb_arr[s]
				var nb1: Vector3 = nb_arr[sn]
				var nt0: Vector3 = nt_arr[s]
				var nt1: Vector3 = nt_arr[sn]
				if r_bot < 0.0005 and r_top >= 0.0005:
					_add_smooth_tri(st, b0, t1, t0, Vector3.DOWN, nt1, nt0, out_dir, s_bot, s_top, s_top)
				elif r_top < 0.0005 and r_bot >= 0.0005:
					_add_smooth_tri(st, b0, b1, t0, nb0, nb1, Vector3.UP, out_dir, s_bot, s_bot, s_top)
				else:
					_add_smooth_tri(st, b0, b1, t1, nb0, nb1, nt1, out_dir, s_bot, s_bot, s_top)
					_add_smooth_tri(st, b0, t1, t0, nb0, nt1, nt0, out_dir, s_bot, s_top, s_top)
			else:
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
		for s in range(eff_sides):
			var sn: int = (s + 1) % eff_sides
			_add_tri(st, c_bot, pts_b[s], pts_b[sn], Vector3.DOWN, sh_b * 0.85, sh_b, sh_b)

	if cap_top and rings.size() > 0 and ring_rads[rings.size() - 1] > 0.001:
		var last: int = rings.size() - 1
		var c_top: Vector3 = Vector3(0.0, ring_ys[last], 0.0)
		var pts_t: Array = ring_pts[last]
		var sh_t: float = ring_shades[last]
		for s in range(eff_sides):
			var sn: int = (s + 1) % eff_sides
			_add_tri(st, c_top, pts_t[sn], pts_t[s], Vector3.UP, sh_t * 1.04, sh_t, sh_t)

	var mesh: ArrayMesh = _commit_mesh(st)
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds a smoothly chamfered/beveled tapered armor & architectural block with
## rounded corner bevels and smooth specular normals (eliminates harsh blocky facets).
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

	# 4 vertical cross-section rings with smooth rounded bevel normals
	var layers: Array = [
		{"y": -hy, "sx": maxf(0.01, hx * bot_scale.x - b), "sz": maxf(0.01, hz * bot_scale.y - b), "sh": bot_shade * 0.9, "ny": -0.78},
		{"y": -hy + b, "sx": hx * bot_scale.x, "sz": hz * bot_scale.y, "sh": bot_shade, "ny": -0.18},
		{"y": hy - b, "sx": hx * top_scale.x, "sz": hz * top_scale.y, "sh": top_shade, "ny": 0.18},
		{"y": hy, "sx": maxf(0.01, hx * top_scale.x - b), "sz": maxf(0.01, hz * top_scale.y - b), "sh": top_shade * 1.04, "ny": 0.78},
	]

	var rings: Array = []
	var ring_norms: Array = []
	for layer in layers:
		var sx: float = float(layer["sx"])
		var sz: float = float(layer["sz"])
		var yy: float = float(layer["y"])
		var ny: float = float(layer["ny"])
		var cx: float = maxf(0.005, sx - b * 0.58)
		var cz: float = maxf(0.005, sz - b * 0.58)
		var pts: Array = [
			Vector3(cx, yy, sz),
			Vector3(sx, yy, cz),
			Vector3(sx, yy, -cz),
			Vector3(cx, yy, -sz),
			Vector3(-cx, yy, -sz),
			Vector3(-sx, yy, -cz),
			Vector3(-sx, yy, cz),
			Vector3(-cx, yy, sz),
		]
		var dirs_xz: Array = [
			Vector3(0.32, ny, 0.95),
			Vector3(0.95, ny, 0.32),
			Vector3(0.95, ny, -0.32),
			Vector3(0.32, ny, -0.95),
			Vector3(-0.32, ny, -0.95),
			Vector3(-0.95, ny, -0.32),
			Vector3(-0.95, ny, 0.32),
			Vector3(-0.32, ny, 0.95),
		]
		var norms: Array = []
		for d in dirs_xz:
			norms.append((d as Vector3).normalized())
		rings.append(pts)
		ring_norms.append(norms)

	for li in range(layers.size() - 1):
		var r0: Array = rings[li]
		var r1: Array = rings[li + 1]
		var n0: Array = ring_norms[li]
		var n1: Array = ring_norms[li + 1]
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
			_add_smooth_tri(st, p0, p1, q1, n0[i], n0[j], n1[j], out_v, sh0, sh0, sh1)
			_add_smooth_tri(st, p0, q1, q0, n0[i], n1[j], n1[i], out_v, sh0, sh1, sh1)

	# Bottom & top octagonal caps
	var bot_c: Vector3 = Vector3(0.0, -hy, 0.0)
	var top_c: Vector3 = Vector3(0.0, hy, 0.0)
	var bot_sh: float = float(layers[0]["sh"])
	var top_sh: float = float(layers[3]["sh"])
	for i in range(8):
		var j: int = (i + 1) % 8
		_add_tri(st, bot_c, rings[0][i], rings[0][j], Vector3.DOWN, bot_sh, bot_sh, bot_sh)
		_add_tri(st, top_c, rings[3][j], rings[3][i], Vector3.UP, top_sh, top_sh, top_sh)

	var mesh: ArrayMesh = _commit_mesh(st)
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds a forged medieval blade with sculpted central spine/fuller ridge and
## beveled cutting edges pointing along -Z centered around Z=0.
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
	var w1: float = width * 0.5 * 0.84
	var t1: float = thickness * 0.5 * 0.82

	var mid_x: float = curve_x * 0.45
	var tip_x: float = curve_x

	# 6-point hexagonal fuller/bevel cross section (flat fuller spine + keen edge bevels)
	var b_pts: Array = [
		Vector3(w0 * 0.26, t0, z_base),
		Vector3(w0, 0.0, z_base),
		Vector3(w0 * 0.26, -t0, z_base),
		Vector3(-w0 * 0.26, -t0, z_base),
		Vector3(-w0, 0.0, z_base),
		Vector3(-w0 * 0.26, t0, z_base),
	]
	var m_pts: Array = [
		Vector3(mid_x + w1 * 0.22, t1, z_mid),
		Vector3(mid_x + w1, 0.0, z_mid),
		Vector3(mid_x + w1 * 0.22, -t1, z_mid),
		Vector3(mid_x - w1 * 0.22, -t1, z_mid),
		Vector3(mid_x - w1, 0.0, z_mid),
		Vector3(mid_x - w1 * 0.22, t1, z_mid),
	]
	var tip_pt: Vector3 = Vector3(tip_x, 0.0, z_tip)

	for i in range(6):
		var j: int = (i + 1) % 6
		var p0: Vector3 = b_pts[i]
		var p1: Vector3 = b_pts[j]
		var q0: Vector3 = m_pts[i]
		var q1: Vector3 = m_pts[j]
		var mid_axis: Vector3 = Vector3(mid_x * 0.5, 0.0, (z_base + z_mid) * 0.5)
		var out_v: Vector3 = (p0 + p1 + q0 + q1) * 0.25 - mid_axis
		_add_quad(st, p0, p1, q1, q0, out_v, 0.92, 0.92, 1.04, 1.04)

		var tip_axis: Vector3 = Vector3((mid_x + tip_x) * 0.5, 0.0, (z_mid + z_tip) * 0.5)
		var out_tip: Vector3 = (q0 + q1 + tip_pt) / 3.0 - tip_axis
		_add_tri(st, q0, q1, tip_pt, out_tip, 1.02, 1.02, 1.10)

	var b_center: Vector3 = Vector3(0.0, 0.0, z_base)
	for i in range(6):
		var j: int = (i + 1) % 6
		_add_tri(st, b_center, b_pts[i], b_pts[j], Vector3.BACK, 0.8, 0.85, 0.85)

	var mesh: ArrayMesh = _commit_mesh(st)
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds a high-resolution smooth anatomical ellipsoid (ideal for heads, eyeballs,
## deltoids, muscles, joints, and organic creature anatomy) with analytical smooth normals.
static func sculpted_sphere(
	cache_key: String,
	rx: float,
	ry: float,
	rz: float,
	lat_rings: int = 10,
	lon_segs: int = 18
) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key]

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var is_mob: bool = GameState.is_mobile_platform()
	var rings_v: int = clampi(lat_rings, 8, 14) if is_mob else clampi(lat_rings * 2, 14, 28)
	var segs_u: int = clampi(lon_segs, 12, 20) if is_mob else clampi(lon_segs * 2, 24, 44)
	var inv_rx: float = 1.0 / maxf(rx, 0.001)
	var inv_ry: float = 1.0 / maxf(ry, 0.001)
	var inv_rz: float = 1.0 / maxf(rz, 0.001)

	var grid_p: Array = []
	var grid_n: Array = []
	for r in range(rings_v + 1):
		var phi: float = PI * float(r) / float(rings_v) # 0 (top) to PI (bottom)
		var sp: float = sin(phi)
		var cp: float = cos(phi)
		var row_p: Array = []
		var row_n: Array = []
		for s in range(segs_u):
			var th: float = TAU * float(s) / float(segs_u)
			var ct: float = cos(th)
			var st_a: float = sin(th)
			var p: Vector3 = Vector3(sp * ct * rx, cp * ry, sp * st_a * rz)
			var n: Vector3 = Vector3(sp * ct * inv_rx, cp * inv_ry, sp * st_a * inv_rz).normalized()
			row_p.append(p)
			row_n.append(n)
		grid_p.append(row_p)
		grid_n.append(row_n)

	for r in range(rings_v):
		var sh0: float = lerpf(1.03, 0.86, float(r) / float(rings_v))
		var sh1: float = lerpf(1.03, 0.86, float(r + 1) / float(rings_v))
		for s in range(segs_u):
			var sn: int = (s + 1) % segs_u
			var p00: Vector3 = grid_p[r][s]
			var p01: Vector3 = grid_p[r][sn]
			var p10: Vector3 = grid_p[r + 1][s]
			var p11: Vector3 = grid_p[r + 1][sn]
			var n00: Vector3 = grid_n[r][s]
			var n01: Vector3 = grid_n[r][sn]
			var n10: Vector3 = grid_n[r + 1][s]
			var n11: Vector3 = grid_n[r + 1][sn]
			if r > 0:
				_add_smooth_tri(st, p00, p01, p11, n00, n01, n11, (p00 + p01 + p11) / 3.0, sh0, sh0, sh1)
			if r < rings_v - 1:
				_add_smooth_tri(st, p00, p11, p10, n00, n11, n10, (p00 + p11 + p10) / 3.0, sh0, sh1, sh1)

	var mesh: ArrayMesh = _commit_mesh(st)
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds a smoothly contoured medieval shoulder pauldron with curved bevels.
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

	# Smooth 9-section arched forged shell along X with 20-point rounded cross-section
	var secs: int = 9
	var segs: int = 20
	var rings: Array = []
	var norms: Array = []
	var centers: Array = []

	for k in range(secs):
		var u: float = float(k) / float(secs - 1) # 0..1 across width
		var xk: float = lerpf(-hw, hw, u)
		var dome: float = sin(u * PI)
		var cy: float = lerpf(hh * 0.14, -hh * 0.22 - arch_drop, u) + dome * hh * 0.28
		var ry: float = maxf(0.02, hh * (0.48 + dome * 0.30))
		var rz: float = maxf(0.02, hd * (0.78 + dome * 0.24))
		centers.append(Vector3(xk, cy, 0.0))
		var r_pts: Array = []
		var r_n: Array = []
		for i in range(segs):
			var ang: float = TAU * float(i) / float(segs)
			var ca: float = cos(ang)
			var sa: float = sin(ang)
			var p: Vector3 = Vector3(xk, cy + sa * ry, ca * rz)
			var n: Vector3 = Vector3((u - 0.5) * 0.45, sa / ry, ca / rz).normalized()
			r_pts.append(p)
			r_n.append(n)
		rings.append(r_pts)
		norms.append(r_n)

	for k in range(secs - 1):
		var sh0: float = lerpf(1.03, 0.90, float(k) / float(secs - 1))
		var sh1: float = lerpf(1.03, 0.90, float(k + 1) / float(secs - 1))
		var c_mid: Vector3 = (centers[k] + centers[k + 1]) * 0.5
		for i in range(segs):
			var j: int = (i + 1) % segs
			var out_v: Vector3 = (rings[k][i] + rings[k][j] + rings[k + 1][i] + rings[k + 1][j]) * 0.25 - c_mid
			_add_smooth_tri(st, rings[k][i], rings[k][j], rings[k + 1][j], norms[k][i], norms[k][j], norms[k + 1][j], out_v, sh0, sh0, sh1)
			_add_smooth_tri(st, rings[k][i], rings[k + 1][j], rings[k + 1][i], norms[k][i], norms[k + 1][j], norms[k + 1][i], out_v, sh0, sh1, sh1)

	for i in range(segs):
		var j: int = (i + 1) % segs
		_add_tri(st, centers[0], rings[0][i], rings[0][j], Vector3.LEFT, 0.90, 0.92, 0.92)
		_add_tri(st, centers[secs - 1], rings[secs - 1][j], rings[secs - 1][i], Vector3.RIGHT, 0.86, 0.88, 0.88)

	var mesh: ArrayMesh = _commit_mesh(st)
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds a high-res smoothly draped, pleated woven cloth cape centered around Y=0.
static func cape(
	cache_key: String,
	top_w: float,
	bottom_w: float,
	length: float,
	thickness: float = 0.045,
	billow_z: float = 0.08,
	notch_depth: float = 0.07
) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key]

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var half_l: float = length * 0.5
	var ht: float = thickness * 0.42
	var rows: int = 14
	var cols: int = 11
	var front_grid: Array = []
	var back_grid: Array = []
	var front_norms: Array = []
	var back_norms: Array = []

	for r in range(rows):
		var t: float = float(r) / float(rows - 1)
		var yy: float = lerpf(half_l, -half_l, t)
		var hw: float = lerpf(top_w * 0.5, bottom_w * 0.5, t)
		var zb: float = sin(t * PI * 0.85) * billow_z
		var f_row: Array = []
		var b_row: Array = []
		var fn_row: Array = []
		var bn_row: Array = []
		for c in range(cols):
			var u: float = float(c) / float(cols - 1) * 2.0 - 1.0 # -1..+1
			var xx: float = u * hw
			var pleat: float = cos(u * PI * 2.5) * 0.024 * t + (1.0 - u * u) * 0.036
			var dpleat_du: float = (-sin(u * PI * 2.5) * PI * 2.5 * 0.024 * t - 2.0 * u * 0.036) / maxf(hw, 0.05)
			var dzb_dy: float = -cos(t * PI * 0.85) * (PI * 0.85 * billow_z) / maxf(length, 0.1)
			var hem_y: float = yy + (notch_depth * (1.0 - absf(u)) if r == rows - 1 else 0.0)
			f_row.append(Vector3(xx, hem_y, zb + pleat - ht))
			b_row.append(Vector3(xx, hem_y, zb + pleat + ht))
			var bn: Vector3 = Vector3(-dpleat_du, -dzb_dy, 1.0).normalized()
			bn_row.append(bn)
			fn_row.append(-bn)
		front_grid.append(f_row)
		back_grid.append(b_row)
		front_norms.append(fn_row)
		back_norms.append(bn_row)

	for r in range(rows - 1):
		var sh0: float = lerpf(1.02, 0.88, float(r) / float(rows - 1))
		var sh1: float = lerpf(1.02, 0.88, float(r + 1) / float(rows - 1))
		for c in range(cols - 1):
			_add_smooth_tri(st, back_grid[r][c], back_grid[r][c + 1], back_grid[r + 1][c + 1], back_norms[r][c], back_norms[r][c + 1], back_norms[r + 1][c + 1], Vector3.BACK, sh0, sh0, sh1)
			_add_smooth_tri(st, back_grid[r][c], back_grid[r + 1][c + 1], back_grid[r + 1][c], back_norms[r][c], back_norms[r + 1][c + 1], back_norms[r + 1][c], Vector3.BACK, sh0, sh1, sh1)
			_add_smooth_tri(st, front_grid[r][c + 1], front_grid[r][c], front_grid[r + 1][c], front_norms[r][c + 1], front_norms[r][c], front_norms[r + 1][c], Vector3.FORWARD, sh0 * 0.92, sh0 * 0.92, sh1 * 0.92)
			_add_smooth_tri(st, front_grid[r][c + 1], front_grid[r + 1][c], front_grid[r + 1][c + 1], front_norms[r][c + 1], front_norms[r + 1][c], front_norms[r + 1][c + 1], Vector3.FORWARD, sh0 * 0.92, sh1 * 0.92, sh1 * 0.92)
		_add_quad(st, front_grid[r][0], back_grid[r][0], back_grid[r + 1][0], front_grid[r + 1][0], Vector3.LEFT, sh0, sh0, sh1, sh1)
		_add_quad(st, back_grid[r][cols - 1], front_grid[r][cols - 1], front_grid[r + 1][cols - 1], back_grid[r + 1][cols - 1], Vector3.RIGHT, sh0, sh0, sh1, sh1)

	for c in range(cols - 1):
		_add_quad(st, front_grid[0][c], front_grid[0][c + 1], back_grid[0][c + 1], back_grid[0][c], Vector3.UP, 1.03, 1.03, 1.03, 1.03)
		var lr: int = rows - 1
		_add_quad(st, back_grid[lr][c], back_grid[lr][c + 1], front_grid[lr][c + 1], front_grid[lr][c], Vector3.DOWN, 0.84, 0.84, 0.84, 0.84)

	var mesh: ArrayMesh = _commit_mesh(st)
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

	var is_mob: bool = GameState.is_mobile_platform()
	var eff_segs: int = maxi(segments * 2, 8) if is_mob else maxi(segments * 3, 14)
	var eff_sides: int = clampi(sides * 2, 8, 12) if is_mob else clampi(sides * 3, 16, 24)
	var centers: Array = []
	var rings: Array = []
	var ring_norms: Array = []
	for s in range(eff_segs + 1):
		var t: float = float(s) / float(eff_segs)
		var center: Vector3 = Vector3(0.0, t * length, 0.0) + curve_offset * (t * t)
		centers.append(center)

	for s in range(eff_segs + 1):
		var t: float = float(s) / float(eff_segs)
		var rad: float = lerpf(base_r, tip_r, t)
		var tangent: Vector3
		if s == 0:
			tangent = (centers[1] - centers[0]).normalized()
		elif s == eff_segs:
			tangent = (centers[s] - centers[s - 1]).normalized()
		else:
			tangent = (centers[s + 1] - centers[s - 1]).normalized()

		var ref_up: Vector3 = Vector3.RIGHT if absf(tangent.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
		var u: Vector3 = tangent.cross(ref_up).normalized()
		var v: Vector3 = tangent.cross(u).normalized()

		var pts: Array = []
		var norms: Array = []
		for i in range(eff_sides):
			var ang: float = TAU * float(i) / float(eff_sides)
			var r_dir: Vector3 = (u * cos(ang) + v * sin(ang)).normalized()
			pts.append(centers[s] + r_dir * rad)
			norms.append(r_dir)
		rings.append(pts)
		ring_norms.append(norms)

	for s in range(eff_segs):
		var r0: Array = rings[s]
		var r1: Array = rings[s + 1]
		var n0: Array = ring_norms[s]
		var n1: Array = ring_norms[s + 1]
		var c_mid: Vector3 = (centers[s] + centers[s + 1]) * 0.5
		var sh0: float = lerpf(0.88, 1.04, float(s) / float(eff_segs))
		var sh1: float = lerpf(0.88, 1.04, float(s + 1) / float(eff_segs))
		for i in range(eff_sides):
			var j: int = (i + 1) % eff_sides
			var out_v: Vector3 = (r0[i] + r0[j] + r1[i] + r1[j]) * 0.25 - c_mid
			_add_smooth_tri(st, r0[i], r0[j], r1[j], n0[i], n0[j], n1[j], out_v, sh0, sh0, sh1)
			_add_smooth_tri(st, r0[i], r1[j], r1[i], n0[i], n1[j], n1[i], out_v, sh0, sh1, sh1)

	# Tip & base caps
	var last_c: Vector3 = centers[eff_segs]
	var tip_dir: Vector3 = (centers[eff_segs] - centers[eff_segs - 1]).normalized()
	for i in range(eff_sides):
		var j: int = (i + 1) % eff_sides
		_add_tri(st, centers[0], rings[0][i], rings[0][j], Vector3.DOWN, 0.85, 0.88, 0.88)
		_add_tri(st, last_c + tip_dir * (tip_r * 1.1), rings[eff_segs][j], rings[eff_segs][i], tip_dir, 1.04, 1.0, 1.0)

	var mesh: ArrayMesh = _commit_mesh(st)
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds a smoothly curved domed medieval kite shield facing -Z.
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
		Vector2(hw * 0.52, hh * 0.94),
		Vector2(hw * 0.92, hh * 0.78),
		Vector2(hw, hh * 0.44),
		Vector2(hw, hh * 0.10),
		Vector2(hw * 0.88, -hh * 0.24),
		Vector2(hw * 0.66, -hh * 0.54),
		Vector2(hw * 0.36, -hh * 0.80),
		Vector2(0.0, -hh),
		Vector2(-hw * 0.36, -hh * 0.80),
		Vector2(-hw * 0.66, -hh * 0.54),
		Vector2(-hw * 0.88, -hh * 0.24),
		Vector2(-hw, hh * 0.10),
		Vector2(-hw, hh * 0.44),
		Vector2(-hw * 0.92, hh * 0.78),
		Vector2(-hw * 0.52, hh * 0.94),
	]

	var front_rim: Array = []
	var back_rim: Array = []
	var front_norms: Array = []
	for p in rim_2d:
		var arch_z: float = (p.x / maxf(hw, 0.01))
		arch_z = arch_z * arch_z * thickness * 0.65
		front_rim.append(Vector3(p.x, p.y, -ht + arch_z))
		back_rim.append(Vector3(p.x, p.y, ht + arch_z))
		front_norms.append(Vector3(p.x * 0.45 / maxf(hw, 0.01), p.y * 0.22 / maxf(hh, 0.01), -1.0).normalized())

	var boss_front: Vector3 = Vector3(0.0, hh * 0.08, -ht - thickness * 0.85)
	var boss_back: Vector3 = Vector3(0.0, hh * 0.08, ht + thickness * 0.25)

	var n_pts: int = rim_2d.size()
	for i in range(n_pts):
		var j: int = (i + 1) % n_pts
		_add_smooth_tri(st, boss_front, front_rim[i], front_rim[j], Vector3.FORWARD, front_norms[i], front_norms[j], Vector3.FORWARD, 1.06, 0.94, 0.94)
		_add_tri(st, boss_back, back_rim[j], back_rim[i], Vector3.BACK, 0.82, 0.78, 0.78)
		var out_edge: Vector3 = Vector3(rim_2d[i].x + rim_2d[j].x, rim_2d[i].y + rim_2d[j].y, 0.0)
		_add_quad(st, front_rim[i], front_rim[j], back_rim[j], back_rim[i], out_edge, 0.92, 0.92, 0.84, 0.84)

	var mesh: ArrayMesh = _commit_mesh(st)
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

	var mesh: ArrayMesh = _commit_mesh(st)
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
	var segs: int = maxi(12, segments * 2) if GameState.is_mobile_platform() else maxi(24, segments * 3)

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

	var mesh: ArrayMesh = _commit_mesh(st)
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds an organic, irregular 3D boulder / cliff crag / natural rock outcrop with
## multi-octave 3D displacement so maps never look like rigid 90-degree boxes.
static func organic_rock(
	cache_key: String,
	size: Vector3,
	seed_id: int = 1,
	crag_amp: float = 0.24,
	lat_rings: int = 10,
	lon_segs: int = 16,
	flatten_bottom: bool = false
) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key]

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rx: float = maxf(0.05, size.x * 0.5)
	var ry: float = maxf(0.05, size.y * 0.5)
	var rz: float = maxf(0.05, size.z * 0.5)
	var is_mob: bool = GameState.is_mobile_platform()
	var rings_v: int = clampi(int(round(float(lat_rings) * 0.7)), 6, 10) if is_mob else clampi(lat_rings, 8, 22)
	var segs_u: int = clampi(int(round(float(lon_segs) * 0.7)), 8, 14) if is_mob else clampi(lon_segs, 12, 32)
	var ph: float = float(seed_id) * 1.713

	var grid_p: Array = []
	for r in range(rings_v + 1):
		var phi: float = PI * float(r) / float(rings_v)
		var sp: float = sin(phi)
		var cp: float = cos(phi)
		var row: Array = []
		for s in range(segs_u):
			var th: float = TAU * float(s) / float(segs_u)
			var dx: float = sp * cos(th)
			var dy: float = cp
			var dz: float = sp * sin(th)
			# Multi-octave rock strata + natural cleavage planes (zero sterile symmetry)
			var n1: float = sin(dx * 2.9 + ph) * cos(dy * 3.1 - ph * 0.7) * sin(dz * 2.7 + ph * 1.3)
			var n2: float = sin(dx * 6.3 - dz * 5.1 + ph * 2.1) * cos(dy * 5.7 + ph) * 0.48
			var n3: float = cos((dx + dy - dz) * 8.4 + ph * 0.5) * 0.22
			var disp: float = 1.0 + clampf((n1 + n2 + n3) * crag_amp, -0.34, 0.36)
			# Subtle superellipsoid squaring so rock planes feel chiseled & geological
			var px: float = signf(dx) * pow(absf(dx), 0.86) * rx * disp
			var py: float = signf(dy) * pow(absf(dy), 0.88) * ry * disp
			var pz: float = signf(dz) * pow(absf(dz), 0.86) * rz * disp
			if flatten_bottom and py < -ry * 0.62:
				py = lerpf(py, -ry * 0.82, 0.72)
			row.append(Vector3(px, py, pz))
		grid_p.append(row)

	# Compute vertex normals from neighboring surface tangents for crisp organic shading
	var grid_n: Array = []
	for r in range(rings_v + 1):
		var nrow: Array = []
		var r_prev: int = maxi(0, r - 1)
		var r_next: int = mini(rings_v, r + 1)
		for s in range(segs_u):
			var s_prev: int = (s - 1 + segs_u) % segs_u
			var s_next: int = (s + 1) % segs_u
			var p_cur: Vector3 = grid_p[r][s]
			var du: Vector3 = (grid_p[r][s_next] as Vector3) - (grid_p[r][s_prev] as Vector3)
			var dv: Vector3 = (grid_p[r_next][s] as Vector3) - (grid_p[r_prev][s] as Vector3)
			var n_est: Vector3 = dv.cross(du)
			if n_est.length_squared() < 1e-8 or n_est.dot(p_cur) < 0.0:
				n_est = p_cur
			nrow.append(n_est.normalized() if n_est.length_squared() > 1e-8 else Vector3.UP)
		grid_n.append(nrow)

	for r in range(rings_v):
		var sh0: float = lerpf(1.04, 0.80, float(r) / float(rings_v))
		var sh1: float = lerpf(1.04, 0.80, float(r + 1) / float(rings_v))
		for s in range(segs_u):
			var sn: int = (s + 1) % segs_u
			var p00: Vector3 = grid_p[r][s]
			var p01: Vector3 = grid_p[r][sn]
			var p10: Vector3 = grid_p[r + 1][s]
			var p11: Vector3 = grid_p[r + 1][sn]
			var n00: Vector3 = grid_n[r][s]
			var n01: Vector3 = grid_n[r][sn]
			var n10: Vector3 = grid_n[r + 1][s]
			var n11: Vector3 = grid_n[r + 1][sn]
			if r > 0:
				_add_smooth_tri(st, p00, p01, p11, n00, n01, n11, (p00 + p01 + p11) / 3.0, sh0, sh0, sh1)
			if r < rings_v - 1:
				_add_smooth_tri(st, p00, p11, p10, n00, n11, n10, (p00 + p11 + p10) / 3.0, sh0, sh1, sh1)

	var mesh: ArrayMesh = _commit_mesh(st)
	_mesh_cache[cache_key] = mesh
	return mesh


## Builds a big, hand-chiseled 3D medieval stone block (pillowed front face, rounded
## worn corners, irregular chiseled edges — never a sterile 90-degree cube).
static func rough_hewn_stone(
	cache_key: String,
	size: Vector3,
	seed_id: int = 1,
	irregularity: float = 0.12
) -> ArrayMesh:
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key]

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var rx: float = maxf(0.04, size.x * 0.5)
	var ry: float = maxf(0.04, size.y * 0.5)
	var rz: float = maxf(0.04, size.z * 0.5)
	var is_mob: bool = GameState.is_mobile_platform()
	var rings_v: int = 5 if is_mob else 8
	var segs_u: int = 8 if is_mob else 14
	var ph: float = float(seed_id) * 2.317

	var grid_p: Array = []
	for r in range(rings_v + 1):
		var phi: float = PI * float(r) / float(rings_v)
		var sp: float = sin(phi)
		var cp: float = cos(phi)
		var row: Array = []
		for s in range(segs_u):
			var th: float = TAU * float(s) / float(segs_u)
			var dx: float = sp * cos(th)
			var dy: float = cp
			var dz: float = sp * sin(th)
			# Superellipsoid power 0.42 produces pillowed hand-hewn stone blocks with rounded edges
			var sx: float = signf(dx) * pow(absf(dx), 0.42)
			var sy: float = signf(dy) * pow(absf(dy), 0.44)
			var sz: float = signf(dz) * pow(absf(dz), 0.42)
			# Hand-chiseled organic asymmetry along edges and faces
			var chip: float = sin(dx * 3.8 + ph) * cos(dy * 4.2 - ph) * sin(dz * 3.5 + ph * 1.6)
			var edge_wear: float = cos((dx - dz) * 6.2 + ph * 0.8) * 0.42
			var scale_j: float = 1.0 + clampf((chip + edge_wear) * irregularity, -0.18, 0.18)
			row.append(Vector3(sx * rx * scale_j, sy * ry * scale_j, sz * rz * scale_j))
		grid_p.append(row)

	var grid_n: Array = []
	for r in range(rings_v + 1):
		var nrow: Array = []
		var r_prev: int = maxi(0, r - 1)
		var r_next: int = mini(rings_v, r + 1)
		for s in range(segs_u):
			var s_prev: int = (s - 1 + segs_u) % segs_u
			var s_next: int = (s + 1) % segs_u
			var p_cur: Vector3 = grid_p[r][s]
			var du: Vector3 = (grid_p[r][s_next] as Vector3) - (grid_p[r][s_prev] as Vector3)
			var dv: Vector3 = (grid_p[r_next][s] as Vector3) - (grid_p[r_prev][s] as Vector3)
			var n_est: Vector3 = dv.cross(du)
			if n_est.length_squared() < 1e-8 or n_est.dot(p_cur) < 0.0:
				n_est = p_cur
			nrow.append(n_est.normalized() if n_est.length_squared() > 1e-8 else Vector3.UP)
		grid_n.append(nrow)

	for r in range(rings_v):
		var sh0: float = lerpf(1.03, 0.84, float(r) / float(rings_v))
		var sh1: float = lerpf(1.03, 0.84, float(r + 1) / float(rings_v))
		for s in range(segs_u):
			var sn: int = (s + 1) % segs_u
			var p00: Vector3 = grid_p[r][s]
			var p01: Vector3 = grid_p[r][sn]
			var p10: Vector3 = grid_p[r + 1][s]
			var p11: Vector3 = grid_p[r + 1][sn]
			var n00: Vector3 = grid_n[r][s]
			var n01: Vector3 = grid_n[r][sn]
			var n10: Vector3 = grid_n[r + 1][s]
			var n11: Vector3 = grid_n[r + 1][sn]
			if r > 0:
				_add_smooth_tri(st, p00, p01, p11, n00, n01, n11, (p00 + p01 + p11) / 3.0, sh0, sh0, sh1)
			if r < rings_v - 1:
				_add_smooth_tri(st, p00, p11, p10, n00, n11, n10, (p00 + p11 + p10) / 3.0, sh0, sh1, sh1)

	var mesh: ArrayMesh = _commit_mesh(st)
	_mesh_cache[cache_key] = mesh
	return mesh
