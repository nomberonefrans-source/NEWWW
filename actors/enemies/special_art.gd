class_name SpecialArt
extends RefCounted
## Machine-local sculpture and owner-bound world telegraphs.
const A := preload("res://levels/assembly.gd")
const PAINT := Color("b83829")
const BRASS := Color("df9035")
const ICE := Color("72dfff")
const REEF := Color("366282")
var host: Specialist
var moving: Node3D
var path: Node3D
var panels: Array[Node3D] = []

func build(machine: Specialist, hull: Assembly) -> void:
	host = machine
	moving = A.pivot(host.facing, "Drive")
	path = A.pivot(host, "Telegraph")
	path.top_level = true
	path.hide()
	match host.kind:
		Runner.Kind.SEAM: _needle(hull)
		Runner.Kind.CAISSON: _press(hull)

func _needle(b: Assembly) -> void:
	for side: int in [-1, 1]:
		b.cylinder(Vector3(side * 0.25, 0.18, 0), 0.17, 0.28, A.INK, Vector3.RIGHT)
		b.rod(Vector3(side * 0.23, 0.32, 0), Vector3(side * 0.47, 1.61, 0), 0.106, REEF)
		b.rod(Vector3(side * 0.48, 1.62, 0), Vector3(side * 0.08, 2.04, 0), 0.092, A.BONE)
		b.box(Vector3(side * 0.43, 1.41, 0), Vector3(0.18, 0.18, 0.41), BRASS)
		b.box(Vector3(side * 0.43, 1.41, -0.214), Vector3(0.11, 0.081, 0.054), ICE, true)
	b.box(Vector3(0, 0.6, 0), Vector3(0.85, 0.39, 0.56), A.DARK)
	b.cylinder(Vector3(0, 0.93, 0.22), 0.31, 0.36, ICE, Vector3.BACK, true)
	b.ball(Vector3(0, 1.92, 0), Vector3(0.42, 0.48, 0.56), PAINT)
	var drive := A.new(moving)
	drive.rod(Vector3(0, 1.04, -0.26), Vector3(0, 2.5, -0.26), 0.064, A.BONE)
	drive.arc(Vector3(0, 1.24, -0.31), 0.23, 0.08, 0.18, BRASS, false, 0.52)
	drive.arc(Vector3(0, 1.24, -0.42), 0.17, 0.028, 0.071, ICE, true, 0.58)
	drive.finish()
	var beam := A.new(path)
	beam.rod(Vector3.ZERO, Vector3.FORWARD, 0.044, ICE, true)
	for i in range(6):
		beam.box(Vector3(0, 0, -0.08 - i * 0.16), Vector3(0.139, 0.025, 0.07), A.WARM, true)
	beam.finish()

func _press(b: Assembly) -> void:
	for x: int in [-1, 1]:
		for z: int in [-1, 1]:
			var pivot := A.pivot(host.facing, "Claw", Vector3(x * 0.59, 0, z * 0.51))
			var foot := A.new(pivot)
			foot.cylinder(Vector3.UP * 0.16, 0.37, 0.3, A.DARK)
			foot.cylinder(Vector3.UP * 0.29, 0.34, 0.081, BRASS)
			foot.cylinder(Vector3.UP * 0.87, 0.17, 1.12, A.COPPER)
			foot.cylinder(Vector3.UP * 1.17, 0.25, 0.49, PAINT)
			foot.finish()
			panels.append(pivot)
	b.cylinder(Vector3.UP * 1.44, 1.03, 0.31, A.INK)
	b.cylinder(Vector3.UP * 1.81, 0.97, 0.64, PAINT)
	b.cylinder(Vector3.UP * 2.22, 0.78, 0.24, A.COPPER)
	b.cylinder(Vector3.UP * 2.39, 0.65, 0.076, BRASS)
	for i in range(12):
		var axis := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12)
		b.box(Vector3.UP * 1.86 + axis * 0.96, Vector3(0.166, 0.53, 0.14), A.BONE if i % 3 == 0 else A.DARK,
				false, Vector3(0, TAU * i / 12, 0))
	b.box(Vector3(0, 1.86, -1.02), Vector3(0.81, 0.32, 0.2), A.INK)
	b.box(Vector3(0, 1.86, -1.14), Vector3(0.5, 0.09, 0.09), A.RED, true)
	moving.position = host.eye.position
	var valve := A.new(moving)
	valve.arc(Vector3.ZERO, 0.32, 0.082, 0.15, BRASS)
	valve.cylinder(Vector3.ZERO, 0.216, 0.09, A.WARM, Vector3.FORWARD, true)
	valve.finish()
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
