class_name Runner
extends CharacterBody3D
## Shared body and life of a dock machine. The director grants attack slots
## before decide(). Only step() moves the hull, including pulls and knockback.

enum State { WAIT, APPROACH, WINDUP, LUNGE, SKID, STUN, DEAD, SALVO, RECOVER }
enum Kind { NONE, SKATE, SIGNAL, GULL, SHIELD, GAUGE, ROLLER, SEAM, CAISSON,
		COMPASS, NEST, COLLECTOR, ORGAN, SCALE, DRYDOCK, CRANE, BRAM }
signal announced
signal struck(amount: int)
signal died
signal ring(origin: Vector3, velocity: Vector3, damage: int)
signal pulse(origin: Vector3, target: Vector3)

@onready var facing: Node3D = $Facing
@onready var eye: Area3D = $Facing/Eye
@onready var body: Area3D = $BodyZone
var rules: Ruleset
var id := 1
var kind := Kind.SKATE
var state := State.WAIT
var hp: int
var hp_max: int
var previous: Vector3
var until := 0
var ready_at := 0
var slow_until := 0
var course := Vector3.FORWARD
var remaining := 0.0
var attacking := false
var pending_hit := false
var impact_amount := 0
var lift := 0.0
var gate_z := INF
var wire: SawWire
var waypoint := Vector3.INF
var escort := Vector3.INF
var has_ticket := true
var launched_at := -1
var windup: int
var interval: int
var power: int
var speed: float
var trigger: float
var lunge: float
var hurt_radius: float
var height: float
var heavy := false
var boss := false
var ranged := false
var parryable := true
var shots_left := 0
var target_point := Vector3.ZERO
var pin_until := -1
var drilled_until := -1
var anchor_until := -1
var wet_until := -1
var dry_until := -1
var silent_until := -1
var push_until := -1
var credited_until := -1
var push := Vector3.ZERO
var pull := Vector3.ZERO
var slammed_wall := false
var stuck := 0
var owner_id := 0
var guard: Runner
var pin_shift := Vector3.ZERO
var _fire_at := -1
var _turn := 1

func setup(config: Ruleset, tick: int, door_z := INF, model := Kind.SKATE, number := 1) -> void:
	rules = config
	kind = model
	id = number
	_turn = 1 if id % 2 == 1 else -1
	gate_z = door_z
	until = tick + rules.wait_ticks
	previous = global_position
	height = rules.runner_height
	hurt_radius = rules.runner_radius
	lunge = rules.runner_distance
	match kind:
		Kind.SIGNAL:
			_set_stats(rules.gunner_hp, rules.gunner_speed, rules.gunner_far, rules.gunner_windup,
					rules.gunner_interval, rules.gunner_damage)
			ranged = true
			parryable = false
		Kind.GULL:
			_set_stats(rules.gull_hp, rules.gull_speed, rules.gull_distance, rules.gull_windup,
					rules.gull_interval, rules.gull_damage)
			lunge = rules.gull_distance
			motion_mode = MOTION_MODE_FLOATING
		Kind.SHIELD:
			_set_stats(rules.shield_hp, rules.shield_speed, rules.shield_distance, rules.shield_windup,
					rules.shield_interval, rules.shield_damage)
			lunge = rules.shield_distance
			parryable = false
			eye.position.z = hurt_radius
			eye.collision_layer = Layers.HURT
		Kind.GAUGE:
			_set_stats(rules.gauge_hp, rules.gauge_speed, rules.gauge_reach, rules.gauge_windup,
					rules.gauge_interval, rules.gauge_damage)
			ranged = true
			parryable = false
		Kind.ROLLER:
			_set_stats(rules.roller_hp, rules.roller_speed, rules.roller_reach, rules.roller_windup,
					rules.roller_interval, rules.roller_damage)
			lunge = rules.roller_reach
			heavy = true
			parryable = false
			height = rules.roller_height
			hurt_radius = rules.roller_radius
			eye.position = Vector3(0, height * 0.71, -hurt_radius)
		_:
			_set_stats(rules.runner_hp, rules.runner_speed, rules.runner_trigger, rules.runner_windup,
					rules.runner_interval, rules.runner_damage)
	for hull in [$Hull, $BodyZone/Hull]:
		hull.shape.height = height
		hull.shape.radius = hurt_radius
		hull.position.y = height * 0.5
	floor_snap_length = 0.2

func _set_stats(health: int, travel: float, distance: float, warning: int, cooldown: int, hit: int) -> void:
	hp = health
	hp_max = hp
	speed = travel
	trigger = distance
	windup = warning
	interval = cooldown
	power = hit

func centre() -> Vector3:
	return global_position + Vector3.UP * height * 0.5

func owns(zone: Object) -> bool:
	return zone == eye or zone == body

func busy() -> bool:
	return state in [State.WINDUP, State.LUNGE, State.SALVO]

func stun(tick: int, duration := -1) -> void:
	state = State.STUN
	until = tick + (rules.stun_ticks if duration < 0 else duration)
	attacking = false
	pending_hit = false
	shots_left = 0
	if kind != Kind.SHIELD:
		eye.collision_layer = 0

func shoved(direction: Vector3, tick: int) -> void:
	if heavy:
		return
	stun(tick, rules.shove_duration)
	push_until = until
	credited_until = tick + rules.shove_credit
	push = direction * rules.shove_speed
	lift = push.y
	push.y = 0
	pin_until = -1

func guarded(tick: int) -> bool:
	return is_instance_valid(guard) and guard.hp > 0 and guard.visible and guard.silent_until <= tick

func hit_by(_method: StringName, _zone: Object, _tick: int) -> void:
	pass

func damage_factor(zone: Object, at: Vector3, weapon: int, tick: int) -> float:
	if kind == Kind.SHIELD and tick >= drilled_until and at.is_finite():
		var incoming := centre().direction_to(at).slide(Vector3.UP).normalized()
		if incoming.dot(-facing.global_basis.z) > cos(deg_to_rad(rules.shield_angle * 0.5)):
			return 1.0 - rules.shield_reduction
	if zone == eye and eye.collision_layer != 0:
		if kind == Kind.GAUGE and state == State.WINDUP:
			stun(tick)
		return rules.eye_multiplier if weapon == 1 else rules.eye_bonus
	return 1.0

func hit_part(_zone: Object, _value: int, _tick: int) -> void:
	pass

func hurt(amount: int) -> void:
	if amount <= 0 or state == State.DEAD:
		return
	hp = maxi(0, hp - amount)
	struck.emit(amount)
	if hp == 0:
		state = State.DEAD
		collision_layer = 0
		collision_mask = 0
		eye.collision_layer = 0
		body.collision_layer = 0
		visible = false
		died.emit()

func _goal(target: Vector3) -> Vector3:
	if waypoint.is_finite():
		return waypoint
	if not is_finite(gate_z):
		return target
	var pos := global_position
	var side := signf(pos.z - gate_z)
	if (target.z - gate_z) * side < 0.0:
		if absf(pos.z - gate_z) > 1.1 and absf(pos.x) > 1.15:
			return Vector3(0, 0, gate_z + side * 1.05)
		return Vector3(0, 0, gate_z - side * 1.2)
	return target

func _face(direction: Vector3) -> void:
	var flat := direction.slide(Vector3.UP)
	if flat.length_squared() > 0.00001:
		facing.look_at(facing.global_position + flat.normalized())

func _begin(tick: int, hero: PlayerMotor) -> void:
	state = State.WINDUP
	launched_at = tick
	target_point = hero.global_position + Vector3.UP * hero.hull.shape.height * 0.5
	course = centre().direction_to(target_point)
	if not ranged and kind != Kind.GULL:
		course = course.slide(Vector3.UP).normalized()
	until = tick + windup
	ready_at = tick + interval
	_face(course)
	announced.emit()

func _launch(tick: int, hero: PlayerMotor, query: QueryWorld) -> void:
	if kind == Kind.SIGNAL:
		state = State.SALVO
		shots_left = 3
		_fire_at = tick
	elif kind == Kind.GAUGE:
		var end := centre() + centre().direction_to(target_point) * rules.reach
		var hit := query.ray(centre(), end, Layers.WORLD | Layers.HERO)
		if not hit.is_empty():
			end = hit.position
			pending_hit = hit.collider == hero
		pulse.emit(centre(), end)
		eye.collision_layer = 0
		state = State.APPROACH
	else:
		state = State.LUNGE
		remaining = lunge
		attacking = true

func _salvo(tick: int) -> void:
	if tick < _fire_at:
		return
	# The first shot locks the point for the whole burst. A wall still eats each ring.
	var start := centre() + Vector3.UP * 0.35
	ring.emit(start, start.direction_to(target_point) * rules.gunner_speed_shot, power)
	shots_left -= 1
	_fire_at += rules.gunner_gap
	if shots_left <= 0:
		state = State.RECOVER
		until = tick + rules.gunner_open
		eye.collision_layer = Layers.HURT

func decide(tick: int, hero: PlayerMotor, query: QueryWorld) -> void:
	if state == State.DEAD or tick < pin_until:
		return
	if state in [State.WAIT, State.STUN, State.RECOVER] and tick >= until:
		state = State.APPROACH
		if kind != Kind.SHIELD:
			eye.collision_layer = 0
	if state == State.WINDUP:
		if kind == Kind.GAUGE:
			if tick + rules.gauge_lock < until:
				target_point = hero.global_position + Vector3.UP
			if tick + windup / 3.0 >= until:
				eye.collision_layer = Layers.HURT
		if tick >= until:
			_launch(tick, hero, query)
	if state == State.SALVO:
		_salvo(tick)
	if state != State.APPROACH:
		return
	var target := hero.global_position
	var offset := (_goal(target) - global_position).slide(Vector3.UP)
	course = offset.normalized()
	var distance := centre().distance_to(target + Vector3.UP)
	var visible_line := query.clear(centre(), target + Vector3.UP)
	if kind == Kind.GULL:
		var perch := target + Vector3.UP * rules.gull_height
		course = global_position.direction_to(perch)
	elif ranged and visible_line:
		var near := rules.gunner_retreat if kind == Kind.SIGNAL else rules.gauge_retreat
		var straight := (target - global_position).slide(Vector3.UP).normalized()
		if distance < near:
			course = -straight
		elif distance < trigger:
			course = straight.rotated(Vector3.UP, _turn * PI * 0.5) * 0.4
		if not query.clear(centre(), centre() + course * 1.6):
			_turn *= -1
			course = Vector3.ZERO
	elif kind == Kind.SHIELD and escort.is_finite() and distance > trigger and not waypoint.is_finite():
		course = (escort - global_position).slide(Vector3.UP).limit_length(1.0)
	elif kind == Kind.SKATE and distance > 4.5 and absf(global_position.z - gate_z) > 2.0 and not waypoint.is_finite():
		course = course.rotated(Vector3.UP, 0.2 * _turn)
	elif distance <= 1.4:
		course = Vector3.ZERO
	_face((target - global_position) if visible_line else course)
	if distance <= trigger and tick >= ready_at and visible_line and has_ticket:
		_begin(tick, hero)

func _finish_lunge(tick: int) -> void:
	attacking = false
	if state == State.LUNGE and kind == Kind.SKATE and not pending_hit:
		state = State.SKID
		remaining = rules.runner_skid
		eye.collision_layer = Layers.HURT
	elif kind == Kind.GULL and not pending_hit:
		state = State.RECOVER
		until = tick + rules.gull_recover
	elif kind == Kind.ROLLER and is_on_wall():
		state = State.RECOVER
		until = tick + rules.roller_open
		eye.collision_layer = Layers.HURT
	else:
		state = State.APPROACH
		if kind != Kind.SHIELD:
			eye.collision_layer = 0

func _run_speed() -> float:
	if state == State.APPROACH or state == State.SKID:
		return speed
	if state != State.LUNGE:
		return 0
	match kind:
		Kind.SHIELD: return rules.shield_charge
		Kind.GULL: return rules.gull_dive_speed
		Kind.ROLLER: return rules.roller_charge
		_: return rules.runner_lunge_speed

func _move(tick: int, dt: float) -> float:
	var travel := _run_speed()
	if state in [State.LUNGE, State.SKID]:
		travel = minf(remaining / dt, travel)
	if tick < slow_until:
		travel *= rules.slow_factor
	var flying := kind in [Kind.GULL, Kind.NEST] and state not in [State.RECOVER, State.STUN]
	velocity = course * travel
	if not flying:
		lift -= rules.gravity * dt
		velocity.y = lift
	if tick < push_until:
		velocity = push + Vector3.UP * lift
	elif not pull.is_zero_approx():
		velocity = pull
	pull = Vector3.ZERO
	move_and_slide()
	lift = 0.0 if flying else velocity.y
	if tick < push_until and push.length() > rules.shove_min_speed:
		for i in range(get_slide_collision_count()):
			var contact := get_slide_collision(i)
			if contact.get_collider() is StaticBody3D and absf(contact.get_normal().y) < 0.4:
				slammed_wall = true
				push_until = -1
				break
	return travel

func step(tick: int, dt: float, hero: PlayerMotor, motion: PlayerMotor.Motion) -> void:
	if state == State.DEAD:
		return
	previous = global_position
	if tick < pin_until:
		if not pin_shift.is_zero_approx():
			move_and_collide(pin_shift)
			pin_shift = Vector3.ZERO
		pull = Vector3.ZERO
		return
	pin_shift = Vector3.ZERO
	collision_mask = Layers.WORLD | Layers.MACHINE
	if hero.dash_left == 0 and not motion.dash_finished:
		collision_mask |= Layers.HERO
	var travel := _move(tick, dt)
	if state == State.APPROACH and travel > 0 and global_position.distance_to(previous) < 0.004:
		stuck += 1
	else:
		stuck = 0
	if state == State.LUNGE:
		var from := previous + Vector3.UP * height * 0.5 - motion.start
		var to := centre() - motion.finish
		var axis_a := Vector3.UP * rules.radius
		var axis_b: Vector3 = Vector3.UP * (hero.hull.shape.height - rules.radius)
		var reach := rules.radius + hurt_radius + 0.27
		pending_hit = is_finite(QueryWorld.sweep_line(from, to, axis_a, axis_b, reach))
	if state in [State.LUNGE, State.SKID]:
		remaining -= travel * dt
		if remaining <= 0.0001 or is_on_wall() or pending_hit or (kind == Kind.GULL and get_slide_collision_count() > 0):
			_finish_lunge(tick)
