extends RefCounted
## The rotating mosaic and twelve clamping fingers are decorative. The eye and
## side inserts are attached directly to the solver's three moving hit zones.
const A := preload("res://levels/assembly.gd")
const F := preload("res://actors/enemies/art/forge.gd")
const Move := Drydock.Move
const ENAMEL := Color("d9e5ce")
const LAGOON := Color("176275")
const VERD := Color("2a9291")
const NAVY := Color("132d42")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.FORWARD

var dock: Drydock
var wheel: MeshInstance3D
var pump: MeshInstance3D
var lid: MeshInstance3D
var fingers: Array[Node3D] = []
var buds: Array[Node3D] = []
var valves: Array[Node3D] = []
var ports: Array[Node3D] = []
var world: Node3D
var wash: Node3D
var live: Node3D
var sweep: Node3D
var cut: Array[Node3D] = []
var teeth: Array[Node3D] = []
var bite: Node3D
var head: MeshInstance3D
var strut: MeshInstance3D
var turn := 0.0

func build(machine: Drydock) -> void:
	dock = machine
	var shell := dock.facing
	var centre := Y * dock.height * 0.5
	F.part(shell, "DivingBell", _yoke, centre)
	wheel = F.part(shell, "EnamelWheel", _turbine, centre)
	lid = F.part(dock.eye, "Intake", _lid)
	pump = F.part(dock.eye, "Aperture", func(b: F): b.eye(1.36))
	for i in range(12):
		var a := i * TAU / 12.0
		var hinge := A.pivot(shell, "Socket", centre + Y.rotated(Z, a) * 3.38 + Z * 0.18)
		hinge.rotation.z = -a
		var hook := F.part(hinge, "Finger", _hook)
		fingers.append(hook)
		buds.append(F.part(hook, "Rosette", _petals, Vector3(0, 1.08, -0.59)))
	for nozzle in dock.nozzles:
		F.part(nozzle, "ValveSeat", _socket)
		valves.append(F.part(nozzle, "Valve", _valve))
	world = A.pivot(dock, "WetFloor")
	world.top_level = true
	world.global_transform = Transform3D.IDENTITY
	for s: int in [-1, 1]:
		var port := F.part(world, "Comb", _port, Deck.p(s * 3.4, 36, 1))
		ports.append(port)
	_pool()
	_curtain()
	_jaw()

func _yoke(b: F) -> void:
	b.tube(Vector3.ZERO, 3.231, 1.692, NAVY, Z, 32, 0.159)
	b.tube(-Z * 0.819, 2.941, 1.015, LAGOON, Z, 24, 0.157)
	b.ring(Vector3.ZERO, 3.404, 0.565, 1.12, F.SLATE, Z, 36)
	b.ring(Z * 0.49, 3.511, 0.125, 0.46, F.BRASS, Z, 48)
	b.ring(Z * 0.855, 3.059, 0.131, 0.18, F.ICE, Z, 48)
	b.ring(Z * 0.934, 1.605, 0.352, 0.617, F.GUN, Z, 32)
	for i in range(12):
		var a := TAU * i / 12
		var d := Y.rotated(Z, a)
		b.box(d * 3.486, Vector3(1.227, 0.757, 1.56), NAVY, 0.127, Z * a, 0.066)
		b.tube(d * 3.48 + Z * 0.855, 0.263, 0.414, F.BRASS, Z, 8, 0.051)
		b.tube(d * 3.48 + Z * 1.083, 0.158, 0.137, F.SLATE, Z, 6)
	for s: int in [-1, 1]:
		var p := X * s * 4.23
		b.ram(Vector3(1.67 * s, 1.18, 0), p - Y * 1.5, 0.342, VERD)
		b.ram(Vector3(1.44 * s, -1.71, 0), p - Y * 1.5, 0.344, F.BRONZE)
		b.hose([p - Y * 1.5, p + X * s * 1.541 - Y * 1.761, p + X * s * 2.036,
				Vector3(s * 5.223, 3.624, 0.352), Vector3(s * 2.831, 3.668, 0.401)], 0.256, F.GUN, 10)
		b.hose([p - Y * 1.18, p + X * s * 0.95 - Y * 0.55, p + X * s * 0.911 + Y * 2.29,
				Vector3(s * 2.587, 3.204, 0.145)], 0.122, F.BRASS, 8)
		b.beam(Vector3(2.662 * s, 2.39, 0.475), Vector3(s * 4.99, 6.241, 0.475), 0.665, 0.72, LAGOON, 0.138)
		b.ram(Vector3(4.99 * s, 6.24, 0.475), Vector3(4.99 * s, 13.0, 0.475), 0.324, F.SLATE)
		b.tube(Vector3(4.99 * s, 6.234, 0.475), 0.617, 1.032, F.GUN, Z, 12, 0.164)
		b.tube(Vector3(4.99 * s, 6.234, -0.074), 0.346, 0.171, F.BRASS, Z, 8)
		b.rod(Vector3(s * 2.75, -2.655, 0.549), Vector3(3.4 * s, -5.923, -2.395), 0.168, F.BRONZE, 10)

func _turbine(b: F) -> void:
	b.ring(Z * 0.952, 2.365, 1.29, 0.23, LAGOON, Z, 48)
	b.ring(Z * 1.061, 2.863, 0.134, 0.169, ENAMEL, Z, 48)
	b.ring(Z * 1.074, 1.954, 0.121, 0.163, F.BRASS, Z, 48)
	for i in range(24):
		var a := TAU * i / 24
		var d := Y.rotated(Z, a)
		b.box(d * 2.397 + Z * 1.123, Vector3(0.397, 0.681, 0.23),
				VERD if i % 3 else ENAMEL, 0.073, Z * (a + 0.34), 0.034)
		b.box(d * 2.403 + Z * 1.249, Vector3(0.149, 0.386, 0.047), NAVY, 0.047, Z * (a + 0.34))
		b.tube(d * 2.672 + Z * 1.291, 0.055, 0.103, F.WHITE_HOT if i % 3 else F.BRASS, Z, 8)

func _hook(b: F) -> void:
	b.tube(Vector3.ZERO, 0.357, 1.163, F.GUN, X, 12, 0.067)
	b.plate(Vector3(0, 0.968, -0.138), [Vector2(-0.394, -0.94), Vector2(0.394, -0.94),
			Vector2(0.584, -0.091), Vector2(0.333, 0.765), Vector2(0, 1.111),
			Vector2(-0.333, 0.765), Vector2(-0.584, -0.091)], 0.777, LAGOON, 0.089)
	b.plate(Vector3(0, 1.151, -0.516), [Vector2(-0.299, -0.751), Vector2(0.299, -0.751),
			Vector2(0.483, -0.21), Vector2(0.267, 0.476), Vector2(0, 0.882),
			Vector2(-0.267, 0.476), Vector2(-0.483, -0.21)], 0.113, ENAMEL, 0.033)
	b.tube(Vector3(0, 1.078, -0.563), 0.359, 0.076, NAVY, Z, 12)
	b.ring(Vector3(0, 1.078, -0.632), 0.333, 0.06, 0.093, F.BRASS, Z, 16)
	b.tube(Vector3(0, 1.078, -0.647), 0.168, 0.148, F.BRONZE, Z, 8)
	b.beam(Vector3(0, 1.756, -0.211), Vector3(0, 2.186, -1.184), 0.458, 0.421, F.GUN, 0.097)
	b.tube(Vector3(0, 2.173, -1.237), 0.253, 0.615, F.BRASS, Z, 8, 0.034, 0.098)
	for s: int in [-1, 1]:
		b.ram(Vector3(s * 0.483, 0.037, 0.027), Vector3(s * 0.419, 1.347, -0.181), 0.114, F.SLATE)
		b.tube(Vector3(s * 0.483, 0.009, 0), 0.215, 0.246, F.BRONZE, X, 8)

func _petals(b: F) -> void:
	for i in range(6):
		var a := i * TAU / 6
		b.box(Y.rotated(Z, a) * 0.229 + Z * 0.107, Vector3(0.121, 0.194, 0.136), F.HONEY, 0.05, Z * a)
	b.tube(Z * 0.136, 0.118, 0.139, F.FIRE, Z, 8)

func _lid(b: F) -> void:
	b.tube(Vector3.ZERO, 1.563, 0.58, F.GUN, Z, 24, 0.106)
	b.ring(Z * 0.231, 1.494, 0.184, 0.284, F.BRASS, Z, 28)
	b.tube(Z * 0.357, 1.259, 0.287, NAVY, Z, 16, 0.073)
	for i in range(10):
		var a := i * TAU / 10
		b.box(Y.rotated(Z, a) * 0.816 + Z * 0.529, Vector3(0.369, 0.888, 0.259),
				VERD, 0.092, Z * (a + 0.389), 0.052)
		b.tube(Y.rotated(Z, a) * 1.408 + Z * 0.396, 0.077, 0.108, F.IRON, Z, 6)
	b.ring(Z * 0.598, 0.571, 0.131, 0.181, F.FIRE)
	b.tube(Z * 0.652, 0.345, 0.144, F.FIRE, Z, 14)

func _socket(b: F) -> void:
	b.tube(Vector3.ZERO, 1.104, 1.647, NAVY, Z, 16, 0.144)
	b.ring(Z * 0.768, 1.025, 0.21, 0.372, F.GUN, Z, 16)
	b.tube(Z * 0.832, 0.898, 0.043, F.BLACK, Z)
	for i in range(8):
		var angle := i * TAU / 8
		b.tube(Y.rotated(Z, angle) * 1.017 + Z * 0.944, 0.093, 0.148, F.IRON, Z, 6)

func _valve(b: F) -> void:
	b.tube(Z * 0.951, 0.86, 0.366, F.BRASS, Z, 16, 0.063, 0.75)
	b.tube(Z * 1.113, 0.647, 0.17, F.GUN, Z, 12, 0.053)
	b.ring(Z * 1.221, 0.569, 0.128, 0.102, F.WHITE_HOT)
	b.ring(Z * 1.232, 0.348, 0.191, 0.133, F.HONEY)
	b.tube(Z * 1.18, 0.171, 0.111, F.DARK_RED, Z, 8)
	for i in range(3):
		var a := TAU * i / 3
		b.box(Y.rotated(Z, a) * 0.693 + Z * 1.23, Vector3(0.142, 0.284, 0.143), F.RED, 0.031, Z * a)

func _port(b: F) -> void:
	b.tube(Vector3.ZERO, 0.53, 0.953, LAGOON, -Z, 12, 0.1)
	b.ring(-Z * 0.49, 0.403, 0.135, 0.132, F.BRASS)
	b.ring(-Z * 0.497, 0.27, 0.075, 0.149, F.WHITE_HOT)
	b.tube(Vector3(0, -2.249, -0.14), 0.234, 4.1, F.GUN, Y)

func _pool() -> void:
	wash = A.pivot(world, "Submerged")
	live = A.pivot(wash, "Voltage")
	var strips := A.new(wash)
	var arc := A.new(live)
	var length := dock.deck.depth
	for i in range(16):
		var at := Deck.p(0, (i + 0.5) * length / 16, 0.065)
		strips.box(at, Vector3(25.91, 0.027, 0.073), A.ORANGE, true)
		for j in range(8):
			var centre := at + X * ((j - 3.5) * 3.1 + 0.691 * (i % 2))
			for s: int in [-1, 1]:
				strips.box(centre, Vector3(0.941, 0.021, 0.094), A.ORANGE, true, Y * s * PI / 4)
			var p := centre + X * 1.431
			arc.rod(p + Vector3(0, 0, 0.562), p + Y * 0.217, 0.043, A.WARM, true)
			arc.rod(p + Y * 0.217, p + Vector3(-0.263, 0, 0.094), 0.059, A.WARM, true)
			arc.rod(p + Vector3(-0.263, 0, 0.094), p + Vector3(0.064, 0.098, -0.719), 0.043, A.WARM, true)
	# At the ends of the pool the low floor wraps around both raised sides.
	for depth in [0.58, length - 0.81, length - 2.026]:
		strips.box(Deck.p(0, depth, 0.076), Vector3(dock.deck.width, 0.021, 0.089), A.ORANGE, true)
	strips.finish()
	arc.finish()

func _curtain() -> void:
	sweep = A.pivot(world, "Sweep")
	var half := dock.rules.dock_spin_half
	for i in range(2):
		var strip := A.pivot(sweep, "Edge")
		var tip := A.pivot(sweep, "Gate")
		var b := A.new(strip)
		for s: int in [-1, 1]:
			var foot := X * s * half
			for y in [0.093, 0.5, 1.92, 3.08, 4.85, 7.01]:
				b.box(foot + Y * y, Vector3(0.064, 0.075, 1.0), A.RED if y > 0.1 else A.ORANGE, true)
			for i_ in range(14):
				var p := foot + Z * (i_ / 14.0 - 0.5)
				b.rod(p, p + Y * 7.03, 0.009, A.RED, true)
		b.finish()
		var gate := A.new(tip)
		for s: int in [-1, 1]:
			gate.box(X * s * half + Y * 2.851, Vector3(0.109, 5.71, 0.12), A.WHITE, true)
			for j in range(7):
				gate.box(X * s * half + Y * (0.27 + j * 0.78), Vector3(0.106, 0.236, 0.488),
						A.WARM, true, X * (-0.53 if i == 0 else 0.53))
		gate.finish()
		teeth.append(tip)
		cut.append(strip)

func _jaw() -> void:
	bite = A.pivot(world, "Bite")
	var mark := A.new(bite)
	var r := dock.rules.dock_bite_range
	for i in range(28):
		var angle := TAU * i / 28
		mark.box(Z.rotated(Y, angle) * r, Vector3(r * 0.21, 0.116, 0.136), A.GOLD, true, Y * angle)
	for s: int in [-1, 1]:
		var p := X * s * 1.1 + Y * 1.033
		mark.box(p, Vector3(0.123, 1.75, 0.12), A.WARM, true)
		for v: int in [-1, 1]:
			mark.box(p + Vector3(-s * 0.25, v * 0.8, 0), Vector3(0.59, 0.139, 0.123), A.WARM, true)
	mark.finish()
	head = F.part(bite, "Claw", _hook)
	strut = F.part(bite, "ClawArm", _arm)

func _arm(b: F) -> void:
	b.ram(Vector3.ZERO, Z, 0.225, F.BRONZE)
	b.rod(X * 0.237, Z + X * 0.237, 0.066, F.GUN)

func sync(tick: int, fraction: float) -> void:
	var open := tick < dock.exposed_until
	var active := dock.busy()
	var spin := active and dock.move in [Move.SPIN, Move.RETURN]
	var slam := active and dock.move == Move.BITE
	var spray := active and dock.move == Move.COMB
	var flow := active and dock.move == Move.WASH
	var pre := dock.state == Runner.State.WINDUP
	lid.visible = not open
	pump.visible = open
	turn += (0.008 + (0.038 if spin else 0.0)) * dock.direction
	wheel.rotation.z = turn
	lid.rotation.z = -turn * 0.57
	for i in range(2):
		valves[i].visible = dock.seals[i] > 0 and not open
		valves[i].rotation.z = (1 if i else -1) * tick * 0.037
		ports[i].position.y = 4.0 if flow else 1.0
		ports[i].visible = spray or flow
	for i in range(fingers.size()):
		var charged := (spray and i in [4, 5, 6, 7, 8]) or (flow and i in [3, 4, 5, 6, 7, 8, 9])
		charged = charged or (spin and i == posmod(int(5 * turn), 12)) or (slam and i == 6)
		var fold := fraction if pre else 1.0
		fingers[i].rotation.x = (0.29 if open else 0.013) - (1.21 * fold if charged else 0.0)
		buds[i].visible = charged
	wash.visible = flow
	live.visible = dock.hot
	if live.visible:
		live.position.y = 0.1 + 0.082 * sin(tick * 0.284)
	sweep.visible = spin
	if spin:
		sweep.position.x = clampf(dock.stripe_x, -dock.deck.width * 0.5 + 0.21, dock.deck.width * 0.5 - 0.21)
		var half := dock.rules.dock_spin_lane * 0.5
		var top := dock.passage - half
		var bottom := dock.passage + half
		cut[0].scale.z = top
		cut[0].position.z = -top * 0.5
		cut[1].scale.z = dock.deck.depth - bottom
		cut[1].position.z = -(dock.deck.depth + bottom) * 0.5
		teeth[0].position.z = -top
		teeth[1].position.z = -bottom
	bite.visible = slam
	if slam:
		bite.global_position = dock.target_point + Y * 0.127
		head.position = Vector3(0, 2.694 + 4.6 * (1.0 - pow(fraction, 3)), -1.181)
		head.rotation.x = -2.87 + fraction * 0.51
		var at := dock.centre() + Vector3(0, -3.374, 0.13)
		var reach := head.global_position - at
		if reach.length() > 0.01:
			strut.global_transform = Transform3D(Basis(Quaternion(Z, reach.normalized()))
					* Basis.from_scale(Vector3(1, 1, reach.length())), at)
