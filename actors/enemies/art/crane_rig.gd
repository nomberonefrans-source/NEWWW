extends RefCounted
## A remote, twin-boom rescue spider. Each tool socket is the actual damage
## area. Two visual links and a mirrored hydraulic ram follow each moving wrist.
const F := preload("res://actors/enemies/art/forge.gd")
const A := preload("res://levels/assembly.gd")
const Saw := preload("res://actors/enemies/art/wire_art.gd")
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.FORWARD
const INK := Color("102733")
const LIVERY := Color("ed722e")
const SALT := Color("bbb092")
var machine: RescueCrane
var rotor: MeshInstance3D
var shield: MeshInstance3D
var target: MeshInstance3D
var elbows: Array[Node3D] = []
var booms: Array[Node3D] = []
var pushes: Array[Node3D] = []
var uprights: Array[Node3D] = []
var fingers: Array[Node3D] = []
var pin: Node3D
var mark: Node3D
var cab: Node3D
var surge: Node3D
var saw := Saw.new()
var _last := -1

func build(enemy: RescueCrane) -> void:
	machine = enemy
	var body := enemy.facing
	F.part(body, &"CraneHull", _hull)
	F.part(body, &"SpiderLegs", _legs)
	shield = F.part(body, &"CraneIris", _grill, Vector3(0, 2.84, -2.06))
	rotor = F.part(body, &"CraneCoil", _spool, Vector3(0, 5.821, 0.42))
	target = F.part(enemy.eye, &"CraneMotor", _motor)
	for i in range(2):
		elbows.append(F.part(body, &"Elbow", _shaft))
		booms.append(F.part(body, &"Reach", _boom))
		pushes.append(F.part(body, &"Piston", _ram))
		uprights.append(F.part(body, &"Reach", _boom))
		var wrist := enemy.hands[i]
		F.part(wrist, &"Clamp", _clamp)
		for j in range(3):
			var angle := TAU * j / 3
			var joint := A.pivot(wrist, "Claw", Y.rotated(Z, angle) * 0.919)
			joint.rotation.z = -angle
			fingers.append(F.part(joint, &"Thumb", _thumb))
	saw.build(enemy)
	_ground()

func _legs(f: F) -> void:
	for s: int in [-1, 1]:
		for j: int in [-1, 1]:
			var hip := Vector3(s * 1.931, 1.891, j * 1.183)
			var knee := Vector3(s * 3.859, 3.322, j * 3.792)
			var foot := Vector3(s * 5.137, -0.217, j * 4.348)
			f.tube(hip, 0.647, 1.43, F.GUN, X, 10, 0.074)
			f.beam(hip, knee, 0.88, 1.21, INK, 0.144)
			f.ram(hip + Y * 0.571, knee + Y * 0.692, 0.219, LIVERY)
			f.tube(knee, 0.859, 1.441, F.SLATE, X, 12, 0.121)
			f.tube(knee + X * s * 0.737, 0.609, 0.152, F.BRASS, X, 10)
			f.tube(knee + X * s * 0.893, 0.357, 0.231, F.BLACK, X, 8)
			f.beam(knee, foot, 0.686, 0.838, LIVERY, 0.094)
			f.beam(knee.lerp(foot, 0.279), knee.lerp(foot, 0.519), 0.711, 0.904, F.BONE, 0.099)
			f.ram(knee - X * s * 0.496, foot - X * s * 0.167, 0.241, F.COAL)
			f.tube(foot, 0.788, 0.499, F.GUN, Y, 8, 0.096, 0.51)
			f.tube(foot - Y * 0.143, 0.836, 0.144, F.BLACK, Y, 8)
			f.rod(foot + Y * 0.196, knee, 0.147, F.IRON)
			f.hose([hip, knee - X * s * 0.461 - Y * 0.778,
					foot - X * s * 0.179 + Y * 0.612], 0.131, F.BLACK)
		var cap := Vector3(2.795 * s, 5.381, 0.47)
		f.box(cap, Vector3(1.587, 0.694, 3.671), LIVERY, 0.196)
		f.tube(cap + Y * 0.543 - Z, 0.603, 1.018, F.GUN, Y, 12, 0.067)
		f.tube(cap + Y * 1.118 - Z, 0.434, 0.346, F.FIRE, Y, 10)
		for i in range(5):
			f.box(cap + Vector3(s * 0.697, 0.408, i * 0.624 - 1.327), Vector3(0.112, 0.843, 0.107), F.BRASS)
		f.box(cap + Vector3(s * 0.697, 0.859, -0.071), Vector3(0.116, 0.12, 2.772), F.BRASS)

func _hull(f: F) -> void:
	f.box(Y * 2.727, Vector3(6.267, 3.877, 4.18), INK, 0.696, Vector3.ZERO, 0.121)
	f.box(Y * 1.286, Vector3(5.461, 1.306, 3.037), F.COAL, 0.347)
	f.box(Y * 4.941, Vector3(4.986, 1.787, 2.398), LIVERY, 0.294, Vector3.ZERO, 0.097)
	f.box(Vector3(0, 5.02, -1.174), Vector3(4.734, 1.129, 0.412), F.BLACK, 0.163)
	for s: int in [-1, 1]:
		var corner := Vector3(s * 2.571, 3.084, -1.976)
		f.box(corner, Vector3(1.218, 3.231, 0.989), LIVERY, 0.258, Vector3.ZERO, 0.076)
		f.box(corner + Z * 0.514, Vector3(0.941, 1.03, 0.243), F.GUN, 0.077)
		for i in range(4):
			f.box(corner + Z * 0.629 + Y * (0.354 - i * 0.229), Vector3(0.676, 0.094, 0.088), F.HONEY)
		f.box(corner - Y * 1.003, Vector3(1.249, 0.486, 1.075), F.BONE)
		var chest := Vector3(s * 1.081, 5.197, -1.39)
		f.box(chest, Vector3(1.819, 0.593, 0.116), F.DARK_RED, 0.076)
		for k in range(3):
			f.box(chest + Vector3((k-1) * 0.448, 0, -0.097), Vector3(0.173, 0.472, 0.193),
					F.FIRE, 0.024, Z * 0.329)
		# Twin operator badges. Iva's socket is conspicuously empty.
		var tag := Vector3(s * 0.695, 0.844, -2.136)
		f.box(tag, Vector3(0.926, 1.181, 0.437), F.BRASS, 0.128)
		f.box(tag + Z * 0.223, Vector3(0.688, 1.009, 0.134), F.BLACK, 0.147)
		if s > 0:
			f.box(tag + Z * 0.318, Vector3(0.58, 0.934, 0.119), F.BONE, 0.164)
			f.tube(tag + Y * 0.282 + Z * 0.387, 0.094, 0.03, F.BLACK, Z, 7)
			f.rivets(tag + Vector3(-0.156, -0.23, -0.382), X * 0.313, 3, 0.055, Z, F.RED)
		f.tube(Vector3(2.916 * s, 4.21, -0.914), 1.044, 1.588, F.GUN, X, 12, 0.091)
		f.hose([Vector3(1.177 * s, 4.58, 0.621), Vector3(s * 2.046, 7.021, 1.661),
				Vector3(s * 3.171, 7.011, 1.573), Vector3(3.637 * s, 4.43, -0.447)], 0.241, F.BLACK)
	f.ring(Vector3(0, 2.84, -2.169), 1.611, 0.327, 0.627, F.SLATE)
	f.ring(Vector3(0, 2.84, -2.469), 1.464, 0.116, 0.141, F.BRASS)

func _grill(f: F) -> void:
	f.tube(Vector3.ZERO, 1.436, 0.489, F.BLACK, Z, 20)
	for i in range(9):
		var height := (i - 4) * 0.275
		f.box(Vector3(0, height, -0.268), Vector3(2.0 * sqrt(1.78 - height * height), 0.146, 0.224),
				F.IRON if i % 3 else F.BRASS, 0.047, X * -0.279)

func _motor(f: F) -> void:
	f.tube(Vector3.ZERO, 1.09, 0.719, F.BRONZE, Z, 16, 0.076)
	f.ring(Z * 0.36, 0.911, 0.152, 0.109, F.HONEY)
	f.eye(0.875)
	for i in range(12):
		f.tube(Y.rotated(Z, i * PI / 6) * 1.212, 0.082, 0.716, F.WHITE_HOT, Z, 6)

func _spool(f: F) -> void:
	f.tube(Vector3.ZERO, 1.283, 3.937, F.GUN, X, 16, 0.087)
	for i in range(15):
		f.ring(X * (i - 7) * 0.242, 1.212, 0.112, 0.218, F.BRONZE if i % 3 else F.IRON, X, 16)
	for s: int in [-1, 1]:
		var at := X * s * 1.874
		f.tube(at, 1.616, 0.261, F.RED, X, 16, 0.041)
		f.ring(at + X * s * 0.154, 1.306, 0.167, 0.097, F.BRASS, X, 14)

func _clamp(f: F) -> void:
	f.tube(Vector3.ZERO, 1.171, 1.21, F.BRASS, Z, 12, 0.117, 1.004)
	f.tube(Z * 0.568, 0.996, 0.391, F.COAL, Z, 12, 0.067)
	f.ring(Z * 0.769, 0.848, 0.131, 0.118, F.HONEY)
	f.tube(Z * 0.79, 0.703, 0.127, F.RED, Z, 10)
	f.ring(Z * 0.89, 0.456, 0.073, 0.132, F.BONE)
	f.tube(Z * 0.86, 0.347, 0.169, F.BLACK, Z, 8)
	f.tube(Z * 0.997, 0.171, 0.092, F.WHITE_HOT, Z, 8)

func _thumb(f: F) -> void:
	f.box(Vector3(0, 0.199, -0.658), Vector3(0.442, 0.629, 1.818), F.GUN, 0.077, X * 0.318)
	f.beam(Vector3(0, 0.42, -1.466), Vector3(0, -0.308, -2.181), 0.406, 0.361, LIVERY, 0.047)
	f.beam(Vector3(0, -0.327, -2.122), Vector3(0, -0.646, -2.168), 0.361, 0.387, F.IRON, 0.071)
	f.tube(Y * 0.134, 0.431, 0.686, F.RED, X, 10, 0.044)

func _shaft(f: F) -> void:
	f.tube(Vector3.ZERO, 0.844, 1.474, F.GUN, Z, 12, 0.088)
	f.tube(Z * 0.757, 0.548, 0.326, F.IRON, Z, 12)
	f.tube(Z * 0.963, 0.362, 0.132, F.RED, Z, 6)
	f.ring(Z * 1.021, 0.341, 0.056, 0.12, F.HONEY)

func _boom(f: F) -> void:
	f.box(Z * 0.5, Vector3(0.646, 0.798, 1.0), INK, 0.113)
	for i in [-1, 1]:
		f.box(Y * 0.44 * i + Z * 0.434, Vector3(0.92, 0.182, 0.731), LIVERY)
	for i in range(6):
		f.box(Vector3(0, 0, -0.13 - 0.116 * i), Vector3(0.69, 0.557, 0.068), F.IRON, 0.037)

func _ram(f: F) -> void:
	f.ram(Vector3.ZERO, Z, 0.197, F.RED)

func _extend(node: Node3D, a: Vector3, b: Vector3) -> void:
	node.position = a
	if a.distance_squared_to(b) > 0.001:
		node.basis = Basis(Quaternion(Z, a.direction_to(b))) * Basis.from_scale(Vector3(1, 1, a.distance_to(b)))

func _ground() -> void:
	var r := machine.rules
	pin = A.pivot(machine, "Grab")
	pin.top_level = true
	var b := A.new(pin)
	var width := r.crane_grab_width
	var dist := r.crane_grab_length
	for side: int in [-1, 1]:
		b.box(Vector3(width * side * 0.5, 0, -dist * 0.5), Vector3(0.117, 0.057, dist), A.RED, true)
		for j in range(12):
			var at := Vector3(side * width * 0.231, 0, -dist * (j + 0.5) / 12)
			b.box(at, Vector3(width * 0.539, 0.049, 0.131), A.RED, true, Y * side * 0.476)
	b.finish()
	mark = A.pivot(machine, "Landing")
	mark.top_level = true
	b = A.new(mark)
	for i in range(40):
		var angle := i * TAU / 40
		var point := X.rotated(Y, angle) * r.crane_cabin_radius
		b.box(point, Vector3(0.182, 0.109, 0.852), A.RED, true, Y * angle)
		if i % 2:
			b.rod(point, point * 0.821, 0.063, A.ORANGE, true)
	for s: int in [-1, 1]:
		b.box(Vector3.ZERO, Vector3(4.163, 0.099, 0.237), A.RED, true, Y * s * 0.785)
	b.finish()
	cab = A.pivot(machine, "FallingCab")
	cab.top_level = true
	b = A.new(cab)
	b.box(Y * 2.81, Vector3(3.689, 0.432, 3.842), LIVERY)
	b.box(Y * 0.273, Vector3(3.762, 0.507, 3.825), A.DARK)
	for s: int in [-1, 1]:
		for j: int in [-1, 1]:
			var point := X * s * 1.737 + Z * j * 1.794
			b.rod(point, point + Y * 3, 0.174, LIVERY)
			b.rod(point + Y * 3, Y * 26, 0.051, INK)
			b.box(point + Y * 0.55, Vector3(0.351, 0.194, 0.352), A.RED, true)
		b.box(Y * 0.698 + X * s * 1.735, Vector3(0.195, 0.691, 3.746), LIVERY)
		b.box(Y * 0.698 + Z * s * 1.735, Vector3(3.765, 0.683, 0.202), LIVERY)
	b.finish()
	surge = A.pivot(machine, "Pulse")
	surge.top_level = true
	b = A.new(surge)
	for i in range(64):
		var angle := i * TAU / 64
		var point := Z.rotated(Y, angle)
		b.box(point + Y * r.crane_wave_height * 0.5, Vector3(0.09, r.crane_wave_height, 0.004),
				A.RED, true, Y * angle)
	b.finish()

func sync(tick: int, wind: float) -> void:
	var warn := machine.state == Runner.State.WINDUP
	var live := machine.hp > 0
	var active := machine.exposed_until > tick
	shield.position.y = move_toward(shield.position.y, 0.721 if active else 2.84, 0.276)
	target.rotation.y = 0 if active else PI
	target.rotation.z = tick * 0.039
	rotor.rotation.x += 0.023 if not machine.caught else 0.197
	for i in range(2):
		var s := -1 if i == 0 else 1
		var wrist := machine.hands[i].position
		var shoulder := Vector3(3.051 * s, 4.21, -0.914)
		var elbow := shoulder.lerp(wrist, 0.46) + Vector3(2.123 * s, 2.18, 0.288)
		elbow.y += cos(tick * 0.034 + i) * 0.167
		elbows[i].position = elbow
		_extend(booms[i], elbow, wrist)
		_extend(uprights[i], shoulder, elbow)
		_extend(pushes[i], shoulder - Y * 0.683, elbow - Y * 0.41)
		var grasp := (1.0 - wind) * 0.34 if warn and machine.move == RescueCrane.Move.HOLD else 0.294
		if machine.caught and machine.selection == i:
			grasp = -0.441
		for j in range(3):
			var claw := fingers[i * 3 + j]
			claw.rotation.x = lerpf(claw.rotation.x, grasp, 0.296)
	pin.visible = live and warn and machine.move == RescueCrane.Move.HOLD
	if pin.visible:
		pin.position = machine.clamp_origin
		pin.position.y = 0.075
		pin.basis = Basis(Quaternion(Z, machine.course))
	mark.visible = live and warn and machine.move == RescueCrane.Move.CAB
	if mark.visible:
		mark.position = machine.target_point + Y * 0.076
	var age := tick - machine.last_drop if machine.last_drop >= 0 else 100
	cab.visible = mark.visible or age < 17
	if cab.visible:
		if mark.visible:
			cab.position = machine.target_point + Y * (15.3 - 15.3 * pow(maxf(wind, 0), 4))
		else:
			cab.position = machine.ground + Y * age * age * 0.046
	surge.visible = machine.wave > 0
	if surge.visible:
		surge.position = machine.ground
		surge.scale = Vector3(machine.wave, 1, machine.wave)
	saw.sync(tick)
	if machine.launched_at != _last:
		_last = machine.launched_at
		for node in [pin, mark, cab]:
			node.reset_physics_interpolation()

func kneel() -> void:
	# No collision or damage zones survive. Keep the silhouette long enough
	# to see the hands touch down, then stow the gantry below the exit.
	for marker: Node3D in [pin, mark, cab, surge]:
		marker.visible = false
	saw.sync(0)
	machine.visible = true
	var fold := machine.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	fold.set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	fold.tween_property(machine.facing, "position:y", -1.25, 0.56)
	fold.tween_property(machine.facing, "rotation:x", -0.14, 0.7)
	for i in range(2):
		fold.tween_property(machine.hands[i], "position", machine.nesting[i], 0.51)
		for j in range(3):
			fold.tween_property(fingers[i * 3 + j], "rotation:x", 0.74, 0.61)
	fold.chain().tween_property(machine.facing, "position:y", -9.0, 1.34).set_trans(Tween.TRANS_SINE).set_delay(0.37)
	fold.chain().tween_callback(machine.hide)
