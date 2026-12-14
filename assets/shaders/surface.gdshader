// Walls, stone and ironwork: the colour comes with the model, wear and brickwork are drawn here.
shader_type spatial;
render_mode specular_schlick_ggx;

uniform float brick = 0.0;
uniform float rough = 0.75;
uniform float grime = 0.35;

varying vec3 at;
varying vec3 facing;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	at = VERTEX;
	facing = NORMAL;
}

void fragment() {
	vec3 n = abs(facing);
	vec2 p = n.x > max(n.y, n.z) ? at.zy : (n.y > n.z ? at.xz : at.xy);
	vec3 color = COLOR.rgb;
	float shine = rough;
	// Streaks run down walls, blotches lie on flat things.
	float dirt = noise(p * vec2(3.1, n.y > 0.7 ? 3.1 : 0.7)) * 0.6 + noise(p * 9.0) * 0.4;
	color *= mix(1.0, 0.62 + 0.62 * dirt, grime);
	if (brick > 0.5 && n.y < 0.7) {
		vec2 size = vec2(0.26, 0.105);
		float row = floor(p.y / size.y);
		vec2 q = vec2(p.x / size.x + mod(row, 2.0) * 0.5, p.y / size.y);
		vec2 cell = floor(q);
		vec2 edge = (0.5 - abs(fract(q) - 0.5)) * size;
		float far = clamp(length(fwidth(p)) / 0.05, 0.0, 1.0);
		float joint = smoothstep(0.004, 0.012, min(edge.x, edge.y));
		color *= mix(mix(0.62, 1.0, joint) * (0.88 + 0.2 * hash(cell)), 0.93, far);
		shine = mix(shine + 0.1, shine - 0.12 * hash(cell + 3.0), joint);
	}
	ALBEDO = color;
	ROUGHNESS = clamp(shine + (0.5 - dirt) * 0.3, 0.15, 1.0);
	SPECULAR = 0.45;
}
