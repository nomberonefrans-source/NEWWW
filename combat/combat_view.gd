class_name CombatView
extends RefCounted

const A := preload("res://levels/assembly.gd")
var game: GameSession
var fx: Node3D
var instances := {}
var lines := {}
var sparks: Array[Dictionary] = []
var beacon: Node3D
var blades: Array[Node3D] = []
var brackets: Node3D
var eye_cover: Node3D

func build(session: GameSession) -> void:
	game = session
	fx = game.room.fx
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
		&"runner": _runner()

func _runner() -> void:
	var shell := game.runner.facing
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
	if game.runner and not game.cleared:
		var runner := game.runner
		var warning := runner.state == Runner.State.WINDUP
		var spread := 0.24
		if warning:
			spread += 0.76 * (1.0 - float(runner.until - game.tick) / game.rules.runner_windup)
		blades[0].rotation.z = -spread
		blades[1].rotation.z = spread
		brackets.visible = warning or runner.attacking
		brackets.scale.x = clampf(1.38 - spread * 0.7, 0.65, 1.25)
		eye_cover.visible = runner.state != Runner.State.SKID
