class_name MachineArt
extends RefCounted
## One independent rig per life, attached to the moving hull.
const A := preload("res://levels/assembly.gd")
const Balance := preload("res://actors/enemies/art/balance.gd")
var balance: Balance
var machine: Runner
var special: SpecialArt
const Hull := preload("res://actors/enemies/art/dock_workers.gd")
const DockRig := preload("res://actors/enemies/art/drydock_rig.gd")
const Rigging := preload("res://actors/enemies/art/riggers.gd")
var rigging: Rigging
const CraneRig := preload("res://actors/enemies/art/crane_rig.gd")
var crane: CraneRig
var shell: Hull
var dock: DockRig
var brine: Node3D
var spike: Node3D
var shadow: MeshInstance3D
static var _shade: PlaneMesh
var alarm: Node3D

func build(enemy: Runner) -> void:
	machine = enemy
	match machine.kind:
		Runner.Kind.SKATE, Runner.Kind.SIGNAL, Runner.Kind.GULL, Runner.Kind.SHIELD, Runner.Kind.GAUGE, Runner.Kind.ROLLER:
			shell = Hull.new()
			shell.build(enemy)
		Runner.Kind.COMPASS, Runner.Kind.NEST, Runner.Kind.COLLECTOR, Runner.Kind.ORGAN:
			rigging = Rigging.new()
			rigging.build(machine)
		Runner.Kind.SCALE:
			balance = Balance.new()
			balance.build(machine)
		Runner.Kind.CRANE:
			crane = CraneRig.new()
			crane.build(machine)
		Runner.Kind.DRYDOCK:
			dock = DockRig.new()
			dock.build(machine)
		_:
			if machine is Specialist:
				special = SpecialArt.new()
				special.build(machine)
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
	if machine.boss:
		return
	if not _shade:
		var ink := ShaderMaterial.new()
		ink.shader = preload("res://actors/enemies/art/contact.gdshader")
		_shade = PlaneMesh.new()
		_shade.material = ink
	shadow = MeshInstance3D.new()
	shadow.mesh = _shade
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	machine.add_child(shadow)
	shadow.position.y = 0.057
	alarm = A.pivot(machine.facing, "Warning", Vector3(0, machine.height + (1.16 if machine.kind in [Runner.Kind.SKATE, Runner.Kind.SEAM] else 0.71), 0))
	b = A.new(alarm)
	if machine.kind in [Runner.Kind.SIGNAL, Runner.Kind.SEAM, Runner.Kind.NEST, Runner.Kind.ORGAN]:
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

func dispose() -> void:
	if crane and is_instance_valid(machine) and machine.hp == 0:
		brine.visible = false
		spike.visible = false
		crane.kneel()
	if balance:
		balance.dispose()

func sync(tick: int) -> void:
	var warning := machine.state == Runner.State.WINDUP
	var fraction := 0.0
	if warning:
		fraction = 1.0 - float(machine.until - tick) / maxi(1, machine.windup)
	if rigging:
		rigging.sync(tick, fraction)
	if special:
		special.sync(tick, fraction)
	brine.visible = tick < machine.wet_until
	brine.rotation.y = tick * 0.09
	spike.visible = tick < machine.pin_until or tick < machine.anchor_until
	if shadow:
		shadow.visible = machine.is_on_floor() or (machine.state == Runner.State.WAIT and machine.kind not in [Runner.Kind.GULL, Runner.Kind.NEST])
		if shadow.visible:
			var normal := machine.get_floor_normal() if machine.is_on_floor() else Vector3.UP
			shadow.basis = Basis(Quaternion(Vector3.UP, normal)) * (1.51 * machine.hurt_radius)
	if alarm:
		alarm.visible = warning and not machine.boss
		alarm.scale = Vector3.ONE * (1.16 - fraction * 0.37)
	if crane:
		crane.sync(tick, fraction)
	if dock:
		dock.sync(tick, fraction)
	if shell:
		shell.sync(tick, fraction)
	elif balance:
		balance.sync(tick, fraction)
