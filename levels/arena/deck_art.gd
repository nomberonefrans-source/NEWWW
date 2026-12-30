class_name DeckArt
extends RefCounted
## Static construction kit. Industrial plate seams run parallel to traversal.
## The only solid parts come from Deck. Glass and the skyline are beyond them.

const A := preload("res://levels/assembly.gd")
const SEA := preload("res://levels/l01/sea.gdshader")
const DUSK := preload("res://levels/arena/horizon.gdshader")
const FLAT := Vector3(-PI * 0.5, 0, 0)
const WOOD := Color("84502f")
const TAR := Color("0e101c")
const SAND := Color("c7be95")
const VERMILION := Color("db4e31")
const MINT := Color("89ffe2")
var deck: Deck
var b: Assembly
var width: float
var depth: float
var height: float
var ink := A.INK
var panel := A.STEEL
var enamel := A.BONE
var accent := A.COPPER
var tube := A.TEAL
var main_light := Color("8abdf8")
var _rng := RandomNumberGenerator.new()
var _chapter := ""

func build(room: Deck) -> void:
	deck = room
	width = deck.width
	depth = deck.depth
	height = deck.height
	_chapter = deck.key.left(3)
	_rng.seed = 417 + deck.key.unicode_at(deck.key.length() - 1)
	match _chapter:
		"L02":
			ink = Color("231a21")
			panel = Color("543e3c")
			enamel = Color("f5be78")
			accent = VERMILION
			tube = Color("ffc774")
			main_light = Color("ffc89a")
		"L03":
			ink = Color("181c32")
			panel = Color("344058")
			enamel = Color("e5d4a1")
			accent = Color("ad854a")
			tube = Color("c4b1ff")
			main_light = Color("d8bdff")
		"L04":
			ink = Color("281d1f")
			panel = Color("704b3d")
			enamel = Color("e6ce91")
			accent = Color("bd5734")
			tube = Color("ffcb70")
			main_light = Color("ffbd7d")
		"L05":
			ink = Color("152a2a")
			panel = Color("35554c")
			enamel = Color("cbd396")
			accent = Color("bd672b")
			tube = Color("d8ef99")
			main_light = Color("cee6ac")
		"L06", "R2":
			ink = Color("102942")
			panel = Color("246482")
			enamel = Color("e8e3c6")
			accent = Color("b13e2c")
			tube = Color("8aedf2")
			main_light = Color("84cee6")
		"L07":
			ink = Color("23191e")
			panel = Color("524042")
			enamel = Color("fae3a9")
			accent = Color("a6371c")
			tube = Color("ffb659")
			main_light = Color("ffcf85")
		"L08":
			ink = Color("132436")
			panel = Color("2c5768")
			enamel = Color("e6cbb2")
			accent = Color("c95a26")
			tube = Color("ffbf52")
			main_light = Color("a2c3c7")
		"L09":
			ink = Color("101b39")
			panel = Color("25335b")
			enamel = Color("eef2c5")
			accent = Color("ee6822")
			tube = Color("73e8ed")
			main_light = Color("9eadff")
		"FRE":
			ink = TAR
			panel = Color("343345")
			enamel = Color("cdbaa0")
			accent = Color("c43928")
			tube = Color("ff8652")
			main_light = Color("ffac7e")
	_environment()
	b = A.new(A.pivot(room.geometry, "Bracing"))
	for part in deck.pieces:
		if part.parent != deck.geometry:
			continue
		match part.kind:
			&"DECK":
				if _chapter not in ["L06", "R2"] and deck.key != "L07A":
					_tiles(part)
			&"TANK", &"GLASS", &"GARDEN", &"VENT", &"LOCKERS", &"TABLE", &"TILE", &"BUOY":
				pass # Detailed fittings are built by the machinery rig.
			&"RAMP": _ramp(part)
			&"ROOF": _roof()
			&"WALL": _wall(signf(part.centre.x))
			&"NORTH", &"SOUTH", &"HALL":
				b.box(part.centre, part.size, ink)
			_: _crate(part)
	_facade()
	_landmarks()
	b.finish(true)
	_gate()
	_skyline()
	_lights()

func _environment() -> void:
	var node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = ink
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("aac7ef") if not deck.free_mode else Color("d2bdde")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	env.fog_enabled = true
	env.fog_density = 0.007 if deck.free_mode else 0.010
	env.fog_light_energy = 0.35
	env.fog_light_color = Color("c24c45") if deck.free_mode else panel.lightened(0.18)
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.8
	env.glow_bloom = 0.04
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	node.environment = env
	deck.add_child(node)
	var shell := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(154, 105, 165)
	var shader := ShaderMaterial.new()
	shader.shader = DUSK if deck.free_mode else SEA
	mesh.material = shader
	shell.mesh = mesh
	shell.position = Vector3(0, 0, -depth * 0.5)
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	deck.add_child(shell)

func _tiles(part: Dictionary) -> void:
	var here: Vector3 = part.centre
	var dims: Vector3 = part.size
	b.box(here - Vector3.UP * 0.035, dims, ink)
	var count_x := ceili(dims.x / 3)
	var count_z := ceili(dims.z / 4)
	var dx := dims.x / count_x
	var dz := dims.z / count_z
	var a := here - dims * 0.5
	var tint := panel.lightened(0.104)
	for i in range(count_x):
		for j in range(count_z):
			var at := Vector3(a.x + dx * (i + 0.5), -0.045, a.z + dz * (j + 0.5))
			b.box(at, Vector3(dx - 0.046, 0.09, dz - 0.043), tint.darkened(_rng.randf_range(0.02, 0.12)))
			b.box(at + Vector3(dx * 0.5 - 0.145, 0.046, 0), Vector3(0.032, 0.009, dz * 0.88), panel)
			if (i + j) % 3 != 2:
				continue
			for n in range(4):
				b.box(at + Vector3(-dx * 0.36 + 0.145 * n, 0.046, dz * 0.36), Vector3(0.062, 0.011, 0.26), ink)
	if dims.x >= 8:
		for side: int in [-1, 1]:
			b.box(Vector3(here.x + side * 2.25, 0.009, here.z), Vector3(0.103, 0.012, dims.z), enamel)
			b.box(Vector3(here.x + side * 2.52, 0.008, here.z), Vector3(0.34, 0.012, dims.z), ink)
			for j in range(count_z):
				b.box(Vector3(here.x + side * 2.52, 0.023, a.z + (j + 0.5) * dz), Vector3(0.072, 0.01, 1.3), tube, true)

func _ramp(part: Dictionary) -> void:
	var at: Vector3 = part.centre
	var dims: Vector3 = part.size
	var rot: Vector3 = part.rot
	var axes := Basis.from_euler(rot)
	b.box(at, dims, panel, false, rot)
	var count := floori(dims.z / 0.48)
	for i in range(count):
		var offset := Vector3(0, 0.109, (float(i) / count - 0.5) * dims.z)
		b.box(at + axes * offset, Vector3(dims.x - 0.32, 0.026, 0.085), ink, false, rot)
	for side: int in [-1, 1]:
		var strip := Vector3((dims.x * 0.5 - 0.09) * side, 0.11, 0)
		b.box(at + axes * strip, Vector3(0.12, 0.03, dims.z), MINT, true, rot)

func _crate(part: Dictionary) -> void:
	var at: Vector3 = part.centre
	var size: Vector3 = part.size
	var half := size * 0.5
	var top := at + Vector3.UP * half.y
	var open: bool = part.kind == &"SPAN"
	var heavy: bool = part.kind in [&"LIFT", &"PRESS", &"SCALE"]
	b.box(at, size, panel if not heavy else ink)
	b.box(top - Vector3.UP * 0.08, Vector3(size.x + 0.04, 0.19, size.z + 0.04), enamel if heavy else panel.lightened(0.12))
	for side: int in [-1, 1]:
		var face := Vector3(0, 0, side * half.z)
		var edge := Vector3(side * half.x, 0, 0)
		b.box(top + face - Vector3.UP * 0.28, Vector3(size.x, 0.18, 0.065), accent)
		b.box(top + edge - Vector3.UP * 0.28, Vector3(0.067, 0.18, size.z), accent)
		b.box(top + edge, Vector3(0.068, 0.045, size.z), MINT, true)
		b.box(top + face, Vector3(size.x, 0.04, 0.066), MINT, true)
		if open:
			continue
		var inset := Vector3(0, 0, side * 0.04)
		b.box(at + face + inset, Vector3(size.x * 0.79, size.y * 0.65, 0.1), ink)
		for rib in range(4):
			b.box(at + face + inset * 2 + Vector3.UP * (rib - 1.5) * minf(0.44, size.y * 0.14),
				Vector3(size.x * 0.69, 0.12, 0.11), panel.lightened(0.13))
		for other: int in [-1, 1]:
			var corner := Vector3(side * (half.x - 0.1), 0, other * (half.z - 0.1))
			b.box(at + corner, Vector3(0.25, size.y - 0.12, 0.25), accent)
			b.box(at + corner + Vector3.UP * size.y * 0.25, Vector3(0.28, 0.2, 0.28), tube, true)
		var count := maxi(1, floori(size.z / 1.4))
		for j in range(count):
			var stud := at + edge + Vector3(0.0, 0.0, size.z * ((j + 0.5) / count - 0.5))
			b.box(stud, Vector3(0.08, size.y * 0.68, size.z / count * 0.89), panel)
		if part.kind == &"CART":
			for i in range(9):
				var pos := top + Vector3(i * 0.51 - 2.05, -1.52, side * (half.z + 0.14))
				_spoon(pos)
	if part.kind == &"PILLAR" and _chapter == "L01":
		b.box(at + Vector3(0, 0, half.z + 0.18), Vector3(0.74, 1.4, 0.09), enamel)
		b.sign_text("−" if at.x < 0 else "+", at + Vector3(0, 0, half.z + 0.24), 0.97, ink)

func _spoon(at: Vector3) -> void:
	b.rod(at + Vector3.DOWN * 0.63, at + Vector3.UP * 0.38, 0.052, SAND)
	b.ball(at + Vector3.UP * 0.5, Vector3(0.32, 0.48, 0.16), A.WARM)
	b.ball(at + Vector3(0, 0.54, 0.045), Vector3(0.225, 0.32, 0.095), A.STEEL_2)

func _roof() -> void:
	if deck.free_mode or _chapter in ["L05", "L06", "R2", "L07", "L08", "L09"]:
		return
	var middle := Vector3(0, height + 0.3, -depth * 0.5)
	b.box(middle, Vector3(width, 0.56, depth), ink)
	for side: int in [-1, 1]:
		for i in range(3):
			var at := middle + Vector3((3.1 + i * 0.53) * side, -0.71, 0)
			b.cylinder(at, 0.232, depth, accent if i == 1 else panel, Vector3.FORWARD)
		b.box(middle + Vector3(side * width * 0.36, -0.45, 0), Vector3(0.68, 0.75, depth), panel)
	for d in range(2, int(depth), 6):
		var at := Vector3(0, height - 0.9, -d)
		b.box(at, Vector3(width, 0.72, 0.51), panel)
		b.box(at + Vector3.DOWN * 0.4, Vector3(width, 0.18, 0.61), ink)
		b.box(at + Vector3.DOWN * 0.525, Vector3(width * 0.36, 0.1, 0.35), tube, true)
		for side: int in [-1, 1]:
			for i in range(2):
				var end := at + Vector3(side * width * 0.42, -0.4, 0.2 - i * 0.4)
				b.rod(end, end + Vector3(2 * side, -3, 0), 0.13, accent)

func _wall(side: float) -> void:
	if _chapter == "L07":
		return
	var x := side * (width * 0.5 + 0.14)
	var centre := Vector3(x, 0, -depth * 0.5)
	b.box(centre + Vector3.UP * 0.42, Vector3(0.46, 0.84, depth), ink)
	b.box(centre + Vector3.UP * 0.86, Vector3(0.55, 0.15, depth), accent)
	for i in range(2):
		b.cylinder(centre + Vector3(-side * 0.2, 0.19 + 0.28 * i, 0), 0.11, depth, panel.lightened(0.18), Vector3.FORWARD)
	var beams := maxi(2, ceili(depth / 5.6))
	var cap := height if not deck.free_mode else 5.8
	for index in range(beams + 1):
		var at := Vector3(x, cap * 0.5, -index * depth / beams)
		b.box(at, Vector3(0.38, cap, 0.45), panel)
		b.box(at + Vector3(-side * 0.19, 0, 0), Vector3(0.07, cap * 0.85, 0.14), ink)
		b.box(at + Vector3(0, -cap * 0.22, 0), Vector3(0.53, 0.42, 0.56), accent)
		b.box(at + Vector3(0, -cap * 0.27, 0), Vector3(0.42, 0.12, 0.47), tube, true)
		if index == beams or index % 3 == 0:
			continue
		var start := Vector3(x, cap * 0.78, at.z)
		b.rod(start, Vector3(x, 0.83, at.z - depth / beams), 0.086, panel)
		if not deck.free_mode and _chapter == "L02":
			b.box(at + Vector3(side * 0.2, 0, -depth / (beams * 2)), Vector3(0.14, cap * 0.76, depth / beams), accent)
			for j in range(11):
				b.box(at + Vector3(0, -3.2 + j * 0.64, -depth / (beams * 2)), Vector3(0.08, 0.26, depth / beams), ink)
	b.box(centre + Vector3.UP * (cap - 0.38), Vector3(0.54, 0.71, depth), ink)
	b.box(centre + Vector3.UP * (cap - 0.7), Vector3(0.55, 0.1, depth), tube, true)
	if not deck.free_mode:
		A.pane(b.root, centre + Vector3(side * 0.08, height * 0.5, 0),
				Vector3(0.08, height, depth), Color(0.16, 0.43, 0.52, 0.09))

func _facade() -> void:
	var halfway := height * 0.5
	var base := Vector3(0, halfway, -depth)
	for side: int in [-1, 1]:
		var centre := base + Vector3(side * (width * 0.25 + 1), 0, 0.016)
		var span := width * 0.5 - 2.5
		b.box(centre, Vector3(span, height - 0.38, 0.11), panel)
		b.box(centre + Vector3(0, -halfway * 0.35, 0.07), Vector3(span, 2.9, 0.08), ink)
		b.box(centre + Vector3(0, -halfway * 0.35 + 1.45, 0.126), Vector3(span, 0.23, 0.1), accent)
		for i in range(3):
			var at := centre + Vector3((i - 1) * span * 0.25, 0, 0.071)
			b.box(at, Vector3(0.12, height - 0.96, 0.15), ink)
		for i in range(5):
			b.box(centre + Vector3((i - 2) * 0.6 + side * 1.35, -halfway * 0.35, 0.15), Vector3(0.24, 2.3, 0.075),
					accent, false, Vector3(0, 0, -side * 0.42))
		b.box(Vector3(side * 2.35, 2.3, -depth + 0.072), Vector3(0.54, 4.6, 0.34), enamel)
		b.box(Vector3(side * 2.16, 2.19, -depth + 0.26), Vector3(0.095, 4.38, 0.08), tube, true)
	b.box(Vector3(0, 4.42, -depth + 0.114), Vector3(5.25, 0.82, 0.25), ink)
	b.sign_text("DK_EXIT", Vector3(0, 4.42, -depth + 0.26), 0.45, A.WARM)
	var stage := deck.key.right(1)
	if deck.free_mode:
		b.box(Vector3(0, height * 0.5, -depth + 0.04), Vector3(width - 1, height - 10, 0.17), ink)
		b.sign_text("FREE_SIGN", Vector3(0, 9.9, -depth + 0.24), 1.96, enamel)
		b.sign_text("417", Vector3(0, 14.1, -depth + 0.24), 3.6, tube)
	else:
		b.box(Vector3(0, height * 0.73, -depth + 0.11), Vector3(width * 0.7, 2.6, 0.18), ink)
		b.sign_text("SIGN_" + deck.key, Vector3(0, height * 0.73, -depth + 0.25), width / 25.0, enamel)
		for sign_: int in [-1, 1]:
			var at := Vector3(sign_ * width * 0.423, height * 0.73, -depth + 0.24)
			b.box(at, Vector3(2.3, 2.6, 0.12), accent)
			b.sign_text(stage, at + Vector3.BACK * 0.08, 1.9, A.WARM)
	var entrance := Vector3(0, 2.5, -0.044)
	b.box(entrance, Vector3(5.6, 5, 0.16), panel)
	b.box(entrance + Vector3.FORWARD * 0.1, Vector3(4.1, 4.7, 0.14), ink)
	b.sign_text("417", entrance + Vector3.FORWARD * 0.22, 1.46, enamel, Vector3(0, PI, 0))
	for side: int in [-1, 1]:
		var centre := Vector3(side * width * 0.29, height * 0.5, -0.035)
		b.box(centre, Vector3(width * 0.38, height * 0.9, 0.18), panel)
		b.box(centre, Vector3(width * 0.39, 2.9, 0.21), accent)
		b.sign_text("VESTA_BACK", centre + Vector3.FORWARD * 0.13, 1.02, enamel, Vector3(0, PI, 0))
		for i in range(5):
			b.box(Vector3(side * 2.95, 2.5, -depth - i * 1.2), Vector3(0.09, 4, 0.13), MINT, true)

func _gate() -> void:
	var door := A.new(A.pivot(deck.gate, "Seal", Vector3(0, 2.0, -depth - 0.18)))
	door.box(Vector3.ZERO, Vector3(3.98, 4, 0.38), panel)
	for side: int in [-1, 1]:
		door.box(Vector3(0.11 * side, 0, 0.22), Vector3(0.18, 4, 0.19), ink)
		door.box(Vector3(0.11 * side, 1.39, 0.33), Vector3(0.06, 0.96, 0.05), A.ORANGE, true)
		for j in range(6):
			door.box(Vector3(side * 1.06, j * 0.61 - 1.71, 0.21), Vector3(1.53, 0.081, 0.09), ink)
		door.box(Vector3.ZERO + Vector3.BACK * 0.41, Vector3(1.06, 0.115, 0.05), A.RED, true, Vector3(0, 0, side * PI * 0.25))
	door.cylinder(Vector3.BACK * 0.27, 0.67, 0.22, ink, Vector3.FORWARD)
	door.finish()

func _chevron(root: Assembly, at: Vector3, size: float, color: Color) -> void:
	for side: int in [-1, 1]:
		var centre := at + Vector3.RIGHT * size * 0.228 * side
		root.box(centre, Vector3(0.62 * size, 0.017, 0.135 * size), color, true, Vector3(0, -side * 0.63, 0))

func _landmarks() -> void:
	for index in range(3):
		_chevron(b, Deck.p(0, deck.depth - 3 + index * 0.64, 0.031), 1.16, MINT)
	if deck.bridge:
		var bridge := A.new(A.pivot(deck.bridge, "Bridge"))
		bridge.box(Deck.p(0, 16, -0.26), Vector3(5, 0.52, 10), panel)
		for i in range(10):
			for side: int in [-1, 1]:
				bridge.box(Deck.p(2.26 * side, 11.5 + i, 0.013), Vector3(0.26, 0.025, 0.83), MINT, true)
				b.box(Deck.p(7.2 * side, 11.5 + i, 0.01), Vector3(0.35, 0.025, 0.76), A.ORANGE, true)
			_chevron(bridge, Deck.p(0, 11.5 + i, 0.025), 1.45, enamel)
		for side: int in [-1, 1]:
			for i in range(3):
				_chevron(b, Deck.p(10.6 * side, 9 + 1.3 * i, 0.033), 1.6, MINT)
			b.cylinder(Deck.p(0, 30 + 0.4 * side, 4), 0.18, 29.0, accent, Vector3.RIGHT)
			b.rod(Deck.p(11 * side, 30, 0), Deck.p(11 * side, 30, height), 0.58, ink)
			b.box(Deck.p(11 * side, 30, 6), Vector3(1.18, 1.5, 1.18), accent)
		bridge.finish()
		for side: int in [-1, 1]:
			b.rod(Deck.p(side * 4.5, 16, -34), Deck.p(side * 4.5, 16, -4.0), 0.08, accent)
			b.cylinder(Deck.p(side * 4.5, 16, -6.3), 1.56, 2.25, panel)
			b.cylinder(Deck.p(side * 4.5, 16, -5.7), 1.59, 0.24, tube, Vector3.UP, true)
	if deck.key == "L02C":
		for side: int in [-1, 1]:
			b.box(Deck.p(side * 7, 18, 0.034), Vector3(4, 0.04, 24), ink)
			for i in range(25):
				b.box(Deck.p(side * 7, 6 + i, 0.06), Vector3(4, 0.018, 0.08), accent)
				for j in [-1, 1]:
					b.box(Deck.p(side * 7 + j * 1.83, 6 + i, 0.08), Vector3(0.12, 0.03, 0.52), A.ORANGE, true)
	if deck.key == "L01C":
		b.rod(Deck.p(0, 30, -0.3), Deck.p(0, 30, 1.05), 0.2, A.COPPER)
		b.rod(Deck.p(0, 30, 0.32), Deck.p(-4, 30, 0.32), 0.18, A.COPPER)
	if deck.key == "L01B":
		A.pane(b.root, Deck.p(-12.85, 17, 4.2), Vector3(0.1, 5, 9), Color(0.37, 0.71, 0.88, 0.21))
	if deck.key == "L03B":
		for side: int in [-1, 1]:
			b.arc(Deck.p(side * 8, 22.6, 5.1), 2.28, 0.26, 0.25, accent, false, 0.6)
			b.rod(Deck.p(side * 8, 22.6, 7.1), Deck.p(side * 8, 22.6, height), 0.12, A.COPPER)
	for pad in deck.pads:
		for side: int in [-1, 1]:
			var place := pad + Vector3(side * 3.2, 0.047, 0)
			b.cylinder(place, 1.17, 0.043, MINT, Vector3.UP, true)
			b.cylinder(place + Vector3.UP * 0.014, 1, 0.044, ink)
			b.box(pad + Vector3(side * 2.8, 0.103, 0.34 * side), Vector3(0.98, 0.021, 0.16), MINT, true, Vector3(0, 0.7, 0))
		b.box(pad + Vector3.UP * 0.081, Vector3(6.4, 0.03, 0.15), MINT, true)
		b.sign_text("SIGN_DASH", pad + Vector3(0, 0.05, 1.33), 0.56, MINT, FLAT)
	for lift in deck.lifts:
		b.cylinder(lift + Vector3.UP * 0.036, 1.45, 0.06, ink)
		b.cylinder(lift + Vector3.UP * 0.064, 1.34, 0.04, MINT, Vector3.UP, true)
		b.cylinder(lift + Vector3.UP * 0.084, 1.225, 0.041, panel)
		b.cylinder(lift + Vector3.UP * 0.107, 0.47, 0.035, MINT, Vector3.UP, true)
		for j in range(8):
			var a := j * TAU / 8
			b.box(lift + Vector3(0, 0.113, 0.93).rotated(Vector3.UP, a), Vector3(0.16, 0.04, 0.47), MINT, true, Vector3(0, a, 0))
	for hook in deck.rings:
		b.rod(hook + Vector3.UP * 0.92, Vector3(hook.x, height, hook.z), 0.062, ink)
		b.box(Vector3(hook.x, height, hook.z), Vector3(0.62, 0.51, 0.58), accent)
		b.arc(hook, 0.79, 0.29, 0.38, ink, false, 0, 16)
		b.arc(hook, 0.79, 0.173, 0.42, MINT, true, 0, 16)
		b.ball(hook, Vector3.ONE * 0.27, MINT, true)
		b.cylinder(hook + Vector3.UP * 0.98, 0.27, 0.29, accent)
	if deck.free_mode:
		for z in [12, 24, 32, 40, 52]:
			b.box(Deck.p(0, z, height), Vector3(width + 0.98, 0.47, 0.37), ink)

func _skyline() -> void:
	b = A.new(A.pivot(deck, "City"))
	for side: int in [-1, 1]:
		var angle := 0.0 if side > 0 else PI
		for i in range(11 if deck.free_mode else 8):
			var d := i * 6.2 - 7.5
			var x := side * (width * 0.5 + _rng.randf_range(5, 23))
			var roof := _rng.randf_range(-2.0, 8.0)
			if deck.free_mode:
				roof += _rng.randf_range(3, 33)
			if deck.key == "L01C":
				roof = 11.5
			var at := Deck.p(x, d, roof)
			var shade := ink.lightened(_rng.randf_range(0.0, 0.12))
			b.box(at - Vector3.UP * 22, Vector3(5.8, 44, 5.75), shade)
			b.box(at + Vector3.UP * 0.23, Vector3(6, 0.65, 6.03), panel)
			b.box(at + Vector3.UP * 1.8, Vector3(3.42, 3.1, 1.92), shade)
			b.rod(at, at + Vector3.UP * 5.3, 0.083, ink)
			b.ball(at + Vector3.UP * 5.31, Vector3.ONE * 0.29, A.RED, true)
			var floors := 7 if deck.key == "L01C" else 12
			for row in range(floors):
				var windows := Vector3(-2.92 * side, -0.95 - row * 1.47, 0)
				b.box(at + windows, Vector3(0.17, 0.81, 5.4), TAR)
				for j in range(4):
					if _rng.randf() > 0.62:
						continue
					var centre := at + windows + Vector3(-0.095 * side, 0, j * 1.23 - 1.85)
					var glass := A.ORANGE if deck.free_mode else A.WARM
					b.box(centre, Vector3(0.066, 0.58, 0.78), glass, true)
			if deck.free_mode:
				_crane(at, side, angle)
	if deck.free_mode:
		# Huge slow freight sprocket framing a hot sky.
		var disc := Deck.p(0, depth + 27, 35.5)
		b.cylinder(disc, 20, 2.1, TAR, Vector3.FORWARD)
		b.cylinder(disc + Vector3.BACK * 1.13, 18.8, 0.49, Color("ff702a"), Vector3.FORWARD, true)
		b.cylinder(disc + Vector3.BACK * 1.5, 15.2, 0.47, ink, Vector3.FORWARD)
		b.arc(disc + Vector3.BACK * 1.93, 12.7, 0.35, 0.29, A.ORANGE, true, 0, 54)
		b.arc(disc + Vector3.BACK * 2.03, 6.0, 1.13, 0.45, A.ORANGE, true, 0, 42)
		for i in range(48):
			var a := i * PI / 24
			var radial := Vector3.UP.rotated(Vector3.BACK, a)
			var at := disc + radial * 20.78
			b.box(at, Vector3(1.7, 2.5, 3.6), TAR, false, Vector3(0, 0, a))
			if i % 3 == 0:
				b.box(disc + radial * 11.2 + Vector3.BACK * 2.31, Vector3(1.26, 13.4, 0.47), ink, false, Vector3(0, 0, a))
		for side: int in [-1, 1]:
			var base := Deck.p(18 * side, depth + 12)
			b.box(base, Vector3(2.79, 75, 3.7), TAR)
			b.box(base + Vector3.UP * 36.5, Vector3(3.52, 0.69, 3.98), A.ORANGE, true)
			_crane(base + Vector3.UP * 31.5, side, 0.0)
	b.finish()

func _crane(origin: Vector3, side: int, angle: float) -> void:
	var arm := Vector3(-side * 15.0, 9.0, 0)
	b.rod(origin, origin + Vector3.UP * 13, 0.58, ink)
	b.rod(origin + Vector3.UP * 13, origin + arm, 0.12, ink)
	b.rod(origin + Vector3.UP * 8, origin + arm, 0.45, ink)
	b.rod(origin + arm, origin + arm - Vector3.UP * 11, 0.063, ink)
	b.box(origin + arm - Vector3.UP * 11, Vector3(1.7, 2.1, 1.7), panel)
	b.box(origin + Vector3.UP * 8.4, Vector3(4, 2, 1.8), ink, false, Vector3(0, angle, 0))

func _lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-24, 158, 0) if deck.free_mode else Vector3(-19, 58, 0)
	sun.light_color = Color("ffae65") if deck.free_mode else main_light.lightened(0.21)
	sun.light_energy = 3.25 if deck.free_mode else 2.05
	sun.shadow_enabled = deck.free_mode
	sun.directional_shadow_max_distance = 68.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.shadow_opacity = 0.63
	deck.add_child(sun)
	var count := 4 if not deck.free_mode else 5
	for side: int in [-1, 1]:
		for i in range(count):
			var light := OmniLight3D.new()
			light.position = Deck.p(side * width * 0.19, (i + 0.5) * depth / count, 5.3)
			light.omni_range = 12 if not deck.free_mode else 18
			light.omni_attenuation = 1.2
			light.light_color = main_light if (i + side) % 3 else Color("8eddec")
			light.light_energy = 5.2 if not deck.free_mode else 8.9
			deck.add_child(light)
