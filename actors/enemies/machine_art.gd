class_name MachineArt
extends RefCounted
## One independent rig per life, attached to the moving hull.
const A := preload("res://levels/assembly.gd")
const SHELL := Color("aa3429")
const BRASS := Color("ca8a46")
const FORGE := Color("471e23")
var machine: Runner
var special: SpecialArt
var blades: Array[Node3D] = []
var brackets: Node3D
var eye_cover: Node3D
var rotor: Node3D
var pupil: Node3D
var lens: Node3D
var brine: Node3D
var spike: Node3D
var plates: Node3D
var alarm: Node3D
var parts := {}
var _pulse := -1

func build(enemy: Runner) -> void:
	machine = enemy
	var b := A.new(machine.facing)
	match machine.kind:
		Runner.Kind.SKATE: _runner()
		Runner.Kind.SIGNAL: _signal(b)
		Runner.Kind.GULL: _wing(b)
		Runner.Kind.SHIELD: _shield(b)
		Runner.Kind.GAUGE: _gauge(b)
		Runner.Kind.ROLLER: _roller(b)
		Runner.Kind.SCALE: _scales(b, machine)
		_:
			if machine is Specialist:
				special = SpecialArt.new()
				special.build(machine, b)
	b.finish()
	_status()
	machine.reset_physics_interpolation()

func _status() -> void:
	brine = A.pivot(machine, "Wet", Vector3.UP * machine.height * 0.55)
	var b := A.new(brine)
	for i in range(7):
		var at := Vector3(machine.hurt_radius + 0.09, i % 3 * 0.29, 0).rotated(Vector3.UP, i * 1.73)
		b.rod(at, at - Vector3.UP * 0.36, 0.029, A.TEAL, true)
	b.finish()
	spike = A.pivot(machine.facing, "Pin", Vector3.UP * machine.height * 0.66)
	b = A.new(spike)
	b.box(Vector3.ZERO, Vector3(0.091, 0.087, 1.98), A.COPPER)
	b.box(Vector3.FORWARD * 0.97, Vector3(0.19, 0.19, 0.123), A.GOLD, true)
	b.finish()
	if machine.kind != Runner.Kind.SKATE:
		alarm = A.pivot(machine.facing, "Warning", Vector3(0, machine.height + 0.43, 0))
		b = A.new(alarm)
		if machine.kind in [Runner.Kind.SIGNAL, Runner.Kind.SEAM]:
			b.arc(Vector3.ZERO, 0.32, 0.082, 0.081, A.WARM, true, 0.43, 16)
		elif machine.parryable:
			for sign_: int in [-1, 1]:
				b.box(Vector3(sign_ * 0.4, 0, 0), Vector3(0.07, 0.58, 0.05), A.GOLD, true)
				for side: int in [-1, 1]:
					b.box(Vector3(sign_ * 0.31, side * 0.27, 0), Vector3(0.25, 0.074, 0.05), A.GOLD, true)
		else:
			for side: int in [-1, 1]:
				b.box(Vector3.ZERO, Vector3(0.93, 0.145, 0.13), A.RED, true, Vector3(0, 0, side * 0.785))
		b.finish()

func _iris(b: Assembly, at: Vector3, radius: float, axis := Vector3.FORWARD) -> void:
	b.cylinder(at, radius, 0.18, A.DARK, axis)
	b.cylinder(at + axis * 0.1, radius * 0.78, 0.061, A.GOLD, axis, true)
	b.cylinder(at + axis * 0.142, radius * 0.31, 0.056, FORGE, axis)

func _tripod(b: Assembly, start: float) -> void:
	for i in range(3):
		var leg := Vector3(0, 0, -0.72).rotated(Vector3.UP, (0.5 + i) * TAU / 3.0)
		var joint := leg * 0.67 + Vector3.UP * start * 0.66
		b.rod(Vector3.UP * start, joint, 0.124, A.STEEL_2)
		b.cylinder(joint, 0.147, 0.198, A.RED, Vector3.UP.cross(leg))
		b.rod(joint, leg, 0.094, A.DARK)
		b.box(leg + Vector3.UP * 0.069, Vector3(0.22, 0.138, 0.31), A.COPPER)
	b.cylinder(Vector3.UP * start, 0.304, 0.18, A.INK)
	b.cylinder(Vector3.UP * (start + 0.05), 0.333, 0.046, A.ORANGE, Vector3.UP, true)

func _signal(b: Assembly) -> void:
	_tripod(b, 0.74)
	b.cylinder(Vector3.UP * 1.25, 0.502, 0.888, SHELL, Vector3.FORWARD)
	for z in [-0.3, 0.0, 0.3]:
		b.cylinder(Vector3(0, 1.25, z), 0.526, 0.054, A.COPPER, Vector3.FORWARD)
	b.cylinder(Vector3(0, 1.23, -0.425), 0.47, 0.12, A.INK, Vector3.FORWARD)
	_iris(b, machine.eye.position, 0.28)
	lens = A.pivot(machine.facing, "Beacon", Vector3(0, 1.23, -0.637))
	var glass := A.new(lens)
	glass.cylinder(Vector3.ZERO, 0.45, 0.096, A.DARK, Vector3.FORWARD)
	glass.arc(Vector3.FORWARD * 0.065, 0.327, 0.083, 0.027, A.WARM, true, 0.47, 20)
	glass.cylinder(Vector3.FORWARD * 0.068, 0.112, 0.064, A.ORANGE, Vector3.FORWARD, true)
	glass.finish()
	rotor = A.pivot(machine.facing, "Shutter", Vector3(0, 1.23, -0.52))
	var turns := A.new(rotor)
	for i in range(3):
		var a := i * TAU / 3
		var at := Vector3(0, 0.562, 0).rotated(Vector3.FORWARD, a)
		turns.box(at, Vector3(0.38, 0.17, 0.34), A.RED, false, Vector3(0, 0, -a))
		turns.box(at * 1.126, Vector3(0.275, 0.073, 0.355), A.WARM, true, Vector3(0, 0, -a))
	turns.finish()

func _wing(b: Assembly) -> void:
	var hub := Vector3.UP * 1.15
	b.ball(hub, Vector3(0.86, 0.86, 0.94), A.DARK)
	b.cylinder(hub, 0.42, 0.28, A.RED, Vector3.FORWARD)
	_iris(b, Vector3(0, 1.16, -0.325), 0.263)
	b.rod(hub, Vector3(0, 0.35, 0.55), 0.165, A.COPPER)
	b.box(Vector3(0, 0.27, 0.46), Vector3(0.21, 0.45, 0.41), SHELL)
	rotor = A.pivot(machine.facing, "Airfoil", hub)
	var wing := A.new(rotor)
	wing.rod(Vector3(-0.66, 0, 0), Vector3(1.46, 0.65, 0.26), 0.092, A.INK)
	for i in range(6):
		var at := Vector3(i * 0.259 + 0.32, 0.13 + 0.14 * i, 0.12 + 0.07 * i)
		wing.box(at, Vector3(0.338, 0.24, 1.47 - 0.152 * i), A.RED if i != 4 else A.BONE, false, Vector3(-0.29, -0.09, 0.46))
		wing.box(at + Vector3(0, 0.033, -0.67 + i * 0.075), Vector3(0.28, 0.074, 0.124), A.WARM, true, Vector3(-0.29, -0.09, 0.46))
	wing.cylinder(Vector3(-0.64, 0, 0), 0.209, 0.446, SHELL, Vector3.FORWARD)
	wing.finish()

func _shield(b: Assembly) -> void:
	b.box(Vector3(0, 0.38, 0), Vector3(0.87, 0.49, 0.67), A.INK)
	b.cylinder(Vector3(0, 0.338, 0), 0.331, 0.997, A.STEEL_2, Vector3.RIGHT)
	b.box(Vector3(0, 1.06, 0), Vector3(0.842, 1.07, 0.623), SHELL)
	_iris(b, machine.eye.position, 0.302, Vector3.BACK)
	rotor = A.pivot(machine.facing, "Flywheel", Vector3(0, 1.23, 0.413))
	var wheel := A.new(rotor)
	wheel.arc(Vector3.ZERO, 0.391, 0.074, 0.19, A.COPPER)
	for i in range(6):
		var ray := Vector3.UP.rotated(Vector3.BACK, i * PI / 3)
		wheel.rod(ray * 0.21, ray * 0.427, 0.036, A.BONE)
	wheel.finish()
	plates = A.pivot(machine.facing, "Shutter", Vector3(0, 0.994, -0.441))
	var door := A.new(plates)
	for side: int in [-1, 1]:
		door.box(Vector3(0.34 * side, 0, 0), Vector3(0.635, 1.764, 0.211), A.RED)
		door.box(Vector3(0.34 * side, 0, -0.097), Vector3(0.546, 1.362, 0.105), FORGE)
		door.box(Vector3(0.588 * side, 0, -0.16), Vector3(0.056, 1.766, 0.024), A.ORANGE, true)
		for i in range(4):
			door.box(Vector3(0.306 * side, i * 0.295 - 0.457, -0.175), Vector3(0.43, 0.149, 0.072), A.BONE, false, Vector3(0, 0, side * PI * 0.25))
	door.finish()

func _gauge(b: Assembly) -> void:
	_tripod(b, 0.44)
	b.cylinder(Vector3.UP * 0.83, 0.144, 0.94, BRASS)
	b.cylinder(Vector3.UP * 1.27, 0.638, 0.41, SHELL, Vector3.FORWARD)
	b.cylinder(Vector3(0, 1.27, -0.2), 0.57, 0.14, A.BONE, Vector3.FORWARD)
	_iris(b, Vector3(0, 1.26, -0.358), 0.207)
	for i in range(13):
		var angle := (i - 6) * PI / 8
		var ray := Vector3.UP.rotated(Vector3.BACK, angle)
		b.rod(ray * 0.41 + Vector3(0, 1.27, -0.294), ray * 0.53 + Vector3(0, 1.27, -0.294), 0.023, A.DARK)
	rotor = A.pivot(machine.facing, "Dial", Vector3(0, 1.27, -0.345))
	var dial := A.new(rotor)
	dial.box(Vector3(0, 0.323, 0), Vector3(0.072, 0.59, 0.049), A.RED, true)
	dial.finish()

func _roller(b: Assembly) -> void:
	b.box(Vector3.UP * 1.47, Vector3(1.786, 1.84, 1.32), FORGE)
	b.box(Vector3.UP * 1.85, Vector3(1.58, 1.18, 1.55), SHELL)
	b.box(Vector3.UP * 2.51, Vector3(1.66, 0.18, 1.63), BRASS)
	_iris(b, machine.eye.position, 0.465)
	for i in [-1, 1]:
		b.cylinder(Vector3(0.71 * i, 1.82, -0.725), 0.16, 1.274, A.COPPER)
		b.cylinder(Vector3(0.78 * i, 2.67, 0.381), 0.121, 0.473, A.INK)
		b.cylinder(Vector3(0.78 * i, 2.92, 0.381), 0.126, 0.098, A.ORANGE, Vector3.UP, true)
		b.cylinder(Vector3(0, 0.62, 0.637 * i), 0.607, 2.47, A.STEEL, Vector3.RIGHT)
		for col in range(7):
			b.cylinder(Vector3(col * 0.36 - 1.08, 0.62, 0.637 * i), 0.633, 0.121, A.RED, Vector3.RIGHT)
	lens = A.pivot(machine.facing, "Cabin", Vector3(0, 1.82, -1.32))
	var lid := A.new(lens)
	lid.box(Vector3.ZERO, Vector3(1.332, 1.07, 0.17), A.DARK)
	for i in range(6):
		lid.box(Vector3(0, i * 0.168 - 0.43, -0.089), Vector3(1.23, 0.123, 0.136), SHELL)
	lid.box(Vector3.FORWARD * 0.165, Vector3(0.83, 0.085, 0.034), A.GOLD, true)
	lid.finish()

func _scales(b: Assembly, boss: Weighmaster) -> void:
	var hub := Vector3.UP * 2.0
	b.box(hub, Vector3(4.847, 3.74, 1.81), A.INK)
	b.box(hub, Vector3(4.24, 3.97, 1.97), SHELL)
	b.box(hub, Vector3(4.774, 3.633, 1.94), BRASS)
	b.cylinder(hub + Vector3.FORWARD * 0.94, 2.17, 0.29, A.DARK, Vector3.FORWARD)
	b.cylinder(hub + Vector3.FORWARD * 1.05, 1.897, 0.331, A.BONE, Vector3.FORWARD)
	b.arc(hub + Vector3.FORWARD * 1.23, 2, 0.084, 0.141, A.GOLD, true, 0.15, 56)
	for i in range(41):
		var angle := (i - 20) * PI * 0.042
		var radial := Vector3.UP.rotated(Vector3.FORWARD, angle)
		var at := hub + Vector3.FORWARD * 1.26
		b.rod(at + radial * 1.77, at + radial * (1.39 if i % 4 == 0 else 1.61), 0.028, A.DARK)
	rotor = A.pivot(machine.facing, "Needle", hub + Vector3.FORWARD * 1.334)
	var needle := A.new(rotor)
	needle.box(Vector3.UP * 0.94, Vector3(0.19, 1.76, 0.14), A.RED)
	needle.finish()
	pupil = A.pivot(machine.facing, "Pupil", hub + Vector3.FORWARD * 1.4)
	var eye := A.new(pupil)
	_iris(eye, Vector3.ZERO, 0.868)
	eye.finish()
	lens = A.pivot(machine.facing, "Cover", hub + Vector3.FORWARD * 1.76)
	var cover := A.new(lens)
	cover.cylinder(Vector3.ZERO, 0.912, 0.228, A.INK, Vector3.FORWARD)
	cover.box(Vector3.FORWARD * 0.16, Vector3(1.159, 0.109, 0.118), A.RED, true)
	cover.finish()
	b.box(Vector3(0, 4.406, 0), Vector3(8.84, 0.44, 0.651), A.DARK)
	b.box(Vector3(0, 4.412, -0.34), Vector3(8.458, 0.153, 0.126), BRASS)
	for i in range(2):
		var cup := boss.cups[i]
		for side: int in [-1, 1]:
			var anchor := Vector3(cup.position.x, 4.37, -0.31)
			b.rod(anchor, cup.position + Vector3.RIGHT * side * 0.94, 0.069, BRASS)
		var pan := A.new(cup)
		pan.cylinder(Vector3.DOWN * 0.071, 1.056, 0.49, A.COPPER)
		pan.cylinder(Vector3.UP * 0.22, 1.121, 0.155, A.GOLD, Vector3.UP, true)
		pan.box(Vector3.UP * 0.68, Vector3.ONE * 0.93, A.INK)
		pan.sign_text(str(1 - i), Vector3(0, 0.68, -0.496), 0.89, A.WARM, Vector3(0, PI, 0))
		pan.finish()
func _runner() -> void:
	var shell := machine.facing
	var b := A.new(shell)
	b.cylinder(Vector3(0, 0.025, 0), 0.68, 0.015, A.INK)
	b.box(Vector3(0, 0.13, 0), Vector3(0.47, 0.21, 1.46), A.DARK)
	b.box(Vector3(0, 0.23, -0.74), Vector3(0.46, 0.13, 0.45), A.RED, false, Vector3(0.51, 0, 0))
	b.box(Vector3(0, 0.22, 0.1), Vector3(0.53, 0.108, 1.22), A.COPPER)
	b.rod(Vector3(0, 0.2, 0.34), Vector3(0, 0.92, -0.07), 0.185, A.STEEL_2)
	b.cylinder(Vector3(0, 0.89, 0), 0.44, 0.53, A.DARK)
	b.cylinder(Vector3(0, 1.25, 0), 0.49, 0.47, A.RED)
	b.cylinder(Vector3(0, 1.47, 0), 0.42, 0.13, A.STEEL)
	b.cylinder(Vector3(0, 1.22, -0.39), 0.273, 0.21, A.DARK, Vector3.FORWARD)
	b.cylinder(Vector3(0, 1.22, -0.52), 0.173, 0.09, A.GOLD, Vector3.FORWARD, true)
	b.cylinder(Vector3(0, 1.22, -0.58), 0.067, 0.04, A.DARK, Vector3.FORWARD)
	for side: int in [-1, 1]:
		b.box(Vector3(side * 0.31, 0.75, -0.24), Vector3(0.16, 0.39, 0.22), A.RED)
		b.cylinder(Vector3(side * 0.47, 1.15, 0.03), 0.19, 0.26, A.INK, Vector3.RIGHT)
		var pivot := A.pivot(shell, "Scissors", Vector3(side * 0.19, 1.23, -0.39))
		blades.append(pivot)
		var blade := A.new(pivot)
		blade.box(Vector3(0, 0.47, 0), Vector3(0.187, 1.04, 0.15), A.RED)
		blade.box(Vector3(-0.087 * side, 0.53, -0.071), Vector3(0.066, 0.9, 0.075), A.BONE)
		blade.cylinder(Vector3(0, 0.087, -0.095), 0.086, 0.08, A.DARK, Vector3.FORWARD)
		blade.finish()
	b.finish()
	eye_cover = A.pivot(shell, "Lid", Vector3(0, 1.22, -0.59))
	var cover := A.new(eye_cover)
	cover.box(Vector3(0, 0.101, 0), Vector3(0.4, 0.116, 0.082), A.INK)
	cover.box(Vector3(0, -0.101, 0), Vector3(0.4, 0.116, 0.082), A.INK)
	cover.finish()
	brackets = A.pivot(shell, "Parry", Vector3(0, 1.28, -0.84))
	var caution := A.new(brackets)
	for side: int in [-1, 1]:
		caution.box(Vector3(side * 0.79, 0, 0), Vector3(0.071, 0.87, 0.08), A.GOLD, true)
		for y in [-0.41, 0.41]:
			caution.box(Vector3(side * 0.666, y, 0), Vector3(0.27, 0.074, 0.08), A.GOLD, true)
	caution.finish()

func _floor_circle(host: Node3D, at: Vector3, radius: float, color: Color) -> Node3D:
	var node := A.pivot(host, "Danger", at + Vector3.UP * 0.114)
	var b := A.new(node)
	for i in range(30):
		var angle := i * TAU / 30.0
		var axis := Vector3.FORWARD.rotated(Vector3.UP, angle)
		b.box(axis * radius, Vector3(radius * 0.192, 0.018, 0.133), color, true, Vector3(0, angle, 0))
	for side: int in [-1, 1]:
		b.box(Vector3.ZERO, Vector3(radius, 0.01, 0.13), color, true, Vector3(0, side * PI * 0.25, 0))
	b.finish()
	return node

func _weights(boss: Weighmaster, tick: int) -> void:
	var live := {}
	for weight in boss.weights:
		live[weight.at] = true
		if not parts.has(weight.at):
			parts[weight.at] = _floor_circle(boss.deck.equipment, weight.position, boss.rules.scale_drop_radius, A.RED)
		if weight.at > tick:
			var gone := float(weight.at - tick) / boss.rules.scale_drop_warn
			var amount := clampf(1.0 - gone, 0.022, 1.0)
			parts[weight.at].scale = Vector3(amount, 1.0, amount)
		elif weight.at == tick - 1:
			parts[weight.at].visible = false
			var b := A.new(weight.cover)
			b.cylinder(Vector3.UP * 0.897, 1.25, 1.78, A.STEEL)
			b.cylinder(Vector3.UP * 1.5, 1.28, 0.28, A.COPPER)
			b.cylinder(Vector3.UP * 0.32, 1.28, 0.14, A.RED, Vector3.UP, true)
			b.finish()
	for id in parts.keys():
		if not live.has(id):
			parts[id].queue_free()
			parts.erase(id)

func dispose() -> void:
	for node in parts.values():
		if is_instance_valid(node):
			node.queue_free()
	parts.clear()

func sync(tick: int) -> void:
	var warning := machine.state == Runner.State.WINDUP
	var fraction := 0.0
	if warning:
		fraction = 1.0 - float(machine.until - tick) / maxi(1, machine.windup)
	if special:
		special.sync(tick, fraction)
	brine.visible = tick < machine.wet_until
	brine.rotation.y = tick * 0.09
	spike.visible = tick < machine.pin_until or tick < machine.anchor_until
	if lens:
		lens.visible = not machine.eye.collision_layer
	if alarm:
		alarm.visible = warning and not machine.boss
		alarm.scale = Vector3.ONE * (1.16 - fraction * 0.37)
	match machine.kind:
		Runner.Kind.SKATE:
			var spread := 0.24 + 0.76 * fraction
			blades[0].rotation.z = -spread
			blades[1].rotation.z = spread
			brackets.visible = warning or machine.attacking
			brackets.scale.x = clampf(1.38 - spread * 0.7, 0.65, 1.25)
			eye_cover.visible = machine.state != Runner.State.SKID
		Runner.Kind.SIGNAL:
			rotor.rotation.z = tick * 0.031 + fraction * PI
		Runner.Kind.GULL:
			rotor.rotation.z = sin(tick * 0.14) * 0.28 - fraction * 1.4
		Runner.Kind.SHIELD:
			rotor.rotation.z = tick * 0.116
			plates.rotation.z = sin(tick * 1.1) * fraction * 0.098
			plates.scale.x = 0.52 if tick < machine.drilled_until else 1.0
		Runner.Kind.GAUGE:
			rotor.rotation.z = lerpf(1.8, -1.8, fraction)
		Runner.Kind.SCALE:
			rotor.rotation.z = sin(tick * 0.051) * 1.89
			_weights(machine, tick)
