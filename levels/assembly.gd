class_name Assembly
extends RefCounted
## Batches primitive parts by shape and finish, keeping separate pivots for moving pieces.

const STEEL_SHADER := preload("res://levels/finish/enamel.gdshader")
const PATINA := preload("res://levels/finish/patina.png")
static var _materials := {}
const FONT := preload("res://third_party/fonts/RussoOne-Regular.ttf")
const INK := Color("10202b")
const DARK := Color("08141f")
const STEEL := Color("304953")
const STEEL_2 := Color("50717c")
const EDGE := Color("88a4a8")
const BONE := Color("e8d9ab")
const COPPER := Color("af603d")
const ORANGE := Color("ef8850")
const TEAL := Color("62eadc")
const GOLD := Color("ffd04c")
const WARM := Color("fff3cb")
const WHITE := Color("f4f8f5")
const RED := Color("f05143")

enum Shape { BOX, PIPE, BALL }
var root: Node3D
var _batches := {}

func _init(node: Node3D) -> void:
	root = node

static func pivot(parent: Node3D, label: String, at := Vector3.ZERO) -> Node3D:
	var part := Node3D.new()
	part.name = label
	part.position = at
	parent.add_child(part, true)
	return part

func _add(kind: Shape, at: Vector3, size: Vector3, color: Color, glow: bool, axes: Basis) -> void:
	var key := kind + (3 if glow else 0)
	if not _batches.has(key):
		_batches[key] = []
	var pose := Transform3D(axes * Basis.from_scale(size), at)
	_batches[key].append([pose, color])

func box(at: Vector3, size: Vector3, color: Color, glow := false, rot := Vector3.ZERO) -> void:
	_add(Shape.BOX, at, size, color, glow, Basis.from_euler(rot))

func cylinder(at: Vector3, radius: float, length: float, color: Color,
		axis := Vector3.UP, glow := false) -> void:
	var rotation := Basis(Quaternion(Vector3.UP, axis.normalized()))
	_add(Shape.PIPE, at, Vector3(2 * radius, length, 2 * radius), color, glow, rotation)

func rod(a: Vector3, b: Vector3, radius: float, color: Color, glow := false) -> void:
	if not a.is_equal_approx(b):
		cylinder((a + b) * 0.5, radius, a.distance_to(b), color, b - a, glow)

func ball(at: Vector3, size: Vector3, color: Color, glow := false) -> void:
	_add(Shape.BALL, at, size, color, glow, Basis.IDENTITY)

func arc(at: Vector3, radius: float, width: float, depth: float, color: Color,
		glow := false, gap := 0.0, pieces := 32) -> void:
	var angle := (TAU - gap) / pieces
	var length := (radius + 0.5 * width) * 2.0 * tan(angle * 0.5)
	for i in range(pieces):
		var t := (i + 0.5) * angle + 0.5 * gap
		var p := at + radius * Vector3(sin(t), cos(t), 0)
		box(p, Vector3(length, width, depth), color, glow, Vector3(0, 0, -t))

func sign_text(key: String, at: Vector3, size: float, color: Color, rot := Vector3.ZERO) -> Label3D:
	var label := Label3D.new()
	label.font = FONT
	label.font_size = 96
	label.pixel_size = size / 96.0
	label.outline_size = 0
	label.text = key
	label.modulate = color
	label.position = at
	label.rotation = rot
	label.double_sided = false
	label.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
	root.add_child(label)
	return label

static func _material(key: int) -> Material:
	if _materials.has(key):
		return _materials[key]
	if key >= 3:
		var glow := StandardMaterial3D.new()
		glow.vertex_color_use_as_albedo = true
		glow.vertex_color_is_srgb = true
		glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		glow.albedo_color = Color(1.78, 1.78, 1.78)
		_materials[key] = glow
	else:
		var metal := ShaderMaterial.new()
		metal.shader = STEEL_SHADER
		metal.set_shader_parameter("stock", key)
		metal.set_shader_parameter("patina", PATINA)
		_materials[key] = metal
	return _materials[key]

func finish(cast := false) -> void:
	for key: int in _batches:
		var mesh: PrimitiveMesh
		match key % 3:
			Shape.BOX:
				mesh = BoxMesh.new()
			Shape.PIPE:
				var tube := CylinderMesh.new()
				tube.height = 1
				tube.radial_segments = 20
				mesh = tube
			Shape.BALL:
				var sphere := SphereMesh.new()
				sphere.radial_segments = 16
				sphere.rings = 8
				mesh = sphere
		mesh.material = _material(key)
		var parts: Array = _batches[key]
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.use_colors = true
		batch.mesh = mesh
		batch.instance_count = parts.size()
		for i in range(parts.size()):
			batch.set_instance_transform(i, parts[i][0])
			batch.set_instance_color(i, parts[i][1])
		var instance := MultiMeshInstance3D.new()
		instance.multimesh = batch
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast and key < 3 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(instance)
	_batches.clear()

static func pane(parent: Node3D, at: Vector3, size: Vector3, tint: Color) -> void:
	var plane := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.roughness = 0.22
	material.metallic = 0.3
	mesh.material = material
	plane.mesh = mesh
	plane.position = at
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(plane)
