extends RefCounted
## The rail scale. A clockwork hand counts down the five-ring salvo. The
## stamped pans move with the real independent zones on either side of it.
const A := preload("res://levels/assembly.gd")
const F := preload("res://actors/enemies/art/forge.gd")
const Move := Weighmaster.Move
const X := Vector3.RIGHT
const Y := Vector3.UP
const Z := Vector3.FORWARD
const PANEL := Color("b94226")
const CREAM := Color("f0d6a5")
const FACE := Color("2e313c")
var host: Weighmaster
var needle: MeshInstance3D
var lock: MeshInstance3D
var aperture: MeshInstance3D
var pickups: Array[Node3D] = []
var sweep: Node3D
var arm: Node3D
var weights := {}

func build(boss: Weighmaster) -> void:
	host = boss
	var mount := host.facing
	F.part(mount, "Bearings", _frame)
	needle = F.part(mount, "ScaleNeedle", _pointer, Y * 2.0 + Z * 1.343)
	lock = F.part(host.eye, "Armour", _grille)
	aperture = F.part(host.eye, "GaugeEye", func(b: F): b.eye(0.867), Z * 0.184)
	for i in range(2):
		var cup := host.cups[i]
		F.part(cup, "Pan", _cup)
		pickups.append(F.part(cup, "Rim", _rim))
		var sign_ := A.new(cup)
		sign_.sign_text(str(1 - i), Vector3(0, 0.539, -0.664), 1.08, A.WARM, Y * PI)
	sweep = A.pivot(host.facing, "BeamSwing")
	var zone := A.new(sweep)
	var radius := boss.rules.scale_sweep_radius
	for i in range(25):
		var a := (i - 12) * PI / 24.0
		var p := Z.rotated(Y, a) * radius - Y * (host.position.y - 0.074)
		zone.box(p, Vector3(radius * 0.12, 0.067, 0.117), A.GOLD, true, Y * a)
		if i % 3 == 0:
			zone.box(p + Y * 0.25, Vector3(0.106, 0.5, 0.119), A.GOLD, true)
	zone.finish()
	arm = F.part(sweep, "Tare", _lever, Y * -0.65)

func _frame(b: F) -> void:
	var hub := Y * 2
	b.box(hub, Vector3(5.014, 3.686, 1.682), F.GUN, 0.518, Vector3.ZERO, 0.149)
	b.box(hub - Z * 0.438, Vector3(4.26, 4.342, 1.363), PANEL, 0.393, Vector3.ZERO, 0.16)
	b.tube(hub + Z * 0.712, 2.267, 0.484, F.DARK_RED, Z, 36, 0.107)
	b.tube(hub + Z * 1.009, 2.137, 0.327, FACE, Z, 36, 0.076)
	b.ring(hub + Z * 1.16, 2.016, 0.172, 0.191, F.BRASS, Z, 48)
	b.ring(hub + Z * 1.163, 1.72, 0.396, 0.146, CREAM, Z, 48)
	b.ring(hub + Z * 1.203, 1.47, 0.067, 0.12, F.HONEY, Z, 48, 0.13)
	b.ring(hub + Z * 1.167, 0.996, 0.26, 0.193, F.BRONZE, Z, 32)
	for i in range(48):
		var angle := TAU * i / 48
		var axis := Y.rotated(Z, angle)
		b.box(hub + axis * 1.822 + Z * 1.242, Vector3(0.041, 0.147, 0.06), F.COAL, 0, Z * angle)
		b.box(hub + axis * 2.193 + Z * 0.946, Vector3(0.16, 0.214, 0.378), F.SLATE, 0.023, Z * angle, 0.023)
		if i % 4 == 0:
			b.box(hub + axis * 1.692 + Z * 1.248, Vector3(0.089, 0.312, 0.074), F.RED, 0, Z * angle)
			b.tube(hub + axis * 1.232 + Z * 1.238, 0.102, 0.136, F.IRON, Z, 6)
			b.tube(hub + axis * 2.011 + Z * 1.257, 0.052, 0.074, F.GUN, Z, 6)
	b.box(Y * 4.503, Vector3(8.973, 0.593, 1.06), F.GUN, 0.121, Vector3.ZERO, 0.07)
	b.box(Y * 4.512 + Z * 0.51, Vector3(8.824, 0.214, 0.19), F.BRASS, 0.021)
	b.rivets(Vector3(-4.15, 4.516, -0.619), X * 8.3, 23, 0.059, Z, F.COAL)
	b.tube(Y * 4.568, 0.642, 1.373, F.DARK_RED, Z, 12, 0.079)
	b.tube(Y * 4.568 + Z * 0.66, 0.449, 0.273, F.GUN, Z, 12, 0.069)
	b.ring(Y * 4.568 + Z * 0.811, 0.291, 0.084, 0.108, F.HONEY)
	for s: int in [-1, 1]:
		var x := s * 3.0
		var pivot := Vector3(x, 4.429, -0.297)
		b.beam(Vector3(s * 1.173, 2, 0), pivot, 0.348, 0.373, F.DARK_RED, 0.046)
		b.ram(Vector3(s * 1.482, 1.01, 0), Vector3(s * 2.812, 4.398, 0), 0.148)
		b.tube(pivot + Z * 0.254, 0.491, 0.607, F.BRONZE, Z, 12, 0.064)
		b.tube(pivot + Z * 0.592, 0.305, 0.164, F.SLATE, Z, 8, 0.04)
		b.tube(pivot + Z * 0.689, 0.149, 0.083, F.RED, Z, 6)
		for j in [-1, 1]:
			var top := Vector3(x + 0.244 * j, 4.38, -0.625)
			var base := Vector3(x + 0.987 * j, 0.237, -0.552)
			b.ram(top, base, 0.075, F.BRASS)
		b.ram(Vector3(s * 2.314, 3.403, -0.856), Vector3(s * 2.293, 0.113, -0.876), 0.133, F.RED)
		b.hose([Vector3(x, 4.528, -0.335), Vector3(3.351 * s, 5.523, -0.242), Vector3(x, 6.19, 0.325),
				Vector3(s * 1.786, 6.326, 0.497), Vector3(s * 1.071, 4.388, 0.631)], 0.126, F.GUN)
		b.tube(Vector3(s * 2.416, 2.034, 0.355), 0.574, 1.61, PANEL, Z, 12, 0.127)
		b.tube(Vector3(s * 2.416, 2.034, -0.521), 0.347, 0.237, F.GUN, Z, 8)
		b.tube(Vector3(s * 2.416, 2.034, -0.62), 0.173, 0.111, F.BRASS, Z, 6)

func _cup(b: F) -> void:
	b.tube(Y * -0.117, 0.804, 0.561, F.BRONZE, Y, 16, 0.051, 1.108)
	b.tube(Y * 0.067, 1.121, 0.194, F.GUN, Y, 16, 0.043)
	b.box(Y * 0.472, Vector3(1.231, 1.189, 1.199), F.DARK_RED, 0.114, Vector3.ZERO, 0.084)
	b.box(Y * 0.466 + Z * 0.587, Vector3(1.173, 1.058, 0.124), F.COAL, 0.089)
	b.ring(Y * 1.07, 0.284, 0.124, 0.173, F.BRASS)
	b.rivets(Vector3(-0.398, 0.928, -0.655), X * 0.796, 2, 0.048)
	b.ring(Y * -0.416, 0.642, 0.135, 0.133, F.BRASS, Y)

func _rim(b: F) -> void:
	b.ring(Y * 0.124, 1.118, 0.097, 0.14, F.HONEY, Y, 16)
	for i in range(2):
		b.box(Vector3((i - 0.5) * 1.201, 0.56, -0.617), Vector3(0.054, 0.882, 0.067), F.WHITE_HOT)

func _pointer(b: F) -> void:
	b.plate(Vector3.ZERO, [Vector2(-0.131, -0.791), Vector2(0.131, -0.791), Vector2(0.151, 1.103),
			Vector2(0, 2.118), Vector2(-0.151, 1.103)], 0.124, F.RED, 0.031)
	b.box(Y * 1.19 + Z * 0.055, Vector3(0.061, 0.726, 0.054), F.FIRE)

func _grille(b: F) -> void:
	b.tube(Z * 0.313, 0.917, 0.483, F.GUN, Z, 16, 0.061)
	b.ring(Z * 0.575, 0.759, 0.143, 0.167, F.BRASS, Z, 16)
	for i in range(-2, 3):
		b.box(Vector3(0, i * 0.216, -0.624), Vector3(1.337 - absf(i) * 0.159, 0.137, 0.212),
				F.FIRE if i == 0 else F.DARK_RED, 0.034, X * 0.187, 0.021)

func _lever(b: F) -> void:
	b.ram(Vector3.ZERO, Z * 6.64, 0.296, PANEL)
	b.box(Z * 6.393, Vector3(0.646, 1.08, 0.816), F.GUN, 0.139)
	b.box(Z * 6.803, Vector3(0.476, 0.921, 0.094), F.HONEY, 0.053)

func sync(tick: int, fraction: float) -> void:
	aperture.visible = host.eye.collision_layer != 0
	lock.visible = not aperture.visible
	for pan in pickups:
		pan.visible = tick >= host.lock_until
	var clocks := host.move == Move.CHANGE and host.busy()
	if clocks and host.state == Runner.State.WINDUP:
		needle.rotation.z = -1.953 + floorf(fraction * 3) * 1.285
	else:
		needle.rotation.z = 0.746 * host.shots_left - 1.896 if clocks else sin(tick * 0.079) * 0.44
	sweep.visible = host.move == Move.SWEEP and host.busy()
	if sweep.visible:
		arm.rotation.y = -1.5 + pow(fraction, 4) * 3.0
	_drop(tick)

func _weight(b: F) -> void:
	b.tube(Y * 0.91, 1.25, 1.78, F.GUN, Y, 12, 0.095, 0.856)
	b.tube(Y * 0.196, 1.25, 0.374, PANEL, Y, 12, 0.064)
	b.tube(Y * 0.32, 1.262, 0.081, F.FIRE, Y, 12)
	b.tube(Y * 1.526, 1.091, 0.344, F.BRONZE, Y, 12, 0.083)
	b.tube(Y * 1.676, 0.849, 0.221, F.SLATE, Y, 12, 0.052)
	for i in range(12):
		var angle := TAU * i / 12
		b.box(Z.rotated(Y, angle) * 1.056 + Y * 0.94, Vector3(0.206, 1.149, 0.135), F.SLATE,
				0.039, Vector3(-0.214, angle, 0))

func _order(weight: Weighmaster.Weight) -> Dictionary:
	var root := A.pivot(host.deck.equipment, "Drop", weight.position)
	var shadow := A.pivot(root, "Radius", Y * 0.097)
	var b := A.new(shadow)
	var radius := host.rules.scale_drop_radius
	for i in range(32):
		var a := i * TAU / 32.0
		var ray := Z.rotated(Y, a)
		b.box(ray * radius, Vector3(radius * 0.169, 0.038, 0.137), A.RED, true, Y * a)
	for s in [-1, 1]:
		b.box(Vector3.ZERO, Vector3(radius, 0.028, 0.137), A.RED, true, Y * s * PI * 0.25)
	b.finish()
	return {"root": root, "mark": shadow, "mass": F.part(root, "Weight", _weight, Y * 15)}

func _drop(tick: int) -> void:
	var live := {}
	for weight in host.weights:
		live[weight.at] = true
		if not weights.has(weight.at):
			weights[weight.at] = _order(weight)
		var visual: Dictionary = weights[weight.at]
		var elapsed := clampf(1.0 - float(weight.at - tick + 1) / host.rules.scale_drop_warn, 0, 1)
		var radius := maxf(elapsed, 0.035)
		visual.mark.scale = Vector3(radius, 1.0, radius)
		visual.mass.position.y = 14.0 * (1.0 - pow(elapsed, 2.7))
		visual.mark.visible = weight.at >= tick
	for id in weights.keys():
		if not live.has(id):
			weights[id].root.queue_free()
			weights.erase(id)

func dispose() -> void:
	for entry: Dictionary in weights.values():
		if is_instance_valid(entry.root):
			entry.root.queue_free()
	weights.clear()
