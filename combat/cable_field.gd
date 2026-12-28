class_name CableField
extends RefCounted

signal cable_created(id: int, a: Vector3, b: Vector3, end_tick: int)
signal cable_removed(id: int, reason: StringName)
signal charge_changed(id: int, count: int, training: bool)
signal snapped
signal empty_click

class Line:
	var id: int
	var a: Vector3
	var b: Vector3
	var expires: int
	var crossed := {}
	var charges: Array[StringName] = []

	func middle() -> Vector3:
		return (a + b) * 0.5

class Burst:
	var a: Vector3
	var b: Vector3
	var radius: float
	var damage: int

	func _init(start: Vector3, end: Vector3, size: float, power: int) -> void:
		a = start
		b = end
		radius = size
		damage = power

	func hits(point: Vector3, query: QueryWorld) -> bool:
		var source := QueryWorld.nearest(point, a, b)
		return source.distance_to(point) <= radius and query.clear(source, point)

class Batch:
	var bursts: Array[Burst] = []
	var launches: Array[Dictionary] = []
	var cross_origin := Vector3.INF

	func damage_at(point: Vector3, query: QueryWorld) -> int:
		var amount := 0
		for burst in bursts:
			if burst.hits(point, query):
				amount += burst.damage
		return amount

var active: Array[Line] = []
var rules: Ruleset
var query: QueryWorld
var _next_id := 1
var _snap_until := -1

func _init(config: Ruleset, space: QueryWorld) -> void:
	rules = config
	query = space

func add(a: Vector3, b: Vector3, tick: int) -> int:
	if a.distance_to(b) < rules.min_line or not query.clear(a, b):
		return -1
	if active.size() == rules.line_limit:
		_remove(active[0], &"replaced")
	var line := Line.new()
	line.id = _next_id
	_next_id += 1
	line.a = a
	line.b = b
	line.expires = tick + rules.line_life
	active.append(line)
	cable_created.emit(line.id, a, b, line.expires)
	return line.id

func _remove(line: Line, reason: StringName) -> void:
	active.erase(line)
	cable_removed.emit(line.id, reason)

func expire(tick: int) -> void:
	for i in range(active.size() - 1, -1, -1):
		var line := active[i]
		if tick >= line.expires:
			_remove(line, &"timeout")
		elif not query.clear(line.a, line.b):
			_remove(line, &"cut")
	if _snap_until >= 0 and tick >= _snap_until:
		_snap_until = -1
		empty_click.emit()

func cross(id: int, start: Vector3, end: Vector3, height: float, radius: float) -> int:
	var damage := 0
	for line in active:
		if line.crossed.has(id):
			continue
		# Dashes are horizontal. Project the cable height onto the moving capsule axis.
		var a := start + Vector3.UP * clampf(line.a.y - start.y, radius, height - radius)
		var b := end + Vector3.UP * clampf(line.a.y - end.y, radius, height - radius)
		var t := QueryWorld.sweep_line(a, b, line.a, line.b, radius + rules.catch_radius)
		if is_finite(t):
			var p := a.lerp(b, t)
			if query.clear(QueryWorld.nearest(p, line.a, line.b), p):
				line.crossed[id] = true
				damage += rules.trip_damage
	return damage

func capture(shot: Shot, line: Line, tick: int) -> bool:
	if shot.consumed or shot.kind != Shot.Kind.RING or tick >= shot.expires:
		return false
	if tick >= line.expires or line.charges.size() >= rules.capacity or not active.has(line):
		return false
	shot.consumed = true
	line.charges.append(shot.channel)
	charge_changed.emit(line.id, line.charges.size(), not shot.channel.is_empty())
	return true

func intersection() -> Vector3:
	if active.size() != 2:
		return Vector3.INF
	var a := active[0]
	var b := active[1]
	var cosine := absf(a.a.direction_to(a.b).dot(b.a.direction_to(b.b)))
	if cosine > cos(deg_to_rad(rules.cross_angle)) + 0.000001:
		return Vector3.INF
	var pair := Geometry3D.get_closest_points_between_segments(a.a, a.b, b.a, b.b)
	if pair[0].distance_to(pair[1]) > rules.cross_gap + 0.000001 or not query.clear(pair[0], pair[1]):
		return Vector3.INF
	return (pair[0] + pair[1]) * 0.5

func snap(pressed: bool, aim: Vector3, tick: int, mark := Vector3.INF) -> Batch:
	if pressed:
		_snap_until = tick + rules.snap_buffer
	if tick >= _snap_until or active.is_empty():
		return null
	_snap_until = -1
	var batch := Batch.new()
	batch.cross_origin = intersection()
	var lines := active
	active = []
	for line in lines:
		# Training tokens unlock just their own receiver and add no combat damage.
		var damage := rules.burst_damage + rules.charge_bonus * line.charges.count(&"")
		batch.bursts.append(Burst.new(line.a, line.b, rules.burst_radius, damage))
		var source := line.middle()
		var goal := aim
		if mark.is_finite() and source.distance_to(mark) > rules.shot_radius and query.clear(source, mark):
			goal = mark
		for channel in line.charges:
			batch.launches.append({"origin": source, "goal": goal, "channel": channel})
		cable_removed.emit(line.id, &"snap")
	if batch.cross_origin.is_finite():
		var p := batch.cross_origin
		batch.bursts.append(Burst.new(p, p, rules.cross_radius, rules.cross_damage))
	snapped.emit()
	return batch
