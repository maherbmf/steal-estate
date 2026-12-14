# Smooth toy-like shapes with vertex colours, gathered into one mesh per moving part, plus the few
# shared materials (glossy paint, matte cloth, metal and a thin ink outline). Used by the
# characters and the loose items. Cosmetic only. Preload by path; it has no class_name.
extends RefCounted

## Material kinds. A trailing "_o" adds the ink outline.
const GLOSS: StringName = &"gloss_o"
const GLOSS_FLAT: StringName = &"gloss"
const MATTE: StringName = &"matte_o"
const MATTE_FLAT: StringName = &"matte"
const WEAVE: StringName = &"weave_o"
const METAL: StringName = &"metal_o"
const METAL_FLAT: StringName = &"metal"
const CLOTH: StringName = &"cloth2"
## Cloth that does not flutter, on a closed shape.
const CLOTH_FLAT: StringName = &"wool"
const GLINT: StringName = &"glint"

const INK: Color = Color("17203a")
## The thick cartoon line round each character; off for the semi-realistic look.
const OUTLINES: bool = false

const PAINT_SHADER: String = "
shader_type spatial;
render_mode %s;
// UV.x picks the material: glazed ceramic, matte, burlap, brushed metal, cloth. One surface can
// then hold them all.
const float ROUGH[5] = {0.34, 0.7, 0.95, 0.42, 0.92};
const float METALNESS[5] = {0.0, 0.0, 0.0, 0.9, 0.0};
const float COAT[5] = {0.35, 0.0, 0.0, 0.1, 0.0};
const float THREADS[5] = {0.0, 0.0, 1.0, 0.0, 0.55};
instance uniform float flutter = 0.0;
varying vec3 local_at;
varying vec3 local_n;

float hash(float x) {
	return fract(sin(x * 91.7) * 43758.5453);
}

float hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float blotch(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	local_at = VERTEX;
	local_n = NORMAL;
	float loose = 1.0 - COLOR.a;
	VERTEX.z += sin(TIME * 11.0 + VERTEX.y * 9.0 + VERTEX.x * 6.0) * loose * (0.012 + flutter * 0.07);
}

void fragment() {
	int finish = int(UV.x + 0.5);
	vec3 tint = pow(COLOR.rgb, vec3(2.2));
	vec3 weight = pow(abs(normalize(local_n)), vec3(4.0));
	weight /= weight.x + weight.y + weight.z;
	vec3 at = local_at * 2.2;
	// Stitched cloth: a soft drawn weave, strong enough to see up close only.
	vec2 cloth = (at.xy * weight.z + at.zy * weight.x + at.xz * weight.y) * 42.0;
	float fade = clamp(1.0 - length(fwidth(cloth)) * 0.6, 0.0, 1.0);
	float thread = sin(cloth.x) * sin(cloth.y);
	tint *= 1.0 + thread * 0.10 * fade * THREADS[finish];
	float rough = ROUGH[finish];
	if (finish == 3) {
		// Brushing: fine horizontal streaks in the shine.
		float streak = hash(floor(local_at.y * 420.0));
		rough += (streak - 0.5) * 0.16;
		tint *= 0.98 + 0.04 * streak;
	}
	// Years on the job: darker patches, duller where hands and walls have rubbed.
	float worn = blotch(local_at * 7.0) * 0.65 + blotch(local_at * 23.0) * 0.35;
	tint *= 0.78 + 0.34 * worn;
	rough += (0.5 - worn) * 0.35;
	ALBEDO = tint;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	METALLIC = METALNESS[finish];
	CLEARCOAT = COAT[finish];
	CLEARCOAT_ROUGHNESS = 0.04;
}
"

const OUTLINE_SHADER: String = "
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float width = 0.011;

void vertex() {
	float away = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	VERTEX += NORMAL * width * clamp(away / 7.0, 1.0, 2.6);
	// Shapes without an ink line are folded away to nothing.
	if (UV.y < 0.5) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	ALBEDO = vec3(0.012, 0.015, 0.04);
}
"

## Merged surfaces: paint without and with the ink pass.
const PAINT: StringName = &"paint"
const PAINT_INKED: StringName = &"paint_inked"
const FINISHES: Dictionary = {"gloss": 0.0, "matte": 1.0, "weave": 2.0, "metal": 3.0, "cloth2": 4.0, "wool": 4.0}


class Surface:
	var vertex: PackedVector3Array = PackedVector3Array()
	var normal: PackedVector3Array = PackedVector3Array()
	var color: PackedColorArray = PackedColorArray()
	var finish: PackedVector2Array = PackedVector2Array()
	var index: PackedInt32Array = PackedInt32Array()
	var inked: bool = false


static var _materials: Dictionary = {}

var _surfaces: Dictionary = {}


static func material(kind: StringName) -> Material:
	if not _materials.has(kind):
		_materials[kind] = _make(kind)
	return _materials[kind]


static func _make(kind: StringName) -> Material:
	if kind == GLINT:
		var glint: StandardMaterial3D = StandardMaterial3D.new()
		glint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glint.vertex_color_use_as_albedo = true
		glint.vertex_color_is_srgb = true
		return glint
	var shader: Shader = Shader.new()
	var mode: String = "cull_disabled" if kind == CLOTH else "cull_back"
	shader.code = PAINT_SHADER % mode
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = shader
	if kind == PAINT_INKED and OUTLINES:
		var ink: Shader = Shader.new()
		ink.code = OUTLINE_SHADER
		var outline: ShaderMaterial = ShaderMaterial.new()
		outline.shader = ink
		paint.next_pass = outline
	return paint


## Adds indexed triangles. The winding is fixed up to face along the vertex normals.
func add(kind: StringName, points: PackedVector3Array, normals: PackedVector3Array,
		indices: PackedInt32Array, color: Color, at: Transform3D = Transform3D.IDENTITY,
		weights: PackedFloat32Array = PackedFloat32Array()) -> void:
	var key: StringName = kind if kind == CLOTH or kind == GLINT else PAINT
	var data: Surface = _surfaces.get(key)
	if data == null:
		data = Surface.new()
		_surfaces[key] = data
	var inked: bool = String(kind).ends_with("_o")
	data.inked = data.inked or inked
	var finish: Vector2 = Vector2(FINISHES.get(String(kind).trim_suffix("_o"), 0.0), 1.0 if inked else 0.0)
	var first: int = data.vertex.size()
	var turn: Basis = at.basis.inverse().transposed()
	for i: int in points.size():
		data.vertex.append(at * points[i])
		data.normal.append((turn * normals[i]).normalized())
		data.color.append(Color(color, 1.0 - (weights[i] if i < weights.size() else 0.0)))
		data.finish.append(finish)
	for i: int in range(0, indices.size(), 3):
		var a: int = first + indices[i]
		var b: int = first + indices[i + 1]
		var c: int = first + indices[i + 2]
		var face: Vector3 = (data.vertex[b] - data.vertex[a]).cross(data.vertex[c] - data.vertex[a])
		if face.length_squared() < 1e-12:
			continue
		if face.dot(data.normal[a] + data.normal[b] + data.normal[c]) > 0.0:
			var swap: int = b
			b = c
			c = swap
		data.index.append(a)
		data.index.append(b)
		data.index.append(c)


static func _grid_indices(columns: int, rows: int) -> PackedInt32Array:
	var out: PackedInt32Array = PackedInt32Array()
	for row: int in rows - 1:
		for column: int in columns - 1:
			var a: int = row * columns + column
			out.append_array([a, a + 1, a + columns + 1, a, a + columns + 1, a + columns])
	return out


func ball(kind: StringName, at: Vector3, radius: Vector3, color: Color, sides: int = 14, rings: int = 9,
		basis: Basis = Basis.IDENTITY) -> void:
	sides = sides * 8 / 5
	rings = rings * 8 / 5
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	for ring: int in rings + 1:
		var pitch: float = PI * ring / rings - PI * 0.5
		for side: int in sides + 1:
			var angle: float = TAU * side / sides
			var unit: Vector3 = Vector3(cos(pitch) * cos(angle), sin(pitch), cos(pitch) * sin(angle))
			points.append(unit * radius)
			normals.append((unit / radius).normalized())
	add(kind, points, normals, _grid_indices(sides + 1, rings + 1), color, Transform3D(basis, at))


## A box with rounded edges; `bevel` is the edge radius.
func box(kind: StringName, at: Vector3, size: Vector3, bevel: float, color: Color,
		basis: Basis = Basis.IDENTITY, steps: int = 3) -> void:
	var edge: float = minf(bevel, minf(size.x, minf(size.y, size.z)) * 0.5)
	var inner: Vector3 = size * 0.5 - Vector3.ONE * edge
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var columns: int = 4 * (steps + 1) + 1
	var rows: int = 2 * (steps + 1)
	for row: int in rows:
		var upper: bool = row > steps
		var pitch: float = PI * 0.5 * (float(row - steps - 1) / steps if upper else float(row) / steps - 1.0)
		for column: int in columns:
			var wrapped: int = column % (columns - 1)
			var quarter: int = wrapped / (steps + 1)
			var angle: float = PI * 0.5 * (quarter + float(wrapped % (steps + 1)) / steps)
			var unit: Vector3 = Vector3(cos(pitch) * cos(angle), sin(pitch), cos(pitch) * sin(angle))
			var corner: Vector3 = Vector3(1.0 if quarter == 0 or quarter == 3 else -1.0,
					1.0 if upper else -1.0, 1.0 if quarter < 2 else -1.0)
			points.append(corner * inner + unit * edge)
			normals.append(unit)
	var indices: PackedInt32Array = _grid_indices(columns, rows)
	for row: int in [0, rows - 1]:
		var base: int = row * columns
		var corners: Array[int] = []
		for quarter: int in 4:
			corners.append(base + quarter * (steps + 1))
		indices.append_array([corners[0], corners[1], corners[2], corners[0], corners[2], corners[3]])
	add(kind, points, normals, indices, color, Transform3D(basis, at))


## Spins a profile of (radius, height) points round the y axis.
func lathe(kind: StringName, at: Vector3, profile: PackedVector2Array, color: Color, sides: int = 20,
		basis: Basis = Basis.IDENTITY, pleats: int = 0, pleat_depth: float = 0.0) -> void:
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var last: int = profile.size() - 1
	sides = sides * 8 / 5
	for ring: int in profile.size():
		var tangent: Vector2 = (profile[mini(ring + 1, last)] - profile[maxi(ring - 1, 0)]).normalized()
		var out: Vector2 = Vector2(tangent.y, -tangent.x)
		for side: int in sides + 1:
			var angle: float = TAU * side / sides
			var flat: Vector3 = Vector3(cos(angle), 0, sin(angle))
			var wave: float = 1.0 + sin(angle * pleats) * pleat_depth * ring / maxf(last, 1.0)
			points.append(flat * profile[ring].x * wave + Vector3(0, profile[ring].y, 0))
			normals.append((flat * out.x + Vector3(0, out.y, 0)).normalized())
	add(kind, points, normals, _grid_indices(sides + 1, profile.size()), color, Transform3D(basis, at))


## A tube through `path`, thickness tapering from `start_radius` to `end_radius`, ends rounded.
func tube(kind: StringName, path: PackedVector3Array, start_radius: float, end_radius: float, color: Color,
		sides: int = 8, caps: bool = true) -> void:
	sides = sides * 8 / 5
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var last: int = path.size() - 1
	var side_axis: Vector3 = Vector3.ZERO
	for i: int in path.size():
		var along: Vector3 = (path[mini(i + 1, last)] - path[maxi(i - 1, 0)]).normalized()
		if side_axis == Vector3.ZERO:
			side_axis = along.cross(Vector3.RIGHT if absf(along.x) < 0.9 else Vector3.UP).normalized()
		side_axis = (side_axis - along * side_axis.dot(along)).normalized()
		var up_axis: Vector3 = along.cross(side_axis)
		var radius: float = lerpf(start_radius, end_radius, float(i) / maxf(last, 1.0))
		for side: int in sides + 1:
			var angle: float = TAU * side / sides
			var out: Vector3 = side_axis * cos(angle) + up_axis * sin(angle)
			points.append(path[i] + out * radius)
			normals.append(out)
	add(kind, points, normals, _grid_indices(sides + 1, path.size()), color)
	if caps:
		ball(kind, path[0], Vector3.ONE * start_radius, color, sides, 4)
		ball(kind, path[last], Vector3.ONE * end_radius, color, sides, 4)


static func curve(from: Vector3, control: Vector3, to: Vector3, steps: int = 6) -> PackedVector3Array:
	var out: PackedVector3Array = PackedVector3Array()
	for i: int in steps + 1:
		var t: float = float(i) / steps
		out.append(from.lerp(control, t).lerp(control.lerp(to, t), t))
	return out


## A ring (or part of one) lying in the basis' xy plane.
func ring(kind: StringName, at: Vector3, radius: float, thickness: float, color: Color,
		basis: Basis = Basis.IDENTITY, sides: int = 20, around: int = 8, arc: float = TAU) -> void:
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	for i: int in sides + 1:
		var angle: float = arc * i / sides
		var out: Vector3 = Vector3(cos(angle), sin(angle), 0)
		for j: int in around + 1:
			var turn: float = TAU * j / around
			var normal: Vector3 = out * cos(turn) + Vector3.BACK * sin(turn)
			points.append(out * radius + normal * thickness)
			normals.append(normal)
	add(kind, points, normals, _grid_indices(around + 1, sides + 1), color, Transform3D(basis, at))


## A flat outline pushed out to `depth` along the basis' z axis (badges, stars, seals).
func slab(kind: StringName, at: Vector3, outline: PackedVector2Array, depth: float, color: Color,
		basis: Basis = Basis.IDENTITY) -> void:
	var half: float = depth * 0.5
	var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	for face: float in [-1.0, 1.0]:
		var points: PackedVector3Array = PackedVector3Array()
		var normals: PackedVector3Array = PackedVector3Array()
		for point: Vector2 in outline:
			points.append(Vector3(point.x, point.y, half * face))
			normals.append(Vector3(0, 0, face))
		add(kind, points, normals, triangles, color, Transform3D(basis, at))
	var winding: float = -1.0 if Geometry2D.is_polygon_clockwise(outline) else 1.0
	for i: int in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var n: Vector2 = Vector2(b.y - a.y, a.x - b.x).normalized() * winding
		var normal: Vector3 = Vector3(n.x, n.y, 0)
		add(kind, PackedVector3Array([Vector3(a.x, a.y, -half), Vector3(b.x, b.y, -half),
				Vector3(b.x, b.y, half), Vector3(a.x, a.y, half)]),
				PackedVector3Array([normal, normal, normal, normal]),
				PackedInt32Array([0, 1, 2, 0, 2, 3]), color, Transform3D(basis, at))


## A free surface: `at_uv.call(u, v)` gives each point for u, v in 0..1. `weight` is how loose a
## point is for fluttering cloth.
func sheet(kind: StringName, at_uv: Callable, columns: int, rows: int, color: Color,
		facing: Vector3, weight: Callable = Callable()) -> void:
	var points: PackedVector3Array = PackedVector3Array()
	var normals: PackedVector3Array = PackedVector3Array()
	var weights: PackedFloat32Array = PackedFloat32Array()
	for row: int in rows + 1:
		for column: int in columns + 1:
			var u: float = float(column) / columns
			var v: float = float(row) / rows
			var point: Vector3 = at_uv.call(u, v)
			var du: Vector3 = (at_uv.call(minf(u + 0.01, 1.0), v) as Vector3) - (at_uv.call(maxf(u - 0.01, 0.0), v) as Vector3)
			var dv: Vector3 = (at_uv.call(u, minf(v + 0.01, 1.0)) as Vector3) - (at_uv.call(u, maxf(v - 0.01, 0.0)) as Vector3)
			var normal: Vector3 = du.cross(dv).normalized()
			if normal.dot(facing if facing != Vector3.ZERO else Vector3(point.x, 0, point.z)) < 0.0:
				normal = -normal
			points.append(point)
			normals.append(normal)
			if weight.is_valid():
				weights.append(weight.call(u, v))
	add(kind, points, normals, _grid_indices(columns + 1, rows + 1), color, Transform3D.IDENTITY, weights)


static func star(points: int, outer: float, inner: float) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in points * 2:
		var angle: float = PI * 0.5 + PI * i / points
		out.append(Vector2(cos(angle), sin(angle)) * (outer if i % 2 == 0 else inner))
	return out


static func disc(radius: float, sides: int = 16) -> PackedVector2Array:
	var out: PackedVector2Array = PackedVector2Array()
	for i: int in sides:
		out.append(Vector2(cos(TAU * i / sides), sin(TAU * i / sides)) * radius)
	return out


## The player symbols of Tokens.PLAYER_SYMBOLS as flat outlines, so colour is never the only cue.
static func symbol(index: int, size: float) -> PackedVector2Array:
	match index:
		0:
			return disc(size)
		1:
			return PackedVector2Array([Vector2(0, size * 1.1), Vector2(-size, -size * 0.7), Vector2(size, -size * 0.7)])
		2:
			return PackedVector2Array([Vector2(-size, -size) * 0.85, Vector2(size, -size) * 0.85,
					Vector2(size, size) * 0.85, Vector2(-size, size) * 0.85])
		3:
			return PackedVector2Array([Vector2(0, size * 1.2), Vector2(-size * 0.85, 0),
					Vector2(0, -size * 1.2), Vector2(size * 0.85, 0)])
		4:
			return star(5, size * 1.2, size * 0.55)
	var a: float = size * 0.36
	var b: float = size * 1.05
	return PackedVector2Array([Vector2(-a, b), Vector2(-a, a), Vector2(-b, a), Vector2(-b, -a), Vector2(-a, -a),
			Vector2(-a, -b), Vector2(a, -b), Vector2(a, -a), Vector2(b, -a), Vector2(b, a), Vector2(a, a), Vector2(a, b)])


func is_empty() -> bool:
	return _surfaces.is_empty()


## Turns everything added so far into one MeshInstance3D under `parent`, placed at `at`.
## Shapes are given in the space of `parent`'s own origin minus `at`.
func commit(parent: Node3D, at: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh: ArrayMesh = ArrayMesh.new()
	for kind: StringName in _surfaces:
		var data: Surface = _surfaces[kind]
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = data.vertex
		arrays[Mesh.ARRAY_NORMAL] = data.normal
		arrays[Mesh.ARRAY_COLOR] = data.color
		arrays[Mesh.ARRAY_TEX_UV] = data.finish
		arrays[Mesh.ARRAY_INDEX] = data.index
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var used: StringName = PAINT_INKED if kind == PAINT and (_surfaces[kind] as Surface).inked else kind
		mesh.surface_set_material(mesh.get_surface_count() - 1, material(used))
	var instance: MeshInstance3D = MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
	_surfaces.clear()
	return instance
