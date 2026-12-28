extends Node
## Replays the same room that ships. No modification of doors, projectiles, aim hits or player transforms.
const Pilot := preload("res://tests/pilot.gd")
var game: GameSession
var driver: Pilot
var slot: Node3D
var route := 0
var errors := 0
var pending := true
var activations := 0
var f_presses := 0
var sampled_health := false
var baseline := 0
var elapsed_total := 0

func _start() -> void:
	pending = false
	activations = 0
	f_presses = 0
	sampled_health = false
	driver = Pilot.new(route)
	driver.harness_t08 = route == Pilot.Route.DIRECT
	slot = Node3D.new()
	add_child(slot)
	game = GameSession.new()
	game.auto_step = false
	add_child(game)
	game.setup(slot, route + 1)
	game.receiver.activated.connect(_opened)
	if route == 0:
		baseline = get_tree().get_node_count()
	_check(get_tree().get_node_count() == baseline, "clean scene load")
	_check(game.shots.shots.is_empty() and game.field.active.is_empty() and game.suit.hp == 100, "clean state")

func _opened(_manual: bool) -> void:
	activations += 1

func _check(ok: bool, reason: String) -> void:
	if not ok:
		errors += 1
		printerr("FAIL | route=", route, " | ", reason)

func _end() -> void:
	var room := game.room
	if route == Pilot.Route.FALL:
		_check(game.suit.hp == 85 and game.hero.global_position.distance_to(room.spawn.global_position) < 0.3, "pit return")
	elif route == Pilot.Route.MANUAL:
		_check(game.receiver.bypassed and activations == 1 and room.misses >= 4 and game.returns == 0, "manual only after four")
	else:
		_check(game.finished and game.cleared and not room.exit_gate.visible, "exit reached")
		_check(game.returns == 1 and activations == 1 and not game.receiver.bypassed, "one return")
		_check(game.weapon.equipped and not room.rivet.visible, "W1 gate")
		_check(game.caught >= 3, "three caught")
		if route == Pilot.Route.RETRY:
			_check(game.caught == 9 and room.volleys >= 3, "expiry + miss + retry")
	print("LESSON | route=%s | ticks=%d | rings=%d | activations=%d | %s" % [
			Pilot.Route.keys()[route], game.tick, game.caught, activations, driver.checkpoints])
	slot.queue_free()
	game.queue_free()
	pending = true
	route += 1
	if route >= Pilot.Route.size():
		print("LESSON | %d routes | %d failed" % [route, errors])
		get_tree().quit(1 if errors else 0)
		set_physics_process(false)

func _physics_process(dt: float) -> void:
	elapsed_total += 1
	if elapsed_total > 12500:
		printerr("FAIL | test timeout")
		get_tree().quit(1)
		return
	if pending:
		_start()
		return
	var frame := driver.command(game)
	if driver.harness_t08 and driver.phase == "catch" and not sampled_health:
		# Seed a recoverable wound so a prohibited training heal is observable.
		game.suit.damage(30, game.tick)
		sampled_health = true
	if driver.harness_t08 and driver.phase == "return" and frame.tapped(&"snap"):
		f_presses += 1
	if driver.harness_t08 and driver.phase == "advance" and game.tick == driver.phase_tick:
		_check(game.score == 0 and game.suit.hp == 70 and game.suit.grey == 0, "T08 no reward")
		_check(f_presses == 1800 and activations == 1, "T08 60 s of repeated F")
		print("T08 | 3600 ticks | %d F edges | %d points | HP=%d | opens=%d" % [f_presses, game.score, game.suit.hp, activations])
	game.step(frame, dt)
	if driver.phase in ["done", "fallen"] or game.finished:
		_end()
	elif game.tick - driver.phase_tick > (3700 if driver.phase == "return" else 1050) or game.suit.hp <= 0:
		_check(false, "stalled: %s tick=%d pos=%s vel=%s stock=%d gates=%s/%s runner=%s" % [
				driver.phase, game.tick, game.hero.global_position, game.hero.velocity, game.hero.stock,
				game.room.lock.visible, game.room.gate.visible, game.runner.global_position if game.runner else "-"])
		_end()
