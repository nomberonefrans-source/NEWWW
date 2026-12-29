shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D patina: repeat_enable, filter_linear_mipmap;
uniform int stock = 0;

varying vec3 dimensions;
varying vec3 face_position;
varying vec3 axis;
varying vec2 surface_uv;
varying vec3 enamel;
varying vec3 world_at;
varying vec3 world_normal;
varying float die;
varying float rim_span;

void vertex() {
	// Scale is present in the multimesh matrix. Texture space stays on the
	// original part as it moves, and stays in metres on non-square sheet stock.
	dimensions = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	face_position = VERTEX * dimensions;
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	axis = abs(NORMAL);
	die = fract(float(INSTANCE_ID) * 0.618034 + dimensions.x * 0.73410);
	vec2 uv_metres;
	if (stock == 0) {
		uv_metres = axis.x > 0.5 ? face_position.zy : (axis.y > 0.5 ? face_position.xz : face_position.xy);
	} else if (stock == 1 && axis.y > 0.95) {
		uv_metres = face_position.xz;
	} else {
		uv_metres = UV * vec2(3.14159 * dimensions.x, dimensions.y);
	}
	float longest = max(max(dimensions.x, dimensions.y), dimensions.z);
	surface_uv = uv_metres * mix(2.2, 0.30, smoothstep(0.0, 1.5, longest)) + vec2(die, die * 3.35);
	rim_span = clamp(longest * 0.034, 0.001, 0.036);
	enamel = COLOR.rgb;
}

// Godot stores per-instance tint in display space.
vec3 linear_color(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void fragment() {
	vec3 base = OUTPUT_IS_SRGB ? enamel : linear_color(enamel);
	vec3 ox = texture(patina, surface_uv).rgb;
	vec3 coarse = texture(patina, surface_uv * 0.316 + vec2(0.431, 0.231)).rgb;
	float salt = clamp(ox.r * 0.67 + coarse.r * 0.33, 0.0, 1.0);
	vec3 run = dimensions * 0.5 - abs(face_position);
	float edge = 10.0;
	if (stock == 0) {
		vec3 border = run + axis * 100.0;
		edge = min(border.x, min(border.y, border.z));
	} else if (stock == 1) {
		edge = axis.y < 0.5 ? run.y : abs(dimensions.x * 0.5 - length(face_position.xz));
	}
	float width = max(fwidth(edge) * 0.53, 0.00002);
	float rim = (1.0 - smoothstep(0.0, rim_span * (ox.r * 1.75 + 0.12) + width, edge)) * min(1.0, rim_span / width);
	float chip = smoothstep(0.38, 0.69, ox.b + 0.5 * (ox.r - 0.5));
	float scratch = smoothstep(0.038, 0.86, ox.g) * 0.76;
	float metal = clamp(rim * (0.19 + 0.71 * chip) + scratch + smoothstep(0.73, 0.91, ox.r) * 0.39, 0.0, 1.0);
	float floor_face = smoothstep(0.55, 0.90, world_normal.y) * smoothstep(0.75, 1.3, max(dimensions.x, dimensions.z));
	float rust = (1.0 - smoothstep(0.08, 0.27, salt)) * (0.48 + ox.b * 0.8);
	float wet = floor_face * smoothstep(0.53, 0.69, coarse.r + (ox.r - 0.5) * 0.12);
	float mottling = mix(0.78, 1.16, salt) * (0.92 + ox.b * 0.16);
	vec3 steel = OUTPUT_IS_SRGB ? vec3(0.57, 0.584, 0.58) : vec3(0.309, 0.323, 0.321);
	vec3 oxide = OUTPUT_IS_SRGB ? vec3(0.29, 0.147, 0.089) : vec3(0.069, 0.019, 0.009);
	vec3 paint = mix(base * mottling, oxide * ox.b, rust * 0.43);
	ALBEDO = mix(paint, steel, metal * 0.81) * (1.0 - 0.27 * wet);
	METALLIC = 0.16 + metal * 0.55;
	ROUGHNESS = clamp(0.55 + (ox.b - 0.5) * 0.51 - 0.135 * floor_face - 0.245 * wet - metal * 0.2 + rust * 0.29, 0.124, 0.95);
	SPECULAR = 0.48;
	// A small bevel normal and broken brushed highlights. Derivatives avoid
	// visible tiling on arbitrarily rotated boxes without extra mesh seams.
	vec2 dv = vec2(dFdx(edge), dFdy(edge));
	dv /= max(length(dv), 0.0001);
	float tooth = ox.b * 0.13 - ox.g * 0.085;
	vec2 scratch_n = vec2(dFdx(tooth), dFdy(tooth)) * (1.0 - wet * 0.4);
	vec3 lead = vec3(dv, 0.0);
	NORMAL = normalize(NORMAL - (lead - NORMAL * dot(NORMAL, lead)) * (0.62 * rim) - vec3(scratch_n, 0.0));
	AO = clamp(0.84 + salt * 0.25 - rust * 0.22, 0.46, 1.0);
}
