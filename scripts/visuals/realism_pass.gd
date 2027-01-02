class_name RealismPass
extends RefCounted
## PC Forward+ Ultra-Realism Material, Lighting, IBL, and Surface Pipeline.
## Wraps 2K PBR texture sets (Albedo + OpenGL Normal + packed ORM + Height) onto
## all characters, enemies, bosses, weapons, and props with context-aware material
## specialization:
##   - Human/humanoid skin: 2K micro-pore normals + Forward+ Subsurface Scattering
##   - Eyes: wet corneal clearcoat + realistic dark specular depth
##   - Hair & fur: 2K fibrous normals + anisotropic sheen
##   - Bone / skeletons: 2K porous weathered bone + subtle calcium translucency
##   - Chitin / spiders / serpents: 2K exoskeleton normals + wet iridescent clearcoat
##   - Obsidian / golems / void bosses: 2K fractured volcanic basalt/obsidian
##   - Forged steel / aged gold: 2K metallic ORM + anisotropic brushed sheen + IBL reflections
##   - Stone / wood / leather / cloth: 2K PBR + Steep/Deep Parallax where UV-mapped

const PBR_ROOT: String = "res://assets/textures/pbr"
const DUNGEON_IBL_PATH: String = "res://assets/textures/sky/dungeon_ibl_panorama.png"

static var _pbr_cache: Dictionary = {}
static var _ibl_tex_cache: Texture2D = null
static var _ibl_checked: bool = false
static var _contact_shadow_mat: StandardMaterial3D


static func _load_pbr_tex(res_path: String) -> Texture2D:
	if ResourceLoader.exists(res_path):
		var loaded: Resource = load(res_path)
		if loaded is Texture2D:
			return loaded as Texture2D
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img: Image = Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			return ImageTexture.create_from_image(img)
	return null


static func _get_dungeon_ibl_texture() -> Texture2D:
	if _ibl_checked:
		return _ibl_tex_cache
	_ibl_checked = true
	_ibl_tex_cache = _load_pbr_tex(DUNGEON_IBL_PATH)
	return _ibl_tex_cache


## Creates a 360-degree equirectangular torchlit stone-vault IBL Sky for dungeon
## rooms and boss arenas so steel armor, blades, gold, and wet stone reflect
## authentic warm torch highlights and cool vaulted stone shadows.
static func create_dungeon_ibl_sky() -> Sky:
	var sky: Sky = Sky.new()
	var pano: Texture2D = _get_dungeon_ibl_texture()
	if pano != null:
		var mat: PanoramaSkyMaterial = PanoramaSkyMaterial.new()
		mat.panorama = pano
		mat.filter = true
		mat.energy_multiplier = 1.15
		sky.sky_material = mat
	else:
		var fallback: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
		fallback.sky_top_color = Color(0.06, 0.08, 0.14, 1.0)
		fallback.sky_horizon_color = Color(0.38, 0.24, 0.14, 1.0)
		fallback.sky_curve = 0.22
		fallback.ground_bottom_color = Color(0.04, 0.04, 0.06, 1.0)
		fallback.ground_horizon_color = Color(0.18, 0.13, 0.10, 1.0)
		fallback.ground_curve = 0.18
		sky.sky_material = fallback
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	return sky


## Realistic atmospheric twilight/dusk sky for outdoor scenes (Main Menu, Title, Cabin, Victory).
static func create_dda_sky() -> Sky:
	var sky_mat: ProceduralSkyMaterial = ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.09, 0.13, 0.24, 1.0)
	sky_mat.sky_horizon_color = Color(0.58, 0.43, 0.34, 1.0)
	sky_mat.sky_curve = 0.22
	sky_mat.ground_bottom_color = Color(0.06, 0.07, 0.09, 1.0)
	sky_mat.ground_horizon_color = Color(0.28, 0.24, 0.22, 1.0)
	sky_mat.ground_curve = 0.18
	sky_mat.sun_angle_max = 22.0
	sky_mat.sun_curve = 0.12
	sky_mat.energy_multiplier = 1.15
	var sky: Sky = Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	return sky


## Configures a Godot 4.6 Forward+ Environment for PC Ultra-Realism:
## AgX cinematic tonemap, IBL Sky reflections, SSAO, SSIL indirect bounce lighting,
## Screen-Space Reflections, Volumetric Fog light shafts, and subtle HDR bloom.
static func configure_pc_ultra_environment(env: Environment, preset: String = "dungeon") -> void:
	if env == null:
		return
	if GameState.is_mobile_platform() or GameState.is_web_platform():
		return

	var quality: String = "ultra"
	if GameState != null and GameState.get("graphics_quality") != null:
		quality = str(GameState.graphics_quality)

	# 1. Sky & Image-Based Lighting (IBL) for metallic/specular reflections
	if preset == "dungeon" or preset == "cinematic":
		if env.sky == null:
			env.sky = create_dungeon_ibl_sky()
		env.background_mode = Environment.BG_COLOR
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 0.58
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	else:
		if env.sky == null:
			env.sky = create_dda_sky()
		env.background_mode = Environment.BG_SKY
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_sky_contribution = 0.72
		env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	# 2. Film-grade AgX Tonemapper on Godot 4.4+ (enum 4), ACES fallback on Godot 4.3
	var ver: Dictionary = Engine.get_version_info()
	if int(ver.get("major", 4)) > 4 or int(ver.get("minor", 3)) >= 4:
		env.set("tonemap_mode", 4)
	else:
		env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_white = 6.0

	# 3. Screen-Space Ambient Occlusion (grounds feet, armor crevices, and wall corners)
	var enable_ao: bool = quality in ["ultra", "high"]
	env.ssao_enabled = enable_ao
	env.ssao_radius = 0.85 if preset == "dungeon" else 1.15
	env.ssao_intensity = 1.85 if quality == "ultra" else 1.35
	env.ssao_power = 1.45
	env.ssao_detail = 0.65
	env.ssao_horizon = 0.08
	env.ssao_sharpness = 0.96
	env.ssao_light_affect = 0.14

	# 4. Screen-Space Indirect Lighting (real warm bounce from braziers, spells & lava)
	env.ssil_enabled = (quality == "ultra")
	env.ssil_radius = 4.2
	env.ssil_intensity = 0.85 if preset == "dungeon" else 0.65
	env.ssil_sharpness = 0.95
	env.ssil_normal_rejection = 1.0

	# 5. Screen-Space Reflections (polished armor, wet dungeon stone, ice & blades)
	env.ssr_enabled = (quality == "ultra")
	env.ssr_max_steps = 48
	env.ssr_fade_in = 0.16
	env.ssr_fade_out = 1.8
	env.ssr_depth_tolerance = 0.25

	# 6. Volumetric Fog (torchlight scattering & atmospheric depth)
	if quality in ["ultra", "high"]:
		env.volumetric_fog_enabled = true
		env.volumetric_fog_temporal_reprojection_enabled = true
		env.volumetric_fog_temporal_reprojection_amount = 0.90
		env.volumetric_fog_anisotropy = 0.62
		env.volumetric_fog_gi_inject = 0.75
		env.volumetric_fog_ambient_inject = 0.12
		env.volumetric_fog_detail_spread = 2.0
		match preset:
			"dungeon":
				env.volumetric_fog_density = 0.011
				env.volumetric_fog_albedo = Color(0.76, 0.78, 0.86, 1.0)
				env.volumetric_fog_emission = Color(0.03, 0.035, 0.05, 1.0)
				env.volumetric_fog_emission_energy = 0.22
				env.volumetric_fog_length = 48.0
			"cinematic":
				env.volumetric_fog_density = 0.015
				env.volumetric_fog_albedo = Color(0.80, 0.76, 0.84, 1.0)
				env.volumetric_fog_emission = Color(0.03, 0.025, 0.05, 1.0)
				env.volumetric_fog_emission_energy = 0.18
				env.volumetric_fog_length = 56.0
			"cabin":
				env.volumetric_fog_density = 0.0055
				env.volumetric_fog_albedo = Color(0.82, 0.78, 0.88, 1.0)
				env.volumetric_fog_emission = Color(0.04, 0.035, 0.05, 1.0)
				env.volumetric_fog_emission_energy = 0.14
				env.volumetric_fog_length = 64.0
			_:
				env.volumetric_fog_density = 0.0065
				env.volumetric_fog_albedo = Color(0.82, 0.76, 0.80, 1.0)
				env.volumetric_fog_emission = Color(0.03, 0.03, 0.04, 1.0)
				env.volumetric_fog_emission_energy = 0.12
				env.volumetric_fog_length = 72.0
	else:
		env.volumetric_fog_enabled = false

	# 7. Subtle physically grounded HDR bloom & filmic contrast
	env.glow_enabled = true
	env.glow_normalized = false
	env.glow_intensity = 0.34
	env.glow_strength = 0.72
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 1.18
	env.glow_hdr_scale = 2.0
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.0
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.02


## Creates a box-projected ReflectionProbe for a dungeon room so metallic armor,
## weapons, and wet stone reflect the room's actual braziers and stone architecture.
static func create_room_reflection_probe(room_size: Vector2, wall_height: float, ambient_tint: Color) -> ReflectionProbe:
	var probe: ReflectionProbe = ReflectionProbe.new()
	probe.name = "RoomReflectionProbe"
	probe.size = Vector3(room_size.x + 2.0, wall_height + 2.0, room_size.y + 2.0)
	probe.position = Vector3(0.0, wall_height * 0.45, 0.0)
	probe.box_projection = true
	probe.interior = true
	probe.enable_shadows = false
	probe.intensity = 1.10
	probe.blend_distance = 2.2
	probe.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	probe.ambient_color = ambient_tint
	probe.ambient_color_energy = 0.25
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	return probe


## Loads and caches a 2K PBR PNG texture bundle:
##   albedo.png, normal.png, orm.png (R=AO, G=Roughness, B=Metallic), height.png
static func get_pbr_set(set_id: String) -> Dictionary:
	if GameState.is_mobile_platform() or GameState.is_web_platform():
		return {}
	if _pbr_cache.has(set_id):
		return _pbr_cache[set_id] as Dictionary
	var base: String = "%s/%s" % [PBR_ROOT, set_id]
	var alb: Texture2D = _load_pbr_tex("%s/albedo.png" % base)
	var nrm: Texture2D = _load_pbr_tex("%s/normal.png" % base)
	var orm: Texture2D = _load_pbr_tex("%s/orm.png" % base)
	var hgt: Texture2D = _load_pbr_tex("%s/height.png" % base)
	var bundle: Dictionary = {}
	if alb != null and nrm != null and orm != null:
		bundle = {
			"id": set_id,
			"albedo": alb,
			"normal": nrm,
			"orm": orm,
		}
		if hgt != null:
			bundle["height"] = hgt
	_pbr_cache[set_id] = bundle
	return bundle


static func _get_contact_shadow_mat() -> StandardMaterial3D:
	if _contact_shadow_mat == null:
		_contact_shadow_mat = StandardMaterial3D.new()
		_contact_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_contact_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_contact_shadow_mat.albedo_color = Color(0.02, 0.02, 0.04, 0.44)
	return _contact_shadow_mat


static func _calibrate_pbr_color(c: Color) -> Color:
	var h: float = c.h
	var s: float = clampf(c.s * 0.86, 0.0, 0.82)
	var v: float = clampf(c.v * 0.96, 0.04, 0.95)
	return Color.from_hsv(h, s, v, c.a)


static func _infer_entity_hint(node: Node) -> String:
	if node == null:
		return ""
	var n_low: String = node.name.to_lower()
	if node.get("trophy_category") != null:
		var cat: String = str(node.get("trophy_category")).to_lower()
		if not cat.is_empty():
			return cat
	if node.get("enemy_name") != null:
		var ename: String = str(node.get("enemy_name")).to_lower()
		if "spider" in ename or "arachna" in ename or "widow" in ename or "weaver" in ename:
			return "spider"
		if "serpent" in ename or "ophidius" in ename:
			return "serpent"
		if "skeleton" in ename or "marrow" in ename or "bone" in ename:
			return "skeleton"
		if "hound" in ename:
			return "hound"
		if "golem" in ename or "warden" in ename or "titan" in ename or "forge" in ename:
			return "obsidian"
		if "void" in ename or "wraith" in ename or "reaper" in ename or "shadow" in ename:
			return "void"
		if "brute" in ename or "cultist" in ename or "alchemist" in ename or "goblin" in ename:
			return "humanoid"
	if "spider" in n_low:
		return "spider"
	if "serpent" in n_low:
		return "serpent"
	if "rusher" in n_low or "skeleton" in n_low:
		return "skeleton"
	if "hound" in n_low:
		return "hound"
	if "golem" in n_low or "warden" in n_low or "titan" in n_low:
		return "obsidian"
	if "player" in n_low or "hero" in n_low:
		return "hero"
	return ""


static func _classify_context_material(mat: StandardMaterial3D, node_name: String, owner_hint: String) -> String:
	var n: String = node_name.to_lower()
	var c: Color = mat.albedo_color
	var h: float = c.h
	var s: float = c.s
	var v: float = c.v

	# 1. Eyes (corneal wet clearcoat, handled separately)
	if n in ["sclera", "iris", "pupil", "glint", "eyel", "eyer"] or "eye" in n:
		if not (mat.emission_enabled and mat.emission_energy_multiplier > 1.8):
			return "eye_cornea"

	# 2. Explicit metallic materials -> Forged Steel or Aged Gold
	if mat.metallic > 0.36:
		if h >= 0.05 and h <= 0.19 and s > 0.22:
			return "aged_gold"
		return "forged_steel"

	# 3. Hair, eyebrows, beards, pelts, spider bristles/tufts
	if "hair" in n or "brow" in n or "beard" in n or "mane" in n or "fur" in n or "pelt" in n or "bristle" in n or "tuft" in n or ("tail" in n and owner_hint == "hound"):
		return "hair_fur"
	if owner_hint == "hound" and mat.metallic < 0.2 and not mat.emission_enabled:
		return "hair_fur"

	# 4. Human/humanoid skin (with Forward+ Subsurface Scattering!)
	if n in ["headcranium", "headjaw", "nose", "ear_l", "ear_r", "heroneck", "neck", "eyelid_u", "eyelid_l", "lip_u", "lip_l", "browridge", "cheek_l", "cheek_r", "chin", "face", "head"] \
			or n.begins_with("pec_") or n.begins_with("bicep") or n.begins_with("ear_") or n.begins_with("cheek"):
		if owner_hint in ["hero", "humanoid", "brute", "cultist", "plague_alchemist", "goblin_sapper", ""] and s > 0.14 and v > 0.34:
			return "human_skin"

	# 5. Skeletal Bone (Rushers, Lord Marrow, skulls, ribs, spine, teeth, tusks)
	if "skull" in n or "rib" in n or "jaw" in n or "spine" in n or "vert" in n or "sternum" in n or "clav" in n or "tooth" in n or "bone" in n or "tusk" in n:
		if s < 0.38 and v > 0.42:
			return "aged_bone"
	if owner_hint in ["skeleton", "rusher", "boss_skeleton"] and mat.metallic < 0.25 and s < 0.35 and v > 0.45:
		return "aged_bone"

	# 6. Chitin / Exoskeleton / Serpent Scales (Spiders, Broodmother, Abyssal Serpent)
	if owner_hint in ["spider", "boss_spider", "serpent", "boss_serpent"] and mat.metallic < 0.45:
		if not ("silk" in n or "sac" in n or "web" in n):
			return "dark_chitin"
	if "chitin" in n or "carapace" in n or "mandible" in n or "chelicera" in n or "fang" in n or "femur" in n or "tibia" in n or "tarsus" in n or "palp" in n or "abdomen" in n or "thorax" in n:
		return "dark_chitin"

	# 7. Obsidian / Volcanic Basalt / Void Armor (Golems, Warden, Forge Titan, Void/Shadow)
	if owner_hint in ["obsidian", "arcane_golem", "boss_warden", "boss_forge_titan", "void", "void_wraith", "shadow_assassin", "boss_void_reaper", "boss_cultist_god"]:
		if s < 0.28 and v < 0.38:
			return "dark_obsidian"
	if "obsidian" in n or "basalt" in n or "monolith" in n or "claw" in n or "horn" in n or "spike" in n:
		return "dark_obsidian"

	# 8. Warm dark brown -> worn leather; warm mid-brown -> aged oak wood
	if h >= 0.01 and h <= 0.13 and s > 0.16:
		if v < 0.42:
			return "worn_leather"
		if v < 0.68:
			return "aged_wood"

	# 9. Low saturation matte -> dark obsidian (very dark) or carved dungeon stone
	if s < 0.20:
		if v < 0.24:
			return "dark_obsidian"
		return "dungeon_stone"

	# 10. Colored fabrics, tunics, capes, robes, hoods -> woven cloth
	return "woven_cloth"


static func apply_pbr_set(
	mat: StandardMaterial3D,
	set_id: String,
	triplanar_scale: float = 1.6,
	normal_strength: float = 0.85,
	bind_albedo: bool = true
) -> bool:
	if mat == null:
		return false
	var pbr: Dictionary = get_pbr_set(set_id)
	if pbr.is_empty():
		return false

	var is_metal: bool = set_id in ["forged_steel", "aged_gold"]
	var is_chitin: bool = (set_id == "dark_chitin")
	var is_skin: bool = (set_id == "human_skin")
	var is_bone: bool = (set_id == "aged_bone")
	var is_hair: bool = (set_id == "hair_fur")

	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mat.rim_enabled = false

	if bind_albedo and mat.albedo_texture == null:
		mat.albedo_texture = pbr["albedo"]
		if set_id in ["worn_leather", "aged_wood", "aged_gold"]:
			mat.albedo_color = mat.albedo_color.lerp(Color.WHITE, 0.52)
		elif set_id == "forged_steel":
			mat.albedo_color = mat.albedo_color.lerp(Color.WHITE, 0.35)
		elif is_chitin:
			mat.albedo_color = mat.albedo_color.lerp(Color.WHITE, 0.38)
		elif is_bone:
			mat.albedo_color = mat.albedo_color.lerp(Color.WHITE, 0.42)
		elif is_skin:
			# Preserve hero/enemy skin tone while adding subtle realistic skin tonal variation
			mat.albedo_color = mat.albedo_color.lerp(Color.WHITE, 0.14)

	mat.normal_enabled = true
	mat.normal_texture = pbr["normal"]
	mat.normal_scale = normal_strength

	# Bind single packed ORM (RGB) texture map: R = AO, G = Roughness, B = Metallic
	mat.ao_enabled = true
	mat.ao_texture = pbr["orm"]
	mat.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	mat.ao_light_affect = 0.72 if not is_skin else 0.32

	mat.roughness = 1.0
	mat.roughness_texture = pbr["orm"]
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN

	mat.metallic = 1.0 if is_metal else (0.14 if is_chitin else (0.18 if set_id == "dark_obsidian" else 0.0))
	mat.metallic_texture = pbr["orm"]
	mat.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	mat.metallic_specular = 0.62 if is_metal else (0.56 if is_chitin else 0.48)

	# Forward+ Physically-Based Surface Specializations (PC Ultra)
	if is_skin:
		mat.subsurf_scatter_enabled = true
		mat.subsurf_scatter_strength = 0.44
		mat.subsurf_scatter_skin_mode = true
		mat.clearcoat_enabled = false
		mat.anisotropy_enabled = false
	elif is_bone:
		mat.subsurf_scatter_enabled = true
		mat.subsurf_scatter_strength = 0.12
		mat.subsurf_scatter_skin_mode = false
		mat.clearcoat_enabled = false
	elif is_chitin:
		mat.clearcoat_enabled = true
		mat.clearcoat = 0.78
		mat.clearcoat_roughness = 0.14
		mat.subsurf_scatter_enabled = false
	elif is_metal:
		mat.clearcoat_enabled = false
		mat.anisotropy_enabled = true
		mat.anisotropy = 0.24
	elif is_hair:
		mat.anisotropy_enabled = true
		mat.anisotropy = 0.45
		mat.clearcoat_enabled = false
	else:
		mat.clearcoat_enabled = false
		mat.anisotropy_enabled = false

	mat.uv1_triplanar = true
	mat.uv1_triplanar_sharpness = 3.2
	mat.uv1_scale = Vector3.ONE * triplanar_scale
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return true


static func _apply_cornea_eye_material(mat: StandardMaterial3D, node_name: String) -> void:
	var n: String = node_name.to_lower()
	var pc_pbr: bool = not (GameState.is_mobile_platform() or GameState.is_web_platform())
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
	mat.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	mat.clearcoat_enabled = pc_pbr
	mat.clearcoat = 0.98
	mat.clearcoat_roughness = 0.03
	mat.metallic = 0.0
	mat.metallic_specular = 0.65
	if n == "sclera":
		mat.albedo_color = Color(0.92, 0.90, 0.88, 1.0)
		mat.roughness = 0.10
		mat.emission_enabled = false
		mat.subsurf_scatter_enabled = pc_pbr
		mat.subsurf_scatter_strength = 0.22
	elif n == "iris":
		mat.roughness = 0.06
		mat.emission_energy_multiplier = minf(mat.emission_energy_multiplier, 0.35)
	elif n == "pupil":
		mat.albedo_color = Color(0.015, 0.015, 0.02, 1.0)
		mat.roughness = 0.04
		mat.emission_enabled = false
	elif n == "glint":
		mat.roughness = 0.02
		mat.emission_energy_multiplier = minf(mat.emission_energy_multiplier, 0.90)
	else:
		mat.roughness = 0.08


static func enhance_material(
	mat: StandardMaterial3D,
	grit_scale: float = 1.6,
	_rim: float = 0.0,
	_outline_tier: String = "",
	skip_albedo_tex: bool = false,
	node_name: String = "",
	owner_hint: String = ""
) -> void:
	if mat == null:
		return
	var is_glowing: bool = mat.emission_enabled and mat.emission_energy_multiplier > 1.25
	var is_transparent: bool = mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED

	# Strip any legacy comic ink outline pass
	if mat.next_pass != null:
		mat.next_pass = null

	if not mat.has_meta("realism_done"):
		mat.set_meta("realism_done", true)
		mat.rim_enabled = false
		var set_id: String = _classify_context_material(mat, node_name, owner_hint)
		if set_id == "eye_cornea":
			_apply_cornea_eye_material(mat, node_name)
			return
		if not is_glowing and not is_transparent:
			mat.albedo_color = _calibrate_pbr_color(mat.albedo_color)
			var tri_scale: float = grit_scale
			var n_str: float = 0.56
			match set_id:
				"human_skin":
					tri_scale = grit_scale * 2.4
					n_str = 0.24
				"hair_fur":
					tri_scale = grit_scale * 1.8
					n_str = 0.65
				"aged_bone":
					tri_scale = grit_scale * 1.25
					n_str = 0.72
				"dark_chitin":
					tri_scale = grit_scale * 1.35
					n_str = 0.78
				"dark_obsidian":
					tri_scale = grit_scale * 0.95
					n_str = 0.76
				"dungeon_stone", "mossy_flagstone":
					tri_scale = grit_scale * 0.75
					n_str = 0.74
				"forged_steel", "aged_gold":
					tri_scale = grit_scale * 1.15
					n_str = 0.58
				"worn_leather", "aged_wood":
					tri_scale = grit_scale * 1.05
					n_str = 0.68
				"woven_cloth":
					tri_scale = grit_scale * 1.45
					n_str = 0.62
			var use_albedo: bool = (not skip_albedo_tex) or (set_id == "human_skin")
			apply_pbr_set(mat, set_id, tri_scale, n_str, use_albedo)
		elif is_glowing:
			mat.emission_energy_multiplier = minf(mat.emission_energy_multiplier, 2.2)
			mat.roughness = clampf(mat.roughness, 0.14, 0.55)


static func enhance_tree(
	root: Node,
	grit_scale: float = 1.6,
	rim: float = 0.0,
	outline_tier: String = "",
	owner_hint: String = ""
) -> void:
	if root == null:
		return
	var effective_hint: String = owner_hint
	if effective_hint.is_empty():
		effective_hint = _infer_entity_hint(root)
	if root is MeshInstance3D:
		var mi: MeshInstance3D = root
		if mi.name != "ContactShadow":
			var is_eye_part: bool = mi.name in ["Sclera", "Iris", "Pupil", "Glint"]
			if mi.mesh:
				for s in range(mi.mesh.get_surface_count()):
					var m: Material = mi.get_surface_override_material(s)
					if m == null:
						m = mi.mesh.surface_get_material(s)
					if m is StandardMaterial3D:
						enhance_material(m, grit_scale, rim, outline_tier, is_eye_part, mi.name, effective_hint)
			if mi.material_override is StandardMaterial3D:
				enhance_material(mi.material_override, grit_scale, rim, outline_tier, is_eye_part, mi.name, effective_hint)
	for c in root.get_children():
		enhance_tree(c, grit_scale, rim, outline_tier, effective_hint)


static func enhance_player(player: Node3D) -> void:
	var visual: Node3D = player.get_node_or_null("Visual") as Node3D
	if visual == null:
		return
	enhance_tree(visual, 1.85, 0.0, "", "hero")


static func enhance_weapon(weapon_root: Node) -> void:
	if weapon_root == null:
		return
	enhance_tree(weapon_root, 2.3, 0.0, "", "weapon")


static func enhance_prop(prop_root: Node) -> void:
	if prop_root == null:
		return
	enhance_tree(prop_root, 1.15, 0.0, "", "prop")


static func enhance_enemy(enemy: Node3D) -> void:
	var visual: Node3D = enemy.get_node_or_null("Visual") as Node3D
	if visual == null:
		return
	var hint: String = _infer_entity_hint(enemy)
	enhance_tree(visual, 1.85, 0.0, "", hint)
	# Only add flat unshaded contact-shadow discs on mobile/WebGL; on PC Forward+,
	# real 4K soft shadows + SSAO ground every enemy physically!
	if GameState.is_mobile_platform() and enemy.get_node_or_null("ContactShadow") == null:
		var radius: float = 0.8
		var box: AABB = AABB()
		var first: bool = true
		for n in visual.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (n as MeshInstance3D).get_aabb()
			if first:
				box = b
				first = false
			else:
				box = box.merge(b)
		if not first:
			radius = clampf(maxf(box.size.x, box.size.z) * 0.55, 0.5, 4.0)
		var disc: CylinderMesh = CylinderMesh.new()
		disc.top_radius = radius
		disc.bottom_radius = radius
		disc.height = 0.01
		disc.radial_segments = 24
		disc.material = _get_contact_shadow_mat()
		var mi: MeshInstance3D = MeshInstance3D.new()
		mi.name = "ContactShadow"
		mi.mesh = disc
		mi.position = Vector3(0.0, 0.03, 0.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		enemy.add_child(mi)
