class_name Specialist
extends Runner
## E07 and E08 use the same physical motor as the dock workers. Their effects
## live with their owner, including losing a connection during a rescue.

var allies: Array[Runner]
var guard_target: Runner
var connected_until := -1
var occluded := 0
var linking := false
var surge_origin := Vector3.ZERO
var surge := -1.0
var surge_hit := false
var _sensor: QueryWorld

func setup(config: Ruleset, tick: int, door_z := INF, model := Kind.SEAM, number := 1) -> void:
	super.setup(config, tick, door_z, model, number)
	parryable = false
	ranged = true
	match model:
		Kind.SEAM:
			_set_stats(rules.seam_hp, rules.seam_speed, rules.seam_radius, rules.seam_windup,
					rules.seam_interval, rules.seam_solo_damage)
			died.connect(disconnect_beam)
		Kind.CAISSON:
			_set_stats(rules.caisson_hp, rules.caisson_speed, rules.caisson_limit,
					rules.caisson_windup, rules.caisson_interval, rules.caisson_damage)
			_size(rules.caisson_size, rules.caisson_radius)
			heavy = true
			eye.position = Vector3(0, 0.64, -hurt_radius)
			$Facing/Eye/Hull.shape = SphereShape3D.new()
			$Facing/Eye/Hull.shape.radius = 0.34

func _size(tall: float, radius: float) -> void:
	height = tall
	hurt_radius = radius
	for hull in [$Hull, $BodyZone/Hull]:
		hull.shape.height = height
		hull.shape.radius = hurt_radius
		hull.position.y = height * 0.5

func damage_factor(zone: Object, at: Vector3, weapon: int, tick: int) -> float:
	if kind == Kind.CAISSON and tick >= drilled_until and zone != eye and at.is_finite() and at.y > centre().y:
		return rules.caisson_armour
	return super.damage_factor(zone, at, weapon, tick)

func disconnect_beam() -> void:
	if is_instance_valid(guard_target) and guard_target.guard == self:
		guard_target.guard = null
	guard_target = null
	connected_until = -1
	occluded = 0

func _valid_partner() -> bool:
	return is_instance_valid(guard_target) and guard_target.visible and guard_target.hp > 0

func _partner() -> Runner:
	var nearest: Runner
	var best := INF
	for ally in allies:
		if ally.kind == Kind.SEAM or ally.boss or ally.hp <= 0 or not ally.visible:
			continue
		if is_instance_valid(ally.guard) and ally.guard != self:
			continue
		var dist := centre().distance_squared_to(ally.centre())
		if dist < best:
			nearest = ally
			best = dist
	return nearest

func _seam(tick: int, hero: PlayerMotor) -> void:
	if connected_until >= 0:
		if not _valid_partner() or tick >= connected_until or tick < silent_until or tick < guard_target.silent_until:
			disconnect_beam()
		else:
			occluded = 0 if _sensor.clear(centre(), guard_target.centre()) else occluded + 1
			if occluded >= rules.seam_occlusion:
				disconnect_beam()
	if state == State.WINDUP:
		if linking:
			if not _valid_partner() or tick < silent_until:
				disconnect_beam()
				state = State.APPROACH
				ready_at = tick + rules.wait_ticks
				return
			target_point = guard_target.centre()
			_face(target_point - centre())
		if tick >= until:
			if linking and _sensor.clear(centre(), target_point) and tick >= guard_target.silent_until:
				guard_target.guard = self
				connected_until = tick + rules.seam_life
			elif not linking:
				ring.emit(centre(), centre().direction_to(target_point) * rules.seam_solo_speed, power)
			state = State.APPROACH
		return
	if state != State.APPROACH:
		return
	var partner := guard_target if connected_until > tick else _partner()
	var target := partner.centre() if partner else hero.global_position + Vector3.UP
	var clear := _sensor.clear(centre(), target)
	var d := centre().distance_to(target)
	var dest := _goal(hero.global_position)
	if partner:
		dest = partner.global_position + hero.global_position.direction_to(partner.global_position) * 2.4
	elif clear and d < rules.seam_solo_range:
		dest = global_position
	course = (dest - global_position).slide(Vector3.UP).limit_length(1)
	_face(target - centre())
	if tick < ready_at or not has_ticket or not clear:
		return
	if partner and (d > rules.seam_radius or tick < silent_until):
		return
	if not partner and d > rules.seam_solo_range:
		return
	linking = partner != null
	guard_target = partner
	windup = rules.seam_windup if linking else rules.seam_solo_windup
	interval = rules.seam_interval if linking else rules.seam_solo_interval
	_begin(tick, hero)
	target_point = target

func _caisson(tick: int, hero: PlayerMotor) -> void:
	if state == State.WINDUP and tick >= until:
		state = State.SALVO
		surge_origin = global_position
		surge = 0.0
		surge_hit = false
	elif state == State.RECOVER and tick >= ready_at - rules.caisson_open:
		eye.collision_layer = Layers.HURT
	elif state == State.APPROACH:
		course = (_goal(hero.global_position) - global_position).slide(Vector3.UP).normalized()
		_face(course)
		if has_ticket and tick >= ready_at and global_position.distance_to(hero.global_position) <= trigger:
			_begin(tick, hero)

func decide(tick: int, hero: PlayerMotor, query: QueryWorld) -> void:
	if state == State.DEAD:
		return
	_sensor = query
	if state in [State.WAIT, State.STUN, State.RECOVER] and tick >= until:
		state = State.APPROACH
		eye.collision_layer = 0
	if kind == Kind.SEAM:
		_seam(tick, hero)
	elif kind == Kind.CAISSON:
		_caisson(tick, hero)

func step(tick: int, dt: float, hero: PlayerMotor, motion: PlayerMotor.Motion) -> void:
	super.step(tick, dt, hero, motion)
	if kind != Kind.CAISSON or state != State.SALVO:
		return
	var old := surge
	surge = minf(rules.caisson_limit, surge + rules.caisson_wave * dt)
	var start := (motion.start - surge_origin).slide(Vector3.UP).length() - old
	var finish := (motion.finish - surge_origin).slide(Vector3.UP).length() - surge
	if not surge_hit and minf(start, finish) <= rules.radius and maxf(start, finish) >= -rules.radius:
		var delta := motion.finish.y - surge_origin.y
		var offset := Vector3.UP * 0.31
		if delta < rules.caisson_height and delta > -rules.height and _sensor.clear(surge_origin + offset, motion.finish + offset):
			pending_hit = true
			surge_hit = true
	if surge >= rules.caisson_limit:
		surge = -1.0
		state = State.RECOVER
		until = ready_at
