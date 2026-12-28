class_name Weighmaster
extends Runner
## B1 owns the rails, bridge timer, weights and its own attack schedule.
## Phase changes wait for the active part of an attack. HP is never gated.

enum Move { CHANGE, WEIGHT, SWEEP, WIND, EXPOSE }
const SEQUENCES := [
	[Move.CHANGE, Move.WEIGHT, Move.SWEEP],
	[Move.WIND, Move.CHANGE, Move.WEIGHT, Move.SWEEP],
	[Move.WEIGHT, Move.CHANGE, Move.EXPOSE],
]

class Weight:
	var position: Vector3
	var at: int
	var until: int
	var cover: StaticBody3D

signal opened(glove: bool)
signal phase_changed(number: int)
signal landed(point: Vector3)

var deck: Deck
var phase := 1
var move := Move.CHANGE
var exposed_until := -1
var lock_until := -1
var bridge_at := -1
var gust := 1
var weights: Array[Weight] = []
var cups: Array[Area3D] = []
var _cup_hits: Array[Array] = [[], []]
var _next_move := 0
var _rail_dir := 1
var _last_weight := -1
var _next_ring := 0
var _query: QueryWorld
var _victim: PlayerMotor

func mount(level: Deck, config: Ruleset, player: PlayerMotor, query: QueryWorld, tick: int) -> void:
	deck = level
	rules = config
	_victim = player
	_query = query
	boss = true
	heavy = true
	kind = Kind.SCALE
	hp_max = rules.scale_hp
	hp = hp_max
	height = 4.0
	hurt_radius = 2.0
	previous = position
	until = tick + rules.wait_ticks
	state = State.WAIT
	parryable = false
	collision_layer = 0
	collision_mask = 0
	$Hull.disabled = true
	var torso := BoxShape3D.new()
	torso.size = Vector3(5, 4, 2)
	$BodyZone/Hull.shape = torso
	$BodyZone/Hull.position.y = 2.0
	eye.position = Vector3(0, 2, -1.2)
	var lens := SphereShape3D.new()
	lens.radius = 0.87
	$Facing/Eye/Hull.shape = lens
	facing.rotation.y = PI
	for sign_: int in [-1, 1]:
		var cup := Area3D.new()
		cup.position = Vector3(sign_ * rules.scale_cup_distance, 0.05, -0.6)
		cup.collision_layer = Layers.HURT
		cup.collision_mask = 0
		cup.monitoring = false
		var hit := CollisionShape3D.new()
		var shape := SphereShape3D.new()
		shape.radius = 1.15
		hit.shape = shape
		cup.add_child(hit)
		facing.add_child(cup)
		cups.append(cup)
	died.connect(_reset)
	reset_physics_interpolation()

func _reset() -> void:
	for weight in weights:
		if weight.cover:
			weight.cover.collision_layer = 0
			weight.cover.queue_free()
	weights.clear()
	for cup in cups:
		cup.collision_layer = 0
	deck.set_bridge(true)
	bridge_at = -1
	_victim.wind = Vector3.ZERO

func owns(zone: Object) -> bool:
	return zone in cups or super.owns(zone)

func damage_factor(zone: Object, _at: Vector3, _weapon: int, tick: int) -> float:
	if zone == eye and tick < exposed_until:
		return rules.scale_eye
	if zone in cups:
		return 1.0
	return rules.scale_torso

func _reveal(tick: int, glove := false, duration := -1) -> void:
	exposed_until = tick + (rules.scale_reveal if duration < 0 else duration)
	lock_until = tick + rules.scale_resist
	eye.collision_layer = Layers.HURT
	_cup_hits = [[], []]
	opened.emit(glove)

func hit_part(zone: Object, value: int, tick: int) -> void:
	var side := cups.find(zone)
	if side < 0 or tick < lock_until:
		return
	var history := _cup_hits[side]
	history.append(Vector2i(tick, value))
	while not history.is_empty() and history[0].x <= tick - rules.scale_window:
		history.pop_front()
	var total := 0
	for hit: Vector2i in history:
		total += hit.y
	if total >= rules.scale_cup:
		_reveal(tick)

func stun(tick: int, _duration := -1) -> void:
	if move == Move.SWEEP and (attacking or pending_hit):
		pending_hit = false
		_reveal(tick, true)
		_recover(tick)

func _phase(tick: int) -> void:
	var health := float(hp) / hp_max
	var next := 3 if health < rules.scale_phase_three else (2 if health <= rules.scale_phase_two else 1)
	if next <= phase:
		return
	phase = next
	_next_move = 0
	if phase == 2:
		bridge_at = tick + rules.scale_bridge_warn
	else:
		deck.set_bridge(true)
		bridge_at = -1
	phase_changed.emit(phase)

func _weight(point: Vector3, at: int) -> void:
	var weight := Weight.new()
	weight.position = Vector3(clampf(point.x, -13, 13), 0, clampf(point.z, -33, -3))
	weight.at = at
	weight.until = at + rules.scale_drop_cover
	weights.append(weight)
	_last_weight = at

func _begin_move(tick: int) -> void:
	var cycle: Array = SEQUENCES[phase - 1]
	move = cycle[_next_move % cycle.size()]
	_next_move += 1
	launched_at = tick
	state = State.WINDUP
	parryable = move == Move.SWEEP
	attacking = false
	ranged = move == Move.CHANGE
	target_point = _victim.global_position + Vector3.UP
	match move:
		Move.CHANGE:
			windup = rules.scale_gun_warn
			shots_left = 5
			power = rules.scale_gun_power
		Move.WEIGHT:
			windup = rules.scale_drop_warn
			if phase == 3:
				_weight(Vector3(-9, 0, target_point.z), tick + windup)
				_weight(Vector3(9, 0, target_point.z), tick + windup + rules.scale_drop_repeat)
			else:
				_weight(target_point, tick + windup)
		Move.SWEEP:
			windup = rules.scale_sweep_warn
			power = rules.scale_sweep_power
		Move.WIND:
			windup = rules.scale_gust_warn
			gust *= -1
		Move.EXPOSE:
			_reveal(tick, false, rules.scale_last_open)
			state = State.RECOVER
			until = exposed_until
			return
	until = tick + windup
	announced.emit()

func _recover(tick: int) -> void:
	attacking = false
	state = State.RECOVER
	until = tick + rules.scale_recover
	_victim.wind = Vector3.ZERO

func _active(tick: int) -> void:
	match move:
		Move.CHANGE:
			if tick >= _next_ring:
				var muzzle := centre() + Vector3.BACK * 1.3
				ring.emit(muzzle, muzzle.direction_to(target_point) * rules.scale_gun_speed, power)
				shots_left -= 1
				_next_ring = tick + rules.scale_gun_repeat
				if shots_left == 0:
					_recover(tick)
		Move.WEIGHT:
			if tick >= _last_weight:
				_recover(tick)
		Move.SWEEP:
			var offset := _victim.global_position - global_position
			if offset.z >= 0 and offset.slide(Vector3.UP).length() <= rules.scale_sweep_radius:
				pending_hit = _query.clear(centre(), _victim.camera.global_position)
			_recover(tick)
		Move.WIND:
			if tick >= until + rules.scale_gust_duration:
				_recover(tick)
			else:
				_victim.wind = Vector3.RIGHT * gust * rules.scale_gust_speed

func _drop(weight: Weight) -> void:
	var delta := _victim.global_position - weight.position
	if delta.slide(Vector3.UP).length() <= rules.scale_drop_radius:
		impact_amount = maxi(impact_amount, rules.scale_drop_power)
	if delta.slide(Vector3.UP).length() < 1.7 and delta.y < 1.8:
		_victim.warp(_victim.global_position + Vector3.UP * (1.82 - delta.y))
	var block := StaticBody3D.new()
	block.position = weight.position
	var hit := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 1.25
	shape.height = 1.8
	hit.position.y = 0.9
	hit.shape = shape
	block.add_child(hit)
	weight.cover = block
	deck.equipment.add_child(block)
	landed.emit(weight.position)

func decide(tick: int, _hero: PlayerMotor, _sensor: QueryWorld) -> void:
	if tick >= exposed_until:
		eye.collision_layer = 0
	if bridge_at >= 0 and tick >= bridge_at:
		bridge_at = -1
		deck.set_bridge(false)
	if state in [State.WAIT, State.RECOVER]:
		_phase(tick)
		if tick >= until:
			_begin_move(tick)
	if state == State.WINDUP:
		attacking = parryable and tick + rules.palm_ticks >= until
		if tick >= until:
			state = State.SALVO
	if state == State.SALVO:
		_active(tick)

func step(tick: int, dt: float, _hero: PlayerMotor, _motion: PlayerMotor.Motion) -> void:
	previous = global_position
	if state in [State.RECOVER, State.WAIT]:
		position.x = clampf(position.x + _rail_dir * rules.scale_speed * dt, -rules.scale_rail, rules.scale_rail)
		if absf(position.x) >= rules.scale_rail:
			_rail_dir *= -1
	for i in range(weights.size() - 1, -1, -1):
		var weight := weights[i]
		if weight.at == tick:
			_drop(weight)
		elif tick >= weight.until:
			weight.cover.collision_layer = 0
			weight.cover.queue_free()
			weights.remove_at(i)
