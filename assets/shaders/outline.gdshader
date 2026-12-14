// The shop you are about to take: a paper-coloured line drawn round all its parts.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.93, 0.78);

void vertex() {
	// The same thickness on screen from near and far.
	float away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * clamp(away * 0.0055, 0.02, 0.09);
}

void fragment() {
	ALBEDO = tint * 1.1;
}
