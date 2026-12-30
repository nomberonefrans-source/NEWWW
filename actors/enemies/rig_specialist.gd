class_name RigSpecialist
extends Specialist
## E09–12. Keep the hull and sweeps in Runner, and publish attack poses for
## MachineArt. A nest asks the director for space instead of spawning actors.
signal brood_requested(parent: Runner, tick: int)
var sockets: Array[PackedVector3Array] = []
var destination := Vector3.INF
var charges := 0
var stress := 0
var pulling := false
var _jump_ready := 0
var _feed := 0
var _socket_index := -1

func setup(config: Ruleset, tick: int, door_z := INF, model := Kind.COMPASS, number := 1) -> void:
	super.setup(config, tick, door_z, model, number)
	match model:
		Kind.COMPASS:
			_set_stats(rules.compass_hp, rules.compass_speed, rules.compass_reach, rules.compass_windup,
					rules.compass_interval, rules.compass_damage)
			wire = SawWire.new(self, power)
		Kind.NEST:
			_set_stats(rules.basket_hp, rules.basket_speed, rules.basket_distance, rules.basket_windup,
					rules.basket_interval, rules.basket_damage)
			motion_mode = MOTION_MODE_FLOATING
			charges = rules.basket_charges
			_opening(Vector3(0, height * 0.52, -hurt_radius), 0.4)
		Kind.COLLECTOR:
			_set_stats(rules.magnet_hp, rules.magnet_speed, rules.magnet_reach, rules.magnet_windup,
					rules.magnet_interval, rules.magnet_damage)
			_size(rules.magnet_size, rules.magnet_radius)
			heavy = true
			parryable = true
			ranged = false
			_opening(Vector3(0, height * 0.567, -hurt_radius), 0.457)
		Kind.ORGAN:
			_set_stats(rules.organ_hp, rules.organ_speed, rules.organ_reach, rules.organ_windup,
					rules.organ_interval, rules.organ_beam)
			_size(rules.organ_size, rules.organ_radius)
			heavy = true
			_opening(Vector3(0, height * 0.623, -hurt_radius), 0.579)

func _opening(offset: Vector3, radius: float) -> void:
	eye.position = offset
	var weak := SphereShape3D.new()
	weak.radius = radius
	$Facing/Eye/Hull.shape = weak

func stun(tick: int, duration := -1) -> void:
	if kind == Kind.COLLECTOR and duration < 0:
		duration = rules.magnet_recovery
	if kind == Kind.NEST and state == State.WINDUP and charges > 0:
		charges -= 1
	if kind == Kind.COMPASS and state == State.WINDUP:
		wire.disarm()
	pulling = false
	super.stun(tick, duration)

func damage_factor(zone: Object, at: Vector3, weapon: int, tick: int) -> float:
	if zone == eye and kind == Kind.ORGAN and state != State.STUN:
		return 1.0
	return super.damage_factor(zone, at, weapon, tick)

func hit_by(method: StringName, zone: Object, tick: int) -> void:
	if method == &"BEAD" and kind == Kind.ORGAN and zone == eye and busy():
		stun(tick, rules.organ_open)
		eye.collision_layer = Layers.HURT

func hit_part(zone: Object, value: int, tick: int) -> void:
	if zone != eye or not busy():
		return
	stress += value
	if kind == Kind.NEST and charges > 0 and stress >= rules.basket_interrupt:
		stun(tick)
	if kind == Kind.COLLECTOR and stress >= rules.magnet_interrupt:
		stun(tick)

func _compass(tick: int, hero: PlayerMotor) -> void:
	if state == State.WINDUP:
		if not wire or wire.expires < 0 or tick >= until:
			state = State.APPROACH
			_choose_leg()
		return
	if state != State.APPROACH or sockets.is_empty():
		return
	if not destination.is_finite():
		_choose_leg()
	var heading := destination - global_position
	var planar := heading.slide(Vector3.UP)
	course = planar.limit_length(1.0)
	if tick >= _jump_ready and planar.length() > 2.5 and is_on_floor():
		lift = minf(9.0, planar.length() / speed * rules.gravity * 0.42)
		_jump_ready = tick + 41
	_face(planar)
	if tick < ready_at or not has_ticket or tick < silent_until:
		return
	var best := trigger
	var chosen := -1
	for step in range(sockets.size()):
		var index := (_socket_index + 1 + step) % sockets.size()
		var pair := sockets[index]
		var at := hero.global_position + Vector3.UP
		var distance := at.distance_to(QueryWorld.nearest(at, pair[0], pair[1]))
		if distance >= best or not _sensor.clear(pair[0], pair[1]):
			continue
		var occupied := false
		for other in allies:
			if other != self and other.wire and other.wire.expires > tick and other.wire.a == pair[0]:
				occupied = true
				break
		if not occupied:
			chosen = index
			best = distance
	if chosen >= 0:
		_socket_index = chosen
		var pair := sockets[chosen]
		_begin(tick, hero)
		wire.show_line(tick, windup, pair[0], pair[1], rules.compass_pin)
		target_point = pair[0].lerp(pair[1], 0.5)
		_face(target_point - centre())

func _choose_leg() -> void:
	_feed += 1
	if not sockets.is_empty():
		var pair := sockets[(id + floori(_feed / 2.0)) % sockets.size()]
		destination = pair[(id + _feed) % 2] - Vector3.UP

func _basket(tick: int, hero: PlayerMotor) -> void:
	if state == State.WINDUP:
		if tick >= until:
			if charges > 0:
				charges -= 1
				brood_requested.emit(self, tick)
			else:
				ring.emit(centre(), centre().direction_to(target_point) * rules.basket_velocity, power)
			eye.collision_layer = 0
			state = State.APPROACH
		return
	if state != State.APPROACH:
		return
	var at := hero.global_position + Vector3.UP
	var hover := hero.global_position + Vector3.UP * rules.basket_height
	var towards := hover - global_position
	if towards.length() < trigger * 0.47 and _sensor.clear(centre(), at):
		towards = towards.slide(Vector3.UP).rotated(Vector3.UP, 1.46 * _turn) * 0.29 + Vector3.UP * towards.y
	course = towards.limit_length(1.0)
	if not _sensor.clear(centre(), centre() + course * 1.41):
		_turn *= -1
		course = (hover - global_position).limit_length(1.0)
	_face(at - centre())
	if tick < ready_at or tick < silent_until or not has_ticket:
		return
	if charges > 0:
		var alive := 0
		for child in allies:
			if child.owner_id == id:
				alive += 1
		if alive >= rules.basket_children:
			return
		windup = rules.basket_windup
		interval = rules.basket_interval
		eye.collision_layer = Layers.HURT
	else:
		if not _sensor.clear(centre(), at) or centre().distance_to(at) > trigger:
			return
		windup = rules.basket_warmup
		interval = rules.basket_cooldown
	stress = 0
	_begin(tick, hero)

func _range_to(hero: PlayerMotor) -> float:
	var target: Vector3 = hero.global_position + Vector3.UP * hero.hull.shape.height * 0.5
	var delta := target - centre()
	if delta.length() > trigger or not _sensor.clear(centre(), target):
		return INF
	if course.dot(delta.slide(Vector3.UP).normalized()) < cos(deg_to_rad(rules.magnet_angle * 0.5)):
		return INF
	if hero.hook and hero.hook.anchor.is_finite() and not hero.hook.towing:
		return INF
	return delta.length()

func _magnet(tick: int, hero: PlayerMotor) -> void:
	if state == State.WINDUP and tick >= until:
		state = State.SALVO
		until = tick + rules.magnet_pull
		pulling = true
	if state == State.SALVO:
		var distance := _range_to(hero)
		if tick < silent_until or not is_finite(distance) or tick >= until:
			if tick >= until and tick >= silent_until and distance <= rules.magnet_strike:
				pending_hit = true
			pulling = false
			state = State.RECOVER
			until = tick + rules.wait_ticks
			eye.collision_layer = 0
		elif distance > hurt_radius + rules.radius:
			var force := hero.global_position.direction_to(global_position).slide(Vector3.UP)
			hero.wind = (hero.wind + force * rules.magnet_drag).limit_length(rules.magnet_drag)
		return
	if state != State.APPROACH:
		return
	var goal := hero.global_position
	course = (_goal(goal) - global_position).slide(Vector3.UP).normalized()
	_face(course)
	if has_ticket and tick >= ready_at and tick >= silent_until and centre().distance_to(goal + Vector3.UP) <= trigger:
		if _sensor.clear(centre(), goal + Vector3.UP):
			stress = 0
			_begin(tick, hero)
			eye.collision_layer = Layers.HURT

func _organ(tick: int, hero: PlayerMotor) -> void:
	if state == State.WINDUP and tick >= until:
		var aim := eye.global_position.direction_to(target_point)
		for angle in rules.organ_angles:
			ring.emit(eye.global_position, aim.rotated(Vector3.UP, deg_to_rad(angle)) * rules.organ_projectile,
					rules.organ_damage)
		state = State.SALVO
		until = tick + rules.organ_delay
	elif state == State.SALVO and tick >= until:
		var start := eye.global_position
		var end := start + start.direction_to(target_point) * rules.reach
		var hit := _sensor.ray(start, end, Layers.WORLD | Layers.HERO)
		if not hit.is_empty():
			end = hit.position
			pending_hit = hit.collider == hero
		if tick >= silent_until:
			pulse.emit(start, end)
		else:
			pending_hit = false
		state = State.RECOVER
		until = ready_at
		eye.collision_layer = 0
	elif state == State.APPROACH:
		var target := hero.global_position + Vector3.UP
		var visible_line := _sensor.clear(centre(), target)
		course = (_goal(hero.global_position) - global_position).slide(Vector3.UP).normalized()
		_face(target - centre())
		if visible_line and centre().distance_to(target) < trigger * 0.45:
			course = Vector3.ZERO
		if has_ticket and tick >= ready_at and visible_line and tick >= silent_until and centre().distance_to(target) <= trigger:
			_begin(tick, hero)
			eye.collision_layer = Layers.HURT

func decide(tick: int, hero: PlayerMotor, query: QueryWorld) -> void:
	if state == State.DEAD or tick < pin_until:
		return
	_sensor = query
	if state in [State.WAIT, State.STUN, State.RECOVER] and tick >= until:
		state = State.APPROACH
		eye.collision_layer = 0
	match kind:
		Kind.COMPASS: _compass(tick, hero)
		Kind.NEST: _basket(tick, hero)
		Kind.COLLECTOR: _magnet(tick, hero)
		Kind.ORGAN: _organ(tick, hero)
