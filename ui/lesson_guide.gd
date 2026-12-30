class_name LessonGuide
extends RefCounted
## Tutorial text and wayfinding only. It does not modify the simulation.

var title: StringName
var hint: StringName
var key: String
var point := Vector3.INF
var index := 1
var subtitle: StringName
var subtitle_until := 0
var history: Array[StringName] = []
var notice: StringName
var notice_until := 0
var flash_until := 0
var last_hit := -60
var game: GameSession
var _heard_hurt := false
var _lines: Array[StringName] = []
var _speech_at := 0
var collected: StringName
var collected_until := 0
var _outro := false
var flash_hand := -1

func attach(session: GameSession) -> void:
	game = session
	game.cue.connect(_cue)
	game.suit.hurt.connect(_hurt)
	if game.arena:
		game.found.connect(_found)
		game.operation.speech.connect(_speak)
		_speak(GameSession.V.decks[game.stage].get("intro", []))
		_speech_at = 35
	advance()

func _say(id: StringName, duration: int) -> void:
	subtitle = id
	subtitle_until = game.tick + duration
	if not history.has(id):
		history.append(id)

func _message(id: StringName, duration: int) -> void:
	notice = id
	notice_until = game.tick + duration

func _hurt(_amount: int) -> void:
	flash_until = game.tick + 16
	if not _heard_hurt and not game.enemies.is_empty():
		_heard_hurt = true
		_message(&"DO_HEAL", 160)

func _cue(event: StringName, _at: Vector3) -> void:
	match event:
		&"hit": last_hit = game.tick
		&"reject": _message(&"DO_FAILED", 85)
		&"fall": _message(&"DO_FALL", 100)
		&"brake": notice_until = 0
		&"override": _message(&"OVERRIDE_USED", 90)
		&"clear":
			if game.room:
				_say(&"OPENING_4", 200)
			elif not _outro:
				_speak(GameSession.V.decks[game.stage].get("outro", []))
				_outro = true
		&"net": flash_hand = game.tick + 105
		&"reveal": _message(&"TIP_PUMP" if game.stage == "L06C" else &"EYE_OPEN", 80)
		&"phase": _message(&"PHASE_CHANGE", 90)
		&"room_clear": notice_until = 0
		&"engage": _message(&"SIGNAL_OK", 64)
		&"supply": _message(&"GOT_AMPOULE", 70)
		&"pickup":
			if game.arena: _message(StringName("READY_W%d" % game.weapon.slot), 117)

func _prompt(number: int, goal: StringName, action: StringName, target := Vector3.INF, button := "") -> void:
	index = number
	title = goal
	hint = action
	point = target
	key = button

func advance() -> void:
	if game.arena:
		_mission()
		return
	var t := game.tick
	var hero := game.hero
	var room := game.room
	var router := game.input
	var pos := hero.global_position
	if t == 88:
		_say(&"OPENING_1", 180)
	elif t == 280 and not game.cleared:
		_say(&"OPENING_2", 125)
	elif t == 417 and not game.cleared:
		_say(&"OPENING_3", 117)
	if game.cleared:
		_prompt(7, &"GOAL_CLEAR", &"DO_CLEAR", room.exit_gate.position + Vector3.UP * 2)
	elif game.receiver.opened:
		if game.runner:
			var warn := game.runner.state == Runner.State.WINDUP
			_prompt(6, &"GOAL_ENEMY", &"DO_PARRY" if warn else &"DO_ENEMY", game.runner.centre(),
					router.binding(&"palm" if warn else &"fire"))
		else:
			_prompt(6, &"GOAL_OPEN", &"DO_OPEN", room.gate.position + Vector3.UP * 2)
	elif not game.weapon.equipped:
		if pos.z > -10.0 and absf(pos.x - RoomA.STAIR_X) > 1.5:
			_prompt(1, &"GOAL_GAP", &"DO_GAP", Vector3.INF, router.binding(&"jump"))
		else:
			_prompt(1, &"GOAL_PICKUP", &"DO_PICKUP", room.pickup.position)
	elif room.rivet.visible:
		_prompt(2, &"GOAL_FIRE", &"DO_FIRE", room.rivet.position, router.binding(&"fire"))
	elif not room.passed_lock:
		_prompt(3, &"GOAL_DOOR", &"DO_DOOR", room.lock.position + Vector3.UP * 2)
	elif game.near_panel:
		_prompt(5, &"GOAL_RETURN", &"DO_OVERRIDE", room.panel.position, router.binding(&"use"))
	else:
		_lesson()

func _lesson() -> void:
	var hero := game.hero
	var room := game.room
	var router := game.input
	var pos := hero.global_position
	for shot in game.shots.shots:
		if shot.kind == Shot.Kind.RETURNED:
			_prompt(5, &"GOAL_RETURN", &"DO_FLY", room.brake.position)
			return
	var spans_lane := false
	for line in game.field.active:
		if not line.charges.is_empty():
			var action := &"DO_SEND" if game.aiming_at == room.brake else &"DO_RETURN"
			if game.weapon.beacon(game.tick).is_finite():
				action = &"DO_MARK"
			_prompt(5, &"GOAL_RETURN", action, room.brake.position, router.binding(&"snap"))
			return
		if line.a.x * line.b.x <= 0.0 and absf(line.a.y - 1.0) <= game.rules.catch_radius and minf(line.a.z, line.b.z) >= room.projector.position.z:
			spans_lane = true
	if spans_lane:
		_prompt(4, &"GOAL_DASH", &"DO_WAIT", room.projector.position)
		return
	var mark := room.lane.position
	if pos.x > 0.8:
		mark.x *= -1
	if absf(pos.x) > 5.55 or absf(pos.z - mark.z) > 2.42 or absf(pos.x) < 0.82:
		_prompt(3, &"GOAL_STRIPE", &"DO_STRIPE", mark + Vector3.UP * 0.18)
		return
	var action := &"move_left" if pos.x > 0 else &"move_right"
	var facing := hero.yaw.global_basis.x
	if facing.x < 0:
		action = &"move_right" if pos.x > 0 else &"move_left"
	if absf(facing.x) < 0.72:
		_prompt(3, &"GOAL_STRIPE", &"DO_STRIPE", room.projector.position)
		return
	var keys := router.binding(action) + " + " + router.binding(&"dash")
	_prompt(4, &"GOAL_DASH", &"DO_STICK" if router.pad else &"DO_DASH", Vector3.INF, keys)

func _found(id: String) -> void:
	collected = StringName(id)
	collected_until = game.tick + 290
	_message(&"FILED" if id.begins_with("Z") else (&"TRIAL_CLEAR" if id == "R1" else StringName("TRIAL_" + id)), 94)

func _speak(lines: Array) -> void:
	for id: String in lines:
		_lines.append(StringName(id))
		if not history.has(StringName(id)):
			history.append(StringName(id))

func _mission() -> void:
	var t := game.tick
	var op := game.operation
	var deck := game.arena
	var router := game.input
	var pos := game.hero.global_position
	var use := router.binding(&"use")
	if t >= _speech_at and not _lines.is_empty():
		var id: StringName = _lines.pop_front()
		var duration := clampi(tr(id).length() * 4, 134, 295)
		_say(id, duration)
		_speech_at = t + duration + 13
	if deck.free_mode:
		if op.director.next_wave >= t:
			_prompt(0, &"GOAL_FREE", &"NEXT_EARLY", Vector3.INF, use)
		elif t < 126:
			_prompt(0, &"GOAL_FREE", &"FREE_HOOK", Vector3.INF, router.binding(&"hook"))
		else:
			_prompt(0, &"GOAL_FREE", &"")
		return
	if game.stage == "L07A" and not op.used.has("WINDOW"):
		if op.knock_at >= 0 and t >= op.knock_at + GameSession.V.knock_interval * 2 and op.by_window():
			_prompt(0, &"GOAL_WINDOW", &"USE_WINDOW", deck.markers.WINDOW, router.binding(&"palm"))
		else:
			_prompt(0, &"GOAL_WINDOW", &"APPROACH", deck.markers.WINDOW)
		return
	if not op.focus.is_empty():
		var code := op.focus
		var action := "USE_" + code
		if code.begins_with("PIN"): action = "USE_PIN"
		if code.begins_with("VALVE_"): action = "USE_VALVE"
		if code.begins_with("Z"): action = "USE_LOG"
		_prompt(1, &"GOAL_LINK", StringName(action), deck.markers[code], use)
		return
	if game.stage == "L04A" and deck.opened and pos.z > -22:
		if deck.deployed:
			_prompt(2, &"GOAL_HOOK", &"DO_EXTEND", Deck.p(-10, 13, 0.12))
		else:
			_prompt(2, &"GOAL_HOOK", &"DO_AIR", deck.rings[0], router.binding(&"hook"))
		return
	if game.stage == "R2" and op.contacts < deck.contacts.size():
		if op.misses >= GameSession.V.step_misses and not deck.deployed:
			_prompt(op.contacts, &"GOAL_CONTACT", &"USE_STEPS", deck.contacts[op.contacts], use)
		elif deck.deployed or not game.hero.grounded and game.hero.position.y > deck.contacts[op.contacts].y + 1.0:
			_prompt(op.contacts, &"GOAL_CONTACT", &"DO_LAND", deck.contacts[op.contacts])
		elif op.contacts == 1:
			_prompt(1, &"GOAL_CONTACT", &"DO_LEDGE", deck.contacts[1], router.binding(&"dash"))
		else:
			_prompt(op.contacts, &"GOAL_CONTACT", &"DO_AIR", deck.rings[mini(op.contacts, 1)], router.binding(&"hook"))
		return
	if deck.opened:
		_prompt(3, &"GOAL_CLEAR", &"", Deck.p(0, deck.depth, 2.1))
		return
	var task := op.objective
	var next := op.current_step()
	if not next.is_empty() and op.can_use(next):
		_prompt(1, StringName("GOAL_" + next), &"APPROACH", deck.markers[next])
		return
	if not op.used.has(task) and (task == "BADGE" or not op.pickup.is_empty() and task == op.pickup):
		_prompt(1, StringName("GOAL_" + task), &"APPROACH", deck.markers[task])
		return
	if not game.cleared:
		var target := Vector3.INF
		var action: StringName = &""
		var button := ""
		var enemy := _nearest()
		if enemy:
			if t > 88:
				target = enemy.centre()
			if enemy.kind == Runner.Kind.SHIELD and t - enemy.launched_at < 204:
				action = &"TIP_SHIELD"
			elif enemy.kind == Runner.Kind.CAISSON and enemy.state == Runner.State.WINDUP:
				action = &"TIP_PRESS"
				button = router.binding(&"jump")
			elif enemy.kind == Runner.Kind.COMPASS and enemy.wire.expires > t:
				action = &"TIP_WIRE"
			elif enemy.kind == Runner.Kind.NEST and enemy.eye.collision_layer:
				action = &"TIP_CRADLE"
			elif enemy.kind == Runner.Kind.COLLECTOR and enemy.state == Runner.State.SALVO:
				action = &"DO_PARRY"
				button = router.binding(&"palm")
			elif enemy.kind == Runner.Kind.ORGAN and enemy.state == Runner.State.SALVO:
				action = &"TIP_ORGAN"
			elif enemy.guarded(t):
				action = &"TIP_SEAM"
			elif enemy.kind == Runner.Kind.SIGNAL and enemy.state == Runner.State.WINDUP:
				action = &"TIP_RING"
				button = router.binding(&"dash")
			elif enemy.parryable and enemy.state == Runner.State.WINDUP:
				action = &"DO_PARRY"
				button = router.binding(&"palm")
		if op.boss:
			action = op.boss.hint(t)
			button = ""
			if op.boss.parryable and op.boss.state == Runner.State.WINDUP and op.boss.parry_point(game.hero.camera.global_position).is_finite():
				action = &"DO_PARRY"
				button = router.binding(&"palm")
			_prompt(2, StringName("BOSS_%d" % op.boss.kind), action, Vector3.INF, button)
		else:
			_prompt(2, &"GOAL_COMBAT", action, target, button)
		return
	match task:
		"PIPE", "FLOW", "DIVERT", "ASSEMBLY", "PONTOON", "CONNECT":
			_prompt(3, StringName("GOAL_" + task), &"APPROACH", deck.markers[task])
		"CASING":
			var zone: Area3D = deck.destructibles.CASING.zone
			_prompt(3, &"GOAL_CASING", &"DO_CASING", zone.global_position, router.binding(&"fire"))
		"PIN":
			var pin := "PIN_R" if op.used.has("PIN_L") else "PIN_L"
			_prompt(3, &"GOAL_PIN", &"APPROACH", deck.markers[pin])
		"TRIAL", "BRAKE":
			var i := op.lane
			if i >= deck.pads.size():
				return
			for line in game.field.active:
				if not line.charges.is_empty():
					_prompt(i + 1, &"GOAL_RETURN", &"DO_RETURN", deck.targets[i].position, router.binding(&"snap"))
					return
			var pad := deck.pads[i]
			if not game.field.active.is_empty():
				_prompt(i + 1, &"GOAL_DASH", &"DO_WAIT", deck.emitters[i])
			elif absf(pos.z - pad.z) < 1.8 and absf(pos.x - pad.x) < 5 and absf(pos.x - pad.x) > 1.0:
				_prompt(i + 1, &"GOAL_DASH", &"SIDE_DASH", deck.emitters[i], router.binding(&"dash"))
			else:
				var side := 1 if pos.x > 0 else -1
				_prompt(i + 1, &"GOAL_STRIPE", &"DO_STRIPE", pad + Vector3(3.2 * side, 0.3, 0))

func _nearest() -> Runner:
	var best: Runner
	var cost := INF
	for enemy in game.enemies:
		var distance := enemy.global_position.distance_to(game.hero.global_position)
		if distance < cost:
			best = enemy
			cost = distance
	return best
