// Painted sky: a soft gradient, a warm glow round the sun and slow puffy clouds.
shader_type sky;

uniform vec3 top : source_color = vec3(0.32, 0.62, 0.93);
uniform vec3 low : source_color = vec3(0.82, 0.93, 0.98);
uniform vec3 glow : source_color = vec3(1.0, 0.93, 0.78);
uniform vec3 cloud_lit : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cloud_dark : source_color = vec3(0.74, 0.82, 0.93);
uniform vec3 land : source_color = vec3(0.07, 0.06, 0.13);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031 + 0.013);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float puffs(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1) * 0.28 + noise(p * 4.3) * 0.17;
}

void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);
	vec3 color = mix(low, top, pow(up, 0.55));
	if (LIGHT0_ENABLED) {
		float near = max(dot(d, LIGHT0_DIRECTION), 0.0);
		color += glow * (pow(near, 6.0) * 0.22 + pow(near, 90.0) * 0.5);
		color = mix(color, glow * 2.4, smoothstep(0.9975, 0.9985, near));
	}
	// First stars, only where the sky is already dark.
	vec2 grid = d.xz / (d.y + 0.35) * 46.0;
	float star = step(0.985, hash(floor(grid))) * smoothstep(0.16, 0.02, length(fract(grid) - 0.5));
	color += star * smoothstep(0.25, 0.7, d.y) * 0.7;
	if (d.y > 0.02) {
		// The same clouds wrapped round, squeezed towards the horizon.
		vec2 p = d.xz / (d.y + 0.22) * 1.7 + vec2(TIME * 0.008, 3.0);
		float thick = puffs(p);
		float cover = smoothstep(0.52, 0.60, thick) * smoothstep(0.02, 0.16, d.y);
		float shade = smoothstep(0.50, 0.78, puffs(p + LIGHT0_DIRECTION.xz * 0.16));
		color = mix(color, mix(cloud_lit, cloud_dark, shade), cover * 0.92);
	}
	color = mix(color, land, smoothstep(0.0, -0.03, d.y));
	COLOR = color;
}
