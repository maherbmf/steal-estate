// City canal water: dark, rippled and mirror-like.
shader_type spatial;
render_mode specular_schlick_ggx, cull_back;

uniform vec3 deep : source_color = vec3(0.03, 0.09, 0.09);
uniform vec3 shallow : source_color = vec3(0.10, 0.20, 0.18);

varying vec3 world;

float wave(vec2 p, float t) {
	return sin(p.x * 1.3 + t * 1.4) * 0.5 + sin(p.y * 1.7 - t * 1.1) * 0.35
			+ sin((p.x + p.y) * 2.9 + t * 2.3) * 0.15 + sin(p.x * 4.7 - p.y * 3.3 + t * 2.9) * 0.09
			+ sin(p.y * 7.9 + p.x * 2.1 - t * 3.7) * 0.05;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave(world.xz, TIME) * 0.025;
}

void fragment() {
	vec2 p = world.xz * 1.5;
	float e = 0.12;
	float h = wave(p, TIME);
	vec3 n = normalize(vec3(h - wave(p + vec2(e, 0.0), TIME), 1.4, h - wave(p + vec2(0.0, e), TIME)));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(deep, shallow, clamp(rim + h * 0.1 + 0.15, 0.0, 1.0));
	ROUGHNESS = 0.03;
	METALLIC = 0.35;
	SPECULAR = 0.7;
}
