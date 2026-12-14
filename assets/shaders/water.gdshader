// Evening canal: dark water with soft light bands and foam where it meets the stone.
shader_type spatial;
render_mode specular_schlick_ggx, cull_back;

uniform vec3 deep : source_color = vec3(0.05, 0.10, 0.22);
uniform vec3 shallow : source_color = vec3(0.12, 0.26, 0.40);
uniform vec3 foam : source_color = vec3(0.42, 0.50, 0.66);
uniform float inner = 15.0;
uniform float outer = 19.5;

varying vec3 world;

float wave(vec2 p, float t) {
	return sin(p.x * 1.1 + t * 1.2) * 0.5 + sin(p.y * 1.4 - t) * 0.35 + sin((p.x + p.y) * 2.3 + t * 1.9) * 0.2
			+ sin(p.x * 3.7 - p.y * 2.9 + t * 2.2) * 0.1;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	float h = wave(p, TIME);
	float e = 0.15;
	vec3 n = normalize(vec3(h - wave(p + vec2(e, 0.0), TIME), 2.4, h - wave(p + vec2(0.0, e), TIME)));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float r = length(p);
	float bank = min(r - inner, outer - r) + h * 0.07;
	float lines = smoothstep(0.07, 0.0, abs(bank - 0.16)) * 0.7 + smoothstep(0.05, 0.0, abs(bank - 0.5 - 0.1 * sin(TIME + r * 2.0))) * 0.35;
	float bands = smoothstep(0.62, 0.72, wave(p * 1.35 + vec2(TIME * 0.15, 0.0), TIME * 0.7) * 0.8);
	vec3 color = mix(deep, shallow, clamp(0.45 + h * 0.3, 0.0, 1.0));
	color = mix(color, foam, clamp(lines + bands * 0.2, 0.0, 1.0));
	ALBEDO = color;
	ROUGHNESS = 0.12;
	SPECULAR = 0.6;
}
