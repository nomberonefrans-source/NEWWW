class_name CombatView
extends RefCounted

const A := preload("res://levels/assembly.gd")
var game: GameSession
var fx: Node3D
var instances := {}
var lines := {}
var sparks: Array[Dictionary] = []
var beacon: Node3D
var machines := {}
var ordnance: ToolArt

func build(session: GameSession) -> void:
	game = session
	fx = game.fx
	ordnance = ToolArt.new()
	ordnance.build(game)
	game.machine_created.connect(_create_machine)
	game.tools.trace.connect(_trace)
	game.field.cable_created.connect(_create)
	game.field.cable_removed.connect(_remove)
	game.field.charge_changed.connect(_charge)
	game.weapon.fired.connect(_fire)
	game.cue.connect(_on_cue)
	beacon = A.pivot(fx, "Beacon")
	var b := A.new(beacon)
	b.ball(Vector3.ZERO, Vector3.ONE * 0.15, A.ORANGE, true)
	b.arc(Vector3.ZERO, 0.21, 0.024, 0.025, A.GOLD, true)
	b.finish()
	beacon.visible = false

func _create(id: int, start: Vector3, end: Vector3, _expires: int) -> void:
	var pivot := A.pivot(fx, "Cable", start)
	var part := A.new(pivot)
	var span := end - start
	var axis := span.normalized()
	for height in [-0.043, 0.043]:
		var offset: Vector3 = Vector3.UP * height
		part.rod(offset, span + offset, 0.021, A.TEAL, true)
	for tip: Vector3 in [Vector3.ZERO, span]:
		part.cylinder(tip, 0.136, 0.21, A.INK, axis)
		part.cylinder(tip, 0.146, 0.084, A.TEAL, axis, true)
		part.cylinder(tip, 0.15, 0.046, A.COPPER, axis)
	part.finish()
	lines[id] = {"pivot": pivot, "span": span, "beads": []}

func _charge(id: int, count: int, _training: bool) -> void:
	var line: Dictionary = lines[id]
	var token := A.pivot(line.pivot, "Bead")
	var bead := A.new(token)
	bead.ball(Vector3.ZERO, Vector3.ONE * 0.275, A.WHITE, true)
	var axis: Vector3 = line.span.normalized()
	bead.cylinder(Vector3.ZERO, 0.143, 0.037, A.TEAL, axis, true)
	bead.finish()
	line.beads.append(token)
	for i in range(count):
		line.beads[i].position = line.span * (0.5 + (i - (count - 1) * 0.5) * 0.17)
	_flash(token.global_position, A.WHITE)

func _remove(id: int, reason: StringName) -> void:
	var line: Dictionary = lines[id]
	if reason == &"snap":
		_flash(line.pivot.position + line.span * 0.5, A.TEAL)
	elif reason == &"replaced":
		_flash(line.pivot.position, A.EDGE)
	line.pivot.queue_free()
	lines.erase(id)

func _shot(shot: Shot) -> Node3D:
	var pivot := A.pivot(fx, "Shot", shot.position)
	var b := A.new(pivot)
	if shot.kind == Shot.Kind.RING:
		b.arc(Vector3.ZERO, 0.272, 0.092, 0.032, A.INK, false, 0.58, 26)
		b.arc(Vector3(0, 0, 0.046), 0.272, 0.051, 0.061, A.WARM, true, 0.58, 26)
		for side: int in [-1, 1]:
			b.rod(Vector3(side * 0.272, 0, 0), Vector3(side * 0.272, 0, -0.25), 0.018, A.ORANGE, true)
	else:
		b.ball(Vector3.ZERO, Vector3.ONE * 0.3, A.WHITE, true)
		b.rod(Vector3.ZERO, Vector3(0, 0, -0.77), 0.064, A.TEAL, true)
	b.finish()
	if not shot.velocity.is_zero_approx():
		pivot.basis = Basis(Quaternion(Vector3.BACK, shot.velocity.normalized()))
	pivot.reset_physics_interpolation()
	return pivot

func _effect(node: Node3D, lifetime: int, expand: bool) -> void:
	sparks.append({"node": node, "start": game.tick, "duration": lifetime, "expand": expand})
	if sparks.size() > 36:
		sparks.pop_front().node.queue_free()

func _flash(at: Vector3, tint: Color) -> void:
	var spark := A.pivot(fx, "Spark", at)
	var b := A.new(spark)
	for i in range(7):
		var dir := Vector3.UP.rotated(Vector3.FORWARD, TAU * i / 7).rotated(Vector3.UP, 0.77 * i)
		b.rod(dir * 0.18, dir * 0.44, 0.014, tint, true)
	b.finish()
	_effect(spark, 10, true)

func _fire(point: Vector3, normal: Vector3) -> void:
	if game.weapon.slot != 1:
		return
	var trace := A.pivot(fx, "Tracer")
	var b := A.new(trace)
	b.rod(game.hero.hand.global_position, point, 0.008, A.WARM, true)
	b.finish()
	_effect(trace, 3, false)
	if normal.is_zero_approx():
		return
	_flash(point, A.ORANGE)
	if game.query.ray(point + normal * 0.05, point - normal * 0.03, Layers.WORLD).is_empty():
		return
	var mark := A.pivot(fx, "Dimple", point + normal * 0.004)
	var dimple := A.new(mark)
	dimple.cylinder(Vector3.ZERO, 0.044, 0.008, A.DARK, normal)
	dimple.finish()
	_effect(mark, 270, false)

func _on_cue(event: StringName, point: Vector3) -> void:
	match event:
		&"impact", &"lock", &"brake": _flash(point, A.TEAL)
		&"hit", &"clear": _flash(point, A.GOLD)
		&"wreck": _shatter(point)
		&"launch", &"phase", &"supply", &"redirect": _flash(point, A.TEAL)
		&"resonate", &"splash", &"slam", &"weight", &"blast": ordnance.ripple(point, event)

func _create_machine(machine: Runner) -> void:
	var rig := MachineArt.new()
	rig.build(machine)
	machines[machine.id] = rig

func _trace(from: Vector3, to: Vector3, kind: StringName) -> void:
	var node := A.pivot(fx, "Flight")
	var b := A.new(node)
	match kind:
		&"PELLET": b.rod(from, to, 0.009, A.GOLD, true)
		&"BEAM": b.rod(from, to, 0.071, A.RED, true)
		&"ARC":
			var previous := from
			for i in range(1, 8):
				var at := from.lerp(to, i / 7.0)
				if i < 7:
					at += Vector3(sin(i * 4.3), cos(i * 1.7), 0.02) * 0.184
				b.rod(previous, at, 0.046, A.TEAL, true)
				previous = at
	b.finish()
	_effect(node, 3 if kind == &"PELLET" else 9, false)

func _shatter(at: Vector3) -> void:
	var node := A.pivot(fx, "Scrap", at)
	var b := A.new(node)
	for i in range(19):
		var v := Vector3.FORWARD.rotated(Vector3.RIGHT, i * 0.63).rotated(Vector3.UP, i * 0.88)
		var tint := A.RED if i % 3 == 0 else A.COPPER
		b.box(v * 0.73, Vector3(0.12, 0.17, 0.21), tint, i % 3 == 0, v * 2.0)
		b.rod(v * 0.33, v * 0.66, 0.02, A.WARM, true)
	b.finish()
	_effect(node, 17, true)

func sync() -> void:
	var live := {}
	for projectile in game.shots.shots:
		if not instances.has(projectile.id):
			instances[projectile.id] = _shot(projectile)
		instances[projectile.id].position = projectile.position
		live[projectile.id] = true
	for id in instances.keys():
		if not live.has(id):
			instances[id].queue_free()
			instances.erase(id)
	var mark := game.weapon.beacon(game.tick)
	beacon.visible = mark.is_finite()
	if beacon.visible:
		beacon.position = mark
		if not mark.is_equal_approx(game.hero.camera.global_position):
			beacon.look_at(game.hero.camera.global_position)
	for i in range(sparks.size() - 1, -1, -1):
		var effect := sparks[i]
		var age: float = float(game.tick - effect.start) / effect.duration
		if age >= 1:
			effect.node.queue_free()
			sparks.remove_at(i)
		elif effect.expand:
			effect.node.scale = Vector3.ONE * (0.32 + 1.17 * age)
	for id in machines.keys():
		var rig: MachineArt = machines[id]
		if not is_instance_valid(rig.machine) or not rig.machine.hp:
			rig.dispose()
			machines.erase(id)
		else:
			rig.sync(game.tick)
	ordnance.sync()
