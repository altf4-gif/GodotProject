shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// Port of FLARE_FS: bright light source on the top face of the cube.
uniform float time = 0.0;
uniform float intensity = 0.0;

vec3 srgb(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float core = exp(-r * r * 16.0);
	float mid = exp(-r * r * 4.2);
	float halo = exp(-r * 3.2) * (1.0 - smoothstep(0.65, 1.0, r));
	float flick = 0.86 + 0.14 * sin(time * 29.0);
	vec3 col = srgb(vec3(0.42, 0.80, 1.0)) * (mid * 0.65 + halo * 0.30) + srgb(vec3(0.95, 1.0, 1.0)) * core * 1.35;
	// Additive: color premultiplied by flick * intensity.
	ALBEDO = col * flick * intensity;
	ALPHA = 1.0;
}
