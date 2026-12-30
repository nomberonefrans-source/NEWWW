extends RefCounted
## Common walls in House Zero are apartment facades behind pressure glass.
## No hit boxes or combat layers on the people, laundry or furniture.
const A := preload("res://levels/assembly.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const FOG := Color("8d9889")
const BIRCH := Color("d8a565")
const TEA := Color("4a2b24")
const FIRE := Color("d83f1b")
const WOOL := Color("a53521")
const SLATE := Color("16242f")
const CURTAIN := Color("76261e")
const HULL := Color("254c56")
const DUSK := Color("8a6963")
const TAN := Color("e6c891")
var keeps := {}
var kept := {}
var marks: Array[Node3D] = []
var hand: Node3D
var house: Node3D
var deck: Deck
var b: Assembly
var float_gauges: Array[Node3D] = []
var antenna: Node3D
var _rng := RandomNumberGenerator.new()

func build(space: Deck) -> void:
	deck = space
	_rng.seed = space.key.unicode_at(3) * 771
	b = A.new(A.pivot(deck.geometry, "Quarter"))
	match deck.key.left(3):
		"L07": _housing()
		"L08": _pontoons()
		"L09": _gantry()
	for pair in deck.sockets:
		for tip in pair:
			b.cylinder(tip - Y * 0.956, 0.608, 0.056, A.DARK)
			b.cylinder(tip - Y * 0.921, 0.507, 0.028, A.COPPER)
			b.cylinder(tip - Y * 0.889, 0.403, 0.043, SLATE)
			for i in range(4):
				var d := X.rotated(Y, i * PI * 0.5)
				b.cylinder(tip - Y * 0.876 + d * 0.41, 0.036, 0.048, A.BONE)
	b.finish(true)

func install(root: Node3D, code: String) -> void:
	if code not in ["Z07", "TOKEN"]:
		kept[code] = true
	match code:
		"WINDOW": _answer(root)
		"TESTIMONY", "ASSEMBLY": _camera(root, code)
		"Z07": _height(root)
		"RELAY_L", "RELAY_R", "CONNECT", "PONTOON": _fuse(root, code)
		"TOKEN": _token(root)

func sync(tick: int, op: Operation) -> void:
	if hand:
		hand.visible = op.replied_at >= 0
		if hand.visible:
			hand.position.x = -0.02 - 0.5 * pow(1.0 - clampf((tick - op.replied_at) / 28.0, 0.0, 1.0), 2.0)
		for i in range(marks.size()):
			marks[i].visible = op.knock_at >= 0 and tick - op.knock_at >= i * Deck.V.knock_interval and not hand.visible
	if house:
		var rise := 1.0 if not deck.opened else 0.0
		house.position.y = move_toward(house.position.y, -rise, 0.009)
	if antenna:
		antenna.visible = deck.opened and tick % 66 < 32
	for code: String in keeps:
		var display: Node3D = keeps[code]
		display.visible = op.used.has(code)
	for i in range(float_gauges.size()):
		var p := float_gauges[i]
		p.position.y = move_toward(p.position.y, 0.368 if deck.opened else -0.387, 0.012 * (i + 1))

func _resident(at: Vector3, side: int, tall: float) -> void:
	var width := tall * 0.253
	b.ball(at + Y * 0.482 * tall, Vector3(width, 0.547 * tall, 1.65 * width), A.DARK)
	b.ball(at + Y * 0.876 * tall, Vector3(width, 0.282 * tall, width * 0.979), TEA)
	b.ball(at + Y * 0.925 * tall + X * side * 0.035, Vector3(width * 1.087, 0.207 * tall, width * 1.122), A.DARK)
	for s: int in [-1, 1]:
		var sole := at + Z * s * width * 0.39
		b.cylinder(sole + Y * tall * 0.169, width * 0.251, 0.351 * tall, A.DARK)
		var shoulder := at + Z * s * width * 0.697 + Y * tall * 0.624
		var elbow := shoulder - X * side * 0.093 - Y * 0.329
		b.rod(shoulder, elbow, 0.096, A.DARK)
		b.rod(elbow, elbow - X * 0.318 * side + Y * (0.114 + 0.193 * s), 0.064, TEA)

func _flat(p: Vector3, side: int, w: float, bright: bool) -> void:
	var c := A.WARM if bright else Color("865a44")
	var axis := X * side
	b.box(p + axis * 1.87, Vector3(0.091, 3.164, w), c, bright)
	b.box(p - Y * 1.49 + axis * 0.87, Vector3(1.987, 0.079, w), TEA)
	b.box(p + Y * 1.372 + axis * 0.664, Vector3(1.786, 0.116, w), TEA)
	for s: int in [-1, 1]:
		var corner := p + Z * (w * 0.5 - 0.125) * s
		b.box(corner + axis * 0.79, Vector3(2.272, 3.401, 0.243), TEA)
		b.box(corner - axis * 0.303, Vector3(0.122, 3.511, 0.067), BIRCH)
		for i in range(3):
			b.box(corner - Z * (0.128 * i + 0.24) * s + axis * (0.106 + i % 2 * 0.068),
					Vector3(0.116, 2.551 - i * 0.251, 0.163), CURTAIN)
	b.box(p - Y * 1.268, Vector3(0.377, 0.226, w), BIRCH)
	b.box(p + Y * 0.731, Vector3(0.143, 0.105, w), TEA)
	b.box(p + Z * 0.613, Vector3(0.125, 2.716, 0.113), TEA)
	var shade := p + axis * 0.973 + Y * 0.759 - Z * 0.426
	b.cylinder(shade, 0.294, 0.276, BIRCH)
	b.cylinder(shade + Y * 0.328, 0.031, 0.612, TEA)
	b.ball(shade - Y * 0.151, Vector3.ONE * 0.207, c, bright)
	if bright:
		_resident(p + X * side * 0.723 - Y * 1.38 - Z * 0.419, side, _rng.randf_range(1.412, 1.921))
	var ledge := p + axis * 0.119 - Y * 1.061 + Z * 1.054
	b.cylinder(ledge, 0.148, 0.246, WOOL)
	for j in range(4):
		var d := Z.rotated(Y, j * 0.733)
		b.rod(ledge, ledge + d * 0.164 + Y * (0.136 + 0.138 * j), 0.042, HULL)

func _housing() -> void:
	var span := deck.width * 0.5
	var d := deck.depth
	var h := deck.height
	var corridor := deck.key == "L07A"
	var doors := 9 if corridor else ceili(d / 4.2)
	var step := d / doors
	for s: int in [-1, 1]:
		var center := Deck.p(s * span, d * 0.5)
		b.box(center + Y * 0.262, Vector3(0.113, 0.524, d), TEA)
		for k in range(floori(h / 3.6)):
			var foot := center + Y * 3.579 * k
			b.box(foot + Y * 0.206, Vector3(0.312, 0.526, d), TEA)
			b.box(foot + Y * 0.439, Vector3(0.507, 0.102, d), TAN)
			b.box(foot + Y * 3.483, Vector3(0.411, 0.427, d), HULL)
			b.box(foot + Y * 3.281, Vector3(0.447, 0.047, d), BIRCH, true)
			if k:
				b.cylinder(foot + Y * 0.597 - X * s * 0.451, 0.094, d, A.COPPER, Z)
			for i in range(doors):
				var pos := foot + Y * 1.794 + Z * ((doors - 1) * 0.5 - i) * step
				_flat(pos, s, step, (i * 2 + s + k) % 4 != 1 or corridor)
				if corridor and not k:
					var number := i * 2 + (1 if s < 0 else 2)
					b.sign_text("%02d" % number, pos - X * 0.206 * s + Y * 1.673, 0.458, A.WARM,
							-Y * s * PI * 0.5)
		b.box(center + Y * (h - 0.861), Vector3(0.499, 2.974, d), TEA)
		for i in range(doors + 1):
			var edge := Deck.p(s * (span - 0.156), i * step, h * 0.5)
			b.box(edge, Vector3(0.429, h, 0.228), HULL)
			b.box(edge - X * 0.15 * s, Vector3(0.259, h, 0.09), TAN)
		A.pane(deck.geometry, center - X * s * 0.064 + Y * 0.5 * h, Vector3(0.025, h, d), Color(0.36, 0.62, 0.68, 0.096))
	var ceiling := Deck.p(0, d * 0.5, h + 0.163)
	b.box(ceiling, Vector3(deck.width, 0.348, d), HULL)
	for j in range(doors):
		var rise := Deck.p(0, (j + 0.5) * step, h - 0.21)
		b.box(rise, Vector3(deck.width, 0.413, 0.239), TEA)
		b.box(rise - Y * 0.195, Vector3(deck.width, 0.112, 0.207), TAN)
		for s: int in [-1, 1]:
			b.rod(rise + X * span * s, rise + X * span * 0.64 * s - Y * 1.598, 0.107, BIRCH)
			b.rod(rise + X * span * 0.64 * s, rise + X * span * s - Y * 2.319, 0.173, WOOL)
		if j % 2 == 0:
			var lamp := rise - Y * 1.485
			b.rod(rise, lamp, 0.041, TEA)
			b.cylinder(lamp, 0.827, 0.62, CURTAIN)
			b.cylinder(lamp - Y * 0.217, 0.854, 0.244, A.GOLD, Y, true)
			b.cylinder(lamp - Y * 0.347, 0.621, 0.136, A.WARM, Y, true)
		else:
			for s: int in [-1, 1]:
				var start := rise + X * span * 0.429 * s - Y * 0.89
				b.rod(start, start + X * s * (span * 0.557) - Y * 1.987, 0.033, A.DARK)
				for k in range(5):
					var p := start + X * s * k * span * 0.106 - Y * (0.375 * k)
					b.box(p - Y * 0.59, Vector3(0.659 + k * 0.074, 1.214, 0.034), TAN if k % 2 else CURTAIN,
							false, Vector3(0.059 * k, 0, -s * 0.167))
	if corridor:
		_runner()
	elif deck.key == "L07C":
		_proscenium()

func _runner() -> void:
	var total := deck.depth
	var middle := Deck.p(0, total * 0.5)
	b.box(middle - Y * 0.282, Vector3(deck.width, 0.5, total), TEA)
	for j in range(40):
		for i in range(6):
			var at := middle + Z * (i - 2.5) * total / 6.0 + X * (j - 19.5) * 0.4
			b.box(at - Y * 0.033, Vector3(0.394, 0.066, total / 6.0 - 0.024),
					BIRCH.darkened(_rng.randf_range(0.036, 0.354)))
	b.box(middle + Y * 0.009, Vector3(4.618, 0.017, total), CURTAIN)
	for s: int in [-1, 1]:
		for n in range(3):
			b.box(middle + X * s * (1.89 + n * 0.152) + Y * 0.021,
					Vector3(0.045, 0.008, total), TAN if n != 1 else HULL)
		for j in range(32):
			var at := Deck.p(s * 2.042, (j + 0.5) * total / 32, 0.028)
			b.box(at, Vector3(0.206, 0.009, 0.206), BIRCH, false, Y * PI * 0.25)
	for i in range(8):
		var badge := Deck.p(0, (i + 0.5) * total / 8, 0.022)
		for j in range(4):
			var angle := PI * 0.5 * j + PI * 0.25
			b.box(badge + X.rotated(Y, angle) * 0.807, Vector3(0.041, 0.007, 1.642), BIRCH, false, Y * angle)

func _proscenium() -> void:
	for side: int in [-1, 1]:
		var edge := Deck.p(8.793 * side, 27.236, 5.179)
		for j in range(8):
			b.cylinder(edge + X * side * 0.493 * j, 0.372, 10.138, CURTAIN if j % 2 else WOOL)
			b.cylinder(edge + X * side * 0.493 * j - Y * 3.49, 0.416, 0.307, BIRCH)
		b.rod(edge + Y * 4.9, edge + Y * 8.891, 0.093, A.COPPER)
		b.box(Deck.p(side * 5.714, 28.983, 6.33), Vector3(4.654, 2.92, 0.309), TEA)
		b.sign_text("417", Deck.p(side * 5.714, 28.81, 6.33), 2.141, A.WARM)
	b.cylinder(Deck.p(0, 27.236, 10.183), 0.21, 26.04, A.COPPER, X)
	b.box(Deck.p(0, 27.09, 8.993), Vector3(13.536, 1.539, 0.181), WOOL)
	b.sign_text("TENANT_ASSEMBLY", Deck.p(0, 26.988, 9.013), 1.192, A.WARM)

func _answer(root: Node3D) -> void:
	root.rotation.y = PI * 0.5
	var f := A.new(root)
	f.box(Vector3(0, 0.726, -0.202), Vector3(1.941, 0.586, 0.128), TEA)
	f.sign_text("TENANT_HOME", Vector3(0, 0.727, -0.124), 0.231, A.BONE)
	for s: int in [-1, 1]:
		f.box(X * 0.571 * s, Vector3(0.056, 0.582, 0.074), A.GOLD, true)
		for j: int in [-1, 1]:
			f.box(Vector3(0.496 * s, 0.298 * j, 0), Vector3(0.189, 0.068, 0.074), A.GOLD, true)
	f.finish()
	for i in range(3):
		var marker := A.pivot(root, "Tap", Vector3(0.206 * (i - 1), 0, -0.014))
		marks.append(marker)
		var bar := A.new(marker)
		bar.box(Vector3.ZERO, Vector3(0.085, 0.395, 0.054), A.WHITE, true)
		bar.finish()
	hand = A.pivot(root, "Response")
	var signal_arm := A.new(hand)
	signal_arm.box(-Y * 0.429 - Z * 0.271, Vector3(0.191, 0.787, 0.143), WOOL, false, X * 0.438)
	signal_arm.ball(-Z * 0.099, Vector3(0.281, 0.327, 0.083), TAN)
	for i in range(4):
		var top := Vector3(0.105 * (i - 1.5), 0.348 - absf(i - 1.53) * 0.054, -0.097)
		signal_arm.rod(Vector3(0.046 * (i - 1.5), 0.056, -0.093), top, 0.034, TAN)
		signal_arm.ball(top, Vector3.ONE * 0.072, TAN)
	signal_arm.rod(-Z * 0.088, Vector3(0.221, 0.057, -0.094), 0.039, TAN)
	signal_arm.box(-Y * 0.527, Vector3(0.164, 0.164, 0.051), A.WHITE, true)
	signal_arm.finish()

func _height(root: Node3D) -> void:
	var f := A.new(root)
	root.rotation.y = -PI * 0.5
	f.box(Vector3.ZERO, Vector3(0.637, 2.303, 0.151), BIRCH)
	for i in range(21):
		var p := Vector3(0, (i - 10) * 0.098, 0.083)
		f.box(p, Vector3(0.454 if i % 5 == 0 else 0.239, 0.016, 0.033), TEA)
	f.box(Vector3(0, 0.247, 0.116), Vector3(0.841, 0.267, 0.061), A.DARK)
	f.sign_text("TENANT_PAST", Vector3(0, 0.248, 0.161), 0.134, A.WARM)
	f.box(Vector3(0, 0.475, 0.113), Vector3(0.556, 0.023, 0.055), A.TEAL, true)
	f.finish()

func _camera(root: Node3D, code: String) -> void:
	var f := A.new(root)
	for i in range(3):
		var toe := X.rotated(Y, i * TAU / 3) * 0.509 - Y * (1.11 if code == "ASSEMBLY" else 1.386)
		f.rod(toe, -Y * 0.365, 0.049, A.COPPER)
	f.box(Vector3.ZERO, Vector3(1.131, 0.831, 0.691), SLATE)
	f.box(-Z * 0.044, Vector3(1.152, 0.851, 0.407), HULL)
	for i in range(3):
		f.cylinder(Z * (0.424 + i * 0.113), 0.351 - i * 0.023, 0.148, TEA if i != 1 else BIRCH, Z)
	f.cylinder(Z * 0.728, 0.25, 0.053, A.DARK, Z)
	f.arc(Z * 0.744, 0.249, 0.023, 0.039, A.TEAL, true)
	f.ball(Vector3(0.068, 0.063, 0.764), Vector3(0.117, 0.091, 0.048), A.WHITE, true)
	f.box(Y * 0.584, Vector3(1.482, 0.319, 0.214), WOOL)
	f.sign_text("TENANT_PANEL", Vector3(0, 0.581, 0.122), 0.15, A.WHITE)
	f.box(Vector3(0.434, 0.249, 0.346), Vector3(0.132, 0.093, 0.058), A.GOLD, true)
	f.finish()
	var proof := A.pivot(root, "OnAir")
	keeps[code] = proof
	f = A.new(proof)
	f.box(Vector3(0, 0.802, 0.096), Vector3(1.477, 0.087, 0.067), A.TEAL, true)
	if code == "TESTIMONY":
		var paper := Vector3(0, -0.409, 1.044)
		f.box(paper, Vector3(0.732, 1.047, 0.02), A.BONE)
		for i in range(11):
			f.box(paper + Vector3(0, -0.18 + i * 0.041, 0.018), Vector3(0.525, 0.014, 0.017), TEA)
		f.sign_text("TENANT_NOTE", paper + Y * 0.379 + Z * 0.027, 0.064, TEA)
		f.sign_text("TENANT_IVA", paper - Y * 0.341 + Z * 0.025, 0.083, WOOL, Z * 0.071)
		f.arc(paper + Vector3(0.201, -0.27, 0.041), 0.128, 0.015, 0.013, WOOL)
	f.finish()

func _fuse(root: Node3D, code: String) -> void:
	var f := A.new(root)
	if code == "RELAY_L" or code == "RELAY_R":
		root.rotation.y = -signf(root.position.x) * 1.242
	f.box(-Y * 0.716, Vector3(0.682, 0.983, 0.639), HULL)
	f.box(-Y * 1.019, Vector3(1.339, 0.199, 0.994), SLATE)
	f.box(Y * 0.121, Vector3(1.706, 1.338, 0.526), SLATE)
	f.box(Vector3(0, 0.172, 0.26), Vector3(1.583, 1.116, 0.147), A.COPPER)
	f.box(Vector3(0, 0.567, 0.364), Vector3(1.484, 0.273, 0.057), A.DARK)
	var key := "TENANT_" + code.trim_prefix("RELAY_")
	f.sign_text(key, Vector3(0, 0.575, 0.409), 0.177, A.BONE)
	for s: int in [-1, 1]:
		f.cylinder(Vector3(0.384 * s, 0.011, 0.383), 0.251, 0.157, A.INK, Z)
		f.cylinder(Vector3(0.384 * s, 0.011, 0.481), 0.209, 0.061, BIRCH, Z)
		for i in range(4):
			var angle := PI * 0.5 * i
			f.cylinder(Vector3(s * 0.384, 0.011, 0.539) + X.rotated(Z, angle) * 0.13, 0.056, 0.121, A.DARK, Z)
		f.rod(Vector3(s * 0.331, -0.278, 0.373), Vector3(s * 0.512, -0.591, 0.631), 0.066, SLATE)
	f.cylinder(Vector3(0, -0.582, 0.624), 0.091, 1.157, FIRE, X)
	if code == "CONNECT":
		for i in range(4):
			var x := 0.417 * (i - 1.5)
			f.box(Vector3(x, 1.226, -0.059), Vector3(0.413, 1.101, 0.351), SLATE)
			f.box(Vector3(x, 1.226, 0.115), Vector3(0.286, 0.911, 0.076), HULL)
			var n := A.pivot(root, "Float", Vector3(x, 1.185, 0.211))
			var ball := A.pivot(n, "Lamp")
			float_gauges.append(ball)
			var light := A.new(ball)
			light.ball(Vector3.ZERO, Vector3.ONE * 0.246, Color("8bf144"), true)
			light.finish()
	f.finish()
	var done := A.pivot(root, "Conducting")
	keeps[code] = done
	f = A.new(done)
	for s: int in [-1, 1]:
		f.cylinder(Vector3(s * 0.387, 0.009, 0.542), 0.231, 0.181, A.TEAL, Z, true)
		f.cylinder(Vector3(s * 0.387, 0.009, 0.612), 0.189, 0.143, HULL, Z)
		f.cylinder(Vector3(s * 0.387, 0.009, 0.715), 0.079, 0.161, A.WARM, Z, true)
	f.box(Y * 0.78 + Z * 0.294, Vector3(1.706, 0.081, 0.134), A.TEAL, true)
	f.finish()

func _token(root: Node3D) -> void:
	var f := A.new(root)
	f.cylinder(-Y * 1.063, 0.749, 0.167, HULL)
	f.cylinder(-Y * 0.697, 0.191, 0.651, A.COPPER)
	f.box(Vector3.ZERO, Vector3(0.596, 0.787, 0.098), BIRCH)
	f.arc(Vector3(0, 0.391, 0.041), 0.163, 0.026, 0.049, A.WARM, true)
	f.box(Z * 0.069, Vector3(0.569, 0.227, 0.036), A.DARK)
	f.sign_text("TENANT_ADA", Z * 0.09, 0.099, A.WARM)
	f.finish()

func _ribs(safety: Color) -> void:
	var w := deck.width
	var h := deck.height
	var d := deck.depth
	var bays := ceili(d / 6.0)
	for s: int in [-1, 1]:
		var axis := Deck.p(w * 0.313 * s, d * 0.5, h - 0.663)
		b.box(axis, Vector3(0.347, 1.324, d), HULL)
		b.box(axis - Y * 0.617, Vector3(0.822, 0.212, d), safety)
		b.box(axis - Y * 0.732, Vector3(0.127, 0.037, d), A.WARM, true)
		for i in range(3):
			b.cylinder(axis + X * s * (1.166 + 0.777 * i) - Y * (0.354 + i * 0.614), 0.359, d,
					A.COPPER if i == 1 else SLATE, Z)
		for j in range(bays):
			var beam := Deck.p(0, (j + 0.5) * d / bays, h - 0.21)
			b.box(beam + X * w * s * 0.248, Vector3(w * 0.497, 0.36, 0.529), SLATE)
			b.rod(beam + X * w * s * 0.283, beam + X * w * s * 0.487 - Y * 5.322, 0.216, A.STEEL_2)
			var panel := beam + X * w * s * 0.15
			b.box(panel - Y * 0.296, Vector3(w * 0.086, 0.158, 0.382), A.TEAL, true)
			for n in range(4):
				axis = beam + X * w * s * (0.351 + 0.039 * n)
				var low := Y * (1.429 + 0.896 * n)
				b.rod(axis - low, axis, 0.056, safety)

func _pontoons() -> void:
	_ribs(WOOL)
	var h := deck.height
	var d := deck.depth
	for s: int in [-1, 1]:
		var pipe := Deck.p(s * 2.532, d * 0.5, h - 0.419)
		b.cylinder(pipe, 0.296, d, FIRE, Z)
		for i in range(9):
			b.cylinder(pipe + Z * (i - 4) * d / 9.0, 0.388, 0.176, A.STEEL, Z)
		if deck.key == "L08A":
			_buoy(Deck.p(18 * s, 12, 2.58), s + 2)
			_buoy(Deck.p(18 * s, 25, 2.58), s + 3)
		if deck.key == "L08B":
			for j in range(2):
				var center := Deck.p(s * 10, 12 + 16 * j, 2.5)
				_buoy(center, 2 * j + (1 if s < 0 else 2))
				var cable := center + Y * 3.01
				b.rod(cable, Vector3(pipe.x, pipe.y, cable.z), 0.062, A.GOLD)
				b.rod(cable, Vector3(cable.x, h - 0.59, cable.z), 0.11, SLATE)
				for i in range(8):
					b.box(cable + Y * (0.34 + i * 1.473), Vector3(0.224, 0.443, 0.22), BIRCH)
	if deck.key == "L08C":
		house = A.pivot(deck.equipment, "District", -Y)
		var flats := A.new(house)
		for s: int in [-1, 1]:
			for i in range(5):
				for j in range(5):
					var p := Deck.p(s * 21, 6 + i * 5.8, 2.71 * j - 0.27)
					flats.box(p, Vector3(0.332, 2.72, 5.85), DUSK)
					flats.box(p - X * s * 0.169, Vector3(0.184, 1.989, 4.762), SLATE)
					for k in range(3):
						flats.box(p - X * s * 0.261 + Z * (k - 1) * 1.536, Vector3(0.076, 1.691, 1.352),
								TAN if k % 2 else BIRCH, true)
					flats.box(p - X * s * 0.857 - Y * 1.13, Vector3(1.607, 0.203, 5.663), SLATE)
		flats.finish()
		for s: int in [-1, 1]:
			b.cylinder(Deck.p(4.14 * s, 19, 3.419), 0.26, 8.061, FIRE, Z)
			b.box(Deck.p(3.269 * s, 19, 4.026), Vector3(0.379, 0.041, 8.07), A.GOLD, true)

func _buoy(center: Vector3, number: int) -> void:
	b.cylinder(center, 2.925, 4.959, FIRE)
	for i in range(16):
		var n := X.rotated(Y, i * PI / 8.0)
		b.cylinder(center + n * 2.722, 0.396, 4.758, WOOL if i % 3 else FIRE)
		b.box(center + n * 3.079, Vector3(0.074, 4.747, 0.164), A.BONE, false, Y * i * PI / 8.0)
	for h in [-2.342, -1.473, 1.462, 2.33]:
		b.cylinder(center + Y * h, 3.132, 0.207, SLATE)
		b.cylinder(center + Y * h - Y * 0.021, 3.151, 0.066, BIRCH)
	b.cylinder(center + Y * 2.404, 2.749, 0.181, A.STEEL)
	b.cylinder(center + Y * 2.502, 1.548, 0.029, SLATE)
	b.cylinder(center + Y * 2.544, 0.903, 0.066, A.GOLD, Y, true)
	for s: int in [-1, 1]:
		var p := center + Z * 3.108 * s
		b.box(p, Vector3(2.356, 2.462, 0.176), SLATE)
		b.sign_text("%02d" % number, p + Z * s * 0.111, 1.436, A.BONE, Y * (PI if s < 0 else 0.0))

func _gantry() -> void:
	_ribs(A.COPPER)
	var height := deck.height
	var depth := deck.depth
	var span := deck.width * 0.5
	for s: int in [-1, 1]:
		var base := Deck.p(s * span * 0.51, depth * 0.5, height - 0.41)
		for j in [0, 1]:
			b.box(base - Y * j * 1.846, Vector3(0.681, 0.291, depth), A.COPPER)
		for j in range(24):
			var at := base + Z * (j - 12) * depth / 24
			b.rod(at - Y * (j % 2) * 1.846, at + Z * depth / 24 - Y * (1 - j % 2) * 1.846, 0.118, FIRE)
		for i in range(4):
			var carrier := Deck.p(s * span * 0.527, (0.5 + i) * depth * 0.25, height - 2.46)
			var lower := carrier - Y * (2.443 + i % 2 * 1.518)
			b.box(carrier, Vector3(1.669, 0.875, 2.714), SLATE)
			b.cylinder(carrier, 0.638, 1.841, FIRE, X)
			b.cylinder(carrier, 0.394, 1.987, SLATE, X)
			b.rod(carrier, lower, 0.089, A.EDGE)
			b.box(lower, Vector3(0.65, 0.691, 0.563), A.COPPER)
			b.arc(lower - Y * 0.621, 0.479, 0.165, 0.241, BIRCH, false, 0.91, 13)
	var ceiling := Deck.p(0, depth * 0.5, height + 0.806)
	b.box(ceiling, Vector3(deck.width, 0.551, depth), A.INK)
	for i in range(2):
		var at := Deck.p(0, depth * (0.223 + i * 0.41), height * 0.719)
		b.box(at, Vector3(deck.width, 0.517, 1.697), SLATE)
		for s: int in [-1, 1]:
			b.box(at + X * s * span * 0.583, Vector3(span * 0.596, 0.64, 1.891), FIRE)
			for j in range(12):
				b.box(at + X * s * span * (j * 0.048 + 0.311) + Z * 0.967,
						Vector3(0.213, 0.604, 0.029), A.DARK, false, Z * -0.423)
	if deck.key == "L09B":
		var seat := Deck.p(-17.753, 27.811, 0.651)
		b.cylinder(seat - Y * 0.281, 0.247, 0.612, SLATE)
		b.box(seat, Vector3(0.911, 0.217, 0.951), BIRCH)
		b.box(seat + Y * 0.549 - X * 0.38, Vector3(0.223, 1.245, 0.942), TEA)
	if deck.key == "L09C":
		var p := Deck.p(0, depth - 3.226, 12.17)
		b.box(p - Z * 1.359, Vector3(5.413, 3.294, 0.564), SLATE)
		b.box(p - Z * 1.046, Vector3(5.13, 3.21, 0.104), Color("e48432"), true)
		for s: int in [-1, 1]:
			b.box(p + Y * s * 1.709, Vector3(6.641, 0.563, 3.645), WOOL)
			for k in range(2):
				var point := p + X * s * (2.491 - k * 1.784) + Z * 1.531
				b.rod(point - Y * 1.611, point + Y * 1.611, 0.126, SLATE)
				b.rod(point + Y * 1.611, point + Y * 7.438, 0.079, A.COPPER)
			b.box(p + X * s * 1.615 + Z * 1.72, Vector3(2.272, 0.103, 0.136), A.GOLD, true)
		b.box(p - Y * 0.953 + Z * 1.116, Vector3(4.988, 1.051, 0.826), SLATE)
		b.ball(p + Y * 0.043, Vector3(1.381, 1.509, 0.653), A.DARK)
		b.ball(p + Y * 0.953, Vector3(0.714, 0.773, 0.856), A.DARK)
		b.box(p + Y * 1.77 + Z * 1.854, Vector3(8.567, 0.871, 0.451), A.DARK)
		b.sign_text("TENANT_TUG", p + Y * 1.81 + Z * 2.126, 0.511, A.WARM)
		b.cylinder(p + Vector3(4.216, 2.384, 0.823), 0.086, 5.264, A.EDGE)
		antenna = A.pivot(deck.equipment, "RadioKey", p + Vector3(4.216, 5.014, 0.823))
		var lamp := A.new(antenna)
		lamp.ball(Vector3.ZERO, Vector3.ONE * 0.439, A.TEAL, true)
		lamp.finish()
		A.pane(deck.geometry, p + Z * 1.443, Vector3(5.036, 2.913, 0.027), Color(0.4, 0.8, 0.95, 0.23))
