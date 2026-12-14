// Windows and lamps: painted glass by day, lit from inside as the day goes.
shader_type spatial;

uniform float night = 0.25;

void fragment() {
	vec3 color = COLOR.rgb;
	ALBEDO = color * 0.8;
	// Warm panes light up, blue ones stay glass.
	float warm = smoothstep(0.05, 0.4, color.r - color.b);
	EMISSION = color * night * mix(0.12, 1.0, warm);
	ROUGHNESS = 0.2;
	SPECULAR = 0.6;
}
