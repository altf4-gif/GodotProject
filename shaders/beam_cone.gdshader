shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// Port of CONE_FS: four additive beam sectors from the cube top to the screen corners.
// UV.x = along (0 at apex, 1 at screen), UV.y = across (0 or 1 at sector edges).
uniform float time = 0.0;
uniform float intensity = 0.0;

vec3 srgb(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void fragment() {
	float along = clamp(UV.x, 0.0, 1.0);
	float across = abs(UV.y * 2.0 - 1.0);
	float rib = mix(0.22, 1.0, smoothstep(0.35, 1.0, across));
	float rays = 0.74 + 0.26 * sin(UV.y * 23.0 - time * 6.0 + along * 9.0);
	float pulse = 0.86 + 0.14 * sin(time * 19.0 - along * 8.0);
	float ends = smoothstep(0.0, 0.035, along) * (1.0 - smoothstep(0.90, 1.0, along) * 0.45);
	float near_src = 1.0 + 1.5 * exp(-along * 10.0);
	float a = rib * rays * pulse * ends * near_src * (1.0 - 0.30 * along) * intensity * 0.36;
	vec3 col = mix(srgb(vec3(0.18, 0.54, 1.0)), srgb(vec3(0.80, 0.96, 1.0)), across * across);
	// Additive: color premultiplied by alpha.
	ALBEDO = col * a;
	ALPHA = 1.0;
}
