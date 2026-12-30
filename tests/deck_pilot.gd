extends "res://tests/pilot.gd"
## Input-only campaign walk. Uses the same switches, rays, HP and physical
## routes as a human playthrough. No direct edits to stage or actor state.

var logs := true
var _seen := {}
var _last := -1
var _quiet := 0

func _walk_to(frame: CommandFrame, game: GameSession, point: Vector3, face := Vector3.INF) -> void:
	var hero := game.hero
	if face.is_finite():
		frame.look = _look(hero, face)
	elif point.distance_to(hero.global_position) > 0.3:
		frame.look = _look(hero, point + Vector3.UP * game.rules.eye)
	frame.move = _move(hero, point, frame.look)

func _interact(frame: CommandFrame, game: GameSession, key: String) -> void:
	var point: Vector3 = game.arena.markers[key]
	_walk_to(frame, game, point, point)
	frame.pressed[&"use"] = true

func _target(game: GameSession) -> Runner:
	var hero := game.hero
	var best: Runner
	var minimum := INF
	for enemy in game.enemies:
		var distance := hero.global_position.distance_to(enemy.centre())
		if distance >= minimum or not game.query.clear(hero.camera.global_position, enemy.centre()):
			continue
		best = enemy
		minimum = distance
	return best

func _fight(frame: CommandFrame, game: GameSession) -> void:
	var hero := game.hero
	var machine := _target(game)
	if game.weapon.slot != 1:
		frame.pressed[&"slot_1"] = true
	if not machine:
		_quiet += 1
		if _quiet > 80:
			var delta := 2 if _quiet % 350 < 175 else -2
			var centre := Deck.p(delta, game.arena.depth * 0.5)
			_walk_to(frame, game, centre)
		return
	_quiet = 0
	var point := machine.centre()
	if machine is RescueCrane:
		var boom := machine as RescueCrane
		if boom.exposed_until > game.tick:
			point = boom.eye.global_position
		elif game.tick >= boom.lock_until:
			point = boom.hands[0].global_position
		_boss_move(frame, game, point)
		if boom.caught and boom.until - game.tick <= 4:
			frame.look = _look(hero, boom.hands[boom.selection].global_position)
			frame.pressed[&"palm"] = true
		if boom.wave > 0 and absf(hero.global_position.distance_to(boom.ground) - boom.wave) <= 2.7:
			frame.pressed[&"jump"] = true
		return
	if machine is Drydock:
		var pump: Drydock = machine
		if pump.exposed_until > game.tick:
			point = pump.eye.global_position
		else:
			point = pump.nozzles[0 if pump.seals[0] > 0 else 1].global_position
		var away := 15 if (game.tick / 130.0 as int) % 2 == 0 else -15
		_walk_to(frame, game, Deck.p(away, 5), point)
		frame.held[&"fire"] = true
		return
	if machine is Weighmaster:
		var boss: Weighmaster = machine
		if boss.exposed_until > game.tick:
			point = boss.eye.global_position
		else:
			point = boss.cups[0].global_position
		_boss_move(frame, game, point)
		return
	if machine.eye.collision_layer != 0 and machine.kind != Runner.Kind.SHIELD:
		point = machine.eye.global_position
	frame.look = _look(hero, point)
	frame.held[&"fire"] = true
	if machine.attacking and machine.parryable and point.distance_to(hero.camera.global_position) < 2.2:
		frame.pressed[&"palm"] = true
	if machine.kind == Runner.Kind.SHIELD and machine.state == Runner.State.WINDUP:
		var sign_ := -1 if hero.global_position.x > 0 else 1
		frame.move = Vector2(sign_, 0)
		if machine.until - game.tick <= 4:
			frame.pressed[&"dash"] = true
	elif game.stage == "FREE":
		var centre := Deck.p(4 * cos(game.tick / 120.0), 18 + 5 * sin(game.tick / 100.0))
		frame.move = _move(hero, centre, frame.look)

func _boss_move(frame: CommandFrame, game: GameSession, point: Vector3) -> void:
	var hero := game.hero
	var offset := 11 if floori(game.tick / 138.0) % 2 == 0 else -11
	_walk_to(frame, game, Deck.p(offset, 6), point)
	frame.held[&"fire"] = true

func _lane(frame: CommandFrame, game: GameSession) -> void:
	var op := game.operation
	var hero := game.hero
	var t := game.tick
	var index := op.lane
	var pad := game.arena.pads[index]
	var at := pad + Vector3.LEFT * 3.2
	if _last != index:
		_last = index
		_phase("stripe", t)
	match phase:
		"stripe":
			_walk_to(frame, game, at)
			if hero.global_position.distance_to(at) < 0.18 and hero.velocity.length() < 0.5:
				_phase("ready", t)
		"ready":
			frame.look = _look(hero, hero.camera.global_position + Vector3.FORWARD)
			var launch := op.volley_at
			if launch < 0:
				return
			if launch <= t - 4:
				launch += game.rules.repeat_ticks
			if t >= launch - 10:
				frame.move = Vector2.RIGHT
				frame.pressed[&"dash"] = true
				_phase("catch", t)
		"catch":
			frame.look = _look(hero, game.arena.targets[index].global_position)
			if not game.field.active.is_empty() and game.field.active[0].charges.size() >= 2:
				frame.pressed[&"snap"] = true
				_phase("send", t)
			elif t - phase_tick > 100:
				_phase("stripe", t)
		"send":
			if t - phase_tick > 50:
				_phase("stripe", t)

func _route(frame: CommandFrame, game: GameSession, marks: Array, code: String) -> void:
	var index := int(_seen.get(code, 0))
	if index < marks.size():
		var goal: Vector3 = marks[index]
		_walk_to(frame, game, goal)
		if game.hero.global_position.distance_to(goal) < 0.46:
			_seen[code] = index + 1
	else:
		_interact(frame, game, code)

func command(game: GameSession) -> CommandFrame:
	if game.room:
		return super.command(game)
	var frame := CommandFrame.new(game.tick)
	var op := game.operation
	var deck := game.arena
	var h := game.hero
	if game.stage == "L07A" and not op.used.has("WINDOW"):
		_walk_to(frame, game, Deck.p(-5.8, 10), deck.markers.WINDOW)
		if op.knock_at >= 0 and game.tick - op.knock_at >= Deck.V.knock_interval * 2:
			frame.pressed[&"palm"] = true
	elif logs and game.stage == "L07A" and not op.used.has("Z07"):
		_interact(frame, game, "Z07")
	elif game.stage == "L04A" and not op.current_step().is_empty():
		_interact(frame, game, op.current_step())
	elif not op.pickup.is_empty() and not op.used.has(op.pickup):
		_interact(frame, game, op.pickup)
	elif game.stage == "L03A" and not op.used.has("BADGE"):
		_interact(frame, game, "BADGE")
	elif not game.cleared:
		_fight(frame, game)
	elif logs and game.stage == "L01B" and not op.used.has("Z01"):
		_route(frame, game, [Deck.p(-11, 3), Deck.p(-11, 16, 3)], "Z01")
	elif logs and game.stage == "L02C" and not op.used.has("Z02"):
		_route(frame, game, [Deck.p(13, 11), Deck.p(13, 24, 3)], "Z02")
	elif game.stage == "L03B" and not op.used.has("PIN_L"):
		_route(frame, game, [Deck.p(-8, 4), Deck.p(-8, 18.5, 3)], "PIN_L")
	elif game.stage == "L03B" and not op.used.has("PIN_R"):
		_route(frame, game, [Deck.p(-8, 30), Deck.p(8, 30), Deck.p(8, 21.2, 3)], "PIN_R")
	elif logs and game.stage == "L03B" and not op.used.has("Z03"):
		_route(frame, game, [Deck.p(8, 17, 3), Deck.p(13, 17, 3)], "Z03")
	elif game.stage == "L04A" and h.position.z > -22.5:
		frame.look = _look(h, deck.rings[0])
		frame.held[&"hook"] = true
		frame.move = Vector2.UP
	elif game.stage == "L04B" and not op.done.has("CASING"):
		frame.pressed[&"slot_1"] = true
		frame.look = _look(h, deck.destructibles.CASING.zone.global_position)
		frame.held[&"fire"] = true
	elif logs and game.stage == "L04C" and not op.used.has("Z04"):
		_route(frame, game, [Deck.p(-14.5, 3), Deck.p(-14.5, 16), Deck.p(-14.5, 25, 4)], "Z04")
	elif game.stage == "L05C" and not op.current_step().is_empty():
		var id := op.current_step()
		var way: Array = [Deck.p(8, 5)] if id == "VALVE_2" else []
		_route(frame, game, way, id)
	elif logs and game.stage == "L05C" and not op.used.has("Z05"):
		_route(frame, game, [Deck.p(-6, 28), Deck.p(-6, 21.5)], "Z05")
	elif logs and game.stage == "L06C" and not op.used.has("Z06"):
		_route(frame, game, [Deck.p(0, 1), Deck.p(-16.5, 0.55), Deck.p(-16.5, 8, 3), Deck.p(-16.5, 25, 3)], "Z06")
	elif game.stage == "L07C" and not deck.opened:
		_route(frame, game, [Deck.p(5.7, 7), Deck.p(5.7, 25, 1)], "ASSEMBLY")
	elif game.stage == "L08B" and not op.used.has("RELAY_L"):
		_route(frame, game, [Deck.p(0, 0.65), Deck.p(-17, 0.65), Deck.p(-17, 12, 4)], "RELAY_L")
	elif game.stage == "L08B" and not op.used.has("RELAY_R"):
		_route(frame, game, [Deck.p(-17, 2, 0.74), Deck.p(-17, 0.66), Deck.p(17, 0.66), Deck.p(17, 12, 4)], "RELAY_R")
	elif logs and game.stage == "L08B" and not op.used.has("Z08"):
		if h.position.z > -27.79:
			_walk_to(frame, game, Deck.p(16.4, 28, 4))
		else:
			_interact(frame, game, "Z08")
			if h.position.x < 15.31 and h.grounded and h.position.y < 4.5:
				frame.pressed[&"jump"] = true
	elif logs and game.stage == "L09B" and not op.used.has("Z09"):
		_route(frame, game, [Deck.p(-15, 4), Deck.p(-15, 27)], "Z09")
	elif game.stage == "R2" and op.contacts < 3:
		_trial_climb(frame, game)
	elif not deck.opened:
		if op.objective in ["BRAKE", "TRIAL"]:
			_lane(frame, game)
		elif op.objective in deck.markers:
			_interact(frame, game, op.objective)
	else:
		var at := Deck.p(0, deck.depth + 2)
		if game.stage == "L04B" and h.position.z > -22:
			at = Deck.p(6, 25)
		if game.stage == "L03C" and h.position.z > -11.0 and absf(h.position.x) > 1.0:
			at = Deck.p(0, 8)
		if absf(h.position.x) > 1.0 and h.position.z < -deck.depth + 2:
			at = Deck.p(0, deck.depth - 2)
		_walk_to(frame, game, at)
	return frame

func _trial_climb(frame: CommandFrame, game: GameSession) -> void:
	var op := game.operation
	var hero := game.hero
	var point := game.arena.contacts[op.contacts]
	var t := game.tick
	var ring := game.arena.rings[mini(1, op.contacts)]
	if op.misses >= 3:
		frame.pressed[&"use"] = true
	if op.contacts == 0 and (hero.hook.moving or hero.position.z > -10):
		frame.look = _look(hero, ring)
		frame.held[&"hook"] = true
	else:
		_walk_to(frame, game, point)
		if op.contacts == 1 and hero.grounded:
			frame.pressed[&"jump"] = true
			_phase("air_dash", t)
		if op.contacts == 1 and phase == "air_dash" and t - phase_tick == 17:
			frame.pressed[&"dash"] = true
		if op.contacts == 2 and (hero.hook.moving or hero.position.z > -28):
			frame.move = Vector2.ZERO
			frame.look = _look(hero, ring)
			frame.held[&"hook"] = true
		if (point - hero.position).slide(Vector3.UP).length() < 0.9 and hero.position.y > point.y + 1.6:
			frame.pressed[&"slide"] = true
