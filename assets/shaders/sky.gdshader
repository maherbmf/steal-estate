// Photographed sky with a hazy skyline along the horizon. `rush` turns it to evening and `room`
// swaps it for the bedroom around the desk.
shader_type sky;

uniform sampler2D panorama : source_color, filter_linear, repeat_enable;
uniform float turn = 0.2;
uniform float rush = 0.0;
uniform float room = 0.0;

float hash(float x) {
	return fract(sin(x * 91.7) * 43758.5453);
}

void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);
	vec2 uv = vec2(fract(SKY_COORDS.x + turn), SKY_COORDS.y);
	// The sun in the photograph is far brighter than the directional light needs it to be.
	vec3 color = min(textureLod(panorama, uv, 0.0).rgb, vec3(7.0));
	vec3 evening = color * vec3(1.05, 0.62, 0.48) + vec3(0.20, 0.07, 0.05) * (1.0 - up);
	color = mix(color, evening, rush);
	float angle = atan(d.z, d.x);
	float haze = 1.0 - smoothstep(0.0, 0.09, abs(d.y));
	vec3 mist = mix(vec3(0.55, 0.60, 0.66), vec3(0.60, 0.34, 0.26), rush);
	color = mix(color, mist, haze * 0.6);
	float block = floor(angle * 38.0);
	float roof = 0.02 + 0.055 * hash(block) * hash(floor(angle * 9.0) + 5.0);
	if (d.y < roof) {
		color = mix(mist, vec3(0.20, 0.22, 0.25), 0.45 + 0.2 * hash(block + 1.0));
	}
	if (d.y < -0.01) {
		color = vec3(0.16, 0.15, 0.135);
	}
	if (room > 0.5) {
		float stripe = step(0.5, fract(angle * 7.0));
		vec3 wall = mix(vec3(0.62, 0.50, 0.38), vec3(0.55, 0.43, 0.32), stripe);
		wall = mix(wall, wall * vec3(0.85, 0.55, 0.55), rush);
		wall = mix(wall, vec3(0.80, 0.76, 0.68), smoothstep(0.45, 0.9, up));
		float side = abs(angle + 0.9);
		if (side < 0.62 && d.y > 0.09 && d.y < 0.52) {
			bool frame = side > 0.57 || side < 0.02 || d.y < 0.11 || d.y > 0.50 || abs(d.y - 0.31) < 0.008;
			vec3 outside = min(textureLod(panorama, vec2(fract(angle), 0.45 - d.y * 0.4), 0.0).rgb, vec3(3.0)) * 1.6;
			wall = frame ? vec3(0.85, 0.83, 0.78) : mix(outside, vec3(1.0, 0.5, 0.3), rush * 0.6);
		}
		if (d.y > 0.20 && d.y < 0.215 && abs(angle - 2.0) < 0.8) {
			wall = vec3(0.17, 0.09, 0.05);
		}
		color = d.y < -0.01 ? vec3(0.11, 0.07, 0.045) : wall;
	}
	COLOR = color;
}
