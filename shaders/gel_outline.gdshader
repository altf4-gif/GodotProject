shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque;

// Inverted-hull outline (pass 3 in slab.html). Used as next_pass on the gel body.
// VERTEX lives in model space; the model scale (CHAR_SCALE = 0.38) turns 0.05 into
// the same 0.05 * CHAR_SCALE world-space width as uOutlineWidth in WebGL.
uniform vec4 outline_color : source_color = vec4(0.008, 0.016, 0.102, 1.0);
uniform float base_width = 0.05;

void vertex() {
	vec3 world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 cam_pos = (INV_VIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float cam_dist = length(cam_pos - world_pos);
	float thickness = base_width * clamp(cam_dist * 0.11, 0.75, 1.40);
	VERTEX += normalize(NORMAL) * thickness;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
