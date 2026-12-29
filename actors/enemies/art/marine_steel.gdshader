shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D patina : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 plate;
varying vec3 enamel;
varying float edge;
varying float signal_power;
varying float steel_ratio;

vec3 linear_color(vec3 c) {
	return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
}

void vertex() {
	// Each hard face chooses its own metal stock direction. Coordinates are
	// welded to the moving part, including blades that fold and roll.
	vec3 n = abs(NORMAL);
	plate = n.y > max(n.x, n.z) ? VERTEX.xz : (n.x > n.z ? VERTEX.zy : VERTEX.xy);
	plate *= 0.69;
	enamel = OUTPUT_IS_SRGB ? COLOR.rgb : linear_color(COLOR.rgb);
	signal_power = UV.x;
	edge = UV.y;
	steel_ratio = 1.0 - smoothstep(0.04, 0.38, abs(COLOR.r - COLOR.b));
}

void fragment() {
	vec3 scar = texture(patina, plate).rgb;
	vec3 grain = texture(patina, plate * 2.53 + vec2(0.19, 0.7)).rgb;
	float wear = smoothstep(0.4, 0.84, grain.b + (scar.r - 0.45) * 0.65);
	float scraped = smoothstep(0.10, 0.98, scar.g + grain.g * 0.6);
	float exposed = clamp((0.22 + 0.61 * wear) * edge + scraped * 0.74, 0.0, 1.0);
	float rust = (1.0 - smoothstep(0.14, 0.37, scar.r)) * (0.43 + 0.57 * grain.b);
	vec3 iron = OUTPUT_IS_SRGB ? vec3(0.74, 0.73, 0.66) : vec3(0.50, 0.49, 0.39);
	vec3 oxide = OUTPUT_IS_SRGB ? vec3(0.36, 0.14, 0.07) : vec3(0.107, 0.017, 0.006);
	vec3 paint = enamel * (0.74 + 0.48 * scar.r + 0.077 * grain.b);
	paint = mix(paint, oxide, rust * 0.46);
	float light = clamp(signal_power, 0.0, 1.0);
	float rim = pow(max(1.0 - dot(NORMAL, VIEW), 0.0), 3.0);
	ALBEDO = mix(paint, iron, exposed * 0.76) * (1.0 - light);
	METALLIC = mix(0.12 + steel_ratio * 0.37, 0.72, exposed);
	ROUGHNESS = clamp(0.51 + (grain.b - 0.52) * 0.48 - exposed * 0.21 + rust * 0.3, 0.18, 0.95);
	SPECULAR = (1.0 - light) * 0.5;
	AO = clamp(0.76 + scar.r * 0.45 - rust * 0.44, 0.42, 1.0);
	vec3 outline = vec3(0.30, 0.13, 0.06) * (OUTPUT_IS_SRGB ? 0.45 : 0.23);
	EMISSION = enamel * (light * (OUTPUT_IS_SRGB ? 1.15 : 2.8) + 0.042) + outline * rim;
	float grain_normal = grain.b * 0.102 - scar.g * 0.11;
	NORMAL = normalize(NORMAL - vec3(dFdx(grain_normal), dFdy(grain_normal), 0.0));
}
