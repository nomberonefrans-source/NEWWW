extends RefCounted
## First-person geometry is baked once per moving assembly. Only immutable
## mesh resources are cached. No view nodes or gameplay objects are shared.
const FINISH := preload("res://actors/player/view/metal.gdshader")
const PAINT := 0
const GRIP := 1
const METAL := 2
const BRASS := 3
const INK := 4
const HOLE := 5
const GLASS := 6
const LIT := 7
const SHADOW := Color("081017")
const DARK := Color("1f2932")
const STEEL := Color("566474")
const ARMORED := Color("344451")
const EDGE := Color("a8b7bd")
const COPPER := Color("bd6538")
const GOLD := Color("e1a153")
const IVORY := Color("d5d0bd")
const CYAN := Color("52f6e0")
const HOT := Color("ff7934")
const AMBER := Color("ffce68")
const WHITE := Color("fff5ce")
const AXIS := Vector3.BACK
const _RANGE := 128

static var _library := {}
static var _metal: ShaderMaterial

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _attr := PackedVector2Array()
var _color := PackedColorArray()
var _index := PackedInt32Array()
var _pose := Transform3D.IDENTITY
var _base: Color
var _style: float

static func _material() -> ShaderMaterial:
	if _metal:
		return _metal
	var rng := RandomNumberGenerator.new()
	rng.seed = 4261
	var image := Image.create_empty(_RANGE, _RANGE, false, Image.FORMAT_RGBA8)
	for y in range(_RANGE):
		for x in range(_RANGE):
			image.set_pixel(x, y, Color(rng.randf(), 0.5, rng.randf()))
	for i in range(216):
		var origin := Vector2(rng.randi_range(0, 127), rng.randi_range(0, 127))
		var direction := Vector2.RIGHT.rotated(rng.randf_range(-0.41, 0.41) if i % 3 else rng.randf() * PI)
		var length := rng.randi_range(2, 16)
		var light := rng.randf_range(0.73, 1.0) if i % 2 else rng.randf_range(0.0, 0.19)
		for j in range(length):
			var point := Vector2i(origin + j * direction)
			var x := posmod(point.x, _RANGE)
			var y := posmod(point.y, _RANGE)
			var value := image.get_pixel(x, y)
			value.g = lerpf(light, 0.5, rng.randf_range(0.0, 0.45))
			image.set_pixel(x, y, value)
	image.generate_mipmaps()
	_metal = ShaderMaterial.new()
	_metal.shader = FINISH
	_metal.set_shader_parameter(&"mill", ImageTexture.create_from_image(image))
	return _metal

static func attach(parent: Node3D, label: String, paint: Callable, at := Vector3.ZERO) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.name = label
	if not _library.has(label):
		var press = load("res://actors/player/view/forge.gd").new()
		paint.call(press)
		_library[label] = press.finish()
	part.mesh = _library[label]
	part.position = at
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func finish() -> ArrayMesh:
	var channels := []
	channels.resize(Mesh.ARRAY_MAX)
	channels[Mesh.ARRAY_VERTEX] = _v
	channels[Mesh.ARRAY_NORMAL] = _n
	channels[Mesh.ARRAY_TEX_UV] = _uv
	channels[Mesh.ARRAY_TEX_UV2] = _attr
	channels[Mesh.ARRAY_COLOR] = _color
	channels[Mesh.ARRAY_INDEX] = _index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, channels)
	mesh.surface_set_material(0, _material())
	return mesh

func _prepare(tint: Color, style: int, basis: Basis, centre: Vector3) -> void:
	_pose = Transform3D(basis, centre)
	_base = tint
	_style = float(style)

func _vert(p: Vector3, n: Vector3, edge: float) -> void:
	_v.append(p)
	_n.append(n)
	var major := n.abs().max_axis_index()
	_uv.append(Vector2(p[(major + 1) % 3], p[(major + 2) % 3]))
	_attr.append(Vector2(_style, edge))
	_color.append(_base)

func _face(a: Vector3, b: Vector3, c: Vector3, d: Vector3, out: Vector3, edge := 0.0) -> void:
	var normal := (b - a).cross(c - a)
	if normal.length_squared() < 1.0e-17:
		return
	var flip := normal.dot(out) < 0.0
	normal = _pose.basis * normal.normalized() * (-1.0 if flip else 1.0)
	var i := _v.size()
	_vert(_pose * a, normal, edge)
	_vert(_pose * b, normal, edge)
	_vert(_pose * c, normal, edge)
	_index.append(i)
	_index.append(i + (1 if flip else 2))
	_index.append(i + (2 if flip else 1))
	if c != d:
		_vert(_pose * d, normal, edge)
		_index.append(i)
		_index.append(i + (2 if flip else 3))
		_index.append(i + (3 if flip else 2))

func block(at: Vector3, size: Vector3, color: Color, cut := 0.0, style := PAINT, rotation := Vector3.ZERO) -> void:
	_prepare(color, style, Basis.from_euler(rotation), at)
	var h := size * 0.5
	var inset := minf(cut, h[h.min_axis_index()] * 0.94)
	var inner := h - Vector3.ONE * inset
	for axis in range(3):
		var end := Vector3.ZERO
		end[axis] = h[axis]
		var along := Vector3.ZERO
		along[(axis + 1) % 3] = inner[(axis + 1) % 3]
		var across := Vector3.ZERO
		across[(axis + 2) % 3] = inner[(axis + 2) % 3]
		for side: int in [-1, 1]:
			var a := side * end
			_face(a - along - across, a + along - across, a + along + across, a - along + across, a)
			if inset > 0.0:
				for sign_: int in [-1, 1]:
					var b := a + along * sign_
					var c := b + (along.normalized() * sign_ - a.normalized()) * inset
					_face(b - across, c - across, c + across, b + across, b, 1.0)
	if inset > 0.0:
		for x: int in [-1, 1]:
			for y: int in [-1, 1]:
				for z: int in [-1, 1]:
					var p := inner * Vector3(x, y, z)
					var a := p + Vector3.RIGHT * (inset * x)
					var b := p + Vector3.UP * (inset * y)
					var c := p + AXIS * (inset * z)
					_face(a, b, c, c, p, 1.0)

func _ring(at: Vector3, radius: float, segments: int) -> PackedVector3Array:
	var points := PackedVector3Array()
	for i in range(segments):
		var a := (i + 0.5) * TAU / segments
		points.append(at + Vector3(cos(a), sin(a), 0) * radius)
	return points

func _strip(start: PackedVector3Array, end: PackedVector3Array, axis: Vector3,
		edge := 0.0, sign_ := 1.0) -> void:
	for i in range(start.size()):
		var j := (i + 1) % start.size()
		var away := axis if axis != Vector3.ZERO else (start[i] + start[j]).slide(AXIS) * sign_
		_face(start[i], start[j], end[j], end[i], away, edge)

func _cap(path: PackedVector3Array, axis: Vector3) -> void:
	for i in range(1, path.size() - 1):
		_face(path[0], path[i], path[i + 1], path[i + 1], axis)

func barrel(at: Vector3, radius: float, length: float, color: Color, style := METAL,
		axis := AXIS, segments := 12, bevel := 0.0, bore := 0.0) -> void:
	_prepare(color, style, Basis(Quaternion(AXIS, axis.normalized())), at)
	var cut := minf(bevel, minf(length * 0.47, (radius - bore) * 0.78))
	var height := AXIS * length * 0.5
	var start := _ring(-height + AXIS * cut, radius, segments)
	var end := _ring(height - AXIS * cut, radius, segments)
	_strip(start, end, Vector3.ZERO)
	if cut:
		var left := _ring(-height, radius - cut, segments)
		var right := _ring(height, radius - cut, segments)
		_strip(left, start, Vector3.ZERO, 1.0)
		_strip(end, right, Vector3.ZERO, 1.0)
		start = left
		end = right
	if bore > 0:
		var a := _ring(-height, bore, segments)
		var b := _ring(height, bore, segments)
		_strip(a, b, Vector3.ZERO, 0, -1)
		_strip(start, a, Vector3.FORWARD)
		_strip(end, b, AXIS)
	else:
		_cap(start, Vector3.FORWARD)
		_cap(end, AXIS)

func pin(start: Vector3, end: Vector3, radius: float, color: Color, style := METAL, n := 8) -> void:
	if start.distance_squared_to(end) > 0.00000001:
		barrel((start + end) * 0.5, radius, start.distance_to(end), color, style, end - start, n)

func hose(a: Vector3, b: Vector3, c: Vector3, d: Vector3, radius: float, tint: Color,
		style := GRIP, sections := 8, facets := 7) -> void:
	_prepare(tint, style, Basis.IDENTITY, Vector3.ZERO)
	var old := PackedVector3Array()
	var u := Vector3.ZERO
	var last := Vector3.ZERO
	for i in range(sections + 1):
		var t := float(i) / sections
		var pos := a.bezier_interpolate(b, c, d, t)
		var tangent := a.bezier_derivative(b, c, d, t).normalized()
		u = tangent.cross(Vector3.UP if absf(tangent.y) < 0.9 else AXIS).normalized() if i == 0 else u.slide(tangent).normalized()
		var v := tangent.cross(u)
		var next := PackedVector3Array()
		for j in range(facets):
			var angle := TAU * j / facets
			next.append(pos + radius * (u * cos(angle) + v * sin(angle)))
			if i > 0 and j > 0:
				_face(old[j - 1], old[j], next[j], next[j - 1], next[j] + next[j - 1] - pos * 2.0)
		if i > 0:
			_face(old[-1], old[0], next[0], next[-1], old[0] + old[-1] - last * 2.0)
		old = next
		last = pos

func bolt(at: Vector3, axis := AXIS, radius := 0.009) -> void:
	barrel(at, radius * 1.24, radius * 0.35, SHADOW, HOLE, axis, 8)
	barrel(at + axis * radius * 0.33, radius, radius * 0.54, EDGE, METAL, axis, 6)
	barrel(at + axis * radius * 0.61, radius * 0.49, radius * 0.035, DARK, HOLE, axis, 6)

func mark(at: Vector3, x: Vector3, y: Vector3, color: Color, style := INK) -> void:
	_prepare(color, style, Basis.IDENTITY, at)
	var a := (x + y) * 0.5
	var b := (x - y) * 0.5
	_face(-a, b, a, -b, x.cross(y))

func chevrons(at: Vector3, right: Vector3, up: Vector3, count: int, tint: Color) -> void:
	for i in range(count):
		var off := float(i) - (count - 1) * 0.5
		mark(at + right * off, right * 0.58, up + right * 0.6, tint)

func digits(value: String, at: Vector3, up: Vector3, right := Vector3.RIGHT, color := IVORY, style := INK) -> void:
	const LINES := [63, 6, 91, 79, 102, 109, 125, 7, 127, 111]
	var step := right.normalized() * up.length() * 0.55
	var tape := up * 0.159
	var slim := step * 0.295
	for i in range(value.length()):
		var p := at + step * 1.48 * (i - (value.length() - 1) * 0.5)
		var bits: int = LINES[value.unicode_at(i) - 48]
		for j in range(7):
			if not (bits & (1 << j)):
				continue
			if j in [0, 3, 6]:
				var off := 0.5 if j == 0 else (-0.5 if j == 3 else 0.0)
				mark(p + up * off, step, tape, color, style)
			else:
				var side := 1 if j < 3 else -1
				var h := 0.25 if j in [1, 5] else -0.25
				mark(p + step * side * 0.5 + up * h, slim, up * 0.43, color, style)

func dial(at: Vector3, r: float, face := IVORY, ink := SHADOW) -> void:
	barrel(at, r * 1.11, r * 0.55, DARK, GRIP, AXIS, 20, r * 0.09)
	barrel(at + AXIS * r * 0.27, r * 1.05, r * 0.17, GOLD, BRASS, AXIS, 24, r * 0.05, r * 0.88)
	barrel(at + AXIS * r * 0.27, r * 0.9, r * 0.06, face, INK, AXIS, 24)
	for i in range(21):
		var angle := lerpf(-2.23, 2.23, float(i) / 20)
		var dir := Vector3.UP.rotated(AXIS, angle)
		var primary := i % 4 == 0
		var h := 0.255 if primary else 0.128
		mark(at + (AXIS * 0.314 + dir * (0.83 - h * 0.5)) * r, dir.cross(AXIS) * r * (0.076 if primary else 0.046),
				dir * h * r, HOT if i < 4 else ink)
	chevrons(at + (AXIS * 0.321 + Vector3.DOWN * 0.53) * r, Vector3.RIGHT * r * 0.18, Vector3.UP * r * 0.144, 3, ink)

func needle(r: float) -> void:
	block(Vector3.UP * r * 0.25, Vector3(0.11, 1.04, 0.06) * r, Color("da3324"), 0, INK)
	barrel(AXIS * r * 0.05, r * 0.128, r * 0.13, DARK, METAL, AXIS, 10)

# Hollow frusta share a rim with the following section of a turned profile.
# This makes the bellows fold on a continuous surface, not through stacked caps.
func taper(at: Vector3, from_radius: float, to_radius: float, length: float, color: Color,
		style := METAL, axis := AXIS, segments := 16) -> void:
	_prepare(color, style, Basis(Quaternion(AXIS, axis.normalized())), at)
	var end := AXIS * length * 0.5
	_strip(_ring(-end, from_radius, segments), _ring(end, to_radius, segments), Vector3.ZERO)
