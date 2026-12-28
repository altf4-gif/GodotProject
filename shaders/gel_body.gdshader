shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

// Port of CHAR_GEL_FS from slab.html: cobalt glass-gel body with screen-space
// refraction, procedural eyes, sky dome, aqua caustics, double highlights and
// grazing-angle absorption. Output is linear (Godot converts to sRGB on present).
uniform sampler2D screen_tex : hint_screen_texture, filter_linear, repeat_disable;
uniform int part_type = 0; // 0 = torso, 1 = head, 2 = hand
uniform float refract_strength = 0.028;
uniform float spec_intensity = 1.15;

varying vec3 v_world_pos;
varying vec3 v_world_normal;
varying vec3 v_local_pos;

vec3 srgb(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void vertex() {
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float sd_vertical_capsule(vec2 p, float half_height, float radius) {
	p.y -= clamp(p.y, -half_height, half_height);
	return length(p) - radius;
}

vec3 soft_highlight(vec3 base, vec3 add) {
	return base + (vec3(1.0) - base) * clamp(add, vec3(0.0), vec3(1.0));
}

void fragment() {
	vec3 N = normalize(v_world_normal);
	vec3 cam_pos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 V = normalize(cam_pos - v_world_pos);
	float NdotV = clamp(dot(N, V), 0.0, 1.0);
	vec3 R = reflect(-V, N);

	// 1. Procedural eyes (head only, local front hemisphere +Z).
	vec3 eye_base_color = vec3(0.0);
	float eye_mask = 0.0;
	float pupil_mask = 0.0;
	if (part_type == 1) {
		vec3 lp = normalize(v_local_pos);
		if (lp.z > 0.10) {
			vec2 sp = vec2(atan(lp.x, lp.z), asin(clamp(lp.y, -1.0, 1.0)));
			float aa = max(fwidth(sp.x) + fwidth(sp.y), 0.006);
			vec2 left_eye_p = sp - vec2(-0.35, 0.07);
			vec2 right_eye_p = sp - vec2(0.35, 0.07);
			float d_eye_l = sd_vertical_capsule(left_eye_p, 0.165, 0.188);
			float d_eye_r = sd_vertical_capsule(right_eye_p, 0.165, 0.188);
			float d_eye = min(d_eye_l, d_eye_r);
			eye_mask = 1.0 - smoothstep(-aa, aa, d_eye);
			vec2 left_pupil_p = left_eye_p - vec2(0.0, 0.055);
			vec2 right_pupil_p = right_eye_p - vec2(0.0, 0.055);
			float d_pupil_l = sd_vertical_capsule(left_pupil_p, 0.068, 0.082);
			float d_pupil_r = sd_vertical_capsule(right_pupil_p, 0.068, 0.082);
			float d_pupil = min(d_pupil_l, d_pupil_r);
			pupil_mask = 1.0 - smoothstep(-aa, aa, d_pupil);
			eye_base_color = srgb(vec3(0.000, 0.000, 0.110));
		}
	}

	// 2. Screen-space background refraction.
	vec3 view_n = normalize((VIEW_MATRIX * vec4(N, 0.0)).xyz);
	// Screen UV in Godot has Y down, so the Y component of the refractive offset is flipped.
	vec2 refract_offset = vec2(view_n.x, -view_n.y) * refract_strength * (0.35 + 0.65 * NdotV);
	vec2 refract_uv = clamp(SCREEN_UV - refract_offset, vec2(0.002), vec2(0.998));
	vec3 bg_color = texture(screen_tex, refract_uv).rgb;

	vec3 deep_core = srgb(vec3(0.000, 0.030, 0.360));
	vec3 mid_cobalt = srgb(vec3(0.000, 0.125, 0.540));
	vec3 gel_body = mix(deep_core, mid_cobalt, smoothstep(-0.35, 0.70, N.y));

	float is_hand = (part_type == 2) ? 1.0 : 0.0;
	float is_torso = (part_type == 0) ? 1.0 : 0.0;
	float center_window = pow(NdotV, 1.35);
	float lower_window = 1.0 - smoothstep(-0.75, 0.20, N.y);
	float base_see_through = mix(0.06, 0.24, lower_window) * center_window;
	base_see_through += is_hand * 0.08 * center_window;
	base_see_through += is_torso * 0.06 * lower_window * center_window;

	vec3 tinted_bg = bg_color * vec3(0.62, 0.90, 1.06);
	vec3 col = mix(gel_body, tinted_bg, clamp(base_see_through, 0.0, 0.38));

	// 3. Upper sky dome.
	float upper_dome = smoothstep(0.08, 0.90, R.y);
	vec3 sky_grad = mix(
		srgb(vec3(0.090, 0.300, 0.720)),
		srgb(vec3(0.680, 0.745, 0.965)),
		pow(upper_dome, 0.65)
	);
	float upper_crown = smoothstep(0.50, 0.94, R.y) * smoothstep(0.05, 0.35, NdotV);
	sky_grad = mix(sky_grad, srgb(vec3(0.920, 0.945, 1.000)), upper_crown * 0.85);
	col = mix(col, sky_grad, upper_dome * (0.82 - 0.22 * NdotV));

	// 4. Lower aqua caustics.
	float lower_band = 1.0 - smoothstep(-0.68, -0.02, R.y);
	float pre_rim_dip = 1.0 - 0.32 * smoothstep(0.68, 0.92, 1.0 - NdotV);
	float lower_glow_mask = lower_band * pre_rim_dip;
	vec3 lower_aqua = mix(
		srgb(vec3(0.180, 0.560, 0.760)),
		srgb(vec3(0.765, 0.933, 1.000)),
		pow(lower_band, 1.35)
	);
	lower_aqua = mix(lower_aqua, lower_aqua * 0.75 + tinted_bg * 0.38, 0.32 * center_window);
	float caustic_suppress = 1.0 - eye_mask * 0.75;
	col = mix(col, lower_aqua, lower_glow_mask * 0.78 * caustic_suppress);

	// 5. Eyes.
	if (part_type == 1 && eye_mask > 0.001) {
		vec3 eye_final = mix(eye_base_color, srgb(vec3(0.812, 0.839, 0.902)), pupil_mask);
		eye_final *= mix(0.82, 1.0, smoothstep(0.0, 0.55, NdotV));
		col = mix(col, eye_final, eye_mask * 0.95);
	}

	// 6. Double white highlights.
	vec3 L_top = normalize(vec3(0.30, 0.89, 0.34));
	vec3 H_top = normalize(L_top + V);
	float NdotH_top = max(dot(N, H_top), 0.0);
	float spec_top_sharp = pow(NdotH_top, 190.0) * 1.15;
	float spec_top_sheen = pow(NdotH_top, 24.0) * 0.32;
	vec3 L_bot = normalize(vec3(0.00, -0.995, -0.22));
	vec3 H_bot = normalize(L_bot + V);
	float NdotH_bot = max(dot(N, H_bot), 0.0);
	float spec_bot_sharp = pow(NdotH_bot, 95.0) * 1.25;
	float bottom_rim_band = exp(-pow((N.y + 0.86) / 0.085, 2.0));
	float bottom_rim_line = bottom_rim_band * smoothstep(0.08, 0.22, NdotV) * (1.0 - smoothstep(0.45, 0.72, NdotV));
	vec3 total_spec = vec3(1.0) * (spec_top_sharp + spec_top_sheen + spec_bot_sharp + bottom_rim_line * 0.96) * spec_intensity;
	col = soft_highlight(col, total_spec);

	// 7. Grazing-angle absorption.
	float grazing_absorb = 1.0 - smoothstep(0.05, 0.24, NdotV);
	col = mix(col, srgb(vec3(0.008, 0.016, 0.102)), grazing_absorb);

	ALBEDO = clamp(col, 0.0, 1.0);
}
