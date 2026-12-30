class_name RescueCrane
extends BossCore
## The clamp target and all its danger geometry are locked on the first
## warning tick. Pull is applied through the motor and respects solid walls.
enum Move { HOLD, TRADE, SLACK, CAB, MOTOR }
const CYCLES := [[Move.HOLD, Move.SLACK, Move.CAB],
	[Move.TRADE, Move.SLACK, Move.HOLD, Move.CAB], [Move.SLACK, Move.HOLD, Move.MOTOR]]
const SHOUT := ["ADA_HOLD", "ADA_TRADE", "ADA_SLACK", "ADA_CAB", "VULNERABLE"]
signal spoken(lines: Array)
var move := Move.HOLD
var hands: Array[Area3D] = []
var nesting: Array[Vector3] = []
var load_history := [[], []]
var hand_load: Array[int] = [0, 0]
var lock_until := -1
var clamp_origin: Vector3
var caught := false
var selection := 0
var wave := -1.0
var ground: Vector3
var _wave_hit := false
var _cursor := 0
var _second := -1
var last_drop := -1
var _spoken := false

func mount(level: Deck, config: Ruleset, player: PlayerMotor, sensor: QueryWorld, tick: int) -> void:
	_mount_frame(level, config, player, sensor, tick, Kind.CRANE, config.crane_hp, Vector3(6.6, 5.4, 4.8), 1.12)
	eye.position = Vector3(0, 2.84, 2.53)
	eye.collision_layer = Layers.HURT
	for side: int in [-1, 1]:
		var anchor := Vector3(5.643 * side, 2.17, -2.61)
		hands.append(_part(anchor, 1.231))
		nesting.append(anchor)
	wire = SawWire.new(self, rules.crane_wire_damage)
	power = rules.crane_grab_damage
	died.connect(_shutdown)

func _shutdown() -> void:
	_cancel()
	for arm in hands:
		arm.collision_layer = 0
	wire.disarm()
	wave = -1.0

func _cancel() -> void:
	attacking = false
	caught = false
	parryable = false
	pending_hit = false
	_second = -1
	_victim.wind = Vector3.ZERO

func components() -> Array[Area3D]:
	return [eye, hands[0], hands[1]]

func owns(zone: Object) -> bool:
	return zone in hands or super.owns(zone)

func thresholds() -> Array[float]:
	return [rules.crane_phase_three, rules.crane_phase_two]

func warning_key(tick: int) -> String:
	if tick < exposed_until:
		return "VULNERABLE"
	return SHOUT[move] if busy() else ""

func hint(tick: int) -> StringName:
	if exposed_until > tick: return &"TIP_MOTOR"
	if not busy() and tick >= lock_until: return &"TIP_HAND"
	match move:
		Move.HOLD: return &"TIP_PULL" if caught else &"TIP_HOLD"
		Move.TRADE: return &"TIP_WIRE"
		Move.CAB: return &"TIP_CAB"
	return &"TIP_HAND" if tick < 230 else &""

func damage_factor(zone: Object, _at: Vector3, _weapon: int, _tick: int) -> float:
	if zone == eye: return rules.crane_motor
	if zone in hands: return 1.0
	return rules.crane_hull

func hit_by(method: StringName, zone: Object, tick: int) -> void:
	if zone == eye and method == &"PARRY" and tick >= lock_until:
		_brace(tick, false)

func hit_part(zone: Object, amount: int, tick: int) -> void:
	var i := hands.find(zone)
	if i < 0 or tick < lock_until:
		return
	_prune(tick)
	load_history[i].append(Vector2i(tick, amount))
	hand_load[i] += amount
	if hand_load[i] >= rules.crane_hand_hp:
		selection = i
		_brace(tick, false)

func _prune(tick: int) -> void:
	for i in range(2):
		while not load_history[i].is_empty() and load_history[i][0].x <= tick - rules.crane_window:
			hand_load[i] -= load_history[i].pop_front().y

func _brace(tick: int, glove: bool, duration := -1) -> void:
	if glove:
		opened.emit(true)
	if tick < lock_until and duration < 0:
		_cancel()
		_recover(tick)
		return
	if move == Move.TRADE and state == State.WINDUP:
		wire.disarm()
	_cancel()
	for i in range(2):
		load_history[i].clear()
		hand_load[i] = 0
	exposed_until = tick + (rules.crane_reveal if duration < 0 else duration)
	lock_until = tick + rules.crane_lock
	eye.position.z = -2.641
	state = State.RECOVER
	until = exposed_until
	if not glove: opened.emit(false)
	if hp <= hp_max * 0.5 and not _spoken:
		_spoken = true
		spoken.emit(["ADA_DRINK", "IVA_DRINK"])

func _recover(tick: int) -> void:
	state = State.RECOVER
	until = tick + rules.crane_recover

func parry_point(viewer: Vector3) -> Vector3:
	if not caught or not (attacking or pending_hit):
		return Vector3.INF
	var p := hands[selection].global_position
	return viewer.move_toward(p, minf(rules.palm_range, 1.71))

func stun(tick: int, _duration := -1) -> void:
	if move == Move.HOLD and parryable and caught and (pending_hit or attacking):
		_brace(tick, true)

func _prepare(tick: int) -> void:
	var sequence: Array = CYCLES[phase - 1]
	move = sequence[_cursor % sequence.size()]
	_cursor += 1
	launched_at = tick
	target_point = _victim.global_position
	state = State.WINDUP
	match move:
		Move.HOLD:
			selection = 0 if target_point.x >= 0 else 1
			clamp_origin = facing.to_global(nesting[selection])
			clamp_origin.y = target_point.y + 1.28
			course = (target_point - clamp_origin).slide(Vector3.UP).normalized()
			if course.is_zero_approx():
				course = Vector3.BACK
			windup = rules.crane_grab_warn
		Move.TRADE:
			var choice := 0 if target_point.z > -21 else 1
			var pair := deck.sockets[choice]
			windup = rules.crane_cut_warn
			wire.show_line(tick, windup, pair[0], pair[1], rules.crane_wire_hp)
		Move.SLACK:
			windup = rules.crane_throw_warn
		Move.CAB:
			target_point.y = 0
			windup = rules.crane_cabin_warn
		Move.MOTOR:
			_brace(tick, false, rules.crane_final)
			return
	until = tick + windup
	# The visor shows this call immediately, independently of the dialogue queue.
	announced.emit()

func _inside() -> bool:
	var feet := _victim.global_position
	var delta := feet - clamp_origin
	if delta.y > 0.66 or delta.y < -rules.height - 0.62:
		return false
	var along := delta.dot(course)
	return along >= 0.0 and along <= rules.crane_grab_length and (
			absf(delta.dot(course.cross(Vector3.UP))) <= rules.crane_grab_width * 0.5 and
			_query.clear(clamp_origin, feet + Vector3.UP))

func _locked() -> bool:
	return _victim.hook and _victim.hook.anchor.is_finite() and not _victim.hook.towing

func _spray(index: int) -> void:
	var start := hands[index].global_position + Vector3.UP * 0.44
	var ray := start.direction_to(_victim.global_position + Vector3.UP * 1.023)
	for i in range(-1, 2):
		ring.emit(start, ray.rotated(Vector3.UP, deg_to_rad(i * rules.crane_throw_spread))
				* rules.crane_velocity, rules.crane_throw_damage)

func _fire(tick: int) -> void:
	match move:
		Move.HOLD:
			if _inside() and not _locked():
				caught = true
				parryable = true
				state = State.SALVO
				until = tick + rules.crane_drag
			else:
				_recover(tick)
		Move.SLACK:
			_spray(0)
			_second = tick + rules.crane_throw_gap
			state = State.SALVO
		Move.TRADE:
			_recover(tick)
		Move.CAB:
			ground = target_point
			wave = 0.0
			_wave_hit = false
			last_drop = tick
			if _victim.global_position.slide(Vector3.UP).distance_to(ground) <= rules.crane_cabin_radius:
				impact_amount = rules.crane_cabin_damage
				_wave_hit = true
			landed.emit(ground)
			_recover(tick)

func _reel(tick: int) -> void:
	if _locked() or _victim.dash_left > 0 or not _query.clear(clamp_origin, _victim.global_position + Vector3.UP):
		_cancel()
		_recover(tick)
		return
	var left := until - tick
	var goal := clamp_origin - Vector3.UP * 1.28 + course * 1.71
	var offset := goal - _victim.global_position
	attacking = left <= rules.palm_ticks
	if left > 0:
		# A blocked character must not bank a whole second of drag in the last tick.
		var limit := rules.crane_grab_length * 60.0 / rules.crane_drag
		_victim.wind = (offset * 60.0 / float(left)).limit_length(limit)
	else:
		pending_hit = offset.length() < rules.crane_grab_width and _query.clear(clamp_origin, goal + Vector3.UP)
		_recover(tick)

func _position_hands(tick: int) -> void:
	for i in range(2):
		var at := nesting[i]
		if i == selection and tick < exposed_until:
			at.y = 0.676
		elif i == selection and caught and state == State.SALVO:
			var left := float(until - tick) / rules.crane_drag
			var grip := _victim.global_position + Vector3.UP * 1.341 - course * 0.983
			at = facing.to_local(grip)
			at.y += sin(PI * left) * 0.243
		elif move == Move.CAB and state == State.WINDUP:
			at.y += 3.46 * (1.0 - float(until - tick) / windup)
		elif i == selection and move == Move.HOLD and state == State.WINDUP:
			at.z += 0.58 * (1.0 - float(until - tick) / windup)
		hands[i].position = hands[i].position.lerp(at, 0.654 if caught else 0.166)

func decide(tick: int, _hero: PlayerMotor, _sensor: QueryWorld) -> void:
	_prune(tick)
	if tick >= exposed_until:
		eye.position.z = 2.53
	if state in [State.WAIT, State.RECOVER]:
		_cancel()
		var next := 3 if hp <= hp_max * rules.crane_phase_three else (2 if hp <= hp_max * rules.crane_phase_two else 1)
		if next > phase:
			phase = next
			_cursor = 0
			if phase == 3:
				wire.disarm()
			phase_changed.emit(phase)
		if tick >= until:
			_prepare(tick)
	if state == State.WINDUP and tick >= until:
		_fire(tick)
	if state == State.SALVO:
		if caught:
			_reel(tick)
		elif tick >= _second:
			_spray(1)
			_recover(tick)
	_position_hands(tick)

func step(_tick: int, dt: float, hero: PlayerMotor, motion: PlayerMotor.Motion) -> void:
	previous = global_position
	if wave < 0:
		return
	var from := (motion.start - ground).slide(Vector3.UP).length() - wave
	wave += rules.crane_wave_speed * dt
	var to := (motion.finish - ground).slide(Vector3.UP).length() - wave
	if not _wave_hit and minf(from, to) < rules.radius and maxf(from, to) > -rules.radius:
		if motion.finish.y < rules.crane_wave_height and _query.clear(ground + Vector3.UP * 0.2, hero.global_position + Vector3.UP * 0.2):
			impact_amount = rules.crane_shock
			_wave_hit = true
	if wave > deck.width:
		wave = -1.0
