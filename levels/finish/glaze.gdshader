shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Metre-based projection keeps the grout lines continuous across adjoining
// ledges. Distant lines converge to their average coverage at grazing angles.
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform vec3 body : source_color = vec3(0.51, 0.73, 0.72);
uniform vec3 lip : source_color = vec3(0.9, 0.85, 0.68);
uniform vec3 joint : source_color = vec3(0.09, 0.25, 0.31);
uniform bool platform;
varying vec2 surface;
varying vec3 world;
varying float vertical;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	surface = abs(NORMAL.y) > 0.5 ? world.xz : vec2(abs(NORMAL.x)>0.5 ? world.z : world.x, world.y);
	vertical = 1.0 - abs(NORMAL.y);
}
void fragment() {
	vec2 cell = surface * 2.5;
	vec2 width = max(fwidth(cell), vec2(0.0005));
	vec2 edge = abs(fract(cell + 0.5) - 0.5);
	vec2 fall = 1.0 - smoothstep(vec2(-0.016), width + 0.018, edge);
	fall *= min(vec2(1.0), 0.065 / width);
	float seal = max(fall.x, fall.y);
	vec3 ox = texture(patina,surface * 0.19).rgb;
	vec3 wear = texture(patina,surface * 0.625 + vec2(0.03, 0.07)).rgb;
	vec2 id = floor(cell);
	float variance = fract(dot(fract(id * vec2(0.223,0.217)),id.yx + vec2(1.212,3.431)));
	float grain = mix(0.5, variance, 1.0 - smoothstep(0.14,0.65,max(width.x,width.y)));
	vec3 face = mix(body,lip,platform ? 1.0 : 0.03);
	face *= 1.0 - vertical * 0.23;
	if (vertical > 0.5 && (mod(world.y,1.2)<0.399)) {
		face = joint * 1.9;
	}
	float damp = smoothstep(0.30,0.68,ox.r + wear.r * 0.11);
	ALBEDO = mix(face * (0.76 + grain * 0.18 + ox.b * 0.31), joint, seal * 0.84) * (1.0 - damp * 0.24);
	ROUGHNESS = clamp(0.44 - damp * 0.32 + wear.b * 0.16 + seal * 0.49, 0.105, 0.96);
	SPECULAR = 0.56;
	METALLIC = 0.04;
	vec2 bevel = vec2(dFdx(seal), dFdy(seal));
	NORMAL = normalize(NORMAL + 0.47 * vec3(bevel,0.0) + 0.18 * vec3(dFdx(wear.b),dFdy(wear.b),0.0));
}
