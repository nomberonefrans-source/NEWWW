class_name Drydock
extends BossCore
## A vertical dry dock. Scheduled hazards and warning geometry share the
## same tick deadlines. Opening the centre cancels the current pattern.

enum Move { COMB, BITE, SPIN, WASH, RETURN, PUMP }
const CYCLES := [
	[Move.COMB, Move.BITE, Move.SPIN],
	[Move.WASH, Move.SPIN, Move.BITE],
	[Move.SPIN, Move.RETURN, Move.COMB, Move.PUMP],
]
const WARNINGS := ["DOCK_COMB", "DOCK_BITE", "DOCK_SPIN", "DOCK_WASH", "DOCK_BACK", "VULNERABLE"]
var nozzles: Array[Area3D] = []
var seals: Array[int] = []
var move := Move.COMB
var hot := false
var stripe := false
var stripe_x := 0.0
var passage := 0.0
var direction := -1
var _cursor := 0
var _drain := -1
var _next_shot := -1
var _spray := Vector3.ZERO
var _crossed := false
var _first: int
var _lifted := false
var _now := 0

func mount(level: Deck, config: Ruleset, player: PlayerMotor, sensor: QueryWorld, tick: int) -> void:
	_mount_frame(level, config, player, sensor, tick, Kind.DRYDOCK, config.dock_hp, Vector3(7, 7.5, 2.1), 1.5)
	for side: int in [-1, 1]:
		nozzles.append(_part(Vector3(rules.dock_nozzle_offset * side, height * 0.5 - 1.43, -0.72), rules.dock_nozzle_radius))
		seals.append(rules.dock_nozzle_hp)
	died.connect(_shutdown)

func components() -> Array[Area3D]:
	return [eye, nozzles[0], nozzles[1]]

func owns(zone: Object) -> bool:
	return zone in nozzles or super.owns(zone)

func thresholds() -> Array[float]:
	return [rules.dock_phase_three, rules.dock_phase_two]

func warning_key(tick: int) -> String:
	if tick < exposed_until:
		return "VULNERABLE"
	return WARNINGS[move] if busy() else ""

func hint(tick: int) -> StringName:
	if hot or (move == Move.WASH and state == State.WINDUP):
		return &"TIP_CURRENT"
	if move in [Move.SPIN, Move.RETURN] and busy():
		return &"TIP_STRIPE"
	if tick < exposed_until:
		return &"TIP_PUMP"
	return &"TIP_NOZZLES" if tick < 320 else &""

func _cancel() -> void:
	hot = false
	stripe = false
	attacking = false
	parryable = false
	pending_hit = false
	shots_left = 0
	impact_amount = 0
	_drain = -1
	_next_shot = -1

func _shutdown() -> void:
	_cancel()
	for nozzle in nozzles:
		nozzle.collision_layer = 0

func _reveal(tick: int, duration: int, glove: bool) -> void:
	_shutdown()
	exposed_until = tick + duration
	eye.collision_layer = Layers.HURT
	state = State.RECOVER
	until = exposed_until
	opened.emit(glove)

func damage_factor(zone: Object, _at: Vector3, _weapon: int, now: int) -> float:
	if zone == eye and now < exposed_until:
		return rules.dock_pump
	if zone in nozzles:
		return 1.0
	return rules.dock_outer

func hit_part(zone: Object, amount: int, tick: int) -> void:
	var i := nozzles.find(zone)
	if i < 0 or tick < exposed_until:
		return
	_break_nozzle(i, amount, tick, false)

func _break_nozzle(index: int, value: int, tick: int, glove: bool) -> void:
	seals[index] = maxi(0, seals[index] - value)
	if seals[index] == 0:
		nozzles[index].collision_layer = 0
	if not seals[0] and not seals[1]:
		_reveal(tick, rules.dock_open, glove)

func parry_point(origin: Vector3) -> Vector3:
	if _victim.global_position.distance_to(target_point) > rules.dock_bite_range:
		return Vector3.INF
	return origin + origin.direction_to(centre()) * 1.26

func stun(tick: int, _duration := -1) -> void:
	if move != Move.BITE or not (attacking or pending_hit):
		return
	_recover(tick)
	pending_hit = false
	var selected := 0 if seals[0] > 0 else 1
	_break_nozzle(selected, rules.dock_nozzle_hp, tick, true)

func _phase() -> void:
	var fraction := float(hp) / hp_max
	var next := 3 if fraction <= rules.dock_phase_three else (2 if fraction <= rules.dock_phase_two else 1)
	if next > phase:
		phase = next
		_cursor = 0
		phase_changed.emit(phase)

func _prepare(tick: int) -> void:
	var sequence: Array = CYCLES[phase - 1]
	move = sequence[_cursor % sequence.size()]
	_cursor += 1
	launched_at = tick
	state = State.WINDUP
	parryable = move == Move.BITE
	_face(Vector3.BACK)
	attacking = false
	_crossed = false
	target_point = _victim.global_position
	match move:
		Move.COMB: windup = rules.dock_comb_warn
		Move.WASH: windup = rules.dock_wash_warn
		Move.BITE:
			windup = rules.dock_bite_warn
			power = rules.dock_bite_damage
		Move.SPIN, Move.RETURN:
			windup = rules.dock_spin_warn
			direction *= -1
			stripe_x = -direction * deck.width * 0.5
			passage = clampf(-target_point.z + direction * 4, 5.0, deck.depth - 5.0)
		Move.PUMP:
			_reveal(tick, rules.dock_final_open, false)
			return
	until = tick + windup
	announced.emit()

func _start_comb(tick: int, above: bool) -> void:
	_spray = _victim.global_position + Vector3.UP
	_lifted = above
	shots_left = 4
	_next_shot = tick

func _shoot(tick: int) -> void:
	if tick < _next_shot or shots_left <= 0:
		return
	for side: int in [-1, 1]:
		var start := Deck.p(3.4 * side, 36, 4 if _lifted else 1)
		var goal := _spray + Vector3(0.79 * side, 0, 0)
		var velocity_ := start.direction_to(goal) * rules.dock_comb_speed
		ring.emit(start, velocity_, rules.dock_comb_damage)
	shots_left -= 1
	_next_shot += rules.dock_comb_gap

func _recover(tick: int) -> void:
	state = State.RECOVER
	attacking = false
	stripe = false
	hot = false
	until = tick + (rules.dock_double_rest if phase == 3 and move == Move.SPIN else rules.dock_recover)

func _fire(tick: int) -> void:
	state = State.SALVO
	_first = tick
	match move:
		Move.COMB: _start_comb(tick, false)
		Move.WASH:
			hot = true
			_drain = tick + rules.dock_wash_ticks
		Move.BITE:
			pending_hit = _victim.global_position.distance_to(target_point) <= rules.dock_bite_range
			_recover(tick)
		Move.SPIN, Move.RETURN:
			stripe = true

func decide(tick: int, _hero: PlayerMotor, _sensor: QueryWorld) -> void:
	_now = tick
	if tick == exposed_until:
		eye.collision_layer = 0
		for i in range(2):
			seals[i] = rules.dock_nozzle_hp
			nozzles[i].collision_layer = Layers.HURT
	if state in [State.WAIT, State.RECOVER]:
		_phase()
		if tick >= until:
			_prepare(tick)
	if state == State.WINDUP:
		attacking = parryable and tick + rules.palm_ticks >= until
		if tick >= until:
			_fire(tick)
	if state == State.SALVO:
		if hot and tick == _first + rules.dock_wash_shot:
			_start_comb(tick, true)
		_shoot(tick)
		if (hot and tick >= _drain) or (move == Move.COMB and not shots_left):
			_recover(tick)

func step(tick: int, dt: float, hero: PlayerMotor, motion: PlayerMotor.Motion) -> void:
	previous = global_position
	if hot and hero.grounded and hero.global_position.y < rules.dock_wash_height:
		hazard.emit(rules.dock_wash_damage)
	if not stripe:
		return
	var x := stripe_x
	stripe_x += direction * rules.dock_spin_speed * dt
	var start := motion.start.x - x
	var finish := motion.finish.x - stripe_x
	var reach := rules.dock_spin_half + rules.radius
	if not _crossed and minf(start, finish) <= reach and maxf(start, finish) >= -reach:
		_crossed = true
		if absf(-hero.global_position.z - passage) > rules.dock_spin_lane * 0.5:
			impact_amount = rules.dock_spin_damage
	if absf(stripe_x) > deck.width * 0.5 + rules.dock_spin_half:
		_recover(tick)
