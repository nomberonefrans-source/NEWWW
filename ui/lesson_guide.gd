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

func attach(session: GameSession) -> void:
	game = session
	game.cue.connect(_cue)
	game.suit.hurt.connect(_hurt)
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
	if not _heard_hurt and game.runner:
		_heard_hurt = true
		_message(&"DO_HEAL", 160)

func _cue(event: StringName, _at: Vector3) -> void:
	match event:
		&"hit": last_hit = game.tick
		&"reject": _message(&"DO_FAILED", 85)
		&"fall": _message(&"DO_FALL", 100)
		&"brake": notice_until = 0
		&"override": _message(&"OVERRIDE_USED", 90)
		&"clear": _say(&"OPENING_4", 200)

func _prompt(number: int, goal: StringName, action: StringName, target := Vector3.INF, button := "") -> void:
	index = number
	title = goal
	hint = action
	point = target
	key = button

func advance() -> void:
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
