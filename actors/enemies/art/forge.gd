extends RefCounted
## Riveted sheet metal, turned parts and hoses. Each moving part uses one
## surface, shared between all identical machines. No live node is cached.
const FINISH := preload("res://actors/enemies/art/marine_steel.gdshader")
const COAL := Color("101219")
const GUN := Color("242931")
const SLATE := Color("424a51")
const IRON := Color("869499")
const EDGE := Color("d1d3c7")
const BRASS := Color("d59146")
const BRONZE := Color("945334")
const DARK_RED := Color("701d19")
const RED := Color("cb3521")
const ORANGE := Color("f05827")
const BONE := Color("edcd98")
const BLACK := Color("070709")
# Alpha here encodes the self-lit fraction and never affects visibility.
const WHITE_HOT := Color("fff6cd00")
const HONEY := Color("ffb72d00")
const FIRE := Color("ff4a2600")
const EMBER := Color("ff31183f")
const ICE := Color("85edff00")

static var _meshes: Dictionary = {}
static var _coating: ShaderMaterial
var _vertices := PackedVector3Array()
var _normals := PackedVector3Array()
var _colors := PackedColorArray()
var _finish := PackedVector2Array()
var _index := PackedInt32Array()

static func part(parent: Node3D, key: StringName, draw: Callable, at := Vector3.ZERO) -> MeshInstance3D:
	if not _meshes.has(key):
		var batch = new()
		draw.call(batch)
		_meshes[key] = batch._build()
	var mesh := MeshInstance3D.new()
	mesh.name = key
	mesh.mesh = _meshes[key]
	mesh.position = at
	parent.add_child(mesh, true)
	return mesh

func _build() -> ArrayMesh:
	if not _coating:
		_coating = ShaderMaterial.new()
		_coating.shader = FINISH
		_coating.set_shader_parameter("patina", preload("res://levels/finish/patina.png"))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vertices
	arrays[Mesh.ARRAY_NORMAL] = _normals
	arrays[Mesh.ARRAY_COLOR] = _colors
	arrays[Mesh.ARRAY_TEX_UV] = _finish
	arrays[Mesh.ARRAY_INDEX] = _index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _coating)
	return mesh

func _face(vertices: PackedVector3Array, outside: Vector3, paint: Color, wear := 0.0,
		cap := PackedInt32Array()) -> void:
	var n := (vertices[1] - vertices[0]).cross(vertices[2] - vertices[0])
	if n.length_squared() < 1e-16:
		return
	n = n.normalized()
	if n.dot(outside) < 0.0:
		n = -n
	var start := _vertices.size()
	var finish := Vector2(1.0 - paint.a, wear)
	paint.a = 1
	_vertices.append_array(vertices)
	for i in range(vertices.size()):
		_normals.append(n)
		_colors.append(paint)
		_finish.append(finish)
	if cap.is_empty():
		for i in range(1, vertices.size() - 1):
			_triangle(start, start + i, start + i + 1, n)
	else:
		for i in range(0, cap.size(), 3):
			_triangle(start + cap[i], start + cap[i + 1], start + cap[i + 2], n)

func _triangle(a: int, b: int, c: int, n: Vector3) -> void:
	# Godot front faces use clockwise winding.
	var flip := (_vertices[b] - _vertices[a]).cross(_vertices[c] - _vertices[a]).dot(n) > 0
	_index.append(a)
	_index.append(c if flip else b)
	_index.append(b if flip else c)

func plate(at: Vector3, outline: PackedVector2Array, depth: float, paint: Color,
		bevel := 0.0, rot := Vector3.ZERO) -> void:
	# Extrusion along local Z with mitered, exposed lips on both ends.
	var basis := Basis.from_euler(rot)
	var border := PackedVector3Array()
	var rim := PackedVector3Array()
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	var n := outline.size()
	if Geometry2D.is_polygon_clockwise(outline):
		outline = outline.duplicate()
		outline.reverse()
	var inset := minf(bevel, depth * 0.42)
	for i in range(n):
		var p := outline[i]
		var before := (p - outline[i - 1]).normalized()
		var after := (outline[(i + 1) % n] - p).normalized()
		var bevel_vector := Vector2(before.y + after.y, -before.x - after.x)
		var h := p - bevel_vector * (inset / maxf(0.35, 1.0 + before.dot(after)))
		var top := at + basis * Vector3(h.x, h.y, 0)
		var outside := at + basis * Vector3(p.x, p.y, 0)
		front.append(top - basis.z * (depth * 0.5))
		back.append(top + basis.z * (depth * 0.5))
		border.append(outside - basis.z * (depth * 0.5 - inset))
		rim.append(outside + basis.z * (depth * 0.5 - inset))
	var triangles := Geometry2D.triangulate_polygon(outline)
	_face(front, -basis.z, paint, 0.0, triangles)
	_face(back, basis.z, paint, 0.0, triangles)
	for i in range(n):
		var j := (i + 1) % n
		var out := (border[j] - border[i]).cross(basis.z).normalized()
		_face([border[i], border[j], rim[j], rim[i]], out, paint)
		if inset > 0:
			_face([border[i], border[j], front[j], front[i]], out - basis.z, paint, 1.0)
			_face([rim[i], rim[j], back[j], back[i]], out + basis.z, paint, 1.0)

func box(at: Vector3, size: Vector3, paint: Color, cut := 0.0, rot := Vector3.ZERO, bevel := 0.0) -> void:
	var x := size.x * 0.5
	var y := size.y * 0.5
	var lip := minf(bevel, minf(x, y) * 0.47)
	var c := minf(cut, minf(x, y) * 0.88)
	var outline := PackedVector2Array()
	if c > 0:
		outline = [Vector2(-x + c, -y), Vector2(x - c, -y), Vector2(x, -y + c),
				Vector2(x, y - c), Vector2(x - c, y), Vector2(-x + c, y), Vector2(-x, y - c), Vector2(-x, -y + c)]
	else:
		outline = [Vector2(-x, -y), Vector2(x, -y), Vector2(x, y), Vector2(-x, y)]
	plate(at, outline, size.z, paint, lip, rot)

func beam(a: Vector3, b: Vector3, width: float, thickness: float, paint: Color, cut := 0.0) -> void:
	var axis := b - a
	if not axis.is_zero_approx():
		var angles := Basis(Quaternion(Vector3.BACK, axis.normalized())).get_euler()
		box((a + b) * 0.5, Vector3(width, thickness, axis.length()), paint, cut, angles)

func _circle(at: Vector3, x: Vector3, y: Vector3, radius: float, sides: int) -> PackedVector3Array:
	var result := PackedVector3Array()
	for i in range(sides):
		var t := TAU * i / sides
		result.append(at + (x * cos(t) + y * sin(t)) * radius)
	return result

func _wrap(a: PackedVector3Array, b: PackedVector3Array, origin: Vector3,
		paint: Color, wear := 0.0, inside := false) -> void:
	for i in range(a.size()):
		var j := (i + 1) % a.size()
		var dir := a[i] - origin
		_face([a[i], a[j], b[j], b[i]], -dir if inside else dir, paint, wear)

func tube(at: Vector3, radius: float, length: float, paint: Color, axis := Vector3.FORWARD,
		sides := 12, bevel := 0.0, end_radius := -1.0) -> void:
	var normal := axis.normalized()
	var basis := Basis(Quaternion(Vector3.BACK, normal))
	var near := at + normal * length * 0.5
	var far := at - normal * length * 0.5
	var r := radius if end_radius < 0 else end_radius
	var lip := minf(bevel, minf(length, minf(radius, r)) * 0.45)
	var front := _circle(near, basis.x, basis.y, r - lip, sides)
	var rear := _circle(far, basis.x, basis.y, radius - lip, sides)
	_face(front, normal, paint)
	_face(rear, -normal, paint)
	if lip > 0.0:
		var outer := _circle(near - normal * lip, basis.x, basis.y, r, sides)
		var inner := _circle(far + normal * lip, basis.x, basis.y, radius, sides)
		_wrap(front, outer, near, paint, 1.0)
		_wrap(rear, inner, far, paint, 1.0)
		_wrap(outer, inner, near - normal * lip, paint)
	else:
		_wrap(front, rear, near, paint)

func rod(a: Vector3, b: Vector3, radius: float, paint: Color, sides := 6) -> void:
	if not a.is_equal_approx(b):
		tube((a + b) * 0.5, radius, a.distance_to(b), paint, b - a, sides)

func ring(at: Vector3, radius: float, width: float, depth: float, paint: Color,
		axis := Vector3.FORWARD, sides := 16, gap := 0.0) -> void:
	var normal := axis.normalized()
	var basis := Basis(Quaternion(Vector3.BACK, normal))
	var h := normal * depth * 0.5
	var outer := radius + width * 0.5
	var inner := radius - width * 0.5
	for i in range(sides):
		var t := (TAU - gap) * i / sides + gap * 0.5
		var t2 := (TAU - gap) * (i + 1) / sides + gap * 0.5
		var d1 := basis.x * sin(t) + basis.y * cos(t)
		var d2 := basis.x * sin(t2) + basis.y * cos(t2)
		var x := at + d1 * outer
		var y := at + d2 * outer
		var a := at + d1 * inner
		var b := at + d2 * inner
		_face([x + h, y + h, b + h, a + h], normal, paint, 0.52)
		_face([x - h, y - h, b - h, a - h], -normal, paint)
		_face([x + h, y + h, y - h, x - h], d1, paint)
		_face([a + h, b + h, b - h, a - h], -d1, paint)
		if gap > 0:
			if i == 0: _face([x + h, a + h, a - h, x - h], x - y, paint)
			if i == sides - 1: _face([y + h, b + h, b - h, y - h], y - x, paint)

func hose(points: PackedVector3Array, radius: float, paint: Color, sides := 6) -> void:
	var previous := PackedVector3Array()
	var x := Vector3.RIGHT
	for i in range(points.size()):
		var next := points[mini(i + 1, points.size() - 1)]
		var old := points[maxi(i - 1, 0)]
		var normal := old.direction_to(next)
		if absf(normal.dot(x)) > 0.99:
			x = normal.cross(Vector3.UP).normalized()
		var y := normal.cross(x).normalized()
		x = y.cross(normal)
		var loop := _circle(points[i], x, y, radius, sides)
		if i > 0:
			_wrap(previous, loop, old, paint)
		previous = loop

func ram(start: Vector3, end: Vector3, radius: float, finish := RED) -> void:
	rod(start, end, radius * 0.57, IRON, 8)
	rod(start, start.lerp(end, 0.6), radius, finish, 8)
	rod(start.lerp(end, 0.56), start.lerp(end, 0.67), radius * 1.13, BRASS, 8)
	rod(start.lerp(end, 0.9), end, radius * 0.96, GUN, 8)

func rivets(at: Vector3, span: Vector3, count: int, radius := 0.018, axis := Vector3.FORWARD, finish := IRON) -> void:
	for i in range(count):
		var v := at + span * (float(i) / maxi(1, count - 1))
		tube(v, radius, radius * 0.65, finish, axis, 6)

func eye(radius: float, axis := Vector3.FORWARD) -> void:
	# The inner white ring is visible only while the actual hurt zone is open.
	tube(Vector3.ZERO, radius * 1.1, radius * 0.48, COAL, axis, 16)
	ring(axis * radius * 0.3, radius, radius * 0.13, radius * 0.17, BONE, axis, 16)
	tube(axis * radius * 0.25, radius * 0.88, radius * 0.27, HONEY, axis, 16)
	tube(axis * radius * 0.4, radius * 0.7, radius * 0.09, WHITE_HOT, axis, 16)
	tube(axis * radius * 0.45, radius * 0.32, radius * 0.18, BLACK, axis, 10)
	tube(axis * radius * 0.58, radius * 0.16, radius * 0.09, FIRE, axis, 8)
