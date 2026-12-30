class_name ResourceBarFlair
extends Control
## Custom-drawn dark-fantasy resource bar with emblem cap, smooth trailing
## ghost/drain bar, animated liquid shimmer, glowing leading edge, tick notches,
## and state-reactive pulse effects (low HP heartbeat, flash alert, channeling).

var bar_kind: String = "hp" # "hp", "mana", "stamina"
var fill_color_top: Color = Color(0.95, 0.24, 0.28, 1.0)
var fill_color_bot: Color = Color(0.62, 0.08, 0.14, 1.0)
var ghost_color: Color = Color(1.0, 0.84, 0.42, 0.85)
var border_color: Color = Color(0.90, 0.68, 0.28, 0.85)
var bg_color: Color = Color(0.06, 0.055, 0.10, 0.94)
var glow_color: Color = Color(1.0, 0.36, 0.36, 1.0)

var _ratio: float = 1.0
var _display_ratio: float = 1.0
var _ghost_ratio: float = 1.0
var _ghost_hold: float = 0.0
var _gain_flash: float = 0.0
var _alert_flash: bool = false
var _accent_active: bool = false
var _accent_override: Color = Color(1.0, 0.85, 0.35, 1.0)
var _time: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_time = randf() * TAU


func configure(kind: String) -> void:
	bar_kind = kind
	match kind:
		"hp":
			fill_color_top = Color(0.96, 0.26, 0.30, 1.0)
			fill_color_bot = Color(0.58, 0.07, 0.13, 1.0)
			ghost_color = Color(1.0, 0.82, 0.36, 0.90)
			border_color = Color(0.92, 0.72, 0.30, 0.88)
			bg_color = Color(0.09, 0.045, 0.07, 0.95)
			glow_color = Color(1.0, 0.35, 0.34, 1.0)
		"mana":
			fill_color_top = Color(0.30, 0.68, 1.0, 1.0)
			fill_color_bot = Color(0.14, 0.30, 0.82, 1.0)
			ghost_color = Color(0.76, 0.62, 1.0, 0.85)
			border_color = Color(0.46, 0.74, 1.0, 0.82)
			bg_color = Color(0.05, 0.065, 0.14, 0.95)
			glow_color = Color(0.42, 0.82, 1.0, 1.0)
		"stamina":
			fill_color_top = Color(0.28, 0.92, 0.66, 1.0)
			fill_color_bot = Color(0.10, 0.54, 0.38, 1.0)
			ghost_color = Color(1.0, 0.86, 0.42, 0.84)
			border_color = Color(0.38, 0.84, 0.62, 0.80)
			bg_color = Color(0.05, 0.10, 0.095, 0.95)
			glow_color = Color(0.36, 1.0, 0.74, 1.0)
	queue_redraw()


func set_ratio(new_ratio: float, instant: bool = false) -> void:
	var clamped: float = clampf(new_ratio, 0.0, 1.0)
	if instant:
		_ratio = clamped
		_display_ratio = clamped
		_ghost_ratio = clamped
		_ghost_hold = 0.0
		queue_redraw()
		return
	if clamped < _ratio - 0.008:
		_ghost_hold = 0.24
	elif clamped > _ratio + 0.025:
		_gain_flash = 1.0
	_ratio = clamped
	if _ghost_ratio < _ratio:
		_ghost_ratio = _ratio


func set_state(alert_flash: bool, accent_active: bool = false, accent_col: Color = Color(1.0, 0.85, 0.35, 1.0)) -> void:
	_alert_flash = alert_flash
	_accent_active = accent_active
	_accent_override = accent_col


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_display_ratio = lerpf(_display_ratio, _ratio, clampf(delta * 16.0, 0.0, 1.0))
	if _ghost_hold > 0.0:
		_ghost_hold = maxf(0.0, _ghost_hold - delta)
	elif _ghost_ratio > _display_ratio:
		_ghost_ratio = maxf(_display_ratio, _ghost_ratio - delta * 0.52)
	if _gain_flash > 0.0:
		_gain_flash = maxf(0.0, _gain_flash - delta * 2.6)
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 24.0 or h < 8.0:
		return

	var cap_w: float = h + 4.0
	var bar_x: float = cap_w - 2.0
	var bar_w: float = maxf(8.0, w - bar_x)
	var bar_rect: Rect2 = Rect2(bar_x, 1.0, bar_w, h - 2.0)

	var low_hp_pulse: float = 0.0
	if bar_kind == "hp" and _ratio > 0.0 and _ratio <= 0.28:
		low_hp_pulse = 0.5 + 0.5 * sin(_time * 8.5)

	var active_top: Color = fill_color_top
	var active_bot: Color = fill_color_bot
	var active_border: Color = border_color
	var active_glow: Color = glow_color

	if _alert_flash:
		var flash_t: float = 0.55 + 0.45 * sin(_time * 24.0)
		active_border = active_border.lerp(Color(1.0, 0.30, 0.28, 1.0), flash_t)
		active_glow = Color(1.0, 0.32, 0.28, 1.0)
	elif _accent_active:
		active_top = active_top.lerp(_accent_override, 0.45)
		active_border = active_border.lerp(_accent_override, 0.65)
		active_glow = _accent_override
	elif low_hp_pulse > 0.0:
		active_top = active_top.lerp(Color(1.0, 0.46, 0.36, 1.0), low_hp_pulse * 0.45)
		active_border = active_border.lerp(Color(1.0, 0.25, 0.22, 1.0), low_hp_pulse * 0.75)

	if _gain_flash > 0.0:
		active_top = active_top.lerp(Color.WHITE, _gain_flash * 0.38)
		active_border = active_border.lerp(Color(1.0, 0.96, 0.72, 1.0), _gain_flash * 0.65)

	# 1. Outer ambient glow when low HP, flashing, or channeling
	if low_hp_pulse > 0.0 or _alert_flash or _accent_active or _gain_flash > 0.0:
		var aura_a: float = maxf(low_hp_pulse * 0.28, 0.26 if (_alert_flash or _accent_active) else _gain_flash * 0.32)
		draw_rect(Rect2(bar_x - 2.0, -1.0, bar_w + 4.0, h + 2.0), Color(active_glow.r, active_glow.g, active_glow.b, aura_a), true)

	# 2. Recessed obsidian trough background
	draw_rect(bar_rect, bg_color, true)
	draw_rect(Rect2(bar_x + 1.0, 2.0, bar_w - 2.0, (h - 4.0) * 0.42), Color(0.0, 0.0, 0.0, 0.35), true)

	var inner_x: float = bar_x + 2.0
	var inner_y: float = 3.0
	var inner_w: float = maxf(0.0, bar_w - 4.0)
	var inner_h: float = maxf(2.0, h - 6.0)

	# 3. Trailing ghost / damage / spend bar
	if _ghost_ratio > _display_ratio + 0.004:
		var gw: float = inner_w * _ghost_ratio
		draw_rect(Rect2(inner_x, inner_y, gw, inner_h), ghost_color, true)

	# 4. Main multi-layer liquid fill
	var fill_w: float = inner_w * clampf(_display_ratio, 0.0, 1.0)
	if fill_w > 0.5:
		# Base lower tone
		draw_rect(Rect2(inner_x, inner_y, fill_w, inner_h), active_bot, true)
		# Brighter upper body
		draw_rect(Rect2(inner_x, inner_y, fill_w, inner_h * 0.62), active_top, true)
		# Glossy glass highlight along top edge
		draw_rect(Rect2(inner_x, inner_y, fill_w, maxf(2.0, inner_h * 0.24)), Color(1.0, 1.0, 1.0, 0.26), true)
		# Subtle bottom depth rim
		draw_rect(Rect2(inner_x, inner_y + inner_h - 2.0, fill_w, 2.0), Color(0.0, 0.0, 0.0, 0.28), true)

		# Animated traveling shimmer wave across filled region
		var sweep_phase: float = fmod(_time * 0.42, 1.65)
		var sweep_x: float = inner_x + (sweep_phase - 0.25) * inner_w
		var sweep_w: float = 34.0
		var sx0: float = clampf(sweep_x, inner_x, inner_x + fill_w)
		var sx1: float = clampf(sweep_x + sweep_w, inner_x, inner_x + fill_w)
		if sx1 - sx0 > 1.0:
			draw_rect(Rect2(sx0, inner_y, sx1 - sx0, inner_h), Color(1.0, 1.0, 1.0, 0.14), true)

		# Glowing leading-edge energy meniscus
		if _display_ratio < 0.995:
			var edge_x: float = inner_x + fill_w - 2.0
			draw_rect(Rect2(maxf(inner_x, edge_x), inner_y, 2.5, inner_h), active_glow.lerp(Color.WHITE, 0.62), true)

	# 5. Subtle etched 25% tick notches
	for i in range(1, 4):
		var tx: float = inner_x + inner_w * (float(i) * 0.25)
		draw_line(Vector2(tx, inner_y), Vector2(tx, inner_y + inner_h * 0.34), Color(0.0, 0.0, 0.0, 0.38), 1.0)
		draw_line(Vector2(tx, inner_y + inner_h * 0.66), Vector2(tx, inner_y + inner_h), Color(0.0, 0.0, 0.0, 0.38), 1.0)

	# 6. Metallic frame border + end accent rivets
	draw_rect(bar_rect, active_border, false, 1.6)
	draw_line(Vector2(bar_x + 2.0, 2.0), Vector2(bar_x + bar_w - 2.0, 2.0), Color(1.0, 0.96, 0.85, 0.20), 1.0)
	draw_circle(Vector2(bar_x + bar_w - 3.5, h * 0.5), 1.6, active_border.lerp(Color.WHITE, 0.35))

	# 7. Left ornate medallion cap with mini resource emblem
	var c: Vector2 = Vector2(h * 0.5 + 1.0, h * 0.5)
	var r: float = h * 0.48
	draw_circle(c, r + 1.2, Color(active_glow.r, active_glow.g, active_glow.b, 0.22 + low_hp_pulse * 0.22))
	draw_circle(c, r, Color(0.08, 0.075, 0.14, 0.98))
	draw_arc(c, r, 0.0, TAU, 24, active_border.lerp(Color.WHITE, 0.18), 1.7, true)

	var icon_col: Color = active_top.lerp(Color.WHITE, 0.38)
	match bar_kind:
		"hp":
			# Crisp mini heart / cross emblem
			var hs: float = r * 0.50
			draw_circle(c + Vector2(-hs * 0.42, -hs * 0.18), hs * 0.48, icon_col)
			draw_circle(c + Vector2(hs * 0.42, -hs * 0.18), hs * 0.48, icon_col)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(-hs * 0.88, -hs * 0.04),
				c + Vector2(hs * 0.88, -hs * 0.04),
				c + Vector2(0.0, hs * 0.92),
			]), icon_col)
		"mana":
			# Faceted arcane crystal diamond
			var ds: float = r * 0.62
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0.0, -ds),
				c + Vector2(ds * 0.62, 0.0),
				c + Vector2(0.0, ds),
				c + Vector2(-ds * 0.62, 0.0),
			]), icon_col)
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(0.0, -ds * 0.45),
				c + Vector2(ds * 0.26, 0.0),
				c + Vector2(0.0, ds * 0.45),
				c + Vector2(-ds * 0.26, 0.0),
			]), Color.WHITE)
		"stamina":
			# Crisp lightning / dash chevron bolt
			var bs: float = r * 0.62
			draw_colored_polygon(PackedVector2Array([
				c + Vector2(bs * 0.18, -bs),
				c + Vector2(-bs * 0.52, bs * 0.06),
				c + Vector2(bs * 0.02, bs * 0.06),
				c + Vector2(-bs * 0.22, bs),
				c + Vector2(bs * 0.54, -bs * 0.08),
				c + Vector2(-bs * 0.02, -bs * 0.08),
			]), icon_col)
