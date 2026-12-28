shader_type spatial;
render_mode unshaded, cull_disabled;

varying vec3 world_point;

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 pos = world_point.zy + world_point.xy * vec2(0.15, 0.0);
	float x = pos.x + pos.y * 0.45;
	float shaft = sin(x * 0.77 + sin(x * 0.31 + TIME * 0.15));
	float grain = sin(x * 3.1 + sin(x * 0.8 - TIME * 0.19));
	float depth = smoothstep(-18.0, 9.0, world_point.y);
	float light = depth * (0.53 + shaft * 0.24 + grain * 0.045);
	ALBEDO = mix(vec3(0.002, 0.014, 0.025), vec3(0.07, 0.52, 0.54), light);
}
