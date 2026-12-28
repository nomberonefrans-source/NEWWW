shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, depth_draw_never;

// Broken cloud layers over the freight causeway. Quantized strips keep the
// distant sky crisp behind the silhouettes of the cranes.
uniform vec3 horizon : source_color = vec3(1.0, 0.28, 0.08);
uniform vec3 high : source_color = vec3(0.105, 0.02, 0.15);
uniform vec3 low : source_color = vec3(0.19, 0.02, 0.05);
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 q) {
	vec3 v = fract(vec3(q.xyx) * 0.1031);
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

void fragment() {
	vec3 dir = normalize(world_pos - CAMERA_POSITION_WORLD);
	float altitude = floor(dir.y * 235.0) / 235.0;
	float tint = pow(1.0 - clamp(altitude, 0.0, 1.0), 2.8);
	vec3 sky = mix(high, horizon, tint);
	sky = mix(low, sky, smoothstep(-0.27, 0.04, altitude));
	vec2 strip = vec2(atan(dir.z, dir.x) * 3.5 + TIME * 0.015, altitude * 62.0);
	float cloud = hash(floor(strip)) * 0.68 + hash(floor(strip * 2.3)) * 0.32;
	sky *= mix(1.0, 0.65, step(0.72, cloud));
	float sun = distance(dir, normalize(vec3(0.04, 0.34, -1.0)));
	sky += vec3(1.0, 0.43, 0.13) * 0.05 / max(sun, 0.16);
	ALBEDO = sky;
}
