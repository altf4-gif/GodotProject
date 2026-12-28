shader_type spatial;
render_mode unshaded, cull_back;

// Port of SCENE_FS from slab.html: flat-shaded slab (grid on top) and cube.
uniform vec4 base_color : source_color = vec4(0.40, 0.46, 0.53, 1.0);
uniform float grid_amount = 1.0;
uniform vec3 sun_dir = vec3(-0.35, 0.9, 0.55);
uniform vec2 cube_center_xz = vec2(1.6, 19.6);
uniform float cube_half = 0.65;

varying vec3 v_world;
varying vec3 v_world_normal;

float grid_line(vec2 p) {
	vec2 w = max(fwidth(p), vec2(1e-5));
	vec2 g = abs(fract(p - 0.5) - 0.5) / w;
	return 1.0 - min(min(g.x, g.y), 1.0);
}

void vertex() {
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(v_world_normal);
	float shade = 0.34 + 0.10 * max(n.y, 0.0) + 0.72 * max(dot(n, normalize(sun_dir)), 0.0);
	vec3 col = base_color.rgb * shade;

	if (grid_amount > 0.0 && n.y > 0.5) {
		vec2 p = v_world.xz * grid_amount;
		float minor = grid_line(p);
		float major = grid_line(p * 0.25);
		col = mix(col, col * 0.70, max(minor * 0.45, major * 0.55));

		// Soft contact shadow around the cube on the slab top.
		vec2 q = max(abs(v_world.xz - cube_center_xz) - cube_half, 0.0);
		col *= 1.0 - 0.30 * (1.0 - smoothstep(0.0, 0.9, length(q)));
	}

	ALBEDO = clamp(col, 0.0, 1.0);
}
