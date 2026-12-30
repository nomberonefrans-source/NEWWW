extends RefCounted
## The intake, allotments and municipal baths share structural dimensions
## with Deck. Props stay on the real floor, tank, locker and bridge surfaces.
const A := preload("res://levels/assembly.gd")
const GLAZE := preload("res://levels/finish/glaze.gdshader")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const DARK := Color("0c1b23")
const CERAMIC := Color("dedec3")
const MARINE := Color("10415a")
const DEEP := Color("132e43")
const TEAL := Color("278085")
const CREAM := Color("e4bc77")
const CORAL := Color("c34b29")
const FRAME := Color("50392d")
const BLOOM := Color("b2d650")
const GLASS := Color("326b52")
const FERN := Color("47803e")
const RUBBER := Color("2f2c28")

var deck: Deck
var b: Assembly
var hinges: Array[Node3D] = []
var lamps: Array[Node3D] = []
var tenants: Node3D
var markers: Array[Node3D] = []
var jets: Node3D
var spoons: Array[Node3D] = []
var _rng := RandomNumberGenerator.new()

func build(space: Deck) -> void:
	deck = space
	_rng.seed = 149 + deck.key.unicode_at(deck.key.length() - 1)
	b = A.new(A.pivot(space.geometry, "MunicipalWorks"))
	for part in deck.pieces:
		if part.parent == deck.assistance:
			_extension(part)
		elif part.parent == deck.geometry:
			var at: Vector3 = part.centre
			var dims: Vector3 = part.size
			match part.kind:
				&"DECK":
					if deck.key.left(3) in ["L06", "R2"]:
						_tiles(at, dims)
				&"TILE": _tiles(at, dims)
				&"LOCKERS": _lockers(at, dims)
				&"VENT": _intake(at, dims)
				&"GLASS": _greenhouse(at, dims)
				&"GARDEN": _allotment(at, dims)
				&"TANK": _water_tower(at, dims)
				&"TABLE": _desk(at, dims)
	match deck.key.left(3):
		"L04": _ventilation()
		"L05": _nursery()
		"L06", "R2": _baths()
	b.finish(true)

func sync(tick: int, op: Operation) -> void:
	for i in range(hinges.size()):
		hinges[i].rotation.z = tick * (0.019 if i % 2 else -0.023)
	for i in range(markers.size()):
		markers[i].visible = op.contacts > i
	for i in range(lamps.size()):
		lamps[i].visible = op.contacts == i
	for i in range(spoons.size()):
		var spoon := spoons[i]
		var fall := (tick + i * 27) % 101
		spoon.position.y = deck.height - 0.0029 * fall * fall
		spoon.rotation.z = tick * (0.083 if i % 2 else -0.123)
		spoon.rotation.x = tick * 0.064 + i
		if fall == 0:
			spoon.reset_physics_interpolation()
	if tenants:
		tenants.visible = deck.opened
	if jets:
		jets.visible = deck.opened
		jets.position.y = fmod(tick * 0.024, 2.1)

func _extension(part: Dictionary) -> void:
	var at: Vector3 = part.centre
	var size: Vector3 = part.size
	var steps := A.new(deck.assistance)
	steps.box(at, size, A.STEEL)
	var top := at + Y * (size.y * 0.5 + 0.013)
	var count := roundi(size.z / 0.47)
	for j in range(count):
		var d := size.z / count
		var p := top + Z * ((j + 0.5) * d - size.z * 0.5)
		steps.box(p, Vector3(size.x - 0.14, 0.03, d - 0.052), A.EDGE if j % 2 else A.STEEL_2)
	for s: int in [-1, 1]:
		steps.box(top + X * s * (size.x * 0.5 - 0.112), Vector3(0.12, 0.03, size.z), A.TEAL, true)
		steps.box(top + Z * s * (size.z * 0.5 - 0.049), Vector3(size.x - 0.28, 0.065, 0.11), A.WARM, true)
	steps.finish()

func _fan(at: Vector3, r: float) -> void:
	b.cylinder(at - Z * 0.23, r + 0.23, 0.424, RUBBER, Z)
	b.cylinder(at - Z * 0.026, r * 0.961, 0.082, Color("62382c"), Z)
	b.arc(at + Z * 0.02, r * 0.85, 0.129, 0.052, A.ORANGE, true, 0.0, 24)
	b.arc(at + Z * 0.203, r, 0.226, 0.401, A.COPPER, false, 0, 32)
	b.arc(at + Z * 0.384, r * 0.797, 0.068, 0.094, FRAME, false, 0, 24)
	b.cylinder(at + Z * 0.242, 0.281 * r, 0.437, FRAME, Z)
	b.cylinder(at + Z * 0.464, 0.203 * r, 0.223, A.EDGE, Z)
	b.cylinder(at + Z * 0.57, 0.124 * r, 0.126, CORAL, Z)
	var hub := A.pivot(deck.equipment, "Impeller", at + Z * 0.191)
	var vanes := A.new(hub)
	hinges.append(hub)
	for i in range(12):
		var a := i * TAU / 12
		var d := Y.rotated(Z, a)
		var p := at + d * r
		if i % 2 == 0:
			b.rod(at + Z * 0.398, p + Z * 0.398, 0.039, A.STEEL)
		b.cylinder(p + Z * 0.43, 0.058, 0.09, A.EDGE, Z)
		vanes.box(d * (r * 0.61), Vector3(r * 0.213, r * 0.692, 0.083),
				CREAM if i % 3 == 0 else A.STEEL_2, false, Vector3(0, 0.124, a + 0.24))
		vanes.box(d * (r * 0.765), Vector3(r * 0.224, r * 0.054, 0.098), CORAL, false, Z * (a + 0.24))
	vanes.finish()

func _intake(at: Vector3, size: Vector3) -> void:
	b.box(at, size, FRAME)
	var half := size * 0.5
	var top := at + Y * half.y
	b.box(top - Y * 0.056, Vector3(size.x, 0.127, size.z), DARK)
	for j in range(15):
		b.box(top + Z * ((j - 7) * 0.451), Vector3(size.x - 0.256, 0.045, 0.26), A.STEEL_2)
	for s: int in [-1, 1]:
		var edge := X * s * half.x
		b.box(edge + at, Vector3(0.08, size.y - 0.41, size.z - 0.31), DARK)
		for j in range(7):
			b.box(edge + at + Y * ((j - 3) * 0.406), Vector3(0.129, 0.148, size.z - 0.61),
					CREAM, false, Z * -0.41 * s)
		for depth in [-2.57, 0.0, 2.57]:
			b.box(edge + at + Z * depth, Vector3(0.19, size.y + 0.014, 0.14), CORAL)
		b.box(top + edge, Vector3(0.128, 0.047, size.z), A.GOLD, true)
		b.box(at + Z * s * half.z, Vector3(size.x, size.y, 0.115), A.COPPER)

func _ventilation() -> void:
	var w := deck.width
	var depth := deck.depth
	var h := deck.height
	for s: int in [-1, 1]:
		var x := w * 0.282 * s
		var r := minf(w * 0.104, 3.1)
		_fan(Deck.p(x, depth - 0.342, 0.393 * h), r)
		for j in range(3):
			var pipe := Deck.p((w * 0.5 - 0.96 - j * 1.22) * s, depth * 0.5, h - 2.2 - j * 0.546)
			var radius := 0.595 - j * 0.081
			b.cylinder(pipe, radius, depth, A.COPPER if j == 0 else FRAME, Z)
			for k in range(9):
				var p := pipe + Z * ((k - 4) * depth / 9.0)
				b.cylinder(p, radius + 0.072, 0.239, RUBBER, Z)
				b.cylinder(p + Z * 0.084, radius + 0.074, 0.039, CREAM, Z)
		for i in range(4):
			var p := Deck.p((w * 0.5 - 0.22) * s, 4.0 + i * (depth - 7.0) / 3, 5.272)
			b.cylinder(p, 0.254, 10.36, FRAME)
			b.cylinder(p, 0.283, 0.36, CREAM)
			b.cylinder(p + Y * 1.12, 0.283, 1.44, A.ORANGE, Y, true)
			b.rod(p + Y * 4.864, p + Y * 6.013 - X * 1.76 * s, 0.244, A.COPPER)
	if deck.key == "L04B":
		for s in [-1, 1]:
			var p := Deck.p(1.35 * s, 16, 5.193)
			b.cylinder(p, 0.243, 8.063, A.COPPER)
			for j in range(8):
				b.cylinder(p + Y * (j - 3.5), 0.294, 0.127, RUBBER)
		b.sign_text("STATION_INLET", Deck.p(0, 15.872, 7.172), 0.49, A.WARM)
	elif deck.key == "L04A":
		for d in [13.0, 22.0]:
			b.box(Deck.p(0, d, -3.11), Vector3(w, 6.185, 0.106), DARK)
			for i in range(28):
				var p := Deck.p((i - 13.5) * w / 28, d, -0.103)
				b.box(p, Vector3(0.471, 0.29, 0.167), A.GOLD if i % 2 else RUBBER, i % 2 == 0, Z * 0.28)
		for s: int in [-1, 1]:
			var mouth := Deck.p(s * 6.4, 17.5, -8.6)
			b.cylinder(mouth, 5.21, 0.61, DARK)
			b.cylinder(mouth + Y * 0.311, 4.99, 0.142, A.ORANGE, Y, true)
			for i in range(14):
				var a := TAU * i / 14
				b.box(mouth + X.rotated(Y, a) * 2.55 + Y * 0.59, Vector3(4.905, 0.294, 1.21),
						FRAME, false, Y * (a + 0.18))
			b.cylinder(mouth + Y * 0.4, 1.411, 1.13, A.COPPER)

func _bulb(p: Vector3, scale: float, leaves: int) -> void:
	b.ball(p + Y * 0.116 * scale, Vector3(0.233, 0.31, 0.233) * scale, CREAM)
	for i in range(leaves):
		var a := _rng.randf_range(-PI, PI)
		var r := X.rotated(Y, a)
		var h := _rng.randf_range(0.34, 0.737)
		var top := p + (Y * h + r * 0.163) * scale
		var mid := p + Y * 0.139 * scale
		b.rod(mid, top, 0.033 * scale, FERN)
		b.rod(top, top + (Y * _rng.randf_range(0.14, 0.526) + r * 0.243) * scale,
				0.021 * scale, BLOOM if i % 3 else FERN)

func _allotment(at: Vector3, dims: Vector3) -> void:
	var base := at + Y * dims.y * 0.5
	b.box(at, dims, FRAME)
	b.box(base, Vector3(dims.x - 0.11, 0.043, dims.z), GLASS)
	for i in range(10):
		var centre := base + Z * ((4.5 - i) * 1.582)
		b.box(centre - Y * 0.411, Vector3(dims.x + 0.11, 0.776, 0.146), A.COPPER)
		b.box(centre - Y * 0.297 + X * 1.407, Vector3(0.078, 0.169, 0.491), CERAMIC)
		# Old inverted helmets, rolled brim and rubber gasket.
		for j in range(2):
			var p := centre + X * (j - 0.5) * 1.19
			var tint := CREAM if i % 3 else CORAL
			b.ball(p + Y * 0.26, Vector3(0.889, 0.568, 0.906), tint)
			b.cylinder(p + Y * 0.41, 0.494, 0.113, tint)
			b.cylinder(p + Y * 0.466, 0.429, 0.114, RUBBER)
			b.cylinder(p + Y * 0.521, 0.363, 0.048, FRAME)
			_bulb(p + Y * 0.536, 0.93, 6)
		if i % 3 == 0:
			var p := centre + Y * 3.051
			b.box(p, Vector3(2.286, 0.26, 0.68), DARK)
			b.box(p - Y * 0.139, Vector3(2.153, 0.055, 0.511), A.WARM, true)
			b.rod(p, Vector3(p.x, deck.height, p.z), 0.046, A.COPPER)

func _greenhouse(at: Vector3, dims: Vector3) -> void:
	var span := dims * 0.5
	var top := at + Y * span.y
	b.box(top - Y * 0.116, Vector3(dims.x, 0.241, dims.z), GLASS)
	b.box(at - Y * (span.y - 0.18), Vector3(dims.x, 0.361, dims.z), DARK)
	A.pane(deck.geometry, at, dims - Vector3.ONE * 0.058, Color(0.47, 0.83, 0.57, 0.27))
	for s: int in [-1, 1]:
		for j in range(5):
			for point: Vector3 in [at + X * span.x * s + Z * span.z * (j * 0.5 - 1),
					at + Z * span.z * s + X * span.x * (j * 0.5 - 1)]:
				b.box(point, Vector3(0.116, dims.y, 0.119), FRAME)
				b.box(point + Y * 1.009, Vector3(0.124, 0.362, 0.128), A.COPPER)
		var shelf := Vector3(s * (span.x - 0.882), 0.46, at.z)
		for k in range(2):
			var p := shelf + Y * k * 1.181
			b.box(p, Vector3(1.408, 0.23, dims.z - 0.484), FRAME)
			b.box(p + Y * 1.005, Vector3(0.189, 0.102, dims.z - 0.721), BLOOM, true)
			for j in range(7):
				_bulb(p + Z * (j - 3) * 0.8 + Y * 0.122, 0.894, 3)
		b.box(top + X * span.x * s, Vector3(0.112, 0.064, dims.z), A.WARM, true)
		b.box(top + Z * span.z * s, Vector3(dims.x, 0.051, 0.121), A.COPPER)
	for i in range(6):
		b.box(top + X * (i - 2.5) * 1.353, Vector3(0.125, 0.034, dims.z), TEAL)

func _water_tower(at: Vector3, dims: Vector3) -> void:
	var side := signf(at.x)
	var h := dims.y
	b.box(at, dims, DARK)
	b.cylinder(at, 2.824, h - 0.272, GLASS)
	for i in range(5):
		var p := at + Y * ((i - 2) * (h - 0.184) / 4.0)
		b.cylinder(p, 2.906, 0.169, A.COPPER if i in [0, 4] else A.STEEL)
		b.cylinder(p + Y * 0.075, 2.914, 0.043, CREAM)
	for i in range(12):
		var d := X.rotated(Y, TAU * i / 12)
		var post := at + d * 2.814
		b.cylinder(post, 0.107, h, FRAME)
		b.cylinder(post + Y * 1.601, 0.114, 0.531, BLOOM, Y, true)
	b.cylinder(at + Y * (h * 0.5 - 0.031), 2.773, 0.112, TEAL)
	var mouth := at - X * side * 2.855
	b.cylinder(mouth, 0.481, 0.41, FRAME, X)
	b.cylinder(mouth - X * side * 0.248, 0.363, 0.196, A.COPPER, X)
	b.cylinder(mouth - X * side * 0.391, 0.214, 0.197, A.TEAL, X, true)
	var spill := Deck.p(side * 4, 17, 0.045)
	b.cylinder(spill, 1.208, 0.049, A.COPPER)
	b.cylinder(spill + Y * 0.026, 1.071, 0.058, DARK)
	b.cylinder(spill + Y * 0.065, 0.867, 0.023, TEAL)
	for i in range(10):
		b.box(spill + Y * 0.087 + Z * (i - 4.5) * 0.14, Vector3(1.596, 0.049, 0.061), DARK)
	b.sign_text("STATION_DRAIN", spill + Vector3(0, 0.074, 1.52), 0.41, A.WARM, -X * PI * 0.5)

func _desk(at: Vector3, size: Vector3) -> void:
	var half := size * 0.5
	var top := at + Y * half.y
	b.box(top, Vector3(size.x, 0.113, size.z), CREAM)
	b.box(at, size - Vector3(0.092, 0.102, 0.082), FRAME)
	for i in range(3):
		var p := at + X * (i - 1) * 1.316 + Z * half.z
		b.box(p, Vector3(1.282, 0.769, 0.064), A.COPPER)
		b.box(p + Z * 0.054, Vector3(0.359, 0.091, 0.181), A.DARK)
	for i in range(7):
		var p := top + Vector3(0.35 + i * 0.014, 0.079 + i * 0.015, -0.216 + i * 0.031)
		b.box(p, Vector3(0.748, 0.018, 1.128), CERAMIC, false, Y * 0.039 * i)
	for side: int in [-1, 1]:
		b.cylinder(top + X * 1.428 * side + Y * 0.243, 0.181, 0.438, DARK)
		b.cylinder(top + X * 1.428 * side + Y * 0.47, 0.183, 0.044, CERAMIC)

func _nursery() -> void:
	var width := deck.width
	var depth := deck.depth
	var h := deck.height
	var ribs := ceili(depth / 4.5)
	var ridge := Deck.p(0, depth * 0.5, h - 0.096)
	b.box(ridge, Vector3(0.85, 0.241, depth), FRAME)
	for s: int in [-1, 1]:
		for k in range(4):
			var edge := ridge + Vector3(s * width * (k + 1) / 8.0, -0.27 * k * k - 0.24, 0)
			b.box(edge, Vector3(0.208, 0.23, depth), FRAME)
		for j in range(ribs):
			var p := Deck.p(s * width * 0.241, (j + 0.5) * depth / ribs, h - 0.271)
			b.box(p, Vector3(width * 0.473, 0.168, depth / ribs - 0.116), Color("496b46"))
			b.box(p - Y * 0.138, Vector3(width * 0.191, 0.078, 0.635), Color("c5f29e"), true)
			for k in range(5):
				var start := p + X * (k - 2) * width * 0.092
				var lower := start - Y * (2.77 + _rng.randf_range(0, 2.716))
				b.rod(start, lower, 0.024, FRAME)
				b.cylinder(lower, 0.263, 0.26, A.COPPER)
				for q in range(5):
					var axis := X.rotated(Y, q * 2.5)
					var end := lower + axis * 0.443 + Y * (0.785 - 0.109 * q)
					b.rod(lower, end, 0.084, BLOOM if q % 2 else FERN)
					b.rod(end, end + axis * 0.21 - Y * _rng.randf_range(0.33, 1.084), 0.063, FERN)
			var edge := Deck.p(s * width * 0.481, (j + 0.5) * depth / ribs, h * 0.511)
			b.box(edge, Vector3(0.38, 0.193, depth / ribs), A.COPPER)
		for j in range(ribs + 1):
			var at := Deck.p(0, j * depth / ribs, h - 0.49)
			b.rod(at, at + X * width * 0.372 * s - Y * 1.923, 0.173, FRAME)
			b.rod(at + X * width * 0.372 * s - Y * 1.923, at + X * width * 0.498 * s - Y * 4.318, 0.163, FRAME)
			b.rod(at - Y * 3.65, at + X * width * 0.483 * s - Y * 3.65, 0.119, DARK)
			for k in range(4):
				var end := at + X * s * (k * 0.099 + 0.03) * width
				b.rod(end - Y * 3.65, end + X * width * 0.045 * s - Y * (0.823 + k * 0.466), 0.063, A.COPPER)
	# Dense beds outside the bay windows catch the sidelight, leaving the lanes clear.
	for i in range(32):
		var side := -1 if i % 2 else 1
		var at := Deck.p(side * (width * 0.5 + 1.72), _rng.randf() * depth, _rng.randf() * 3.1)
		b.box(at, Vector3(2.7, 0.357, 2.26), FRAME)
		_bulb(at, _rng.randf_range(1.96, 3.436), 6)
	if deck.key == "L05A":
		b.box(Deck.p(3, depth * 0.5, 0.023), Vector3(3, 0.041, depth), GLASS)
		for s: int in [-1, 1]:
			b.box(Deck.p(3 + s * 1.43, depth * 0.5, 0.05), Vector3(0.114, 0.027, depth), A.COPPER)
	if deck.key == "L05C":
		jets = A.pivot(deck.equipment, "Oxygen")
		var bubbles := A.new(jets)
		for i in range(72):
			var radius := _rng.randf_range(0.066, 0.211)
			var p := Deck.p(_rng.randf_range(4.1, 17.4) * (-1 if i % 2 else 1), depth - 0.43,
					_rng.randf_range(-1.8, 7.77))
			bubbles.ball(p, Vector3.ONE * radius, A.TEAL, true)
		bubbles.finish()

func _tiles(at: Vector3, dims: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = dims
	var glaze := ShaderMaterial.new()
	glaze.shader = GLAZE
	glaze.set_shader_parameter("patina", A.PATINA)
	glaze.set_shader_parameter("platform", at.y > 0)
	if deck.key == "R2" and at.y < 0:
		glaze.set_shader_parameter("body", Color("883124"))
	mesh.material = glaze
	var tile := MeshInstance3D.new()
	tile.mesh = mesh
	tile.position = at
	b.root.add_child(tile)
	if at.y <= 0:
		return
	var top := at + Y * (dims.y * 0.5 - 0.072)
	for side: int in [-1, 1]:
		var corner := top + X * dims.x * 0.5 * side
		b.box(corner, Vector3(0.13, 0.149, dims.z), MARINE)
		b.box(corner - Y * 0.216, Vector3(0.06, 0.204, dims.z), TEAL)
		corner = top + Z * dims.z * 0.5 * side
		b.box(corner, Vector3(dims.x, 0.15, 0.078), MARINE)
		b.box(corner - Y * 0.216, Vector3(dims.x, 0.18, 0.056), TEAL)

func _lockers(at: Vector3, dims: Vector3) -> void:
	var facing := -signf(at.x)
	var front := at + X * dims.x * 0.5 * facing
	var step := dims.z / 26.0
	var frame := MARINE.darkened(0.44)
	b.box(at, dims, frame)
	b.box(front - X * facing * 0.096 + Y * 1.13, Vector3(0.399, 0.173, dims.z), CERAMIC)
	b.box(front - X * facing * 0.104 - Y * 1.058, Vector3(0.332, 0.254, dims.z), DEEP)
	for i in range(26):
		var p := front + Z * (i - 12.5) * step
		var tint := [MARINE, DEEP, TEAL, MARINE][(i * 7 + (1 if facing > 0 else 2)) % 4] as Color
		b.box(p, Vector3(0.068, 2.021, step - 0.044), tint)
		b.box(p + X * 0.047 * facing + Y * 0.694, Vector3(0.04, 0.226, 0.431), frame)
		for k in range(3):
			b.box(p + X * 0.068 * facing + Y * (0.636 + k * 0.067),
					Vector3(0.034, 0.043, 0.449), A.EDGE, false, Z * -0.33 * facing)
		var grip := p + X * 0.076 * facing + Z * step * 0.32
		b.box(grip, Vector3(0.135, 0.266, 0.084), CREAM)
		b.cylinder(grip - Y * 0.288, 0.063, 0.083, A.COPPER, X)
		if i % 3 == 0:
			b.box(p + X * facing * 0.048 + Y * 0.364, Vector3(0.042, 0.212, 0.374), CERAMIC)
			b.sign_text("%02d" % (i + (27 if facing > 0 else 1)), p + X * facing * 0.078 + Y * 0.364,
					0.179, DEEP, Y * facing * PI * 0.5)

func _pool_lights() -> void:
	var span := deck.width * 0.5
	var length := deck.depth
	var peak := deck.height
	var sections := ceili(length / 5.6)
	var ups: Array[float] = [0.0, 0.38, 1.28, 3.74]
	for s: int in [-1, 1]:
		for k in range(3):
			var a := Deck.p((k + 0.5) * span * s / 3.0, length * 0.5, peak)
			a.y -= 0.5 * (ups[k] + ups[k+1])
			var pitch := atan2(ups[k+1] - ups[k], span / 3.0) * -s
			var width := span / (3.0 * cos(pitch))
			b.box(a, Vector3(width + 0.05, 0.153, length), TEAL if k % 2 else MARINE, false, Z * pitch)
			for i in range(1, sections):
				var p := a + Z * (i - sections * 0.5) * length / sections
				var turn := Z * pitch
				b.box(p - Y * 0.156, Vector3(width * 0.86, 0.24, 1.406), DEEP, false, turn)
				b.box(p - Y * 0.277, Vector3(width * 0.824, 0.09, 1.191), Color("93dfe9"), true, turn)
				b.box(p - Y * 0.333, Vector3(width * 0.83, 0.038, 0.114), A.EDGE, false, turn)
				for j in range(3):
					b.box(p - Y * 0.334 + X.rotated(Z, pitch) * (j - 1) * width * 0.213,
							Vector3(0.069, 0.092, 1.214), MARINE, false, turn)
		for i in range(sections):
			var d := (i + 0.5) * length / sections
			var start := Deck.p(0, d, peak - 0.39)
			for k in range(3):
				var one := start + X * s * k * span / 3.0 - Y * ups[k]
				var two := start + X * s * (k+1) * span / 3.0 - Y * ups[k+1]
				b.rod(one, two, 0.232, CERAMIC)
				b.rod(one - Y * 0.962, two - Y * 0.962, 0.132, MARINE)
				b.rod(one, one - Y * 0.962, 0.107, TEAL)
				for q in range(3):
					b.rod(one.lerp(two, q / 3.0) - Y * 0.962, one.lerp(two, (q+1) / 3.0), 0.074, MARINE)
			b.box(Deck.p(s * (span - 0.141), d, peak * 0.5 - 2.04),
					Vector3(0.394, peak - 3.8, 0.622), MARINE)
			b.box(Deck.p(s * (span - 0.308), d, peak * 0.5 - 2.01),
					Vector3(0.148, 1.81, 0.246), CERAMIC, true)
		b.cylinder(Deck.p(span * 0.568 * s, length * 0.5, peak - 2.722), 0.14, length, CORAL, Z)

func _swim_lanes() -> void:
	var lanes := 8 if deck.key == "L06C" else 6
	var centre := deck.depth * 0.48
	var stretch := 25.7 if deck.key == "L06C" else deck.depth - 9.0
	var gap := 3.2 if lanes == 8 else 2.85
	for i in range(lanes):
		var x := (i - (lanes - 1) * 0.5) * gap
		b.box(Deck.p(x, centre, 0.009), Vector3(0.282, 0.016, stretch), MARINE)
		for s: int in [-1, 1]:
			var tip := Deck.p(x, centre + stretch * 0.5 * s, 0.011)
			b.box(tip, Vector3(1.248, 0.018, 0.317), MARINE)
			b.sign_text(str(i + 1), tip - Z * s * 0.914 + Y * 0.019, 1.108, MARINE, -X * PI * 0.5)
		for j in range(3):
			var line := Deck.p(x, centre + (j - 1) * stretch * 0.33, 0.019)
			b.box(line, Vector3(0.323, 0.014, 0.514), CORAL)
	if deck.key != "L06C":
		return
	for side: int in [-1, 1]:
		for j in range(10):
			var point := Deck.p(side * 12.962, 7.5 + j * 3, 2.533)
			b.box(point, Vector3(0.184, 0.544, 2.787), CERAMIC if (j % 2) == 0 else CORAL)
			b.box(point - Y * 0.684, Vector3(0.125, 0.083, 3.0), MARINE)
			if j % 3 == 0:
				b.cylinder(point - Y * 1.33, 0.329, 0.194, A.EDGE, X)
				b.cylinder(point - Y * 1.33, 0.239, 0.198, A.TEAL, X, true)
		for i in range(7):
			var flag := Deck.p(14.42 * side, 8.5 + i * 4, 3.018)
			b.box(flag, Vector3(1.73, 0.034, 2.763), MARINE)
			b.sign_text(str(i + 1), flag + Y * 0.023, 1.4, CERAMIC, -X * PI * 0.5)
		# Two recessed pool ladders, flush with the walkable edge.
		for d in [10, 32]:
			var p := Deck.p(12.896 * side, d, 0)
			for sign_: int in [-1, 1]:
				b.cylinder(p + Z * sign_ * 0.438 + Y * 1.631, 0.065, 2.702, A.EDGE)
			for j in range(7):
				b.cylinder(p + Y * (0.378 + j * 0.392), 0.043, 0.901, A.EDGE, Z)

func _windows() -> void:
	tenants = A.pivot(deck.equipment, "Residents")
	var frames := A.new(tenants)
	for side: int in [-1, 1]:
		for i in range(5):
			for j in range(4):
				var p := Deck.p(side * (4.362 + i * 3.256), deck.depth - 0.572, 4.97 + 3.845 * j)
				frames.box(p - Z * 0.152, Vector3(3.421, 3.978, 0.174), DEEP)
				frames.box(p, Vector3(2.728, 3.313, 0.117), FRAME)
				frames.box(p + Z * 0.078, Vector3(2.508, 2.942, 0.114), CREAM, true)
				frames.box(p + Y * 0.88 + Z * 0.157, Vector3(2.527, 0.113, 0.102), DEEP)
				frames.box(p + Z * 0.163, Vector3(0.105, 2.956, 0.106), DEEP)
				frames.box(p - Y * 1.552 + Z * 0.171, Vector3(3.159, 0.163, 0.47), MARINE)
				var person := p + Vector3(-0.44 * side, -0.89, 0.246)
				frames.ball(person, Vector3(0.836, 1.313, 0.392), DARK)
				frames.ball(person + Y * 0.792, Vector3(0.534, 0.625, 0.398), DARK)
				var card := person + Vector3(0.87 * side, 0.513 + _rng.randf() * 0.345, 0.188)
				frames.rod(person + Y * 0.23, card, 0.135, DARK)
				frames.box(card, Vector3(0.942, 0.705, 0.094), Color("ff2811"), true,
						Z * _rng.randf_range(-0.165, 0.165))
				frames.box(card + Z * 0.057, Vector3(0.656, 0.119, 0.043), CERAMIC, true)
	frames.finish()

func _cutlery() -> void:
	var hatch := Deck.p(1.342, 12.32, deck.height - 0.578)
	b.cylinder(hatch, 1.261, 0.114, TEAL)
	b.cylinder(hatch - Y * 0.082, 1.054, 0.136, DARK)
	for i in range(42):
		var p := Deck.p(_rng.randf_range(-0.57, 3.95), _rng.randf_range(10.7, 14.95), 0.049)
		var a := _rng.randf_range(0.0, TAU)
		b.ball(p, Vector3(0.123, 0.047, 0.189), A.EDGE)
		b.box(p + X.rotated(Y, a) * 0.14, Vector3(0.29, 0.026, 0.049), CERAMIC, false, Y * a)
	for i in range(5):
		var spoon := A.pivot(deck.equipment, "Cutlery", hatch + Vector3(_rng.randf() - 0.5, 0, _rng.randf() - 0.5))
		spoons.append(spoon)
		var silver := A.new(spoon)
		silver.ball(Y * 0.156, Vector3(0.166, 0.244, 0.062), A.WARM)
		silver.box(-Y * 0.098, Vector3(0.05, 0.319, 0.039), CERAMIC)
		silver.finish()
	var badge := Deck.p(6, 12.07, 0.672)
	b.box(badge, Vector3(2.537, 0.837, 0.186), DEEP)
	b.sign_text("STATION_2M", badge + Z * 0.102, 0.788, CERAMIC)
	badge = Deck.p(-6, 12.07, 0.672)
	b.box(badge, Vector3(2.537, 0.837, 0.186), DEEP)
	b.sign_text("STATION_DEPTH", badge + Z * 0.102, 0.407, A.GOLD)
	var plaque := Deck.p(0, deck.depth - 0.319, 6.481)
	b.box(plaque, Vector3(11.781, 2.514, 0.114), DARK)
	b.sign_text("STATION_CLUB", plaque + Z * 0.068, 1.317, A.WARM)

func _steps() -> void:
	for i in range(deck.contacts.size()):
		var pad := deck.contacts[i]
		var lit := A.pivot(deck.equipment, "Destination", pad)
		var ok := A.pivot(deck.equipment, "Reached", pad)
		lamps.append(lit)
		markers.append(ok)
		for n in [lit, ok]:
			var face := A.new(n)
			var tint := A.GOLD if n == lit else A.TEAL
			face.cylinder(Y * 0.041, 1.97, 0.043, tint, Y, true)
			face.cylinder(Y * 0.073, 1.806, 0.041, DEEP)
			face.sign_text("0%d" % (i+1), Y * 0.111, 2.12, tint, -X * PI * 0.5)
			if n == lit:
				for side: int in [-1, 1]:
					face.cylinder(X * 1.996 * side + Y * 1.019, 0.042, 2.038, tint, Y, true)
					face.rod(Y * 1.659, Y * 2.284 + X * 0.577 * side, 0.082, tint, true)
			face.finish()
		b.sign_text("0%d" % (i+1), pad + Vector3(0, -1.452, 2.566), 1.848, CERAMIC)
	for side: int in [-1, 1]:
		for j in range(15):
			var p := Deck.p(side * (deck.width * 0.5 - 2.143), 1.229 + 2.287 * j, 0.011)
			b.box(p, Vector3(3.034, 0.017, 0.626), DARK, false, Y * 0.376 * side)
			b.box(p - X * 1.887 * side, Vector3(0.094, 0.031, 2.29), A.RED, true)

func _baths() -> void:
	_pool_lights()
	if deck.key == "R2":
		_steps()
	else:
		_swim_lanes()
	if deck.key == "L06A":
		_cutlery()
	if deck.key == "L06C":
		_windows()
