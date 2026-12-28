shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

// Port of HOLO_FS: floating 16:9 hologram screen with beam reveal, scanlines,
// chromatic shift, glass border, sweep, flicker and a glowing beam trace.
uniform sampler2D site_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float time = 0.0;
uniform float reveal = 0.0;

vec3 srgb(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

void fragment() {
	// WebGL coordinates: y = 0 at the bottom, y = 1 at the top.
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	float rv = clamp(reveal, 0.0, 1.0);
	float line_y = mix(1.02, -0.02, rv);
	float beam_vis = smoothstep(0.0, 0.035, rv) * (1.0 - smoothstep(0.93, 1.0, rv));
	float near_beam = exp(-abs(uv.y - line_y) * 18.0);

	// Rows near the beam "float" - the site assembles from the projection.
	vec2 warp = vec2(0.028 * near_beam * beam_vis * sin(uv.y * 140.0 + time * 37.0), 0.0);
	vec2 suv = clamp(uv + warp, vec2(0.0), vec2(1.0));
	vec2 shift = vec2(0.0022, 0.0);
	vec2 uv_r = clamp(suv + shift, vec2(0.0), vec2(1.0));
	vec2 uv_g = suv;
	vec2 uv_b = clamp(suv - shift, vec2(0.0), vec2(1.0));
	// Godot textures have V = 0 at the top, flip back when sampling.
	vec3 src = vec3(
		texture(site_tex, vec2(uv_r.x, 1.0 - uv_r.y)).r,
		texture(site_tex, vec2(uv_g.x, 1.0 - uv_g.y)).g,
		texture(site_tex, vec2(uv_b.x, 1.0 - uv_b.y)).b
	);
	float lum = dot(src, vec3(0.299, 0.587, 0.114));
	vec3 tinted = src * vec3(0.58, 0.87, 1.10);
	vec3 mono = lum * vec3(0.44, 0.82, 1.16) + srgb(vec3(0.012, 0.035, 0.070));
	vec3 site_col = pow(max(mix(tinted, mono, 0.50), vec3(0.0)), vec3(1.06)) * 1.04;

	// Faint glass backing until the beam reaches a row.
	float idle = 0.5 + 0.5 * sin(uv.y * 120.0 + time * 1.8);
	vec3 cold = srgb(vec3(0.010, 0.030, 0.066)) + srgb(vec3(0.012, 0.048, 0.105)) * idle;
	float show = smoothstep(line_y - 0.012, line_y + 0.012, uv.y);
	vec3 col = mix(cold, site_col, show);

	// Horizontal scanlines.
	float scan = 0.5 + 0.5 * sin(uv.y * 190.0 - time * 5.0);
	col *= 0.76 + 0.24 * smoothstep(0.25, 0.8, scan);

	// Running light sweep (only over the revealed site).
	float sweep = 1.0 - smoothstep(0.0, 0.085, abs(fract(uv.y - time * 0.16 + 0.5) - 0.5) * 2.0);
	col += srgb(vec3(0.04, 0.15, 0.27)) * sweep * rv * show;

	// Flicker.
	float flicker = 0.93 + 0.07 * sin(time * 43.0) * sin(time * 15.7);
	flicker *= 0.97 + 0.03 * sin(time * 7.1 + 1.3);
	col *= flicker;

	// Glowing frame: dim while idle, bright while projecting.
	vec2 e = min(uv, vec2(1.0) - uv);
	float border = 1.0 - smoothstep(0.0, 0.032, min(e.x, e.y));
	col = mix(col, srgb(vec3(0.36, 0.80, 1.0)), border * mix(0.14, 0.55, rv));
	col += srgb(vec3(0.10, 0.34, 0.62)) * border * (0.20 + 0.38 * rv);

	// Bright trace of the beam on the screen.
	float line_glow = exp(-pow(abs(uv.y - line_y) * 30.0, 2.0));
	float line_halo = exp(-abs(uv.y - line_y) * 11.0);
	col += (srgb(vec3(0.72, 0.93, 1.0)) * line_glow + srgb(vec3(0.10, 0.32, 0.58)) * line_halo) * beam_vis;

	// Translucent screen in the air: unrevealed rows let the background through a little.
	float alpha = mix(0.22, 0.94, show);
	alpha = max(alpha, border * (0.55 + 0.40 * rv));
	alpha = max(alpha, line_glow * beam_vis);
	alpha *= smoothstep(0.0, 0.03, rv);

	ALBEDO = clamp(col, vec3(0.0), vec3(1.0));
	ALPHA = clamp(alpha, 0.0, 1.0);
}
