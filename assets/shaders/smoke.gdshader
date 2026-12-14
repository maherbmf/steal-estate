// A puff of smoke: a soft ragged picture that always faces the camera. Tint and strength come from
// the vertex colour. "thin" lets whoever stands inside see out.
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_disabled;

uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
instance uniform float thin = 0.0;
varying float id;
varying float near_fade;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float big = length(MODEL_MATRIX[0].xyz);
	id = fract(float(INSTANCE_ID) * 0.618 + dot(at, vec3(0.013, 0.011, 0.017)));
	if (INSTANCE_ID == 0) {
		id = fract(dot(NODE_POSITION_WORLD, vec3(3.1, 1.7, 2.3)));
	}
	mat4 face = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], vec4(at, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * face;
	float turn = id * 6.28;
	VERTEX.xy = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy * big;
	NORMAL = vec3(0.0, 0.0, 1.0);
	near_fade = smoothstep(0.6, 2.4, -(MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).z);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float lumps = noise(UV * 3.5 + id * 40.0) * 0.6 + noise(UV * 8.0 - id * 17.0 + TIME * 0.12) * 0.4;
	float body = smoothstep(1.0, 0.25, length(p) + (lumps - 0.5) * 0.75) * smoothstep(1.0, 0.7, length(p));
	ALBEDO = COLOR.rgb * (0.72 + 0.42 * lumps + 0.12 * p.y);
	ROUGHNESS = 1.0;
	// Melts into the ground and walls instead of ending in a straight cut.
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(depths, SCREEN_UV).r, 1.0);
	body *= smoothstep(0.0, 0.9, VERTEX.z - behind.z / behind.w);
	ALPHA = body * COLOR.a * (1.0 - thin) * near_fade;
}
