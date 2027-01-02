shader_type spatial;
render_mode cull_front, unshaded, depth_draw_opaque;

// Dungeon Defenders-style bold comic ink outline (inverted-hull pass).
// WebGL2 / GL Compatibility safe: zero NaN vectors, distance-clamped thickness.
uniform vec4 outline_color : source_color = vec4(0.055, 0.035, 0.11, 1.0);
uniform float outline_width = 0.016;
uniform float distance_scale = 0.0022;
uniform float max_extra_width = 0.028;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cam_pos = INV_VIEW_MATRIX[3].xyz;
	float cam_dist = length(world_pos - cam_pos);
	float w = outline_width + clamp(cam_dist * distance_scale, 0.0, max_extra_width);

	float n_len = length(NORMAL);
	vec3 dir = n_len > 0.0001 ? (NORMAL / n_len) : vec3(0.0, 1.0, 0.0);
	float v_len = length(VERTEX);
	if (v_len > 0.0001) {
		vec3 rad = VERTEX / v_len;
		vec3 blended = mix(dir, rad, 0.16);
		float b_len = length(blended);
		if (b_len > 0.0001) {
			dir = blended / b_len;
		}
	}
	VERTEX += dir * w;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
