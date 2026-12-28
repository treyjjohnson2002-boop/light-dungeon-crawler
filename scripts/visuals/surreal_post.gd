class_name SurrealPost
extends CanvasLayer
## Full-screen dreamlike post-process: wavering warp, chromatic fringing,
## shifting dreamy color grade and vignette. Sits behind the HUD (layer -1).

const SHADER_CODE := """
shader_type canvas_item;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear;
uniform float warp = 0.0035;
uniform float aberration = 0.0022;
uniform float dream_mix = 0.22;

void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME;
	uv.x += sin(uv.y * 14.0 + t * 0.9) * warp;
	uv.y += cos(uv.x * 11.0 + t * 0.7) * warp;
	vec2 dir = (uv - vec2(0.5)) * aberration * 2.0;
	vec3 col;
	col.r = texture(screen_tex, uv + dir).r;
	col.g = texture(screen_tex, uv).g;
	col.b = texture(screen_tex, uv - dir).b;
	float lum = dot(col, vec3(0.299, 0.587, 0.114));
	// Dali-esque palette: shadows push to violet, highlights to molten gold/peach
	vec3 shadow_tint = vec3(0.30, 0.12, 0.55);
	vec3 high_tint = vec3(1.0, 0.72, 0.42);
	vec3 grade = mix(shadow_tint, high_tint, smoothstep(0.05, 0.85, lum));
	float drift = 0.5 + 0.5 * sin(t * 0.25);
	col = mix(col, col * grade * 1.7, dream_mix + drift * 0.08);
	col = mix(vec3(lum), col, 1.25);
	float v = smoothstep(0.95, 0.30, distance(SCREEN_UV, vec2(0.5)));
	col *= mix(0.62, 1.0, v);
	COLOR = vec4(col, 1.0);
}
"""


func _ready() -> void:
	layer = -1
	process_mode = Node.PROCESS_MODE_ALWAYS
	var rect: ColorRect = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh: Shader = Shader.new()
	sh.code = SHADER_CODE
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = sh
	rect.material = mat
	add_child(rect)
