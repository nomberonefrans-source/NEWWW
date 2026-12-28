extends Node3D
## Same Jolt contacts and one real PlayerMotor.step per physics callback.
## Warp is used only to reset between independent test fixtures.
@onready var hero: PlayerMotor = $Hero
var rules: Ruleset = preload("res://data/watch.tres").duplicate(true)
var time := 0
var checks := 0
var failures := 0
var wall_times: Array[int] = []
var last_floor := -1
var air := -1
var rebound := 0.0
var slid := 0.0
var rope := 0.0
var ledge := -1
var reverse := false
var anchor := Vector3.ZERO
var events: Array[String] = []
var raw := InputRouter.new(rules)
var taps := 0
var releases := 0

func _block(centre: Vector3, side: Vector3) -> void:
	var body := StaticBody3D.new()
	var box := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = side
	box.shape = shape
	body.position = centre
	body.add_child(box)
	add_child(body)

func _ready() -> void:
	_block(Vector3(0, -0.5, 0), Vector3(80, 1, 80))
	_block(Vector3(-2, 6, 0), Vector3(1, 12, 4))
	_block(Vector3(2, 6, 0), Vector3(1, 12, 4))
	_block(Vector3(-10, 1.8, -5), Vector3(6, 1.3, 4))
	_block(Vector3(12, 1.5, 8), Vector3(6, 3, 8))
	hero.setup(rules)

func _check(ok: bool, note: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		printerr("FAIL | MOTION t=", time, " ", note, " position=", hero.global_position, " velocity=", hero.velocity)

func _start(pos: Vector3) -> void:
	hero.hook = null
	hero.yaw.rotation = Vector3.ZERO
	hero.pitch.rotation = Vector3.ZERO
	_check(hero.warp(pos), "fixture reset")

func _process(_dt: float) -> void:
	# A complete press and release happens between sim ticks, including when
	# render callbacks outnumber physics callbacks by more than eight to one.
	if time >= 6 and not reverse:
		reverse = true
		for down: bool in [true, false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			raw.collect(event, true)

func _physics_process(dt: float) -> void:
	var cmd := CommandFrame.new(time)
	var sample := raw.consume(time)
	taps += int(sample.down(&"fire"))
	releases += int(sample.released.has(&"fire"))
	if time < 65:
		if time == 0:
			_start(Vector3(-10, 0, 0))
			cmd.pressed[&"slide"] = true
		cmd.move = Vector2.UP
		if time < 22:
			cmd.held[&"slide"] = true
		if time == 25:
			cmd.pressed[&"jump"] = true
	elif time < 135:
		if time == 65:
			_start(Vector3(-1.03, 2, 0))
		# Success on the left and right faces. Reject a third wall kick.
		cmd.move = Vector2.RIGHT if time < 81 else Vector2.LEFT
		if time in [65, 66, 81, 98, 99]:
			cmd.pressed[&"jump"] = true
	elif time < 215:
		if time == 135:
			_start(Vector3(20, 4, 0))
			cmd.pressed[&"slide"] = true
		if air >= 0 and time == air + 8:
			cmd.pressed[&"jump"] = true
	elif time < 261:
		if time == 215:
			_start(Vector3(12, 3, 6))
		cmd.move = Vector2.UP
		if ledge > 0 and time == ledge + 6:
			cmd.pressed[&"jump"] = true
	elif time < 300:
		if time == 261:
			_start(Vector3(20, 2, 0))
		if time == 280:
			cmd.pressed[&"jump"] = true
	elif time < 363:
		if time == 300:
			_start(Vector3(-20, 0, 6))
			anchor = hero.camera.global_position + Vector3.FORWARD * 18
			hero.hook = Grapple.new(rules, QueryWorld.new(self), [anchor], [])
		cmd.held[&"hook"] = true
	elif time < 394:
		if time == 363:
			_start(Vector3(-20, 0, 6))
			hero.hook = Grapple.new(rules, QueryWorld.new(self), [anchor], [])
		cmd.held[&"hook"] = true
		if time == 373:
			cmd.pressed[&"jump"] = true
	else:
		if time == 394:
			_start(Vector3(-20, 0, 6))
			hero.hook = Grapple.new(rules, QueryWorld.new(self), [anchor], [])
		cmd.held[&"hook"] = true
		if time == 398:
			cmd.pressed[&"dash"] = true
			cmd.pressed[&"slide"] = true
	var prev := hero.global_position
	var move := hero.step(cmd, dt)
	_check(move.finish.is_finite() and hero.velocity.is_finite(), "finite position and speed")
	if move.jumped:
		events.append("J%d" % time)
	if time == 0:
		_check(hero.low and absf(hero.velocity.length() - 13.0) < 0.01, "slide entry")
	if time == 21:
		slid = -hero.global_position.z
	if time in [24, 25, 33]:
		_check(hero.low and not hero.sliding and not move.jumped, "stay low after release")
	if time == 64:
		_check(not hero.low and hero.grounded and hero.global_position.z < -9, "clear overhead beam")
	if time >= 65 and time < 135 and move.jumped:
		wall_times.append(time)
	if move.slammed:
		_check(air == -1, "single slam")
		air = time
	if air >= 0 and time == air + 8:
		_check(move.jumped and hero.velocity.y > 12.5, "last rebound tick")
	if air >= 0 and time < 215:
		rebound = maxf(rebound, hero.global_position.y)
	if time >= 215 and time < 261:
		if not hero.grounded and ledge < 0:
			ledge = time
		if time == ledge + 6:
			_check(move.jumped and hero.velocity.y > 10.5, "last coyote tick")
	if time >= 261 and time < 300:
		if move.landed:
			last_floor = time
		if move.jumped:
			_check(time == last_floor + 1 and last_floor >= 280, "buffered jump on landing")
	if time >= 300 and time < 363:
		var delta := hero.global_position.distance_to(prev)
		_check(delta <= rules.hook_speed * dt + 0.001, "rope speed bound")
		if time == 341:
			rope = anchor.distance_to(hero.camera.global_position)
			_check(not hero.hook.moving and not hero.hook.anchor.is_finite(), "auto release")
			_check(absf(rope - rules.hook_stop) < 0.003, "stop at anchor distance")
	if time == 373:
		_check(move.jumped and not hero.hook.moving and hero.velocity.y > 6, "jump off grapple")
	if time == 398:
		_check(move.dashed and not hero.hook.moving and not hero.slamming, "dash takes priority")
	if time == 412:
		_check(wall_times.size() == 2, "two wall jumps")
		_check(air >= 0 and absf(rebound - 3.13) < 0.02, "rebound apex")
		_check(ledge > 0 and ("J%d" % (ledge + 6)) in events, "grace event")
		_check(("J%d" % (last_floor + 1)) in events, "buffer consumed")
		_check(taps == 1 and releases == 1, "short click delivered once")
		print("MOTION | slide=%.4f walls=%s slam=%d rebound=%.4f ledge=%d rope=%.4f events=%s | %d checks | %d failed" % [
				slid, wall_times, air, rebound, ledge, rope, events, checks, failures])
		set_physics_process(false)
		get_tree().quit(1 if failures else 0)
	time += 1
