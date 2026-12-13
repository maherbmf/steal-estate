// Window glass seen from the street: dark rooms, the odd blind or curtain, and a sky reflection.
shader_type spatial;

varying vec3 world_at;
varying vec3 world_n;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(world_n);
	vec2 uv = vec2(abs(n.x) > 0.5 ? world_at.z : world_at.x, world_at.y);
	vec2 room = floor(uv / vec2(1.2, 1.45));
	float pick = hash(room);
	vec3 color = vec3(0.012, 0.018, 0.024) + vec3(0.02, 0.017, 0.012) * hash(floor(uv * 2.3));
	float fold = 0.8 + 0.2 * sin(uv.x * 55.0);
	if (pick < 0.22) {
		float drop = step(fract(uv.y / 1.45), 0.45 + hash(room + 3.0) * 0.4);
		color = mix(vec3(0.42, 0.38, 0.30) * (0.85 + 0.15 * step(0.5, fract(uv.y * 14.0))), color, drop);
	} else if (pick < 0.4) {
		color = mix(color, vec3(0.34, 0.32, 0.29) * fold, step(0.68, fract(uv.x / 1.2 + 0.16)));
	}
	// Old panes are never quite flat, so each reflects a slightly different bit of sky.
	vec3 wobble = vec3(hash(room + 7.0) - 0.5, hash(room + 9.0) - 0.5, hash(room + 11.0) - 0.5) * 0.09;
	wobble += vec3(sin(uv.y * 3.0), sin(uv.x * 2.3), sin(uv.x * 2.7)) * 0.012;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + wobble), 0.0)).xyz);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float mirror = 0.2 + 0.6 * pow(1.0 - facing, 2.0);
	ALBEDO = mix(color, vec3(0.55, 0.65, 0.74), mirror);
	METALLIC = min(mirror * 1.2, 1.0);
	ROUGHNESS = 0.035;
	SPECULAR = 0.8;
}
