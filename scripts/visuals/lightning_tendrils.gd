class_name LightningTendrils
extends Node3D
## Procedural animated 3D lightning tendrils and point-to-point lightning arcs.
## Uses crossed glowing triangle-strip ribbons (GL Compatibility safe, never 1px lines)
## so crackling bolts look crisp and luminous from both isometric and first-person angles.

const POOL_BASE_THICKNESS: float = 0.045
const POOL_VARIANT_COUNT: int = 8

static var _ambient_bolt_pool: Array = []
static var _arc_bolt_pool: Array = []

var _is_arc_mode: bool = false
var _tendril_meshes: Array = []
var _tendril_count: int = 4
var _ambient_radius: float = 0.24
var _ambient_length_min: float = 0.32
var _ambient_length_max: float = 0.72
var _thickness: float = 0.032
var _color: Color = Color(0.66, 0.24, 1.0, 1.0)
var _material: StandardMaterial3D

var _arc_start: Vector3 = Vector3.ZERO
var _arc_end: Vector3 = Vector3.ZERO
var _arc_branches: int = 1
var _lifetime: float = -1.0
var _age: float = 0.0
var _flicker_timer: float = 0.0
var _flicker_interval: float = 0.055


static func _ensure_bolt_pools() -> void:
	if not _ambient_bolt_pool.is_empty():
		return
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 409217
	for _i in range(POOL_VARIANT_COUNT):
		var amb_pts: Array = _generate_jagged_points_rng(Vector3.ZERO, Vector3.UP, 4, 0.22, rng)
		_ambient_bolt_pool.append(build_jagged_bolt_mesh(amb_pts, POOL_BASE_THICKNESS, true))
		var arc_pts: Array = _generate_jagged_points_rng(Vector3.ZERO, Vector3.UP, 7, 0.26, rng)
		_arc_bolt_pool.append(build_jagged_bolt_mesh(arc_pts, POOL_BASE_THICKNESS, false))


func setup_ambient(
	tendril_count: int = 4,
	radius: float = 0.24,
	length_min: float = 0.32,
	length_max: float = 0.74,
	color: Color = Color(0.66, 0.24, 1.0, 1.0),
	thickness: float = 0.030
) -> void:
	_is_arc_mode = false
	_tendril_count = maxi(1, tendril_count)
	_ambient_radius = radius
	_ambient_length_min = length_min
	_ambient_length_max = length_max
	_color = color
	_thickness = thickness
	_lifetime = -1.0
	_flicker_interval = 0.075 if GameState.is_mobile_platform() else 0.055
	_ensure_bolt_pools()
	_ensure_material()
	_rebuild_ambient_tendrils()


func setup_arc(
	start_world: Vector3,
	end_world: Vector3,
	color: Color = Color(0.66, 0.24, 1.0, 1.0),
	duration: float = 0.24,
	thickness: float = 0.050,
	branches: int = 1
) -> void:
	_is_arc_mode = true
	_arc_start = start_world
	_arc_end = end_world
	_color = color
	_lifetime = maxf(0.08, duration)
	_thickness = thickness
	_arc_branches = maxi(0, branches)
	_flicker_interval = 0.065 if GameState.is_mobile_platform() else 0.05
	_ensure_bolt_pools()
	_ensure_material()
	_rebuild_arc_bolts()


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if _lifetime > 0.0:
		if _age >= _lifetime:
			queue_free()
			return
		if _material:
			var fade: float = clampf(1.0 - (_age / _lifetime) * 0.65, 0.2, 1.0)
			_material.albedo_color = Color(_color.r, _color.g, _color.b, fade)

	_flicker_timer -= delta
	if _flicker_timer <= 0.0:
		_flicker_timer = _flicker_interval * randf_range(0.75, 1.35)
		if _is_arc_mode:
			_rebuild_arc_bolts()
		else:
			_rebuild_ambient_tendrils()


func _ensure_material() -> void:
	if _material != null:
		return
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.albedo_color = Color(_color.r, _color.g, _color.b, 0.95)
	_material.no_depth_test = false
	_material.vertex_color_use_as_albedo = true


func _ensure_mesh_nodes(count: int) -> void:
	while _tendril_meshes.size() < count:
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = _material
		add_child(mi)
		_tendril_meshes.append(mi)
	for i in range(count, _tendril_meshes.size()):
		var extra: MeshInstance3D = _tendril_meshes[i]
		extra.visible = false


static func _orient_bolt_node(mi: MeshInstance3D, start_p: Vector3, end_p: Vector3, thickness: float) -> void:
	var delta: Vector3 = end_p - start_p
	var seg_len: float = delta.length()
	if seg_len < 0.005:
		mi.visible = false
		return
	var up_dir: Vector3 = delta / seg_len
	var ref: Vector3 = Vector3.RIGHT if absf(up_dir.y) > 0.92 else Vector3.UP
	var right_dir: Vector3 = up_dir.cross(ref).normalized()
	var fwd_dir: Vector3 = right_dir.cross(up_dir).normalized()
	var roll: float = randf_range(0.0, TAU)
	var cr: float = cos(roll)
	var sr: float = sin(roll)
	var r_rot: Vector3 = right_dir * cr + fwd_dir * sr
	var f_rot: Vector3 = -right_dir * sr + fwd_dir * cr
	var w_scale: float = maxf(0.18, thickness / POOL_BASE_THICKNESS)
	mi.position = start_p
	mi.basis = Basis(r_rot * w_scale, up_dir * seg_len, f_rot * w_scale)
	mi.visible = true


func _rebuild_ambient_tendrils() -> void:
	_ensure_bolt_pools()
	_ensure_mesh_nodes(_tendril_count)
	var pool_size: int = _ambient_bolt_pool.size()
	for i in range(_tendril_count):
		var mi: MeshInstance3D = _tendril_meshes[i]

		# Pick a random starting direction on the emitter sphere and arc outward/around
		var dir: Vector3 = Vector3(
			randf_range(-1.0, 1.0),
			randf_range(-0.85, 0.95),
			randf_range(-1.0, 1.0)
		)
		if dir.length_squared() < 0.01:
			dir = Vector3.UP
		dir = dir.normalized()

		var start_p: Vector3 = dir * (_ambient_radius * randf_range(0.35, 0.95))
		var seg_len: float = randf_range(_ambient_length_min, _ambient_length_max)
		# Tendrils either whip outward or curl tangentially around the orb/body
		var tangent: Vector3 = dir.cross(Vector3.UP if absf(dir.y) < 0.85 else Vector3.RIGHT).normalized()
		var end_dir: Vector3 = (dir * randf_range(0.55, 1.0) + tangent * randf_range(-0.85, 0.85)).normalized()
		var end_p: Vector3 = start_p + end_dir * seg_len

		mi.mesh = _ambient_bolt_pool[randi() % pool_size] as ArrayMesh
		_orient_bolt_node(mi, start_p, end_p, _thickness)


func _rebuild_arc_bolts() -> void:
	_ensure_bolt_pools()
	var total_nodes: int = 1 + _arc_branches
	_ensure_mesh_nodes(total_nodes)

	var local_start: Vector3 = to_local(_arc_start)
	var local_end: Vector3 = to_local(_arc_end)
	var dist: float = local_start.distance_to(local_end)
	var forward: Vector3 = (local_end - local_start).normalized() if dist > 0.005 else Vector3.FORWARD

	var main_mi: MeshInstance3D = _tendril_meshes[0]
	main_mi.mesh = _arc_bolt_pool[randi() % _arc_bolt_pool.size()] as ArrayMesh
	_orient_bolt_node(main_mi, local_start, local_end, _thickness)

	var amb_pool_size: int = _ambient_bolt_pool.size()
	for b in range(_arc_branches):
		var branch_mi: MeshInstance3D = _tendril_meshes[1 + b]
		var pivot_t: float = randf_range(0.22, 0.78)
		var b_start: Vector3 = local_start.lerp(local_end, pivot_t)
		var rand_off: Vector3 = Vector3(
			randf_range(-1.0, 1.0),
			randf_range(-0.6, 0.8),
			randf_range(-1.0, 1.0)
		)
		if rand_off.length_squared() < 0.01:
			rand_off = Vector3.UP
		rand_off = rand_off.normalized()
		var b_len: float = clampf(dist * randf_range(0.22, 0.42), 0.35, 1.4)
		var b_dir: Vector3 = (forward * 0.45 + rand_off * 0.85)
		if b_dir.length_squared() < 0.01:
			b_dir = Vector3.UP
		var b_end: Vector3 = b_start + b_dir.normalized() * b_len
		branch_mi.mesh = _ambient_bolt_pool[randi() % amb_pool_size] as ArrayMesh
		_orient_bolt_node(branch_mi, b_start, b_end, _thickness * 0.65)


static func _generate_jagged_points_rng(
	start_p: Vector3,
	end_p: Vector3,
	segments: int,
	jitter: float,
	rng: RandomNumberGenerator
) -> Array:
	var pts: Array = [start_p]
	var delta: Vector3 = end_p - start_p
	var fwd: Vector3 = delta.normalized() if delta.length_squared() > 0.0001 else Vector3.FORWARD
	var ref_up: Vector3 = Vector3.UP if absf(fwd.y) < 0.9 else Vector3.RIGHT
	var right: Vector3 = fwd.cross(ref_up).normalized()
	var up: Vector3 = right.cross(fwd).normalized()

	for i in range(1, segments):
		var t: float = float(i) / float(segments)
		var base_p: Vector3 = start_p.lerp(end_p, t)
		# Envelope peaks in the middle and tapers cleanly to 0 at endpoints
		var env: float = sin(t * PI)
		var off_r: float = rng.randf_range(-jitter, jitter) * env
		var off_u: float = rng.randf_range(-jitter, jitter) * env
		pts.append(base_p + right * off_r + up * off_u)

	pts.append(end_p)
	return pts


static func _generate_jagged_points(start_p: Vector3, end_p: Vector3, segments: int, jitter: float) -> Array:
	var pts: Array = [start_p]
	var delta: Vector3 = end_p - start_p
	var fwd: Vector3 = delta.normalized() if delta.length_squared() > 0.0001 else Vector3.FORWARD
	var ref_up: Vector3 = Vector3.UP if absf(fwd.y) < 0.9 else Vector3.RIGHT
	var right: Vector3 = fwd.cross(ref_up).normalized()
	var up: Vector3 = right.cross(fwd).normalized()

	for i in range(1, segments):
		var t: float = float(i) / float(segments)
		var base_p: Vector3 = start_p.lerp(end_p, t)
		# Envelope peaks in the middle and tapers cleanly to 0 at endpoints
		var env: float = sin(t * PI)
		var off_r: float = randf_range(-jitter, jitter) * env
		var off_u: float = randf_range(-jitter, jitter) * env
		pts.append(base_p + right * off_r + up * off_u)

	pts.append(end_p)
	return pts


## Builds a crossed-ribbon 3D jagged bolt ArrayMesh from a polyline so it is
## visible and sharp from every camera angle with hot white-core vertex shading
## and complete vertex normals (Metal ANGLE / WebGL2 safe).
static func build_jagged_bolt_mesh(points: Array, thickness: float, taper_tip: bool = true) -> ArrayMesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var count: int = points.size()
	if count < 2:
		return st.commit()

	for i in range(count - 1):
		var p0: Vector3 = points[i]
		var p1: Vector3 = points[i + 1]
		var seg: Vector3 = p1 - p0
		if seg.length_squared() < 1e-7:
			continue
		var dir: Vector3 = seg.normalized()
		var ref: Vector3 = Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT
		var side_a: Vector3 = dir.cross(ref).normalized()
		var side_b: Vector3 = dir.cross(side_a).normalized()

		var t0: float = float(i) / float(count - 1)
		var t1: float = float(i + 1) / float(count - 1)
		var w0: float = thickness * (lerpf(1.0, 0.22, t0) if taper_tip else 1.0)
		var w1: float = thickness * (lerpf(1.0, 0.15, t1) if taper_tip else 1.0)
		var c0: Color = Color(0.95, 0.80, 1.0, 1.0)
		var c1: Color = Color(0.46, 0.14, 0.88, 0.85 if taper_tip else 0.96)

		# Two perpendicular crossed ribbons along each bolt segment with explicit face normals
		var ribbon_pairs: Array = [
			[side_a, side_b],
			[side_b, side_a],
		]
		for pair in ribbon_pairs:
			var axis: Vector3 = pair[0]
			var norm: Vector3 = pair[1]
			var a: Vector3 = p0 - axis * w0
			var b: Vector3 = p0 + axis * w0
			var c: Vector3 = p1 + axis * w1
			var d: Vector3 = p1 - axis * w1

			st.set_normal(norm)
			st.set_color(c0)
			st.add_vertex(a)
			st.set_normal(norm)
			st.set_color(c0)
			st.add_vertex(b)
			st.set_normal(norm)
			st.set_color(c1)
			st.add_vertex(c)

			st.set_normal(norm)
			st.set_color(c0)
			st.add_vertex(a)
			st.set_normal(norm)
			st.set_color(c1)
			st.add_vertex(c)
			st.set_normal(norm)
			st.set_color(c1)
			st.add_vertex(d)

	return st.commit()
