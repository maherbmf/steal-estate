// Shutters down: steel slats round a house that nobody can pull out for a while.
shader_type spatial;
render_mode cull_disabled;

void fragment() {
	float slat = fract(UV.y * 14.0);
	float edge = smoothstep(0.0, 0.12, slat) * smoothstep(1.0, 0.82, slat);
	if (slat > 0.86) {
		discard;
	}
	ALBEDO = mix(vec3(0.20, 0.26, 0.36), vec3(0.62, 0.70, 0.80), edge);
	METALLIC = 0.5;
	ROUGHNESS = 0.35;
}
