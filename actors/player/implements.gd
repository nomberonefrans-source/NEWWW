class_name Implements
extends RefCounted
## Each tool breaks down into a frame and a few independently driven castings.
## Pickups use exactly the same parts as the camera rig, without the wearer's hand.
const A := preload("res://levels/assembly.gd")
const F := preload("res://actors/player/view/forge.gd")
const BLUE := Color("225d9c")
const MARINE := Color("173765")
const CERULEAN := Color("4896c6")
const RUST := Color("b33520")
const OCHRE := Color("e27832")
const BRINE := Color("237979")
const TANK := Color("318faa")
const MOSS := Color("44554d")
const PISTON := Color("87949c")
const SAFETY := Color("ebb33b")
const LUBRICANT := Color("201f26")
const MUZZLES := [
	Vector3.ZERO, Vector3(0, 0.008, -0.372), Vector3(0, 0.015, -0.466),
	Vector3(0, 0.08, -0.606), Vector3(0, 0.008, -0.462),
	Vector3(0, 0.03, -0.419), Vector3(0, 0.025, -0.472)
]
const DIAL := Vector3(-0.094, 0.065, 0.123)
const DIAL_R := 0.054

var root: Node3D
var active: Node3D
var auxiliary: Node3D
var lamp: Node3D
var type: int

func build(parent: Node3D, id: int) -> void:
	root = A.pivot(parent, "W%d" % id)
	type = id
	F.attach(root, "ToolHandle", _grip)
	match type:
		1:
			F.attach(root, "PunchFrame", _punch)
			active = F.attach(root, "ClinchBolt", _driver)
		2:
			F.attach(root, "BellowsFrame", _bellows)
			active = F.attach(root, "LeatherFolds", _folds, Vector3(0, 0, -0.253))
			auxiliary = F.attach(root, "PressureNeedle", _needle, DIAL + Vector3.BACK * 0.0186)
		3:
			F.attach(root, "LancetFrame", _lancet)
			active = F.attach(root, "LancetSlide", _harpoon)
		4:
			F.attach(root, "SalineFrame", _brine)
			active = F.attach(root, "Hydrometer", _scale, Vector3(-0.039, 0.052, -0.08))
		5:
			F.attach(root, "ChorusFrame", _choir)
			active = F.attach(root, "CymbalL", _plates.bind(-1))
			auxiliary = F.attach(root, "CymbalR", _plates.bind(1))
		6:
			F.attach(root, "BreakerFrame", _breaker)
			active = F.attach(root, "Blade", _blade, Vector3(-0.029, 0.032, -0.21))
			auxiliary = F.attach(root, "Crank", _crank, Vector3(-0.111, 0.013, 0.032))
	lamp = F.attach(root, "PilotLamp", _lamp)
	sync(0, 0, 1)

func sync(t: int, impulse: float, charge: float) -> void:
	lamp.visible = charge >= 1.0
	match type:
		1:
			active.position.x = -0.087 * impulse
		2:
			active.scale.z = 1.0 - impulse * 0.41
			active.position.z = -0.253 + 0.118 * impulse
			auxiliary.rotation.z = lerpf(2.05, -1.55, charge) + impulse * 2.92
		3:
			active.position.z = impulse * 0.153
		4:
			active.rotation.z = t * 0.009 + charge * TAU + impulse * PI * 0.5
		5:
			var response := sin(impulse * TAU * 2.0) * impulse
			active.position.x = -0.012 * response
			active.rotation.z = response * 0.12
			auxiliary.position.x = -active.position.x
			auxiliary.rotation.z = -active.rotation.z
		6:
			active.rotation.x = -t * 0.054 + impulse * TAU + charge * TAU
			auxiliary.rotation.x = t * 0.01 - impulse * 2.8 - charge * TAU

# A shared bayonet fitting, palm grip, rear fuse and tell-tale.
func _grip(b: F) -> void:
	b.block(Vector3(0, -0.061, 0.02), Vector3(0.108, 0.044, 0.205), F.DARK, 0.011)
	b.block(Vector3(0, -0.143, 0.052), Vector3(0.069, 0.187, 0.079), F.ARMORED, 0.014, F.METAL, Vector3(-0.31, 0, 0))
	for i in range(7):
		b.block(Vector3(0, -0.096 - i * 0.02, 0.038 + i * 0.0062),
				Vector3(0.082, 0.016, 0.086), F.DARK, 0.007, F.GRIP, Vector3(-0.31, 0, 0))
	b.block(Vector3(0, -0.224, 0.08), Vector3(0.084, 0.027, 0.108), F.COPPER, 0.006, F.BRASS)
	b.hose(Vector3(0, -0.062, -0.075), Vector3(0, -0.137, -0.077), Vector3(0, -0.139, -0.048),
			Vector3(0, -0.132, 0.019), 0.007, F.STEEL, F.METAL)
	b.pin(Vector3(0, -0.061, -0.041), Vector3(0, -0.112, -0.023), 0.009, F.GOLD, F.BRASS)
	b.block(Vector3(0, -0.011, 0.105), Vector3(0.136, 0.111, 0.064), F.ARMORED, 0.011)
	b.block(Vector3(0, 0.011, 0.138), Vector3(0.115, 0.054, 0.01), F.SHADOW, 0.004, F.GRIP)
	b.digits("417", Vector3(0, 0.01, 0.1434), Vector3.UP * 0.024)
	b.block(Vector3(0, 0.049, 0.109), Vector3(0.087, 0.027, 0.043), F.DARK, 0.006)
	for i in [-1, 1]:
		b.bolt(Vector3(i * 0.043, 0.012, 0.144), F.AXIS, 0.006)

func _lamp(b: F) -> void:
	for i in range(3):
		b.block(Vector3(-0.021 + 0.021 * i, 0.05, 0.131), Vector3(0.017, 0.009, 0.003), F.CYAN, 0, F.LIT)

# PUNCH. The square fork is open down the middle. The transverse setter
# physically crosses the exposed piston after every shot.
func _punch(b: F) -> void:
	b.block(Vector3(0, -0.022, -0.082), Vector3(0.149, 0.091, 0.364), MARINE, 0.016)
	b.block(Vector3(0, 0.017, -0.068), Vector3(0.105, 0.055, 0.302), F.SHADOW, 0.009, F.HOLE)
	b.barrel(Vector3(0, 0.008, -0.248), 0.044, 0.196, F.STEEL, F.METAL, F.AXIS, 12, 0.006)
	b.barrel(Vector3(0, 0.008, -0.348), 0.038, 0.052, F.COPPER, F.BRASS, F.AXIS, 16, 0.006, 0.02)
	b.barrel(Vector3(0, 0.008, -0.349), 0.019, 0.013, F.SHADOW, F.HOLE)
	b.barrel(Vector3(0, 0.051, -0.082), 0.022, 0.27, F.GOLD, F.BRASS, F.AXIS, 12, 0.008)
	for i in range(8):
		b.barrel(Vector3(0, 0.051, -0.053 - i * 0.014), 0.024, 0.007, F.DARK, F.GRIP)
	b.block(Vector3(0, 0.075, -0.211), Vector3(0.134, 0.033, 0.05), F.STEEL, 0.006, F.METAL)
	b.block(Vector3(0, 0.096, -0.206), Vector3(0.011, 0.016, 0.016), F.AMBER, 0.002, F.LIT)
	for s: int in [-1, 1]:
		var x := s * 0.077
		b.block(Vector3(x, 0.027, -0.091), Vector3(0.049, 0.114, 0.405), BLUE, 0.01)
		b.block(Vector3(x, 0.084, -0.105), Vector3(0.034, 0.014, 0.295), CERULEAN, 0.005)
		b.block(Vector3(x, 0.025, -0.274), Vector3(0.058, 0.146, 0.066), MARINE, 0.009)
		b.block(Vector3(x, 0.094, -0.272), Vector3(0.046, 0.03, 0.054), BLUE, 0.006)
		b.block(Vector3(x, 0.105, -0.243), Vector3(0.022, 0.011, 0.005), F.CYAN, 0, F.LIT)
		b.block(Vector3(x, 0.017, 0.073), Vector3(0.068, 0.136, 0.065), BLUE, 0.012)
		b.block(Vector3(x, 0.078, 0.031), Vector3(0.051, 0.027, 0.037), F.COPPER, 0.006, F.BRASS)
		b.barrel(Vector3(s * 0.105, 0.026, 0.071), 0.036, 0.035, F.COPPER, F.BRASS, Vector3.RIGHT, 12, 0.006, 0.019)
		b.barrel(Vector3(s * 0.121, 0.026, 0.071), 0.024, 0.012, F.DARK, F.GRIP, Vector3.RIGHT, 12, 0.002, 0.016)
		for j in range(6):
			b.block(Vector3(x, 0.092, -0.014 - j * 0.027), Vector3(0.025, 0.003, 0.014), MARINE, 0, F.HOLE)
		b.pin(Vector3(s * 0.102, 0.001, -0.255), Vector3(s * 0.102, 0.001, 0.029), 0.009, F.EDGE)
		for z in [-0.281, -0.203, -0.033]:
			b.bolt(Vector3(s * 0.105, 0.034, z), Vector3.RIGHT * s, 0.012)
		b.bolt(Vector3(x, 0.089, 0.074), Vector3.UP, 0.009)
		b.bolt(Vector3(x, 0.02, 0.109))
	b.chevrons(Vector3(-0.102, 0.038, -0.13), Vector3.BACK * 0.028, Vector3.UP * 0.037, 4, F.IVORY)
	b.digits("01", Vector3(-0.077, 0.092, -0.203), Vector3.FORWARD * 0.04, Vector3.RIGHT, F.WHITE)
	b.hose(Vector3(-0.095, -0.011, -0.24), Vector3(-0.141, -0.01, -0.113),
			Vector3(-0.144, -0.079, 0.11), Vector3(-0.047, -0.045, 0.107), 0.011, OCHRE, F.GRIP)
	b.block(Vector3(0, -0.02, -0.271), Vector3(0.19, 0.061, 0.063), BLUE, 0.011)

func _driver(b: F) -> void:
	b.barrel(Vector3(0, 0.026, 0.071), 0.015, 0.296, F.EDGE, F.METAL, Vector3.RIGHT, 10, 0.004)
	for s: int in [-1, 1]:
		b.barrel(Vector3(s * 0.152, 0.026, 0.071), 0.023, 0.044, F.STEEL, F.METAL, Vector3.RIGHT, 8, 0.004)
		b.barrel(Vector3(s * 0.169, 0.026, 0.071), 0.024, 0.009, OCHRE, F.PAINT, Vector3.RIGHT, 8)
		b.bolt(Vector3(s * 0.175, 0.026, 0.071), Vector3.RIGHT * s, 0.011)

# BELLOWS. Double muzzle, white concertina, clamped braces and pressure gauge.
func _bellows(b: F) -> void:
	b.block(Vector3(0, -0.053, -0.041), Vector3(0.309, 0.099, 0.305), RUST, 0.022)
	b.block(Vector3(0, 0.011, 0.062), Vector3(0.34, 0.185, 0.094), RUST, 0.021)
	b.block(Vector3(0, 0.028, 0.021), Vector3(0.353, 0.172, 0.031), LUBRICANT, 0.008, F.GRIP)
	b.block(Vector3(0, 0.027, 0.005), Vector3(0.344, 0.172, 0.02), F.GOLD, 0.005, F.BRASS)
	b.dial(DIAL, DIAL_R, F.WHITE)
	b.barrel(Vector3(0.096, 0.048, 0.108), 0.043, 0.03, F.DARK, F.GRIP, F.AXIS, 12, 0.006)
	b.digits("02", Vector3(0.096, 0.05, 0.124), Vector3.UP * 0.033, Vector3.RIGHT, F.GOLD)
	b.hose(Vector3(-0.121, 0.068, 0.104), Vector3(-0.259, 0.145, 0.09),
			Vector3(-0.204, 0.054, -0.212), Vector3(-0.148, 0.038, -0.286), 0.011, F.GOLD, F.BRASS, 16)
	for s: int in [-1, 1]:
		var x := s * 0.087
		var edge := s * 0.175
		b.barrel(Vector3(x, 0.015, -0.16), 0.065, 0.375, F.SHADOW, F.GRIP, F.AXIS, 16)
		b.barrel(Vector3(x, 0.015, -0.337), 0.085, 0.184, F.ARMORED, F.METAL, F.AXIS, 16, 0.011)
		for j in range(4):
			b.barrel(Vector3(x, 0.015, -0.303 - j * 0.022), 0.088, 0.013, F.DARK, F.METAL, F.AXIS, 16, 0.003)
		b.barrel(Vector3(x, 0.015, -0.255), 0.09, 0.046, RUST, F.PAINT, F.AXIS, 16, 0.007)
		b.barrel(Vector3(x, 0.015, -0.396), 0.089, 0.017, OCHRE, F.PAINT, F.AXIS, 16, 0.004)
		b.barrel(Vector3(x, 0.015, -0.43), 0.092, 0.058, F.STEEL, F.METAL, F.AXIS, 16, 0.008, 0.063)
		b.barrel(Vector3(x, 0.015, -0.438), 0.063, 0.01, F.SHADOW, F.HOLE, F.AXIS, 16)
		b.pin(Vector3(edge, 0.034, -0.28), Vector3(edge, 0.034, 0.055), 0.013, F.EDGE)
		b.block(Vector3(edge, -0.013, -0.113), Vector3(0.032, 0.066, 0.348), RUST, 0.008)
		b.block(Vector3(x * 0.65, 0.112, -0.108), Vector3(0.033, 0.028, 0.357), RUST, 0.007)
		b.block(Vector3(x * 0.65, 0.127, -0.137), Vector3(0.011, 0.004, 0.203), SAFETY)
		b.block(Vector3(x * 0.65, 0.106, -0.257), Vector3(0.046, 0.063, 0.042), F.DARK, 0.004)
		b.block(Vector3(x * 0.65, 0.14, -0.255), Vector3(0.027, 0.009, 0.024), F.AMBER, 0.003, F.LIT)
		for z in [0.062, -0.258]:
			b.bolt(Vector3(x * 0.65, 0.128 if z > 0 else 0.141, z), Vector3.UP)
		b.bolt(Vector3(s * 0.147, -0.028, 0.111))
		b.chevrons(Vector3(s * 0.192, -0.014, -0.097), -s * Vector3.BACK * 0.035, Vector3.UP * 0.04, 5, F.IVORY)
	b.block(Vector3(0, 0.099, -0.267), Vector3(0.186, 0.025, 0.04), F.STEEL, 0.004, F.METAL)
	b.block(Vector3(0, 0.076, 0.079), Vector3(0.049, 0.085, 0.042), F.ARMORED, 0.008)
	b.block(Vector3(0, 0.113, 0.1), Vector3(0.023, 0.013, 0.011), F.CYAN, 0, F.LIT)

func _folds(b: F) -> void:
	for s: int in [-1, 1]:
		for i in range(8):
			var pos := Vector3(0.087 * s, 0.015, i * 0.032)
			b.taper(pos + F.AXIS * 0.007, 0.066, 0.091, 0.014, Color("8f8476"), F.GRIP)
			b.barrel(pos + F.AXIS * 0.016, 0.091, 0.004, F.IVORY, F.PAINT, F.AXIS, 16, 0, 0.087)
			b.taper(pos + F.AXIS * 0.025, 0.091, 0.066, 0.014, F.IVORY, F.PAINT)

func _needle(b: F) -> void:
	b.needle(DIAL_R)

# LANCET. The square shaft travels in an open slide between two long
# blued-steel spars. A circular cocking handle hangs off the left side.
func _lancet(b: F) -> void:
	b.block(Vector3(0, -0.018, -0.182), Vector3(0.167, 0.096, 0.622), F.ARMORED, 0.017)
	b.block(Vector3(0, 0.025, -0.215), Vector3(0.114, 0.092, 0.567), F.SHADOW, 0.012, F.HOLE)
	b.block(Vector3(0, 0.019, -0.473), Vector3(0.211, 0.157, 0.084), MOSS, 0.014)
	b.block(Vector3(0, 0.044, -0.511), Vector3(0.129, 0.108, 0.054), F.STEEL, 0.011, F.METAL)
	b.block(Vector3(0, 0.052, -0.54), Vector3(0.094, 0.088, 0.007), F.SHADOW, 0, F.HOLE)
	b.block(Vector3(0, 0.04, 0.06), Vector3(0.177, 0.122, 0.096), MOSS, 0.019)
	for s: int in [-1, 1]:
		var x := 0.071 * s
		b.block(Vector3(x, 0.042, -0.222), Vector3(0.037, 0.083, 0.548), MOSS, 0.007)
		b.block(Vector3(x, 0.086, -0.198), Vector3(0.025, 0.011, 0.471), PISTON, 0.003, F.METAL)
		b.barrel(Vector3(0.085 * s, 0.003, -0.205), 0.021, 0.51, F.COPPER, F.BRASS, F.AXIS, 10, 0.007)
		for i in range(3):
			var pos := Vector3(x, 0.028, -0.077 - 0.143 * i)
			b.block(pos, Vector3(0.075, 0.158, 0.037), SAFETY if i == 0 else F.DARK, 0.007)
			b.bolt(pos + Vector3.UP * 0.08, Vector3.UP)
			b.bolt(pos + Vector3.RIGHT * s * 0.038, Vector3.RIGHT * s)
		b.block(Vector3(x, 0.088, -0.476), Vector3(0.039, 0.078, 0.05), F.DARK, 0.005)
		b.block(Vector3(x, 0.11, -0.448), Vector3(0.019, 0.024, 0.006), F.AMBER, 0, F.LIT)
		b.bolt(Vector3(x, 0.066, 0.11))
	b.barrel(Vector3(-0.12, 0.024, -0.012), 0.074, 0.033, F.STEEL, F.METAL, Vector3.RIGHT, 20, 0.005, 0.054)
	b.barrel(Vector3(-0.133, 0.024, -0.012), 0.069, 0.018, SAFETY, F.PAINT, Vector3.RIGHT, 20, 0.004, 0.055)
	b.pin(Vector3(-0.063, -0.012, 0.034), Vector3(-0.127, -0.021, 0.034), 0.014, F.EDGE)
	b.pin(Vector3(-0.088, 0.089, 0.012), Vector3(-0.128, 0.089, 0.012), 0.019, F.GOLD, F.BRASS)
	b.block(Vector3(0, 0.095, 0.083), Vector3(0.151, 0.037, 0.052), F.DARK, 0.007)
	b.digits("03", Vector3(0, 0.095, 0.11), Vector3.UP * 0.022, Vector3.RIGHT, SAFETY)
	for i in range(8):
		b.mark(Vector3(-0.071, 0.0925, -0.089 - i * 0.04), Vector3.RIGHT * 0.018, Vector3.FORWARD * 0.008, F.SHADOW)
	b.hose(Vector3(0.063, 0.09, 0.043), Vector3(0.191, 0.122, -0.043),
			Vector3(0.101, 0.08, -0.318), Vector3(0.097, 0.03, -0.445), 0.009, LUBRICANT, F.GRIP)

func _harpoon(b: F) -> void:
	b.block(Vector3(0, 0.079, -0.24), Vector3(0.071, 0.08, 0.624), F.STEEL, 0.012, F.METAL)
	b.block(Vector3(0, 0.113, -0.217), Vector3(0.047, 0.023, 0.543), F.DARK, 0.004)
	b.block(Vector3(0, 0.126, -0.211), Vector3(0.009, 0.003, 0.489), F.AMBER, 0, F.LIT)
	b.block(Vector3(0, 0.068, -0.55), Vector3(0.084, 0.084, 0.098), SAFETY, 0.014, F.PAINT, Vector3(0, 0, 0.785))
	b.block(Vector3(0, 0.102, 0.031), Vector3(0.083, 0.064, 0.046), F.GOLD, 0.009, F.BRASS)
	b.bolt(Vector3(0, 0.135, 0.031), Vector3.UP)

# BRINE. A blue-green ampoule in a pair of nickel collets with a graduated
# outer sleeve and braided electrodes leading to the high-voltage fork.
func _brine(b: F) -> void:
	b.block(Vector3(0, -0.063, -0.114), Vector3(0.254, 0.103, 0.443), BRINE, 0.016)
	b.block(Vector3(0, -0.081, 0.051), Vector3(0.282, 0.041, 0.134), F.DARK, 0.009)
	b.barrel(Vector3(0, 0.002, -0.346), 0.108, 0.121, BRINE, F.PAINT, F.AXIS, 16, 0.017)
	b.taper(Vector3(0, 0.002, -0.423), 0.058, 0.101, 0.06, F.EDGE, F.METAL)
	b.barrel(Vector3(0, 0.002, -0.456), 0.074, 0.031, F.COPPER, F.BRASS, F.AXIS, 16, 0.006, 0.044)
	var pos := Vector3(-0.039, 0.052, -0.08)
	b.barrel(pos, 0.079, 0.332, TANK, F.GLASS, F.AXIS, 24, 0.018)
	for i in range(12):
		var a := i * TAU / 12
		var radial := Vector3.UP.rotated(F.AXIS, a)
		b.block(pos + radial * 0.076, Vector3(0.009, 0.008, 0.275),
				F.CYAN if i % 3 else F.IVORY, 0.003, F.GLASS if i % 3 else F.LIT, F.AXIS * a)
	for s: int in [-1, 1]:
		var seal := pos + Vector3.BACK * 0.159 * s
		b.barrel(seal, 0.099, 0.056, F.STEEL, F.METAL, F.AXIS, 16, 0.009)
		b.barrel(seal + F.AXIS * 0.026 * s, 0.089, 0.027, BRINE, F.PAINT, F.AXIS, 16, 0.005)
		b.barrel(seal - F.AXIS * 0.024 * s, 0.096, 0.012, F.GOLD, F.BRASS, F.AXIS, 16, 0.003)
		b.barrel(seal + F.AXIS * 0.038 * s, 0.062, 0.033, F.DARK, F.GRIP, F.AXIS, 12, 0.005)
		b.pin(Vector3(0.082 * s, 0.022, -0.361), Vector3(0.082 * s, 0.103, -0.41), 0.017, F.GOLD, F.BRASS)
		b.barrel(Vector3(0.082 * s, 0.108, -0.412), 0.018, 0.02, F.CYAN, F.LIT, Vector3.UP)
		b.pin(Vector3(0.131 * s, -0.023, 0.065), Vector3(0.131 * s, -0.023, -0.278), 0.011, PISTON)
		b.bolt(Vector3(0.113 * s, -0.034, 0.107))
	b.barrel(pos + F.AXIS * 0.199, 0.054, 0.019, F.COPPER, F.BRASS, F.AXIS, 16, 0.004)
	b.barrel(pos + F.AXIS * 0.21, 0.042, 0.009, F.SHADOW, F.GRIP, F.AXIS, 16, 0.004)
	b.digits("04", pos + F.AXIS * 0.215, Vector3.UP * 0.03, Vector3.RIGHT, F.WHITE, F.LIT)
	b.barrel(Vector3(0.081, 0.049, -0.112), 0.038, 0.385, BRINE, F.PAINT, F.AXIS, 12, 0.008)
	for i in range(4):
		b.barrel(Vector3(0.081, 0.049, -0.067 - i * 0.043), 0.042, 0.021, F.GOLD, F.BRASS, F.AXIS, 12, 0.004)
	b.hose(Vector3(-0.12, 0.041, 0.09), Vector3(-0.228, 0.042, 0.09), Vector3(-0.157, 0.16, -0.334),
			Vector3(-0.071, 0.077, -0.342), 0.012, RUST, F.GRIP, 14)
	b.hose(Vector3(0.081, 0.048, 0.063), Vector3(0.094, 0.202, 0.128), Vector3(0.167, 0.065, -0.249),
			Vector3(0.08, 0.062, -0.36), 0.013, F.DARK, F.GRIP, 14)

func _scale(b: F) -> void:
	b.barrel(Vector3.ZERO, 0.089, 0.053, BRINE, F.PAINT, F.AXIS, 32, 0.006, 0.082)
	b.barrel(F.AXIS * 0.024, 0.092, 0.013, F.GOLD, F.BRASS, F.AXIS, 32, 0.003, 0.082)
	for i in range(32):
		var a := i * TAU / 32.0
		var pos := Vector3.UP.rotated(F.AXIS, a) * 0.089
		b.block(pos, Vector3(0.006, 0.003, 0.037 if i % 4 == 0 else 0.015),
				F.WHITE if i % 4 else F.AMBER, 0, F.INK if i % 4 else F.LIT, F.AXIS * a)

# CHOIR. A pair of copper tongues suspended on the ends of the hammer.
func _choir(b: F) -> void:
	b.block(Vector3(0, -0.021, -0.128), Vector3(0.205, 0.129, 0.512), MARINE, 0.019)
	b.block(Vector3(0, 0.033, -0.158), Vector3(0.106, 0.132, 0.384), F.DARK, 0.017)
	b.block(Vector3(0, 0.012, -0.365), Vector3(0.386, 0.174, 0.087), F.STEEL, 0.019, F.METAL)
	b.block(Vector3(0, 0.107, -0.169), Vector3(0.041, 0.023, 0.437), F.GOLD, 0.009, F.BRASS)
	for j in range(9):
		b.block(Vector3(0, 0.12, -0.049 - j * 0.032), Vector3(0.031, 0.007, 0.012), F.DARK, 0, F.HOLE)
	b.barrel(Vector3(0, 0.048, 0.063), 0.081, 0.076, F.COPPER, F.BRASS, F.AXIS, 8, 0.011)
	b.barrel(Vector3(0, 0.048, 0.102), 0.06, 0.017, F.ARMORED, F.METAL, F.AXIS, 12, 0.004)
	b.digits("05", Vector3(0, 0.066, 0.111), Vector3.UP * 0.031, Vector3.RIGHT, F.AMBER)
	for s: int in [-1, 1]:
		var x := s * 0.14
		b.barrel(Vector3(x, 0.042, -0.135), 0.046, 0.424, F.EDGE, F.METAL, F.AXIS, 12, 0.012)
		b.barrel(Vector3(x, 0.042, 0.058), 0.063, 0.058, F.GOLD, F.BRASS, F.AXIS, 8, 0.008)
		b.barrel(Vector3(x, 0.042, 0.087), 0.046, 0.022, MARINE, F.PAINT, F.AXIS, 8, 0.003)
		b.bolt(Vector3(x, 0.042, 0.099), F.AXIS, 0.023)
		b.block(Vector3(x, 0.051, -0.383), Vector3(0.121, 0.204, 0.088), MARINE, 0.018)
		b.block(Vector3(x, 0.117, -0.344), Vector3(0.064, 0.02, 0.023), F.AMBER, 0.003, F.LIT)
		b.bolt(Vector3(x, 0.154, -0.383), Vector3.UP, 0.015)
		b.hose(Vector3(x, 0.014, 0.021), Vector3(x * 1.87, -0.015, 0.053),
				Vector3(x * 1.79, 0.002, -0.372), Vector3(x, 0.026, -0.39), 0.015, LUBRICANT)

func _plates(b: F, s: int) -> void:
	for j in range(7):
		var height := 0.163 + 0.016 * sin(j * 0.52) + j * 0.004
		var at := Vector3(0.134 * s, 0.031, -0.01 - j * 0.047)
		b.block(at, Vector3(0.128, height, 0.027), F.COPPER, 0.01, F.BRASS)
		b.block(at + Vector3.UP * height * 0.48, Vector3(0.113, 0.017, 0.024), F.GOLD, 0.005, F.BRASS)
		b.block(at + Vector3.RIGHT * s * 0.063, Vector3(0.011, height * 0.41, 0.018), F.DARK, 0.003)
		b.block(at + Vector3.UP * height * 0.541, Vector3(0.037, 0.004, 0.015), F.AMBER, 0, F.LIT)

# BREAKER. Most of the toothed disc remains clear of the guard. The hand
# crank has a separate shaft so it winds in the opposite direction.
func _breaker(b: F) -> void:
	b.block(Vector3(0, -0.037, -0.115), Vector3(0.212, 0.112, 0.486), F.ARMORED, 0.021)
	b.block(Vector3(0.025, 0.006, 0.03), Vector3(0.239, 0.163, 0.163), OCHRE, 0.024)
	b.block(Vector3(0.043, 0.022, -0.183), Vector3(0.091, 0.16, 0.415), SAFETY, 0.016)
	b.block(Vector3(0.043, 0.113, -0.196), Vector3(0.08, 0.037, 0.32), F.DARK, 0.008)
	b.chevrons(Vector3(0.044, 0.132, -0.188), Vector3.BACK * 0.043, Vector3.RIGHT * 0.042, 6, SAFETY)
	b.block(Vector3(-0.083, -0.016, -0.207), Vector3(0.062, 0.138, 0.389), RUST, 0.018)
	b.block(Vector3(-0.083, 0.049, -0.207), Vector3(0.051, 0.02, 0.347), SAFETY, 0.005)
	b.block(Vector3(-0.018, 0.003, -0.391), Vector3(0.187, 0.169, 0.072), F.DARK, 0.015)
	b.block(Vector3(-0.023, 0.095, -0.399), Vector3(0.093, 0.056, 0.042), OCHRE, 0.009)
	b.block(Vector3(-0.023, 0.121, -0.395), Vector3(0.038, 0.017, 0.034), F.CYAN, 0.004, F.LIT)
	for i in range(7):
		b.block(Vector3(0.041, 0.089, -0.032 + i * 0.018), Vector3(0.107, 0.015, 0.009), F.DARK, 0.003, F.GRIP)
	b.digits("06", Vector3(-0.048, 0.066, 0.114), Vector3.UP * 0.03, Vector3.RIGHT, F.SHADOW)
	b.barrel(Vector3(-0.081, 0.025, -0.21), 0.067, 0.125, F.STEEL, F.METAL, Vector3.RIGHT, 12, 0.007)
	b.bolt(Vector3(-0.148, 0.025, -0.21), Vector3.LEFT, 0.028)
	b.hose(Vector3(-0.071, -0.029, -0.33), Vector3(-0.194, 0.021, -0.371),
			Vector3(-0.171, -0.09, -0.091), Vector3(-0.062, -0.044, 0.03), 0.014, RUST, F.GRIP)
	for z in [-0.356, -0.279, -0.131, -0.069]:
		b.bolt(Vector3(-0.084, 0.06, z), Vector3.UP, 0.01)

func _blade(b: F) -> void:
	b.barrel(Vector3.ZERO, 0.157, 0.023, PISTON, F.METAL, Vector3.RIGHT, 40, 0.004, 0.052)
	b.barrel(Vector3.ZERO, 0.113, 0.028, F.ARMORED, F.METAL, Vector3.RIGHT, 32, 0.003, 0.091)
	b.barrel(Vector3.ZERO, 0.085, 0.031, SAFETY, F.PAINT, Vector3.RIGHT, 24, 0.003)
	for i in range(24):
		var a := i * TAU / 24
		var ray := Vector3.UP.rotated(Vector3.RIGHT, a)
		b.block(ray * 0.162, Vector3(0.022, 0.031, 0.026), F.EDGE, 0.003, F.METAL, Vector3(a - 0.48, 0, 0))
		b.block(ray * 0.147, Vector3(0.024, 0.035, 0.004), F.DARK, 0, F.HOLE, Vector3(a + 0.25, 0, 0))
		if i % 3 == 0:
			b.barrel(ray * 0.126, 0.013, 0.026, F.SHADOW, F.HOLE, Vector3.RIGHT)
			b.barrel(ray * 0.099, 0.008, 0.03, F.AMBER, F.LIT, Vector3.RIGHT)

func _crank(b: F) -> void:
	b.barrel(Vector3.ZERO, 0.093, 0.026, F.GOLD, F.BRASS, Vector3.RIGHT, 24, 0.005, 0.071)
	b.barrel(Vector3.ZERO, 0.026, 0.057, F.ARMORED, F.METAL, Vector3.RIGHT, 8, 0.005)
	for i in range(4):
		var a := i * PI / 2
		b.block(Vector3.UP.rotated(Vector3.RIGHT, a) * 0.048,
				Vector3(0.017, 0.075, 0.019), F.GOLD, 0.004, F.BRASS, Vector3.RIGHT * a)
	b.barrel(Vector3(-0.043, 0.083, 0), 0.016, 0.094, F.STEEL, F.METAL, Vector3.RIGHT, 12)
	b.barrel(Vector3(-0.064, 0.083, 0), 0.023, 0.069, F.DARK, F.GRIP, Vector3.RIGHT, 12, 0.007)
	b.bolt(Vector3(-0.099, 0.083, 0), Vector3.LEFT, 0.012)
