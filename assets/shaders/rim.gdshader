// Red light at the edges of the screen: one of your houses is in trouble.
shader_type canvas_item;

uniform float amount = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = smoothstep(0.9, 1.5, length(p * vec2(0.95, 1.0)));
	COLOR = vec4(1.0, 0.16, 0.10, edge * amount * (0.5 + 0.2 * sin(TIME * 7.0)));
}
