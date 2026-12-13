// World-mapped PBR surface for the city's merged meshes. No shape needs texture coordinates: each
// flat face is projected along its own plane. Vertex colour tints the texture.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_tex : hint_roughness_r, repeat_enable, filter_linear_mipmap_anisotropic;
// Texture repeats per metre.
uniform float tiling = 0.5;
// 0 keeps only the light and dark of the texture, 1 keeps its own colours too.
uniform float hue_keep = 0.0;
// 1 divided by the texture's mean linear brightness, so the tint comes out as asked.
uniform float gain = 1.0;
uniform float contrast = 1.0;
uniform float bump = 1.0;
uniform float rough_low = 0.0;
uniform float rough_high = 1.0;
uniform float metallic_value = 0.0;
// 0 none, 1 brickwork, 2 paving slabs.
uniform int pattern = 0;
uniform float grime = 1.0;

varying vec3 world_at;
varying vec3 world_n;
varying vec3 tint;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	world_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	tint = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 n = normalize(world_n);
	vec3 t = abs(n.y) > 0.98 ? vec3(1.0, 0.0, 0.0) : normalize(cross(vec3(0.0, 1.0, 0.0), n));
	vec3 up = cross(n, t);
	vec2 uv = vec2(dot(world_at, t), -dot(world_at, up));
	vec2 at = uv * tiling;
	vec3 tex = texture(albedo_tex, at).rgb;
	float lum = dot(tex, vec3(0.2126, 0.7152, 0.0722));
	vec3 detail = mix(vec3(lum), tex, hue_keep) * gain;
	detail = max(mix(vec3(1.0), detail, contrast), vec3(0.0));
	vec3 color = tint * detail;
	vec3 m = vec3(texture(normal_tex, at).rg * 2.0 - 1.0, 0.0);
	m.xy *= bump;
	float rough = mix(rough_low, rough_high, texture(rough_tex, at).r);
	if (pattern > 0) {
		vec2 cell = pattern == 1 ? vec2(0.225, 0.075) : vec2(0.9, 0.6);
		float joint = pattern == 1 ? 0.006 : 0.005;
		vec2 g = uv / cell;
		float row = floor(g.y);
		g.x += 0.5 * mod(row, 2.0);
		vec2 id = vec2(floor(g.x), row);
		vec2 f = fract(g);
		vec2 edge = min(f, 1.0 - f) * cell;
		float near = min(edge.x, edge.y);
		float width = max(fwidth(uv.y), fwidth(uv.x));
		float mortar = 1.0 - smoothstep(joint - width, joint + width, near);
		// Far away the joints average out instead of shimmering.
		float far = clamp(width / cell.y * 1.6 - 0.2, 0.0, 1.0);
		float shade = hash(id);
		vec3 brick = color * (pattern == 1 ? mix(0.62, 1.3, shade) : mix(0.86, 1.1, shade));
		if (pattern == 1 && hash(id + 17.0) > 0.9) {
			brick *= vec3(0.6, 0.55, 0.6);
		}
		vec3 gap = pattern == 1 ? vec3(0.36, 0.33, 0.29) : color * 0.45;
		color = mix(mix(brick, gap, mortar), mix(color, gap, pattern == 1 ? 0.18 : 0.02), far);
		rough = mix(rough, 0.95, mortar);
		// Rounded edges catch the light.
		vec2 slope = (1.0 - smoothstep(vec2(joint * 0.5), vec2(joint * 2.2), edge)) * sign(f - 0.5);
		m.xy += vec2(slope.x, -slope.y) * 0.6 * (1.0 - far);
	}
	// Large soft patches hide the repeat; walls are dirtier near the ground.
	float patches = dot(texture(albedo_tex, at * 0.13 + vec2(0.37, 0.11)).rgb, vec3(0.333)) * gain;
	color *= mix(1.0, clamp(patches, 0.6, 1.35), 0.45 * grime);
	if (abs(n.y) < 0.5) {
		float splash = 1.0 - smoothstep(0.0, 1.3, world_at.y + (patches - 1.0) * 0.8);
		float streak = hash(vec2(floor(uv.x * 7.0), 3.0));
		color *= 1.0 - grime * (0.34 * splash * step(-0.05, world_at.y) + 0.05 * streak);
	}
	m.z = sqrt(max(1.0 - dot(m.xy, m.xy), 0.05));
	vec3 wn = normalize(t * m.x + up * m.y + n * m.z);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = color;
	ROUGHNESS = clamp(rough, 0.04, 1.0);
	METALLIC = metallic_value;
}
