shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled;

// Port of CHAR_GROUND_FS: soft contact shadow plus neon ring under the character.
// Premultiplied alpha output: rgb is added, alpha darkens what is behind.
uniform float time = 0.0;
uniform vec4 ring_core_color : source_color = vec4(0.0, 0.85, 1.0, 1.0);
uniform vec4 ring_glow_color : source_color = vec4(0.0, 0.50, 1.0, 1.0);
uniform float shadow_opacity = 0.72;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.08) {
		discard;
	}
	float shadow_mask = 1.0 - smoothstep(0.74, 0.88, r);
	float shadow_alpha = shadow_mask * shadow_opacity;
	float pulse = 0.94 + 0.06 * sin(time * 2.4);
	float dist_from_ring = r - 0.88;
	float ring_core = exp(-(dist_from_ring * dist_from_ring) / (0.030 * 0.030));
	float ring_outer = exp(-pow(max(dist_from_ring, 0.0) / 0.085, 2.0)) * 0.65;
	float ring_inner = exp(-pow(max(-dist_from_ring, 0.0) / 0.065, 2.0)) * 0.35;
	float ring_mask = (ring_core + ring_outer + ring_inner) * pulse;
	vec3 ring_col = mix(ring_glow_color.rgb, ring_core_color.rgb, clamp(ring_core, 0.0, 1.0));
	float final_alpha = clamp(shadow_alpha * (1.0 - clamp(ring_mask * 0.85, 0.0, 1.0)), 0.0, 1.0);
	vec3 final_premul_rgb = ring_col * clamp(ring_mask, 0.0, 1.15);
	ALBEDO = final_premul_rgb;
	ALPHA = final_alpha;
}
