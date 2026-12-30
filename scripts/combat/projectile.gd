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
var is_crit: bool = false
var spell_intensity: int = 1

var visual_style: String = ""
var gravity_strength: float = 0.0

var _velocity: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _consumed: bool = false
var _visual_mat: StandardMaterial3D = null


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

	# Layer 1 (world = 1) + opposing actor layer (players = 2, enemies = 4)
	if team == "player":
		collision_mask = 1 | 4
	else:
		collision_mask = 1 | 2

	_velocity = direction * speed
	var up_vec: Vector3 = Vector3.FORWARD if absf(direction.dot(Vector3.UP)) > 0.98 else Vector3.UP
	look_at(global_position + direction, up_vec)


func _physics_process(delta: float) -> void:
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
		else:
			visual.rotation.z += delta * 7.5
	_age += delta
	# Live iridescent pulse between bow element & ring element on dual-element arrows
	if secondary_color.a > 0.05 and _visual_mat != null:
		var mix_t: float = 0.5 + 0.5 * sin(_age * 18.0)
		var shift_col: Color = primary_color.lerp(secondary_color, mix_t)
		_visual_mat.emission = shift_col
		if glow_light:
			glow_light.light_color = shift_col
	if _age >= lifetime:
		queue_free()


func _apply_element_visuals(col: Color) -> void:
	var is_arrow: bool = visual_style == "arrow" or element_id == "arrow"
	var has_dual_mix: bool = secondary_color.a > 0.05
	if visual:
		if is_arrow:
			# Crisp multi-part arrow: slim matte hardwood/obsidian shaft + faceted broadhead + collar + 3 fletching fins
			var is_magic_arrow: bool = has_dual_mix or element_id in ["fire", "frost", "lightning", "poison"]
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
			var arrow_emit_e: float = 1.30 if has_dual_mix else (1.10 if element_id in ["fire", "frost", "lightning", "poison"] else 0.35)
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
			glow_light.light_energy = 0.95 if has_dual_mix else (0.78 if element_id in ["fire", "frost", "lightning", "poison"] else 0.35)
		else:
			glow_light.light_energy = (1.75 + float(spell_intensity) * 0.22) if element_id in ["fire", "lightning", "poison"] else (1.45 + float(spell_intensity) * 0.16)

	if is_arrow:
		scale = Vector3(1.0, 1.0, 1.18)
	elif element_id == "fire":
		scale = Vector3.ONE * 1.32
	elif element_id == "frost":
		scale = Vector3(1.05, 1.05, 1.25)
	elif element_id == "lightning":
		scale = Vector3(0.85, 0.85, 1.75)
	elif element_id == "poison":
		scale = Vector3.ONE * 1.18

	# Attach signature elemental VFX (slim sleek arrowhead trail for arrows so silhouettes stay crisp!)
	if element_id in ["fire", "frost", "lightning", "poison"]:
		var vfx_p: Node3D = ElementalVFX.attach_element_vfx(self, element_id, 0.068 if is_arrow else 0.24, true, "ProjectileVFX")
		if is_arrow and vfx_p != null:
			vfx_p.position = Vector3(0.0, 0.0, -0.28)
	if secondary_element_id in ["fire", "frost", "lightning", "poison"] and secondary_element_id != element_id:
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

	_consumed = true
	var hit_landed: bool = hurtbox.receive_hit(damage, direction * knockback_force, owner_id, element_id)
	var hit_actor: Node = hurtbox.get_parent()
	_spawn_impact_vfx()
	if hit_landed:
		var is_arrow_proj: bool = visual_style == "arrow" or element_id == "arrow"
		if is_crit and hurtbox.team != "player" and hit_actor is Node3D:
			DamageNumber.spawn_text(hit_actor as Node3D, "CRIT!", 2.55, Color(1.0, 0.62, 0.14), 1.15)
			GameState.request_camera_shake(0.08, 0.08)
		if hurtbox.team != "player" or element_id in ["fire", "frost", "lightning", "poison"]:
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
	_consumed = true
	_spawn_impact_vfx()
	if splash_radius > 0.0:
		SoundManager.play_hit_impact("fire", true, global_position)
	else:
		SoundManager.play_sfx_at("hit_wall", global_position, 0.55, 1.0, 0.12, 0.06)
	if splash_radius > 0.0 and team == "player":
		_trigger_fire_splash(null)
	queue_free()


func _spawn_impact_vfx() -> void:
	var scene_root: Node = get_tree().current_scene
	if scene_root == null:
		return
	var intensity_scale: float = 0.88 + float(spell_intensity) * 0.08
	if element_id in ["fire", "frost", "lightning", "poison"]:
		var burst_scale: float = (1.30 if splash_radius > 0.0 else 0.90) * intensity_scale
		ElementalVFX.spawn_impact_burst(scene_root, global_position, element_id, burst_scale)
	if secondary_element_id in ["fire", "frost", "lightning", "poison"] and secondary_element_id != element_id:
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


func _trigger_fire_splash(exclude_target: Node) -> void:
	var splash_dmg: int = maxi(1, int(round(damage * 0.6)))
	for enemy in get_tree().get_nodes_in_group("enemies"):
		if enemy == exclude_target or not (enemy is Node3D):
			continue
		var dist: float = global_position.distance_to(enemy.global_position)
		if dist <= splash_radius:
			var hb = enemy.get_node_or_null("HurtboxComponent")
			if hb is HurtboxComponent:
				var push: Vector3 = (enemy.global_position - global_position).normalized()
				push.y = 0.0
				if hb.receive_hit(splash_dmg, push * knockback_force, owner_id):
					if burn_duration > 0.0 and enemy.has_method("apply_elemental_effect"):
						enemy.apply_elemental_effect("fire", burn_duration * 0.8, maxi(1, burn_dps))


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
