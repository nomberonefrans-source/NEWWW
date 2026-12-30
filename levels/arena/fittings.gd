extends RefCounted
## The operator can look back at every latched control and still read the result.
## Art follows the mission state, including when restored from a checkpoint.
const A := preload("res://levels/assembly.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.BACK
const LEATHER := Color("613b2b")
const BRASS := Color("cb8942")
const IVORY := Color("f2dcb1")
const REEF := Color("146961")
const OXIDE := Color("bb3e23")
const CHARCOAL := Color("251c1b")
const PAPER := Color("ffde9d")

var switches := {}
var lights := {}
var digits := {}
var wheels := {}
var frame: Node3D
var dial: Node3D

func build(root: Node3D, code: String) -> void:
	match code:
		"HOMES", "AIRFLOW":
			_meter(root, code)
		"FLOW", "VALVE_1", "VALVE_2", "VALVE_3", "DIVERT":
			_wheel(root, code)
		"PHOTO":
			_group(root)

func sync(op: Operation) -> void:
	for code: String in lights:
		var active := op.used.has(code)
		lights[code].visible = active
		if switches.has(code):
			switches[code].rotation.x = -0.68 if active else 0.74
			digits[code].visible = active
		if wheels.has(code):
			var axle: Node3D = wheels[code]
			axle.rotation.z = move_toward(axle.rotation.z, 1.501 if active else 0.0, 0.087)
	if frame:
		var flipped := op.done.has("FLOW") and not op.used.has("PHOTO")
		frame.rotation.y = move_toward(frame.rotation.y, PI if flipped else 0.0, 0.186)
		# Swing the frame away from the wall before turning it over.
		frame.position.z = sin(frame.rotation.y) * 0.861
	if dial:
		var part: Dictionary = op.deck.destructibles.CASING
		dial.rotation.z = lerpf(1.82, -1.82, float(part.hp) / part.max)

func _lamp(root: Node3D, code: String, point: Vector3, width: float) -> void:
	var light := A.pivot(root, "Indicator", point)
	var stripe := A.new(light)
	lights[code] = light
	stripe.box(Vector3.ZERO, Vector3(width, 0.079, 0.032), A.TEAL, true)
	for sign_: int in [-1, 1]:
		stripe.rod(Vector3(sign_ * width * 0.481, -0.009, -0.019), Vector3(sign_ * width * 0.481, -0.169, -0.019),
				0.026, A.TEAL, true)
	stripe.finish()

func _meter(root: Node3D, code: String) -> void:
	var b := A.new(root)
	root.rotation.y = -signf(root.position.x) * 0.62
	var trim := BRASS if code == "HOMES" else REEF
	b.box(Y * -0.94, Vector3(1.41, 0.381, 0.784), CHARCOAL)
	b.box(Y * -0.799, Vector3(1.23, 0.184, 0.718), trim)
	b.box(Y * -0.44, Vector3(1.038, 0.742, 0.592), A.INK)
	for j in range(6):
		b.box(Vector3(0, -0.706 + j * 0.067, 0.291), Vector3(0.861, 0.026, 0.097), A.STEEL_2)
	b.box(Y * 0.301, Vector3(1.47, 1.534, 0.57), CHARCOAL)
	b.box(Vector3(0, 0.348, 0.264), Vector3(1.421, 1.421, 0.144), trim)
	b.box(Vector3(0, 0.401, 0.326), Vector3(1.303, 1.214, 0.094), A.INK)
	b.box(Vector3(0, 0.806, 0.384), Vector3(1.227, 0.269, 0.051), IVORY)
	b.sign_text("STATION_" + code, Vector3(0, 0.805, 0.416), 0.209, A.DARK)
	for i in range(3):
		var p := Vector3((i - 1) * 0.346, 0.363, 0.382)
		b.box(p, Vector3(0.319, 0.411, 0.081), A.DARK)
		b.box(p, Vector3(0.184, 0.034, 0.087), A.EDGE)
	var lit := A.pivot(root, "Register", Vector3(0, 0.363, 0.439))
	var numbers := A.new(lit)
	digits[code] = lit
	var result := "000" if code == "HOMES" else "417"
	for i in range(3):
		var offset := X * (i - 1) * 0.346
		numbers.box(offset, Vector3(0.317, 0.418, 0.032), CHARCOAL)
		numbers.sign_text(result[i], offset + Z * 0.023, 0.422, A.GOLD)
	numbers.finish()
	b.cylinder(Vector3(0, -0.133, 0.394), 0.212, 1.071, CHARCOAL, X)
	for s: int in [-1, 1]:
		b.box(Vector3(s * 0.492, -0.119, 0.386), Vector3(0.17, 0.393, 0.32), trim)
		b.cylinder(Vector3(s * 0.471, -0.106, 0.579), 0.074, 0.167, BRASS, Z)
		for h in [-0.313, 1.021]:
			b.cylinder(Vector3(s * 0.663, h, 0.349), 0.026, 0.034, A.EDGE, Z)
		b.box(Vector3(s * 0.52, 1.151, 0), Vector3(0.159, 0.167, 0.167), A.GOLD, true)
	var lever := A.pivot(root, "Lever", Vector3(0, -0.142, 0.48))
	switches[code] = lever
	var hand := A.new(lever)
	for s: int in [-1, 1]:
		hand.box(Vector3(s * 0.283, 0, 0.147), Vector3(0.068, 0.118, 0.416), BRASS)
	hand.cylinder(Z * 0.347, 0.081, 0.783, OXIDE, X)
	hand.cylinder(Z * 0.347, 0.083, 0.582, IVORY, X)
	hand.finish()
	_lamp(root, code, Vector3(0, 1.096, 0.306), 1.29)
	b.finish(true)

func _wheel(root: Node3D, code: String) -> void:
	var b := A.new(root)
	var numbered := code.begins_with("VALVE")
	root.rotation.y = -signf(root.position.x) * 0.86
	b.cylinder(-Y * 0.987, 0.654, 0.239, A.DARK)
	b.cylinder(-Y * 0.578, 0.278, 0.79, A.COPPER)
	b.cylinder(-Y * 0.798, 0.402, 0.174, REEF)
	b.cylinder(Vector3.ZERO, 0.634, 0.381, A.STEEL, Z)
	b.cylinder(Z * 0.19, 0.581, 0.106, REEF, Z)
	b.cylinder(Z * 0.23, 0.462, 0.098, CHARCOAL, Z)
	b.cylinder(Z * 0.279, 0.199, 0.29, A.COPPER, Z)
	var face := A.pivot(root, "Handwheel", Z * 0.403)
	wheels[code] = face
	var rim := A.new(face)
	rim.arc(Vector3.ZERO, 0.57, 0.109, 0.124, OXIDE)
	rim.arc(Z * 0.061, 0.57, 0.047, 0.021, A.ORANGE, true)
	for i in range(5):
		var end := Y.rotated(Z, i * TAU / 5)
		rim.rod(Vector3.ZERO, end * 0.563, 0.042, BRASS)
		rim.ball(end * 0.573, Vector3.ONE * 0.142, BRASS)
	rim.cylinder(Y * 0.578 + Z * 0.164, 0.058, 0.312, IVORY, Z)
	rim.cylinder(Z * 0.054, 0.149, 0.113, A.GOLD, Z)
	rim.finish()
	if numbered:
		b.sign_text(code.right(1), Z * 0.557, 0.253, A.WARM)
	for sign_: int in [-1, 1]:
		b.cylinder(X * sign_ * 0.487 + Y * 0.55, 0.061, 0.741, A.COPPER)
	b.box(Y * 0.871, Vector3(1.43, 0.391, 0.324), A.DARK)
	b.sign_text("STATION_VALVE" if numbered else "STATION_" + code, Vector3(0, 0.89, 0.171), 0.224, A.WARM)
	_lamp(root, code, Vector3(0, 1.11, 0.163), 1.414)
	b.finish(true)

func casing(zone: Area3D) -> void:
	var b := A.new(zone)
	b.cylinder(Vector3.ZERO, 1.013, 0.431, A.COPPER, Z)
	b.cylinder(Z * 0.241, 0.931, 0.164, A.INK, Z)
	b.arc(Z * 0.298, 0.875, 0.082, 0.123, A.GOLD, true)
	b.arc(Z * 0.338, 0.667, 0.107, 0.097, BRASS)
	b.cylinder(Z * 0.336, 0.636, 0.153, IVORY, Z)
	for i in range(17):
		var theta := (i - 8) * 0.239
		var dir := Y.rotated(Z, theta)
		b.box(dir * 0.529 + Z * 0.417, Vector3(0.035, 0.113 if i % 2 else 0.166, 0.018),
				OXIDE if i < 6 else A.DARK, false, Z * theta)
		if i == 16: break
		b.cylinder(Y.rotated(Z, i * TAU / 16) * 0.939 + Z * 0.221, 0.052, 0.058, A.EDGE, Z)
	b.sign_text("STATION_WARN", Vector3(0, -0.249, 0.43), 0.231, OXIDE)
	dial = A.pivot(zone, "Pointer", Z * 0.451)
	var needle := A.new(dial)
	needle.box(Y * 0.168, Vector3(0.072, 0.653, 0.046), OXIDE)
	needle.cylinder(Z * 0.055, 0.116, 0.109, CHARCOAL, Z)
	needle.finish()
	b.finish()

func _group(root: Node3D) -> void:
	# Cut-paper relief in a pivoting keepsake frame. Only one gloved hand
	# intrudes on the left edge of the picture.
	var mount := A.new(root)
	for sign_: int in [-1, 1]:
		mount.cylinder(Y * 0.621 * sign_, 0.071, 0.21, BRASS)
		mount.box(Y * 0.686 * sign_ - Z * 0.123, Vector3(0.225, 0.079, 0.348), LEATHER)
	mount.finish()
	frame = A.pivot(root, "Keepsake")
	var b := A.new(frame)
	b.box(Vector3.ZERO, Vector3(1.746, 1.191, 0.084), LEATHER)
	b.box(Z * 0.042, Vector3(1.664, 1.102, 0.044), BRASS)
	b.box(Z * 0.073, Vector3(1.593, 1.054, 0.031), PAPER)
	b.box(Vector3(0, 0.041, 0.091), Vector3(1.5, 0.873, 0.016), Color("b38459"))
	var tower := Vector3(0.458, 0.263, 0.104)
	b.box(tower, Vector3(0.389, 0.405, 0.016), LEATHER)
	b.cylinder(Vector3(-0.451, 0.281, 0.108), 0.131, 0.014, PAPER, Z)
	for i in range(4):
		for j in range(3):
			b.box(tower + Vector3((j - 1) * 0.114, (i - 1.5) * 0.089, 0.012),
					Vector3(0.067, 0.052, 0.012), PAPER if (i + j) % 3 else CHARCOAL)
	b.box(Vector3(-0.189, 0.119, 0.128), Vector3(1.09, 0.021, 0.019), LEATHER)
	for i in range(5):
		var p := Vector3(-0.411 + 0.246 * i, -0.278, 0.136)
		var c := CHARCOAL if i % 2 else LEATHER
		var height := 0.218 if i == 3 else 0.32 + 0.059 * cos(i * 3.47)
		b.box(p + Y * (height * 0.5 - 0.091), Vector3(0.224, height, 0.017), c)
		b.ball(p + Y * (height - 0.051), Vector3(0.186, 0.215, 0.024), CHARCOAL)
		b.ball(p + Y * (height - 0.064) + Z * 0.013, Vector3(0.133, 0.158, 0.017), IVORY)
		if i % 2:
			b.box(p + Y * (height + 0.006) + Z * 0.026, Vector3(0.232, 0.037, 0.01), LEATHER)
		b.rod(p + Y * 0.028 + X * 0.071, p + Y * 0.14 - X * 0.068, 0.011, IVORY)
	var hand := Vector3(-0.605, -0.133, 0.171)
	b.box(hand - Y * 0.139, Vector3(0.176, 0.241, 0.027), CHARCOAL, false, Z * -0.261)
	b.box(hand, Vector3(0.174, 0.198, 0.028), CHARCOAL)
	b.cylinder(hand - Y * 0.071 + Z * 0.023, 0.074, 0.016, BRASS, Z)
	b.cylinder(hand - Y * 0.071 + Z * 0.032, 0.049, 0.016, LEATHER, Z)
	for i in range(4):
		b.box(hand + X * (i - 1.5) * 0.043 + Y * 0.113, Vector3(0.032, 0.148 - i * 0.012, 0.016), CHARCOAL)
	b.sign_text("417", Vector3(0.579, -0.453, 0.097), 0.081, CHARCOAL)
	b.box(-Z * 0.052, Vector3(1.531, 0.978, 0.031), Color("7d563e"))
	for x in [-0.719, 0.719]:
		for y in [-0.316, 0.316]:
			b.box(Vector3(x, y, -0.068), Vector3(0.119, 0.054, 0.019), CHARCOAL)
	b.rod(Vector3(-0.587, 0.288, -0.091), Vector3(0, 0.473, -0.094), 0.012, BRASS)
	b.rod(Vector3(0.587, 0.288, -0.091), Vector3(0, 0.473, -0.094), 0.012, BRASS)
	b.finish()
