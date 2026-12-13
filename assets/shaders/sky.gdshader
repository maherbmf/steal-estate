// Painted sky: soft clouds, distant hills and a warm sun. `rush` turns it to evening.
shader_type sky;

uniform float rush = 0.0;
uniform float room = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);
	vec3 top = mix(vec3(0.24, 0.48, 0.85), vec3(0.20, 0.14, 0.40), rush);
	vec3 mid = mix(vec3(0.55, 0.76, 0.96), vec3(0.80, 0.42, 0.45), rush);
	vec3 low = mix(vec3(0.99, 0.90, 0.76), vec3(1.00, 0.64, 0.36), rush);
	vec3 color = mix(low, mid, smoothstep(0.0, 0.2, up));
	color = mix(color, top, smoothstep(0.2, 0.8, up));
	vec2 cloud_at = d.xz / (up + 0.18) * 1.4 + vec2(TIME * 0.004, 0.0);
	float cloud = smoothstep(0.5, 0.78, fbm(cloud_at)) * smoothstep(0.02, 0.16, up);
	color = mix(color, mix(vec3(1.0, 0.98, 0.94), vec3(1.0, 0.72, 0.62), rush), cloud * 0.92);
	if (LIGHT0_ENABLED) {
		float sun = max(dot(d, LIGHT0_DIRECTION), 0.0);
		color += vec3(1.0, 0.8, 0.5) * pow(sun, 16.0) * 0.35 + vec3(1.0, 0.92, 0.75) * smoothstep(0.9995, 0.9998, sun) * 3.0;
	}
	float angle = atan(d.z, d.x);
	float far_hill = 0.045 + 0.035 * fbm(vec2(angle * 3.0, 1.0));
	float near_hill = 0.015 + 0.040 * fbm(vec2(angle * 5.0, 7.0));
	if (d.y < far_hill) {
		color = mix(mix(vec3(0.56, 0.68, 0.66), vec3(0.42, 0.30, 0.46), rush), low, 0.25);
	}
	if (d.y < near_hill) {
		color = mix(vec3(0.45, 0.62, 0.40), vec3(0.30, 0.22, 0.34), rush);
	}
	if (d.y < -0.01) {
		color = vec3(0.45, 0.44, 0.38);
	}
	if (room > 0.5) {
		// A bedroom around the desk: striped wallpaper, one big window and a shelf.
		float stripe = step(0.5, fract(angle * 7.0));
		vec3 wall = mix(vec3(0.86, 0.74, 0.62), vec3(0.82, 0.68, 0.57), stripe);
		wall = mix(wall, wall * vec3(0.85, 0.55, 0.55), rush);
		wall = mix(wall, vec3(0.95, 0.90, 0.80), smoothstep(0.45, 0.9, up));
		float side = abs(angle + 0.9);
		if (side < 0.62 && d.y > 0.09 && d.y < 0.52) {
			bool frame = side > 0.57 || side < 0.02 || d.y < 0.11 || d.y > 0.50 || abs(d.y - 0.31) < 0.008;
			vec3 glass = mix(mix(vec3(0.62, 0.80, 0.97), vec3(1.0, 0.6, 0.4), rush), vec3(1.0), cloud * 0.8);
			wall = frame ? vec3(0.98, 0.96, 0.90) : glass;
		}
		if (d.y > 0.20 && d.y < 0.215 && abs(angle - 2.0) < 0.8) {
			wall = vec3(0.45, 0.28, 0.18);
		}
		color = d.y < -0.01 ? vec3(0.33, 0.22, 0.16) : wall;
	}
	COLOR = color;
}
