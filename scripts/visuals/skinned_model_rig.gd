class_name SkinnedModelRig
extends Node3D
## Drop-in rigged glTF 2.0 (.glb / .gltf) character, enemy & boss adapter for PC Forward+.
## Automatically checks res://assets/models/<category>/<model_id>.glb (both Godot-imported
## PackedScenes and raw runtime .glb files via GLTFDocument).
##
## When a .glb file is present:
##   1. Hides the procedural fallback meshes on $Visual while keeping all gameplay colliders,
##      hitboxes, markers, and AI untouched.
##   2. Auto-discovers Skeleton3D & AnimationPlayer inside the .glb.
##   3. Creates BoneAttachment3D sockets for RightHand, LeftHand, and Head so equipped
##      weapons, spell casts, and elemental VFX stay locked to the animated skeleton.
##   4. Drives locomotion (Idle / Walk / Run / Sprint), combat (Attack / Cast / Dash / Jump),
##      Hit, and Death animations automatically from Player & EnemyBase.

const MODEL_ROOT: String = "res://assets/models"

var model_root: Node3D = null
var skeleton: Skeleton3D = null
var anim_player: AnimationPlayer = null
var right_hand_socket: BoneAttachment3D = null
var left_hand_socket: BoneAttachment3D = null
var head_socket: BoneAttachment3D = null

var _anim_map: Dictionary = {} # canonical state -> exact AnimationPlayer clip name
var _current_state: String = ""
var _action_lock_timer: float = 0.0
var _mesh_instances: Array = []


## Attempts to locate and mount a rigged .glb model onto `visual_root`.
## Returns the mounted SkinnedModelRig if a matching .glb exists, otherwise null.
static func try_attach(
	visual_root: Node3D,
	category: String,
	model_id: String,
	variant_id: String = "",
	target_height: float = 1.85,
	owner_hint: String = ""
) -> SkinnedModelRig:
	if visual_root == null or model_id.is_empty():
		return null

	var candidates: Array = []
	if not variant_id.is_empty() and variant_id != "base":
		candidates.append("%s/%s/%s_%s.glb" % [MODEL_ROOT, category, model_id, variant_id])
		candidates.append("%s/%s/%s_%s.gltf" % [MODEL_ROOT, category, model_id, variant_id])
	candidates.append("%s/%s/%s.glb" % [MODEL_ROOT, category, model_id])
	candidates.append("%s/%s/%s.gltf" % [MODEL_ROOT, category, model_id])

	var loaded_node: Node3D = null
	for path in candidates:
		loaded_node = _load_gltf_scene(str(path))
		if loaded_node != null:
			break
	if loaded_node == null:
		return null

	# Hide existing procedural meshes (keep Markers, Hitboxes, Lights, Audio intact!)
	for child in visual_root.get_children():
		if child is MeshInstance3D:
			(child as Node3D).visible = false
		elif child is Node3D and not (child is HitboxComponent) and not (child is Light3D) and not (child is Marker3D):
			if child.name in ["ArmorVisual", "LegPivotL", "LegPivotR", "CapePivot", "ArmsPivot", "StaffPivot", "WeaponPivot", "CastArmPivot", "HeroHeadRig"]:
				(child as Node3D).visible = false

	var rig: SkinnedModelRig = SkinnedModelRig.new()
	rig.name = "SkinnedModelRig"
	visual_root.add_child(rig)
	rig._setup_model(loaded_node, target_height, owner_hint)
	return rig


static func _load_gltf_scene(res_path: String) -> Node3D:
	if ResourceLoader.exists(res_path):
		var res: Resource = load(res_path)
		if res is PackedScene:
			var inst: Node = (res as PackedScene).instantiate()
			if inst is Node3D:
				return inst as Node3D
	# Runtime fallback for freshly dropped .glb files not yet imported by the Godot editor
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var doc: GLTFDocument = GLTFDocument.new()
		var state: GLTFState = GLTFState.new()
		if doc.append_from_file(abs_path, state) == OK:
			var scene: Node = doc.generate_scene(state)
			if scene is Node3D:
				return scene as Node3D
	return null


func _setup_model(loaded: Node3D, target_height: float, owner_hint: String) -> void:
	model_root = loaded
	model_root.name = "GLTFModel"
	add_child(model_root)

	_collect_rig_nodes(model_root)
	_normalize_scale_and_ground(target_height)
	_index_animations()
	_create_bone_sockets()
	_calibrate_imported_materials(owner_hint)
	play_state("idle", true)


func _collect_rig_nodes(node: Node) -> void:
	if node is Skeleton3D and skeleton == null:
		skeleton = node as Skeleton3D
	elif node is AnimationPlayer and anim_player == null:
		anim_player = node as AnimationPlayer
	elif node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_mesh_instances.append(mi)
	for c in node.get_children():
		_collect_rig_nodes(c)


func _normalize_scale_and_ground(target_height: float) -> void:
	if target_height <= 0.05 or _mesh_instances.is_empty():
		return
	var combined: AABB = AABB()
	var first: bool = true
	for mi in _mesh_instances:
		var mesh_inst: MeshInstance3D = mi as MeshInstance3D
		if mesh_inst == null or mesh_inst.mesh == null:
			continue
		var aabb: AABB = mesh_inst.get_aabb()
		if aabb.size.y < 0.001:
			continue
		if first:
			combined = aabb
			first = false
		else:
			combined = combined.merge(aabb)
	if not first and combined.size.y > 0.05:
		var ratio: float = target_height / combined.size.y
		if absf(ratio - 1.0) > 0.12:
			model_root.scale = Vector3.ONE * clampf(ratio, 0.01, 20.0)
			model_root.position.y = -combined.position.y * model_root.scale.y


func _index_animations() -> void:
	_anim_map.clear()
	if anim_player == null:
		return
	var all_anims: PackedStringArray = anim_player.get_animation_list()
	var patterns: Dictionary = {
		"idle": ["idle", "stand", "breath", "rest"],
		"walk": ["walk", "stroll", "march"],
		"run": ["run", "sprint", "jog", "chase", "charge"],
		"attack": ["attack", "slash", "swing", "strike", "punch", "bite", "melee"],
		"attack_2": ["attack_2", "attack2", "combo2", "slash2", "heavy"],
		"attack_3": ["attack_3", "attack3", "combo3", "finisher", "spin"],
		"cast": ["cast", "spell", "magic", "channel", "shoot", "bow"],
		"dash": ["dash", "dodge", "roll", "evade"],
		"jump": ["jump", "leap", "air"],
		"hit": ["hit", "hurt", "damage", "flinch", "impact"],
		"death": ["death", "die", "dead", "collapse", "fall"],
	}
	for anim_name in all_anims:
		var low: String = String(anim_name).to_lower()
		for state_key in patterns.keys():
			if _anim_map.has(state_key):
				continue
			for kw in patterns[state_key]:
				if str(kw) in low:
					_anim_map[state_key] = String(anim_name)
					break
	# Ensure walk/run fall back to each other if only one exists
	if not _anim_map.has("run") and _anim_map.has("walk"):
		_anim_map["run"] = _anim_map["walk"]
	if not _anim_map.has("walk") and _anim_map.has("run"):
		_anim_map["walk"] = _anim_map["run"]
	if not _anim_map.has("idle") and all_anims.size() > 0:
		_anim_map["idle"] = String(all_anims[0])


func _find_bone(candidates: Array) -> String:
	if skeleton == null:
		return ""
	var count: int = skeleton.get_bone_count()
	for kw in candidates:
		var kw_l: String = str(kw).to_lower()
		for i in range(count):
			var bname: String = skeleton.get_bone_name(i)
			if kw_l in bname.to_lower():
				return bname
	return ""


func _create_bone_sockets() -> void:
	if skeleton == null:
		return
	var r_hand: String = _find_bone(["righthand", "hand.r", "hand_r", "r_hand", "wrist.r", "weapon_r"])
	if not r_hand.is_empty():
		right_hand_socket = BoneAttachment3D.new()
		right_hand_socket.name = "RightHandSocket"
		right_hand_socket.bone_name = r_hand
		skeleton.add_child(right_hand_socket)

	var l_hand: String = _find_bone(["lefthand", "hand.l", "hand_l", "l_hand", "wrist.l", "weapon_l"])
	if not l_hand.is_empty():
		left_hand_socket = BoneAttachment3D.new()
		left_hand_socket.name = "LeftHandSocket"
		left_hand_socket.bone_name = l_hand
		skeleton.add_child(left_hand_socket)

	var head_b: String = _find_bone(["head", "skull"])
	if not head_b.is_empty():
		head_socket = BoneAttachment3D.new()
		head_socket.name = "HeadSocket"
		head_socket.bone_name = head_b
		skeleton.add_child(head_socket)


func _calibrate_imported_materials(owner_hint: String) -> void:
	for mi in _mesh_instances:
		var mesh_inst: MeshInstance3D = mi as MeshInstance3D
		if mesh_inst == null or mesh_inst.mesh == null:
			continue
		for s in range(mesh_inst.mesh.get_surface_count()):
			var mat: Material = mesh_inst.get_active_material(s)
			if mat is StandardMaterial3D:
				var std: StandardMaterial3D = (mat as StandardMaterial3D).duplicate()
				std.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
				std.diffuse_mode = BaseMaterial3D.DIFFUSE_BURLEY
				std.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
				var mname: String = (mesh_inst.name + "_" + std.resource_name).to_lower()
				if "skin" in mname or "face" in mname or "head" in mname:
					std.subsurf_scatter_enabled = true
					std.subsurf_scatter_strength = 0.42
					std.subsurf_scatter_skin_mode = true
				elif "eye" in mname or "cornea" in mname:
					std.clearcoat_enabled = true
					std.clearcoat = 0.96
					std.clearcoat_roughness = 0.03
				elif owner_hint in ["spider", "boss_spider", "serpent", "boss_serpent"] or "chitin" in mname:
					std.clearcoat_enabled = true
					std.clearcoat = 0.72
					std.clearcoat_roughness = 0.16
				mesh_inst.set_surface_override_material(s, std)


func tick_locomotion(delta: float, horiz_speed: float, is_sprinting: bool = false, is_airborne: bool = false) -> void:
	if _action_lock_timer > 0.0:
		_action_lock_timer = maxf(0.0, _action_lock_timer - delta)
		return
	if is_airborne and _anim_map.has("jump"):
		play_state("jump")
	elif horiz_speed > 5.2 or is_sprinting:
		play_state("run")
	elif horiz_speed > 0.35:
		play_state("walk")
	else:
		play_state("idle")


func trigger_action(state_name: String, lock_duration: float = 0.30) -> void:
	_action_lock_timer = maxf(_action_lock_timer, lock_duration)
	play_state(state_name, true)


func play_state(state_name: String, force: bool = false) -> void:
	if anim_player == null:
		return
	var target: String = state_name
	if not _anim_map.has(target):
		if target.begins_with("attack") and _anim_map.has("attack"):
			target = "attack"
		else:
			return
	if not force and _current_state == target and anim_player.is_playing():
		return
	_current_state = target
	var clip: String = str(_anim_map[target])
	var blend: float = 0.08 if target in ["attack", "attack_2", "attack_3", "hit", "death", "dash"] else 0.16
	anim_player.play(clip, blend)
