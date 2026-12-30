shader_type canvas_item;
render_mode unshaded, blend_disabled;

// Glass, emulsion and a gentle highlight shoulder. UI text, the reticle and
// menus draw later and stay pixel-sharp. There is no screen-space position
// change at the point of aim, temporal blur or dependency on render delta.
uniform sampler2D screen: hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D flecks: repeat_enable, filter_linear;
uniform float rush : hint_range(0, 1) = 0.0;
uniform float injury : hint_range(0, 1) = 0.0;
uniform float grain : hint_range(0, 1) = 0.48;
uniform float strength : hint_range(0, 1) = 1.0;
uniform float sunlit = 0.0;
uniform float split = 0.4;
uniform float clock = 0.0;

float value(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}
float noise(vec2 uv) {
	return fract(52.982 * fract(dot(uv, vec2(0.06711056, 0.00583715))));
}
vec3 film(vec3 c) {
	float luma = value(c);
	vec3 v = mix(vec3(luma), c, 1.014);
	vec3 smooth_slope = v * v * (3.0 - 2.0 * v);
	v = mix(v, smooth_slope, 0.32);
	v = max(vec3(0.0), (v - 0.048) * 1.065);
	float toe = 1.0 - smoothstep(0.0, 0.5, luma);
	float white = smoothstep(0.47, 1.0, luma);
	v *= mix(vec3(0.92, 1.02, 1.06), vec3(0.80, 0.94, 1.14), sunlit) * toe + (1.0 - toe);
	v *= mix(vec3(1.0), vec3(1.065, 1.008, 0.88), white);
	return mix(vec3(0.019, 0.029, 0.039), vec3(1.0), v);
}

void fragment() {
	vec2 coord = SCREEN_UV;
	vec2 ndc = 2.0 * coord - 1.0;
	float radius = dot(ndc, ndc);
	float edge = smoothstep(0.28, 1.95, radius);
	vec2 divide = ndc * SCREEN_PIXEL_SIZE * (split + rush * 2.25) * edge;
	vec3 base = textureLod(screen, coord, 0.0).rgb;
	vec3 col = base;
	col.r = textureLod(screen, coord + divide, 0.0).r;
	col.b = textureLod(screen, coord - divide, 0.0).b;
	vec3 local = textureLod(screen, coord, 1.75).rgb;
	vec3 air = textureLod(screen, coord, 4.65).rgb;
	// Keep the grain in the toe. A restrained local contrast pass keeps
	// the silhouette of a moving target distinct in the coloured haze.
	col += clamp((col - local) * 0.196, vec3(-0.052), vec3(0.065));
	col += max(vec3(0.0), local - vec3(0.60)) * 0.14;
	col += max(vec3(0.0), air - vec3(0.30)) * vec3(0.21, 0.175, 0.15);
	vec3 colour = film(col);
	float rim = smoothstep(0.64, 1.92, radius);
	colour *= 1.0 - (0.51 * rim + 0.053 * radius);
	float frost = smoothstep(0.72, 1.0, max(abs(ndc.x), abs(ndc.y)));
	vec3 relic = textureLod(flecks, coord * vec2(1.64, 0.93), 0.0).rgb;
	colour += frost * (vec3(0.40, 0.64, 0.67) * relic.g * 0.32 + vec3(0.11, 0.24, 0.31) * (relic.r - 0.53) * 0.21);
	float grit = noise(floor(FRAGCOORD.xy) + mod(floor(clock * 12.0), 16.0) * 117.41) - 0.5;
	colour += grit * (0.056 - 0.031 * value(base)) * grain;
	// During the eight-tick dash, streaks live on the outer glass only.
	float azimuth = atan(ndc.y, ndc.x);
	float band = noise(vec2(floor(azimuth * 131.0), 7.0));
	float cut = smoothstep(0.4 + 0.75 * band, 1.6, radius);
	colour += vec3(0.52, 0.91, 0.95) * rush * cut * (0.12 + 0.48 * pow(band, 5.0));
	colour = mix(colour, vec3(0.95, 0.073, 0.004), injury * (0.76 * frost * frost + 0.23 * rim));
	COLOR = vec4(mix(base, clamp(colour, vec3(0.0), vec3(1.0)), strength), 1.0);
}
