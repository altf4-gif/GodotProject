shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// Port of BEAM_FS: scanning beam line that runs down the screen during reveal.
uniform float time = 0.0;
uniform float intensity = 1.0;

vec3 srgb(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float y = UV.y * 2.0 - 1.0;
	float ends = 1.0 - smoothstep(0.62, 1.0, abs(x));
	float core = exp(-pow(abs(y) * 15.0, 2.0));
	float halo = exp(-pow(y * 3.4, 2.0));
	float pulse = 0.9 + 0.1 * sin(time * 27.0 + x * 11.0);
	vec3 col = srgb(vec3(0.34, 0.74, 1.0)) * halo * 0.30 + srgb(vec3(0.86, 0.97, 1.0)) * core * 1.15;
	// Additive: color premultiplied by ends * pulse * intensity.
	ALBEDO = col * ends * pulse * intensity;
	ALPHA = 1.0;
}
