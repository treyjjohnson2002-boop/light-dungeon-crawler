class_name DamageNumber
extends RefCounted
## Floating damage numbers that pop above a hit target, drift upward and fade out.


static func spawn(from: Node3D, amount: int, height: float = 2.2, color: Color = Color(1.0, 0.92, 0.55)) -> void:
	if from == null or not from.is_inside_tree() or amount <= 0:
		return
	var scene: Node = from.get_tree().current_scene
	if scene == null:
		return
	var label: Label3D = Label3D.new()
	label.text = str(amount)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.fixed_size = false
	label.pixel_size = 0.0085
	label.font_size = int(clampf(48.0 + float(amount) * 0.6, 48.0, 96.0))
	label.outline_size = 14
	label.modulate = color
	label.outline_modulate = Color(0.08, 0.03, 0.02, 1.0)
	label.render_priority = 10
	label.top_level = true
	scene.add_child(label)
	var start: Vector3 = from.global_position + Vector3(randf_range(-0.35, 0.35), height, randf_range(-0.2, 0.2))
	label.global_position = start
	label.scale = Vector3.ONE * 0.4

	var tw: Tween = label.create_tween()
	tw.set_parallel(true)
	tw.tween_property(label, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "global_position", start + Vector3(randf_range(-0.3, 0.3), 1.3, 0.0), 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(label, "modulate:a", 0.0, 0.5).set_delay(0.4)
	tw.tween_property(label, "outline_modulate:a", 0.0, 0.5).set_delay(0.4)
	tw.chain().tween_callback(label.queue_free)
