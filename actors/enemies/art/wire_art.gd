extends RefCounted
## World-space endpoints, broken precharge and striped teeth on a live cable.
const A := preload("res://levels/assembly.gd")
const F := preload("res://actors/enemies/art/forge.gd")
const Y := Vector3.UP
const X := Vector3.RIGHT
const Z := Vector3.BACK
var root: Node3D
var warning: Node3D
var live: Node3D
var wire: SawWire
var _trigger := -1

func _tip(f: F) -> void:
	f.tube(-Y * 0.49, 0.052, 0.984, F.BRASS, Y, 8)
	f.tube(-Y * 0.912, 0.194, 0.143, F.SLATE, Y, 8, 0.027)
	f.tube(Vector3.ZERO, 0.309, 0.491, F.COAL, Y, 10, 0.041)
	for s: int in [-1, 1]:
		f.tube(Y * s * 0.229, 0.328, 0.066, F.EMBER, Y, 10)
		f.tube(Z * s * 0.303, 0.222, 0.084, F.BONE, Z, 8)
		f.tube(Z * s * 0.36, 0.164, 0.063, F.RED, Z, 8)
		f.tube(Z * s * 0.393, 0.078, 0.034, F.WHITE_HOT, Z, 8)
	f.tube(Y * 0.336, 0.091, 0.194, F.GUN, Y, 6)

func build(machine: Runner) -> void:
	wire = machine.wire
	root = A.pivot(machine, "CuttingWire")
	root.top_level = true
	root.visible = false
	for pin in wire.pins:
		F.part(pin, &"Isolator", _tip)
	warning = A.pivot(root, "Charging")
	live = A.pivot(root, "Sharp")
	var broken := A.new(warning)
	var hot := A.new(live)
	for i in range(31):
		var mid := X * ((i + 0.5) / 31.0)
		broken.box(mid, Vector3(0.018, 0.052, 0.066), A.ORANGE, true)
		for s: int in [-1, 1]:
			hot.box(mid + Y * 0.082 * s, Vector3(0.003, 0.166, 0.062), A.DARK)
			hot.box(mid + Y * 0.083 * s + Z * 0.041, Vector3(0.002, 0.13, 0.066), A.RED, true)
	hot.box(X * 0.5, Vector3(1.002, 0.087, 0.094), A.RED, true)
	hot.box(X * 0.5, Vector3(1.002, 0.024, 0.112), A.GOLD, true)
	broken.finish()
	hot.finish()

func sync(tick: int) -> void:
	root.visible = wire.expires > tick
	if not root.visible:
		return
	if _trigger != wire.charged_at:
		root.position = wire.a
		root.basis = Basis(Quaternion(X, wire.a.direction_to(wire.b))) * Basis.from_scale(Vector3(wire.a.distance_to(wire.b), 1, 1))
		_trigger = wire.charged_at
		root.reset_physics_interpolation()
	warning.visible = tick < wire.charged_at
	live.visible = not warning.visible
	live.rotation.x = tick * 0.143
