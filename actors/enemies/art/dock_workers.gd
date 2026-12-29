extends RefCounted
## E01—E06. All six have moving working parts, a dark shutter and an
## exposed optical target whose visibility follows the physical hurt zone.
const F := preload("res://actors/enemies/art/forge.gd")
const Z := Vector3.FORWARD
const Y := Vector3.UP
const X := Vector3.RIGHT
const SEA := Color("264858")
const LEAD := Color("726754")

var host: Runner
var iris: MeshInstance3D
var cover: MeshInstance3D
var moving: MeshInstance3D
var opposite: MeshInstance3D
var feet: Array[MeshInstance3D] = []
var guide: Node3D
var _travel := 0.0

func build(machine: Runner) -> void:
	host = machine
	var shell := host.facing
	var socket := host.eye.position
	match host.kind:
		Runner.Kind.SKATE:
			F.part(shell, "Skate", _skate)
			moving = F.part(shell, "ShearL", _blade.bind(-1), Vector3(0, 1.57, -0.138))
			opposite = F.part(shell, "ShearR", _blade.bind(1), Vector3(0, 1.57, -0.03))
			cover = F.part(shell, "Visor", _visor, socket)
		Runner.Kind.SIGNAL:
			F.part(shell, "Searchlight", _signal)
			_tripod(3)
			moving = F.part(shell, "LampRings", _shroud, socket)
			cover = F.part(shell, "Bulb", _bulb, socket)
		Runner.Kind.GULL:
			F.part(shell, "Gull", _gull)
			moving = F.part(shell, "Vane", _wing, Vector3(0.32, 1.39, 0.04))
			cover = F.part(shell, "Beak", _beak, socket)
		Runner.Kind.SHIELD:
			F.part(shell, "DoorCarriage", _cart)
			moving = F.part(shell, "Flywheel", _flywheel, socket)
			opposite = F.part(shell, "Shutter", _door, Vector3(0, 0.978, -0.405))
		Runner.Kind.GAUGE:
			F.part(shell, "Sentry", _gauge)
			_tripod(3)
			cover = F.part(shell, "DialCap", _bullseye, socket)
			moving = F.part(shell, "MeterNeedle", _needle, socket + Z * 0.032)
			guide = F.part(host, "LaserGuide", _measure)
			guide.top_level = true
		Runner.Kind.ROLLER:
			F.part(shell, "Compactor", _roller)
			for i in [-1, 1]:
				feet.append(F.part(shell, "Drum", _drum, Vector3(0, 0.608, 0.66 * i)))
			cover = F.part(shell, "RollBlind", _cabin, socket)
	iris = F.part(shell, "RearOptic" if host.kind == Runner.Kind.SHIELD else "Eye", _eye, socket)

func sync(tick: int, strength: float) -> void:
	var open := host.eye.collision_layer != 0
	iris.visible = open
	if cover:
		cover.visible = not open
	var travelling := (host.global_position - host.previous).slide(Y).length()
	_travel += minf(0.55, travelling)
	var windup := host.state == Runner.State.WINDUP
	match host.kind:
		Runner.Kind.SKATE:
			var spread := 0.13 + strength * 0.88
			if host.attacking:
				spread = 0.14 + 0.7 * clampf(2 * host.remaining / host.lunge - 1, 0, 1)
			if host.state == Runner.State.STUN:
				spread = 1.24
			moving.rotation.z = -spread
			opposite.rotation.z = spread
		Runner.Kind.SIGNAL, Runner.Kind.GAUGE:
			for i in range(feet.size()):
				var phase := _travel * 6.1 + TAU * i / feet.size()
				feet[i].position.y = 0.53 + maxf(0, sin(phase)) * 0.076
				feet[i].position.z = cos(phase) * 0.08
			if host.kind == Runner.Kind.SIGNAL:
				moving.rotation.z = tick * 0.024 + strength * PI
				cover.position.z = host.eye.position.z - (0.063 if host.shots_left else 0.0)
			else:
				moving.rotation.z = lerpf(2.28, -2.28, strength)
				guide.visible = windup
				if windup:
					var line := (host.target_point - host.global_position).slide(Y)
					guide.global_position = host.global_position + Y * 0.066
					if line.length() > 0.01:
						guide.global_basis = Basis(Quaternion(Z, line.normalized())) * Basis.from_scale(
								Vector3(1.8 if open else 1.0, 1.0, line.length()))
		Runner.Kind.GULL:
			moving.rotation.z = sin(tick * 0.158) * 0.24 + 0.25 - strength * 1.25
			if host.state == Runner.State.RECOVER:
				moving.rotation.z = -0.51
		Runner.Kind.SHIELD:
			moving.rotation.z = _travel * 2.11 + tick * 0.021
			opposite.rotation.z = sin(tick * 1.12) * strength * 0.092
			opposite.scale.x = 0.53 if tick < host.drilled_until else 1.0
		Runner.Kind.ROLLER:
			for drum in feet:
				drum.rotation.x = -_travel / 0.61
			cover.position.y = host.eye.position.y + 0.041 * sin(tick * 1.5) * strength

func _eye(b: F) -> void:
	b.eye(0.211, Vector3.BACK if host.kind == Runner.Kind.SHIELD else Z)

func _skate(b: F) -> void:
	# Hooked single ski, exposed knee linkage and the shear's counterweight.
	b.plate(Vector3(0, 0.13, -0.075), [Vector2(-0.66, -0.02), Vector2(-0.51, -0.117),
			Vector2(0.44, -0.117), Vector2(0.69, 0.071), Vector2(0.49, 0.071), Vector2(0.28, 0.025),
			Vector2(-0.45, 0.063)], 0.347, F.IRON, 0.017, Y * PI * 0.5)
	b.box(Vector3(0, 0.191, -0.033), Vector3(0.38, 0.207, 0.663), F.DARK_RED, 0.055, Vector3.ZERO, 0.03)
	b.tube(Vector3(0, 0.289, 0), 0.121, 0.48, F.SLATE, X, 12, 0.017)
	b.ram(Vector3(0, 0.272, 0), Vector3(0, 0.681, 0.176), 0.152, F.GUN)
	b.box(Vector3(0, 0.819, 0.075), Vector3(0.46, 0.468, 0.461), F.GUN, 0.093, X * 0.18, 0.032)
	b.plate(Vector3(0, 1.177, -0.012), [Vector2(-0.31, -0.298), Vector2(0, -0.458),
			Vector2(0.31, -0.298), Vector2(0.42, 0.186), Vector2(0.248, 0.421),
			Vector2(-0.248, 0.421), Vector2(-0.42, 0.186)], 0.657, F.DARK_RED, 0.047)
	b.tube(Vector3(0, 1.23, -0.348), 0.307, 0.216, F.COAL, Z, 12, 0.029)
	b.ring(Vector3(0, 1.23, -0.464), 0.269, 0.038, 0.074, F.BRASS, Z, 16)
	b.tube(Vector3(0, 1.573, -0.173), 0.133, 0.319, F.GUN, Z, 12, 0.025)
	b.tube(Vector3(0, 1.573, -0.35), 0.079, 0.05, F.IRON, Z, 6)
	b.box(Vector3(0, 0.859, -0.338), Vector3(0.32, 0.227, 0.101), F.GUN, 0.042)
	for i in range(5):
		b.box(Vector3((i - 2) * 0.052, 0.841, -0.398), Vector3(0.024, 0.094, 0.024),
				F.FIRE if i % 2 else F.BRASS, 0.009)
	for s: int in [-1, 1]:
		var side := X * s
		b.ram(Vector3(0.128 * s, 0.201, -0.224), Vector3(0.157 * s, 0.827, -0.05), 0.062)
		b.tube(Vector3(0.244 * s, 0.29, 0), 0.072, 0.057, F.BRASS, X, 6)
		b.box(Vector3(s * 0.406, 1.26, -0.009), Vector3(0.291, 0.404, 0.559), F.RED,
				0.061, Z * s * 0.26, 0.039)
		b.plate(Vector3(s * 0.383, 1.269, -0.325), [Vector2(-0.12, 0.24), Vector2(0.107, 0.192),
				Vector2(0.096, -0.151), Vector2(0, -0.30), Vector2(-0.105, -0.17)], 0.126, F.RED, 0.016, Z * s * 0.25)
		b.rivets(Vector3(s * 0.381, 1.37, -0.4), Y * -0.205, 3, 0.025)
		b.hose([side * 0.42 + Y * 1.33, Vector3(0.588 * s, 1.164, 0.059),
				Vector3(0.528 * s, 0.84, 0.118), Vector3(0.273 * s, 0.764, 0.111)], 0.042, F.COAL)
		b.beam(Vector3(0.48 * s, 1.21, 0.13), Vector3(0.511 * s, 1.714, 0.192), 0.11, 0.146, F.GUN, 0.025)
		b.box(Vector3(0.516 * s, 1.679, 0.193), Vector3(0.113, 0.087, 0.163), F.FIRE)

func _blade(b: F, s: int) -> void:
	b.plate(Vector3.ZERO, [Vector2(-0.108 * s, -0.272), Vector2(0.115 * s, -0.265),
			Vector2(0.134 * s, 0.464), Vector2(-0.031 * s, 1.089), Vector2(-0.057 * s, 0.224)],
			0.096, F.IRON, 0.009)
	b.plate(Z * 0.053, [Vector2(-0.016 * s, 0.044), Vector2(0.12 * s, 0.103), Vector2(0.12 * s, 0.443),
			Vector2(0, 0.887)], 0.016, F.GUN)
	b.beam(Vector3(-0.053 * s, 0.216, -0.054), Vector3(-0.021 * s, 1.026, -0.054), 0.026, 0.028, F.EDGE)
	b.rivets(Vector3(0.047 * s, 0.22, -0.063), Y * 0.214, 3, 0.02, Z, F.BRASS)
	b.box(Vector3(0.052 * s, -0.064, 0), Vector3(0.124, 0.404, 0.114), F.DARK_RED, 0.043)

func _visor(b: F) -> void:
	b.tube(Vector3.ZERO, 0.247, 0.074, F.COAL, Z, 12)
	b.ring(Z * 0.04, 0.227, 0.033, 0.026, F.GUN, Z, 12)
	b.box(Z * 0.047, Vector3(0.383, 0.077, 0.039), F.BLACK, 0.022)
	b.box(Z * 0.071, Vector3(0.34, 0.044, 0.021), F.FIRE, 0.01)
	b.box(Z * 0.086 + X * 0.045, Vector3(0.123, 0.042, 0.02), F.WHITE_HOT)
	for s: int in [-1, 1]:
		b.box(Vector3(0, 0.104 * s, -0.077), Vector3(0.359, 0.092, 0.102), F.GUN,
				0.027, X * s * 0.29, 0.013)
		b.rivets(Vector3(-0.096, 0.107 * s, -0.13), X * 0.192, 2, 0.019)

func _tripod(count: int) -> void:
	for i in range(count):
		var leg := F.part(host.facing, "SplayedLeg", _leg, Y * 0.53)
		leg.rotation.y = i * TAU / count + PI
		feet.append(leg)

func _leg(b: F) -> void:
	var knee := Vector3(0, -0.064, -0.439)
	b.tube(knee, 0.113, 0.192, F.SLATE, X, 10, 0.014)
	b.ram(Vector3(0, 0.023, 0.02), knee, 0.077, F.DARK_RED)
	b.ram(knee, Vector3(0, -0.425, -0.584), 0.079, F.SLATE)
	b.box(Vector3(0, -0.238, -0.56), Vector3(0.189, 0.301, 0.132), F.RED, 0.04, X * 0.41, 0.024)
	b.box(Vector3(0, -0.441, -0.602), Vector3(0.238, 0.16, 0.28), F.COAL, 0.041, X * 0.04, 0.021)
	b.box(Vector3(0, -0.452, -0.752), Vector3(0.159, 0.046, 0.047), F.BRASS)
	b.tube(knee + Z * 0.094, 0.041, 0.076, F.BRASS, Z, 8)
	b.hose([Y * 0.12, Vector3(0.109, 0.069, -0.308), Vector3(0.1, -0.03, -0.41)], 0.021, F.BRONZE)

func _signal(b: F) -> void:
	var p := Vector3(0, 1.23, 0)
	b.tube(Y * 0.557, 0.322, 0.29, F.GUN, Y, 10, 0.034)
	b.tube(Y * 0.675, 0.305, 0.086, F.BRASS, Y)
	b.tube(p, 0.363, 0.764, F.RED, Z, 16, 0.062, 0.501)
	b.tube(p - Z * 0.378, 0.362, 0.26, F.GUN, Z, 12, 0.046)
	b.tube(p - Z * 0.531, 0.246, 0.064, F.BRASS, Z, 10, 0.019)
	b.tube(p + Z * 0.372, 0.516, 0.101, F.COAL, Z, 16, 0.021)
	b.ring(p + Z * 0.416, 0.432, 0.07, 0.07, F.BRASS, Z, 24)
	for i in range(14):
		var a := TAU * i / 14
		var radial := Y.rotated(Z, a)
		b.beam(p + radial * 0.335 - Z * 0.29, p + radial * 0.481 + Z * 0.317,
				0.059, 0.066, F.GUN, 0.018)
		b.tube(p + radial * 0.474 + Z * 0.426, 0.026, 0.046, F.IRON, Z, 6)
	for s: int in [-1, 1]:
		var side := X * s
		b.ram(Vector3(s * 0.174, 0.482, 0), Vector3(s * 0.527, 1.24, -0.013), 0.092, F.SLATE)
		b.tube(p + side * 0.461, 0.173, 0.253, F.GUN, X, 10, 0.02)
		b.tube(p + side * 0.603, 0.109, 0.063, F.BRASS, X, 8, 0.013)
		b.box(p + side * 0.364 + Y * 0.398, Vector3(0.157, 0.232, 0.25), F.RED, 0.044, Z * s * 0.387, 0.016)
	b.rod(p + Y * 0.347, p + Y * 0.811, 0.033, F.GUN)
	b.tube(p + Y * 0.769, 0.066, 0.113, F.FIRE, Y, 8)
	b.ring(p + Y * 0.693, 0.175, 0.042, 0.071, F.BRASS, Z, 14)

func _shroud(b: F) -> void:
	b.ring(Vector3.ZERO, 0.362, 0.044, 0.047, F.HONEY, Z, 24, 0.62)
	for i in range(3):
		var a := TAU * i / 3
		var d := Y.rotated(Z, a)
		b.box(d * 0.486 + Z * 0.061, Vector3(0.385, 0.153, 0.113), F.DARK_RED, 0.025, Z * a, 0.015)
		b.box(d * 0.47 + Z * 0.12, Vector3(0.236, 0.037, 0.02), F.WHITE_HOT, 0.009, Z * a)
		b.tube(d * 0.351 + Z * 0.085, 0.064, 0.086, F.GUN, Z, 8)

func _bulb(b: F) -> void:
	b.tube(Vector3.ZERO, 0.311, 0.071, F.GUN, Z, 20)
	b.ring(Z * 0.044, 0.256, 0.071, 0.024, F.FIRE, Z, 24)
	b.tube(Z * 0.067, 0.192, 0.079, F.BRONZE, Z, 12, 0.025)
	b.tube(Z * 0.105, 0.151, 0.031, F.HONEY, Z, 16, 0.008)
	for i in range(3):
		b.box(Vector3(0, (i - 1) * 0.086, -0.131), Vector3(0.286, 0.029, 0.027), F.COAL)

func _gull(b: F) -> void:
	var p := Vector3(0, 1.23, 0)
	b.plate(p, [Vector2(-0.43, 0.23), Vector2(-0.239, 0.452), Vector2(0.431, 0.289),
			Vector2(0.312, -0.159), Vector2(0, -0.601), Vector2(-0.352, -0.159)], 0.675, F.RED, 0.051)
	b.tube(p + Z * 0.332, 0.301, 0.214, F.COAL, Z, 12, 0.046)
	b.ring(p + Z * 0.446, 0.254, 0.047, 0.084, F.BRASS, Z, 14)
	b.tube(p + Vector3(-0.391, 0.091, 0.048), 0.273, 0.54, F.SLATE, Y, 12, 0.046)
	b.ring(p + Vector3(-0.391, -0.184, 0.048), 0.24, 0.048, 0.083, F.HONEY, Y, 14)
	b.ring(p + Vector3(-0.391, 0.34, 0.048), 0.256, 0.061, 0.063, F.BRASS, Y, 14)
	for i in range(7):
		var ray := Z.rotated(Y, i * TAU / 7)
		b.rod(p + Vector3(-0.391, 0.331, 0.048), p + Vector3(-0.391, 0.331, 0.048) + ray * 0.238, 0.028, F.GUN)
	for s: int in [-1, 1]:
		var foot := Vector3(s * 0.259, 0.364, -0.272)
		b.ram(p + X * s * 0.24, foot, 0.079, F.SLATE)
		b.beam(foot, foot + Z * 0.296 + Y * 0.144, 0.078, 0.106, F.IRON)
		b.beam(foot + Y * 0.109, foot + Z * 0.233 + Y * 0.303, 0.052, 0.057, F.BRASS)
	b.beam(p + Z * -0.32, p + Vector3(-0.164, 0.54, 0.806), 0.112, 0.165, F.COAL)

func _wing(b: F) -> void:
	b.plate(Vector3.ZERO, [Vector2(-0.146, 0.069), Vector2(0.36, 0.512), Vector2(0.753, 0.497),
			Vector2(1.686, 0.108), Vector2(0.768, 0.164), Vector2(0.139, -0.232)], 0.174, F.RED, 0.026)
	b.tube(Vector3.ZERO, 0.194, 0.537, F.COAL, Z, 12, 0.027)
	b.tube(Z * 0.271, 0.108, 0.077, F.BRASS, Z, 8)
	for j in range(5):
		var at := Vector3(0.347 + j * 0.212, 0.271 - j * 0.024, -0.018)
		b.plate(at, [Vector2(-0.113, 0.021), Vector2(0.093, 0.08), Vector2(0.326, -0.665 + j * 0.059),
				Vector2(0.051, -0.407 + j * 0.034)], 0.103, F.IRON if j % 2 else F.GUN, 0.014)
		b.tube(at + Z * 0.108, 0.04, 0.07, F.HONEY, Z, 8)
	b.beam(Vector3(0.159, 0.263, -0.109), Vector3(0.645, 0.485, -0.109), 0.053, 0.053, F.BRASS)

func _beak(b: F) -> void:
	b.tube(Vector3.ZERO, 0.218, 0.137, F.GUN, Z, 10, 0.018, 0.148)
	b.tube(Z * 0.087, 0.102, 0.045, F.FIRE, Z, 10)
	b.plate(Y * -0.211, [Vector2(-0.152, 0), Vector2(0.184, 0.084), Vector2(-0.038, -0.291)],
			0.11, F.BRASS, 0.016, X * 0.47)

func _cart(b: F) -> void:
	b.box(Vector3(0, 0.512, 0.051), Vector3(0.856, 0.41, 0.788), F.RED, 0.079, Vector3.ZERO, 0.036)
	b.box(Vector3(0, 1.056, 0.039), Vector3(0.74, 1.127, 0.53), F.GUN, 0.145, Vector3.ZERO, 0.051)
	for s: int in [-1, 1]:
		for i: int in [-1, 1]:
			b.tube(Vector3(s * 0.37, 0.218, i * 0.272), 0.219, 0.227, F.COAL, X, 14, 0.021)
			b.tube(Vector3(s * 0.49, 0.218, i * 0.272), 0.158, 0.035, F.SLATE, X, 12, 0.01)
			b.tube(Vector3(s * 0.51, 0.218, i * 0.272), 0.074, 0.046, F.BRASS, X, 6)
		b.ram(Vector3(s * 0.326, 0.633, 0.234), Vector3(s * 0.474, 1.499, -0.38), 0.099, F.BRONZE)
		b.hose([Vector3(s * 0.243, 0.47, 0.354), Vector3(s * 0.49, 0.75, 0.425),
				Vector3(s * 0.49, 1.415, 0.254), Vector3(s * 0.332, 1.527, 0.218)], 0.051, F.COAL)
	b.tube(Vector3(0, 1.23, 0.26), 0.345, 0.322, F.DARK_RED, Z, 16, 0.032)

func _flywheel(b: F) -> void:
	b.ring(Vector3.ZERO, 0.413, 0.067, 0.153, F.RED, Z, 24)
	b.ring(-Z * 0.066, 0.412, 0.045, 0.039, F.HONEY, Z, 24)
	for i in range(6):
		var ray := Y.rotated(Z, TAU * i / 6)
		b.rod(ray * 0.22, ray * 0.434, 0.034, F.BRASS)
		b.tube(ray * 0.401 - Z * 0.092, 0.039, 0.043, F.IRON, Z, 6)

func _door(b: F) -> void:
	for s: int in [-1, 1]:
		var side := X * s
		var p := side * 0.323
		b.box(p, Vector3(0.621, 1.814, 0.222), F.GUN, 0.078, Vector3.ZERO, 0.027)
		b.plate(p + Z * 0.123, [Vector2(-s * 0.286, -0.763), Vector2(s * 0.211, -0.763),
				Vector2(s * 0.302, -0.565), Vector2(s * 0.302, 0.667), Vector2(s * 0.211, 0.792),
				Vector2(-s * 0.286, 0.792)], 0.123, F.DARK_RED, 0.019)
		b.box(p + Z * 0.191, Vector3(0.416, 1.365, 0.058), F.RED, 0.022, Vector3.ZERO, 0.013)
		b.box(p + Y * 0.346 + Z * 0.238, Vector3(0.37, 0.169, 0.039), F.COAL, 0.04)
		b.box(p + Y * 0.346 + Z * 0.267, Vector3(0.27, 0.039, 0.028), F.FIRE)
		for j in range(3):
			b.box(p + Y * (0.07 - j * 0.259) + Z * 0.229,
					Vector3(0.412, 0.134, 0.031), F.BONE, 0.005, Z * -s * 0.523)
		for h in [-1, 1]:
			b.box(p + Y * h * 0.743 + Z * 0.239, Vector3(0.563, 0.109, 0.087), F.GUN, 0.034)
			b.rivets(p + Y * h * 0.743 + Z * 0.286 - X * 0.19, X * 0.38, 3, 0.032)
		b.tube(side * 0.606 + Z * 0.184, 0.052, 1.447, F.BRASS, Y, 8)
		b.box(side * 0.047 + Z * 0.229, Vector3(0.03, 1.34, 0.026), F.HONEY, 0.009)

func _gauge(b: F) -> void:
	var p := Y * 1.23
	b.ram(Y * 0.477, p, 0.163, F.BRASS)
	b.tube(Y * 0.566, 0.308, 0.211, F.DARK_RED, Y, 12, 0.039)
	b.tube(p, 0.511, 0.689, SEA, Z, 20, 0.043, 0.642)
	b.tube(p + Z * 0.364, 0.631, 0.124, F.GUN, Z, 24, 0.024)
	b.ring(p + Z * 0.426, 0.566, 0.076, 0.065, F.BRASS, Z, 28)
	b.tube(p + Z * 0.414, 0.549, 0.053, F.BONE, Z, 28)
	b.ring(p + Z * 0.453, 0.287, 0.053, 0.067, F.DARK_RED, Z, 22)
	for i in range(33):
		var a := (i - 16) * 0.147
		var d := Y.rotated(Z, a)
		var size := 0.143 if i % 4 == 0 else 0.071
		b.box(p + d * (0.526 - size * 0.5) + Z * 0.451, Vector3(0.029, size, 0.022),
				F.COAL if i < 26 else F.RED, 0, Z * a)
	for s: int in [-1, 1]:
		b.hose([Vector3(0.14 * s, 0.43, 0.04), Vector3(0.467 * s, 0.671, 0.163),
				Vector3(0.635 * s, 1.232, 0.126), Vector3(0.385 * s, 1.518, 0.081)], 0.055, F.BRONZE)
		b.box(p + X * s * 0.613, Vector3(0.171, 0.383, 0.53), F.RED, 0.071, Vector3.ZERO, 0.036)
		b.rivets(p + X * s * 0.613 + Z * 0.271 - Y * 0.092, Y * 0.184, 3, 0.028)
	b.tube(p + Y * 0.58, 0.132, 0.256, F.GUN, Y, 8, 0.027)
	b.tube(p + Y * 0.705, 0.081, 0.147, F.FIRE, Y, 8)
	b.box(p + Y * 0.803, Vector3(0.196, 0.07, 0.19), F.SLATE, 0.021)

func _bullseye(b: F) -> void:
	b.tube(Z * 0.034, 0.234, 0.104, F.COAL, Z, 16, 0.018)
	b.ring(Z * 0.089, 0.174, 0.032, 0.028, F.BRASS)
	for s: int in [-1, 1]:
		b.box(Z * 0.092, Vector3(0.294, 0.038, 0.074), F.FIRE, 0.011, Z * s * PI * 0.25)

func _needle(b: F) -> void:
	b.plate(Vector3.ZERO, [Vector2(-0.035, -0.341), Vector2(0.035, -0.341),
			Vector2(0.041, 0.292), Vector2(0, 0.563), Vector2(-0.041, 0.292)], 0.044, F.FIRE, 0.006)

func _measure(b: F) -> void:
	b.box(Z * 0.5, Vector3(0.049, 0.01, 1), F.FIRE)
	for i in range(18):
		b.box(Z * (i / 18.0) + Y * 0.003, Vector3(0.288 if i % 3 == 0 else 0.161, 0.012, 0.005), F.WHITE_HOT)

func _roller(b: F) -> void:
	b.box(Y * 1.236, Vector3(1.975, 0.735, 1.817), F.GUN, 0.132, Vector3.ZERO, 0.083)
	b.box(Y * 1.823, Vector3(1.827, 1.438, 1.774), F.DARK_RED, 0.226, Vector3.ZERO, 0.084)
	b.box(Y * 2.521, Vector3(2.013, 0.244, 2.017), F.RED, 0.073, Vector3.ZERO, 0.045)
	b.box(Vector3(0, 2.57, -1.031), Vector3(1.295, 0.046, 0.097), F.HONEY)
	b.tube(Vector3(0, 1.85, -0.943), 0.471, 0.259, F.COAL, Z, 16, 0.038)
	b.ring(Vector3(0, 1.85, -1.072), 0.345, 0.061, 0.041, F.BRASS)
	for s: int in [-1, 1]:
		var side := X * s
		b.box(Vector3(s * 0.811, 1.815, -0.851), Vector3(0.387, 1.106, 0.421),
				F.RED, 0.092, Z * s * -0.099, 0.044)
		b.tube(Vector3(s * 0.825, 1.842, -1.097), 0.113, 0.839, F.GUN, Y, 10, 0.046)
		for i in range(4):
			b.tube(Vector3(s * 0.825, 1.57 + i * 0.183, -1.097), 0.119, 0.061, F.BRASS, Y, 10)
		b.ram(side * 1.123 + Y * 0.606 + Z * 0.64, side * 1.044 + Y * 1.865, 0.13)
		b.ram(side * 1.123 + Y * 0.606 - Z * 0.64, side * 1.044 + Y * 1.865, 0.13)
		b.tube(side * 1.026 + Y * 1.864, 0.343, 0.361, F.BRONZE, X, 12, 0.034)
		b.tube(side * 1.185 + Y * 1.864, 0.263, 0.141, F.RED, X, 8, 0.018)
		b.tube(Vector3(0.794 * s, 2.619, 0.564), 0.154, 0.877, F.GUN, Y, 12, 0.035)
		b.tube(Vector3(0.794 * s, 2.932, 0.564), 0.171, 0.071, F.BRASS, Y)
		b.ring(Vector3(0.794 * s, 3.067, 0.564), 0.137, 0.036, 0.089, F.FIRE, Y)
		b.hose([Vector3(s * 0.776, 2.085, 0.24), Vector3(1.42 * s, 2.398, 0.106),
				Vector3(s * 1.308, 1.692, -0.733), Vector3(s * 0.753, 1.265, -0.8)], 0.081, F.COAL)
		b.rivets(side * 0.989 + Y * 2.441 + Z * 0.817, -Z * 1.572, 5, 0.042, side)
	for i in range(6):
		b.box(Vector3(i * 0.234 - 0.586, 2.447, -1.019), Vector3(0.107, 0.142, 0.029),
				F.COAL, 0, Z * 0.46)

func _drum(b: F) -> void:
	b.tube(Vector3.ZERO, 0.584, 2.196, F.SLATE, X, 20, 0.058)
	for i in range(8):
		var at := X * (i * 0.278 - 0.973)
		b.tube(at, 0.609, 0.123, F.DARK_RED, X, 20, 0.012)
		b.tube(at - X * 0.061, 0.603, 0.039, F.IRON, X, 20)
	for i in range(8):
		var a := i * PI / 4
		var d := Y.rotated(X, a)
		b.box(d * 0.581, Vector3(2.047, 0.064, 0.092), F.GUN, 0.024, X * a)
	for s: int in [-1, 1]:
		b.tube(X * s * 1.127, 0.371, 0.228, F.RED, X, 12, 0.031)
		b.tube(X * s * 1.249, 0.254, 0.11, F.GUN, X, 10, 0.025)
		b.tube(X * s * 1.338, 0.112, 0.091, F.BRASS, X, 6)

func _cabin(b: F) -> void:
	b.box(Vector3.ZERO, Vector3(1.286, 1.027, 0.189), F.GUN, 0.116, Vector3.ZERO, 0.046)
	for i in range(6):
		b.box(Y * (i * 0.159 - 0.391) + Z * 0.136, Vector3(1.191, 0.123, 0.179),
				F.RED if i in [0, 5] else F.DARK_RED, 0.033, X * 0.34, 0.022)
	b.box(Z * 0.19, Vector3(0.957, 0.079, 0.109), F.FIRE, 0.016)
	b.box(Z * 0.244, Vector3(0.273, 0.054, 0.024), F.HONEY)
