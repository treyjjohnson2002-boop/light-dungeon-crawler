shader_type spatial;
render_mode cull_back, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

uniform vec4 albedo_color : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform float metallic_val = 0.0;
uniform float roughness_val = 0.8;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;

uniform vec3 cutout_cam_pos = vec3(0.0, 10.0, 17.0);
uniform vec3 cutout_player_pos = vec3(0.0, 1.0, 9.0);
uniform float cutout_radius = 2.45;
uniform float cutout_feather = 1.05;
uniform float cutout_enabled = 1.0;
uniform float cam_near_fade = 2.8;
uniform float ceiling_prop = 0.0;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float bayer4x4(vec2 p) {
	int x = int(mod(p.x, 4.0));
	int y = int(mod(p.y, 4.0));
	int idx = y * 4 + x;
	if (idx == 0) return 0.0 / 16.0;
	if (idx == 1) return 8.0 / 16.0;
	if (idx == 2) return 2.0 / 16.0;
	if (idx == 3) return 10.0 / 16.0;
	if (idx == 4) return 12.0 / 16.0;
	if (idx == 5) return 4.0 / 16.0;
	if (idx == 6) return 14.0 / 16.0;
	if (idx == 7) return 6.0 / 16.0;
	if (idx == 8) return 3.0 / 16.0;
	if (idx == 9) return 11.0 / 16.0;
	if (idx == 10) return 1.0 / 16.0;
	if (idx == 11) return 9.0 / 16.0;
	if (idx == 12) return 15.0 / 16.0;
	if (idx == 13) return 7.0 / 16.0;
	if (idx == 14) return 13.0 / 16.0;
	return 5.0 / 16.0;
}

void fragment() {
	float bayer = bayer4x4(FRAGCOORD.xy);
	if (albedo_color.a < 0.99 && albedo_color.a <= bayer) {
		discard;
	}

	float rim_glow = 0.0;
	if (cutout_enabled > 0.5) {
		if (ceiling_prop > 0.5) {
			// Fade overhead ceiling props on the camera's side of the player in 3rd-person
			float z_margin = (cutout_player_pos.z - 1.5) - v_world_pos.z;
			if (z_margin < 0.0) {
				discard;
			}
			if (z_margin < 3.6) {
				float cf = clamp(z_margin / 3.6, 0.0, 1.0);
				if (cf <= bayer) {
					discard;
				}
			}
		}

		if (cam_near_fade > 0.01) {
			float cam_dist = length(v_world_pos - cutout_cam_pos);
			if (cam_dist < cam_near_fade) {
				float nf = clamp((cam_dist - cam_near_fade * 0.55) / max(cam_near_fade * 0.45, 0.01), 0.0, 1.0);
				if (nf <= 0.001 || nf <= bayer) {
					discard;
				}
			}
		}

		vec3 seg = cutout_player_pos - cutout_cam_pos;
		float seg_len = length(seg);
		vec3 ray_dir = seg / max(seg_len, 0.001);
		vec3 to_frag = v_world_pos - cutout_cam_pos;
		float proj = dot(to_frag, ray_dir);

		vec2 horiz_seg = vec2(seg.x, seg.z);
		float horiz_len = length(horiz_seg);
		vec2 horiz_dir = horiz_seg / max(horiz_len, 0.001);
		float player_front = dot(cutout_player_pos.xz - v_world_pos.xz, horiz_dir);

		if (proj > -0.25 && proj < seg_len + 0.5 && player_front > 0.12) {
			vec3 closest = cutout_cam_pos + ray_dir * clamp(proj, 0.0, seg_len);
			vec3 diff = v_world_pos - closest;
			float perp_dist = length(vec3(diff.x * 0.85, diff.y, diff.z));
			if (perp_dist < cutout_radius) {
				discard;
			}
			float outer = cutout_radius + cutout_feather;
			if (perp_dist < outer) {
				float fade = (perp_dist - cutout_radius) / max(cutout_feather, 0.001);
				if (fade <= bayer) {
					discard;
				}
				rim_glow = (1.0 - fade) * 0.35;
			}
		}
	} else {
		vec3 cam_world = INV_VIEW_MATRIX[3].xyz;
		if (length(v_world_pos - cam_world) < 0.42) {
			discard;
		}
	}

	vec3 raw_alb = clamp(albedo_color.rgb * clamp(COLOR.rgb, vec3(0.0), vec3(2.0)), vec3(0.0), vec3(2.4));
	float lum = dot(raw_alb, vec3(0.2126, 0.7152, 0.0722));
	ALBEDO = clamp(mix(vec3(lum), raw_alb, 0.92), vec3(0.0), vec3(2.4));
	METALLIC = metallic_val;
	ROUGHNESS = clamp(roughness_val, 0.16, 0.95);
	SPECULAR = 0.48;

	vec3 emit_col = emission_color.rgb * emission_energy;
	if (rim_glow > 0.01) {
		emit_col += vec3(0.35, 0.72, 1.0) * rim_glow;
	}
	EMISSION = clamp(emit_col, vec3(0.0), vec3(2.8));
}
