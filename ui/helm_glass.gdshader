shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;

uniform sampler2D phosphor : source_color, filter_linear, repeat_disable;

void fragment() {
	vec2 uv = UV;
	vec2 p = 2.0 * uv - 1.0;
	uv += p * vec2(0.0009, 0.005) * dot(p, p);
	vec3 signal_rgb = texture(phosphor, uv).rgb;
	float edge = smoothstep(0.87, 1.17, max(abs(p.x), abs(p.y)));
	float bands = 0.98 + 0.02 * sin(uv.y * 75.0 * 6.2832);
	vec3 flare = vec3(0.013, 0.038, 0.05) * (1.0 - smoothstep(0.0, 0.48, abs(p.x + p.y * 0.31 + 0.43)));
	float power = OUTPUT_IS_SRGB ? 1.18 : 1.53;
	ALBEDO = signal_rgb * (1.0 - 0.47 * edge) * bands * power + flare * (OUTPUT_IS_SRGB ? 1.0 : 0.18);
}
