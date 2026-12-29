class_name DamageNumber
extends RefCounted
## Floating damage numbers that pop above a hit target, drift upward and fade out.
## Uses a single fixed font_size (modulating scale instead) so Godot's glyph atlas is
## rasterized once and never stalls the main thread during rapid multi-hit combat.

const MAX_ACTIVE_NUMBERS: int = 14
static var _active_labels: Array = []


static func spawn(from: Node3D, amount: int, height: float = 2.2, color: Color = Color(1.0, 0.92, 0.55)) -> void:
	if from == null or not from.is_inside_tree() or amount <= 0:
		return
	var scene: Node = from.get_tree().current_scene
	if scene == null:
		return

	# Prune freed labels & enforce a tight cap so huge AoE cleaves stay silky smooth
	var alive: Array = []
	for entry in _active_labels:
		if is_instance_valid(entry):
			alive.append(entry)
	while alive.size() >= MAX_ACTIVE_NUMBERS:
		var oldest: Node = alive.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()
	_active_labels = alive

	var label: Label3D = Label3D.new()
	label.text = str(amount)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = false
	label.pixel_size = 0.0085
	label.font_size = 56
	label.outline_size = 10
	label.modulate = color
	label.outline_modulate = Color(0.08, 0.03, 0.02, 1.0)
	label.render_priority = 10
	label.top_level = true
	scene.add_child(label)
	_active_labels.append(label)

	var target_scale: float = clampf(0.84 + float(amount) * 0.0075, 0.84, 1.55)
	var start: Vector3 = from.global_position + Vector3(randf_range(-0.35, 0.35), height, randf_range(-0.2, 0.2))
	label.global_position = start
	label.scale = Vector3.ONE * (target_scale * 0.42)

	var tw: Tween = label.create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "scale", Vector3.ONE * target_scale, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "global_position", start + Vector3(randf_range(-0.3, 0.3), 1.3, 0.0), 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "modulate:a", 0.0, 0.45).set_delay(0.4)
	tw.tween_property(label, "outline_modulate:a", 0.0, 0.45).set_delay(0.4)
	tw.chain().tween_callback(label.queue_free)


static func spawn_text(from: Node3D, text_str: String, height: float = 2.55, color: Color = Color(1.0, 0.72, 0.18), text_scale: float = 1.05) -> void:
	if from == null or not from.is_inside_tree() or text_str.is_empty():
		return
	var scene: Node = from.get_tree().current_scene
	if scene == null:
		return

	var alive: Array = []
	for entry in _active_labels:
		if is_instance_valid(entry):
			alive.append(entry)
	while alive.size() >= MAX_ACTIVE_NUMBERS:
		var oldest: Node = alive.pop_front()
		if is_instance_valid(oldest):
			oldest.queue_free()
	_active_labels = alive

	var label: Label3D = Label3D.new()
	label.text = text_str
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = false
	label.pixel_size = 0.0085
	label.font_size = 56
	label.outline_size = 10
	label.modulate = color
	label.outline_modulate = Color(0.08, 0.03, 0.02, 1.0)
	label.render_priority = 11
	label.top_level = true
	scene.add_child(label)
	_active_labels.append(label)

	var start: Vector3 = from.global_position + Vector3(randf_range(-0.22, 0.22), height, randf_range(-0.15, 0.15))
	label.global_position = start
	label.scale = Vector3.ONE * (text_scale * 0.45)

	var tw: Tween = label.create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "scale", Vector3.ONE * text_scale, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "global_position", start + Vector3(0.0, 1.15, 0.0), 0.78).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "modulate:a", 0.0, 0.38).set_delay(0.36)
	tw.tween_property(label, "outline_modulate:a", 0.0, 0.38).set_delay(0.36)
	tw.chain().tween_callback(label.queue_free)
