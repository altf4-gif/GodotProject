shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// Port of CHAR_RING_VS / CHAR_RING_FS: energy rings around the gel character.
// Mesh UV: x = angle around the main ring, y = angle around the tube.
uniform float time = 0.0;
uniform float ring_radius = 1.06;
uniform vec2 tube_scale = vec2(0.15, 0.032);
uniform float wave_amp = 0.030;
uniform vec4 core_color : source_color = vec4(0.0, 0.85, 1.0, 1.0);
uniform vec4 outer_color : source_color = vec4(0.0, 0.44, 1.0, 1.0);
uniform float intensity = 0.90;
uniform float edge_on_floor = 0.55;

varying vec2 v_ring_uv;
varying float v_fresnel;

void vertex() {
	vec2 ring_uv = UV;
	float angle = ring_uv.x * 6.2831853;
	float tube_angle = ring_uv.y * 6.2831853;
	float radial_wave = sin(angle * 2.0 + time * 2.2) * wave_amp;
	float y_wave = cos(angle * 2.0 - time * 1.8) * (wave_amp * 0.45);
	float r = ring_radius + radial_wave + cos(tube_angle) * tube_scale.x;
	float y = y_wave + sin(tube_angle) * tube_scale.y;
	vec3 local_pos = vec3(cos(angle) * r, y, sin(angle) * r);
	VERTEX = local_pos;

	vec3 local_n = normalize(vec3(
		cos(angle) * cos(tube_angle),
		sin(tube_angle) * (tube_scale.x / tube_scale.y),
		sin(angle) * cos(tube_angle)
	));
	vec3 world_pos = (MODEL_MATRIX * vec4(local_pos, 1.0)).xyz;
	vec3 world_n = normalize(MODEL_NORMAL_MATRIX * local_n);
	vec3 cam_pos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 view_dir = normalize(cam_pos - world_pos);
	v_fresnel = abs(dot(world_n, view_dir));
	v_ring_uv = ring_uv;
}

void fragment() {
	float cross_coord = cos(v_ring_uv.y * 6.2831853);
	float core = exp(-cross_coord * cross_coord * 5.5);
	float bloom = exp(-cross_coord * cross_coord * 1.4) * 0.55;
	float ang = v_ring_uv.x * 6.2831853;
	float swirl = 0.85 + 0.15 * sin(ang * 2.0 - time * 3.0);
	float edge_keep = mix(edge_on_floor, 1.0, clamp(v_fresnel * 1.4, 0.0, 1.0));
	vec3 col = mix(outer_color.rgb, core_color.rgb, clamp(core * 1.2, 0.0, 1.0));
	col = mix(col, vec3(0.70, 0.96, 1.0), pow(core, 3.0) * 0.45);
	float alpha = clamp((core + bloom) * swirl * edge_keep * intensity, 0.0, 1.5);
	// Additive: add col * alpha directly.
	ALBEDO = col * alpha;
	ALPHA = 1.0;
}
