class_name SpecialArt
extends RefCounted
## Machine-local sculpture and owner-bound world telegraphs.
const A := preload("res://levels/assembly.gd")
const F := preload("res://actors/enemies/art/forge.gd")
const ICE := Color("72dfff")
const REEF := Color("235777")
const Z := Vector3.FORWARD
const X := Vector3.RIGHT
const Y := Vector3.UP
var host: Specialist
var moving: Node3D
var path: Node3D
var panels: Array[Node3D] = []

func build(machine: Specialist) -> void:
	host = machine
	path = A.pivot(host, "Telegraph")
	path.top_level = true
	path.hide()
	match host.kind:
		Runner.Kind.SEAM: _needle()
		Runner.Kind.CAISSON: _press()

func _frame(b: F) -> void:
	b.box(Y * 0.492, Vector3(0.819, 0.493, 0.679), REEF, 0.104, Vector3.ZERO, 0.055)
	b.box(Y * 0.589 + Z * 0.357, Vector3(0.743, 0.216, 0.106), F.GUN, 0.052)
	b.tube(Y * 1.051 - Z * 0.119, 0.35, 0.316, F.GUN, Z, 16, 0.031)
	b.ring(Y * 1.051 + Z * 0.038, 0.31, 0.043, 0.063, F.ICE)
	b.tube(Y * 1.051 + Z * 0.047, 0.211, 0.156, F.BRASS, Z, 10, 0.017)
	for i in range(6):
		b.box(Vector3(-0.225 + i * 0.09, 0.584, -0.422), Vector3(0.043, 0.132, 0.042),
				F.ICE if i % 2 else F.IRON, 0.011, Z * 0.27)
	b.box(Y * 1.86, Vector3(0.542, 0.359, 0.579), F.GUN, 0.083, Vector3.ZERO, 0.037)
	b.tube(Y * 1.88 + Z * 0.272, 0.196, 0.103, F.RED, Z, 8, 0.024)
	b.tube(Y * 1.88 + Z * 0.339, 0.111, 0.083, F.ICE, Z, 8)
	for s: int in [-1, 1]:
		b.tube(Vector3(s * 0.334, 0.235, 0), 0.238, 0.193, F.COAL, X, 12, 0.019)
		b.tube(Vector3(s * 0.433, 0.235, 0), 0.176, 0.043, F.BRASS, X, 8)
		b.tube(Vector3(s * 0.465, 0.235, 0), 0.084, 0.064, F.IRON, X, 6)
		var shoulder := Vector3(s * 0.483, 1.537, 0)
		b.beam(Vector3(s * 0.242, 0.362, 0), shoulder, 0.196, 0.223, REEF, 0.037)
		b.beam(shoulder, Vector3(s * 0.08, 1.97, 0), 0.173, 0.179, F.BONE, 0.017)
		b.hose([shoulder, shoulder + Vector3(s * 0.14, -0.362, 0.104),
				Vector3(s * 0.538, 0.73, 0.084), Vector3(s * 0.31, 0.53, -0.259)], 0.042, F.BRONZE)
		b.ram(Vector3(s * 0.416, 0.653, -0.148), Vector3(s * 0.505, 1.468, -0.134), 0.056, F.BRASS)
		b.tube(shoulder, 0.191, 0.442, F.DARK_RED, Z, 10, 0.031)
		b.tube(shoulder + Z * 0.221, 0.14, 0.072, F.BRASS, Z, 10, 0.014)
		b.tube(shoulder + Z * 0.261, 0.071, 0.035, F.ICE, Z, 10)

func _sewing(b: F) -> void:
	b.tube(Vector3(0, 1.791, -0.427), 0.067, 1.254, F.IRON, Y, 10, 0.009)
	b.tube(Vector3(0, 2.569, -0.427), 0.067, 0.348, F.BONE, Y, 10, 0.0, 0.001)
	b.tube(Vector3(0, 1.674, -0.427), 0.114, 0.243, F.BRASS, Y, 8, 0.019)
	for i in range(4):
		b.tube(Vector3(0, 2.117 + 0.071 * i, -0.427), 0.079, 0.028, F.GUN, Y)
	var face := Vector3(0, 1.038, -0.427)
	b.ring(face, 0.247, 0.081, 0.143, F.BRASS)
	b.ring(face + Z * 0.065, 0.198, 0.041, 0.064, F.ICE)
	b.hose([face + Y * 0.083, face - X * 0.25 - Z * 0.11,
			Vector3(-0.25, 1.685, -0.099), Vector3(0, 1.94, 0)], 0.016, F.ICE)

func _needle() -> void:
	F.part(host.facing, "Seamstress", _frame)
	moving = F.part(host.facing, "Threader", _sewing)
	var beam := A.new(path)
	beam.rod(Vector3.ZERO, Vector3.FORWARD, 0.044, ICE, true)
	for i in range(6):
		beam.box(Vector3(0, 0, -0.08 - i * 0.16), Vector3(0.139, 0.025, 0.07), A.WARM, true)
	beam.finish()

func _foot(b: F) -> void:
	b.tube(Y * 0.173, 0.382, 0.289, F.COAL, Y, 12, 0.031, 0.314)
	b.ring(Y * 0.129, 0.355, 0.059, 0.074, F.RED, Y, 12)
	b.tube(Y * 0.311, 0.354, 0.102, F.BRASS, Y, 12, 0.019)
	b.tube(Y * 0.692, 0.163, 0.797, F.IRON, Y, 12, 0.024)
	b.tube(Y * 1.199, 0.246, 0.496, F.RED, Y, 10, 0.048)
	b.tube(Y * 0.965, 0.273, 0.104, F.GUN, Y, 12, 0.02)
	b.ring(Y * 1.061, 0.249, 0.03, 0.051, F.FIRE, Y, 12)
	for i in range(4):
		var ray := X.rotated(Y, i * PI * 0.5)
		b.ram(Y * 1.245 + ray * 0.24, Y * 0.183 + ray * 0.306, 0.062, F.BRONZE)
		b.tube(Y * 0.35 + ray * 0.191, 0.047, 0.093, F.GUN, Y, 6)

func _caisson(b: F) -> void:
	b.tube(Y * 1.369, 1.05, 0.328, F.COAL, Y, 12, 0.054)
	b.tube(Y * 1.82, 0.964, 0.721, F.DARK_RED, Y, 16, 0.068)
	b.tube(Y * 2.237, 0.841, 0.226, F.SLATE, Y, 12, 0.023)
	b.tube(Y * 2.416, 0.735, 0.166, F.BRONZE, Y, 12, 0.029, 0.585)
	b.ring(Y * 2.511, 0.461, 0.086, 0.093, F.BRASS, Y, 12)
	b.box(Y * 1.829 + Z * 0.887, Vector3(1.047, 0.553, 0.248), F.GUN, 0.109, Vector3.ZERO, 0.031)
	b.box(Y * 1.866 + Z * 1.022, Vector3(0.835, 0.243, 0.1), F.COAL, 0.058)
	b.box(Y * 1.866 + Z * 1.077, Vector3(0.737, 0.103, 0.069), F.FIRE)
	b.rivets(Vector3(-0.324, 1.636, -1.023), X * 0.648, 5, 0.031)
	for i in range(12):
		var angle := TAU * i / 12
		var axis := Z.rotated(Y, angle)
		b.tube(axis * 0.889 + Y * 1.287, 0.081, 0.281, F.BRASS, Y, 8)
		if i in [0, 1, 11]:
			continue
		b.box(Y * 1.845 + axis * 0.959, Vector3(0.361, 0.627, 0.112), F.RED if i % 3 else F.BONE, 0.053, Y * angle, 0.022)
		b.tube(Y * 2.023 + axis * 1.016, 0.06, 0.056, F.GUN, axis, 6)
	for s: int in [-1, 1]:
		b.ram(Vector3(0.699 * s, 1.645, -0.792), Vector3(0.863 * s, 2.33, -0.705), 0.119)
		b.hose([Vector3(0.923 * s, 1.757, -0.377), Vector3(1.17 * s, 1.56, -0.508),
				Vector3(1.156 * s, 0.973, -0.486), Vector3(0.82 * s, 0.554, -0.467)], 0.069, F.COAL)
	b.ram(Y * 1.43, Y * 0.544, 0.214, F.GUN)
	b.tube(Y * 0.65 + Z * 0.457, 0.299, 0.679, F.GUN, Z, 12, 0.043)
	b.ring(Y * 0.65 + Z * 0.79, 0.265, 0.052, 0.061, F.BRASS)

func _press() -> void:
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			panels.append(F.part(host.facing, "HammerFoot", _foot, Vector3(x * 0.59, 0, z * 0.51)))
	F.part(host.facing, "Caisson", _caisson)
	moving = F.part(host.facing, "LowerValve", func(b: F): b.eye(0.319), host.eye.position)
	var wave := A.new(path)
	for i in range(52):
		var angle := i * TAU / 52
		var axis := Vector3.FORWARD.rotated(Vector3.UP, angle)
		wave.box(axis, Vector3(0.11, 0.075, 0.02), A.ORANGE, true, Vector3(0, angle, 0))
		wave.box(axis + Vector3.UP * 0.18, Vector3(0.079, 0.036, 0.01), A.WARM, true, Vector3(0, angle, 0))
		if i % 4 == 0:
			for side in [-1, 1]:
				wave.rod(axis * 1.01 + Vector3.UP * 0.045, axis * 1.09 + Vector3.UP * 0.045 +
						axis.cross(Vector3.UP) * 0.033 * side, 0.014, A.RED, true)
	wave.finish()

func sync(tick: int, charge: float) -> void:
	match host.kind:
		Runner.Kind.SEAM:
			moving.position.y = 0.16 * sin(tick * (0.61 if host.busy() else 0.13))
			var active := host.connected_until > tick
			path.visible = (active or (host.linking and host.busy())) and host._valid_partner() and host.visible
			if path.visible:
				var at := host.centre()
				var axis := host.guard_target.centre() - at
				var w := 1.0 + 0.24 * sin(tick * 0.24) if active else 0.26
				if axis.length_squared() > 0.001:
					path.transform = Transform3D(Basis(Quaternion(Vector3.FORWARD, axis.normalized())) *
							Basis.from_scale(Vector3(w, w, axis.length())), at)
		Runner.Kind.CAISSON:
			panels[0].position.y = charge * 0.93
			moving.visible = host.eye.collision_layer != 0
			path.visible = host.busy() and host.visible
			if path.visible:
				var release := host.surge > 0
				var radius := host.surge if release else lerpf(1.4, 2.6, charge)
				path.position = (host.surge_origin if release else host.global_position) + Vector3.UP * 0.12
				path.scale = Vector3(radius, 2.7 if release else 0.39, radius)
