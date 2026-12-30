class_name EncounterDirector
extends RefCounted
## All queued and announced machines reserve budget. A wave ends only when
## the queue, pending warnings and roster have emptied in the same tick.

const V := preload("res://data/voyage.tres")
const SPECIAL := preload("res://actors/enemies/specialist.gd")
const ADVANCED := preload("res://actors/enemies/rig_specialist.gd")
const MACHINE := preload("res://actors/enemies/runner.tscn")

signal warning(point: Vector3)
signal issued(enemy: Runner)
signal wave_closed(number: int)
signal cleared

var deck: Deck
var hero: PlayerMotor
var rules: Ruleset
var query: QueryWorld
var roster: Array[Runner]
var paths := DeckPaths.new()
var warnings: Array[Dictionary] = []
var requests: Array[int] = []
var seed_value := 0
var wave := 0
var finished_waves := 0
var budget := 7
var armed := false
var completed := false
var next_wave := -1
var modifier := ""
var _next_issue := 0
var _next_id := 1
var _cursor := 0
var _queued_at := 0
var _ram_at := -100
var _random := RandomNumberGenerator.new()
var _capsule := CapsuleShape3D.new()
var _recoil: float
var _capacity: int

func _init(space: Deck, player: PlayerMotor, sensor: QueryWorld, enemies: Array[Runner], seed_: int) -> void:
	deck = space
	hero = player
	rules = player.rules
	_recoil = rules.shove_recoil
	_capacity = rules.capacity
	query = sensor
	roster = enemies
	budget = V.difficulty(deck.key)
	seed_value = seed_
	_random.seed = seed_
	if not deck.trial:
		paths.bake(deck)

func threat() -> int:
	var total := 0
	for enemy in roster:
		total += V.costs[enemy.kind]
	for pending in warnings:
		total += V.costs[pending.kind]
	return total

func _free_wave(number: int) -> void:
	budget = mini(16, 6 + number)
	var left := 8 + 3 * number
	requests.append(Runner.Kind.SIGNAL)
	left -= V.costs[Runner.Kind.SIGNAL]
	if number % 5 == 0:
		requests.append(Runner.Kind.ROLLER)
		left -= V.costs[Runner.Kind.ROLLER]
	# The opening wave also introduces one skater at ground level.
	requests.append(Runner.Kind.SKATE)
	left -= V.costs[Runner.Kind.SKATE]
	if number == 1:
		requests.append(Runner.Kind.GULL)
		requests.append(Runner.Kind.SHIELD)
		left -= V.costs[Runner.Kind.GULL] + V.costs[Runner.Kind.SHIELD]
	var kinds := [1, 1, 1, 2, 2, 2, 3, 4]
	if number > 3:
		kinds.append_array([5, 6, 7, 8])
	if number > 5:
		kinds.append_array([9, 10, 11])
	if number > 8:
		kinds.append(12)
	while left > 0:
		var options: Array[int] = []
		for kind: int in kinds:
			if V.costs[kind] <= left and (kind not in [6, 8, 11, 12] or requests.back() != kind):
				options.append(kind)
		var choice := options[_random.randi_range(0, options.size() - 1)]
		requests.append(choice)
		left -= V.costs[choice]
	modifier = ""
	if number % 4 == 0:
		modifier = ["RAIN", "INERTIA", "COPPER"][floori(number / 4.0 - 1) % 3]
	rules.shove_recoil = _recoil * (1.2 if modifier == "INERTIA" else 1.0)
	rules.capacity = _capacity + int(modifier == "COPPER")

func arm(tick: int) -> void:
	if armed or completed:
		return
	armed = true
	wave += 1
	next_wave = -1
	_queued_at = tick
	_next_issue = tick
	if deck.free_mode:
		_free_wave(wave)
	else:
		requests.assign(V.decks[deck.key].waves[wave - 1])

func _free(point: Vector3, kind: int) -> bool:
	if point.distance_to(hero.global_position) < rules.spawn_distance:
		return false
	for entry in warnings:
		if point.distance_to(entry.point) < 2.5:
			return false
	for enemy in roster:
		if enemy.global_position.distance_to(point) < 2.0:
			return false
	var tall := kind == Runner.Kind.ROLLER
	_capsule.radius = rules.runner_radius
	_capsule.height = rules.roller_height if tall else rules.runner_height
	_capsule.radius = rules.roller_radius if tall else rules.runner_radius
	if kind == Runner.Kind.CAISSON:
		_capsule.height = rules.caisson_size
		_capsule.radius = rules.caisson_radius
	if kind in [Runner.Kind.COLLECTOR, Runner.Kind.ORGAN]:
		_capsule.height = rules.magnet_size if kind == Runner.Kind.COLLECTOR else rules.organ_size
		_capsule.radius = rules.magnet_radius if kind == Runner.Kind.COLLECTOR else rules.organ_radius
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = _capsule
	probe.collision_mask = Layers.HERO_MOVE
	probe.transform = Transform3D(Basis.IDENTITY, point + Vector3.UP * (_capsule.height * 0.5 + 0.03))
	var space := deck.get_world_3d().direct_space_state
	if not space.intersect_shape(probe, 1).is_empty():
		return false
	if kind not in [Runner.Kind.GULL, Runner.Kind.NEST]:
		return not query.clear(point + Vector3.UP * 0.08, point + Vector3.DOWN * 0.08)
	return true

func _port(kind: int, fallback: bool) -> Vector3:
	var candidates := deck.ports.duplicate()
	if fallback:
		candidates.append_array(deck.reserve)
	var best := Vector3.INF
	var distance := 0.0
	for index in range(candidates.size()):
		var at := (_cursor + index) % candidates.size()
		var point: Vector3 = candidates[at]
		if kind == Runner.Kind.GULL:
			point.y += rules.gull_height
		elif kind == Runner.Kind.NEST:
			point.y += rules.basket_height
		if not _free(point, kind):
			continue
		if not fallback:
			_cursor = at + 1
			return point
		var gap := point.distance_to(hero.global_position)
		if gap > distance:
			best = point
			distance = gap
	return best

func _already_queued(kind: int) -> bool:
	if kind not in [Runner.Kind.SEAM, Runner.Kind.NEST]:
		return false
	for active in roster:
		if active.kind == kind:
			return true
	for order in warnings:
		if order.kind == kind:
			return true
	return false

func _issue(tick: int) -> void:
	if requests.is_empty() or roster.size() + warnings.size() >= V.list_limit:
		return
	var allowed := budget - threat()
	var age := tick - _queued_at
	var count := 1 if age >= V.reserve_age else requests.size()
	for i in range(count):
		var kind := requests[i]
		if V.costs[kind] > allowed or _already_queued(kind):
			continue
		var fallback := age >= V.stall_ticks
		var point := _port(kind, fallback)
		if not point.is_finite():
			if fallback and age % V.stall_ticks == 0:
				print("PORT | held ", deck.key, " E", kind, " t=", tick)
			return
		requests.remove_at(i)
		if i == 0:
			_queued_at = tick
		var danger := tick + rules.port_ticks * (2 if fallback else 1)
		warnings.append({"kind": kind, "point": point, "until": danger, "retry": null})
		warning.emit(point)
		_next_issue = tick + rules.port_spacing
		return

func _brood(parent: Runner, tick: int) -> void:
	var room := rules.basket_children
	for living in roster:
		if living.owner_id == parent.id:
			room -= 1
	for entry in warnings:
		if entry.get("owner", 0) == parent.id or (entry.retry and entry.retry.owner_id == parent.id):
			room -= 1
	var sites := deck.ports.duplicate()
	sites.append_array(deck.reserve)
	var centre := parent.global_position
	for ring in range(1, 4):
		for i in range(8):
			var point := centre + Vector3.RIGHT.rotated(Vector3.UP, i * PI / 4) * ring * 2.72
			var floor_hit := query.ray(point, point + Vector3.DOWN * 12, Layers.WORLD)
			if not floor_hit.is_empty() and floor_hit.normal.y > 0.98:
				sites.append(floor_hit.position)
	sites.sort_custom(func(a: Vector3, b: Vector3) -> bool:
		return centre.distance_squared_to(a) < centre.distance_squared_to(b))
	for point in sites:
		if room <= 0 or roster.size() + warnings.size() >= V.list_limit or threat() >= budget:
			break
		if _free(point, Runner.Kind.SKATE):
			warnings.append({"kind": Runner.Kind.SKATE, "point": point, "until": tick + rules.port_ticks,
				"owner": parent.id, "retry": null})
			warning.emit(point)
			room -= 1

func _cancel_brood(owner_id: int) -> void:
	for i in range(warnings.size() - 1, -1, -1):
		if warnings[i].get("owner", 0) == owner_id:
			warnings.remove_at(i)

func _deploy(index: int, tick: int) -> void:
	var order := warnings[index]
	warnings.remove_at(index)
	var point: Vector3 = order.point
	var kind: int = order.kind
	var enemy: Runner = order.retry
	if not _free(point, kind):
		if enemy:
			order.point = _port(kind, true)
			if not order.point.is_finite():
				order.point = point
			order.until = tick + rules.port_ticks
			warnings.append(order)
			warning.emit(order.point)
		elif order.has("owner"):
			var new_point := _port(kind, true)
			if new_point.is_finite():
				order.point = new_point
				order.until = tick + rules.port_ticks
				warnings.append(order)
				warning.emit(new_point)
		else:
			requests.push_front(kind)
		return
	var behind := hero.camera.global_position.direction_to(point).dot(-hero.camera.global_basis.z) < 0.0
	if not enemy:
		enemy = MACHINE.instantiate()
		enemy.owner_id = order.get("owner", 0)
		if kind >= Runner.Kind.COMPASS:
			enemy.set_script(ADVANCED)
			enemy.allies = roster
			enemy.sockets = deck.sockets
			if kind == Runner.Kind.NEST:
				enemy.brood_requested.connect(_brood)
				enemy.died.connect(_cancel_brood.bind(_next_id))
		elif kind >= Runner.Kind.SEAM:
			enemy.set_script(SPECIAL)
			enemy.allies = roster
		enemy.position = point
		deck.actors.add_child(enemy)
		enemy.setup(rules, tick, INF, kind, _next_id)
		_next_id += 1
		issued.emit(enemy)
	else:
		enemy.global_position = point
		enemy.visible = true
		enemy.body.collision_layer = Layers.HURT
		enemy.collision_layer = Layers.MACHINE
		enemy.stun(tick, rules.wait_ticks)
		enemy.stuck = 0
	if behind:
		enemy.until = tick + V.warning_duration
		warning.emit(point)
	enemy.facing.look_at(Vector3(hero.global_position.x, point.y, hero.global_position.z))
	enemy.reset_physics_interpolation()
	roster.append(enemy)

func update(tick: int, skip: bool) -> void:
	if not armed and next_wave >= 0 and (skip or tick >= next_wave):
		arm(tick)
	if not armed:
		return
	for i in range(warnings.size() - 1, -1, -1):
		if tick >= warnings[i].until:
			_deploy(i, tick)
	if tick >= _next_issue:
		_issue(tick)

func check_clear(tick: int) -> void:
	if not armed or not requests.is_empty() or not roster.is_empty() or not warnings.is_empty():
		return
	armed = false
	finished_waves = wave
	wave_closed.emit(wave)
	if deck.free_mode:
		next_wave = tick + V.free_rest
	elif wave < V.decks[deck.key].waves.size():
		arm(tick)
	else:
		completed = true
		cleared.emit()

func _escort(enemy: Runner) -> Vector3:
	var target := Vector3.INF
	var minimum := INF
	for other in roster:
		if other == enemy or not other.ranged:
			continue
		var distance := enemy.global_position.distance_to(other.global_position)
		if distance < minimum:
			minimum = distance
			var toward := other.global_position.direction_to(hero.global_position).slide(Vector3.UP)
			target = other.global_position + toward * 2.35
	return target

func _rescue(enemy: Runner, tick: int) -> bool:
	if enemy.stuck < 240 or enemy.busy() or hero.camera.is_position_in_frustum(enemy.centre()):
		return false
	var point := _port(enemy.kind, true)
	if not point.is_finite():
		return false
	if enemy.wire:
		enemy.wire.disarm()
	if enemy is Specialist:
		enemy.disconnect_beam()
	enemy.visible = false
	enemy.collision_layer = 0
	enemy.body.collision_layer = 0
	enemy.eye.collision_layer = 0
	roster.erase(enemy)
	paths.forget(enemy.id)
	warnings.append({"kind": enemy.kind, "point": point, "until": tick + rules.port_ticks, "retry": enemy})
	warning.emit(point)
	return true

func decide(tick: int) -> void:
	var guns := rules.ranged_slots
	var melee := rules.melee_slots
	var gauge := 1
	for enemy in roster:
		if enemy.busy():
			if enemy.ranged:
				guns -= 1
				if enemy.kind in [Runner.Kind.GAUGE, Runner.Kind.CAISSON, Runner.Kind.ORGAN]:
					gauge -= 1
			else:
				melee -= 1
	for enemy in roster.duplicate():
		if _rescue(enemy, tick):
			continue
		enemy.has_ticket = guns > 0 if enemy.ranged else melee > 0
		if enemy.kind in [Runner.Kind.GAUGE, Runner.Kind.CAISSON, Runner.Kind.ORGAN] and gauge <= 0:
			enemy.has_ticket = false
		if not enemy.parryable and not enemy.ranged and tick + enemy.windup < _ram_at + 30:
			enemy.has_ticket = false
		if not enemy.busy():
			paths.update(enemy, hero.global_position, tick, query)
			if enemy.kind == Runner.Kind.SHIELD:
				enemy.escort = _escort(enemy)
		enemy.decide(tick, hero, query)
		if enemy.launched_at == tick:
			if enemy.ranged:
				guns -= 1
				if enemy.kind in [Runner.Kind.GAUGE, Runner.Kind.CAISSON, Runner.Kind.ORGAN]:
					gauge -= 1
			else:
				melee -= 1
				if not enemy.parryable:
					_ram_at = tick + enemy.windup
