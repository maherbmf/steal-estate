// The lit windows of the town: rooms with people's things in them instead of plain yellow glass.
// The ground floor has shop windows with goods and a lamp; above, every window is a little different.
shader_type spatial;

uniform float night = 0.25;

varying vec3 at;
varying flat float house;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	at = VERTEX;
	vec3 stands = MODEL_MATRIX[3].xyz;
	house = hash(floor(stands.xz * 3.0));
}

void fragment() {
	vec3 color = COLOR.rgb;
	float warm = smoothstep(0.05, 0.4, color.r - color.b);
	float level = 1.0;
	vec3 tint = vec3(1.0);
	float across = at.x + house * 7.0;
	float soft = fwidth(at.x) + 0.015;
	if (at.y < 2.4 && at.y > 0.5) {
		// A lamp at the top, the back wall getting darker, and goods standing along the sill.
		float up = clamp((at.y - 0.7) / 1.6, 0.0, 1.0);
		float lamp = exp(-dot(vec2(fract(at.x / 1.25 + 0.5) - 0.5, (up - 0.92) * 1.1) * vec2(2.2, 2.0), vec2(fract(at.x / 1.25 + 0.5) - 0.5, (up - 0.92) * 1.1) * vec2(2.2, 2.0)) * 5.0);
		level = mix(0.34, 0.7, up) + 0.7 * lamp;
		float cell = floor(across / 0.27);
		float inside = abs(fract(across / 0.27) - 0.5) * 0.27;
		float tall = 0.12 + 0.34 * hash(vec2(cell, house * 91.0));
		float wide = 0.06 + 0.06 * hash(vec2(cell, 3.0));
		float goods = (1.0 - smoothstep(tall - soft * 0.6, tall + soft * 0.6, up)) * (1.0 - smoothstep(wide - soft, wide + soft, inside));
		float shelf = (1.0 - smoothstep(0.012, 0.012 + soft, abs(up - 0.56))) * 0.5;
		float stock = (1.0 - smoothstep(0.1, 0.1 + soft, abs(up - 0.63))) * step(0.35, hash(vec2(floor(across / 0.14), 9.0))) * (1.0 - smoothstep(0.045, 0.045 + soft, abs(fract(across / 0.14) - 0.5) * 0.14));
		level *= 1.0 - 0.72 * max(goods, max(shelf, stock * 0.75));
		tint = mix(vec3(1.0), vec3(1.0, 0.72, 0.5), max(goods, stock) * 0.7);
	} else if (color.b < 0.6) {
		vec2 cell = floor(vec2(at.x / 1.3 + 40.0, at.y / 1.9));
		float own = hash(cell + house * 57.0);
		level = 0.55 + 0.6 * own;
		// Some have a blind half down, some a cooler lamp.
		float drop = fract(at.y / 1.9);
		level *= own > 0.62 ? mix(0.55, 1.0, smoothstep(0.62, 0.58, drop)) : 1.0;
		tint = mix(vec3(1.0), vec3(1.0, 0.86, 0.72), hash(cell + 11.0 + house * 13.0));
	}
	ALBEDO = color * 0.5;
	EMISSION = color * tint * level * night * mix(0.12, 1.0, warm);
	ROUGHNESS = 0.16;
	SPECULAR = 0.6;
}
