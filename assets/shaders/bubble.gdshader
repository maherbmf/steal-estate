// The shield of the Nope card: only its edge shows, with slow bands of light.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;

uniform vec3 tint : source_color = vec3(1.0, 0.72, 0.28);
varying vec3 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float band = 0.75 + 0.25 * sin(at.y * 9.0 - TIME * 3.0);
	ALBEDO = tint * (edge * band * 0.95 + 0.02);
}
