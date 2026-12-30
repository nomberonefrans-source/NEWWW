class_name Deck
extends Node3D
## Layout, collision and visible parts share one manifest. Renderers never
## add collision. Distances in this file are measured from the south wall.

const V := preload("res://data/voyage.tres")
@onready var geometry: StaticBody3D = $StaticGeometry
@onready var gate: StaticBody3D = $Exit
@onready var actors: Node3D = $Actors
@onready var fx: Node3D = $CombatFX
@onready var equipment: Node3D = $Machinery
@onready var spawn: Marker3D = $Spawn

var key := ""
var width: float
var depth: float
var height: float
var free_mode := false
var trial := false
var pieces: Array[Dictionary] = []
var markers := {}
var ports: Array[Vector3] = []
var reserve: Array[Vector3] = []
var rings: Array[Vector3] = []
var sockets: Array[PackedVector3Array] = []
var lifts: Array[Vector3] = []
var pads: Array[Vector3] = []
var targets: Array[Area3D] = []
var emitters: Array[Vector3] = []
var bridge: StaticBody3D
var assistance: StaticBody3D
var deployed := false
var contacts: Array[Vector3] = []
var destructibles := {}
var opened := false

static func p(x: float, d: float, h := 0.0) -> Vector3:
	return Vector3(x, h, -d)

func build(id: String) -> void:
	key = id
	name = id
	free_mode = id == "FREE"
	trial = V.trials(id)
	var spec: Dictionary = V.decks[id]
	var size: Vector3 = spec.size
	width = size.x
	depth = size.y
	height = size.z
	_shell()
	_layout()
	_ports(spec.ports)
	reset_physics_interpolation()

func _box(role: StringName, at: Vector3, size: Vector3, rot := Vector3.ZERO, host: StaticBody3D = null) -> void:
	var anchor := geometry if not host else host
	var shape := BoxShape3D.new()
	shape.size = size
	var volume := CollisionShape3D.new()
	volume.shape = shape
	if role == &"PILLAR":
		volume.set_meta(&"pillar", true)
	volume.position = at
	volume.rotation = rot
	anchor.add_child(volume)
	pieces.append({"kind": role, "centre": at, "size": size, "rot": rot, "parent": anchor})

func _floor(w: float, d: float, x: float, at: float, host: StaticBody3D = null) -> void:
	_box(&"DECK", p(x, at, -0.25), Vector3(w, 0.5, d), Vector3.ZERO, host)

func _block(x: float, d: float, h: float, w: float, length: float, kind := &"BLOCK") -> void:
	_box(kind, p(x, d, h * 0.5), Vector3(w, h, length))

func _span(x: float, d: float, h: float, w: float, length: float) -> void:
	_box(&"SPAN", p(x, d, h - 0.25), Vector3(w, 0.5, length))

func _ramp(x: float, base: float, top: float, h := 3.0, w := 3.0, start := 0.0) -> void:
	var angle := atan2(h, absf(top - base)) * signf(top - base)
	var centre := p(x, (base + top) * 0.5, start + h * 0.5) - Basis(Vector3.RIGHT, angle).y * 0.1
	_box(&"RAMP", centre, Vector3(w, 0.2, Vector2(top - base, h).length()), Vector3(angle, 0, 0))

func _shell() -> void:
	if key == "L04A":
		_floor(width, 13, 0, 6.5)
		_floor(width, 12, 0, 28)
	elif key != "L03C":
		_floor(width, depth, 0, depth * 0.5)
	else:
		_floor(width, 11, 0, 5.5)
		_floor(width, 15, 0, 28.5)
		for side: int in [-1, 1]:
			_floor(9, 10, 11.5 * side, 16)
		bridge = StaticBody3D.new()
		bridge.name = "Bascule"
		equipment.add_child(bridge)
		_floor(5, 10, 0, 16, bridge)
	_box(&"ROOF", p(0, depth * 0.5, height + 0.25), Vector3(width, 0.5, depth))
	_box(&"SOUTH", p(0, -0.25, height * 0.5), Vector3(width, height, 0.5))
	for sign_: int in [-1, 1]:
		_box(&"WALL", p(sign_ * (width * 0.5 + 0.25), depth * 0.5, height * 0.5), Vector3(0.5, height, depth))
		var shoulder := width * 0.25 - 1.0
		_box(&"NORTH", p(sign_ * (2.0 + shoulder), depth + 0.25, height * 0.5), Vector3(2 * shoulder, height, 0.5))
		_box(&"HALL", p(sign_ * 3.25, depth + 3, 2.5), Vector3(0.5, 5, 6))
	_box(&"NORTH", p(0, depth + 0.25, 2.0 + height * 0.5), Vector3(4, height - 4, 0.5))
	_box(&"GATE", p(0, depth + 0.23, 2), Vector3(4, 4, 0.44), Vector3.ZERO, gate)
	_box(&"HALL", p(0, depth + 3, -0.25), Vector3(6, 0.5, 6))
	_box(&"HALL", p(0, depth + 3, 5.25), Vector3(6, 0.5, 6))
	_box(&"HALL", p(0, depth + 6.25, 2.5), Vector3(6, 5, 0.5))

func _layout() -> void:
	match key:
		"L01B":
			for side: int in [-1, 1]:
				_block(side * 6, 14, 4, 2, 3, &"PILLAR")
			_span(-11, 17, 3, 4, 10)
			_ramp(-11, 5, 12)
			_ramp(-11, 28, 22)
			markers["Z01"] = p(-12.65, 17, 4.25)
		"L01C":
			_block(-7, 10, 3, 5, 5, &"LIFT")
			_block(7, 21, 3, 5, 5, &"LIFT")
			_ramp(-7, 1, 7.5)
			_ramp(7, 30, 23.5)
			_span(-11.25, 12, 3, 3.5, 8)
			_span(11.25, 19, 3, 3.5, 8)
			_ramp(-11.25, 23, 16)
			_ramp(11.25, 8, 15)
			markers["PIPE"] = p(0, 30, 1.18)
		"L02A":
			_block(-5, 12, 3, 6, 9, &"CART")
			_ramp(-5, 1, 7.5)
			markers["W2"] = p(2, 7, 1.1)
		"L02B":
			_span(0, 16, 3, 8, 16)
			_ramp(-2, 1, 8)
			_ramp(2, 31, 24)
			_block(12, 17, 4.2, 1, 10, &"PRESS")
			markers["R1"] = p(-16.65, 22, 1.25)
		"L02C":
			_span(13, 24, 3, 4, 8)
			_ramp(13, 13, 20)
			markers["Z02"] = p(14.65, 24, 4.2)
			_lane(19, p(0, 31, 3))
		"L03A":
			_block(0, 16, 1, 8, 4, &"SCALE")
			_ramp(0, 11, 14, 1)
			markers["BADGE"] = p(0, 6, 1.1)
		"L03B":
			for side: int in [-1, 1]:
				_block(8 * side, 17, 3, 8, 8, &"SCALE")
				_ramp(8 * side, 6, 13)
				_ramp(8 * side, 28, 21)
				markers["PIN_L" if side < 0 else "PIN_R"] = p(8 * side, 20, 4)
			_span(13.5, 17, 3, 3, 4)
			markers["Z03"] = p(14.65, 17, 4.25)
		"R1":
			_lane(8, p(3, 14, 2))
			_lane(20, p(0, 25, 6))
			_lane(32, p(0, 27, 2))
		"FREE":
			_outside()
		_:
			if key.left(3) in ["L07", "L08", "L09"]:
				preload("res://levels/arena/habitat.gd").lay(self)
			else:
				AirDecks.lay(self)

func deploy(value: bool) -> void:
	deployed = value
	assistance.visible = value
	assistance.collision_layer = Layers.WORLD if value else 0

func _target(code: String, point: Vector3, hp: int, radius := 0.95) -> void:
	var zone := Area3D.new()
	zone.position = point
	zone.collision_layer = Layers.MECHANISM
	zone.collision_mask = 0
	zone.monitoring = false
	var shape := SphereShape3D.new()
	shape.radius = radius
	var hit := CollisionShape3D.new()
	hit.shape = shape
	zone.add_child(hit)
	equipment.add_child(zone)
	destructibles[code] = {"zone": zone, "hp": hp, "max": hp}

func _lane(d: float, target: Vector3, altitude := 0.0, offset := 0.0) -> void:
	pads.append(p(0, d, altitude))
	emitters.append(p(0, d + (offset if offset else (6.0 if not trial else 4.0)), altitude + 1))
	var receiver := Area3D.new()
	receiver.position = target
	receiver.collision_layer = Layers.MECHANISM
	receiver.collision_mask = 0
	receiver.monitoring = false
	var hit := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.85
	hit.shape = ball
	receiver.add_child(hit)
	equipment.add_child(receiver)
	targets.append(receiver)

func socket(a: Vector3, b: Vector3) -> void:
	sockets.append(PackedVector3Array([a, b]))

func _outside() -> void:
	socket(p(-8, 12, 1), p(8, 12, 1))
	socket(p(-8, 45, 1), p(8, 45, 1))
	# A shipyard open to the sky. Two longitudinal galleries, three cross
	# routes, low launch wells and diagonal overpasses leave the centre open.
	for side: int in [-1, 1]:
		var offset := 4 * side
		_span(side * 20, 32, 4, 8, 34)
		_ramp(side * 20, 5, 15, 4, 5)
		_ramp(side * 20, 59, 49, 4, 5)
		_block(10 * side, 20 + offset, 4, 6, 6, &"LIFT")
		_span(14.5 * side, 20 + offset, 4, 3, 5)
		_ramp(10 * side, 8 + offset, 17 + offset, 4, 4)
		_block(-10 * side, 44 + offset, 4, 6, 6, &"LIFT")
		_span(-14.5 * side, 44 + offset, 4, 3, 5)
		_ramp(-10 * side, 56 + offset, 47 + offset, 4, 4)
		_block(23 * side, 32, 9, 2, 3, &"PILLAR")
		_block(6 * side, 32, 7.5, 2, 4, &"PILLAR")
		_span(11 * side, 32, 7.5, 8, 4)
		_ramp(14 * side, 22, 30, 3.5, 3, 4)
		_span(14 * side, 21, 4, 4, 2.0)
		_span(side * 8.5, 32 + 20 * side, 6.5, 8, 4)
		lifts.append(p(3 * side, 32 + 16 * side))
		lifts.append(p(10 * side, 32))
		rings.append(p(0, 32 + side * 20, 10))
		rings.append(p(17 * side, 32, 12))
		rings.append(p(9 * side, 19 + offset, 9))
		rings.append(p(-9 * side, 45 + offset, 9))
	rings.append(p(0, 32, 13))
	_span(0, 32, 7.5, 10, 4)
	# Start on the south side of the first high bridge.
	spawn.position = p(0, 6)

func _ports(order: String) -> void:
	var groups := {
		"W": [p(4 - width * 0.5, depth * 0.5)],
		"E": [p(width * 0.5 - 4, depth * 0.5)],
		"N": [p(width * 0.25, depth - 4), p(-width * 0.25, depth - 4)],
		"S": [p(-width * 0.25, 4), p(width * 0.25, 4)],
	}
	if free_mode:
		groups["N"] = [p(-4, 26), p(4, 27), p(-12, 59), p(13, 59)]
		groups["W"] = [p(-18, 24, 4), p(-20, 40, 4), p(-14, 9)]
		groups["E"] = [p(18, 28, 4), p(20, 44, 4), p(14, 8)]
		groups["S"] = [p(-7, 4), p(7, 4)]
	if key == "L01C":
		groups["W"] = [p(-13.5, 20), p(-3, 24)]
	if key == "L02A":
		groups["N"].append(p(0, 16))
	if key == "L02B":
		groups["E"] = [p(14.5, 16), p(8, 23)]
	if key == "L03A":
		groups["N"].append(p(0, 21))
	for letter in order:
		for point: Vector3 in groups[letter]:
			if not ports.has(point):
				ports.append(point)
	for letter: String in groups:
		for point: Vector3 in groups[letter]:
			if not ports.has(point):
				reserve.append(point)
	for side: int in [-1, 1]:
		reserve.append(p(side * (width * 0.5 - 2.5), depth - 3))
		reserve.append(p(side * (width * 0.5 - 2.5), 3))

func belt(feet: Vector3) -> Vector3:
	if key == "L02C" and not opened and feet.y < 0.15 and absf(absf(feet.x) - 7.0) <= 2.0 and -feet.z >= 6 and -feet.z <= 30:
		return Vector3.BACK * V.lane_speed
	return Vector3.ZERO

func open() -> void:
	opened = true
	gate.collision_layer = 0
	gate.visible = false

func set_bridge(active: bool) -> void:
	if bridge:
		bridge.collision_layer = Layers.WORLD if active else 0
		bridge.visible = active
