shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// All wear is welded to the casting. UV is measured in the tool's local
// metres, UV2.x identifies its finish, UV2.y flags the milled edges.
uniform sampler2D mill : repeat_enable, filter_linear_mipmap_anisotropic;

vec3 radiance(vec3 rgb) {
	return OUTPUT_IS_SRGB ? rgb : pow(max(rgb, vec3(0.0)), vec3(2.2));
}

void fragment() {
	float finish = UV2.x;
	float bevel = UV2.y;
	vec3 base = COLOR.rgb;
	vec3 grain = texture(mill, UV * 2.25).rgb;
	float clouds = texture(mill, UV * 0.19).r;
	float pits = texture(mill, UV * 0.84 + 0.71).r;
	float gloss = 0.41;
	float metal = 0.35;
	float shine = 0.3;
	float wear = 0.0;
	float lamps = 0.0;
	float glass = 0.0;
	float mist = 0.0;
	if (finish < 0.5) {
		// Painted castings. The worn shoulder shows a bright strip of steel
		// bordered by an oil-stained chip in the enamel.
		float flakes = grain.r * 0.5 + pits * 0.25 + clouds * 0.25 + 0.20 * bevel;
		float paint = smoothstep(0.75, 0.89, flakes);
		wear = smoothstep(0.82, 0.95, flakes);
		base *= 1.0 - 0.58 * paint;
		base = mix(base, vec3(0.68, 0.69, 0.66), wear);
		metal += wear * 0.42;
		gloss = 0.47 - 0.20 * wear;
	} else if (finish < 1.5) {
		// Glove leather and clamped black rubber.
		base *= 0.72 + 0.42 * grain.r;
		gloss = 0.72;
		metal = 0.07;
		shine = 0.11;
	} else if (finish < 3.5) {
		metal = 0.64;
		gloss = 0.395;
		shine = 0.55;
		wear = bevel;
		if (finish > 2.5) {
			base *= 0.78 + 0.39 * clouds;
			base = mix(base, vec3(0.97, 0.74, 0.47), 0.38 * bevel);
		}
	} else if (finish < 4.5) {
		// Stencilled paint. No specular wash over the markings.
		metal = 0.0;
		gloss = 0.86;
		shine = 0.04;
	} else if (finish < 5.5) {
		// Cavities have a darkened, non-reflective floor.
		base *= 0.65;
		gloss = 0.96;
		metal = 0.0;
		shine = 0.0;
	} else if (finish < 6.5) {
		glass = 1.0;
		gloss = 0.28;
		metal = 0.34;
		shine = 0.62;
		mist = 0.64;
	} else {
		lamps = 1.0;
	}
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	vec3 reflection = reflect(-v, n);
	float grazing = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0);
	float wet = clamp(0.77 * grain.r + clouds * 0.48 - 0.25, 0.0, 1.0);
	float scuff = (grain.g - 0.5) * 0.51;
	base = max(vec3(0.0), base * (0.818 + 0.16 * grain.r + 0.19 * clouds) + scuff * (0.18 + shine));
	// Broad cool work lights above, warm slit reflected by machined flats.
	// These fill specular reflections when a probe isn't available.
	float sky = smoothstep(0.1, 0.9, reflection.y);
	float stripe = 1.0 - smoothstep(0.02, 0.14, abs(reflection.y + reflection.x * 0.32 - 0.69));
	float strip_low = 1.0 - smoothstep(0.02, 0.12, abs(reflection.y + reflection.x * 0.17 + 0.28));
	float split = clamp(0.5 + 0.5 * dot(n, normalize(vec3(-0.42, 0.79, 0.27))), 0.0, 1.0);
	vec3 cool = vec3(0.54, 0.75, 0.95);
	vec3 warm = vec3(1.0, 0.54, 0.25);
	vec3 reflected = cool * (sky * 0.28 + stripe * 0.95 + grazing * 0.57);
	reflected += warm * strip_low * (0.36 + 0.49 * length(base));
	reflected *= shine * (0.69 + 0.35 * wet) * (1.0 + 0.44 * bevel);
	base *= (0.55 + 0.629 * split + 0.17 * bevel);
	vec3 fill = base * (0.26 + 0.29 * split + 0.13 * wear + mist);
	fill += reflected * mix(vec3(1.0), base, 0.45 * metal);
	fill += base * glass * (0.23 + 0.36 * grazing);
	ALBEDO = radiance(base) * (1.0 - lamps) * (1.0 - 0.4 * glass);
	EMISSION = mix(radiance(fill), radiance(COLOR.rgb) * 1.42, lamps);
	ROUGHNESS = clamp(gloss + 0.107 * (wet - 0.35), 0.267, 1.0);
	METALLIC = metal;
	SPECULAR = (1.0 - lamps) * clamp(shine + 0.16, 0.0, 0.85);
}
