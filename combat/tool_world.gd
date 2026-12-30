class_name ToolWorld
extends RefCounted
## Tools share the arena query and damage queue. A flight starts at the hand
## and only moves on subsequent ticks. All distances are in world metres.

enum Kind { SPEAR, DRILL, GLOB, WAVE, DISC }

class Flight:
	var id: int
	var kind: Kind
	var position: Vector3
	var velocity: Vector3
	var born: int
	var life := INF
	var distance := INF
	var power: int
	var seen := {}
	var returning := false
	var redirected := false
	var bonus := 0
	var bounces := 0
	var spent := false
	var remainder := 0.0

class Pool:
	var id: int
	var centre: Vector3
	var expires: int

signal trace(start: Vector3, end: Vector3, mode: StringName)
signal effect(mode: StringName, point: Vector3)
signal mechanism(zone: Object, amount: int)
signal chained(targets: int)
signal silenced

var discharge := Callable()

var rules: Ruleset
var query: QueryWorld
var hero: PlayerMotor
var hits: DamageQueue
var field: CableField
var rack: WeaponRack
var flights: Array[Flight] = []
var pools: Array[Pool] = []
var resonator := Vector3.INF
var resonator_normal := Vector3.UP
var resonator_until := -1
var discs := 0
var recallable := 0
var _next_id := 0

func _init(player: PlayerMotor, damage: DamageQueue, lines: CableField, weapons: WeaponRack) -> void:
	hero = player
	hits = damage
	field = lines
	rack = weapons
	query = rack.query
	rules = rack.rules

func _ray(start: Vector3, end: Vector3, hand: Vector3) -> Dictionary:
	var result := query.ray(start, end, Layers.PLAYER_SHOT)
	if not result.is_empty():
		end = result.position
	var wall := query.ray(start, hand, Layers.WORLD)
	if wall.is_empty():
		wall = query.ray(hand, end, Layers.WORLD)
	if not wall.is_empty():
		result = wall
		end = result.position
	trace.emit(hand, end, &"PELLET")
	return result

func _bellows(plan: Dictionary, attack: int) -> void:
	var source: Vector3 = plan.start
	var forward: Vector3 = plan.forward
	if plan.alt:
		hero.impulse(-forward * rules.shove_recoil)
		var threshold := cos(deg_to_rad(rules.shove_angle))
		_mechanism(plan.collider, rules.shove_damage)
		for enemy in hits.enemies:
			var point := enemy.centre()
			if source.distance_to(point) > rules.shove_distance or forward.dot(source.direction_to(point)) < threshold:
				continue
			if query.clear(source, point) and query.clear(plan.hand, point):
				enemy.shoved(forward, plan.tick)
				hits.hit(enemy, rules.shove_damage, &"BELLOWS", source, 2, null, attack)
		effect.emit(&"blast", plan.hand)
		return
	var ray := forward.rotated(hero.camera.global_basis.x, deg_to_rad(rules.pellet_angle))
	for i in range(8):
		var direction := forward if i == 0 else ray.rotated(forward, TAU * (i - 1) / 7.0)
		var result := _ray(source, source + direction * rules.pellet_range, plan.hand)
		if result.is_empty():
			continue
		var distance := source.distance_to(result.position)
		var falloff := clampf(inverse_lerp(rules.pellet_range, rules.pellet_full, distance), 0, 1)
		_mechanism(result.collider, roundi(rules.pellet_damage * falloff))
		hits.hit(hits.find(result.collider), rules.pellet_damage * falloff,
				&"BELLOWS", source, 2, result.collider, attack, i)

func _mechanism(zone: Object, amount: int) -> void:
	if zone is Area3D and zone.collision_layer & Layers.MECHANISM and amount > 0:
		mechanism.emit(zone, amount)

func deposit(point: Vector3, tick: int) -> void:
	if discharge.is_valid():
		point = discharge.call(point)
	var floor_hit := query.ray(point + Vector3.UP * 0.1, point + Vector3.DOWN * rules.pool_drop, Layers.WORLD)
	if floor_hit.is_empty() or floor_hit.normal.y < 0.68:
		return
	var pool := Pool.new()
	_next_id += 1
	pool.id = _next_id
	pool.centre = floor_hit.position + Vector3.UP * 0.02
	pool.expires = tick + rules.pool_life
	if pools.size() >= rules.pool_limit:
		pools.pop_front()
	pools.append(pool)
	_wet(pool, tick)
	effect.emit(&"splash", pool.centre)

func _inside(pool: Pool, enemy: Runner) -> bool:
	var offset := enemy.global_position - pool.centre
	return absf(offset.y) < 0.6 and offset.slide(Vector3.UP).length() <= rules.pool_radius and query.clear(pool.centre, enemy.centre())

func _wet(pool: Pool, tick: int) -> void:
	for enemy in hits.enemies:
		if tick >= enemy.dry_until and _inside(pool, enemy):
			enemy.wet_until = tick + rules.wet_ticks + 1

func _next_arc(origin: Vector3, skip: Array[Runner], now: int, pool: Pool = null) -> Runner:
	var best: Runner
	var minimum := rules.arc_reach
	for enemy in hits.enemies:
		if enemy in skip or enemy.hp <= 0 or now >= enemy.wet_until:
			continue
		if pool and not _inside(pool, enemy):
			continue
		var distance := enemy.centre().distance_to(origin)
		if distance > minimum or (best and distance == minimum and enemy.id > best.id):
			continue
		if query.clear(origin, enemy.centre()):
			best = enemy
			minimum = distance
	return best

func _arc(plan: Dictionary, attack: int) -> void:
	_mechanism(plan.collider, rules.arc_damage[0])
	var first := hits.find(plan.collider)
	var seen: Array[Runner] = []
	var previous: Vector3 = plan.hand
	if not first:
		for pool in pools:
			if pool.centre.distance_to(plan.position) <= rules.pool_radius:
				first = _next_arc(pool.centre, seen, plan.tick, pool)
				if not first:
					pools.erase(pool)
				break
	if not first:
		trace.emit(previous, plan.position, &"ARC")
		return
	for amount in rules.arc_damage:
		var point := first.centre()
		trace.emit(previous, point, &"ARC")
		var zone: Object = plan.collider if seen.is_empty() else null
		hits.hit(first, amount, &"ARC", previous, 4, zone, attack)
		if first.wet_until <= plan.tick:
			break
		seen.append(first)
		previous = point
		first = _next_arc(point, seen, plan.tick)
		if not first:
			break
	chained.emit(seen.size())

func _detonate(tick: int) -> void:
	var attack := hits.new_attack()
	for enemy in hits.enemies:
		var point := enemy.centre()
		if point.distance_to(resonator) <= rules.resonator_radius and query.clear(resonator, point):
			if enemy is Specialist and enemy.kind == Runner.Kind.SEAM and enemy.connected_until > tick:
				enemy.disconnect_beam()
				silenced.emit()
			elif enemy.guarded(tick) and enemy.guard is Specialist:
				enemy.guard.disconnect_beam()
				silenced.emit()
			enemy.silent_until = tick + rules.silence_ticks
			hits.hit(enemy, rules.resonator_damage, &"RESONANCE", resonator, 5, null, attack)
	var delta := hero.global_position - resonator
	if delta.y >= -0.1 and delta.length() <= rules.resonator_radius and query.clear(resonator, hero.camera.global_position):
		hero.impulse(Vector3.UP * rules.resonator_launch)
	effect.emit(&"resonate", resonator)
	resonator = Vector3.INF

func _launch(kind: Kind, plan: Dictionary, speed: float, power: int, distance := INF) -> Flight:
	var flight := Flight.new()
	_next_id += 1
	flight.id = _next_id
	flight.kind = kind
	flight.born = plan.tick
	flight.position = plan.hand
	# A muzzle embedded on the far side of a thin wall must not bypass it.
	if not query.clear(plan.start, plan.hand):
		flight.position = plan.start
	var direction := flight.position.direction_to(plan.position)
	if direction.dot(plan.forward) <= 0:
		flight.position = plan.start
		direction = plan.forward
	flight.velocity = direction * speed
	flight.power = power
	flight.distance = distance
	flights.append(flight)
	return flight

func _recall() -> void:
	for flight in flights:
		if flight.kind != Kind.DISC or flight.returning:
			continue
		flight.returning = true
		flight.power = rules.recall_damage
		flight.bonus = 0
		flight.seen.clear()
		flight.life = INF
		flight.distance = rules.reach * 2.0
		recallable -= 1

func fire(plan: Dictionary) -> void:
	if plan.is_empty() or plan.get("spent", false):
		return
	var damage := rack.commit(plan)
	if not plan.get("spent", false):
		return
	var attack := hits.new_attack()
	match plan.slot:
		1:
			if damage > 0:
				var machine := hits.find(plan.collider)
				if machine:
					hits.hit(machine, damage, &"PUNCH", plan.start, 1, plan.collider, attack)
				elif plan.collider:
					_mechanism(plan.collider, damage)
		2: _bellows(plan, attack)
		3:
			if plan.alt:
				_launch(Kind.DRILL, plan, rules.drill_speed, rules.drill_damage, rules.spear_range)
			else:
				_launch(Kind.SPEAR, plan, rules.spear_speed, rules.spear_damage, rules.spear_range)
		4:
			if plan.alt:
				_arc(plan, attack)
			else:
				_launch(Kind.GLOB, plan, rules.glob_speed, rules.glob_damage, rules.reach)
		5:
			if plan.alt:
				resonator = plan.position + plan.normal * 0.04
				resonator_normal = plan.normal
				resonator_until = plan.tick + rules.resonator_life
				effect.emit(&"place", resonator)
			else:
				_launch(Kind.WAVE, plan, rules.wave_speed, rules.wave_damage, rules.wave_range)
		6:
			if plan.alt:
				_recall()
			else:
				var disc := _launch(Kind.DISC, plan, rules.disc_speed, rules.disc_damage)
				disc.life = plan.tick + rules.disc_life + 1
				discs += 1
				recallable += 1

func _impact(flight: Flight, enemy: Runner, zone: Object, at: Vector3, tick: int) -> void:
	var origin := flight.position
	var power := flight.power + flight.bonus
	var weapon := 3
	var method := &"LANCET"
	match flight.kind:
		Kind.SPEAR:
			if enemy.heavy:
				enemy.anchor_until = tick + rules.anchor_life
			else:
				var wall := query.ray(enemy.centre(), enemy.centre() + flight.velocity.normalized() * rules.spear_pin_depth, Layers.WORLD)
				if not wall.is_empty() and absf(wall.normal.y) < 0.65:
					enemy.stun(tick, rules.pin_ticks)
					enemy.pin_until = tick + rules.pin_ticks
					enemy.pin_shift = (wall.position - enemy.centre()).slide(Vector3.UP)
					enemy.push_until = -1
					enemy.lift = 0
			flight.spent = true
		Kind.DRILL:
			method = &"DRILL"
			enemy.drilled_until = tick + rules.drill_ticks
			flight.spent = true
		Kind.GLOB:
			method = &"BRINE"
			weapon = 4
			deposit(at, tick)
			flight.spent = true
		Kind.WAVE:
			method = &"CHOIR"
			weapon = 5
			if tick < enemy.pin_until:
				enemy.pin_until = -1
				enemy.until = tick
				power += rules.unpin_damage
			flight.spent = flight.seen.size() + 1 >= rules.wave_pierce
		Kind.DISC:
			weapon = 6
			method = &"RECALL" if flight.returning else &"BREAKER"
			flight.bonus = 0
	flight.seen[enemy.id] = true
	hits.hit(enemy, power, method, origin, weapon, zone)
	effect.emit(&"impact", at)

func _through(flight: Flight, end: Vector3, tick: int) -> void:
	# Sweep the entire segment, including the portion after a reflection.
	var radius := rules.wave_width * 0.5 if flight.kind == Kind.WAVE else rules.shot_radius
	var contacts: Array[Dictionary] = []
	var a := flight.position
	if flight.kind == Kind.WAVE and resonator.is_finite():
		var time := QueryWorld.sweep_line(a, end, resonator, resonator, radius + rules.resonator_size)
		if is_finite(time) and query.clear(a.lerp(end, time), resonator):
			contacts.append({"t": time, "enemy": null})
	for enemy in hits.enemies:
		if enemy.hp == 0 or flight.seen.has(enemy.id):
			continue
		var low := enemy.global_position + Vector3.UP * enemy.hurt_radius
		var high := enemy.global_position + Vector3.UP * (enemy.height - enemy.hurt_radius)
		var t := QueryWorld.sweep_line(a, end, low, high, radius + enemy.hurt_radius)
		var zone := enemy.body
		if enemy is BossCore:
			var part: Dictionary = enemy.sweep(a, end, radius)
			if part.t <= t and is_finite(part.t):
				t = part.t
				zone = part.zone
		elif enemy.eye.collision_layer:
			var p := enemy.eye.global_position
			var eye_t := QueryWorld.sweep_line(a, end, p, p, radius + 0.21)
			if eye_t <= t and is_finite(eye_t):
				t = eye_t
				zone = enemy.eye
		if not is_finite(t) or not query.clear(a.lerp(end, t), enemy.centre()):
			continue
		contacts.append({"t": t, "enemy": enemy, "zone": zone})
	contacts.sort_custom(func(left: Dictionary, right: Dictionary) -> bool: return left.t < right.t)
	for contact in contacts:
		if not contact.enemy:
			_detonate(tick)
		else:
			_impact(flight, contact.enemy, contact.zone, a.lerp(end, contact.t), tick)
		if flight.spent:
			break

func _move(flight: Flight, tick: int, dt: float, aim: Vector3) -> void:
	if tick <= flight.born:
		return
	if tick >= flight.life:
		flight.spent = true
		return
	var hand := hero.hand.global_position
	if flight.returning:
		if flight.position.is_equal_approx(hand):
			flight.spent = true
			return
		flight.velocity = flight.position.direction_to(hand) * rules.recall_speed
	if flight.kind == Kind.GLOB:
		flight.velocity.y -= rules.glob_gravity * dt * 0.5
	var left := minf(flight.distance, flight.velocity.length() * dt + flight.remainder)
	flight.remainder = 0.0
	for i in range(6):
		if flight.spent or left <= 0.00001:
			break
		var start := flight.position
		var direction := flight.velocity.normalized()
		var end := start + direction * left
		if flight.returning and start.distance_to(hand) <= left:
			end = hand
		var wall := query.ray(start, end, Layers.WORLD | Layers.MECHANISM)
		if not wall.is_empty():
			end = wall.position
		var redirect := INF
		if flight.kind == Kind.DISC and not flight.redirected and not flight.returning:
			for line in field.active:
				redirect = minf(redirect, QueryWorld.sweep_line(start, end, line.a, line.b, rules.catch_radius))
			if redirect < 1.0:
				end = start.lerp(end, redirect)
		_through(flight, end, tick)
		var distance := start.distance_to(end)
		left = maxf(0, left - distance)
		flight.distance -= distance
		flight.position = end
		if flight.spent or flight.distance <= 0.00001 or (flight.returning and end.is_equal_approx(hand)):
			flight.spent = true
			break
		if redirect < 1.0:
			flight.redirected = true
			flight.bonus = rules.redirect_bonus
			if not end.is_equal_approx(aim):
				flight.velocity = end.direction_to(aim) * rules.disc_speed
			effect.emit(&"redirect", end)
			continue
		if wall.is_empty():
			left = 0
			break
		_mechanism(wall.collider, flight.power + flight.bonus)
		effect.emit(&"impact", end)
		if flight.kind == Kind.DISC and not flight.returning and flight.bounces < rules.disc_bounces and not wall.normal.is_zero_approx():
			flight.velocity = flight.velocity.bounce(wall.normal)
			flight.position += wall.normal * 0.002
			flight.bounces += 1
			flight.seen.clear()
		else:
			if flight.kind == Kind.GLOB:
				deposit(end + wall.normal * 0.04, tick)
			flight.spent = true
	flight.remainder = left
	if flight.kind == Kind.GLOB:
		flight.velocity.y -= rules.glob_gravity * dt * 0.5

func advance(tick: int, dt: float, aim: Vector3) -> void:
	if tick >= resonator_until:
		resonator = Vector3.INF
	while not pools.is_empty() and tick >= pools[0].expires:
		pools.pop_front()
	for pool in pools:
		_wet(pool, tick)
	for flight in flights:
		_move(flight, tick, dt, aim)
	for i in range(flights.size() - 1, -1, -1):
		var flight := flights[i]
		if flight.spent:
			if flight.kind == Kind.DISC:
				discs -= 1
				if not flight.returning:
					recallable -= 1
			flights.remove_at(i)
