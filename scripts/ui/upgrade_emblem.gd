class_name UpgradeEmblem
extends Control
## Custom-drawn animated medallion icon for Level-Up upgrade cards.
## Runs smoothly while the scene tree is paused (PROCESS_MODE_ALWAYS).

var icon_id: String = "sword"
var accent_color: Color = Color(1.0, 0.80, 0.30, 1.0)
var hovered: bool = false
var _time: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time = randf() * TAU


func configure(new_icon: String, new_accent: Color) -> void:
	icon_id = new_icon
	accent_color = new_accent
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta * (2.6 if hovered else 1.25)
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.44
	if r < 6.0:
		return

	var pulse: float = 0.5 + 0.5 * sin(_time * 2.2)
	var glow_alpha: float = (0.28 + pulse * 0.16) if hovered else (0.14 + pulse * 0.08)

	# Outer radiant aura & dark medallion disc
	draw_circle(c, r * (1.16 + pulse * 0.06), Color(accent_color.r, accent_color.g, accent_color.b, glow_alpha * 0.55))
	draw_circle(c, r * 0.96, Color(0.08, 0.07, 0.13, 0.96))
	draw_arc(c, r * 0.96, 0.0, TAU, 36, accent_color.lerp(Color.WHITE, 0.25 if hovered else 0.05), 2.2, true)

	# Rotating dashed arcane ring inside the medallion
	var ring_col: Color = Color(accent_color.r, accent_color.g, accent_color.b, 0.55 if hovered else 0.32)
	for i in range(4):
		var a0: float = _time * 0.7 + float(i) * (PI * 0.5)
		draw_arc(c, r * 0.80, a0, a0 + 0.72, 10, ring_col, 1.4, true)

	var main_col: Color = accent_color.lerp(Color.WHITE, 0.30)
	var bright_col: Color = accent_color.lerp(Color.WHITE, 0.62)

	match icon_id:
		"sword":
			# Gleaming diagonal broadsword + hilt
			var tip: Vector2 = c + Vector2(r * 0.50, -r * 0.50)
			var base: Vector2 = c + Vector2(-r * 0.24, r * 0.24)
			var perp: Vector2 = Vector2(0.707, 0.707) * (r * 0.13)
			draw_colored_polygon(PackedVector2Array([tip, base + perp, c + Vector2(-r * 0.36, r * 0.36), base - perp]), bright_col)
			draw_line(base + perp * 1.9, base - perp * 1.9, accent_color, 3.2, true)
			draw_line(base, c + Vector2(-r * 0.48, r * 0.48), accent_color, 3.2, true)
			draw_circle(c + Vector2(-r * 0.50, r * 0.50), r * 0.09, bright_col)

		"heart":
			# Radiant emerald vitality heart + inner cross
			var pts: PackedVector2Array = PackedVector2Array()
			for i in range(20):
				var t: float = float(i) / 20.0 * TAU
				var hx: float = 16.0 * pow(sin(t), 3.0)
				var hy: float = -(13.0 * cos(t) - 5.0 * cos(2.0 * t) - 2.0 * cos(3.0 * t) - cos(4.0 * t))
				pts.append(c + Vector2(hx, hy) * (r * 0.032))
			draw_colored_polygon(pts, main_col)
			draw_line(c + Vector2(-r * 0.18, 0.0), c + Vector2(r * 0.18, 0.0), Color(0.06, 0.16, 0.10, 0.95), 2.6, true)
			draw_line(c + Vector2(0.0, -r * 0.18), c + Vector2(0.0, r * 0.18), Color(0.06, 0.16, 0.10, 0.95), 2.6, true)

		"haste":
			# Twin forward speed chevrons
			for k in range(2):
				var ox: float = (-0.22 + float(k) * 0.34) * r
				var pts: PackedVector2Array = PackedVector2Array([
					c + Vector2(ox - r * 0.16, -r * 0.38),
					c + Vector2(ox + r * 0.22, 0.0),
					c + Vector2(ox - r * 0.16, r * 0.38),
				])
				draw_polyline(pts, bright_col if k == 1 else main_col, 3.8, true)

		"crit":
			# Sharp 4-point starburst diamond
			var star: PackedVector2Array = PackedVector2Array()
			for i in range(8):
				var ang: float = float(i) * (PI * 0.25) - PI * 0.5
				var rad: float = (r * 0.58) if (i % 2 == 0) else (r * 0.20)
				star.append(c + Vector2(cos(ang), sin(ang)) * rad)
			draw_colored_polygon(star, main_col)
			draw_circle(c, r * 0.16, bright_col)

		"vampiric":
			# Crimson blood drop + glowing twin fangs
			var drop: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -r * 0.56),
				c + Vector2(r * 0.36, r * 0.08),
				c + Vector2(r * 0.24, r * 0.42),
				c + Vector2(0.0, r * 0.52),
				c + Vector2(-r * 0.24, r * 0.42),
				c + Vector2(-r * 0.36, r * 0.08),
			])
			draw_colored_polygon(drop, main_col)
			draw_circle(c + Vector2(-r * 0.10, r * 0.14), r * 0.09, bright_col)

		"shield":
			# Fortified heater shield with vertical ridge
			var sh: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -r * 0.54),
				c + Vector2(r * 0.44, -r * 0.34),
				c + Vector2(r * 0.36, r * 0.16),
				c + Vector2(0.0, r * 0.54),
				c + Vector2(-r * 0.36, r * 0.16),
				c + Vector2(-r * 0.44, -r * 0.34),
			])
			draw_colored_polygon(sh, main_col)
			draw_line(c + Vector2(0.0, -r * 0.46), c + Vector2(0.0, r * 0.44), bright_col, 2.2, true)
			draw_line(c + Vector2(-r * 0.30, -r * 0.10), c + Vector2(r * 0.30, -r * 0.10), bright_col, 2.2, true)

		"boots":
			# Winged windstream crest
			for i in range(3):
				var y_off: float = (-0.24 + float(i) * 0.24) * r
				var len_x: float = (0.48 - float(i) * 0.08) * r
				draw_line(c + Vector2(-len_x, y_off), c + Vector2(len_x, y_off - r * 0.08), bright_col if i == 0 else main_col, 3.0, true)
			draw_arc(c + Vector2(r * 0.18, -r * 0.22), r * 0.16, -PI * 0.8, PI * 0.5, 10, bright_col, 2.2, true)

		"arcane":
			# Floating faceted arcane crystal + orbit sparks
			var gem: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -r * 0.58),
				c + Vector2(r * 0.36, 0.0),
				c + Vector2(0.0, r * 0.58),
				c + Vector2(-r * 0.36, 0.0),
			])
			draw_colored_polygon(gem, main_col)
			var inner_gem: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -r * 0.30),
				c + Vector2(r * 0.16, 0.0),
				c + Vector2(0.0, r * 0.30),
				c + Vector2(-r * 0.16, 0.0),
			])
			draw_colored_polygon(inner_gem, bright_col)

		"cleave":
			# Sweeping crescent cleave arc
			draw_arc(c + Vector2(-r * 0.06, r * 0.06), r * 0.48, -PI * 0.85, PI * 0.22, 18, bright_col, 5.0, true)
			draw_arc(c + Vector2(-r * 0.06, r * 0.06), r * 0.34, -PI * 0.72, PI * 0.14, 14, main_col, 2.6, true)

		"element_fire":
			# Roaring flame silhouette
			var flame: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -r * 0.60),
				c + Vector2(r * 0.26, -r * 0.14),
				c + Vector2(r * 0.40, r * 0.16),
				c + Vector2(r * 0.20, r * 0.48),
				c + Vector2(0.0, r * 0.54),
				c + Vector2(-r * 0.24, r * 0.44),
				c + Vector2(-r * 0.38, r * 0.10),
				c + Vector2(-r * 0.16, -r * 0.20),
			])
			draw_colored_polygon(flame, main_col)
			var core: PackedVector2Array = PackedVector2Array([
				c + Vector2(0.0, -r * 0.16),
				c + Vector2(r * 0.16, r * 0.24),
				c + Vector2(0.0, r * 0.42),
				c + Vector2(-r * 0.16, r * 0.24),
			])
			draw_colored_polygon(core, Color(1.0, 0.94, 0.62, 1.0))

		"element_frost":
			# 6-spoked snowflake crystal
			for i in range(3):
				var ang: float = float(i) * (PI / 3.0)
				var dv: Vector2 = Vector2(cos(ang), sin(ang)) * (r * 0.54)
				draw_line(c - dv, c + dv, bright_col, 2.6, true)
			draw_circle(c, r * 0.16, main_col)

		"element_lightning":
			# Jagged lightning bolt
			var bolt: PackedVector2Array = PackedVector2Array([
				c + Vector2(r * 0.12, -r * 0.58),
				c + Vector2(-r * 0.30, r * 0.04),
				c + Vector2(r * 0.02, r * 0.04),
				c + Vector2(-r * 0.16, r * 0.58),
				c + Vector2(r * 0.32, -r * 0.06),
				c + Vector2(0.0, -r * 0.06),
			])
			draw_colored_polygon(bolt, bright_col)

		"element_poison":
			# Bubbling venom glob + rising bubbles
			draw_circle(c + Vector2(0.0, r * 0.10), r * 0.36, main_col)
			draw_circle(c + Vector2(-r * 0.22, -r * 0.30), r * 0.12, bright_col)
			draw_circle(c + Vector2(r * 0.24, -r * 0.22), r * 0.09, bright_col)
			draw_circle(c + Vector2(-r * 0.08, r * 0.04), r * 0.10, bright_col)

		"element_void":
			# Dark singularity core + orbiting magenta-violet rift rings
			draw_circle(c, r * 0.42, Color(0.55, 0.12, 0.88, 0.65))
			draw_circle(c, r * 0.25, Color(0.04, 0.01, 0.10, 1.0))
			draw_arc(c, r * 0.46, _time * 1.4, _time * 1.4 + PI * 1.2, 16, bright_col, 2.8, true)
			draw_arc(c, r * 0.30, -_time * 1.8, -_time * 1.8 + PI * 1.1, 14, main_col, 2.2, true)

		"elemental_boost":
			# 5-point elemental resonance star (Fire, Frost, Lightning, Poison, Void)
			var cols: Array = [
				Color(1.0, 0.44, 0.12, 1.0),
				Color(0.55, 0.94, 1.0, 1.0),
				Color(0.62, 0.24, 1.0, 1.0),
				Color(0.36, 0.98, 0.24, 1.0),
				Color(0.78, 0.18, 1.0, 1.0),
			]
			for i in range(5):
				var ang: float = _time * 0.6 + float(i) * (TAU / 5.0) - PI * 0.5
				var pos: Vector2 = c + Vector2(cos(ang), sin(ang)) * (r * 0.42)
				draw_line(c, pos, cols[i], 2.2, true)
				draw_circle(pos, r * 0.14, cols[i])
			draw_circle(c, r * 0.18, bright_col)

		_:
			draw_circle(c, r * 0.35, main_col)
