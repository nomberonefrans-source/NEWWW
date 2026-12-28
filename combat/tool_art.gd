class_name ToolArt
extends RefCounted
## Flight and floor visuals read only the current generation. Stop tracking
## nodes immediately when their owning simulation object ceases to exist.

const A := preload("res://levels/assembly.gd")
var game: GameSession
var fx: Node3D
var flights := {}
var pools := {}
var supplies := {}
var rings: Array[Dictionary] = []
var resonator: Node3D
var tether: Node3D

func build(session: GameSession) -> void:
	game = session
	fx = game.fx
	resonator = A.pivot(fx, "Resonator")
	var b := A.new(resonator)
	b.cylinder(Vector3.ZERO, 0.87, 0.1, A.INK)
	b.cylinder(Vector3.UP * 0.072, 0.72, 0.11, A.COPPER)
	for i in range(3):
		_loop(b, 0.23 + i * 0.28, A.GOLD, i * 0.019 + 0.15)
	b.finish()
	tether = A.pivot(fx, "Hook")
	b = A.new(tether)
	b.box(Vector3.FORWARD * 0.5, Vector3(0.048, 0.047, 1.0), A.TEAL, true)
	for i in range(15):
		b.box(Vector3.FORWARD * (i / 15.0), Vector3(0.065, 0.064, 0.013), A.COPPER)
	b.finish()
	tether.visible = false
	resonator.visible = false

func _loop(b: Assembly, radius: float, tint: Color, y := 0.02) -> void:
	for i in range(24):
		var a := TAU * i / 24
		var at := Vector3(0, y, -radius).rotated(Vector3.UP, a)
		b.box(at, Vector3(radius * 0.266, 0.045, 0.085), tint, true, Vector3(0, a, 0))

func _model(flight: ToolWorld.Flight) -> Node3D:
	var node := A.pivot(fx, "Payload", flight.position)
	var b := A.new(node)
	match flight.kind:
		ToolWorld.Kind.SPEAR, ToolWorld.Kind.DRILL:
			var tint := A.BONE if flight.kind == ToolWorld.Kind.SPEAR else A.RED
			b.box(Vector3.BACK * 0.58, Vector3(0.099, 0.092, 1.29), tint, true)
			for i in range(4):
				b.cylinder(Vector3.BACK * (i * 0.091), 0.081 + i * 0.03, 0.087, A.COPPER, Vector3.FORWARD)
		ToolWorld.Kind.DISC:
			b.cylinder(Vector3.ZERO, 0.364, 0.094, A.INK)
			_loop(b, 0.276, A.GOLD, 0.061)
			for i in range(14):
				var a := TAU * i / 14
				var at := Vector3(0, 0, -0.342).rotated(Vector3.UP, a)
				b.box(at, Vector3(0.128, 0.093, 0.188), A.ORANGE, true, Vector3(0, a + 0.61, 0))
		ToolWorld.Kind.GLOB:
			b.ball(Vector3.ZERO, Vector3.ONE * 0.396, A.TEAL, true)
			for i in range(3):
				b.ball(Vector3.BACK * (0.27 + 0.17 * i), Vector3.ONE * (0.172 - i * 0.043), A.WHITE, true)
		ToolWorld.Kind.WAVE:
			for i in range(3):
				b.arc(Vector3.BACK * 0.38 * i, 0.58 - 0.12 * i, 0.064, 0.066, A.GOLD, true, 0, 16)
	b.finish()
	node.reset_physics_interpolation()
	return node

func _spill(pool: ToolWorld.Pool) -> Node3D:
	var node := A.pivot(fx, "Brine", pool.centre)
	var b := A.new(node)
	var radius := game.rules.pool_radius
	b.cylinder(Vector3.UP * 0.01, radius, 0.012, Color("19858c"))
	_loop(b, radius, A.TEAL)
	for i in range(14):
		var at := Vector3(0.14 + i * 0.14, 0.015, 0).rotated(Vector3.UP, 2.73 * i)
		b.cylinder(at, 0.065 + 0.14 * (i % 3), 0.022, Color("30b7bd"))
	b.finish()
	return node

func _supply(at: Vector3) -> Node3D:
	var node := A.pivot(fx, "Ampoule", at)
	var b := A.new(node)
	b.cylinder(Vector3.ZERO, 0.175, 0.58, A.RED, Vector3.UP, true)
	for side: int in [-1, 1]:
		b.cylinder(Vector3.UP * side * 0.314, 0.2, 0.101, A.BONE)
	b.box(Vector3.BACK * 0.19, Vector3(0.255, 0.083, 0.05), A.WHITE, true)
	b.box(Vector3.BACK * 0.19, Vector3(0.083, 0.255, 0.05), A.WHITE, true)
	b.finish()
	return node

func ripple(point: Vector3, event: StringName) -> void:
	var node := A.pivot(fx, "Discharge", point)
	var b := A.new(node)
	var tint := A.TEAL if event in [&"splash", &"slam"] else A.GOLD
	var radius: float
	match event:
		&"slam": radius = game.rules.slam_radius
		&"resonate": radius = game.rules.resonator_radius
		&"weight": radius = game.rules.scale_drop_radius
		&"splash": radius = game.rules.pool_radius
		_: radius = 1.05
	_loop(b, radius, tint, 0.098)
	b.finish()
	rings.append({"node": node, "at": game.tick})

func _sync_fx() -> void:
	var tools := game.tools
	var tick := game.tick
	var present := {}
	for item in tools.flights:
		if not flights.has(item.id):
			flights[item.id] = _model(item)
		var node: Node3D = flights[item.id]
		node.position = item.position
		var axis := item.velocity.normalized()
		if not axis.is_zero_approx():
			node.basis = Basis(Quaternion(Vector3.FORWARD, axis))
			if item.kind == ToolWorld.Kind.DISC:
				node.rotate_object_local(Vector3.UP, tick * 0.445)
		present[item.id] = true
	for pool in tools.pools:
		if not pools.has(pool.id):
			pools[pool.id] = _spill(pool)
		present[pool.id] = true
	for table: Dictionary in [flights, pools]:
		for id in table.keys():
			if not present.has(id):
				table[id].queue_free()
				table.erase(id)
	resonator.visible = tools.resonator.is_finite()
	if resonator.visible:
		resonator.position = tools.resonator
		resonator.basis = Basis(Quaternion(Vector3.UP, tools.resonator_normal))
		resonator.rotate_object_local(Vector3.UP, tick * 0.058)
	for i in range(rings.size() - 1, -1, -1):
		var ring := rings[i]
		var age := (tick - int(ring.at)) / 12.0
		if age >= 1:
			ring.node.queue_free()
			rings.remove_at(i)
		else:
			ring.node.scale = Vector3(clampf(age, 0.02, 1), 1.0 - age, clampf(age, 0.02, 1))

func sync() -> void:
	_sync_fx()
	var present := {}
	for item in game.ampoules:
		if not supplies.has(item.id):
			supplies[item.id] = _supply(item.point)
		supplies[item.id].rotation.y = game.tick * 0.05
		present[item.id] = true
	for id in supplies.keys():
		if not present.has(id):
			supplies[id].queue_free()
			supplies.erase(id)
	var hook := game.hero.hook
	tether.visible = hook and hook.anchor.is_finite()
	if tether.visible:
		var start := game.hero.camera.to_global(Vector3(-0.28, -0.18, -0.45))
		var span := hook.anchor - start
		tether.position = start
		tether.basis = Basis(Quaternion(Vector3.FORWARD, span.normalized())) * Basis.from_scale(Vector3(1, 1, span.length()))
