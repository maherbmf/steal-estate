// Wet paving drawn from position, so it stays sharp at any distance and needs no pictures.
// kind 0: rings of slabs round the middle. 1: cobbled street with slab pavements (UV = metres
// along, metres across). 2: cobbles in rings (the ring road). 3: rough grass.
shader_type spatial;
render_mode specular_schlick_ggx;

uniform int kind = 0;
uniform vec3 stone : source_color = vec3(0.337, 0.314, 0.412);
uniform vec3 stone_b : source_color = vec3(0.271, 0.251, 0.349);
uniform vec3 joint : source_color = vec3(0.114, 0.102, 0.18);
uniform vec3 accent : source_color = vec3(0.54, 0.353, 0.416);

varying vec3 at;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Distance inside a rounded stone of `size` in a running bond; cell comes back in `id`.
float bond(vec2 p, vec2 size, float gap, float corner, out vec2 id) {
	float row = floor(p.y / size.y);
	p.x += mod(row, 2.0) * size.x * 0.5;
	id = vec2(floor(p.x / size.x), row);
	vec2 q = abs(fract(p / size) - 0.5) * size;
	vec2 d = q - (size * 0.5 - gap - corner);
	return corner - (length(max(d, 0.0)) + min(max(d.x, d.y), 0.0));
}

vec4 stones(vec2 p, vec2 size, float gap, float corner, vec3 a, vec3 b, float soft) {
	vec2 id;
	float inside = bond(p, size, gap, corner, id);
	float edge = max(fwidth(p.y) * 1.2, 0.012);
	float mask = smoothstep(-edge, edge, inside);
	float dome = smoothstep(0.0, 0.12, inside);
	// Far away the pattern settles into its average instead of flickering.
	float far = clamp(soft / size.y, 0.0, 1.0);
	mask = mix(mask, 0.86, far);
	vec3 color = mix(a, b, hash(id)) * (0.90 + 0.10 * mix(dome, 0.8, far)) * (0.95 + 0.1 * hash(id + 7.0));
	return vec4(mix(joint, color, mask), mask * dome);
}

vec2 polar(vec2 p, float row, float width) {
	float r = length(p);
	float ring = floor(r / row);
	float around = max(floor(TAU * (ring + 0.5) * row / width), 4.0);
	return vec2((atan(p.y, p.x) / TAU + 0.5) * around * width, r);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float pixel = length(fwidth(at.xz)) * 0.6;
	float bump = 0.0;
	vec3 color;
	if (kind == 0) {
		float r = length(at.xz);
		vec4 s = stones(polar(at.xz, 0.9, 1.3), vec2(1.3, 0.9), 0.03, 0.07, stone, stone_b, pixel);
		color = s.rgb;
		bump = s.a;
		float band = smoothstep(0.02, 0.0, abs(r - 6.75) - 0.43) + smoothstep(0.02, 0.0, abs(r - 13.95) - 0.43);
		color = mix(color, color * accent * 1.25, clamp(band, 0.0, 1.0));
	} else if (kind == 1) {
		float side = abs(UV.y);
		if (side < 3.5) {
			vec4 s = stones(UV, vec2(0.62, 0.46), 0.022, 0.1, stone_b, joint * 1.35, pixel);
			color = s.rgb;
			bump = s.a;
		} else if (side < 3.8) {
			vec4 s = stones(UV, vec2(1.2, 10.0), 0.02, 0.04, stone * 1.06, stone * 1.02, pixel);
			color = s.rgb;
		} else {
			vec4 s = stones(UV + vec2(0.0, 0.1), vec2(1.1, 1.1), 0.025, 0.06, stone, mix(stone, stone_b, 0.6), pixel);
			color = s.rgb;
			bump = s.a;
		}
	} else if (kind == 2) {
		vec4 s = stones(polar(at.xz, 0.46, 0.62), vec2(0.62, 0.46), 0.022, 0.1, stone_b, joint * 1.35, pixel);
		color = s.rgb;
		bump = s.a;
	} else {
		float patchy = sin(at.x * 0.7 + sin(at.z * 0.5) * 1.6) * sin(at.z * 0.6 + sin(at.x * 0.4) * 1.3);
		color = mix(stone, stone_b, smoothstep(-0.25, 0.25, patchy));
		color *= 0.85 + 0.3 * hash(floor(at.xz * 14.0));
	}
	ALBEDO = pow(color, vec3(1.35));
	// Rain has just stopped: puddles in the low places, damp stones elsewhere.
	float low = sin(at.x * 0.55 + sin(at.z * 0.4) * 1.7) * sin(at.z * 0.5 + sin(at.x * 0.3) * 1.5);
	float wet = kind == 3 ? 0.0 : smoothstep(-0.2, 0.55, low);
	ROUGHNESS = kind == 3 ? 0.95 : mix(0.5 - bump * 0.1, 0.16, wet);
	SPECULAR = kind == 3 ? 0.2 : 0.6;
}
