shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

// Small local occlusion where the shoe meets the plate. Ground slope comes
// from the motor. Airborne machines never leave a shadow suspended in space.
void fragment() {
	vec2 v = (UV - vec2(0.5)) * vec2(2.2, 2.0);
	float d = dot(v, v);
	float shade = 0.49 * (1.0 - smoothstep(0.08, 0.98, d));
	shade += 0.31 * (1.0 - smoothstep(0.0, 0.3, d));
	ALBEDO = vec3(0.012, 0.008, 0.019);
	ALPHA = shade;
}
