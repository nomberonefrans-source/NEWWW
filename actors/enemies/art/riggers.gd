extends RefCounted
## Compass dividers, a flying lifeboat cradle, a salvage magnet and a
## five-pipe organ. All casting meshes are immutable and shared between lives.
const F := preload("res://actors/enemies/art/forge.gd")
const A := preload("res://levels/assembly.gd")
const W := preload("res://actors/enemies/art/wire_art.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.FORWARD
var m: RigSpecialist
var carriage: Node3D
var head: Node3D
var flash: Node3D
var rotor: Node3D
var parts: Array[Node3D] = []
var legs: Array[Node3D] = []
var arc: Node3D
var wire: W
var origin: Vector3
var _phase := 0.0
var _travel := 0.0

func build(machine: RigSpecialist) -> void:
	m = machine
	carriage = A.pivot(m.facing, "Frame")
	origin = Y * m.height * 0.5
	head = A.pivot(carriage, "Turret", origin)
	match m.kind:
		Runner.Kind.COMPASS: _compass()
		Runner.Kind.NEST: _basket()
		Runner.Kind.COLLECTOR: _magnet()
		Runner.Kind.ORGAN: _organ()
	if m.kind != Runner.Kind.COMPASS:
		flash = F.part(m.eye, &"RelayLens", _lens)

func _lens(f: F) -> void:
	f.eye(0.25)

func _compass() -> void:
	F.part(head, &"Divider", _hinge)
	rotor = F.part(head, &"SteelTape", _spool, Vector3(0, 0.413, -0.303))
	for s: int in [-1, 1]:
		legs.append(F.part(head, &"Needle", _needle, Vector3(0.102 * s, 0.413, 0)))
	wire = W.new()
	wire.build(m)

func _hinge(f: F) -> void:
	var p := Vector3(0, 0.413, 0)
	f.tube(p, 0.361, 0.556, F.GUN, Z, 16, 0.051)
	f.ring(p + Z * 0.285, 0.287, 0.073, 0.058, F.BRASS)
	f.tube(p + Z * 0.308, 0.235, 0.083, F.BLACK, Z, 12)
	f.tube(p + Z * 0.354, 0.149, 0.059, F.FIRE, Z, 8)
	f.tube(p + Z * 0.394, 0.081, 0.008, F.WHITE_HOT, Z, 6)
	f.box(p + Y * 0.313, Vector3(0.226, 0.368, 0.31), F.RED, 0.041)
	f.tube(p + Y * 0.608, 0.096, 0.366, F.GUN, Y, 9, 0.016)
	for i in range(4):
		f.tube(p + Y * (0.536 + i * 0.064), 0.131, 0.021, F.BRASS, Y, 10)
	f.box(p - Y * 0.412, Vector3(0.991, 0.087, 0.112), F.IRON, 0.026)
	for s: int in [-1, 1]:
		f.hose([p + X * s * 0.137, p + Vector3(s * 0.46, 0.111, 0.039), p + Vector3(s * 0.51, -0.189, 0.19),
				Vector3(s * 0.171, -0.114, 0.091)], 0.044, F.GUN)
		f.box(Vector3(s * 0.327, 0.018, -0.118), Vector3(0.128, 0.158, 0.272), F.BRONZE, 0.029)

func _spool(f: F) -> void:
	f.tube(Vector3.ZERO, 0.263, 0.275, F.BRONZE, Z, 18)
	f.ring(Z * 0.163, 0.319, 0.045, 0.055, F.IRON)
	f.ring(Z * 0.192, 0.255, 0.032, 0.025, F.HONEY)
	for i in range(6):
		var p := Z.rotated(Y, 0) * 0.214
		f.beam(p, p + X.rotated(Z, i * PI / 3) * 0.342, 0.049, 0.062, F.SLATE)
	f.tube(Z * 0.222, 0.087, 0.063, F.BRASS, Z, 6)

func _needle(f: F) -> void:
	f.beam(Vector3.ZERO, -Y * 0.655, 0.164, 0.272, F.BONE, 0.027)
	f.box(Y * -0.308 + Z * 0.15, Vector3(0.099, 0.459, 0.042), F.GUN)
	for i in range(5):
		f.box(Y * (-0.165 - 0.067 * i) + Z * 0.171, Vector3(0.069, 0.023, 0.012), F.HONEY)
	f.tube(-Y * 0.664, 0.14, 0.35, F.RED, Z, 8, 0.026)
	f.tube(-Y * 0.664 + Z * 0.178, 0.071, 0.07, F.BRASS, Z, 6)
	f.tube(-Y * 0.935, 0.039, 0.491, F.IRON, Y, 8, 0, 0.083)
	f.tube(-Y * 1.155, 0.107, 0.142, F.BRASS, Y, 8)
	f.tube(-Y * 1.273, 0.013, 0.166, F.GUN, Y, 6, 0, 0.059)

func _basket() -> void:
	F.part(head, &"Cradle", _cradle)
	rotor = F.part(head, &"Gyro", _impeller, Y * 0.679)
	for s: int in [-1, 1]:
		var shutter := F.part(head, &"CradleHatch", _lid, Vector3(0.579 * s, -0.332, -0.137))
		shutter.rotation.y = PI if s > 0 else 0.0
		parts.append(shutter)
	legs.append(F.part(head, &"StowawayOne", _parcel, -Y * 0.311))
	legs.append(F.part(head, &"StowawayTwo", _parcel, Y * 0.014))

func _cradle(f: F) -> void:
	f.tube(Y * 0.377, 0.568, 0.222, F.BONE, Y, 10, 0.031, 0.369)
	f.tube(Y * 0.171, 0.489, 0.233, F.DARK_RED, Y, 10)
	f.tube(Y * 0.473, 0.316, 0.188, F.GUN, Y, 10)
	f.tube(Vector3(0, -0.071, 0.235), 0.287, 0.835, F.BLACK, Y, 12)
	for size in [0.768, 0.923]:
		f.ring(Y * 0.686, size, 0.04, 0.147, F.GUN if size > 0.8 else F.BRASS, Y, 20)
	f.ring(Y * 0.624, 0.923, 0.052, 0.058, F.HONEY, Y, 20)
	for i in range(6):
		var d := X.rotated(Y, i * TAU / 6)
		f.beam(Y * 0.344 + d * 0.269, Y * 0.69 + d * 0.938, 0.097, 0.081, F.SLATE)
	f.ring(-Y * 0.542, 0.54, 0.076, 0.093, F.BRASS, Y, 12)
	for s: int in [-1, 1]:
		var e := X * s
		f.beam(e * 0.515 - Y * 0.532, e * 0.494 + Y * 0.361, 0.133, 0.169, F.GUN)
		f.ram(e * 0.652 + Y * 0.324, e * 0.791 - Y * 0.272, 0.099, F.RED)
		f.beam(e * 0.477 + Y * 0.357, e * 0.78 + Y * 0.274, 0.158, 0.151, F.GUN)
		f.box(e * 0.545 + Z * 0.259 - Y * 0.18, Vector3(0.136, 0.592, 0.145), F.BRASS, 0.023)
		f.hose([e * 0.481 + Y * 0.239, e * 0.91 + Y * 0.152, e * 0.949 - Y * 0.27, e * 0.678 - Y * 0.65],
				0.039, F.COAL)
	f.box(Vector3(0, 0.012, -0.398), Vector3(0.652, 0.391, 0.221), F.GUN, 0.057)
	f.box(Vector3(0, 0.028, -0.514), Vector3(0.476, 0.108, 0.045), F.HONEY)

func _impeller(f: F) -> void:
	f.tube(Vector3.ZERO, 0.207, 0.272, F.BRASS, Y, 10, 0.043)
	for i in range(7):
		var angle := i * TAU / 7.0
		f.box(X.rotated(Y, angle) * 0.491, Vector3(0.741, 0.041, 0.198), F.IRON, 0.027, Vector3(0.21, angle, 0))

func _lid(f: F) -> void:
	f.box(Vector3(0.268, 0, 0), Vector3(0.569, 0.451, 0.091), F.RED, 0.043)
	for i in range(3):
		f.box(Vector3(0.13 + 0.147 * i, 0, 0), Vector3(0.055, 0.406, 0.105), F.BONE, 0, Z * 0.311)
	f.tube(X * 0.047, 0.091, 0.587, F.GUN, Y, 6)

func _parcel(f: F) -> void:
	f.box(Vector3.ZERO, Vector3(0.698, 0.266, 0.688), F.SLATE, 0.046)
	f.tube(Z * 0.354, 0.116, 0.087, F.FIRE, Z, 8)
	f.tube(Z * 0.414, 0.055, 0.076, F.WHITE_HOT, Z, 8)

func _treads() -> void:
	F.part(carriage, &"TrackBed", _undercarriage)
	for s: int in [-1, 1]:
		legs.append(F.part(carriage, &"Tread", _tread, Vector3(0.538 * s, 0.337, 0)))

func _undercarriage(f: F) -> void:
	f.box(Y * 0.51, Vector3(1.073, 0.438, 1.019), F.SLATE, 0.072)
	f.tube(Y * 0.731, 0.649, 0.213, F.GUN, Y, 12, 0.039)
	f.ring(Y * 0.824, 0.578, 0.081, 0.066, F.RED, Y, 12)
	f.box(Vector3(0, 0.456, -0.531), Vector3(0.811, 0.278, 0.09), F.BLACK)
	for i in range(6):
		f.box(Vector3((i - 2.5) * 0.118, 0.461, -0.586), Vector3(0.053, 0.191, 0.047), F.IRON)

func _tread(f: F) -> void:
	for i in range(3):
		var at := Z * (i - 1) * 0.467
		f.tube(at, 0.336 if i != 1 else 0.29, 0.436, F.COAL, X, 12, 0.038)
		f.tube(at, 0.231, 0.48, F.BRONZE, X, 10, 0.021)
		f.tube(at, 0.126, 0.509, F.GUN, X, 8)
	for s: int in [-1, 1]:
		f.box(Y * s * 0.256, Vector3(0.428, 0.157, 1.031), F.COAL)
		f.box(Y * 0.298, Vector3(0.553, 0.157, 1.493), F.DARK_RED, 0.043)
		for i in range(5):
			var a := PI * (i - 2) * 0.201
			f.box(Vector3(0, -sin(a) * 0.295, s * (0.508 + 0.296 * cos(a))),
					Vector3(0.514, 0.101, 0.084), F.SLATE, 0, X * a * s)

func _magnet() -> void:
	_treads()
	F.part(head, &"SalvageCrane", _winch)
	for s: int in [-1, 1]:
		var jaw := F.part(head, &"Prong", _pole, Vector3(s * 0.682, 0.602, -0.018))
		parts.append(jaw)
	rotor = F.part(head, &"Flywheel", _spool, Vector3(0, 0.123, -0.729))
	arc = A.pivot(m, "Attraction")
	arc.top_level = true
	var b := A.new(arc)
	var length := m.trigger
	var angle := deg_to_rad(m.rules.magnet_angle)
	for i in range(20):
		var r := Z.rotated(Y, angle * (i / 20.0 - 0.5))
		var l := Z.rotated(Y, angle * ((i + 1) / 20.0 - 0.5))
		for dist in [m.rules.magnet_strike, length]:
			b.rod(r * dist, l * dist, 0.043, A.GOLD, true)
		if i % 4 == 1:
			for k in range(4):
				var point := r * (4.162 + k * 2.141)
				for s: int in [-1, 1]:
					b.rod(point, point + r.rotated(Y, 0.739 * s) * 0.556, 0.036, A.GOLD, true)
	for s: int in [-1, 1]:
		b.rod(Vector3.ZERO, Z.rotated(Y, angle * 0.5 * s) * length, 0.037, A.GOLD, true)
	b.finish()

func _winch(f: F) -> void:
	f.box(Y * 0.139, Vector3(1.391, 1.194, 1.029), F.GUN, 0.191, Vector3.ZERO, 0.053)
	f.box(Y * 0.606, Vector3(1.809, 0.487, 0.77), F.BRASS, 0.118)
	f.box(Vector3(0, 0.851, 0.216), Vector3(1.096, 0.257, 0.663), F.RED, 0.062)
	f.box(Vector3(0, 0.897, -0.147), Vector3(0.728, 0.082, 0.115), F.BLACK)
	f.box(Vector3(0, 0.9, -0.215), Vector3(0.526, 0.048, 0.131), F.FIRE)
	f.tube(Vector3(0, 0.113, -0.613), 0.49, 0.39, F.RED, Z, 14, 0.044)
	f.ring(Vector3(0, 0.118, -0.83), 0.437, 0.074, 0.08, F.GUN)
	for s: int in [-1, 1]:
		var side := X * s
		f.tube(side * 0.59 + Y * 0.66, 0.316, 0.88, F.SLATE, Z, 10, 0.027)
		f.tube(side * 0.59 + Y * 0.66 + Z * 0.481, 0.167, 0.151, F.IRON, Z, 8)
		f.ram(side * 0.44 - Y * 0.311, side * 0.91 + Y * 0.542, 0.109, F.RED)
		f.hose([side * 0.482, side * 1.062 - Y * 0.181, side * 1.093 + Y * 0.271,
				side * 0.596 + Y * 0.511], 0.094, F.BLACK)
		f.hose([side * 0.362 + Y * 0.626, side * 0.635 + Y * 1.262,
				side * 0.935 + Y * 1.231, side * 0.914 + Y * 0.613], 0.059, F.COAL)
	f.rivets(Vector3(0, 0.594, -0.429), X * 0.719, 4, 0.049)

func _pole(f: F) -> void:
	f.beam(Vector3.ZERO, Vector3(0, -0.186, -0.979), 0.371, 0.451, F.DARK_RED, 0.042)
	f.box(Vector3(0, -0.631, -1.018), Vector3(0.484, 1.22, 0.459), F.RED, 0.073)
	f.box(Vector3(0, -0.954, -1.031), Vector3(0.506, 0.174, 0.551), F.BONE)
	f.box(Vector3(0, -1.202, -1.088), Vector3(0.572, 0.337, 0.651), F.IRON, 0.056)
	f.box(Vector3(0, -1.222, -1.412), Vector3(0.444, 0.149, 0.091), F.HONEY, 0.034)
	for i in range(5):
		f.box(Vector3(0, -0.572 + 0.117 * i, -1.247), Vector3(0.346, 0.055, 0.087), F.GUN, 0.019)

func _organ() -> void:
	_treads()
	F.part(head, &"Choir", _organ_body)
	for i in range(m.rules.organ_angles.size()):
		var flute := F.part(head, &"Flue", _flue, Vector3((i - 2) * 0.388, 0.343, -0.222))
		flute.rotation.y = deg_to_rad(-m.rules.organ_angles[i])
		parts.append(flute)
	arc = A.pivot(m, "Score")
	arc.top_level = true
	var b := A.new(arc)
	b.box(Z * 0.5, Vector3(0.028, 0.028, 1), A.RED, true)
	for i in range(13):
		b.box(Z * (i + 0.5) / 13.0, Vector3(0.14, 0.055, 0.031), A.ORANGE, true)
	b.finish()

func _organ_body(f: F) -> void:
	f.box(-Y * 0.128, Vector3(1.703, 1.314, 1.098), F.GUN, 0.22, Vector3.ZERO, 0.055)
	f.box(Y * 0.391, Vector3(2.097, 0.322, 1.142), F.BRASS, 0.114)
	f.box(Y * 0.536, Vector3(1.971, 0.131, 1.156), F.BLACK, 0.037)
	f.box(Vector3(0, -0.48, -0.523), Vector3(1.658, 0.568, 0.304), F.DARK_RED, 0.071)
	for i in range(11):
		var p := X * (i - 5) * 0.138 - Y * 0.531 + Z * 0.684
		f.box(p, Vector3(0.109, 0.311, 0.082), F.BONE, 0.012)
		if i % 4 != 0:
			f.box(p + Vector3(0.071, 0.097, -0.056), Vector3(0.063, 0.15, 0.084), F.COAL)
	for s: int in [-1, 1]:
		var at := X * 0.861 * s - Y * 0.148
		f.tube(at, 0.37, 1.024, F.RED, Z, 10, 0.063)
		f.tube(at + Z * 0.513, 0.308, 0.19, F.BRASS, Z, 10, 0.037)
		f.tube(at + Z * 0.587, 0.254, 0.072, F.GUN, Z, 10)
		f.hose([at + Y * 0.316, at + X * s * 0.567 + Y * 0.446,
				at + X * s * 0.532 - Y * 0.096, at - Y * 0.263], 0.096, F.BRONZE, 8)
	f.tube(Vector3(0, 0.32, -0.7), 0.56, 0.387, F.GUN, Z, 12, 0.031)
	f.ring(Vector3(0, 0.336, -0.879), 0.441, 0.087, 0.145, F.BRASS, Z, 12, 0.91)
	f.tube(Vector3(0, 0.343, -0.919), 0.316, 0.122, F.BLACK, Z, 12)
	f.ring(Vector3(0, 0.343, -0.991), 0.197, 0.056, 0.065, F.FIRE)

func _flue(f: F) -> void:
	f.tube(Y * 0.691, 0.157, 1.46, F.BRASS, Y, 10, 0.032)
	for h in [0.47, 1.24]:
		f.tube(Y * h, 0.179, 0.083, F.IRON, Y, 10)
	var bell := Y * 1.394
	f.tube(bell, 0.161, 0.36, F.SLATE, Z, 10)
	f.tube(bell + Z * 0.211, 0.126, 0.292, F.BRONZE, Z, 10, 0.015, 0.19)
	f.tube(bell + Z * 0.369, 0.188, 0.065, F.GUN, Z, 10)
	f.ring(bell + Z * 0.398, 0.155, 0.043, 0.044, F.BONE, Z, 10)
	f.tube(bell + Z * 0.412, 0.086, 0.029, F.EMBER, Z, 8)

func sync(tick: int, wind: float) -> void:
	var build_up := clampf(wind, 0, 1)
	var stunned := m.state == Runner.State.STUN
	var speed := m.velocity.slide(Y).length()
	_phase += minf(0.399, speed * 0.052)
	_travel = lerpf(_travel, 1.0 if stunned else 0.0, 0.19)
	if flash:
		flash.visible = m.eye.collision_layer != 0
	match m.kind:
		Runner.Kind.COMPASS:
			wire.sync(tick)
			rotor.rotation.z = tick * (0.122 if build_up > 0 else 0.034)
			head.position.y = origin.y + 0.058 * absf(sin(_phase)) - _travel * 0.384
			for i in range(2):
				legs[i].rotation.z = (2 * i - 1) * (0.29 + build_up * 0.27 + 0.472 * _travel)
				legs[i].rotation.x = (1 - 2 * i) * sin(_phase) * clampf(speed * 0.048, 0.0, 0.438)
		Runner.Kind.NEST:
			rotor.rotation.y = tick * 0.294
			head.position.y = origin.y + 0.101 * sin(tick * 0.078)
			head.rotation.z = sin(tick * 0.064) * 0.069 - 0.49 * _travel
			for i in range(2):
				var sign_ := 2 * i - 1
				parts[i].rotation.y = (PI if i == 1 else 0.0) - sign_ * build_up * 1.56
				legs[i].visible = m.charges > i
		Runner.Kind.COLLECTOR:
			var traction := 1.0 - clampf(float(m.until - tick) / m.rules.magnet_pull, 0, 1) if m.pulling else 0.0
			carriage.rotation.x = -1.331 * _travel
			carriage.position.y = _travel * 0.823
			rotor.rotation.z = tick * (0.18 if m.pulling else 0.016)
			arc.visible = build_up > 0 or m.pulling
			if arc.visible:
				arc.position = m.global_position + Y * 0.076
				arc.basis = m.facing.global_basis
			for i in range(2):
				parts[i].rotation.z = (2 * i - 1) * (0.058 + build_up * 0.374 - traction * 0.291)
				parts[i].position.z = -0.018 - (0.406 * traction + build_up * 0.205)
		Runner.Kind.ORGAN:
			for i in range(parts.size()):
				var lift := 0.183 * build_up if m.state != Runner.State.SALVO else 0.071
				parts[i].position.y = 0.239 - 0.137 * absf(i - 2) + lift + sin(i + tick * 0.093) * 0.022
			arc.visible = m.state == Runner.State.SALVO
			if arc.visible:
				arc.position = m.eye.global_position
				arc.basis = Basis(Quaternion(Z, arc.position.direction_to(m.target_point))) * Basis.from_scale(
						Vector3(1, 1, maxf(0.1, arc.position.distance_to(m.target_point))))
			head.rotation.x = 0.358 * _travel
