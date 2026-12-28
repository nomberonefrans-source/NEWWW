class_name ProjectileWorld
extends RefCounted
## Advance only objects that already existed at the start of the tick.
## Priority inside the tie tolerance: world, glove, oldest eligible line, target.

enum Contact { WALL, PALM, CABLE, BODY }

class First:
	var t := INF
	var type := Contact.BODY
	var object: Variant

	func consider(fraction: float, kind: Contact, value: Variant = null) -> void:
		if not is_finite(fraction):
			return
		if fraction < t - QueryWorld.TIE or (absf(fraction - t) <= QueryWorld.TIE and kind < type):
			t = fraction
			type = kind
			object = value

var shots: Array[Shot] = []
var _next_id := 1
var rules: Ruleset
var query: QueryWorld
var cables: CableField
var palm: Palm

func _init(config: Ruleset, space: QueryWorld, field: CableField, glove: Palm) -> void:
	rules = config
	query = space
	cables = field
	palm = glove

func spawn(kind: Shot.Kind, origin: Vector3, velocity: Vector3, tick: int,
		channel: StringName = &"", damage: int = 0) -> Shot:
	var shot := Shot.new(_next_id, kind, origin, velocity, tick, rules, channel, damage)
	_next_id += 1
	shots.append(shot)
	return shot

func retire_hostile() -> void:
	for index in range(shots.size() - 1, -1, -1):
		var shot := shots[index]
		if shot.channel.is_empty() and shot.kind in [Shot.Kind.RING, Shot.Kind.BLOCKED]:
			shot.consumed = true
			shots.remove_at(index)

func release(batch: CableField.Batch, tick: int) -> void:
	for token in batch.launches:
		var origin: Vector3 = token.origin
		var course := origin.direction_to(token.goal)
		spawn(Shot.Kind.RETURNED, origin, course * rules.return_speed, tick, token.channel, rules.return_damage)

func _palm_contact(a: Vector3, b: Vector3, eye: Vector3, forward: Vector3) -> float:
	var enter := QueryWorld.sweep_line(a, b, eye, eye, rules.palm_range)
	if not is_finite(enter):
		return INF
	if palm.in_sector(eye, forward, a.lerp(b, enter)):
		return enter
	# A shot can also enter from the side while already inside the radius.
	var offset := a - eye
	var motion := b - a
	var h := offset.dot(forward)
	var k := motion.dot(forward)
	var cosine2 := pow(cos(deg_to_rad(rules.palm_angle * 0.5)), 2.0)
	var u := k * k - cosine2 * motion.length_squared()
	var v := 2.0 * (h * k - cosine2 * offset.dot(motion))
	var w := h * h - cosine2 * offset.length_squared()
	var d := v * v - 4.0 * u * w
	var roots: Array[float] = []
	if absf(u) < 1e-8:
		if absf(v) > 1e-8:
			roots.append(-w / v)
	elif d >= 0.0:
		roots.append((-v - sqrt(d)) / (2.0 * u))
		roots.append((-v + sqrt(d)) / (2.0 * u))
		roots.sort()
	for t in roots:
		if t >= enter and t <= 1.0 and palm.in_sector(eye, forward, a.lerp(b, minf(1, t + 0.00001))):
			return t
	return INF

func _first(shot: Shot, end: Vector3, tick: int, eye: Vector3, facing: Vector3) -> First:
	var contact := First.new()
	var start := shot.position
	var wall := query.sphere_cast(start, end, shot.radius, Layers.WORLD)
	if not wall.is_empty():
		contact.consider(wall.t, Contact.WALL, wall.collider)
	if shot.kind == Shot.Kind.RING:
		if palm.active(tick):
			contact.consider(_palm_contact(start, end, eye, facing), Contact.PALM)
		for line in cables.active:
			if line.charges.size() >= rules.capacity:
				continue
			var t := QueryWorld.sweep_line(start, end, line.a, line.b, shot.radius + rules.catch_radius)
			contact.consider(t, Contact.CABLE, line)
	var friendly := shot.kind in [Shot.Kind.RETURNED, Shot.Kind.DEFLECTED]
	var mask := Layers.MECHANISM | Layers.HURT if friendly else Layers.HERO
	if not shot.channel.is_empty():
		mask = Layers.MECHANISM if friendly else 0
	if mask:
		var body := query.sphere_cast(start, end, shot.radius, mask)
		if not body.is_empty():
			contact.consider(body.t, Contact.BODY, body.collider)
	return contact

func advance(tick: int, dt: float, eye: Vector3, facing: Vector3, aim: Vector3) -> Array[Dictionary]:
	var impacts: Array[Dictionary] = []
	var count := shots.size()
	for index in range(count):
		var shot := shots[index]
		if shot.consumed or tick <= shot.born:
			continue
		if tick >= shot.expires:
			shot.consumed = true
			continue
		var end := shot.position + shot.velocity * dt
		var contact := _first(shot, end, tick, eye, facing)
		if not is_finite(contact.t):
			shot.position = end
			continue
		shot.position = shot.position.lerp(end, contact.t)
		match contact.type:
			Contact.CABLE:
				cables.capture(shot, contact.object, tick)
			Contact.PALM:
				shot.consumed = true
				palm.parry(not shot.channel.is_empty())
				var velocity := shot.position.direction_to(aim) * rules.return_speed
				spawn(Shot.Kind.DEFLECTED, shot.position, velocity, tick, shot.channel, rules.deflect_damage)
			Contact.WALL, Contact.BODY:
				shot.consumed = true
				impacts.append({"shot": shot, "collider": contact.object, "point": shot.position})
	for i in range(shots.size() - 1, -1, -1):
		if shots[i].consumed:
			shots.remove_at(i)
	return impacts
