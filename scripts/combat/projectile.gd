class_name Projectile
extends Area3D
## Reusable 3D projectile supporting elemental shapes, VFX trails, and status effects:
## - Fireball: flames + rising smoke trail, explosive splash + Burn DoT
## - Ice Lance: sculpted crystal lance + drifting snow trail, Chill slow
## - Lightning Bolt: crackling 3D lightning tendrils + visible chain lightning arcs, Shock
## - Poison Bolt: bubbling acid glob + dripping acidic green droplets, Poison DoT

@export var speed: float = 18.0
@export var lifetime: float = 1.8
@export var damage: int = 18
@export var knockback_force: float = 3.2

@onready var visual: MeshInstance3D = $Visual
@onready var glow_light: OmniLight3D = $OmniLight3D

var direction: Vector3 = Vector3.FORWARD
var team: String = "player"
var owner_id: int = 1
var element_id: String = "arcane"
var secondary_element_id: String = ""
var primary_color: Color = Color(0.38, 0.85, 1.0, 1.0)
var secondary_color: Color = Color(0.0, 0.0, 0.0, 0.0)
var splash_radius: float = 0.0
var slow_duration: float = 0.0
var chain_radius: float = 0.0
var burn_duration: float = 0.0
var burn_dps: int = 0
var poison_duration: float = 0.0
var poison_dps: int = 0
var shock_duration: float = 0.0
var void_duration: float = 0.0
var void_dps: int = 0
var void_pull_radius: float = 0.0
var void_pull_strength: float = 0.0
var void_aura_tick_interval: float = 0.24
var void_is_singularity: bool = false
var is_crit: bool = false
var spell_intensity: int = 1

var visual_style: String = ""
var gravity_strength: float = 0.0

var _velocity: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _consumed: bool = false
var _visual_mat: StandardMaterial3D = null
var _void_tick_accum: float = 0.0
var _void_anchored: bool = false
var _void_contact_ids: Dictionary = {}
var _void_accretion_ring: MeshInstance3D = null
var _void_field_ring: MeshInstance3D = null
var _void_field_inner: MeshInstance3D = null
var _void_field_mat: StandardMaterial3D = null
var _void_pulse_sfx_timer: float = 0.0


static func spawn_void_singularity(
	scene_root: Node,
	world_pos: Vector3,
	drift_dir: Vector3,
	proj_team: String,
	proj_owner_id: int,
	base_damage: int,
	pull_radius: float = 4.6,
	duration: float = 2.2,
	drift_speed: float = 1.8,
	v_duration: float = 3.2,
	v_dps: int = 7
) -> void:
	if scene_root == null:
		return
	var proj_scene: PackedScene = load("res://scenes/combat/projectile.tscn") as PackedScene
	if proj_scene == null:
		return
	var orb: Projectile = proj_scene.instantiate() as Projectile
	if orb == null:
		return
	scene_root.add_child(orb)
	orb.global_position = Vector3(world_pos.x, maxf(0.95, world_pos.y), world_pos.z)
	var flat_dir: Vector3 = Vector3(drift_dir.x, 0.0, drift_dir.z)
	if flat_dir.length_squared() < 0.001:
		flat_dir = Vector3.FORWARD
	orb.setup(flat_dir.normalized(), proj_team, proj_owner_id, maxi(1, base_damage), {
		"id": "void",
		"color": Color(0.72, 0.16, 0.98, 1.0),
		"speed": drift_speed,
		"lifetime": duration,
		"void_duration": v_duration,
		"void_dps": v_dps,
		"void_pull_radius": pull_radius,
		"void_pull_strength": 10.5,
		"void_aura_tick_interval": 0.25,
		"intensity": 4,
		"scale_mult": 0.92,
	})


func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	LowPolyStylizer.upgrade_projectile(self)


func setup(spawn_dir: Vector3, proj_team: String, proj_owner_id: int, proj_damage: int = 18, spell_info: Dictionary = {}) -> void:
	if spawn_dir.length_squared() < 0.0001:
		direction = Vector3.FORWARD
	else:
		direction = spawn_dir.normalized()
	team = proj_team
	owner_id = proj_owner_id
	damage = proj_damage

	if not spell_info.is_empty():
		element_id = str(spell_info.get("id", "arcane"))
		secondary_element_id = str(spell_info.get("secondary_element", ""))
		visual_style = str(spell_info.get("visual_style", ""))
		speed = float(spell_info.get("speed", speed))
		gravity_strength = float(spell_info.get("gravity", 0.0))
		lifetime = float(spell_info.get("lifetime", lifetime))
		knockback_force = float(spell_info.get("knockback", knockback_force))
		splash_radius = float(spell_info.get("splash_radius", 0.0))
		slow_duration = float(spell_info.get("slow_duration", 0.0))
		chain_radius = float(spell_info.get("chain_radius", 0.0))
		burn_duration = float(spell_info.get("burn_duration", 0.0))
		burn_dps = int(spell_info.get("burn_dps", 0))
		poison_duration = float(spell_info.get("poison_duration", 0.0))
		poison_dps = int(spell_info.get("poison_dps", 0))
		shock_duration = float(spell_info.get("shock_duration", 0.0))
		void_duration = float(spell_info.get("void_duration", 0.0))
		void_dps = int(spell_info.get("void_dps", 0))
		void_pull_radius = float(spell_info.get("void_pull_radius", 0.0))
		void_pull_strength = float(spell_info.get("void_pull_strength", 11.5 if void_pull_radius > 0.1 else 0.0))
		void_aura_tick_interval = maxf(0.14, float(spell_info.get("void_aura_tick_interval", 0.24)))
		var is_arrow_setup: bool = visual_style == "arrow" or element_id == "arrow"
		void_is_singularity = (not is_arrow_setup) and (element_id == "void") and (void_pull_radius > 0.1)
		is_crit = bool(spell_info.get("is_crit", false))
		spell_intensity = clampi(int(spell_info.get("intensity", 1)), 1, 5)
		var col: Color = spell_info.get("color", ElementalVFX.get_element_color(element_id))
		primary_color = spell_info.get("primary_color", col)
		if spell_info.has("secondary_color"):
			secondary_color = spell_info["secondary_color"]
		elif not secondary_element_id.is_empty():
			secondary_color = ElementalVFX.get_element_color(secondary_element_id)
		_apply_element_visuals(col)
		if spell_info.has("scale_mult"):
			scale = Vector3.ONE * float(spell_info["scale_mult"])
		if void_is_singularity:
			_build_void_singularity_field()
			_void_tick_accum = void_aura_tick_interval * 0.65

	# Layer 1 (world = 1) + opposing actor layer (players = 2, enemies = 4)
	if team == "player":
		collision_mask = 1 | 4
	else:
		collision_mask = 1 | 2

	_velocity = direction * speed
	var up_vec: Vector3 = Vector3.FORWARD if absf(direction.dot(Vector3.UP)) > 0.98 else Vector3.UP
	look_at(global_position + direction, up_vec)


func _physics_process(delta: float) -> void:
	if not _void_anchored:
		if gravity_strength > 0.0:
			_velocity.y -= gravity_strength * delta
			global_position += _velocity * delta
			if _velocity.length_squared() > 0.0001:
				direction = _velocity.normalized()
				var up_vec: Vector3 = Vector3.FORWARD if absf(direction.dot(Vector3.UP)) > 0.98 else Vector3.UP
				look_at(global_position + direction, up_vec)
		else:
			global_position += direction * speed * delta
	if visual:
		if element_id == "frost" or visual_style == "arrow" or element_id == "arrow":
			# Ice Lance and Arrows spiral cleanly around their own forward axis
			visual.rotate_object_local(Vector3.UP, delta * 10.0)
		elif void_is_singularity:
			visual.rotation.y += delta * 4.8
			visual.rotation.z += delta * 3.2
			var core_pulse: float = 1.0 + sin(_age * 11.0) * 0.12
			visual.scale = Vector3.ONE * core_pulse
		else:
			visual.rotation.z += delta * 7.5
	_age += delta
	if void_is_singularity and not _consumed:
		_tick_void_singularity(delta)
	# Live iridescent pulse between bow element & ring element on dual-element arrows
	if secondary_color.a > 0.05 and _visual_mat != null:
		var mix_t: float = 0.5 + 0.5 * sin(_age * 18.0)
		var shift_col: Color = primary_color.lerp(secondary_color, mix_t)
		_visual_mat.emission = shift_col
		if glow_light:
			glow_light.light_color = shift_col
	if _age >= lifetime:
		if void_is_singularity and not _consumed:
			_consumed = true
			_trigger_void_implosion(null)
			_spawn_impact_vfx()
			SoundManager.play_sfx_at("hit_void", global_position, 0.88, 0.90, 0.06, 0.08)
		queue_free()


func _build_void_singularity_field() -> void:
	# 1. Spinning oblique accretion ring right around the event-horizon core
	var torus: TorusMesh = TorusMesh.new()
	torus.inner_radius = 0.34
	torus.outer_radius = 0.56
	torus.rings = 16
	torus.ring_segments = 8
	var acc_mat: StandardMaterial3D = StandardMaterial3D.new()
	acc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	acc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	acc_mat.albedo_color = Color(0.84, 0.28, 1.0, 0.78)
	_void_accretion_ring = MeshInstance3D.new()
	_void_accretion_ring.name = "VoidAccretionRing"
	_void_accretion_ring.mesh = torus
	_void_accretion_ring.material_override = acc_mat
	_void_accretion_ring.rotation_degrees = Vector3(68.0, 0.0, 18.0)
	add_child(_void_accretion_ring)

	# 2. Ground-projected gravitational pull & proximity-DPS ring matching exact void_pull_radius
	var outer_t: TorusMesh = TorusMesh.new()
	outer_t.inner_radius = maxf(0.2, void_pull_radius - 0.14)
	outer_t.outer_radius = void_pull_radius
	outer_t.rings = 28
	outer_t.ring_segments = 6
	_void_field_mat = StandardMaterial3D.new()
	_void_field_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_void_field_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_void_field_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_void_field_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_void_field_mat.albedo_color = Color(0.74, 0.20, 1.0, 0.42)
	_void_field_ring = MeshInstance3D.new()
	_void_field_ring.name = "VoidGravityRing"
	_void_field_ring.mesh = outer_t
	_void_field_ring.material_override = _void_field_mat
	_void_field_ring.top_level = true
	_void_field_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_void_field_ring)
	_void_field_ring.global_position = Vector3(global_position.x, 0.10, global_position.z)

	# 3. Inward-contracting pulse ring showing active gravitational suction toward the lethal core
	var inner_t: TorusMesh = TorusMesh.new()
	inner_t.inner_radius = 0.88
	inner_t.outer_radius = 1.0
	inner_t.rings = 24
	inner_t.ring_segments = 6
	var inner_mat: StandardMaterial3D = _void_field_mat.duplicate()
	inner_mat.albedo_color = Color(0.92, 0.42, 1.0, 0.56)
	_void_field_inner = MeshInstance3D.new()
	_void_field_inner.name = "VoidSuctionPulse"
	_void_field_inner.mesh = inner_t
	_void_field_inner.material_override = inner_mat
	_void_field_inner.top_level = true
	_void_field_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_void_field_inner)
	_void_field_inner.global_position = Vector3(global_position.x, 0.12, global_position.z)


func _tick_void_singularity(delta: float) -> void:
	if _void_accretion_ring != null and is_instance_valid(_void_accretion_ring):
		_void_accretion_ring.rotation.y += delta * 6.5
		_void_accretion_ring.rotation.z += delta * 2.2
	var floor_p: Vector3 = Vector3(global_position.x, 0.10, global_position.z)
	if _void_field_ring != null and is_instance_valid(_void_field_ring):
		_void_field_ring.global_position = floor_p
		_void_field_ring.rotation.y -= delta * 1.8
	if _void_field_inner != null and is_instance_valid(_void_field_inner):
		_void_field_inner.global_position = floor_p + Vector3(0.0, 0.02, 0.0)
		var inward_u: float = 1.0 - fmod(_age * 1.65, 1.0)
		var rad_now: float = maxf(0.35, void_pull_radius * inward_u)
		_void_field_inner.scale = Vector3(rad_now, 1.0, rad_now)
		_void_field_inner.rotation.y += delta * 3.4

	if team != "player":
		return

	_void_tick_accum += delta
	var do_dps_tick: bool = _void_tick_accum >= void_aura_tick_interval
	if do_dps_tick:
		_void_tick_accum -= void_aura_tick_interval
	_void_pulse_sfx_timer -= delta

	var hit_any_this_tick: bool = false
	var orb_xz: Vector2 = Vector2(global_position.x, global_position.z)
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(enemy) or not (enemy is Node3D):
			continue
		var enemy_node: Node3D = enemy as Node3D
		var hc = enemy_node.get_node_or_null("HealthComponent")
		if hc is HealthComponent and (hc as HealthComponent).is_dead:
			continue
		var to_orb_xz: Vector2 = orb_xz - Vector2(enemy_node.global_position.x, enemy_node.global_position.z)
		var dist: float = to_orb_xz.length()
		if dist > void_pull_radius:
			continue

		var closeness: float = clampf(1.0 - (dist / maxf(0.1, void_pull_radius)), 0.0, 1.0)

		# Continuous smooth gravitational pull inward toward the singularity center
		if dist > 0.45:
			var pull_dir: Vector3 = Vector3(to_orb_xz.x / dist, 0.0, to_orb_xz.y / dist)
			var near_damp: float = clampf((dist - 0.45) / 0.85, 0.25, 1.0)
			var pull_spd: float = void_pull_strength * lerpf(0.45, 1.30, closeness) * near_damp
			if enemy_node.has_method("apply_void_pull"):
				enemy_node.apply_void_pull(pull_dir * pull_spd, delta)

		# Proximity-scaled continuous Area DPS: closer to core = dramatically higher damage!
		if do_dps_tick and hc is HealthComponent:
			var health_comp: HealthComponent = hc as HealthComponent
			# 0.35x at outer rim -> ~1.10x mid-field -> 2.35x right at the singularity core (~6.7x ramp!)
			var prox_mult: float = lerpf(0.35, 2.35, closeness * closeness * 0.52 + closeness * 0.48)
			var raw_tick: float = float(damage) * 0.24 * prox_mult
			if enemy_node.has_method("get_elemental_resistance"):
				var res: float = clampf(float(enemy_node.get_elemental_resistance("void")), 0.0, 0.60)
				raw_tick *= (1.0 - res)
			var tick_dmg: int = maxi(1, int(round(raw_tick)))
			if health_comp.take_dot_damage(tick_dmg, owner_id):
				hit_any_this_tick = true
				var dmg_col: Color = Color(0.68, 0.36, 1.0, 1.0).lerp(Color(1.0, 0.32, 0.92, 1.0), closeness)
				DamageNumber.spawn(enemy_node, tick_dmg, 2.0 + closeness * 0.35, dmg_col)
				if enemy_node.has_method("on_void_aura_hit"):
					enemy_node.on_void_aura_hit(tick_dmg, closeness)
				if void_duration > 0.0 and enemy_node.has_method("apply_elemental_effect"):
					enemy_node.apply_elemental_effect("void", void_duration * 0.75, maxi(1, void_dps))

	if hit_any_this_tick and _void_pulse_sfx_timer <= 0.0:
		_void_pulse_sfx_timer = 0.36
		SoundManager.play_sfx_at("hit_void", global_position, 0.46, 1.08, 0.08, 0.22)


func _apply_element_visuals(col: Color) -> void:
	var is_arrow: bool = visual_style == "arrow" or element_id == "arrow"
	var has_dual_mix: bool = secondary_color.a > 0.05
	if visual:
		if is_arrow:
			# Crisp multi-part arrow: slim matte hardwood/obsidian shaft + faceted broadhead + collar + 3 fletching fins
			var is_magic_arrow: bool = has_dual_mix or element_id in ["fire", "frost", "lightning", "poison", "void"]
			var shaft_mesh: ArrayMesh = LowPolyMeshes.lathe("proj_arrow_shaft", [
				Vector3(0.017, -0.36, 0.94),
				Vector3(0.017, 0.44, 0.90),
			], 6, 1.0, 1.0, true, true)
			LowPolyMeshes.swap_mesh(visual, shaft_mesh)
			visual.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			var shaft_col: Color = Color(0.16, 0.18, 0.24, 1.0) if is_magic_arrow else Color(0.24, 0.17, 0.12, 1.0)
			var shaft_mat: StandardMaterial3D = LowPolyMeshes.make_mat(shaft_col, 0.18 if is_magic_arrow else 0.04, 0.78)
			visual.set_surface_override_material(0, shaft_mat)

			# Remove any recycled arrow child details before rebuilding
			for old_child_name in ["ArrowHead", "ArrowCollar", "Fletch_0", "Fletch_1", "Fletch_2"]:
				var old_child: Node = visual.get_node_or_null(old_child_name)
				if old_child != null:
					old_child.queue_free()

			# 1. Razor-sharp faceted broadhead pointed along -Y (forward -Z after visual's 90° X rotation)
			var arrow_emit_col: Color = primary_color.lerp(secondary_color, 0.50) if has_dual_mix else col
			var arrow_albedo: Color = primary_color.darkened(0.24) if element_id == "lightning" and not has_dual_mix else col
			var arrow_emit_e: float = 1.30 if has_dual_mix else (1.10 if element_id in ["fire", "frost", "lightning", "poison", "void"] else 0.35)
			var head_mat: StandardMaterial3D = LowPolyMeshes.make_mat(arrow_albedo, 0.35, 0.30, arrow_emit_col, arrow_emit_e)
			LowPolyMeshes.add_detail(
				visual, "ArrowHead",
				LowPolyMeshes.crystal("proj_arrow_broadhead", 0.058, 0.26, 4),
				head_mat, Vector3(0.0, -0.46, 0.0), Vector3(180.0, 0.0, 0.0)
			)
			_visual_mat = head_mat

			# 2. Slim metallic/elemental ring collar binding the broadhead to the shaft
			var collar_col: Color = secondary_color if has_dual_mix else Color(0.88, 0.74, 0.34, 1.0)
			var collar_mat: StandardMaterial3D = LowPolyMeshes.make_mat(collar_col, 0.72, 0.28, collar_col, 0.65 if has_dual_mix else 0.0)
			LowPolyMeshes.add_detail(
				visual, "ArrowCollar",
				LowPolyMeshes.lathe("proj_arrow_collar", [
					Vector3(0.032, -0.025, 0.92),
					Vector3(0.038, 0.0, 1.06),
					Vector3(0.032, 0.025, 0.92),
				], 6, 1.0, 1.0, true, true),
				collar_mat, Vector3(0.0, -0.32, 0.0)
			)

			# 3. Three slim angled feather fletching fins spaced 120° around the shaft tail
			var fletch_col: Color = secondary_color.lerp(Color.WHITE, 0.16) if has_dual_mix else (col.lightened(0.18) if is_magic_arrow else Color(0.82, 0.78, 0.70, 1.0))
			var fletch_mat: StandardMaterial3D = LowPolyMeshes.make_mat(fletch_col, 0.08, 0.62, fletch_col, 0.28 if is_magic_arrow else 0.0)
			var fletch_mesh: ArrayMesh = LowPolyMeshes.beveled_block("proj_arrow_fletch", Vector3(0.008, 0.18, 0.068), 0.002)
			for fi in range(3):
				var ang: float = float(fi) * (TAU / 3.0)
				LowPolyMeshes.add_detail(
					visual, "Fletch_%d" % fi,
					fletch_mesh,
					fletch_mat,
					Vector3(sin(ang) * 0.034, 0.34, cos(ang) * 0.034),
					Vector3(0.0, rad_to_deg(ang), 0.0)
				)
		else:
			# Give each elemental projectile a signature low-poly silhouette
			if element_id == "frost":
				# Elongated sleek Ice Lance crystal spear pointed forward (-Z after 90° X rotation)
				var lance_mesh: ArrayMesh = LowPolyMeshes.lathe("proj_ice_lance", [
					Vector3(0.0, -0.58, 1.12),
					Vector3(0.14, -0.18, 1.06),
					Vector3(0.18, 0.08, 1.00),
					Vector3(0.09, 0.34, 0.90),
					Vector3(0.0, 0.46, 0.82),
				], 5, 1.0, 1.0, false, false)
				LowPolyMeshes.swap_mesh(visual, lance_mesh)
				visual.rotation_degrees = Vector3(90.0, 0.0, 0.0)
			elif element_id == "poison":
				# Bulbous bubbling toxic glob
				var acid_mesh: ArrayMesh = LowPolyMeshes.lathe("proj_poison_glob", [
					Vector3(0.0, -0.26, 0.90),
					Vector3(0.22, -0.10, 1.05),
					Vector3(0.25, 0.06, 1.10),
					Vector3(0.16, 0.22, 1.04),
					Vector3(0.0, 0.30, 0.98),
				], 6, 1.04, 0.96, false, false)
				LowPolyMeshes.swap_mesh(visual, acid_mesh)
				visual.rotation_degrees = Vector3(90.0, 0.0, 0.0)

			var src: Material = visual.get_surface_override_material(0)
			if src == null and visual.mesh != null and visual.mesh.get_surface_count() > 0:
				src = visual.mesh.surface_get_material(0)
			var mat: StandardMaterial3D = (src as StandardMaterial3D).duplicate() if src is StandardMaterial3D else LowPolyMeshes.make_mat(col)
			mat.vertex_color_use_as_albedo = true
			if element_id == "lightning":
				# Deep dark indigo-violet core with intense glowing purple emission!
				mat.albedo_color = Color(0.22, 0.06, 0.44, 1.0)
				mat.emission_enabled = true
				mat.emission = Color(0.64, 0.22, 1.0, 1.0)
				mat.emission_energy_multiplier = 2.8 + float(spell_intensity) * 0.32
			elif element_id == "void":
				# Dark abyssal singularity core with bright magenta-violet rim
				mat.albedo_color = Color(0.06, 0.02, 0.14, 1.0)
				mat.emission_enabled = true
				mat.emission = Color(0.76, 0.18, 1.0, 1.0)
				mat.emission_energy_multiplier = 2.8 + float(spell_intensity) * 0.30
			else:
				mat.albedo_color = col
				mat.emission_enabled = true
				mat.emission = col
				mat.emission_energy_multiplier = 2.4 + float(spell_intensity) * 0.28
			visual.set_surface_override_material(0, mat)
			_visual_mat = mat

	if glow_light:
		glow_light.light_color = col
		if is_arrow:
			glow_light.light_energy = 0.95 if has_dual_mix else (0.78 if element_id in ["fire", "frost", "lightning", "poison", "void"] else 0.35)
		else:
			glow_light.light_energy = (1.75 + float(spell_intensity) * 0.22) if element_id in ["fire", "lightning", "poison", "void"] else (1.45 + float(spell_intensity) * 0.16)

	if is_arrow:
		scale = Vector3(1.0, 1.0, 1.18)
	elif element_id == "fire":
		scale = Vector3.ONE * 1.24
	elif element_id == "frost":
		scale = Vector3(1.05, 1.05, 1.25)
	elif element_id == "lightning":
		scale = Vector3(0.85, 0.85, 1.75)
	elif element_id == "poison":
		scale = Vector3.ONE * 1.18
	elif element_id == "void":
		scale = Vector3.ONE * 1.38

	# Attach signature elemental VFX (slim sleek arrowhead trail for arrows so silhouettes stay crisp!)
	if element_id in ["fire", "frost", "lightning", "poison", "void"]:
		var vfx_p: Node3D = ElementalVFX.attach_element_vfx(self, element_id, 0.068 if is_arrow else 0.24, true, "ProjectileVFX")
		if is_arrow and vfx_p != null:
			vfx_p.position = Vector3(0.0, 0.0, -0.28)
	if secondary_element_id in ["fire", "frost", "lightning", "poison", "void"] and secondary_element_id != element_id:
		var vfx_s: Node3D = ElementalVFX.attach_element_vfx(self, secondary_element_id, 0.048 if is_arrow else 0.20, true, "ProjectileVFXSecondary")
		if is_arrow and vfx_s != null:
			vfx_s.position = Vector3(0.0, 0.0, 0.08)


func _on_area_entered(area: Area3D) -> void:
	if _consumed:
		return
	if not (area is HurtboxComponent):
		return
	var hurtbox: HurtboxComponent = area as HurtboxComponent
	if hurtbox.team == team:
		return

	# Void Singularities pass straight through crowds, pulling & dealing continuous proximity Area DPS
	if void_is_singularity:
		var actor_id: int = hurtbox.get_instance_id()
		if not _void_contact_ids.has(actor_id):
			_void_contact_ids[actor_id] = true
			var hit_actor_v: Node = hurtbox.get_parent()
			var core_jolt: int = maxi(1, int(round(float(damage) * 0.55)))
			if hurtbox.receive_hit(core_jolt, Vector3.ZERO, owner_id, "void"):
				SoundManager.play_hit_impact("void", is_crit, global_position, false)
				_apply_status_to_target(hit_actor_v)
				if is_crit and hurtbox.team != "player" and hit_actor_v is Node3D:
					DamageNumber.spawn_text(hit_actor_v as Node3D, "CRIT!", 2.55, Color(1.0, 0.52, 0.96), 1.15)
		return

	_consumed = true
	var hit_landed: bool = hurtbox.receive_hit(damage, direction * knockback_force, owner_id, element_id)
	var hit_actor: Node = hurtbox.get_parent()
	_spawn_impact_vfx()
	if hit_landed:
		var is_arrow_proj: bool = visual_style == "arrow" or element_id == "arrow"
		if is_crit and hurtbox.team != "player" and hit_actor is Node3D:
			DamageNumber.spawn_text(hit_actor as Node3D, "CRIT!", 2.55, Color(1.0, 0.62, 0.14), 1.15)
			GameState.request_camera_shake(0.08, 0.08)
		if hurtbox.team != "player" or element_id in ["fire", "frost", "lightning", "poison", "void"]:
			SoundManager.play_hit_impact(element_id, splash_radius > 0.0 or is_crit, global_position, is_arrow_proj)
		_apply_elemental_effects(hit_actor)
	queue_free()


func _on_body_entered(body: Node3D) -> void:
	if _consumed:
		return
	# Only world geometry (layer 1) stops projectiles on body collision;
	# actor hits are handled cleanly by _on_area_entered against HurtboxComponent.
	if body is CollisionObject3D and not (body as CollisionObject3D).get_collision_layer_value(1):
		return
	# Void Singularities anchor cleanly in front of walls to finish pulling & damaging nearby targets!
	if void_is_singularity:
		if not _void_anchored:
			_void_anchored = true
			global_position -= direction * 0.45
			lifetime = minf(lifetime, _age + 1.25)
			SoundManager.play_sfx_at("hit_void", global_position, 0.62, 0.85, 0.06, 0.08)
		return
	_consumed = true
	_spawn_impact_vfx()
	if splash_radius > 0.0:
		SoundManager.play_hit_impact("fire", true, global_position)
	elif visual_style == "arrow":
		SoundManager.play_sfx_at("hit_wall", global_position, 0.62, 0.96, 0.10, 0.06)
	else:
		SoundManager.play_sfx_at("spell_hit_wall", global_position, 0.78, 0.92, 0.08, 0.06)
	if splash_radius > 0.0 and team == "player":
		_trigger_fire_splash(null)
	if void_pull_radius > 0.0 and team == "player":
		Projectile.spawn_void_singularity(
			get_tree().current_scene, global_position - direction * 0.35, Vector3.ZERO,
			team, owner_id, damage, maxf(4.2, void_pull_radius), 2.1, 0.0, void_duration, maxi(1, void_dps)
		)
	queue_free()


func _spawn_impact_vfx() -> void:
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		return
	var intensity_scale: float = 0.88 + float(spell_intensity) * 0.08
	if element_id in ["fire", "frost", "lightning", "poison", "void"]:
		var burst_scale: float = (1.15 if splash_radius > 0.0 else 0.90) * intensity_scale
		ElementalVFX.spawn_impact_burst(scene_root, global_position, element_id, burst_scale)
	if secondary_element_id in ["fire", "frost", "lightning", "poison", "void"] and secondary_element_id != element_id:
		ElementalVFX.spawn_impact_burst(scene_root, global_position + Vector3(0.0, 0.12, 0.0), secondary_element_id, 0.78 * intensity_scale)


func _apply_status_to_target(target: Node) -> void:
	if target == null or not is_instance_valid(target):
		return
	if burn_duration > 0.0 and target.has_method("apply_elemental_effect"):
		target.apply_elemental_effect("fire", burn_duration, maxi(1, burn_dps))
	if poison_duration > 0.0 and target.has_method("apply_elemental_effect"):
		target.apply_elemental_effect("poison", poison_duration, maxi(1, poison_dps))
	if shock_duration > 0.0 and target.has_method("apply_elemental_effect"):
		target.apply_elemental_effect("lightning", shock_duration, 0)
	if void_duration > 0.0 and target.has_method("apply_elemental_effect"):
		target.apply_elemental_effect("void", void_duration, maxi(1, void_dps))
	if slow_duration > 0.0:
		if target.has_method("apply_elemental_effect"):
			target.apply_elemental_effect("frost", slow_duration, 0)
		elif target.has_method("apply_chill"):
			target.apply_chill(slow_duration)


func _apply_elemental_effects(primary_target: Node) -> void:
	_apply_status_to_target(primary_target)
	if team != "player":
		return
	if splash_radius > 0.0:
		_trigger_fire_splash(primary_target)
	if chain_radius > 0.0:
		_trigger_lightning_chain(primary_target)
	if void_pull_radius > 0.0:
		if visual_style == "arrow" or element_id == "arrow":
			# Void arrows leave a drifting gravitational singularity well at the point of impact!
			Projectile.spawn_void_singularity(
				get_tree().current_scene, global_position, direction,
				team, owner_id, damage, maxf(4.6, void_pull_radius), 2.3, 1.8, void_duration, maxi(1, void_dps)
			)
		else:
			_trigger_void_implosion(primary_target)


func _trigger_fire_splash(exclude_target: Node) -> void:
	# Reduced fire AoE splash damage (25% of direct hit) for balanced area control
	var splash_dmg: int = maxi(1, int(round(damage * 0.25)))
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == exclude_target or not (enemy is Node3D):
			continue
		var dist: float = global_position.distance_to(enemy.global_position)
		if dist <= splash_radius:
			var hb = enemy.get_node_or_null("HurtboxComponent")
			if hb is HurtboxComponent:
				var push: Vector3 = (enemy.global_position - global_position).normalized()
				push.y = 0.0
				if hb.receive_hit(splash_dmg, push * (knockback_force * 0.65), owner_id):
					if burn_duration > 0.0 and enemy.has_method("apply_elemental_effect"):
						enemy.apply_elemental_effect("fire", burn_duration * 0.55, maxi(1, int(round(burn_dps * 0.5))))


func _trigger_void_implosion(exclude_target: Node) -> void:
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == exclude_target or not (enemy is Node3D):
			continue
		var enemy_node: Node3D = enemy as Node3D
		var dist: float = Vector2(global_position.x - enemy_node.global_position.x, global_position.z - enemy_node.global_position.z).length()
		if dist <= void_pull_radius:
			var closeness: float = clampf(1.0 - (dist / maxf(0.1, void_pull_radius)), 0.0, 1.0)
			var prox_mult: float = lerpf(0.45, 2.15, closeness)
			var rift_dmg: int = maxi(1, int(round(float(damage) * 0.42 * prox_mult)))
			var hb = enemy_node.get_node_or_null("HurtboxComponent")
			if hb is HurtboxComponent:
				var pull: Vector3 = (global_position - enemy_node.global_position)
				pull.y = 0.0
				if pull.length_squared() > 0.001:
					pull = pull.normalized()
				if hb.receive_hit(rift_dmg, pull * (5.8 * lerpf(0.6, 1.3, closeness)), owner_id, "void"):
					if void_duration > 0.0 and enemy_node.has_method("apply_elemental_effect"):
						enemy_node.apply_elemental_effect("void", void_duration * 0.85, maxi(1, void_dps))


func _trigger_lightning_chain(primary_target: Node) -> void:
	var nearest_enemy: Node3D = null
	var nearest_dist: float = chain_radius
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == primary_target or not (enemy is Node3D):
			continue
		var health_comp = enemy.get_node_or_null("HealthComponent")
		if health_comp is HealthComponent and health_comp.is_dead:
			continue
		var dist: float = global_position.distance_to(enemy.global_position)
		if dist <= nearest_dist:
			nearest_dist = dist
			nearest_enemy = enemy

	if nearest_enemy != null:
		var hb = nearest_enemy.get_node_or_null("HurtboxComponent")
		if hb is HurtboxComponent:
			var chain_dmg: int = maxi(1, int(round(damage * 0.65)))
			hb.receive_hit(chain_dmg, Vector3.ZERO, owner_id)
			if nearest_enemy.has_method("apply_elemental_effect"):
				nearest_enemy.apply_elemental_effect("lightning", maxf(1.2, shock_duration), 0)
			var scene_root: Node = get_tree().current_scene
			if scene_root:
				var start_p: Vector3 = (primary_target as Node3D).global_position + Vector3(0.0, 1.0, 0.0) if (primary_target is Node3D) else global_position
				var end_p: Vector3 = nearest_enemy.global_position + Vector3(0.0, 1.0, 0.0)
				ElementalVFX.spawn_lightning_arc(scene_root, start_p, end_p, Color(0.66, 0.24, 1.0, 1.0), 0.28, 0.056, 2)
				ElementalVFX.spawn_impact_burst(scene_root, end_p, "lightning", 0.78)
			SoundManager.play_sfx_at("hit_lightning", nearest_enemy.global_position, 0.82, 1.18, 0.08, 0.04)
			GameState.log_event("Lightning chained for %d bonus damage!" % chain_dmg)
