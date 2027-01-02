class_name QuestBoardArt
extends Control
## Rich procedural fantasy biome & boss artwork renderer for the Guild Quest Board.
## Draws atmospheric multi-layer dungeon landscapes, boss silhouettes, gilded corner
## filigree, wax seals, and locked chain overlays in both card-thumbnail and wide
## panoramic dossier-banner sizes.

var dungeon_id: String = "whispering_depths"
var accent_color: Color = Color(0.84, 0.48, 1.0, 1.0)
var is_locked: bool = false
var is_banner: bool = false
var is_selected: bool = false
var _anim_t: float = 0.0


func configure(p_id: String, p_accent: Color, p_locked: bool = false, p_banner: bool = false, p_selected: bool = false) -> void:
	dungeon_id = p_id
	accent_color = p_accent
	is_locked = p_locked
	is_banner = p_banner
	is_selected = p_selected
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if is_banner or is_selected:
		_anim_t += delta
		queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 8.0 or h < 8.0:
		return

	var r: Rect2 = Rect2(Vector2.ZERO, size)
	var pulse: float = 0.5 + 0.5 * sin(_anim_t * 2.4)

	match dungeon_id:
		"frostpeak_gauntlet":
			_draw_frostpeak(w, h, pulse)
		"obsidian_crucible":
			_draw_obsidian_crucible(w, h, pulse)
		"verdant_labyrinth":
			_draw_verdant_labyrinth(w, h, pulse)
		"proving_grounds":
			_draw_proving_grounds(w, h, pulse)
		_:
			_draw_whispering_depths(w, h, pulse)

	# Atmospheric bottom vignette so overlaid text or borders stay crisp
	var vig_h: float = h * (0.48 if is_banner else 0.34)
	for vi in range(8):
		var t: float = float(vi) / 7.0
		var y0: float = h - vig_h * (1.0 - t)
		var seg_h: float = vig_h / 7.0 + 1.0
		draw_rect(Rect2(0.0, y0, w, seg_h), Color(0.02, 0.02, 0.04, t * (0.78 if is_banner else 0.48)))

	# Subtle top rim lighting & gilded corner filigree frame
	var border_col: Color = accent_color.lerp(Color(1.0, 0.88, 0.48, 1.0), 0.45 if is_selected else 0.15)
	if is_locked:
		# Darkened iron lock veil & crossed medieval chains
		draw_rect(r, Color(0.03, 0.04, 0.07, 0.56))
		_draw_lock_chains(w, h)
		border_col = Color(0.42, 0.44, 0.52, 0.85)

	var bw: float = 2.5 if (is_banner or is_selected) else 1.5
	draw_rect(r.grow(-1.0), border_col, false, bw)
	_draw_gilded_corners(w, h, border_col)


func _draw_sky_grad(w: float, h: float, top_col: Color, mid_col: Color, bot_col: Color) -> void:
	var steps: int = 12
	var sh: float = h / float(steps) + 1.0
	for i in range(steps):
		var t: float = float(i) / float(steps - 1)
		var col: Color = top_col.lerp(mid_col, t * 2.0) if t < 0.5 else mid_col.lerp(bot_col, (t - 0.5) * 2.0)
		draw_rect(Rect2(0.0, float(i) * (h / float(steps)), w, sh), col)


func _draw_whispering_depths(w: float, h: float, pulse: float) -> void:
	_draw_sky_grad(w, h, Color(0.06, 0.04, 0.14), Color(0.16, 0.08, 0.28), Color(0.05, 0.05, 0.10))
	# Glowing arcane Void Altar portal ring in center-back
	var cx: float = w * (0.64 if is_banner else 0.52)
	var cy: float = h * 0.52
	var pr: float = minf(w, h) * (0.34 if is_banner else 0.36)
	draw_circle(Vector2(cx, cy), pr * (1.35 + pulse * 0.12), Color(0.55, 0.18, 0.95, 0.22))
	draw_circle(Vector2(cx, cy), pr * 0.92, Color(0.32, 0.84, 1.0, 0.28))
	draw_circle(Vector2(cx, cy), pr * 0.56, Color(0.05, 0.02, 0.12, 0.92))
	draw_arc(Vector2(cx, cy), pr * 0.78, 0.0, TAU, 32, Color(0.76, 0.42, 1.0, 0.88), 2.2)
	draw_arc(Vector2(cx, cy), pr * 0.56, 0.0, TAU, 24, Color(0.45, 0.92, 1.0, 0.80), 1.6)

	# Jagged cavern stalactites framing top & stone fortress arch columns
	var stal_top: PackedVector2Array = PackedVector2Array([
		Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.22),
		Vector2(w * 0.86, h * 0.12), Vector2(w * 0.76, h * 0.30),
		Vector2(w * 0.62, h * 0.14), Vector2(w * 0.44, h * 0.24),
		Vector2(w * 0.28, h * 0.10), Vector2(w * 0.14, h * 0.34), Vector2(0, h * 0.24)
	])
	draw_colored_polygon(stal_top, Color(0.07, 0.06, 0.12, 0.96))

	# Flanking dark stone pillars & cavern floor
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, h), Vector2(0, h * 0.20), Vector2(w * 0.16, h * 0.34), Vector2(w * 0.22, h)
	]), Color(0.11, 0.09, 0.16))
	draw_colored_polygon(PackedVector2Array([
		Vector2(w, h), Vector2(w * 0.82, h), Vector2(w * 0.86, h * 0.30), Vector2(w, h * 0.18)
	]), Color(0.10, 0.08, 0.15))

	# Azaroth Cultist God horned silhouette & glowing eyes
	var bx: float = cx
	var by: float = h * 0.62
	var bs: float = minf(w, h) * 0.18
	draw_colored_polygon(PackedVector2Array([
		Vector2(bx - bs * 0.9, h), Vector2(bx - bs * 0.55, by - bs * 0.5),
		Vector2(bx, by - bs * 1.15), Vector2(bx + bs * 0.55, by - bs * 0.5),
		Vector2(bx + bs * 0.9, h)
	]), Color(0.04, 0.02, 0.08, 0.96))
	# Curved ritual crown horns
	draw_line(Vector2(bx - bs * 0.28, by - bs * 0.85), Vector2(bx - bs * 0.68, by - bs * 1.55), Color(0.85, 0.45, 1.0, 0.9), 2.5)
	draw_line(Vector2(bx + bs * 0.28, by - bs * 0.85), Vector2(bx + bs * 0.68, by - bs * 1.55), Color(0.85, 0.45, 1.0, 0.9), 2.5)
	draw_circle(Vector2(bx - bs * 0.16, by - bs * 0.62), maxf(1.8, bs * 0.09), Color(0.45, 0.96, 1.0, 1.0))
	draw_circle(Vector2(bx + bs * 0.16, by - bs * 0.62), maxf(1.8, bs * 0.09), Color(0.45, 0.96, 1.0, 1.0))

	# Warm torch sconces on left & right pillars + floating arcane motes
	for tx in [w * 0.19, w * 0.83]:
		draw_circle(Vector2(tx, h * 0.58), minf(w, h) * (0.09 + pulse * 0.02), Color(1.0, 0.56, 0.18, 0.35))
		draw_circle(Vector2(tx, h * 0.58), maxf(2.0, minf(w, h) * 0.03), Color(1.0, 0.88, 0.48, 0.95))
	for mi in range(8):
		var mx: float = fposmod(w * (0.24 + float(mi) * 0.085) + sin(_anim_t + float(mi)) * 4.0, w)
		var my: float = fposmod(h * (0.85 - float(mi) * 0.09) - _anim_t * 8.0, h * 0.82) + h * 0.08
		draw_circle(Vector2(mx, my), 1.6, Color(0.68, 0.94, 1.0, 0.72))


func _draw_frostpeak(w: float, h: float, pulse: float) -> void:
	_draw_sky_grad(w, h, Color(0.04, 0.10, 0.22), Color(0.10, 0.28, 0.46), Color(0.22, 0.46, 0.62))
	# Aurora borealis ribbons in upper sky
	for ai in range(3):
		var ay: float = h * (0.16 + float(ai) * 0.07)
		var pts: PackedVector2Array = PackedVector2Array()
		for xi in range(9):
			var u: float = float(xi) / 8.0
			pts.append(Vector2(u * w, ay + sin(u * 5.0 + float(ai) + _anim_t * 1.4) * h * 0.05))
		draw_polyline(pts, Color(0.36, 0.98, 0.88, 0.26 + pulse * 0.12), 5.0 if is_banner else 2.5)

	# Distant & foreground jagged glacial mountain spires
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, h), Vector2(0, h * 0.56), Vector2(w * 0.18, h * 0.22), Vector2(w * 0.34, h * 0.50),
		Vector2(w * 0.56, h * 0.14), Vector2(w * 0.74, h * 0.46), Vector2(w * 0.90, h * 0.20), Vector2(w, h * 0.44), Vector2(w, h)
	]), Color(0.12, 0.26, 0.42, 0.95))
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, h), Vector2(0, h * 0.64), Vector2(w * 0.24, h * 0.46), Vector2(w * 0.46, h * 0.72),
		Vector2(w * 0.70, h * 0.38), Vector2(w * 0.88, h * 0.62), Vector2(w, h * 0.54), Vector2(w, h)
	]), Color(0.07, 0.16, 0.28, 0.98))

	# Glacius crystal ice crown & glowing frost aura
	var cx: float = w * (0.66 if is_banner else 0.54)
	var cy: float = h * 0.54
	var s: float = minf(w, h) * 0.22
	draw_circle(Vector2(cx, cy), s * (1.25 + pulse * 0.14), Color(0.45, 0.94, 1.0, 0.24))
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx, cy - s * 1.15), Vector2(cx + s * 0.32, cy - s * 0.15),
		Vector2(cx, cy + s * 0.65), Vector2(cx - s * 0.32, cy - s * 0.15)
	]), Color(0.72, 0.97, 1.0, 0.92))
	for side in [-1.0, 1.0]:
		draw_colored_polygon(PackedVector2Array([
			Vector2(cx + side * s * 0.26, cy + s * 0.25),
			Vector2(cx + side * s * 0.78, cy - s * 0.72),
			Vector2(cx + side * s * 0.52, cy + s * 0.42)
		]), Color(0.48, 0.88, 1.0, 0.84))
	# Drifting snowflakes
	for si in range(10):
		var sx: float = fposmod(w * (0.08 + float(si) * 0.095) + _anim_t * 10.0, w)
		var sy: float = fposmod(h * (0.12 + float(si) * 0.11) + _anim_t * 14.0, h)
		draw_circle(Vector2(sx, sy), 1.7, Color(0.92, 0.98, 1.0, 0.78))


func _draw_obsidian_crucible(w: float, h: float, pulse: float) -> void:
	_draw_sky_grad(w, h, Color(0.10, 0.03, 0.03), Color(0.32, 0.09, 0.04), Color(0.68, 0.22, 0.05))
	# Glowing molten magma horizon & lava pool
	draw_rect(Rect2(0.0, h * 0.74, w, h * 0.26), Color(0.95, 0.38, 0.08, 0.85))
	draw_rect(Rect2(0.0, h * 0.80, w, h * 0.20), Color(1.0, 0.66, 0.16, 0.70 + pulse * 0.18))

	# Volcanic basalt columns & jagged crucible caldera silhouette
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, h), Vector2(0, h * 0.22), Vector2(w * 0.18, h * 0.32), Vector2(w * 0.24, h * 0.78),
		Vector2(w * 0.76, h * 0.78), Vector2(w * 0.82, h * 0.28), Vector2(w, h * 0.18), Vector2(w, h)
	]), Color(0.08, 0.05, 0.06, 0.98))

	# Ignis Forge Titan molten furnace silhouette & flaming hammer
	var cx: float = w * (0.64 if is_banner else 0.52)
	var cy: float = h * 0.54
	var s: float = minf(w, h) * 0.22
	draw_circle(Vector2(cx, cy), s * (1.30 + pulse * 0.18), Color(1.0, 0.42, 0.08, 0.28))
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - s * 0.95, h * 0.86), Vector2(cx - s * 0.82, cy - s * 0.38),
		Vector2(cx - s * 0.35, cy - s * 0.92), Vector2(cx + s * 0.35, cy - s * 0.92),
		Vector2(cx + s * 0.82, cy - s * 0.38), Vector2(cx + s * 0.95, h * 0.86)
	]), Color(0.11, 0.06, 0.06, 0.98))
	# Glowing furnace core & fiery visor eyes
	draw_circle(Vector2(cx, cy + s * 0.04), s * (0.28 + pulse * 0.05), Color(1.0, 0.68, 0.16, 0.96))
	draw_rect(Rect2(cx - s * 0.22, cy - s * 0.64, s * 0.44, maxf(2.5, s * 0.11)), Color(1.0, 0.88, 0.32, 1.0))

	# Rising glowing forge embers
	for ei in range(12):
		var ex: float = fposmod(w * (0.12 + float(ei) * 0.075) + sin(_anim_t * 2.0 + float(ei)) * 5.0, w)
		var ey: float = fposmod(h * (0.92 - float(ei) * 0.08) - _anim_t * 18.0, h * 0.86) + h * 0.06
		draw_circle(Vector2(ex, ey), 1.8, Color(1.0, 0.72, 0.20, 0.88))


func _draw_verdant_labyrinth(w: float, h: float, pulse: float) -> void:
	_draw_sky_grad(w, h, Color(0.03, 0.12, 0.08), Color(0.08, 0.26, 0.14), Color(0.05, 0.16, 0.09))
	# Emerald sunbeams slanting through overgrown canopy
	for bi in range(3):
		var bx: float = w * (0.28 + float(bi) * 0.24)
		draw_colored_polygon(PackedVector2Array([
			Vector2(bx, 0), Vector2(bx + w * 0.09, 0),
			Vector2(bx - w * 0.06, h), Vector2(bx - w * 0.16, h)
		]), Color(0.42, 1.0, 0.56, 0.10 + pulse * 0.04))

	# Ancient mossy stone temple archway
	var cx: float = w * (0.64 if is_banner else 0.52)
	var arch_r: float = minf(w, h) * 0.34
	draw_arc(Vector2(cx, h * 0.62), arch_r, PI, TAU, 24, Color(0.18, 0.28, 0.20, 0.96), 9.0 if is_banner else 5.0)
	draw_rect(Rect2(cx - arch_r - 4.0, h * 0.60, 8.0, h * 0.40), Color(0.16, 0.24, 0.18, 0.96))
	draw_rect(Rect2(cx + arch_r - 4.0, h * 0.60, 8.0, h * 0.40), Color(0.16, 0.24, 0.18, 0.96))

	# Sylvaris Briar Archon antlered silhouette & glowing emerald heart
	var s: float = minf(w, h) * 0.19
	var cy: float = h * 0.64
	draw_circle(Vector2(cx, cy - s * 0.2), s * (1.2 + pulse * 0.12), Color(0.28, 0.96, 0.46, 0.24))
	draw_colored_polygon(PackedVector2Array([
		Vector2(cx - s * 0.72, h), Vector2(cx - s * 0.42, cy - s * 0.55),
		Vector2(cx, cy - s * 0.95), Vector2(cx + s * 0.42, cy - s * 0.55), Vector2(cx + s * 0.72, h)
	]), Color(0.05, 0.12, 0.07, 0.98))
	for side in [-1.0, 1.0]:
		draw_line(Vector2(cx + side * s * 0.18, cy - s * 0.85), Vector2(cx + side * s * 0.76, cy - s * 1.55), Color(0.36, 0.96, 0.52, 0.92), 2.4)
		draw_line(Vector2(cx + side * s * 0.48, cy - s * 1.20), Vector2(cx + side * s * 0.84, cy - s * 1.12), Color(0.36, 0.96, 0.52, 0.85), 1.8)
	draw_circle(Vector2(cx, cy - s * 0.22), maxf(2.4, s * 0.16), Color(0.56, 1.0, 0.62, 0.96))

	# Floating glowing forest spores
	for fi in range(10):
		var fx: float = fposmod(w * (0.10 + float(fi) * 0.09) + sin(_anim_t + float(fi)) * 6.0, w)
		var fy: float = fposmod(h * (0.82 - float(fi) * 0.07) - _anim_t * 6.0, h * 0.85) + h * 0.05
		draw_circle(Vector2(fx, fy), 1.8, Color(0.58, 1.0, 0.64, 0.82))


func _draw_proving_grounds(w: float, h: float, pulse: float) -> void:
	_draw_sky_grad(w, h, Color(0.12, 0.08, 0.22), Color(0.24, 0.16, 0.36), Color(0.18, 0.14, 0.18))
	# Courtyard battlements & warm arena glow
	var cx: float = w * 0.5
	var cy: float = h * 0.52
	var s: float = minf(w, h) * 0.32
	draw_circle(Vector2(cx, cy), s * (1.2 + pulse * 0.1), Color(0.84, 0.46, 1.0, 0.22))
	# Crossed gilded greatswords behind shield emblem
	for side in [-1.0, 1.0]:
		var p0: Vector2 = Vector2(cx - side * s * 0.85, cy + s * 0.78)
		var p1: Vector2 = Vector2(cx + side * s * 0.85, cy - s * 0.82)
		draw_line(p0, p1, Color(0.86, 0.90, 0.98, 0.92), 3.6 if is_banner else 2.6)
		var g_mid: Vector2 = p0.lerp(p1, 0.24)
		var perp: Vector2 = (p1 - p0).normalized().orthogonal() * s * 0.24
		draw_line(g_mid - perp, g_mid + perp, Color(0.98, 0.80, 0.32, 1.0), 3.2 if is_banner else 2.2)
	# Target rings in center
	draw_circle(Vector2(cx, cy), s * 0.48, Color(0.68, 0.16, 0.22, 0.96))
	draw_circle(Vector2(cx, cy), s * 0.33, Color(0.94, 0.90, 0.82, 0.96))
	draw_circle(Vector2(cx, cy), s * 0.19, Color(0.68, 0.16, 0.22, 0.96))
	draw_circle(Vector2(cx, cy), s * 0.08, Color(1.0, 0.82, 0.28, 1.0))


func _draw_lock_chains(w: float, h: float) -> void:
	var chain_col: Color = Color(0.54, 0.56, 0.64, 0.75)
	draw_line(Vector2(0, 0), Vector2(w, h), chain_col, 3.0 if is_banner else 2.0)
	draw_line(Vector2(w, 0), Vector2(0, h), chain_col, 3.0 if is_banner else 2.0)
	var cx: float = w * 0.5
	var cy: float = h * 0.5
	var ls: float = 16.0 if is_banner else 10.0
	draw_arc(Vector2(cx, cy - ls * 0.6), ls * 0.55, PI, TAU, 16, Color(0.76, 0.78, 0.84, 0.95), 2.5)
	draw_rect(Rect2(cx - ls * 0.72, cy - ls * 0.55, ls * 1.44, ls * 1.25), Color(0.18, 0.19, 0.24, 0.96))
	draw_rect(Rect2(cx - ls * 0.72, cy - ls * 0.55, ls * 1.44, ls * 1.25), Color(0.84, 0.72, 0.42, 0.95), false, 1.8)
	draw_circle(Vector2(cx, cy + ls * 0.05), maxf(2.0, ls * 0.18), Color(0.96, 0.82, 0.40, 0.95))


func _draw_gilded_corners(w: float, h: float, col: Color) -> void:
	var L: float = 16.0 if is_banner else 8.0
	var pad: float = 4.0
	var thick: float = 2.2 if is_banner else 1.4
	# Top-left
	draw_line(Vector2(pad, pad), Vector2(pad + L, pad), col, thick)
	draw_line(Vector2(pad, pad), Vector2(pad, pad + L), col, thick)
	# Top-right
	draw_line(Vector2(w - pad, pad), Vector2(w - pad - L, pad), col, thick)
	draw_line(Vector2(w - pad, pad), Vector2(w - pad, pad + L), col, thick)
	# Bottom-left
	draw_line(Vector2(pad, h - pad), Vector2(pad + L, h - pad), col, thick)
	draw_line(Vector2(pad, h - pad), Vector2(pad, h - pad - L), col, thick)
	# Bottom-right
	draw_line(Vector2(w - pad, h - pad), Vector2(w - pad - L, h - pad), col, thick)
	draw_line(Vector2(w - pad, h - pad), Vector2(w - pad, h - pad - L), col, thick)
