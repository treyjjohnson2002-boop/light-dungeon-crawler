shader_type spatial;
render_mode cull_back, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D roughness_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D height_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float use_orm = 0.0;
uniform float use_height_tex = 0.0;
uniform float wetness = 0.22;
uniform vec4 albedo_color : source_color = vec4(0.35, 0.34, 0.4, 1.0);
uniform float uv_scale = 0.48;
uniform float normal_strength = 1.45;
uniform float parallax_depth = 0.042;
uniform float metallic_val = 0.0;

uniform vec3 cutout_cam_pos = vec3(0.0, 10.0, 17.0);
uniform vec3 cutout_player_pos = vec3(0.0, 1.0, 9.0);
uniform float cutout_radius = 2.45;
uniform float cutout_feather = 1.05;
uniform float cutout_enabled = 1.0;
uniform float cam_near_fade = 2.8;
uniform float self_illumination = 0.0;
uniform float ceiling_prop = 0.0;

varying vec3 v_world_pos;
varying vec3 v_world_normal;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 wn_raw = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	v_world_normal = wn_raw / max(length(wn_raw), 0.0001);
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

vec2 parallax_offset(vec2 base_uv, vec2 view_tan, float view_n, float depth) {
	if (depth <= 0.0005) {
		return base_uv;
	}
	float denom = max(abs(view_n), 0.38);
	vec2 dir = (view_tan / denom) * depth;
	if (use_height_tex > 0.5) {
		// 4-step Steep Parallax Occlusion Mapping for PC Forward+ stone masonry depth
		float num_layers = 4.0;
		float layer_depth = 1.0 / num_layers;
		vec2 delta_uv = dir / num_layers;
		vec2 cur_uv = base_uv;
		float cur_layer = 0.0;
		float h = texture(height_tex, cur_uv).r;
		for (int i = 0; i < 4; i++) {
			if (cur_layer < (1.0 - h)) {
				cur_uv -= delta_uv;
				h = texture(height_tex, cur_uv).r;
				cur_layer += layer_depth;
			}
		}
		return cur_uv;
	}
	float h1 = texture(normal_tex, base_uv).a;
	return base_uv + dir * (h1 - 0.45);
}

void fragment() {
	vec3 cam_world = INV_VIEW_MATRIX[3].xyz;
	float rim_glow = 0.0;
	if (cutout_enabled > 0.5) {
		float bayer = bayer4x4(FRAGCOORD.xy);

		if (ceiling_prop > 0.5) {
			// Fade overhead ceilings & ceiling props on the camera's side of the player in 3rd-person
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

		// Ensure fragments are strictly on the camera's side of the player in XZ so walls
		// right south of the player open cleanly without clipping north walls behind the player
		vec2 horiz_seg = vec2(seg.x, seg.z);
		float horiz_len = length(horiz_seg);
		vec2 horiz_dir = horiz_seg / max(horiz_len, 0.001);
		float player_front = dot(cutout_player_pos.xz - v_world_pos.xz, horiz_dir);

		// Open a clear see-through window all the way from the camera lens to the player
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
				rim_glow = (1.0 - fade) * 0.45;
			}
		}
	} else {
		// First-person lens-clip guard using live GPU camera position (zero uniform lag):
		// player capsule radius is 0.40m, so anything within 0.42m of the eye is non-colliding
		// decor/arch/gate geometry intruding into the FP camera lens.
		if (length(v_world_pos - cam_world) < 0.42) {
			discard;
		}
	}

	// Triplanar stone sampling with 3D parallax relief (100% NaN-safe on iOS Safari Metal WebGL2)
	vec3 wn = v_world_normal / max(length(v_world_normal), 0.0001);
	vec3 aw = abs(wn);
	vec3 aw2 = aw * aw;
	vec3 blend = aw2 * aw2;
	blend /= max(blend.x + blend.y + blend.z, 0.0001);

	vec3 to_cam = cam_world - v_world_pos;
	vec3 view_w = to_cam / max(length(to_cam), 0.0001);
	// Enable Deep Steep Parallax when dedicated height_tex is bound (PC Ultra), otherwise legacy alpha height
	float p_enable = max(use_height_tex, 1.0 - use_orm);
	float p_depth = parallax_depth * (1.0 - ceiling_prop * 0.65) * p_enable;

	vec3 tex_alb = vec3(0.0);
	vec3 tex_orm = vec3(0.0);
	float h_tri = 0.0;
	vec3 accum_wn = vec3(0.0);

	if (blend.x > 0.02) {
		vec2 uv_x = parallax_offset(v_world_pos.zy * uv_scale, view_w.zy, wn.x, p_depth);
		tex_alb += texture(albedo_tex, uv_x).rgb * blend.x;
		tex_orm += texture(roughness_tex, uv_x).rgb * blend.x;
		vec4 nx_s = texture(normal_tex, uv_x);
		h_tri += (use_height_tex > 0.5 ? texture(height_tex, uv_x).r : nx_s.a) * blend.x;
		vec3 nx = (nx_s.rgb * 2.0 - 1.0) * vec3(normal_strength, normal_strength, 1.0);
		vec3 vx = vec3(wn.x, nx.y, nx.x);
		accum_wn += (vx / max(length(vx), 0.0001)) * blend.x;
	}
	if (blend.y > 0.02) {
		vec2 uv_y = parallax_offset(v_world_pos.xz * uv_scale, view_w.xz, wn.y, p_depth * 0.55);
		tex_alb += texture(albedo_tex, uv_y).rgb * blend.y;
		tex_orm += texture(roughness_tex, uv_y).rgb * blend.y;
		vec4 ny_s = texture(normal_tex, uv_y);
		h_tri += (use_height_tex > 0.5 ? texture(height_tex, uv_y).r : ny_s.a) * blend.y;
		vec3 ny = (ny_s.rgb * 2.0 - 1.0) * vec3(normal_strength, normal_strength, 1.0);
		vec3 vy = vec3(ny.x, wn.y, ny.y);
		accum_wn += (vy / max(length(vy), 0.0001)) * blend.y;
	}
	if (blend.z > 0.02) {
		vec2 uv_z = parallax_offset(v_world_pos.xy * uv_scale, view_w.xy, wn.z, p_depth);
		tex_alb += texture(albedo_tex, uv_z).rgb * blend.z;
		tex_orm += texture(roughness_tex, uv_z).rgb * blend.z;
		vec4 nz_s = texture(normal_tex, uv_z);
		h_tri += (use_height_tex > 0.5 ? texture(height_tex, uv_z).r : nz_s.a) * blend.z;
		vec3 nz = (nz_s.rgb * 2.0 - 1.0) * vec3(normal_strength, normal_strength, 1.0);
		vec3 vz = vec3(nz.x, nz.y, wn.z);
		accum_wn += (vz / max(length(vz), 0.0001)) * blend.z;
	}

	vec3 final_wn = accum_wn / max(length(accum_wn), 0.0001);

	// Physically-based realistic stonework with packed ORM (R=AO, G=Roughness, B=Metallic)
	// + subtle dungeon base moisture/dampness near the floor & stone mortar crevices
	float ao_val = mix(mix(0.70, 1.0, smoothstep(0.10, 0.58, h_tri)), mix(0.58, 1.0, tex_orm.r), use_orm);
	float damp_band = smoothstep(1.6, 0.05, v_world_pos.y) * smoothstep(0.62, 0.22, h_tri) * wetness;
	float base_rough = mix(clamp(tex_orm.r * 0.88, 0.50, 0.92), clamp(tex_orm.g, 0.56, 0.94), use_orm);
	float rough_val = clamp(mix(base_rough, 0.22, damp_band), 0.18, 0.95);
	float metal_val = mix(metallic_val, max(metallic_val, tex_orm.b), use_orm);

	vec3 damp_darken = mix(vec3(1.0), vec3(0.76, 0.78, 0.82), damp_band);
	vec3 final_albedo = clamp(tex_alb * albedo_color.rgb * damp_darken * mix(1.0, ao_val, 0.52), vec3(0.0), vec3(2.2));
	ALBEDO = final_albedo;
	AO = ao_val;
	AO_LIGHT_AFFECT = 0.72;
	ROUGHNESS = rough_val;
	METALLIC = metal_val;
	SPECULAR = mix(0.46, 0.68, damp_band);
	vec3 view_n = (VIEW_MATRIX * vec4(final_wn, 0.0)).xyz;
	NORMAL = view_n / max(length(view_n), 0.0001);
	vec3 emit_col = final_albedo * self_illumination;
	if (rim_glow > 0.01) {
		emit_col += vec3(0.35, 0.72, 1.0) * rim_glow;
	}
	EMISSION = clamp(emit_col, vec3(0.0), vec3(2.5));
}
