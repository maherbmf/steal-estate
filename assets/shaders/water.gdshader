// Toy canal water: rolling ripples, a brighter rim at grazing angles and drifting glints.
shader_type spatial;
render_mode blend_mix, specular_schlick_ggx, cull_back;

uniform vec3 deep : source_color = vec3(0.02, 0.17, 0.30);
uniform vec3 shallow : source_color = vec3(0.08, 0.40, 0.50);

varying vec3 world;

float wave(vec2 p, float t) {
	return sin(p.x * 1.3 + t * 1.4) * 0.5 + sin(p.y * 1.7 - t * 1.1) * 0.35
			+ sin((p.x + p.y) * 2.9 + t * 2.3) * 0.15;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave(world.xz, TIME) * 0.04;
}

void fragment() {
	vec2 p = world.xz;
	float e = 0.15;
	float h = wave(p * 1.6, TIME);
	vec3 n = normalize(vec3(h - wave((p + vec2(e, 0.0)) * 1.6, TIME), 1.6,
			h - wave((p + vec2(0.0, e)) * 1.6, TIME)));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float glint = smoothstep(0.93, 1.0, sin(p.x * 3.1 + TIME) * sin(p.y * 2.6 - TIME * 0.8));
	ALBEDO = mix(deep, shallow, clamp(rim + h * 0.15 + 0.2, 0.0, 1.0));
	EMISSION = vec3(0.9, 0.95, 1.0) * glint * 0.18 + shallow * rim * 0.08;
	ROUGHNESS = 0.06;
	METALLIC = 0.2;
	ALPHA = 0.86;
}
