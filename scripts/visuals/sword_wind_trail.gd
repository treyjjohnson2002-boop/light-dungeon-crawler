class_name SwordWindTrail
extends MeshInstance3D
## Dynamic world-space ghost wind crescent trailing directly behind the sword tip.
## Renders a sleek feathered wind ribbon plus a razor-thin ghost outline along
## the blade's tip arc (completely replacing the old flat attack box).

@export var trail_lifetime: float = 0.19
@export var max_samples: int = 26

var _tip_marker: Node3D = null
var _inner_marker: Node3D = null
var _imm_mesh: ImmediateMesh
var _mat: StandardMaterial3D

var _emitting: bool = false
var _tint_color: Color = Color(0.92, 0.96, 1.0, 1.0)
var _finisher_boost: float = 1.0
var _samples: Array = [] # Array of {"tip": Vector3, "inner": Vector3, "age": float}


func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	_imm_mesh = ImmediateMesh.new()
	mesh = _imm_mesh

	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.vertex_color_use_as_albedo = true
	_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material_override = _mat


func bind_markers(tip_marker: Node3D, inner_marker: Node3D) -> void:
	_tip_marker = tip_marker
	_inner_marker = inner_marker


func start_swing(tint: Color, is_finisher: bool = false) -> void:
	_samples.clear()
	_emitting = true
	_tint_color = tint
	_finisher_boost = 1.32 if is_finisher else 1.0
	if _tip_marker != null and _inner_marker != null and is_instance_valid(_tip_marker) and is_instance_valid(_inner_marker):
		_samples.append({
			"tip": _tip_marker.global_position,
			"inner": _inner_marker.global_position,
			"age": 0.0,
		})


func stop_swing() -> void:
	_emitting = false


func clear_trail() -> void:
	_emitting = false
	_samples.clear()
	if _imm_mesh:
		_imm_mesh.clear_surfaces()


func _process(delta: float) -> void:
	# Age existing wind trail samples
	var alive: Array = []
	for s in _samples:
		var new_age: float = float(s["age"]) + delta
		if new_age < trail_lifetime:
			s["age"] = new_age
			alive.append(s)
	_samples = alive

	# Capture new tip & upper-blade positions while sword is sweeping
	if _emitting and _tip_marker != null and _inner_marker != null and is_instance_valid(_tip_marker) and is_instance_valid(_inner_marker):
		var cur_tip: Vector3 = _tip_marker.global_position
		var cur_inner: Vector3 = _inner_marker.global_position
		if _finisher_boost > 1.01:
			# Slightly deeper wind wake on the heavy 3rd-hit cleave
			cur_inner = cur_tip.lerp(cur_inner, _finisher_boost)

		if _samples.is_empty():
			_samples.append({"tip": cur_tip, "inner": cur_inner, "age": 0.0})
		else:
			var prev: Dictionary = _samples[_samples.size() - 1]
			var prev_tip: Vector3 = prev["tip"]
			var prev_inner: Vector3 = prev["inner"]
			var move_dist: float = prev_tip.distance_to(cur_tip)
			if move_dist > 0.025:
				# Subdivide fast frames so the crescent curve stays silky-smooth
				if move_dist > 0.20:
					var mid_tip: Vector3 = prev_tip.lerp(cur_tip, 0.5)
					var mid_inner: Vector3 = prev_inner.lerp(cur_inner, 0.5)
					# Subtle outward arc bulge so fast frames curve cleanly around the swing radius
					var blade_dir: Vector3 = (mid_tip - mid_inner).normalized()
					mid_tip += blade_dir * minf(0.06, move_dist * 0.12)
					_samples.append({"tip": mid_tip, "inner": mid_inner, "age": delta * 0.5})
				_samples.append({"tip": cur_tip, "inner": cur_inner, "age": 0.0})

		while _samples.size() > max_samples:
			_samples.pop_front()

	_rebuild_mesh()


func _rebuild_mesh() -> void:
	if _imm_mesh == null:
		return
	_imm_mesh.clear_surfaces()
	var count: int = _samples.size()
	if count < 2:
		return

	var base_wind: Color = Color(0.88, 0.94, 1.0, 1.0).lerp(_tint_color, 0.35)
	var ghost_edge: Color = Color(0.97, 0.99, 1.0, 1.0).lerp(_tint_color, 0.25)

	# Pass 1: Soft translucent wind wake ribbon behind the blade tip (fades smoothly to 0 alpha at inner edge & tail)
	_imm_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(count):
		var s: Dictionary = _samples[i]
		var tip_p: Vector3 = s["tip"]
		var inner_p: Vector3 = s["inner"]
		var age_ratio: float = clampf(1.0 - float(s["age"]) / maxf(0.01, trail_lifetime), 0.0, 1.0)
		var arc_ratio: float = float(i) / float(count - 1) # 0 = tail, 1 = leading blade edge
		var fade: float = age_ratio * age_ratio * pow(arc_ratio, 0.65)
		# Taper ribbon width softly toward the tail so it ends in a pointed wind wisp
		var tapered_inner: Vector3 = tip_p.lerp(inner_p, lerpf(0.18, 1.0, arc_ratio))

		_imm_mesh.surface_set_normal(Vector3.UP)
		_imm_mesh.surface_set_color(Color(base_wind.r, base_wind.g, base_wind.b, fade * 0.34))
		_imm_mesh.surface_add_vertex(tip_p)
		_imm_mesh.surface_set_normal(Vector3.UP)
		_imm_mesh.surface_set_color(Color(base_wind.r, base_wind.g, base_wind.b, 0.0))
		_imm_mesh.surface_add_vertex(tapered_inner)
	_imm_mesh.surface_end()

	# Pass 2: Thin crisp luminous ghost outline tracing the exact sword-tip strike arc
	_imm_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in range(count):
		var s: Dictionary = _samples[i]
		var tip_p: Vector3 = s["tip"]
		var inner_p: Vector3 = s["inner"]
		var age_ratio: float = clampf(1.0 - float(s["age"]) / maxf(0.01, trail_lifetime), 0.0, 1.0)
		var arc_ratio: float = float(i) / float(count - 1)
		var edge_fade: float = age_ratio * pow(arc_ratio, 0.45)
		# Narrow 13% tip band forming a crisp translucent ghost edge line
		var rim_inner: Vector3 = tip_p.lerp(inner_p, lerpf(0.06, 0.14, arc_ratio))

		_imm_mesh.surface_set_normal(Vector3.UP)
		_imm_mesh.surface_set_color(Color(ghost_edge.r, ghost_edge.g, ghost_edge.b, edge_fade * 0.78))
		_imm_mesh.surface_add_vertex(tip_p)
		_imm_mesh.surface_set_normal(Vector3.UP)
		_imm_mesh.surface_set_color(Color(ghost_edge.r, ghost_edge.g, ghost_edge.b, edge_fade * 0.08))
		_imm_mesh.surface_add_vertex(rim_inner)
	_imm_mesh.surface_end()
