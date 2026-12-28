extends RefCounted
## Only generates inputs. It cannot edit the game state or move a node.

enum Route { DIRECT, RETRY, MANUAL, FALL, STAIRS }
var route: Route
var phase := "approach"
var phase_tick := 0
var spam_start := -1
var harness_t08 := false
var checkpoints: Array[String] = []
var _attempt := 0

func _init(path: Route) -> void:
	route = path

func _phase(next: String, tick: int) -> void:
	checkpoints.append("%s@%d" % [phase, tick])
	phase = next
	phase_tick = tick

func _look(hero: PlayerMotor, point: Vector3) -> Vector2:
	var aim := hero.camera.global_position.direction_to(point)
	var yaw := atan2(-aim.x, -aim.z)
	return Vector2(wrapf(hero.yaw.rotation.y - yaw, -PI, PI), hero.pitch.rotation.x - asin(aim.y))

func _move(hero: PlayerMotor, dest: Vector3, look := Vector2.ZERO) -> Vector2:
	var delta := dest - hero.global_position
	var offset := Vector2(delta.x, delta.z)
	var speed := hero.velocity.slide(Vector3.UP).length()
	if offset.length() < maxf(0.04, speed * speed / (2.0 * hero.rules.braking)):
		return Vector2.ZERO
	return offset.normalized().rotated(hero.yaw.rotation.y - look.x) * minf(1.0, offset.length() * 3.0)

func command(game: GameSession) -> CommandFrame:
	var t := game.tick
	var hero := game.hero
	var room := game.room
	var pos := hero.global_position
	var frame := CommandFrame.new(t)
	var elapsed := t - phase_tick
	match phase:
		"approach":
			if route == Route.STAIRS:
				frame.move = _move(hero, Vector3(-6, 0, -3))
				if pos.x < -5.75:
					_phase("stairs", t)
			else:
				frame.move = Vector2.UP
				if pos.z <= -4.6:
					if route == Route.FALL:
						_phase("fall", t)
					else:
						frame.pressed[&"jump"] = true
						_phase("get", t)
		"fall":
			if pos.z > -7.5:
				frame.move = Vector2.UP
			if game.suit.hp < 100:
				_phase("fallen", t)
		"stairs":
			frame.move = _move(hero, Vector3(-6, 0, -12))
			if pos.z <= -11.4:
				_phase("get", t)
		"get":
			frame.move = _move(hero, room.pickup.global_position)
			if game.weapon.equipped and hero.grounded:
				_phase("fire", t)
		"fire":
			frame.look = _look(hero, room.rivet.global_position)
			frame.held[&"fire"] = true
			if not room.rivet.visible:
				_phase("door", t)
		"door":
			frame.move = _move(hero, Vector3(0, 0, -20.0))
			if room.passed_lock:
				_phase("stripe", t)
		"stripe":
			frame.move = _move(hero, room.lane.global_position)
			if pos.distance_to(room.lane.global_position) < 0.18 and hero.velocity.length() < 0.5:
				_phase("override" if route == Route.MANUAL else "ready", t)
		"ready":
			frame.look = _look(hero, hero.camera.global_position + Vector3.FORWARD)
			var release := room.volley_at
			if release <= t - 5:
				release += game.rules.repeat_ticks
			if t >= release - 12 and game.field.active.is_empty():
				frame.move = Vector2.RIGHT if pos.x < 0 else Vector2.LEFT
				frame.pressed[&"dash"] = true
				_attempt += 1
				_phase("catch", t)
		"catch":
			frame.look = _look(hero, room.brake.global_position)
			if not game.field.active.is_empty() and game.field.active[0].charges.size() == 3:
				if route == Route.RETRY and _attempt == 1:
					_phase("expire", t)
				elif route == Route.RETRY and _attempt == 2:
					_phase("miss", t)
				else:
					_phase("snap", t)
		"expire":
			if game.field.active.is_empty():
				_phase("ready", t)
		"miss":
			frame.look = _look(hero, Vector3(7, 5, -31))
			frame.pressed[&"snap"] = true
			_phase("ready", t)
		"snap":
			frame.look = _look(hero, room.brake.global_position)
			if elapsed > 3:
				frame.pressed[&"snap"] = true
				spam_start = t
				_phase("return", t)
		"return":
			if harness_t08 and (t - spam_start) % 2 == 0:
				frame.pressed[&"snap"] = true
			if game.receiver.opened and (not harness_t08 or t - spam_start >= 3600):
				_phase("advance", t)
		"override":
			if room.manual_enabled:
				frame.look = _look(hero, room.panel.global_position)
				frame.move = _move(hero, room.panel.global_position, frame.look)
				if game.near_panel:
					frame.pressed[&"use"] = true
			if game.receiver.opened:
				_phase("done", t)
		"advance":
			frame.look = _look(hero, Vector3(0, 1, -36))
			frame.move = _move(hero, Vector3(0, 0, -27.5), frame.look)
			if game.runner:
				_phase("enemy", t)
		"enemy":
			frame.look = _look(hero, game.runner.centre())
			frame.held[&"fire"] = true
			if game.cleared:
				_phase("exit", t)
		"exit":
			frame.look = _look(hero, Vector3(0, 1.6, -45))
			frame.move = _move(hero, Vector3(0, 0, -43), frame.look)
	return frame
